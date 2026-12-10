import Foundation
import RedBlackTreeCollections
import XCTest

// 共有したMultiSetを複数スレッドが同時に読んでも、各スレッドが正しい要素を得ること。
// データ競合の検出はThread Sanitizerで行う。通常版の取得経路では警告が残るため、
// 共有した木を並行して読むテストは既定の経路でだけ実行する。
// `swift test --sanitize=thread --filter RedBlackTreeMultiSetConcurrencyTests`
#if !ENABLE_UNSAFE_LAZY_DETACH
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
#endif
