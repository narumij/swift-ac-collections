import RedBlackTreeCollections
import XCTest

// RedBlackTreeMultiSet_N_* の連番テスト群は、現行の公開APIについての Test as Spec の正本。
final class RedBlackTreeMultiSetSearchTests: RedBlackTreeTestCase {

  func test_containsAndCount_distinguishMultiplicity() {
    let multiset = RedBlackTreeMultiSet([1, 2, 2, 2, 3])

    XCTAssertTrue(multiset.contains(2))
    XCTAssertEqual(multiset.count(of: 2), 3)
    XCTAssertFalse(multiset.contains(4))
    XCTAssertEqual(multiset.count(of: 4), 0)
  }

  func test_lowerAndUpperBound_encloseAllDuplicates() {
    let multiset = RedBlackTreeMultiSet([1, 2, 2, 2, 3])
    let lower = multiset.lowerBound(2)
    let upper = multiset.upperBound(2)

    XCTAssertEqual(multiset[lower], 2)
    XCTAssertEqual(multiset.distance(from: lower, to: upper), 3)
    XCTAssertEqual(multiset[upper], 3)
  }

  func test_equalRange_enclosesAllDuplicates() {
    let multiset = RedBlackTreeMultiSet([1, 2, 2, 2, 3])
    let range = multiset.equalRange(2)

    let view = multiset[range]
    XCTAssertEqual(Array(view), [2, 2, 2])
    XCTAssertEqual(view.startIndex, multiset.index(after: multiset.startIndex))
    XCTAssertEqual(view.endIndex, multiset.index(before: multiset.endIndex))
  }

  func test_firstIndex_returnsFirstMatchingPosition() {
    let multiset = RedBlackTreeMultiSet([1, 2, 2, 3])

    XCTAssertEqual(multiset.firstIndex(of: 2), multiset.lowerBound(2))
    XCTAssertNil(multiset.firstIndex(of: 4))
  }

  func test_firstLastMinAndMax_coverEmptyAndNonEmptyMultisets() {
    let multiset = RedBlackTreeMultiSet([3, 1, 3, 2])
    let empty = RedBlackTreeMultiSet<Int>()

    XCTAssertEqual(multiset.first, 1)
    XCTAssertEqual(multiset.last, 3)
    XCTAssertEqual(multiset.min(), 1)
    XCTAssertEqual(multiset.max(), 3)
    XCTAssertNil(empty.first)
    XCTAssertNil(empty.last)
    XCTAssertNil(empty.min())
    XCTAssertNil(empty.max())
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiSetFindTests: RedBlackTreeTestCase {

  /// `find(_:)`は同値要素のうち先頭の位置を返し、無ければ`endIndex`を返すこと。
  ///
  /// 注意: C++の`multiset::find`は同値要素のどれを返してもよく、本ライブラリのDocコメントも
  /// 先頭を保証しない。通常構成の`find`は`__find_equal`で探すため、群のどれを返すかは
  /// 木の形による。このテストの`lowerBound`との一致は、この入力で成り立つ結果であり、
  /// 先頭を返すことを契約として固定するものではない。先頭が必要な場合は`firstIndex(of:)`を使う。
  /// 繰り返し「テストと文書の矛盾」として指摘されるため、ここに経緯を残す（RBT-117）。
  func testFindReturnsFirstEquivalentOrEndIndex() {
    let m = RedBlackTreeMultiSet<Int>([1, 2, 2, 2, 3])
    let i = m.find(2)
    XCTAssertEqual(m[i], 2)
    XCTAssertEqual(i, m.lowerBound(2))
    XCTAssertEqual(m.find(9), m.endIndex)
    XCTAssertEqual(
      RedBlackTreeMultiSet<Int>().find(0),
      RedBlackTreeMultiSet<Int>().endIndex
    )
  }
}

extension RedBlackTreeMultiSetSearchTests {

  /// firstIndex(after:)は指定値より大きい最初の要素、lastIndex(before:)は指定値より小さい
  /// 最後の要素を指し、該当がなければnilを返すこと。指定値と等しい要素は群ごと飛ばす。
  func test_firstIndexAfterAndLastIndexBefore_skipEqualGroupAndReturnNilWhenNone() {
    let set: RedBlackTreeMultiSet = [10, 20, 20, 20, 30]

    let after = set.firstIndex(after: 20)
    XCTAssertEqual(after.map { set[$0] }, 30)
    XCTAssertEqual(after, set.index(before: set.endIndex))
    XCTAssertNil(set.firstIndex(after: 30))

    let before = set.lastIndex(before: 20)
    XCTAssertEqual(before.map { set[$0] }, 10)
    XCTAssertEqual(before, set.startIndex)
    XCTAssertNil(set.lastIndex(before: 10))

    XCTAssertEqual(set.lastIndex(before: 25), set.index(set.startIndex, offsetBy: 3))

    let empty = RedBlackTreeMultiSet<Int>()
    XCTAssertNil(empty.firstIndex(after: 0))
    XCTAssertNil(empty.lastIndex(before: 0))
  }
}

extension RedBlackTreeMultiSetSearchTests {

  func test_multiSet_equalRange_missingKeyIsEmptyAtInsertionPosition() {
    let set = RedBlackTreeMultiSet([10, 10, 20, 20])
    let position = set.index(set.startIndex, offsetBy: 2)
    let view = set[set.equalRange(15)]

    XCTAssertEqual(view.startIndex, position)
    XCTAssertEqual(view.endIndex, position)
  }

  func test_multiSet_equivalentExtremesPreserveFirstAndLastOccurrences() {
    var set = RedBlackTreeMultiSet<LabeledKey>()
    for label in ["a", "b", "c"] {
      set.insert(LabeledKey(order: 1, label: label))
    }

    XCTAssertEqual(set.first?.label, "a")
    XCTAssertEqual(set.min()?.label, "a")
    XCTAssertEqual(set.last?.label, "c")
    XCTAssertEqual(set.max()?.label, "c")
  }
}
