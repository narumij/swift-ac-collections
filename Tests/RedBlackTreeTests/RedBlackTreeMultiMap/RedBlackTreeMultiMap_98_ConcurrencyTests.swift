import Foundation
import RedBlackTreeCollections
import XCTest

// 共有したMultiMapを複数スレッドが同時に読んでも、各スレッドが正しい要素を得ること。
// データ競合の検出はThread Sanitizerで行う。通常版の取得経路では警告が残るため、
// 実験経路（ENABLE_EXPERIMENTAL_TSAN_SAFE）でだけコンパイルする。
// `swift test --sanitize=thread -Xswiftc -DENABLE_EXPERIMENTAL_TSAN_SAFE --filter RedBlackTreeMultiMapConcurrencyTests`
#if ENABLE_EXPERIMENTAL_TSAN_SAFE
final class RedBlackTreeMultiMapConcurrencyTests: RedBlackTreeTestCase {

  private func makeShared() -> RedBlackTreeMultiMap<Int, Int> {
    RedBlackTreeMultiMap(keysWithValues: (0..<64).map { ($0 % 8, $0) })
  }

  func test_sharedMultiMap_concurrentIndexTraversal_preservesElements() {
    let expected = makeShared().map { [$0.key, $0.value] }
    for _ in 0..<5 {
      let shared = makeShared()
      DispatchQueue.concurrentPerform(iterations: 8) { _ in
        var pairs: [[Int]] = []
        var index = shared.startIndex
        while index != shared.endIndex {
          let element = shared[index]
          pairs.append([element.key, element.value])
          index = shared.index(after: index)
        }
        XCTAssertEqual(pairs, expected)
      }
    }
  }

  func test_sharedMultiMap_readsWhileCopiesMutate_preservesOriginal() {
    for _ in 0..<5 {
      let shared = makeShared()
      DispatchQueue.concurrentPerform(iterations: 8) { thread in
        if thread % 2 == 0 {
          var copy = shared
          // 容量指定あり・なしの両方で、共有元からのコピーを確かめる。
          if thread == 0 { copy.reserveCapacity(128) }
          copy.insert(key: thread, value: -1)
          XCTAssertEqual(copy.count(forKey: thread), 9)
        } else {
          XCTAssertEqual(shared.count(forKey: thread), 8)
          XCTAssertEqual(
            shared[shared.equalRange(thread)].map(\.value),
            Array(stride(from: thread, to: 64, by: 8)))
        }
      }
      XCTAssertEqual(shared.count, 64)
    }
  }
}
#endif
