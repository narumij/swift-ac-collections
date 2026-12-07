//
//  SetRangeExpressionTests.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/02/14.
//

@testable import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetRangeViewTests: RedBlackTreeTestCase {

  func testUnboundedRangeView() {
    let set = RedBlackTreeSet(0 ..< 5)
    XCTAssertTrue(set.containsSubrange(...))

    let view = set[...]
    XCTAssertEqual(view.count, 5)
    XCTAssertEqual(view.first, 0)
    XCTAssertEqual(view.last, 4)
    XCTAssertEqual(Array(view), [0, 1, 2, 3, 4])
    XCTAssertEqual(view.reversed(), [4, 3, 2, 1, 0])
  }

  func testHalfOpenRangeView() {
    let set = RedBlackTreeSet(0 ..< 10)
    let lower = set.index(set.startIndex, offsetBy: 2)
    let upper = set.index(set.startIndex, offsetBy: 6)

    XCTAssertTrue(set.containsSubrange(lower._index ..< upper._index))

    let view = set[lower._index ..< upper._index]
    XCTAssertEqual(view.count, 4)
    XCTAssertEqual(view.first, 2)
    XCTAssertEqual(view.last, 5)
    XCTAssertEqual(Array(view), [2, 3, 4, 5])
    XCTAssertTrue(view.isElement(at: lower._index))
    XCTAssertTrue(view.isElement(at: set.index(before: upper)._index))
    XCTAssertFalse(view.isElement(at: set.startIndex._index))
    XCTAssertFalse(view.isElement(at: upper._index))
    XCTAssertFalse(view.isElement(at: set.endIndex._index))
    XCTAssertFalse(view.isEnd(view.startIndex))
    XCTAssertTrue(view.isEnd(view.endIndex))
    XCTAssertFalse(view.isEnd(set.endIndex._index))
  }

  func testEmptyViewRecognizesItsEndIndex() {
    let set = RedBlackTreeSet(0 ..< 5)
    let index = set.index(set.startIndex, offsetBy: 2)
    let view = set[index._index ..< index._index]

    XCTAssertFalse(view.isElement(at: index._index))
    XCTAssertTrue(view.isEnd(view.startIndex))
    XCTAssertTrue(view.isEnd(view.endIndex))
  }

  func testClosedRangeView() {
    let set = RedBlackTreeSet(0 ..< 10)
    let lower = set.index(set.startIndex, offsetBy: 2)
    let upper = set.index(set.startIndex, offsetBy: 5)

    let view = set[lower._index ... upper._index]
    XCTAssertEqual(view.count, 4)
    XCTAssertEqual(view.first, 2)
    XCTAssertEqual(view.last, 5)
    XCTAssertEqual(Array(view), [2, 3, 4, 5])
  }

  func testPartialRanges() {
    let set = RedBlackTreeSet(0 ..< 6)
    let upper = set.index(set.startIndex, offsetBy: 3)
    let lower = set.index(set.startIndex, offsetBy: 3)

    let toView = set[..<upper._index]
    XCTAssertEqual(Array(toView), [0, 1, 2])

    let throughView = set[...upper._index]
    XCTAssertEqual(Array(throughView), [0, 1, 2, 3])

    let fromView = set[lower._index...]
    XCTAssertEqual(Array(fromView), [3, 4, 5])
  }

  func testSubscriptModifyPopFirst() {
    var set = RedBlackTreeSet(0 ..< 6)
    let lower = set.index(set.startIndex, offsetBy: 1)
    let upper = set.index(set.startIndex, offsetBy: 5)

    let removed = set[lower._index ..< upper._index].popFirst()
    XCTAssertEqual(removed, 1)
    XCTAssertEqual(Array(set), [0, 2, 3, 4, 5])
  }

  func testSubscriptModifyRemoveFirst() {
    var set = RedBlackTreeSet(0 ..< 6)
    let lower = set.index(set.startIndex, offsetBy: 1)
    let upper = set.index(set.startIndex, offsetBy: 5)

    let removed = set[lower._index ..< upper._index].removeFirst()
    XCTAssertEqual(removed, 1)
    XCTAssertEqual(Array(set), [0, 2, 3, 4, 5])
  }

  func testSubscriptModifyRemoveLast() {
    var set = RedBlackTreeSet(0 ..< 6)
    let lower = set.index(set.startIndex, offsetBy: 1)
    let upper = set.index(set.startIndex, offsetBy: 5)

    let removed = set[lower._index ..< upper._index].removeLast()
    XCTAssertEqual(removed, 4)
    XCTAssertEqual(Array(set), [0, 1, 2, 3, 5])
  }

  func testSubscriptModifyErase() {
    var set = RedBlackTreeSet(0 ..< 8)
    let lower = set.index(set.startIndex, offsetBy: 2)
    let upper = set.index(set.startIndex, offsetBy: 6)

    set[lower._index ..< upper._index].erase()
    XCTAssertEqual(Array(set), [0, 1, 6, 7])
  }

  func testSubscriptModifyEraseWhere() {
    var set = RedBlackTreeSet(0 ..< 8)
    let lower = set.index(set.startIndex, offsetBy: 1)
    let upper = set.index(set.startIndex, offsetBy: 7)

    set[lower._index ..< upper._index].erase { $0 % 2 == 0 }
    XCTAssertEqual(Array(set), [0, 1, 3, 5, 7])
  }

  func testSubscriptModifyUnboundedPopFirst() {
    var set = RedBlackTreeSet(0 ..< 5)
    let removed = set[...].popFirst()
    XCTAssertEqual(removed, 0)
    XCTAssertEqual(Array(set), [1, 2, 3, 4])
  }

  func testEraseRangeWhereFromSet() {
    var set = RedBlackTreeSet(0 ..< 8)
    let lower = set.index(set.startIndex, offsetBy: 1)
    let upper = set.index(set.startIndex, offsetBy: 7)

    set.erase(lower._index ..< upper._index) { $0 % 2 == 0 }
    XCTAssertEqual(Array(set), [0, 1, 3, 5, 7])
  }

  func testEraseUnboundedRange() {
    var set = RedBlackTreeSet(0 ..< 3)
    set.erase(...)
    XCTAssertTrue(set.isEmpty)
  }

  func testEraseUnboundedRange2() {
    var set = RedBlackTreeSet(0 ..< 3)
    set[...].erase()
    XCTAssertTrue(set.isEmpty)
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(set._copyCount, 0)
    #endif
  }

  func testEraseRange() {
    var set = RedBlackTreeSet(0 ..< 8)
    let lower = set.index(set.startIndex, offsetBy: 2)
    let upper = set.index(set.startIndex, offsetBy: 6)

    set.erase(lower._index ..< upper._index)
    XCTAssertEqual(Array(set), [0, 1, 6, 7])
  }

  func testEraseRangeWithPredicate() {
    var set = RedBlackTreeSet(0 ..< 8)
    let lower = set.index(set.startIndex, offsetBy: 1)
    let upper = set.index(set.startIndex, offsetBy: 7)

    set.erase(lower._index ..< upper._index) { $0 % 2 == 0 }
    XCTAssertEqual(Array(set), [0, 1, 3, 5, 7])
  }

  func testEraseRangeFromDifferentTreeMutatesTargetAfterCoWMatch() {
    let source = RedBlackTreeSet(0 ..< 8)
    var target = RedBlackTreeSet(100 ..< 108)
    let lower = source.index(source.startIndex, offsetBy: 2)
    let upper = source.index(source.startIndex, offsetBy: 6)

    target.erase(lower._index ..< upper._index)
    // CoW救済方針の都合、これを落とすことが出来ない

    XCTAssertEqual(Array(source), [0, 1, 2, 3, 4, 5, 6, 7])
    XCTAssertEqual(Array(target), [100, 101, 106, 107])
  }

  func testIndexRangeIsValid() {
    let set = RedBlackTreeSet(0 ..< 8)
    let range = set.equalRange(3)
    XCTAssertTrue(set.containsSubrange(range))
    XCTAssertEqual(Array(set[range]), [3])
  }

  func testSubscriptModifyIndexRangeErase() {
    var set = RedBlackTreeSet(0 ..< 8)
    let range = set.equalRange(3)

    set[range].erase()
    XCTAssertEqual(Array(set), [0, 1, 2, 4, 5, 6, 7])
  }

  func testEraseIndexRange() {
    var set = RedBlackTreeSet(0 ..< 8)
    let range = set.equalRange(3)

    set.erase(range)
    XCTAssertEqual(Array(set), [0, 1, 2, 4, 5, 6, 7])
  }

  func testEraseIndexRangeWithPredicate() {
    var set = RedBlackTreeSet(0 ..< 8)
    let range = set.equalRange(3)

    set.erase(range) { $0 == 3 }
    XCTAssertEqual(Array(set), [0, 1, 2, 4, 5, 6, 7])
  }

  func testEqualRange() {
    let set = RedBlackTreeSet([0, 1, 1, 2, 3, 4, 5])
    XCTAssertEqual(Array(set[set.equalRange(1)]), [1])
  }

  func testElementRangeViewsCompareByTheirElements() {
    let lhs = RedBlackTreeSet(0 ..< 6)
    let rhs = RedBlackTreeSet(3 ..< 9)

    XCTAssertEqual(lhs[3 ..< 6], rhs[3 ..< 6])
    XCTAssertNotEqual(lhs[2 ..< 6], rhs[3 ..< 6])
    XCTAssertTrue(lhs[2 ..< 6] < rhs[3 ..< 6])
    XCTAssertTrue(lhs[3 ..< 6] < rhs[3 ..< 7])
  }

  /// 区間の下端が上端より後ろにある不正な範囲でも、reversed()が無限ループやメモリエラーを起こさず空を返すこと
  func testReversedOnInvertedRangeReturnsEmptyWithoutInfiniteLoop() {
    let set = RedBlackTreeSet<Int>(0 ..< 100)

    XCTAssertEqual(set[lowerBound(50) ... upperBound(10)].reversed() + [], [])
    XCTAssertEqual(set[end() ... start()] + [], [])
  }

}
