import RedBlackTreeCollections
import XCTest

final class RedBlackTreeCommonRangeViewTests: RedBlackTreeTestCase {

  func test_valueRangeSubscripts_duplicateUpperBound() {
    let set = RedBlackTreeMultiSet([1, 2, 2, 3])
    XCTAssertEqual(Array(set[1 ..< 2]), [1])
    XCTAssertEqual(Array(set[1 ... 2]), [1, 2, 2])

    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c"), (3, "d")]
    XCTAssertEqual(map[1 ..< 2].map(\.value), ["a"])
    XCTAssertEqual(map[1 ... 2].map(\.value), ["a", "b", "c"])
  }

  func test_rangeViews_sharingOneEndpoint_compareByContents() {
    func check<View: Comparable>(_ prefix: View, _ whole: View, _ suffix: View) {
      XCTAssertNotEqual(prefix, whole)
      XCTAssertLessThan(prefix, whole)
      XCTAssertNotEqual(whole, suffix)
      XCTAssertLessThan(whole, suffix)
    }

    let set = RedBlackTreeSet([1, 2, 3])
    check(set[..<set.find(3)], set[...], set[set.find(2)...])

    let dictionary: RedBlackTreeDictionary<Int, Int> = [1: 10, 2: 20, 3: 30]
    check(dictionary[..<dictionary.find(3)], dictionary[...], dictionary[dictionary.find(2)...])
  }

  func test_rangeViews_removeAllWhere_removesOnlyMatchesWithinBounds() {
    var set = RedBlackTreeSet([0, 2, 3, 4, 6])
    let range = set.find(2) ..< set.find(6)
    set[range].removeAll { $0.isMultiple(of: 2) }
    XCTAssertEqual(Array(set), [0, 3, 6])

    var dictionary: RedBlackTreeDictionary<Int, Int> = [1: 0, 2: 0, 3: 1, 4: 0, 5: 0]
    let bounds = dictionary.find(2) ..< dictionary.find(5)
    dictionary[bounds].removeAll { $0.value == 0 }
    XCTAssertEqual(dictionary, [1: 0, 3: 1, 5: 0])
  }

  func test_partialKeyRanges_includeOrExcludeTheEntireBoundaryGroup() {
    let set: RedBlackTreeSet = [1, 2, 3]
    XCTAssertEqual(Array(set[2...]), [2, 3])
    XCTAssertEqual(Array(set[..<2]), [1])
    XCTAssertEqual(Array(set[...2]), [1, 2])

    let multiset: RedBlackTreeMultiSet = [1, 2, 2, 3]
    XCTAssertEqual(Array(multiset[2...]), [2, 2, 3])
    XCTAssertEqual(Array(multiset[..<2]), [1])
    XCTAssertEqual(Array(multiset[...2]), [1, 2, 2])

    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c"), (3, "d")]
    XCTAssertEqual(map[2...].map(\.value), ["b", "c", "d"])
    XCTAssertEqual(map[..<2].map(\.value), ["a"])
    XCTAssertEqual(map[...2].map(\.value), ["a", "b", "c"])
  }

  func test_partialViews_sortedAndReversedRespectPositionsWithinEquivalentGroup() {
    let map: RedBlackTreeMultiMap<Int, Int> = [(0, 0), (1, 4), (1, 3), (1, 2), (1, 1), (2, 0)]
    let lower = map.index(after: map.lowerBound(1))
    let upper = map.index(before: map.upperBound(1))
    let view = map[lower ..< upper]
    let sorted = view.sorted()
    XCTAssertEqual(sorted.map(\.key), [1, 1])
    XCTAssertEqual(sorted.map(\.value), [3, 2])
    XCTAssertEqual(view.reversed().map(\.value), [2, 3])

    let set = RedBlackTreeMultiSet(["d", "c", "b", "a"].map { LabeledKey(order: 1, label: $0) })
    let middle = set[set.index(after: set.startIndex) ..< set.index(before: set.endIndex)]
    XCTAssertEqual(middle.sorted().map(\.label), ["c", "b"])
    XCTAssertEqual(middle.reversed().map(\.label), ["b", "c"])
  }

