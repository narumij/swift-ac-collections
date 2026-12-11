import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetSearchTests: RedBlackTreeTestCase {

  /// contains(_:) が要素存在確認を正しく行うこと
  func test_contains_shouldReturnCorrectResult() {
    // 事前: 集合に [1, 3, 5, 7, 9]
    let set = RedBlackTreeSet([1, 3, 5, 7, 9])

    // 事後: 含まれる要素についてtrue、含まれない要素についてfalse
    XCTAssertTrue(set.contains(3))
    XCTAssertFalse(set.contains(4))
  }

  /// lowerBound(_:) が指定要素以上の最初の位置を返すこと
  func test_lowerBound_shouldReturnCorrectIndex() {
    let set = RedBlackTreeSet([2, 4, 6, 8, 10])

    let index = set.lowerBound(5)
    XCTAssertEqual(set[index], 6)

    let indexAtOrBelow = set.lowerBound(2)
    XCTAssertEqual(set[indexAtOrBelow], 2)

    let indexAtEnd = set.lowerBound(11)
    XCTAssertEqual(indexAtEnd, set.endIndex)
  }

  /// upperBound(_:) が指定要素より大きい最初の位置を返すこと
  func test_upperBound_shouldReturnCorrectIndex() {
    let set = RedBlackTreeSet([2, 4, 6, 8, 10])

    let index = set.upperBound(6)
    XCTAssertEqual(set[index], 8)

    let indexAtOrAbove = set.upperBound(10)
    XCTAssertEqual(indexAtOrAbove, set.endIndex)
  }

  /// equalRange(_:) が指定要素の範囲（下限と上限）を返すこと
  func test_equalRange_shouldReturnCorrectRange() {
    let set = RedBlackTreeSet([1, 2, 3, 4, 5])

    let r = set.equalRange(3)
    let view = set[r]
    XCTAssertEqual(Array(view), [3])
    XCTAssertEqual(view.startIndex, set.index(set.startIndex, offsetBy: 2))
    XCTAssertEqual(view.endIndex, set.index(set.startIndex, offsetBy: 3))
  }

  /// firstIndex(of:) が要素の最初の位置を返すこと
  func test_firstIndex_of_shouldReturnCorrectIndex() {
    let set = RedBlackTreeSet([1, 2, 3, 4, 5])

    let index = set.firstIndex(of: 4)
    XCTAssertNotNil(index)
    XCTAssertEqual(set[index!], 4)

    let notFoundIndex = set.firstIndex(of: 10)
    XCTAssertNil(notFoundIndex)
  }

  /// first(where:) が条件を満たす最初の要素を返すこと
  func test_first_where_shouldReturnCorrectElement() {
    let set = RedBlackTreeSet([1, 2, 3, 4, 5])

    let element = set.first { $0 % 2 == 0 }
    XCTAssertEqual(element, 2)

    let noMatchElement = set.first { $0 > 10 }
    XCTAssertNil(noMatchElement)
  }

  /// min() と max() が集合の最小値と最大値を返すこと
  func test_min_max_shouldReturnCorrectValues() {
    let set = RedBlackTreeSet([10, 20, 30, 40, 50])

    XCTAssertEqual(set.min(), 10)
    XCTAssertEqual(set.max(), 50)

    let emptySet = RedBlackTreeSet<Int>()
    XCTAssertNil(emptySet.min())
    XCTAssertNil(emptySet.max())
  }
}

extension RedBlackTreeSetSearchTests {

  /// first が集合の最初の要素を返すこと
  func test_first_shouldReturnFirstElement() {
    let set = RedBlackTreeSet([3, 1, 4, 2])
    XCTAssertEqual(set.first, 1)

    let emptySet = RedBlackTreeSet<Int>()
    XCTAssertNil(emptySet.first)
  }

  /// last が集合の最後の要素を返すこと
  func test_last_shouldReturnLastElement() {
    let set = RedBlackTreeSet([3, 1, 4, 2])
    XCTAssertEqual(set.last, 4)

    let emptySet = RedBlackTreeSet<Int>()
    XCTAssertNil(emptySet.last)
  }
}

extension RedBlackTreeSetSearchTests {

  /// elements(in:) が指定範囲の要素を正しく返すこと (半開区間)
  func test_elementsInRange() {
    let set = RedBlackTreeSet([1, 2, 3, 4, 5, 6, 7])
    let sub = set.elements(in: 3 ..< 6)
    XCTAssertEqual(sub + [], [3, 4, 5])
  }

  /// elements(in:) が指定範囲の要素を正しく返すこと (閉区間)
  func test_elementsInClosedRange() {
    let set = RedBlackTreeSet([1, 2, 3, 4, 5, 6, 7])
    let sub = set.elements(in: 3 ... 6)
    XCTAssertEqual(sub + [], [3, 4, 5, 6])
  }

  /// 値の半開範囲を指定する添字が、その範囲の要素を返すこと
  func test_subscriptValueRange() {
    let set = RedBlackTreeSet([1, 2, 3, 4, 5, 6, 7])
    let sub = set[3 ..< 6]
    XCTAssertEqual(sub + [], [3, 4, 5])
  }

  /// 値の閉範囲を指定する添字が、両端を含む要素を返すこと
  func test_subscriptClosedValueRange() {
    let set = RedBlackTreeSet([1, 2, 3, 4, 5, 6, 7])
    let sub = set[3 ... 6]
    XCTAssertEqual(sub + [], [3, 4, 5, 6])
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetCountOfTests: RedBlackTreeTestCase {

  /// `count(of:)`は、要素を含めば1、含まなければ0を返すこと。
  func testCountOfIsOneOrZero() {
    let s = RedBlackTreeSet<Int>([1, 2, 3])
    XCTAssertEqual(s.count(of: 2), 1)
    XCTAssertEqual(s.count(of: 9), 0)
  }
}

extension RedBlackTreeSetSearchTests {

  /// firstIndex(after:)は指定値より大きい最初の要素、lastIndex(before:)は指定値より小さい
  /// 最後の要素を指し、該当がなければnilを返すこと。指定値と等しい要素は含まない。
  func test_firstIndexAfterAndLastIndexBefore_skipEqualAndReturnNilWhenNone() {
    let set: RedBlackTreeSet = [10, 20, 30]

    XCTAssertEqual(set.firstIndex(after: 20).map { set[$0] }, 30)
    XCTAssertEqual(set.firstIndex(after: 15).map { set[$0] }, 20)
    XCTAssertNil(set.firstIndex(after: 30))

    XCTAssertEqual(set.lastIndex(before: 20).map { set[$0] }, 10)
    XCTAssertEqual(set.lastIndex(before: 25).map { set[$0] }, 20)
    XCTAssertNil(set.lastIndex(before: 10))

    let empty = RedBlackTreeSet<Int>()
    XCTAssertNil(empty.firstIndex(after: 0))
    XCTAssertNil(empty.lastIndex(before: 0))
  }
}
