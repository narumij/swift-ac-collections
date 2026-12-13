import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionarySearchTests: RedBlackTreeTestCase {

  func test_containsKey_distinguishesPresentAndMissingKeys() {
    let dictionary: RedBlackTreeDictionary<String, Int> = ["a": 1, "b": 2]

    XCTAssertTrue(dictionary.contains(key: "a"))
    XCTAssertTrue(dictionary.contains(key: "b"))
    XCTAssertFalse(dictionary.contains(key: "c"))
  }

  /// キーはユニークなので、`count(forKey:)`は存在すれば1、存在しなければ0を返す。
  func test_countForKey_isOneWhenPresentAndZeroWhenMissing() {
    let dictionary: RedBlackTreeDictionary<String, Int> = ["a": 1, "b": 2]

    XCTAssertEqual(dictionary.count(forKey: "a"), 1)
    XCTAssertEqual(dictionary.count(forKey: "b"), 1)
    XCTAssertEqual(dictionary.count(forKey: "c"), 0)
  }

  func test_lowerAndUpperBound_findInsertionPositionsByKey() {
    let dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "a", 3: "c", 5: "e",
    ]

    let index = dictionary.firstIndex(of: 3)
    XCTAssertEqual(dictionary.lowerBound(2), index)
    XCTAssertEqual(dictionary.lowerBound(3), index)
    XCTAssertEqual(dictionary.upperBound(3), dictionary.firstIndex(of: 5))
    XCTAssertEqual(dictionary.upperBound(5), dictionary.endIndex)
  }

  func test_firstIndex_findsEntryByKey() {
    let dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "a", 3: "c", 5: "e",
    ]

    let index = dictionary.firstIndex(of: 3)

    XCTAssertEqual(index.map { dictionary[$0].value }, "c")
    XCTAssertNil(dictionary.firstIndex(of: 4))
  }

  func test_firstAndLast_followKeyOrder() {
    let dictionary: RedBlackTreeDictionary<Int, String> = [
      3: "c", 1: "a", 2: "b",
    ]

    let first = dictionary.first
    let last = dictionary.last
    XCTAssertEqual(first?.key, 1)
    XCTAssertEqual(first?.value, "a")
    XCTAssertEqual(last?.key, 3)
    XCTAssertEqual(last?.value, "c")
  }

  func test_minAndMax_areNilWhenEmptyAndFollowKeyOrderOtherwise() {
    let empty = RedBlackTreeDictionary<Int, String>()
    let dictionary: RedBlackTreeDictionary<Int, String> = [
      3: "a", 1: "c", 2: "b",
    ]

    XCTAssertNil(empty.min())
    XCTAssertNil(empty.max())
    let min = dictionary.min()
    XCTAssertEqual(min?.key, 1)
    XCTAssertEqual(min?.value, "c")
    let max = dictionary.max()
    XCTAssertEqual(max?.key, 3)
    XCTAssertEqual(max?.value, "a")
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionaryFindTests: RedBlackTreeTestCase {

  /// `find(_:)`はキーの位置を返し、無ければ`endIndex`を返すこと。
  func testFindReturnsKeyIndexOrEndIndex() {
    let d: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
    let i = d.find(2)
    let entry = d[i]
    XCTAssertEqual(entry.key, 2)
    XCTAssertEqual(entry.value, "b")
    XCTAssertEqual(d.find(9), d.endIndex)
  }
}
