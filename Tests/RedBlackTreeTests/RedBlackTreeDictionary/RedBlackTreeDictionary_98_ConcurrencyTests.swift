import Foundation
import RedBlackTreeCollections
import XCTest

// 共有したDictionaryを複数スレッドが同時に読んでも、各スレッドが正しい要素を得ること。
// データ競合の検出はThread Sanitizerで行う。通常版の取得経路では警告が残るため、
// 実験経路（ENABLE_EXPERIMENTAL_TSAN_SAFE）でだけコンパイルする。
// `swift test --sanitize=thread -Xswiftc -DENABLE_EXPERIMENTAL_TSAN_SAFE --filter RedBlackTreeDictionaryConcurrencyTests`
#if ENABLE_EXPERIMENTAL_TSAN_SAFE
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
#endif
