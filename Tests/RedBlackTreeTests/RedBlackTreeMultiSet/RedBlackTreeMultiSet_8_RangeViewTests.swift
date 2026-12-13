import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiSetRangeViewTests: RedBlackTreeTestCase {

  func test_unboundedRangeView_containsEveryPosition() {
    let multiset = RedBlackTreeMultiSet([0, 1, 1, 2, 3, 4])
    let view = multiset[...]

    XCTAssertTrue(multiset.containsSubrange(...))
    XCTAssertEqual(Array(view), [0, 1, 1, 2, 3, 4])
    XCTAssertEqual(Array(view.reversed()), [4, 3, 2, 1, 1, 0])
  }

  func test_boundedRangeView_preservesDuplicatePositions() {
    let multiset = RedBlackTreeMultiSet([0, 1, 1, 1, 2, 3])
    let lower = multiset.index(multiset.startIndex, offsetBy: 2)
    let upper = multiset.index(multiset.startIndex, offsetBy: 4)
    let view = multiset[lower ..< upper]

    XCTAssertTrue(multiset.containsSubrange(lower ..< upper))
    XCTAssertEqual(Array(view), [1, 1])
    XCTAssertFalse(view.isElement(at: multiset.index(before: lower)))
    XCTAssertTrue(view.isElement(at: lower))
    XCTAssertTrue(view.isElement(at: multiset.index(after: lower)))
    XCTAssertFalse(view.isElement(at: upper))
  }

  func test_emptyRangeView_recognizesItsOwnEnd() {
    let multiset = RedBlackTreeMultiSet([0, 1, 1, 2])
    let index = multiset.index(multiset.startIndex, offsetBy: 2)
    let view = multiset[index ..< index]

    XCTAssertTrue(view.isEmpty)
    XCTAssertFalse(view.isElement(at: index))
    XCTAssertTrue(view.isEnd(view.startIndex))
    XCTAssertTrue(view.isEnd(view.endIndex))
  }

  func test_closedAndPartialRangeViews_useIndexBounds() {
    let multiset = RedBlackTreeMultiSet([0, 1, 1, 2, 3, 4])
    let lower = multiset.index(multiset.startIndex, offsetBy: 1)
    let upper = multiset.index(multiset.startIndex, offsetBy: 3)

    XCTAssertEqual(Array(multiset[lower ... upper]), [1, 1, 2])
    XCTAssertEqual(Array(multiset[..<upper]), [0, 1, 1])
    XCTAssertEqual(Array(multiset[...upper]), [0, 1, 1, 2])
    XCTAssertEqual(Array(multiset[upper...]), [2, 3, 4])
  }

  func test_mutatingRangeView_removesOnlyMemberInsideView() {
    var multiset = RedBlackTreeMultiSet([0, 1, 1, 2, 3, 4])
    let lower = multiset.index(multiset.startIndex, offsetBy: 1)
    let upper = multiset.index(multiset.startIndex, offsetBy: 5)

    XCTAssertEqual(multiset[lower ..< upper].popFirst(), 1)

    XCTAssertEqual(Array(multiset), [0, 1, 2, 3, 4])
  }

  func test_eraseRangeAndPredicate_modifyOnlySelectedPositions() {
    var multiset = RedBlackTreeMultiSet([0, 1, 1, 2, 3, 4, 5])
    let lower = multiset.index(multiset.startIndex, offsetBy: 1)
    let upper = multiset.index(multiset.startIndex, offsetBy: 6)

    multiset.erase(lower ..< upper) { $0.isMultiple(of: 2) }
    XCTAssertEqual(Array(multiset), [0, 1, 1, 3, 5])

    multiset[multiset.equalRange(1)].erase()
    XCTAssertEqual(Array(multiset), [0, 3, 5])
  }

  func test_containsSubrange_acceptsEqualRangeIndexRangeValue() {
    let multiset = RedBlackTreeMultiSet([0, 1, 1, 2])

    XCTAssertTrue(multiset.containsSubrange(multiset.equalRange(1)))
  }

  func test_unboundedRangeViewModify_mutatesThroughTheSubscript() {
    var multiset = RedBlackTreeMultiSet([0, 1, 2])

    XCTAssertEqual(multiset[...].popFirst(), 0)
    XCTAssertEqual(Array(multiset), [1, 2])
  }

  func test_eraseUnboundedRange_removesEveryMember() {
    var multiset = RedBlackTreeMultiSet([0, 1, 1, 2])

    multiset.erase(...)

    XCTAssertTrue(multiset.isEmpty)
  }
}

