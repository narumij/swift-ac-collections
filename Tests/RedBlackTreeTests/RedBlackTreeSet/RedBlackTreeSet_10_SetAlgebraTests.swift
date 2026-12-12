import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetSetAlgebraTests: RedBlackTreeTestCase {

  /// unionが正しく動作すること
  func test_union() {
    // 事前条件: set1, set2
    let set1 = RedBlackTreeSet([1, 2, 3])
    let set2 = RedBlackTreeSet([3, 4, 5])

    // 実行: union
    let result = set1.union(set2)

    // 事後条件: 重複なしの和集合
    XCTAssertEqual(result.sorted(), [1, 2, 3, 4, 5])
  }

  /// formUnionが正しく動作すること
  func test_formUnion() {
    var set1 = RedBlackTreeSet([1, 2, 3])
    let set2 = RedBlackTreeSet([3, 4, 5])

    set1.formUnion(set2)

    XCTAssertEqual(set1.sorted(), [1, 2, 3, 4, 5])
  }

  /// intersectionが正しく動作すること
  func test_intersection() {
    let set1 = RedBlackTreeSet([1, 2, 3])
    let set2 = RedBlackTreeSet([3, 4, 5])

    let result = set1.intersection(set2)

    XCTAssertEqual(result.sorted(), [3])
  }

  /// formIntersectionが正しく動作すること
  func test_formIntersection() {
    var set1 = RedBlackTreeSet([1, 2, 3])
    let set2 = RedBlackTreeSet([3, 4, 5])

    set1.formIntersection(set2)

    XCTAssertEqual(set1.sorted(), [3])
  }

  /// symmetricDifferenceが正しく動作すること
  func test_symmetricDifference() {
    let set1 = RedBlackTreeSet([1, 2, 3])
    let set2 = RedBlackTreeSet([3, 4, 5])

    let result = set1.symmetricDifference(set2)

    XCTAssertEqual(result.sorted(), [1, 2, 4, 5])
  }

  /// formSymmetricDifferenceが正しく動作すること
  func test_formSymmetricDifference() {
    var set1 = RedBlackTreeSet([1, 2, 3])
    let set2 = RedBlackTreeSet([3, 4, 5])

    set1.formSymmetricDifference(set2)

    XCTAssertEqual(set1.sorted(), [1, 2, 4, 5])
  }
}

extension RedBlackTreeSetSetAlgebraTests {

  /// formUnionで相手の集合が空のとき、受け手の要素がそのまま残ること
  func test_formUnion_withEmptySet() {
    var set1 = RedBlackTreeSet([1, 2, 3])
    let set2 = RedBlackTreeSet<Int>()

    set1.formUnion(set2)

    XCTAssertEqual(set1.sorted(), [1, 2, 3])
  }

  /// formUnionで両方空集合のとき、結果も空であること
  func test_formUnion_bothEmpty() {
    var set1 = RedBlackTreeSet<Int>()
    let set2 = RedBlackTreeSet<Int>()

    set1.formUnion(set2)

    XCTAssertTrue(set1.isEmpty)
  }
}

extension RedBlackTreeSetSetAlgebraTests {

  /// formUnionでotherの先頭要素がselfより小さい場合、正しくマージされること
  func test_formUnion_otherElementsBeforeSelf() {
    var set1 = RedBlackTreeSet([2, 3])
    let set2 = RedBlackTreeSet([1])

    set1.formUnion(set2)

    XCTAssertEqual(set1.sorted(), [1, 2, 3])
  }
}

extension RedBlackTreeSetSetAlgebraTests {

  /// formSymmetricDifferenceで一部要素が異なる場合、正しく計算されること
  func test_formSymmetricDifference_partialOverlap() {
    var set1 = RedBlackTreeSet([1, 3])
    let set2 = RedBlackTreeSet([2, 3])

    set1.formSymmetricDifference(set2)

    XCTAssertEqual(set1.sorted(), [1, 2])
  }
}

extension RedBlackTreeSetSetAlgebraTests {

  /// formSymmetricDifferenceでotherが空の場合、全要素が保持されること
  func test_formSymmetricDifference_otherIsEmpty() {
    var set1 = RedBlackTreeSet([1, 2, 3])
    let set2 = RedBlackTreeSet<Int>()  // 空のセット

    set1.formSymmetricDifference(set2)

    XCTAssertEqual(set1.sorted(), [1, 2, 3])
  }
}

extension RedBlackTreeSetSetAlgebraTests {

