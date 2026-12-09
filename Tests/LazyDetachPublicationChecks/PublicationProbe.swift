import Foundation
import Synchronization

// 通常経路の公開方式を抽出した検査。製品コードそのものの検査ではない。
// ワーカーを常駐させ、世代番号の切替えで初回取得を競合させる。
// generation/doneのatomicは試験の開始・終了とストレージの寿命だけを同期する。
// cachedの公開には、製品と同じ通常読書きとrelease fenceを使う。
// 製品はヘッダーへのポインタ経由で読むが、ここはmutating getのまま。命令列は同じ形になる。
// 本体の_createLazyDetachLockedやlazyDetachを変えたときは、この抽出も合わせて見直す。
let lazyDetachLock = Mutex<Void>(())

final class LazyTie: ManagedBuffer<Bool, Void> {
  static func make() -> LazyTie {
    let storage = LazyTie.create(minimumCapacity: 0) { _ in false }
    return unsafeDowncast(storage, to: LazyTie.self)
  }
  var isDetached: Bool { withUnsafeMutablePointerToHeader { $0.pointee } }
}

struct Header {
  var cached: LazyTie?
  var lazyDetach: LazyTie {
    mutating get {
      if cached == nil { createLocked() }
      return cached!
    }
  }
  @inline(never)
  mutating func createLocked() {
    lazyDetachLock.withLock { _ in
      if cached == nil {
        let value = LazyTie.make()
        #if !OMIT_PUBLICATION_FENCE
        atomicMemoryFence(ordering: .releasing)
        #endif
        cached = value
      }
    }
  }
}

final class SharedStorage: @unchecked Sendable {
  let buffer = ManagedBuffer<Header, Void>.create(minimumCapacity: 0) { _ in Header(cached: nil) }
  func get() -> LazyTie { buffer.withUnsafeMutablePointerToHeader { $0.pointee.lazyDetach } }
}

// この関数も実行テストから呼ぶ。参照先の読取りまで含む生成コードの確認対象。
@_cdecl("publication_read_initialized")
@inline(never)
func readInitialized(_ address: UnsafeMutableRawPointer) -> Bool {
  let header = address.assumingMemoryBound(to: Header.self)
  return !header.pointee.lazyDetach.isDetached
}

final class Slot: @unchecked Sendable {
  var storage: SharedStorage? = nil
  // 各ワーカーは自分の領域だけに書き、主スレッドは全員の完了後だけ読む。
  let observed = UnsafeMutablePointer<UInt>.allocate(capacity: 6)
  init() { observed.initialize(repeating: 0, count: 6) }
  deinit {
    observed.deinitialize(count: 6)
    observed.deallocate()
  }
}

@main
struct Probe {
  static func main() {
    let rounds = CommandLine.arguments.dropFirst().first.flatMap(Int.init) ?? 10000
    precondition(rounds > 0)
    let workers = 6
    let generation = Atomic<Int>(0)
    let done = Atomic<Int>(0)
    let slot = Slot()
    let failures = Atomic<Int>(0)
    let exited = Atomic<Int>(0)
    for worker in 0..<workers {
      Thread.detachNewThread {
        var seen = 0
        while true {
          var g = generation.load(ordering: .acquiring)
          while g == seen { g = generation.load(ordering: .acquiring) }
          if g < 0 { exited.add(1, ordering: .releasing); return }
          seen = g
          let s = slot.storage!
          let first = s.get()
          let second = s.get()
          let initialized = s.buffer.withUnsafeMutablePointerToHeader {
            readInitialized(UnsafeMutableRawPointer($0))
          }
          if !(first === second) || first.isDetached || !initialized {
            failures.add(1, ordering: .relaxed)
          }
          slot.observed[worker] = UInt(bitPattern: Unmanaged.passUnretained(first).toOpaque())
          done.add(1, ordering: .acquiringAndReleasing)
        }
      }
    }
    for r in 1...rounds {
      slot.storage = SharedStorage()
      slot.storage!.buffer.withUnsafeMutablePointerToHeader {
        precondition(UInt(bitPattern: $0) % 8 == 0)
      }
      precondition(MemoryLayout<LazyTie?>.size == 8)
      done.store(0, ordering: .relaxed)
      generation.store(r, ordering: .releasing)
      while done.load(ordering: .acquiring) < workers {}
      for worker in 1..<workers {
        precondition(slot.observed[worker] == slot.observed[0], "Workers observed different references")
      }
    }
    generation.store(-1, ordering: .releasing)
    while exited.load(ordering: .acquiring) < workers {}
    precondition(failures.load(ordering: .relaxed) == 0, "Published reference or initial value differs")
    print("Completed \(rounds) rounds, failures \(failures.load(ordering: .relaxed))")
  }
}
