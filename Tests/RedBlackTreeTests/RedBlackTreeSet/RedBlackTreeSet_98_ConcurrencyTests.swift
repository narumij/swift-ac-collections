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
