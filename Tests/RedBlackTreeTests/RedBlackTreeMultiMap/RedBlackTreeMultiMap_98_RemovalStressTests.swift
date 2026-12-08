import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapRemovalStressTests: RedBlackTreeTestCase {

  func testRemovingEveryElementWhileIteratingAMultiMapEmptiesIt() {
    var multimap: RedBlackTreeMultiMap<Int, Int> = .init(
      keysWithValues: (0 ..< 2_000).flatMap { [($0, $0), ($0, $0)] }
    )

    for element in multimap { multimap.eraseMulti(element.key) }

    XCTAssertTrue(multimap.isEmpty)
  }

  func testRemovingEveryElementWhileIteratingAnElementRangeEmptiesIt() {
    var multimap: RedBlackTreeMultiMap<Int, Int> = .init(
      keysWithValues: (0 ..< 2_000).flatMap { [($0, $0), ($0, $0)] }
    )
    let range = multimap[multimap.lowerBound(0) ..< multimap.endIndex]

    for element in range { multimap.eraseMulti(element.key) }

    XCTAssertTrue(multimap.isEmpty)
  }

  func testRemovingMaterializedElementRangeEmptiesMultiMap() {
    var multimap: RedBlackTreeMultiMap<Int, Int> = .init(
      keysWithValues: (0 ..< 2_000).flatMap { [($0, $0), ($0, $0)] }
    )
    let range = multimap[multimap.lowerBound(0) ..< multimap.endIndex]

    for element in range + [] { multimap.eraseMulti(element.key) }

    XCTAssertTrue(multimap.isEmpty)
  }

  func testEraseByBoundRangeMatchesReferenceFilterForEveryBoundaryPair() {
    let source = [1, 1, 3, 3, 5, 7, 9, 9]

    for l in 0 ..< 10 {
      for h in l ... 10 {
        var members = RedBlackTreeMultiMap<Int, Int>(
          keysWithValues: source.map { ($0, $0) }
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
extension RedBlackTreeMultiMapRemovalStressTests {

  func testRemovingMillionMultiMapElementsInRandomOrderMatchesRecordedCounts()
    throws
  {
    let count = 1_000_000
    var map = RedBlackTreeMultiMap<Int, Int>(
      keysWithValues: (0 ..< count).map { ($0, $0) }
    )
    var expectedCounts: [Int: Int] = [:]
    for value in 0 ..< count { expectedCounts[value, default: 0] += 1 }

    var rng = SplitMix64(seed: 0)
    let removalOrder = (0 ..< count).shuffled(using: &rng)
    var removedCounts: [Int: Int] = [:]
    var remainingCount = count
    XCTAssertEqual(map.count, count)

    for key in removalOrder {
      let index = try XCTUnwrap(map.firstIndex(of: key))
      let removed = map.remove(at: index)
      XCTAssertEqual(removed.key, key)
      XCTAssertEqual(removed.value, key)
      removedCounts[removed.value, default: 0] += 1
      remainingCount -= 1
      XCTAssertEqual(map.count, remainingCount)
      XCTAssertNil(map.firstIndex(of: key))
    }

    XCTAssertEqual(removedCounts, expectedCounts)
    XCTAssertTrue(map.isEmpty)
    XCTAssertEqual(Array(map).count, 0)
  }
}
#endif
