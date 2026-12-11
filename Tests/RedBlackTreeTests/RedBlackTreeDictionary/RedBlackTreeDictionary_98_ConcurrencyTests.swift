import Foundation
import RedBlackTreeCollections
import XCTest

// 共有したDictionaryを複数スレッドが同時に読んでも、各スレッドが正しい要素を得ること。
// データ競合の検出はThread Sanitizerで行う。通常版の取得経路では警告が残るため、
// 共有した木を並行して読むテストは既定の経路でだけ実行する。
// `swift test --sanitize=thread --filter RedBlackTreeDictionaryConcurrencyTests`
final class RedBlackTreeDictionaryConcurrencyTests: RedBlackTreeTestCase {

  private func makeShared() -> RedBlackTreeDictionary<Int, Int> {
    RedBlackTreeDictionary(uniqueKeysWithValues: (0..<64).map { ($0, $0 * 10) })
  }

  func test_sharedDictionary_concurrentIndexTraversal_preservesElements() {
    for _ in 0..<5 {
      let shared = makeShared()
      DispatchQueue.concurrentPerform(iterations: 8) { _ in
        var keys: [Int] = []
        var index = shared.startIndex
        while index != shared.endIndex {
          let element = shared[index]
          XCTAssertEqual(element.value, element.key * 10)
          keys.append(element.key)
          index = shared.index(after: index)
        }
        XCTAssertEqual(keys, Array(0..<64))
      }
    }
  }

  func test_sharedDictionary_readsWhileCopiesMutate_preservesOriginal() {
    for _ in 0..<5 {
      let shared = makeShared()
      DispatchQueue.concurrentPerform(iterations: 8) { thread in
        if thread % 2 == 0 {
          var copy = shared
          // 容量指定あり・なしの両方で、共有元からのコピーを確かめる。
          if thread == 0 { copy.reserveCapacity(128) }
          copy[1000 + thread] = thread
          XCTAssertEqual(copy.count, 65)
          XCTAssertEqual(copy[1000 + thread], thread)
        } else {
          XCTAssertEqual(shared[thread], thread * 10)
          XCTAssertEqual(shared.count, 64)
        }
      }
      XCTAssertEqual(shared.map(\.key), Array(0..<64))
    }
  }

  func test_sharedIndex_resolvedOnOriginalAndCopies_whileCopiesMutate() {
    for _ in 0..<5 {
      let shared = makeShared()
      let index = shared.index(forKey: 5)!
      DispatchQueue.concurrentPerform(iterations: 8) { thread in
        var copy = shared
        if thread % 2 == 0 {
          copy[100 + thread] = thread
        } else {
          copy.removeValue(forKey: 20 + thread)
        }
        XCTAssertTrue(copy.isElement(at: index))
        XCTAssertEqual(copy[index].key, 5)
        XCTAssertTrue(shared.isElement(at: index))
        XCTAssertEqual(shared[index].key, 5)
      }
    }
  }
}

// 共有元を手放したあと、別々のコピーを並行に変更しても、各コピーが正しい結果になること。
// Thread Sanitizerでは、最後の所有者への移行を同期として認識しない報告が出るため保留する。
// 同じ報告は普通のクラスとisKnownUniquelyReferencedだけのCoWでも再現する（RBT-121 #1602・#1604）。
#if !THREAD_SANITIZER
extension RedBlackTreeDictionaryConcurrencyTests {

  // 共有元を解放したあと、別々のコピーへ並行に subscript で書き込む再現テスト。
  func test_concurrentSubscriptUpdateIntoDictionaryCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeDictionary<Int, Int>>]
      do {
        let base = RedBlackTreeDictionary(uniqueKeysWithValues: (0..<64).map { ($0, $0) })
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<64 { copies[t].value[i] = -i }
        XCTAssertEqual(copies[t].value.count, 64)
        XCTAssertEqual(copies[t].value[10], -10)
      }
    }
  }

  func test_concurrentSubscriptInsertIntoDictionaryCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeDictionary<Int, Int>>]
      do {
        let base = RedBlackTreeDictionary(uniqueKeysWithValues: (0..<64).map { ($0, $0) })
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<64 { copies[t].value[1000 * (t + 1) + i] = i }
        XCTAssertEqual(copies[t].value.count, 128)
      }
    }
  }

  func test_concurrentSubscriptRemoveFromDictionaryCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeDictionary<Int, Int>>]
      do {
        let base = RedBlackTreeDictionary(uniqueKeysWithValues: (0..<64).map { ($0, $0) })
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { copies[t].value[i] = nil }
        XCTAssertEqual(copies[t].value.count, 32)
        XCTAssertNil(copies[t].value[10])
      }
    }
  }

  func test_concurrentEraseBoundFromDictionaryCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeDictionary<Int, Int>>]
      do {
        let base = RedBlackTreeDictionary(uniqueKeysWithValues: (0..<64).map { ($0, $0) })
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertEqual(copies[t].value.erase(lowerBound(i))?.key, i) }
        XCTAssertEqual(copies[t].value.count, 32)
      }
    }
  }

  func test_concurrentRangeViewPopFirstFromDictionaryCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeDictionary<Int, Int>.SubSequence>]
      do {
        let base = RedBlackTreeDictionary(uniqueKeysWithValues: (0..<64).map { ($0, $0) })
        let view = base[lowerBound(0) ..< upperBound(63)]
        copies = (0..<8).map { _ in CopyBox(view) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertEqual(copies[t].value.popFirst()?.key, i) }
        XCTAssertEqual(copies[t].value.count, 32)
      }
    }
  }

  // 共有元を解放したあと、別々のコピーの値ビューで並行に入れ替える再現テスト。
  func test_concurrentMappedValuesSwapAtInDictionaryCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeDictionary<Int, Int>>]
      let first: RedBlackTreeDictionary<Int, Int>.Index
      let last: RedBlackTreeDictionary<Int, Int>.Index
      do {
        let base = RedBlackTreeDictionary(uniqueKeysWithValues: (0..<64).map { ($0, $0) })
        first = base.startIndex
        last = base.index(before: base.endIndex)
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        copies[t].value.values.swapAt(first, last)
        XCTAssertEqual(copies[t].value[0], 63)
        XCTAssertEqual(copies[t].value[63], 0)
      }
    }
  }
}
#endif

private final class CopyBox<Value>: @unchecked Sendable {
  var value: Value
  init(_ value: Value) { self.value = value }
}
