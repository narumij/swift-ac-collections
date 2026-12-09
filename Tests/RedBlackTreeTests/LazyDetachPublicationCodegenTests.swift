// SPDX-License-Identifier: Apache-2.0

#if ENABLE_HEAVY_PERFORMANCE_TEST && !ENABLE_EXPERIMENTAL_TSAN_SAFE && (os(macOS) || os(Linux)) && (arch(arm64) || arch(x86_64))
import Foundation
import Testing

// swift test -c release --traits NORMAL_RELEASE_TEST --filter LazyDetachPublication
// 本体を再コンパイルし、読み手の呼出し例だけを追加する。未知の命令列は要確認として失敗させる。
// 検査するのは、初期化 → 書込みバリア → 公開の順序と、読み手が取得した参照を基点に読むこと。
// arm64 では dmb ish の位置ずれ・消失と、アドレス依存の崩れを拾える。
// x86-64 は fence のあり・なしで実行命令が同じなので、fence の消失は拾えない。
// 公開先・退避先のレジスタは決め打ちしない。読み手は UnsafeMutablePointer の lazyDetach を呼ぶ。
struct LazyDetachPublicationCodegenTests {
  @Test
  func publicationOrder() throws {
    let fm = FileManager.default
    let root = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let source = root.appendingPathComponent("Sources/RedBlackTreeCollections")
    let files = try fm.subpathsOfDirectory(atPath: source.path)
      .filter { $0.hasSuffix(".swift") && !$0.hasPrefix("Documentation/") }
      .sorted().map { source.appendingPathComponent($0).path }
    let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: dir) }
    let reader = dir.appendingPathComponent("Read.swift")
    try """
      @inline(never)
      public func readInitialized(_ address: UnsafeMutableRawPointer) -> Bool {
        !address.assumingMemoryBound(to: UnsafeTreeV2BufferHeader.self).lazyDetach.isDetached
      }
      """.write(to: reader, atomically: true, encoding: .utf8)

    #if os(macOS)
    let targets = ["arm64", "x86_64"]
    #elseif arch(arm64)
    let targets = ["arm64"]
    #else
    let targets = ["x86_64"]
    #endif
    for target in targets {
      let output = dir.appendingPathComponent("tree.s")
      let process = Process()
      process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
      var args = ["swiftc", "-O", "-wmo", "-swift-version", "6", "-parse-as-library",
                  "-package-name", "swift_ac_collections", "-module-name", "RedBlackTreeCollections",
                  "-D", "USE_HEAD_BUCKET_PAIRING", "-emit-assembly"]
      #if os(macOS)
      args += ["-target", "\(target)-apple-macosx15.0"]
      #endif
      process.arguments = args + files + [reader.path, "-o", output.path]
      try process.run()
      process.waitUntilExit()
      try #require(process.terminationStatus == 0, "swiftc failed for \(target)")
      let assembly = try String(contentsOf: output, encoding: .utf8)
      let writer = try body("_createLazyDetachLockedyyF", in: assembly)
      let read = try body("readInitializedySbSvF", in: assembly)
      try check(target, writer: writer, read: read)
    }
  }

  @Test
  func commentFreeFunctionBoundaries() throws {
    for end in [".cfi_endproc", ".size $s4main3fooyyF, .-first", ".globl _$s4main3baryyF"] {
      let text = "$s4main3fooyyF:\n.LBB0_1:\n\tret\n\t\(end)\nnext:\n\ttrap\n"
      let result = try body("fooyyF", in: text)
      #expect(result == ".LBB0_1:\nret")
    }
  }

  // Darwin と ELF のラベル、コメント、CFI 指示を正規化し、関数境界を越えない。
  private func body(_ name: String, in assembly: String) throws -> String {
    // #require に巨大なアセンブリ文字列を渡すと、失敗時に全文がログに出る。
    let label = assembly.range(of: #"(?m)^_?\$s\w+"# + name + ":", options: .regularExpression)
    let start = try #require(label, "Missing function \(name)")
    let suffix = assembly[start.upperBound...]
    // Swift 6.2.4 は関数末尾のコメントを出さない。ELF の .size、CFI の終端、
    // または次のシンボル宣言で切る。関数内の LBB / .LBB は境界にしない。
    let boundary = #"(?m)^[ \t]*(?:\.(?:cfi_endproc|size|globl|private_extern|section)\b|_?\$s[^\s:]+:)"#
    let limit = suffix.range(of: boundary, options: .regularExpression)
    let end = try #require(limit, "Missing function boundary for \(name)")
    return suffix[..<end.lowerBound].split(separator: "\n").compactMap { line -> String? in
      let s = line.trimmingCharacters(in: .whitespaces)
      if s.isEmpty || s.hasPrefix(";") || s.hasPrefix("#") || s.hasPrefix("//")
        || s.hasPrefix(".cfi") { return nil }
      return s.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }.joined(separator: "\n")
  }

  private func check(_ arch: String, writer: String, read: String) throws {
    let store: String
    let load: String
    let badWriter: String
    let badRead: String
    if arch == "arm64" {
      store = #"bl _?swift_allocObject[^\n]*\nstrb wzr, \[x0, #16\]\ndmb ish\nstr x0, \[x\d+, #(\d+)\]"#
      load = #"ldr (x\d+), \[x0, #OFFSET\]\ncbnz \1, ([.\w]+)\nmov (x\d+), x0\nbl [^\n]*_createLazyDetachLocked[^\n]*\nldr \1, \[\3, #OFFSET\]\ncbz \1, [.\w]+\n\2:\nldrb w\d+, \[\1, #16\]"#
      badWriter = writer.replacingOccurrences(of: "dmb ish\n", with: "")
      badRead = read.replacingOccurrences(of: #"ldrb w\d+, \[x\d+,"#, with: "ldrb w8, [xzr,", options: .regularExpression)
    } else {
      // x86-64 の release fence は追加命令なし。初期化と公開の順序を検査する。
      store = #"callq _?swift_allocObject[^\n]*\nmovb \$0, 16\(%rax\)\nmovq %rax, (\d+)\(%\w+\)"#
      load = #"movq OFFSET\(%rdi\), (%\w+)\ntestq \1, \1\njne ([.\w]+)\nmovq %rdi, (%\w+)\ncallq [^\n]*_createLazyDetachLocked[^\n]*\nmovq OFFSET\(\3\), \1\ntestq \1, \1\nje [.\w]+\n\2:\nmovzbl 16\(\1\), %\w+"#
      badWriter = writer.replacingOccurrences(of: "movb $0, 16(%rax)\n", with: "")
      badRead = read.replacingOccurrences(of: #"movzbl 16\(%\w+\)"#, with: "movzbl 16(%rsp)", options: .regularExpression)
    }
    let regex = try NSRegularExpression(pattern: store)
    let match = try #require(regex.firstMatch(in: writer, range: NSRange(writer.startIndex..., in: writer)),
                             "\(arch) publication requires review\n\(writer)")
    let offset = (writer as NSString).substring(with: match.range(at: 1))
    try #require(Int(offset)?.isMultiple(of: 8) == true)
    let pattern = load.replacingOccurrences(of: "OFFSET", with: offset)
    try #require(read.range(of: pattern, options: .regularExpression) != nil, "\(arch) read requires review\n\(read)")
    // 負の対照。公開前のバリアまたは初期化、読取りの基点を壊した場合を検出する。
    #expect(badWriter.range(of: store, options: .regularExpression) == nil)
    #expect(badRead.range(of: pattern, options: .regularExpression) == nil)
  }
}
#endif
