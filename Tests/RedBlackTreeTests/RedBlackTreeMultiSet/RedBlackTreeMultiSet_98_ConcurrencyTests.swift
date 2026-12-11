import Foundation
import RedBlackTreeCollections
import XCTest

// 共有したMultiSetを複数スレッドが同時に読んでも、各スレッドが正しい要素を得ること。
// データ競合の検出はThread Sanitizerで行う。通常版の取得経路では警告が残るため、
// 共有した木を並行して読むテストは既定の経路でだけ実行する。
// `swift test --sanitize=thread --filter RedBlackTreeMultiSetConcurrencyTests`
final class RedBlackTreeMultiSetConcurrencyTests: RedBlackTreeTestCase {

  func test_sharedMultiSet_concurrentIndexTraversal_preservesElements() {
    let expected = (0..<32).flatMap { [$0, $0] }
    for _ in 0..<5 {
      let shared = RedBlackTreeMultiSet(expected)
      DispatchQueue.concurrentPerform(iterations: 8) { _ in
        var values: [Int] = []
        var index = shared.startIndex
        while index != shared.endIndex {
          values.append(shared[index])
          index = shared.index(after: index)
        }
        XCTAssertEqual(values, expected)
      }
    }
  }

  func test_sharedMultiSet_readsWhileCopiesMutate_preservesOriginal() {
    let expected = (0..<32).flatMap { [$0, $0] }
    for _ in 0..<5 {
      let shared = RedBlackTreeMultiSet(expected)
      DispatchQueue.concurrentPerform(iterations: 8) { thread in
        if thread % 2 == 0 {
          var copy = shared
          // 容量指定あり・なしの両方で、共有元からのコピーを確かめる。
          if thread == 0 { copy.reserveCapacity(128) }
          copy.insert(thread)
          XCTAssertEqual(copy.count(of: thread), 3)
          XCTAssertEqual(copy.count, expected.count + 1)
        } else {
          XCTAssertEqual(shared.count(of: thread), 2)
          XCTAssertEqual(shared.count, expected.count)
        }
      }
      XCTAssertEqual(Array(shared), expected)
    }
  }
}

// 共有元を手放したあと、別々のコピーを並行に変更しても、各コピーが正しい結果になること。
// Thread Sanitizerでは、最後の所有者への移行を同期として認識しない報告が出るため保留する。
// 同じ報告は普通のクラスとisKnownUniquelyReferencedだけのCoWでも再現する（RBT-121 #1602・#1604）。
#if !THREAD_SANITIZER
extension RedBlackTreeMultiSetConcurrencyTests {

  func test_concurrentEraseUniqueFromMultiSetCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeMultiSet<Int>>]
      do {
        let base = RedBlackTreeMultiSet((0..<64).flatMap { [$0, $0] })
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertTrue(copies[t].value.eraseUnique(i)) }
        XCTAssertEqual(copies[t].value.count, 96)
      }
    }
  }

  func test_concurrentEraseMultiFromMultiSetCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeMultiSet<Int>>]
      do {
        let base = RedBlackTreeMultiSet((0..<64).flatMap { [$0, $0] })
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertEqual(copies[t].value.eraseMulti(i), 2) }
        XCTAssertEqual(copies[t].value.count, 64)
      }
    }
  }

  func test_concurrentEraseBoundFromMultiSetCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeMultiSet<Int>>]
      do {
        let base = RedBlackTreeMultiSet((0..<64).flatMap { [$0, $0] })
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertEqual(copies[t].value.erase(lowerBound(i)), i) }
        XCTAssertEqual(copies[t].value.count, 96)
      }
    }
  }
}
#endif

private final class CopyBox<Value>: @unchecked Sendable {
  var value: Value
  init(_ value: Value) { self.value = value }
}
