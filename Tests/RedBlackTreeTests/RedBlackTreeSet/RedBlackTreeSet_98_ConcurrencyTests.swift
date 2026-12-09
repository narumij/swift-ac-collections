import Foundation
import RedBlackTreeCollections
import XCTest

// 別スレッドへ渡したIndexと、元の木の解放が重なっても競合しないこと。
// データ競合の検出はThread Sanitizerで行う。
// `swift test --sanitize=thread --filter RedBlackTreeSetConcurrencyTests`
final class RedBlackTreeSetConcurrencyTests: RedBlackTreeTestCase {}

private final class SetBox: @unchecked Sendable {
  var set: RedBlackTreeSet<Int>?
}

extension RedBlackTreeSetConcurrencyTests {

  func test_indexDescription_whileOriginalTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let index = box.set!.startIndex
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          _ = index.description
          _ = index.debugDescription
        }
      }
    }
  }

  func test_indexValidation_onCopy_whileOriginalTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let index = box.set!.startIndex
      let end = box.set!.endIndex
      var other = box.set!
      other.insert(16)  // CoWで分離し、元の木を解放できる状態にする。
      let copy = other
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          XCTAssertTrue(copy.isElement(at: index))
          XCTAssertTrue(copy.isEnd(end))
        }
      }
    }
  }

  func test_indexRangeDescription_whileOriginalTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let range = box.set!.equalRange(8)
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          _ = range.description
          _ = range.debugDescription
        }
      }
    }
  }

  func test_indexRangeExpressionDescription_whileOriginalTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let expression = box.set!.startIndex ..< box.set!.endIndex
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          _ = expression.description
          _ = expression.debugDescription
        }
      }
    }
  }
}

#if ENABLE_EXPERIMENTAL_TSAN_SAFE
extension RedBlackTreeSetConcurrencyTests {

  func test_sharedSet_concurrentIndexTraversal_preservesElements() {
    for _ in 0..<5 {
      let shared = RedBlackTreeSet(0..<64)
      DispatchQueue.concurrentPerform(iterations: 8) { _ in
        var values: [Int] = []
        var index = shared.startIndex
        while index != shared.endIndex {
          values.append(shared[index])
          index = shared.index(after: index)
        }
        XCTAssertEqual(values, Array(0..<64))
      }
    }
  }

  func test_sharedSet_readsWhileCopiesMutate_preservesOriginal() {
    for _ in 0..<5 {
      let shared = RedBlackTreeSet(0..<64)
      DispatchQueue.concurrentPerform(iterations: 8) { thread in
        if thread % 2 == 0 {
          var copy = shared
          // 容量指定あり・なしの両方で、共有元からのコピーを確かめる。
          if thread == 0 { copy.reserveCapacity(128) }
          copy.insert(1000 + thread)
          XCTAssertEqual(Array(copy), Array(0..<64) + [1000 + thread])
        } else {
          XCTAssertTrue(shared.contains(thread))
          XCTAssertEqual(shared.count, 64)
        }
      }
      XCTAssertEqual(Array(shared), Array(0..<64))
    }
  }
}
#endif
