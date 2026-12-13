import RedBlackTreeCollections
import XCTest

final class RedBlackTreeCommonSearchTests: RedBlackTreeTestCase {

  func test_outsideKeys_findFirstAndLastOccurrences() {
    let set: RedBlackTreeSet = [20]
    XCTAssertEqual(set.firstIndex(after: 10), set.startIndex)
    XCTAssertEqual(set.lastIndex(before: 30), set.startIndex)

    let multiset: RedBlackTreeMultiSet = [20, 20, 20]
    XCTAssertEqual(multiset.firstIndex(of: 20), multiset.startIndex)
    XCTAssertEqual(multiset.count(of: 20), 3)
    XCTAssertEqual(multiset.firstIndex(after: 10), multiset.startIndex)
    XCTAssertEqual(multiset.lastIndex(before: 30), multiset.index(before: multiset.endIndex))

    let map: RedBlackTreeMultiMap<Int, String> = [(20, "a"), (20, "b"), (20, "c")]
    XCTAssertEqual(map.firstIndex(after: 10), map.startIndex)
    XCTAssertEqual(map.firstIndex(after: 10).map { map[$0].value }, "a")
    XCTAssertEqual(map.lastIndex(before: 30).map { map[$0].value }, "c")
  }

  func test_interiorMissingKeyDoesNotMatchNextLargerKey() {
    let set: RedBlackTreeSet = [1, 3]
    let multiset: RedBlackTreeMultiSet = [1, 3, 3]
    let dictionary: RedBlackTreeDictionary = [1: 10, 3: 30]
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (3, 30), (3, 31)]

    XCTAssertEqual(set.find(2), set.endIndex)
    XCTAssertEqual(set.lowerBound(2), set.index(after: set.startIndex))
    XCTAssertNil(set.firstIndex(of: 2))
    XCTAssertEqual(set.count(of: 2), 0)
    XCTAssertEqual(set.count(of: 3), 1)

    XCTAssertEqual(multiset.find(2), multiset.endIndex)
    XCTAssertEqual(multiset.lowerBound(2), multiset.index(after: multiset.startIndex))
    XCTAssertFalse(multiset.contains(2))
    XCTAssertNil(multiset.firstIndex(of: 2))
    XCTAssertEqual(multiset.count(of: 2), 0)

    let next = dictionary.index(after: dictionary.startIndex)
    let range = dictionary[dictionary.equalRange(2)]
    XCTAssertEqual(dictionary.find(2), dictionary.endIndex)
    XCTAssertNil(dictionary.index(forKey: 2))
    XCTAssertEqual(dictionary.lowerBound(2), next)
    XCTAssertEqual(dictionary.upperBound(2), next)
    XCTAssertEqual(range.startIndex, next)
    XCTAssertEqual(range.endIndex, next)
    XCTAssertFalse(dictionary.contains(key: 2))
    XCTAssertEqual(dictionary.count(forKey: 2), 0)

    let mapNext = map.index(after: map.startIndex)
    let mapRange = map[map.equalRange(2)]
    XCTAssertEqual(map.find(2), map.endIndex)
    XCTAssertEqual(map.lowerBound(2), mapNext)
    XCTAssertEqual(mapRange.startIndex, mapNext)
    XCTAssertEqual(mapRange.endIndex, mapNext)
    XCTAssertFalse(map.contains(key: 2))
    XCTAssertEqual(map.count(forKey: 2), 0)
  }
}
