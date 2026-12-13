import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapSearchTests: RedBlackTreeTestCase {

  func test_containsAndCount_describeKeyMultiplicity() {
    let map: RedBlackTreeMultiMap = [("a", 1), ("b", 2), ("a", 3)]

    XCTAssertTrue(map.contains(key: "a"))
    XCTAssertEqual(map.count(forKey: "a"), 2)
    XCTAssertEqual(map.count(forKey: "b"), 1)
    XCTAssertFalse(map.contains(key: "c"))
  }

  func test_lowerUpperAndEqualRange_spanEveryEntryForKey() {
    let map: RedBlackTreeMultiMap = [(1, "a"), (2, "b"), (2, "c"), (3, "d")]
    let lower = map.lowerBound(2)
    let upper = map.upperBound(2)

    XCTAssertEqual(map.distance(from: lower, to: upper), 2)
    XCTAssertEqual(map[lower ..< upper].map(\.value).sorted(), ["b", "c"])
    XCTAssertEqual(map[map.equalRange(2)].map(\.value).sorted(), ["b", "c"])
  }

  func test_firstIndex_findsFirstEntryForKey() {
    let map: RedBlackTreeMultiMap = [("a", 1), ("b", 2), ("a", 3)]

    let index = map.firstIndex(of: "a")

    XCTAssertEqual(index.map { map[$0].key }, "a")
    XCTAssertNil(map.firstIndex(of: "c"))
  }

  /// `firstIndex(of:)`は同値キー群のうち反復順で先頭のペアを返す（RBT-117）
  func test_firstIndex_returnsHeadOfEquivalentKeyGroup() {
    let map: RedBlackTreeMultiMap = [("a", 1), ("b", 2), ("a", 3), ("a", 4)]

    let index = map.firstIndex(of: "a")

    XCTAssertEqual(index, map.lowerBound("a"))
    XCTAssertEqual(index.map { map[$0].value }, 1)
  }

  func test_firstLastMinAndMax_followKeyOrder() {
    let map: RedBlackTreeMultiMap = [("b", 1), ("a", 90), ("c", 80), ("a", 10), ("c", 20)]
    let empty = RedBlackTreeMultiMap<String, Int>()

    XCTAssertEqual(map.first?.key, "a")
    XCTAssertEqual(map.last?.key, "c")
    XCTAssertEqual(map.min()?.key, "a")
    XCTAssertEqual(map.max()?.key, "c")
    XCTAssertEqual(map.first?.value, 90)
    XCTAssertEqual(map.last?.value, 20)
    XCTAssertEqual(map.min()?.value, 90)
    XCTAssertEqual(map.max()?.value, 20)
    XCTAssertNil(empty.first)
    XCTAssertNil(empty.last)
    XCTAssertNil(empty.min())
    XCTAssertNil(empty.max())
  }

  func test_keySubscript_returnsEveryValueForKey() {
    let map: RedBlackTreeMultiMap = [("x", 10), ("x", 20), ("y", 30)]

    XCTAssertEqual(map["x"].sorted(), [10, 20])
    XCTAssertEqual(Array(map["y"]), [30])
    XCTAssertTrue(map["z"].isEmpty)
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapFindTests: RedBlackTreeTestCase {

  /// `find(_:)`は同値キーのうち先頭の位置を返し、無ければ`endIndex`を返すこと。
  ///
  /// 注意: C++の`multimap::find`は同値キーのどれを返してもよく、本ライブラリのDocコメントも
  /// 先頭を保証しない。通常構成の`find`は`__find_equal`で探すため、群のどれを返すかは
  /// 木の形による。このテストの値`"b"`との一致は、この入力で成り立つ結果であり、
  /// 先頭を返すことを契約として固定するものではない。先頭が必要な場合は`firstIndex(of:)`を使う。
  /// 繰り返し「テストと文書の矛盾」として指摘されるため、ここに経緯を残す（RBT-117）。
  func testFindReturnsFirstEquivalentKeyOrEndIndex() {
    let m = RedBlackTreeMultiMap<Int, String>(keysWithValues: [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"),
    ])
    let i = m.find(2)
    XCTAssertEqual(m[i].key, 2)
    XCTAssertEqual(m[i].value, "b")
    XCTAssertEqual(m.find(9), m.endIndex)
  }
}

extension RedBlackTreeMultiMapSearchTests {

  /// firstIndex(after:)は指定キーより大きい最初の組、lastIndex(before:)は指定キーより小さい
  /// 最後の組を指し、該当がなければnilを返すこと。指定キーと等しい組は群ごと飛ばす。
  func test_firstIndexAfterAndLastIndexBefore_skipEqualKeyGroupAndReturnNilWhenNone() {
    let map: RedBlackTreeMultiMap = [(10, "a"), (20, "b"), (20, "c"), (20, "d"), (30, "e")]

    XCTAssertEqual(map.firstIndex(after: 20).map { map[$0].value }, "e")
    XCTAssertNil(map.firstIndex(after: 30))

    XCTAssertEqual(map.lastIndex(before: 20).map { map[$0].value }, "a")
    XCTAssertNil(map.lastIndex(before: 10))

    XCTAssertEqual(map.lastIndex(before: 25).map { map[$0].value }, "d")
    XCTAssertEqual(map.firstIndex(after: 15).map { map[$0].value }, "b")

    let empty = RedBlackTreeMultiMap<Int, String>()
    XCTAssertNil(empty.firstIndex(after: 0))
    XCTAssertNil(empty.lastIndex(before: 0))
  }
}
