import RedBlackTreeCollections
import XCTest

final class RedBlackTreeCommonIndexSequenceTests: RedBlackTreeTestCase {

  func test_negativeOffset_stopsAtLimitOnlyWhenCrossingIt() {
    func check<Index: Equatable>(
      _ start: Index,
      after: (Index) -> Index,
      index: (Index, Int, Index) -> Index?,
      formIndex: (inout Index, Int, Index) -> Bool
    ) {
      let limit = after(start)
      let middle = after(limit)
      let last = after(middle)

      XCTAssertEqual(index(last, -1, limit), middle)
      XCTAssertEqual(index(last, -2, limit), limit)
      XCTAssertNil(index(last, -3, limit))
      XCTAssertEqual(index(middle, -1, last), limit)

      var position = last
      XCTAssertTrue(formIndex(&position, -1, limit))
      XCTAssertEqual(position, middle)
      position = last
      XCTAssertTrue(formIndex(&position, -2, limit))
      XCTAssertEqual(position, limit)
      position = last
      XCTAssertFalse(formIndex(&position, -3, limit))
      XCTAssertEqual(position, limit)
      position = middle
      XCTAssertTrue(formIndex(&position, -1, last))
      XCTAssertEqual(position, limit)
    }

    let set = RedBlackTreeSet([0, 1, 2, 3])
    check(
      set.startIndex, after: set.index(after:),
      index: set.index(_:offsetBy:limitedBy:),
      formIndex: set.formIndex(_:offsetBy:limitedBy:)
    )
    let multiset = RedBlackTreeMultiSet([0, 1, 1, 2])
    check(
      multiset.startIndex, after: multiset.index(after:),
      index: multiset.index(_:offsetBy:limitedBy:),
      formIndex: multiset.formIndex(_:offsetBy:limitedBy:)
    )
    let dictionary: RedBlackTreeDictionary<Int, Int> = [0: 0, 1: 1, 2: 2, 3: 3]
    check(
      dictionary.startIndex, after: dictionary.index(after:),
      index: dictionary.index(_:offsetBy:limitedBy:),
      formIndex: dictionary.formIndex(_:offsetBy:limitedBy:)
    )
    let map: RedBlackTreeMultiMap<Int, Int> = [(0, 0), (1, 1), (1, 2), (2, 3)]
    check(
      map.startIndex, after: map.index(after:),
      index: map.index(_:offsetBy:limitedBy:),
      formIndex: map.formIndex(_:offsetBy:limitedBy:)
    )
  }

  func test_emptyRangesAreValidSubranges() {
    let set = RedBlackTreeSet<Int>()
    XCTAssertTrue(set.containsSubrange(...))
    XCTAssertTrue(set.containsSubrange(set.equalRange(1)))
    XCTAssertTrue(set.containsSubrange(set.endIndex ..< set.endIndex))

    let multiset = RedBlackTreeMultiSet<Int>()
    XCTAssertTrue(multiset.containsSubrange(...))
    XCTAssertTrue(multiset.containsSubrange(multiset.equalRange(1)))
    XCTAssertTrue(multiset.containsSubrange(multiset.endIndex ..< multiset.endIndex))

    let dictionary = RedBlackTreeDictionary<Int, Int>()
    XCTAssertTrue(dictionary.containsSubrange(...))
    XCTAssertTrue(dictionary.containsSubrange(dictionary.equalRange(1)))
    XCTAssertTrue(dictionary.containsSubrange(dictionary.endIndex ..< dictionary.endIndex))

    let map = RedBlackTreeMultiMap<Int, Int>()
    XCTAssertTrue(map.containsSubrange(...))
    XCTAssertTrue(map.containsSubrange(map.equalRange(1)))
    XCTAssertTrue(map.containsSubrange(map.endIndex ..< map.endIndex))

    let nonempty: RedBlackTreeSet = [1, 3]
    XCTAssertTrue(nonempty.containsSubrange(nonempty.equalRange(2)))
  }

  func test_rangeDirectionMattersWithinEquivalentGroup() {
    let set: RedBlackTreeMultiSet = [1, 1]
    let second = set.index(after: set.startIndex)
    XCTAssertTrue(set.containsSubrange(set.startIndex ..< second))
    XCTAssertFalse(set.containsSubrange(second ..< set.startIndex))

    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b")]
    let last = map.index(after: map.startIndex)
    XCTAssertTrue(map.containsSubrange(map.startIndex ..< last))
    XCTAssertFalse(map.containsSubrange(last ..< map.startIndex))
  }

  func test_unlimitedNegativeOffsetMovesBackTwoPositionsFromEnd() {
    func check<Index: Equatable>(
      _ end: Index,
      before: (Index) -> Index,
      formIndex: (inout Index, Int) -> Void
    ) {
      var position = end
      formIndex(&position, -2)
      XCTAssertEqual(position, before(before(end)))
    }

    let set: RedBlackTreeSet = [1, 2, 3]
    let multiset: RedBlackTreeMultiSet = [1, 2, 2, 3]
    let dictionary: RedBlackTreeDictionary = [1: 1, 2: 2, 3: 3]
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 1), (2, 2), (2, 3), (3, 4)]
    check(set.endIndex, before: set.index(before:), formIndex: set.formIndex(_:offsetBy:))
    check(multiset.endIndex, before: multiset.index(before:), formIndex: multiset.formIndex(_:offsetBy:))
    check(dictionary.endIndex, before: dictionary.index(before:), formIndex: dictionary.formIndex(_:offsetBy:))
    check(map.endIndex, before: map.index(before:), formIndex: map.formIndex(_:offsetBy:))
  }

  func test_bounds_distanceIsNegativeWhenMovingBackward() {
    let set: RedBlackTreeSet = [0, 1, 2, 3]
    let dictionary: RedBlackTreeDictionary = [0: "z", 1: "a", 2: "b", 3: "c"]
    let multiSet: RedBlackTreeMultiSet = [0, 1, 1, 1, 3]
    let map = makeBoundTestMap()

    XCTAssertEqual(set.distance(from: .end, to: .first(1)), -3)
    XCTAssertEqual(dictionary.distance(from: .end, to: .first(1)), -3)
    XCTAssertEqual(multiSet.distance(from: .upperBound(1), to: .first(1)), -3)
    XCTAssertEqual(map.distance(from: .upperBound(1), to: .first(1)), -3)
  }
}