extension RedBlackTreeMultiSetRangeViewTests {
  /// 同じキーの並びの中で前後が逆になった境界式は、空のビューになること。
  /// 多重系だけが通る、同値キーを木の位置で比べ直す経路を確かめる。
  func test_invertedBoundRangeWithinEqualKeys_isEmpty() {
    typealias Bound = RedBlackTreeBoundExpression<Int>
    let multiset: RedBlackTreeMultiSet = [0, 1, 1, 1, 2]
    let view = multiset[
      Bound.lowerBound(1).advanced(by: 2)
        ..< Bound.lowerBound(1).advanced(by: 1)
    ]
    XCTAssertTrue(view.isEmpty)
    XCTAssertEqual(Array(view), [])
    XCTAssertEqual(Array(view.reversed()), [])
  }
}

extension RedBlackTreeMultiSetRangeViewTests {

  func test_multiSet_popFirst_insideEquivalentGroup_removesFirstMemberOfView() {
    struct Member: Comparable {
      let key: Int
      let label: String
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.key < rhs.key }
    }
    let original = RedBlackTreeMultiSet([
      Member(key: 1, label: "1"), Member(key: 2, label: "2a"),
      Member(key: 2, label: "2b"), Member(key: 2, label: "2c"),
      Member(key: 3, label: "3"),
    ])
    var copy = original
    let lower = copy.index(copy.startIndex, offsetBy: 2)
    let upper = copy.index(before: copy.endIndex)

    let removed = copy[lower ..< upper].popFirst()

    XCTAssertEqual(removed?.label, "2b")
    XCTAssertEqual(copy.map(\.label), ["1", "2a", "2c", "3"])
    XCTAssertEqual(original.map(\.label), ["1", "2a", "2b", "2c", "3"])
  }

  func test_multiSet_rangeEraseReturnsSurvivingEquivalentMember() {
    let original = RedBlackTreeMultiSet(["a", "b", "c", "d"].map { LabeledKey(order: 1, label: $0) })
    let range = original.index(after: original.startIndex) ..< original.index(before: original.endIndex)
    var copy = original
    let next = copy[range].erase()

    XCTAssertEqual(copy.map(\.label), ["a", "d"])
    XCTAssertEqual(copy[next].label, "d")
    XCTAssertEqual(original.map(\.label), ["a", "b", "c", "d"])
  }

  func test_multiSet_viewRecognizesOldIndicesAfterPopFirst() {
    let source = RedBlackTreeMultiSet(["a", "b", "c", "d", "e"].map { LabeledKey(order: 1, label: $0) })
    let lower = source.index(after: source.startIndex)
    let survivor = source.index(after: lower)
    let upper = source.index(before: source.endIndex)
    var view = source[lower ..< upper]

    XCTAssertEqual(view.popFirst()?.label, "b")
    XCTAssertEqual(view.map(\.label), ["c", "d"])
    XCTAssertTrue(view.isElement(at: survivor))
    XCTAssertFalse(view.isElement(at: lower))
    XCTAssertFalse(view.isElement(at: upper))
    XCTAssertTrue(view.isEnd(upper))
    XCTAssertFalse(view.isEnd(source.endIndex))
    XCTAssertEqual(source[upper].label, "e")
    XCTAssertEqual(source.map(\.label), ["a", "b", "c", "d", "e"])
  }

  func test_multiSet_emptyViewAfterRemovingEntireRangeByCountFromEitherEnd() {
    let source = RedBlackTreeMultiSet(["a", "b", "c", "d"].map { LabeledKey(order: 1, label: $0) })
    let range = source.index(after: source.startIndex) ..< source.index(before: source.endIndex)
    for fromFront in [true, false] {
      var copy = source
      var view = source[range]
      if fromFront {
        copy[range].removeFirst(2)
        view.removeFirst(2)
      } else {
        copy[range].removeLast(2)
        view.removeLast(2)
      }
      XCTAssertEqual(copy.map(\.label), ["a", "d"])
      XCTAssertTrue(view.isEmpty)
      XCTAssertEqual(view.startIndex, view.endIndex)
    }
    XCTAssertEqual(source.map(\.label), ["a", "b", "c", "d"])
  }

  func test_multiSet_rangesCompareInteriorWhenEndpointsAndCountMatch() {
    let set: RedBlackTreeMultiSet = [0, 1, 1, 2, 2, 3]
    let first = set.lowerBound(1)
    let last = set.lowerBound(3)
    let left = set[first ..< set.index(before: last)]
    let right = set[set.index(after: first) ..< last]

    XCTAssertNotEqual(left, right)
    XCTAssertLessThan(left, right)
    XCTAssertFalse(right < left)
  }
}
