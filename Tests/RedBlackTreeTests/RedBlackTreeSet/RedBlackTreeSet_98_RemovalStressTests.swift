import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetRemovalStressTests: RedBlackTreeTestCase {

  func testRemovingEveryElementWhileIteratingASetEmptiesIt() {
    var set = RedBlackTreeSet(0 ..< 5_000)

    for element in set { set.remove(element) }

    XCTAssertTrue(set.isEmpty)
  }

  func testRemovingEveryElementWhileIteratingAnElementRangeEmptiesIt() {
    var set = RedBlackTreeSet(0 ..< 5_000)

    for element in set.elements(in: 0 ..< 10_000) { set.remove(element) }

    XCTAssertTrue(set.isEmpty)
  }

  func testRemovingMaterializedElementRangeEmptiesSet() {
    var set = RedBlackTreeSet(0 ..< 5_000)

    for element in set.elements(in: 0 ..< 10_000) + [] { set.remove(element) }

    XCTAssertTrue(set.isEmpty)
  }
}

#if ENABLE_PERFORMANCE_TESTING
extension RedBlackTreeSetRemovalStressTests {

  func testRemovingMillionElementsInRandomOrderMatchesRecordedCounts() throws {
    let count = 1_000_000
    var set = RedBlackTreeSet<Int>(0 ..< count)
    var expectedCounts: [Int: Int] = [:]
    for value in 0 ..< count { expectedCounts[value, default: 0] += 1 }

    var rng = SplitMix64(seed: 0)
    let removalOrder = (0 ..< count).shuffled(using: &rng)
    var removedCounts: [Int: Int] = [:]
    var remainingCount = count
    XCTAssertEqual(set.count, count)

    for value in removalOrder {
      let removed = try XCTUnwrap(set.remove(value))
      XCTAssertEqual(removed, value)
      removedCounts[removed, default: 0] += 1
      remainingCount -= 1
      XCTAssertEqual(set.count, remainingCount)
      XCTAssertFalse(set.contains(value))
    }

    XCTAssertEqual(removedCounts, expectedCounts)
    XCTAssertTrue(set.isEmpty)
    XCTAssertEqual(Array(set), [])
  }
}
#endif
