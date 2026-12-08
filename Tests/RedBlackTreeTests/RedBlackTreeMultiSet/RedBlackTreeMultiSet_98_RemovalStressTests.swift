import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiSetRemovalStressTests: RedBlackTreeTestCase {

  func testRemovingEveryElementWhileIteratingEmptiesMultiSet() {
    var multiset: RedBlackTreeMultiSet<Int> = .init(
      (0 ..< 2_000).flatMap { [$0, $0] }
    )

    for element in multiset { multiset.eraseMulti(element) }

    XCTAssertTrue(multiset.isEmpty)
  }

  func testRemovingEveryElementWhileIteratingAnElementRangeEmptiesIt() {
    var multiset: RedBlackTreeMultiSet<Int> = .init(
      (0 ..< 2_000).flatMap { [$0, $0] }
    )
    let range = multiset[multiset.lowerBound(0) ..< multiset.endIndex]

    for element in range { multiset.eraseMulti(element) }

    XCTAssertTrue(multiset.isEmpty)
  }

  func testRemovingMaterializedElementRangeEmptiesMultiSet() {
    var multiset: RedBlackTreeMultiSet<Int> = .init(
      (0 ..< 2_000).flatMap { [$0, $0] }
    )
    let range = multiset[multiset.lowerBound(0) ..< multiset.endIndex]

    for element in range + [] { multiset.eraseMulti(element) }

    XCTAssertTrue(multiset.isEmpty)
  }

  func testEraseByBoundRangeMatchesReferenceFilterForEveryBoundaryPair() {
    let source = [1, 1, 3, 3, 5, 7, 9, 9]

    for l in 0 ..< 10 {
      for h in l ... 10 {
        var members = RedBlackTreeMultiSet(source)
        _ = members.erase(members.lowerBound(l) ..< members.upperBound(h))
        XCTAssertEqual(
          Array(members),
          source.filter { !(l ... h).contains($0) }
        )
      }
    }
  }
}

#if ENABLE_PERFORMANCE_TESTING
extension RedBlackTreeMultiSetRemovalStressTests {

  func testRemovingMillionMultiSetElementsInRandomOrderMatchesRecordedCounts()
    throws
  {
    let count = 1_000_000
    var set = RedBlackTreeMultiSet<Int>(0 ..< count)
    var expectedCounts: [Int: Int] = [:]
    for value in 0 ..< count { expectedCounts[value, default: 0] += 1 }

    var rng = SplitMix64(seed: 0)
    let removalOrder = (0 ..< count).shuffled(using: &rng)
    var removedCounts: [Int: Int] = [:]
    var remainingCount = count
    XCTAssertEqual(set.count, count)

    for value in removalOrder {
      let index = try XCTUnwrap(set.firstIndex(of: value))
      let removed = set.remove(at: index)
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