  func test_views_removeAllPropagatesThrowAfterFirstMatch() {
    struct Stop: Error {}
    var visited: [Int] = []
    func remove(_ value: Int) throws -> Bool {
      visited.append(value)
      if value == 3 { throw Stop() }
      return value == 2
    }

    let set: RedBlackTreeSet = [1, 2, 3, 4, 5]
    var setCopy = set
    let keys = set.find(2) ..< set.find(5)
    XCTAssertThrowsError(try setCopy[keys].removeAll(where: remove)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(visited, [2, 3])
    XCTAssertEqual(setCopy.first, 1)
    XCTAssertEqual(setCopy.last, 5)
    XCTAssertEqual(Array(set), [1, 2, 3, 4, 5])

    visited = []
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 1), (1, 2), (1, 3), (1, 4), (1, 5)]
    var mapCopy = map
    let range = map.index(after: map.startIndex) ..< map.index(before: map.endIndex)
    XCTAssertThrowsError(try mapCopy[range].removeAll { try remove($0.value) }) {
      XCTAssertTrue($0 is Stop)
    }
    XCTAssertEqual(visited, [2, 3])
    XCTAssertEqual(mapCopy.first?.value, 1)
    XCTAssertEqual(mapCopy.last?.value, 5)
    XCTAssertEqual(map.map(\.value), [1, 2, 3, 4, 5])

    visited = []
    let grouped: RedBlackTreeMultiMap<Int, Int> = [(1, 1), (2, 2), (2, 3), (2, 4), (3, 5)]
    var copy = grouped
    XCTAssertThrowsError(try copy[2].removeAll(where: remove)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(visited, [2, 3])
    XCTAssertEqual(Array(copy[1]), [1])
    XCTAssertEqual(Array(copy[3]), [5])
    XCTAssertEqual(grouped.map(\.value), [1, 2, 3, 4, 5])
  }

  func test_viewComparisonsKeepFirstElementOfSinglePassInput() {
    let empty = RedBlackTreeSet<Int>()[...]
    let keys = RedBlackTreeSet([1, 2])[...]
    XCTAssertFalse(empty.elementsEqual(SinglePassSequence([1])))
    XCTAssertTrue(empty.lexicographicallyPrecedes(SinglePassSequence([1])))
    XCTAssertTrue(keys.elementsEqual(SinglePassSequence([1, 2])))
    XCTAssertFalse(keys.lexicographicallyPrecedes(SinglePassSequence([1, 2])))

    let emptyPairs = RedBlackTreeDictionary<Int, Int>()[...]
    let dictionary: RedBlackTreeDictionary = [1: 0, 2: 9]
    let first = [(key: 1, value: 0)]
    let pairs = [(key: 1, value: 0), (key: 2, value: 9)]
    XCTAssertFalse(emptyPairs.elementsEqual(SinglePassSequence(first)))
    XCTAssertTrue(emptyPairs.lexicographicallyPrecedes(SinglePassSequence(first)))
    XCTAssertTrue(dictionary[...].elementsEqual(SinglePassSequence(pairs)))
    XCTAssertFalse(dictionary[...].lexicographicallyPrecedes(SinglePassSequence(pairs)))

    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 1), (1, 2)]
    XCTAssertFalse(map[0].elementsEqual(SinglePassSequence([1])))
    XCTAssertTrue(map[0].lexicographicallyPrecedes(SinglePassSequence([1])))
    XCTAssertTrue(map[1].elementsEqual(SinglePassSequence([1, 2])))
    XCTAssertFalse(map[1].lexicographicallyPrecedes(SinglePassSequence([1, 2])))
  }

  func test_distinctRangesOfSameTreeCompareEqualWhenContentsMatch() {
    let multi: RedBlackTreeMultiSet = [1, 1, 1, 1]
    let i = multi.index(multi.startIndex, offsetBy: 2)
    XCTAssertEqual(multi[..<i], multi[i...])
    XCTAssertFalse(multi[..<i] < multi[i...])
    XCTAssertFalse(multi[i...] < multi[..<i])

    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (1, 20), (1, 10), (1, 20)]
    let j = map.index(map.startIndex, offsetBy: 2)
    XCTAssertEqual(map[..<j], map[j...])
    XCTAssertFalse(map[..<j] < map[j...])
    XCTAssertFalse(map[j...] < map[..<j])
  }
}
