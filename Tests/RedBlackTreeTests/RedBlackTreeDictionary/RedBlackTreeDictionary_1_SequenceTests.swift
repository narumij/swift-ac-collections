import XCTest
import RedBlackTreeCollections

final class RedBlackTreeDictionarySequenceTests: RedBlackTreeTestCase {

  let elements = [("apple", 1), ("cherry", 3), ("banana", 2)]

  func testSequenceConformance() {
    let dict = RedBlackTreeDictionary<String, Int>(
      uniqueKeysWithValues: elements
    )

    let expected = [("apple", 1), ("banana", 2), ("cherry", 3)]

    // キーと値が含まれていることを確認
    var iterated = [(String, Int)]()
    for element in dict { iterated.append((element.key, element.value)) }
    var visited = [(String, Int)]()
    dict.forEach { visited.append(($0.key, $0.value)) }

    for (api, pairs) in [("for-in", iterated), ("forEach", visited)] {
      XCTAssertEqual(pairs.map(\.0), expected.map(\.0), api)
      XCTAssertEqual(pairs.map(\.1), expected.map(\.1), api)
    }
  }

  func testEmptyDictionary() {
    let dict = RedBlackTreeDictionary<String, Int>()
    var count = 0
    for _ in dict { count += 1 }
    XCTAssertEqual(count, 0)
  }
}

/// 全走査と範囲走査がキー比較を行わないこと。走査が要素ごとの探索(O(N log N))に
/// 落ちていないことを、利用者の`Comparable`から観測できる形で固定する。
final class RedBlackTreeDictionaryTraversalComparisonCountTests:
  RedBlackTreeTestCase
{

  private struct CountingKey: Comparable {
    nonisolated(unsafe) static var count = 0
    let value: Int
    static func < (lhs: Self, rhs: Self) -> Bool {
      count += 1
      return lhs.value < rhs.value
    }
  }

  func testFullAndRangeTraversalDoNotCompareKeys() {
    let c = RedBlackTreeDictionary(
      uniqueKeysWithValues: (0 ..< 64).map { (CountingKey(value: $0), $0) }
    )
    let lower = c.index(c.startIndex, offsetBy: 8)
    let upper = c.index(c.startIndex, offsetBy: 56)
    CountingKey.count = 0

    var visited = 0
    for _ in c { visited += 1 }
    XCTAssertEqual(visited, 64)
    XCTAssertEqual(CountingKey.count, 0, "全走査はキー比較を行わないはず")

    var i = c.startIndex
    while i != c.endIndex { c.formIndex(after: &i) }
    while i != c.startIndex { c.formIndex(before: &i) }
    XCTAssertEqual(CountingKey.count, 0, "Indexによる前後の走査はキー比較を行わないはず")

    let view = c[lower ..< upper]
    let afterViewCreation = CountingKey.count
    XCTAssertLessThanOrEqual(afterViewCreation, 1, "範囲の作成は定数回の比較に収まるはず")

    visited = 0
    for _ in view { visited += 1 }
    XCTAssertEqual(visited, 48)
    XCTAssertEqual(CountingKey.count, afterViewCreation, "範囲走査はキー比較を行わないはず")
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionaryReversedTests: RedBlackTreeTestCase {

  /// `reversed()`はキーの降順に並べた配列を返し、元の辞書を変えないこと。
  func testReversedReturnsDescendingKeyOrder() {
    let d: RedBlackTreeDictionary = [3: "c", 1: "a", 2: "b"]
    let r = d.reversed()
    XCTAssertEqual(r.map(\.key), [3, 2, 1])
    XCTAssertEqual(r.map(\.value), ["c", "b", "a"])
    XCTAssertEqual(d.map(\.key), [1, 2, 3])
    XCTAssertEqual(d.map(\.value), ["a", "b", "c"])
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionarySortedTests: RedBlackTreeTestCase {

  /// `sorted()`はキー順の組の配列を返すこと。
  func testSortedReturnsPairsInKeyOrder() {
    let d: RedBlackTreeDictionary = [3: "c", 1: "a", 2: "b"]
    let sorted = d.sorted()
    XCTAssertEqual(sorted.map(\.key), [1, 2, 3])
    XCTAssertEqual(sorted.map(\.value), ["a", "b", "c"])
  }
}

extension RedBlackTreeDictionarySequenceTests {

  func test_dictionary_iteratorsKeepTheirOwnPairsAcrossUpdateAndRemoval() throws {
    var map: RedBlackTreeDictionary<Int, Int?> = [0: 0, 1: nil, 2: 2, 3: 3]
    var before = map.makeIterator()
    let first = try XCTUnwrap(before.next())
    XCTAssertEqual(first.key, 0)
    XCTAssertEqual(first.value, 0)
    map.updateValue(9, forKey: 1)
    var after = map.makeIterator()
    let start = try XCTUnwrap(after.next())
    XCTAssertEqual(start.key, 0)
    XCTAssertEqual(start.value, 0)
    map.removeAll()

    for position in 1...3 {
      let old = try XCTUnwrap(before.next())
      let new = try XCTUnwrap(after.next())
      XCTAssertEqual(old.key, position)
      XCTAssertEqual(new.key, position)
      XCTAssertEqual(old.value, position == 1 ? nil : position)
      XCTAssertEqual(new.value, position == 1 ? 9 : position)
    }
    for _ in 0..<2 {
      XCTAssertNil(before.next())
      XCTAssertNil(after.next())
    }
    XCTAssertTrue(map.isEmpty)
  }
}
