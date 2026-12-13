import RedBlackTreeCollections
import XCTest

final class RedBlackTreeCommonInitializationTests: RedBlackTreeTestCase {

  func test_grouping_preservesRepeatedValuesInInputOrderWithinEachKey() {
    let input = [12, 20, 11, 12, 13]
    let dictionary = RedBlackTreeDictionary(grouping: AnySequence(input), by: { $0 / 10 })
    let map = RedBlackTreeMultiMap(grouping: AnySequence(input), by: { $0 / 10 })

    XCTAssertEqual(dictionary.map(\.key), [1, 2])
    XCTAssertEqual(dictionary.map(\.value), [[12, 11, 12, 13], [20]])
    XCTAssertEqual(map.map(\.key), [1, 1, 1, 1, 2])
    XCTAssertEqual(map.map(\.value), [12, 11, 12, 13, 20])
  }

  func test_singlePassInitializationKeepsTheFirstElement() {
    let unique = SinglePassSequence([3, 1, 2, 1])
    XCTAssertEqual(Array(RedBlackTreeSet(unique)), [1, 2, 3])
    XCTAssertTrue(unique.isExhausted)
    XCTAssertEqual(unique.makeIteratorCount, 1)

    let multi = SinglePassSequence([3, 1, 2, 1])
    XCTAssertEqual(Array(RedBlackTreeMultiSet(multi)), [1, 1, 2, 3])
    XCTAssertTrue(multi.isExhausted)
    XCTAssertEqual(multi.makeIteratorCount, 1)
  }

  func test_rangeAtIntMaxIsEmptyOrSingletonDependingOnUpperBound() {
    XCTAssertTrue(RedBlackTreeSet(Int.max ..< Int.max).isEmpty)
    XCTAssertEqual(Array(RedBlackTreeSet(Int.max ... Int.max)), [Int.max])
    XCTAssertTrue(RedBlackTreeMultiSet(Int.max ..< Int.max).isEmpty)
    XCTAssertEqual(Array(RedBlackTreeMultiSet(Int.max ... Int.max)), [Int.max])
  }

  func test_reservedEmptyCopiesKeepCapacityWhenCleared() {
    func check<T: Hashable>(
      _ source: T, capacity: KeyPath<T, Int>, empty: KeyPath<T, Bool>,
      reserve: (inout T, Int) -> Void, clear: (inout T) -> Void,
      identical: (T, T) -> Bool
    ) {
      let initial = source[keyPath: capacity]
      XCTAssertGreaterThanOrEqual(initial, 33)
      XCTAssertTrue(source[keyPath: empty])
      var copy = source
      clear(&copy)
      XCTAssertTrue(copy[keyPath: empty])
      XCTAssertEqual(copy[keyPath: capacity], initial)

      var grown = source
      XCTAssertTrue(identical(source, grown))
      XCTAssertTrue(identical(grown, source))
      reserve(&grown, initial + 17)
      XCTAssertGreaterThanOrEqual(grown[keyPath: capacity], initial + 17)
      XCTAssertFalse(identical(source, grown))
      XCTAssertFalse(identical(grown, source))
      checkEqualHashes(source, grown)
      XCTAssertEqual(source[keyPath: capacity], initial)
    }

    check(
      RedBlackTreeSet<Int>(minimumCapacity: 33), capacity: \.capacity, empty: \.isEmpty,
      reserve: { $0.reserveCapacity($1) }, clear: { $0.removeAll(keepingCapacity: true) },
      identical: { $0.isTriviallyIdentical(to: $1) })
    check(
      RedBlackTreeMultiSet<Int>(minimumCapacity: 33), capacity: \.capacity, empty: \.isEmpty,
      reserve: { $0.reserveCapacity($1) }, clear: { $0.removeAll(keepingCapacity: true) },
      identical: { $0.isTriviallyIdentical(to: $1) })
    check(
      RedBlackTreeDictionary<Int, Int>(minimumCapacity: 33), capacity: \.capacity, empty: \.isEmpty,
      reserve: { $0.reserveCapacity($1) }, clear: { $0.removeAll(keepingCapacity: true) },
      identical: { $0.isTriviallyIdentical(to: $1) })
    check(
      RedBlackTreeMultiMap<Int, Int>(minimumCapacity: 33), capacity: \.capacity, empty: \.isEmpty,
      reserve: { $0.reserveCapacity($1) }, clear: { $0.removeAll(keepingCapacity: true) },
      identical: { $0.isTriviallyIdentical(to: $1) })
  }

  func test_reserveCapacityHonorsOddMinimum() {
    var set = RedBlackTreeSet<Int>()
    var multiSet = RedBlackTreeMultiSet<Int>()
    var dictionary = RedBlackTreeDictionary<Int, Int>()
    set.reserveCapacity(33)
    XCTAssertGreaterThanOrEqual(set.capacity, 33)
    multiSet.reserveCapacity(33)
    XCTAssertGreaterThanOrEqual(multiSet.capacity, 33)
    dictionary.reserveCapacity(33)
    XCTAssertGreaterThanOrEqual(dictionary.capacity, 33)
  }

  func test_setInitializers_readBeyondPositiveUnderestimatedCount() {
    let unique = SinglePassWithLowerBound([3, 1, 3, 2])
    let set = RedBlackTreeSet(unique)
    XCTAssertTrue(unique.input.isExhausted)
    XCTAssertEqual(Array(set), [1, 2, 3])

    let multi = SinglePassWithLowerBound([3, 1, 3, 2])
    let multiSet = RedBlackTreeMultiSet(multi)
    XCTAssertTrue(multi.input.isExhausted)
    XCTAssertEqual(Array(multiSet), [1, 2, 3, 3])
  }
}
