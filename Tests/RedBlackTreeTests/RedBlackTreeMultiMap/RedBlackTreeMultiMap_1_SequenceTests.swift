import XCTest
import RedBlackTreeCollections

final class RedBlackTreeMultiMapSequenceTests: RedBlackTreeTestCase {

  let elements: [(String, Int)] = [
    ("cherry", 4), ("apple", 1), ("banana", 2), ("apple", 3),
  ]

  func testSequenceConformance() {
    let multiMap = RedBlackTreeMultiMap<String, Int>(keysWithValues: elements)

    // 含まれるキーと値の組を確認（重複あり）
    let expectedPairs: [(String, Int)] = [
      ("apple", 1), ("apple", 3), ("banana", 2), ("cherry", 4),
    ]

    var iterated = [(String, Int)]()
    for element in multiMap { iterated.append((element.key, element.value)) }
    var visited = [(String, Int)]()
    multiMap.forEach { visited.append(($0.key, $0.value)) }

    for (api, pairs) in [("for-in", iterated), ("forEach", visited)] {
      XCTAssertEqual(pairs.map(\.0), expectedPairs.map(\.0), api)
      XCTAssertEqual(pairs.map(\.1), expectedPairs.map(\.1), api)
    }
  }

  func testEmptyMultiMap() {
    let multiMap = RedBlackTreeMultiMap<String, Int>()
    var count = 0
    for _ in multiMap { count += 1 }
    XCTAssertEqual(count, 0)
  }

  func test_sequencePredicates_observeEntriesInKeyOrder() {
    let multiMap: RedBlackTreeMultiMap = [(1, 11), (2, 22), (3, 33)]

    XCTAssertEqual(multiMap.first(where: { $0.value == 22 })?.key, 2)
    XCTAssertNil(multiMap.first(where: { $0.value == 44 }))
    XCTAssertTrue(multiMap.contains(where: { $0.key == 3 }))
    XCTAssertFalse(multiMap.contains(where: { $0.key == 4 }))
    XCTAssertTrue(multiMap.allSatisfy { $0.value == $0.key * 11 })
  }

  func test_sortedAndReversed_followElementOrder() {
    let multiMap: RedBlackTreeMultiMap = [(2, 20), (1, 10), (1, 11), (3, 30)]

    let sorted = multiMap.sorted()
    XCTAssertEqual(sorted.map(\.key), [1, 1, 2, 3])
    XCTAssertEqual(sorted.map(\.value), [10, 11, 20, 30])
    let reversed = multiMap.reversed()
    XCTAssertEqual(reversed.map(\.key), [3, 2, 1, 1])
    XCTAssertEqual(reversed.map(\.value), [30, 20, 11, 10])
  }
}

/// 全走査と範囲走査がキー比較を行わないこと。走査が要素ごとの探索(O(N log N))に
/// 落ちていないことを、利用者の`Comparable`から観測できる形で固定する。
final class RedBlackTreeMultiMapTraversalComparisonCountTests:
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
    let c = RedBlackTreeMultiMap(
      keysWithValues: (0 ..< 64).map { (CountingKey(value: $0), $0) }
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

extension RedBlackTreeMultiMapSequenceTests {

  func test_multiMap_iteratorKeepsUnreadPairsAfterErasingKeyGroup() throws {
    var map: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (1, 1), (2, 2)]
    var iterator = map.makeIterator()
    let first = try XCTUnwrap(iterator.next())
    XCTAssertEqual(first.key, 1)
    XCTAssertEqual(first.value, 0)

    XCTAssertEqual(map.eraseMulti(1), 2)

    let second = try XCTUnwrap(iterator.next())
    XCTAssertEqual(second.key, 1)
    XCTAssertEqual(second.value, 1)
    let last = try XCTUnwrap(iterator.next())
    XCTAssertEqual(last.key, 2)
    XCTAssertEqual(last.value, 2)
    XCTAssertNil(iterator.next())
    XCTAssertEqual(map.map(\.key), [2])
    XCTAssertEqual(map.map(\.value), [2])
  }

  func test_multiMap_iteratorsKeepTheirOwnPairsAcrossUpdateAndRemoval() throws {
    var map: RedBlackTreeMultiMap<Int, Int?> = [(1, 0), (1, nil), (1, 2), (1, 3)]
    var before = map.makeIterator()
    let first = try XCTUnwrap(before.next())
    XCTAssertEqual(first.key, 1)
    XCTAssertEqual(first.value, 0)
    let second = map.index(after: map.startIndex)
    map.updateValue(9, at: second)
    var after = map.makeIterator()
    let start = try XCTUnwrap(after.next())
    XCTAssertEqual(start.key, 1)
    XCTAssertEqual(start.value, 0)
    map.removeAll()

    for position in 1...3 {
      let old = try XCTUnwrap(before.next())
      let new = try XCTUnwrap(after.next())
      XCTAssertEqual(old.key, 1)
      XCTAssertEqual(new.key, 1)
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
