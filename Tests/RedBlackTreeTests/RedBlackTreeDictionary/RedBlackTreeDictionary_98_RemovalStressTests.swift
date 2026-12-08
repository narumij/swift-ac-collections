import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionaryRemovalStressTests: RedBlackTreeTestCase {

  func testRemovingEveryElementWhileIteratingADictionaryEmptiesIt() {
    var dictionary: RedBlackTreeDictionary<Int, Int> = .init(
      uniqueKeysWithValues: (0 ..< 5_000).map { ($0, $0) }
    )

    for element in dictionary { dictionary.removeValue(forKey: element.key) }

    XCTAssertTrue(dictionary.isEmpty)
  }

  func testRemovingEveryElementWhileIteratingAnElementRangeEmptiesIt() {
    var dictionary: RedBlackTreeDictionary<Int, Int> = .init(
      uniqueKeysWithValues: (0 ..< 5_000).map { ($0, $0) }
    )

    for element in dictionary.elements(in: 0 ..< 10_000) {
      dictionary.removeValue(forKey: element.key)
    }

    XCTAssertTrue(dictionary.isEmpty)
  }

  func testRemovingMaterializedElementRangeEmptiesDictionary() {
    var dictionary: RedBlackTreeDictionary<Int, Int> = .init(
      uniqueKeysWithValues: (0 ..< 5_000).map { ($0, $0) }
    )

    for element in dictionary.elements(in: 0 ..< 10_000) + [] {
      dictionary.removeValue(forKey: element.key)
    }

    XCTAssertTrue(dictionary.isEmpty)
  }

  func testEraseByBoundRangeMatchesReferenceFilterForEveryBoundaryPair() {
    let source = [1, 3, 5, 7, 9]

    for l in 0 ..< 10 {
      for h in l ... 10 {
        var members = RedBlackTreeDictionary<Int, Int>(
          uniqueKeysWithValues: source.map { ($0, $0) }
        )
        _ = members.erase(members.lowerBound(l) ..< members.upperBound(h))
        XCTAssertEqual(
          members.map(\.key),
          source.filter { !(l ... h).contains($0) }
        )
      }
    }
  }
}

#if ENABLE_PERFORMANCE_TESTING
extension RedBlackTreeDictionaryRemovalStressTests {

  func testRemovingMillionDictionaryElementsInRandomOrderMatchesRecordedCounts()
    throws
  {
    let count = 1_000_000
    var dictionary = RedBlackTreeDictionary<Int, Int>(
      uniqueKeysWithValues: (0 ..< count).map { ($0, $0) }
    )
    var expectedCounts: [Int: Int] = [:]
    for value in 0 ..< count { expectedCounts[value, default: 0] += 1 }

    var rng = SplitMix64(seed: 0)
    let removalOrder = (0 ..< count).shuffled(using: &rng)
    var removedCounts: [Int: Int] = [:]
    var remainingCount = count
    XCTAssertEqual(dictionary.count, count)

    for key in removalOrder {
      let removed = try XCTUnwrap(dictionary.removeValue(forKey: key))
      XCTAssertEqual(removed, key)
      removedCounts[removed, default: 0] += 1
      remainingCount -= 1
      XCTAssertEqual(dictionary.count, remainingCount)
      XCTAssertNil(dictionary[key])
    }

    XCTAssertEqual(removedCounts, expectedCounts)
    XCTAssertTrue(dictionary.isEmpty)
    XCTAssertEqual(Array(dictionary).count, 0)
  }
}
#endif