  /// union操作で受け手が空集合の場合
  func test_union_withEmptyReceiver() {
    let a = RedBlackTreeSet<Int>()
    let b = RedBlackTreeSet([1, 2, 3])
    let result = a.union(b)
    XCTAssertEqual(Array(result), [1, 2, 3])
  }

  /// intersection操作で受け手が空集合の場合
  func test_intersection_withEmptyReceiver() {
    let a = RedBlackTreeSet<Int>()
    let b = RedBlackTreeSet([1, 2, 3])
    let result = a.intersection(b)
    XCTAssertTrue(result.isEmpty)
  }

  /// symmetricDifference操作で受け手が空集合の場合
  func test_symmetricDifference_withEmptyReceiver() {
    let a = RedBlackTreeSet<Int>()
    let b = RedBlackTreeSet([1, 2, 3])
    let result = a.symmetricDifference(b)
    XCTAssertEqual(Array(result), [1, 2, 3])
  }

  /// subtracting(_:) が相手に含まれる要素を除いた集合を返すこと
  func test_subtracting_removesElementsInOther() {
    let a = RedBlackTreeSet([1, 2, 3, 4, 5])
    let b = RedBlackTreeSet([3, 4, 5, 6, 7])
    let result = a.subtracting(b)
    XCTAssertEqual(result.sorted(), [1, 2])
  }

  /// subtract(_:) が正しく動作すること（勝手に生えるメソッド）
  func test_subtract_removesElementsInOtherInPlace() {
    var a = RedBlackTreeSet([1, 2, 3, 4, 5])
    let b = RedBlackTreeSet([3, 4, 5, 6, 7])
    a.subtract(b)
    XCTAssertEqual(a.sorted(), [1, 2])
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetDifferenceTests: RedBlackTreeTestCase {

  /// `difference(_:)`は相手に無い要素だけの新しい集合を返し、どちらの入力も変えないこと。
  func testDifferenceReturnsElementsOnlyInSelf() {
    let a = RedBlackTreeSet<Int>([1, 2, 3, 4])
    let b = RedBlackTreeSet<Int>([2, 4, 6])
    XCTAssertEqual(Array(a.difference(b)), [1, 3])
    XCTAssertEqual(Array(a), [1, 2, 3, 4])
    XCTAssertEqual(Array(b), [2, 4, 6])
    XCTAssertEqual(Array(a.difference(RedBlackTreeSet<Int>())), [1, 2, 3, 4])
  }

  /// `formDifference(_:)`は相手に含まれる要素を自分から取り除くこと。
  func testFormDifferenceRemovesElementsInOther() {
    var a = RedBlackTreeSet<Int>([1, 2, 3, 4])
    a.formDifference(RedBlackTreeSet<Int>([2, 4, 6]))
    XCTAssertEqual(Array(a), [1, 3])
  }

  /// form系の集合演算は変更するコピーだけを変え、バッファを共有していた元の集合と相手の集合を
  /// 変えないこと。どの演算も受け手の内容が実際に変わる入力を使う（RBT-042 S3）
  func testFormOperationsChangeOnlyTheReceiver() {
    let original = RedBlackTreeSet<Int>([1, 2, 3, 4])
    let other = RedBlackTreeSet<Int>([3, 4, 5])
    let cases:
      [(
        name: String,
        operation: (inout RedBlackTreeSet<Int>, RedBlackTreeSet<Int>) -> Void,
        expected: [Int]
      )] = [
        ("formUnion", { $0.formUnion($1) }, [1, 2, 3, 4, 5]),
        ("formIntersection", { $0.formIntersection($1) }, [3, 4]),
        (
          "formSymmetricDifference", { $0.formSymmetricDifference($1) },
          [1, 2, 5]
        ), ("formDifference", { $0.formDifference($1) }, [1, 2]),
      ]

    for (name, operation, expected) in cases {
      var receiver = original
      operation(&receiver, other)
      XCTAssertEqual(Array(receiver), expected, name)
      XCTAssertEqual(Array(original), [1, 2, 3, 4], name)
      XCTAssertEqual(Array(other), [3, 4, 5], name)
    }
  }
}

extension RedBlackTreeSetSetAlgebraTests {

  /// 別々に構築した同内容の集合の対称差は空になり、両入力は変わらないこと。
  func test_symmetricDifference_equalContentsReturnsEmptyAndPreservesInputs() {
    let a = RedBlackTreeSet([2, 4, 8])
    let b = RedBlackTreeSet([8, 4, 2])

    let result = a.symmetricDifference(b)

    XCTAssertTrue(result.isEmpty)
    XCTAssertEqual(Array(a), [2, 4, 8])
    XCTAssertEqual(Array(b), [2, 4, 8])
  }
}
