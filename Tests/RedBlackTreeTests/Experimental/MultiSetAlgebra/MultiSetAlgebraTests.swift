//
//  MultiSetAlgebraTests.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/12/13.
//

// RedBlackTreeMultiSet を SetAlgebra に仮適合させた検査結果（2026-12-13、Debug）
//
// 0 と 1 をそれぞれ 0〜3 個含む多重集合 16 通りの全 256 組で、
// SetAlgebra の説明に列挙された公理はすべて成立した。
//
// 一方、個々の操作には Set との違いがある。
// - insert は同値要素があっても追加し、inserted は true になる。
// - remove を 1 件削除として実装すると、削除後も contains が true になり得る。
// - symmetricDifference は双方にある要素でも個数の差だけ残す。
// - [1] から [1, 1] を引くと、既定の subtracting と subtract は [1] を残す。
//   左辺と対称差の共通部分を取るため。多重集合の difference では空になる。
//
// この範囲で公理を満たしても、既定実装が多重集合に適するとは限らない。

// MultiSetAlgebra の公理と数学的性質
//
// 同値な要素を一つの種類 e として、X に含まれる個数を a = X.count(of: e) とする。
// 全種類の個数が一致すれば多重集合は等しい。従って以下の等式は任意の e に
// ついて示せばよい。b, c は Y, Z での個数。いずれも 0 以上の整数とする。
//
// 1. 出現回数と等価性
//    空集合の個数は常に 0。有限列からの初期化は各項の個数を足すので順序に依存しない。
//    どの演算も入力の個数だけで結果が決まり、両方で 0 の種類は増えない。
//    従って同値な入力を置き換えても結果は等しく、有限な多重集合に閉じる。
//
// 2. 包含関係と和・積
//    a ≤ b ⇔ min(a,b) = a ⇔ max(a,b) = b。反射律・反対称律・推移律は ≤ から従う。
//    min(a,b) = 0 ⇔ a = 0 または b = 0 なので、積が空なら共通の種類はない。
//    max と min は順序や括弧によらず最大値・最小値を選ぶ。よって交換・結合・冪等。
//    min(a,b) ≤ a ≤ max(a,b) から吸収律。分配律は b ≤ c としてよい。
//    min(a,b) ≤ min(a,c) なので min(a,max(b,c)) = min(a,c) = max(min(a,b),min(a,c))。
//    max(a,b) ≤ max(a,c) から逆の分配律も同様に従う。
//
// 3. 加算と差
//    加算は整数の加算を引き継ぎ、単位元は 0。差は d = max(a-b,0) とする。
//    c ≥ 0 より d ≤ c ⇔ a-b ≤ c ⇔ a ≤ b+c。従って X − Y ⊆ Z ⇔ X ⊆ Y + Z。
//    a ≥ b なら d+b = a、a < b なら d+a = a。よって (X − Y) + (X ∩ Y) = X。
//    max と min は a,b を並べ替えたものなので (X ∪ Y) + (X ∩ Y) = X + Y。
//
// 4. 対称差
//    両方向の差の少なくとも一方は 0。大きい方は |a-b| なので
//    X △ Y = (X − Y) ∪ (Y − X)。交換律と自己相殺が成立する。
//    個数 1,1,2 を左からまとめると 2、右からまとめると 0 で結合律は成立しない。
//
// 5. 単発の挿入・削除
//    対象の種類でだけ 1、他で 0 の多重集合を足す、または引く。
//    対象の個数が正だったときに限り、削除で個数が減る。
//
// 以上は自然数上の導出。実装との照合は中間結果も表現可能な有限の入力で行う。
// 同値な個体のどれを残すかは多重集合の等式では決めない。

#if DEBUG
import XCTest
import RedBlackTreeCollections

final class ExperimentalMultiSetAlgebraTests: RedBlackTreeTestCase {

  private typealias Bag = RedBlackTreeMultiSet<Int>

  // 通常の集合との違いを示す具体例
  func test_duplicateInsertAndSingleRemovalDifferFromSet() {
    var bag: Bag = [1]
    XCTAssertTrue(bag.insert(1).inserted)
    XCTAssertEqual(bag, [1, 1])
    XCTAssertTrue(bag.eraseUnique(1))
    XCTAssertTrue(bag.contains(1))
  }

  func test_symmetricDifferenceRetainsSharedMemberWithUnequalCounts() {
    let x: Bag = [1]
    let y: Bag = [1, 1]
    XCTAssertTrue(x.contains(1))
    XCTAssertTrue(y.contains(1))
    XCTAssertEqual(x.symmetricDifference(y), [1])
  }

  func test_intersectionWithSymmetricDifferenceIsNotMultiSetDifference() {
    let x: Bag = [1]
    let y: Bag = [1, 1]
    XCTAssertEqual(x.difference(y), [])
    XCTAssertEqual(x.intersection(x.symmetricDifference(y)), [1])
  }

  // 公理のテスト。MultiSetAlgebra の各操作を出現回数で定義する。
  func test_multiSetAlgebraAxioms() {
    checkAxioms(Bag.self)
  }

  private func checkAxioms<S: MultiSetAlgebra>(_ type: S.Type) where S.Element == Int {
    let empty = S()
    XCTAssertEqual(empty, [])
    for e in 0...2 {
      XCTAssertEqual(empty.count(of: e), 0)
    }

    let literal: S = [1, 0, 1]
    XCTAssertEqual(literal.count(of: 0), 1)
    XCTAssertEqual(literal.count(of: 1), 2)
    XCTAssertEqual(literal.count(of: 2), 0)
    XCTAssertEqual(literal, [0, 1, 1])

    var inputs: [S] = []
    for zeros in 0...3 {
      for ones in 0...3 {
        var x = S()
        for _ in 0..<zeros { x.insert(0) }
        for _ in 0..<ones { x.insert(1) }
        XCTAssertEqual(x.count(of: 0), zeros)
        XCTAssertEqual(x.count(of: 1), ones)
        XCTAssertEqual(x.count(of: 2), 0)
        inputs.append(x)
      }
    }

    for x in inputs {
      for member in 0...2 {
        var added = x
        let result = added.insert(member)
        XCTAssertTrue(result.inserted)
        XCTAssertEqual(result.memberAfterInsert, member)

        var removed = x
        XCTAssertEqual(removed.eraseUnique(member), x.count(of: member) > 0)
        for e in 0...2 {
          let a = x.count(of: e)
          let delta = e == member ? 1 : 0
          XCTAssertEqual(added.count(of: e), a + delta)
          XCTAssertEqual(removed.count(of: e), max(a - delta, 0))
        }
      }

      for y in inputs {
        let sameCounts = (0...2).allSatisfy { x.count(of: $0) == y.count(of: $0) }
        XCTAssertEqual(x == y, sameCounts)
        checkOperationAxioms(x, y)
      }
    }
  }

  private func checkOperationAxioms<S: MultiSetAlgebra>(_ x: S, _ y: S) where S.Element == Int {
    let union = x.union(y)
    let intersection = x.intersection(y)
    let difference = x.difference(y)
    let symmetricDifference = x.symmetricDifference(y)
    let sum = x.inserting(contentsOf: y)

    for e in 0...2 {
      let a = x.count(of: e)
      let b = y.count(of: e)
      XCTAssertEqual(union.count(of: e), max(a, b))
      XCTAssertEqual(intersection.count(of: e), min(a, b))
      XCTAssertEqual(difference.count(of: e), max(a - b, 0))
      XCTAssertEqual(symmetricDifference.count(of: e), abs(a - b))
      XCTAssertEqual(sum.count(of: e), a + b)
    }

    var copy = x
    copy.formUnion(y)
    XCTAssertEqual(copy, union)
    copy = x
    copy.formIntersection(y)
    XCTAssertEqual(copy, intersection)
    copy = x
    copy.formDifference(y)
    XCTAssertEqual(copy, difference)
    copy = x
    copy.formSymmetricDifference(y)
    XCTAssertEqual(copy, symmetricDifference)
    copy = x
    copy.insert(contentsOf: y)
    XCTAssertEqual(copy, sum)
  }

  // 数学的性質のテスト。公理から導ける演算間の関係を確認する。
  func test_unionAndIntersectionAreIdempotentAndRespectEmptyBag() {
    for (_, x) in samples() {
      XCTAssertEqual(x.intersection(x), x)
      XCTAssertEqual(x.intersection([]), [])
      XCTAssertEqual(x.union(x), x)
      XCTAssertEqual(x.union([]), x)
    }
  }

  func test_decompositionOfDifferenceSymmetricDifferenceAndSum() {
    let inputs = samples()
    for (_, x) in inputs {
      for (_, y) in inputs {
        let difference = x.difference(y)
        let intersection = x.intersection(y)
        XCTAssertEqual(difference.inserting(contentsOf: intersection), x)
        XCTAssertEqual(x.symmetricDifference(y), difference.union(y.difference(x)))
        XCTAssertEqual(x.inserting(contentsOf: y), x.union(y).inserting(contentsOf: intersection))
      }
    }
  }

  private func samples() -> [(counts: [Int], bag: Bag)] {
    var result: [(counts: [Int], bag: Bag)] = []
    for zeros in 0...3 {
      for ones in 0...3 {
        let elements = Array(repeating: 0, count: zeros) + Array(repeating: 1, count: ones)
        result.append(([zeros, ones, 0], Bag(elements)))
      }
    }
    return result
  }

  // 1. 出現回数と等価性
  func test_countsAndEqualityMatchInputMultiplicities() {
    func elements(_ counts: [Int]) -> [Int] {
      counts.indices.flatMap { repeatElement($0, count: counts[$0]) }
    }

    let inputs = samples()
    for (a, x) in inputs {
      XCTAssertEqual(Array(x), elements(a))
      XCTAssertEqual(x.isEmpty, a.allSatisfy { $0 == 0 })
      for e in a.indices {
        XCTAssertEqual(x.count(of: e), a[e])
      }
      for (b, y) in inputs {
        XCTAssertEqual(x == y, a == b)
        func expected(_ combine: (Int, Int) -> Int) -> [Int] {
          elements(a.indices.map { combine(a[$0], b[$0]) })
        }
        XCTAssertEqual(Array(x.union(y)), expected(max))
        XCTAssertEqual(Array(x.intersection(y)), expected(min))
        XCTAssertEqual(Array(x.difference(y)), expected { max($0 - $1, 0) })
        XCTAssertEqual(Array(x.symmetricDifference(y)), expected { abs($0 - $1) })
        XCTAssertEqual(Array(x.inserting(contentsOf: y)), expected(+))
      }
    }
  }

  // 2. 包含関係と和・積
  func test_inclusionAgreesWithIntersectionAndUnion() {
    let inputs = samples()
    for (a, x) in inputs {
      XCTAssertTrue(x.isSubset(of: x))
      for (b, y) in inputs {
        XCTAssertEqual(x.isSubset(of: y) && y.isSubset(of: x), x == y)
        let included = a.indices.allSatisfy { a[$0] <= b[$0] }
        let intersection = x.intersection(y)
        let union = x.union(y)
        XCTAssertEqual(intersection == x, included)
        XCTAssertEqual(union == y, included)
        XCTAssertEqual(intersection, y.intersection(x))
        XCTAssertEqual(union, y.union(x))
        XCTAssertEqual(x.union(intersection), x)
        XCTAssertEqual(x.intersection(union), x)
      }
    }
  }

  func test_inclusionIsTransitiveAndUnionAndIntersectionDistribute() {
    let inputs = samples()
    for (_, x) in inputs {
      for (_, y) in inputs {
        let isSubset = x.isSubset(of: y)
        let xy = x.intersection(y)
        let union = x.union(y)
        for (_, z) in inputs {
          let xz = x.intersection(z)
          let yz = y.intersection(z)
          let otherUnion = y.union(z)
          if isSubset, y.isSubset(of: z) {
            XCTAssertTrue(x.isSubset(of: z))
            XCTAssertEqual(xz, x)
          }
          XCTAssertEqual(xy.intersection(z), x.intersection(yz))
          XCTAssertEqual(union.union(z), x.union(otherUnion))
          XCTAssertEqual(x.intersection(otherUnion), xy.union(xz))
          XCTAssertEqual(x.union(yz), union.intersection(x.union(z)))
        }
      }
    }
  }

  // 3. 加算と差
  func test_additionHasIdentityAndIsCommutativeAndAssociative() {
    let inputs = samples()
    for (_, x) in inputs {
      XCTAssertEqual(x.inserting(contentsOf: Bag()), x)
      XCTAssertEqual(Bag().inserting(contentsOf: x), x)
      for (_, y) in inputs {
        let sum = x.inserting(contentsOf: y)
        XCTAssertEqual(sum, y.inserting(contentsOf: x))
        for (_, z) in inputs {
          XCTAssertEqual(sum.inserting(contentsOf: z), x.inserting(contentsOf: y.inserting(contentsOf: z)))
        }
      }
    }
  }

  func test_differenceIsIncludedInZExactlyWhenXIsIncludedInSum() {
    let inputs = samples()
    for (a, x) in inputs {
      for (b, y) in inputs {
        let difference = x.difference(y)
        for (c, z) in inputs {
          let sum = y.inserting(contentsOf: z)
          let expected = a.indices.allSatisfy { a[$0] <= b[$0] + c[$0] }
          XCTAssertEqual(difference.isSubset(of: z), expected)
          XCTAssertEqual(x.isSubset(of: sum), expected)
        }
      }
    }
  }

  // 4. 対称差
  func test_symmetricDifferenceIsCommutativeAndCancelsEqualInputs() {
    let inputs = samples()
    for (_, x) in inputs {
      XCTAssertEqual(x.symmetricDifference(x), [])
      for (_, y) in inputs {
        XCTAssertEqual(x.symmetricDifference(y), y.symmetricDifference(x))
      }
    }
  }

  func test_symmetricDifferenceIsNotAssociative() {
    let x: Bag = [1]
    let y: Bag = [1]
    let z: Bag = [1, 1]
    XCTAssertEqual(x.symmetricDifference(y).symmetricDifference(z), [1, 1])
    XCTAssertEqual(x.symmetricDifference(y.symmetricDifference(z)), [])
  }

  // 5. 単発の挿入・削除
  func test_insertingOneOccurrenceAddsASingleton() {
    func check<S: MultiSetAlgebra>(_ original: S) where S.Element == Int {
      var bag = original
      let result = bag.insert(1)

      XCTAssertTrue(result.inserted)
      XCTAssertEqual(result.memberAfterInsert, 1)
      XCTAssertEqual(bag.count(of: 1), original.count(of: 1) + 1)
      XCTAssertEqual(bag, original.inserting(contentsOf: [1]))
    }

    check(Bag())
    check(Bag([1, 2]))
  }

  func test_erasingOneOccurrenceSubtractsASingleton() {
    func check<S: MultiSetAlgebra>(_ original: S) where S.Element == Int {
      var bag = original
      let removed = bag.eraseUnique(1)
      let count = original.count(of: 1)

      XCTAssertEqual(removed, count > 0)
      XCTAssertEqual(bag.count(of: 1), max(count - 1, 0))
      XCTAssertEqual(bag, original.difference([1]))
    }

    check(Bag([2]))
    check(Bag([1, 2]))
    check(Bag([1, 1, 2]))
  }

  func test_sequenceAndLiteralPreserveMultiplicity() {
    func check<S: MultiSetAlgebra>(_ type: S.Type) where S.Element == Int {
      let input = SinglePassSequence([1, 0, 1])
      let bag = S(input)
      XCTAssertEqual(bag, [0, 1, 1])
      XCTAssertEqual(bag.count(of: 1), 2)
      XCTAssertEqual(input.makeIteratorCount, 1)
      XCTAssertTrue(input.isExhausted)
      XCTAssertFalse(bag.isEmpty)
      XCTAssertTrue(S().isEmpty)
      XCTAssertTrue(S([Int]()).isEmpty)
    }

    check(Bag.self)
  }

  func test_inclusionAndDisjointnessRespectMultiplicities() {
    func check<S: MultiSetAlgebra>(_ x: S, _ y: S, a: [Int], b: [Int]) where S.Element == Int {
      let subset = a.indices.allSatisfy { a[$0] <= b[$0] }
      let superset = a.indices.allSatisfy { a[$0] >= b[$0] }
      let disjoint = a.indices.allSatisfy { a[$0] == 0 || b[$0] == 0 }
      XCTAssertEqual(x.isSubset(of: y), subset)
      XCTAssertEqual(x.isSuperset(of: y), superset)
      XCTAssertEqual(x.isStrictSubset(of: y), subset && a != b)
      XCTAssertEqual(x.isStrictSuperset(of: y), superset && a != b)
      XCTAssertEqual(x.isDisjoint(with: y), disjoint)
    }

    let inputs = samples()
    for (a, x) in inputs {
      for (b, y) in inputs {
        check(x, y, a: a, b: b)
      }
    }
  }

  func test_subtractionRemovesAtMostTheAvailableOccurrences() {
    func check<S: MultiSetAlgebra>(_ x: S, _ y: S, a: [Int], b: [Int]) where S.Element == Int {
      let result = x.subtracting(y)
      var copy = x
      copy.subtract(y)
      XCTAssertEqual(copy, result)
      for e in a.indices {
        XCTAssertEqual(result.count(of: e), max(a[e] - b[e], 0))
        XCTAssertEqual(x.count(of: e), a[e])
        XCTAssertEqual(y.count(of: e), b[e])
      }
    }

    let inputs = samples()
    for (a, x) in inputs {
      for (b, y) in inputs {
        check(x, y, a: a, b: b)
      }
    }
  }

  func test_equalInputsAreInterchangeableAcrossOperations() {
    struct Member: Comparable {
      let key: Int
      let label: String

      static func == (lhs: Self, rhs: Self) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.key < rhs.key }
    }

    func check<S: MultiSetAlgebra>(_ x: S, _ y: S, _ z: S) where S.Element == Member {
      XCTAssertEqual(x, y)
      XCTAssertEqual(x.count(of: Member(key: 1, label: "probe")), 2)
      XCTAssertEqual(x.union(z), y.union(z))
      XCTAssertEqual(x.intersection(z), y.intersection(z))
      XCTAssertEqual(x.difference(z), y.difference(z))
      XCTAssertEqual(z.difference(x), z.difference(y))
      XCTAssertEqual(x.symmetricDifference(z), y.symmetricDifference(z))
      XCTAssertEqual(x.inserting(contentsOf: z), y.inserting(contentsOf: z))
      XCTAssertEqual(x.isSubset(of: z), y.isSubset(of: z))
      XCTAssertEqual(x.isDisjoint(with: z), y.isDisjoint(with: z))
    }

    let x: RedBlackTreeMultiSet<Member> = [
      .init(key: 1, label: "a"), .init(key: 2, label: "b"), .init(key: 1, label: "c"),
    ]
    let y: RedBlackTreeMultiSet<Member> = [
      .init(key: 2, label: "x"), .init(key: 1, label: "y"), .init(key: 1, label: "z"),
    ]
    check(x, y, [.init(key: 1, label: "d"), .init(key: 3, label: "e")])
  }

  func test_addingSameBagPreservesEqualityDifferenceAndIntersection() {
    let inputs = samples()
    for (_, x) in inputs {
      for (_, y) in inputs {
        let equal = x == y
        let difference = x.difference(y)
        let intersection = x.intersection(y)
        for (_, z) in inputs {
          let xz = x.inserting(contentsOf: z)
          let yz = y.inserting(contentsOf: z)
          XCTAssertEqual(xz == yz, equal)
          XCTAssertEqual(xz.difference(yz), difference)
          XCTAssertEqual(xz.intersection(yz), intersection.inserting(contentsOf: z))
        }
      }
    }
  }

  func test_successiveDifferencesSubtractTheSum() {
    let inputs = samples()
    for (_, x) in inputs {
      for (_, y) in inputs {
        let difference = x.difference(y)
        for (_, z) in inputs {
          XCTAssertEqual(difference.difference(z), x.difference(y.inserting(contentsOf: z)))
        }
      }
    }
  }

  func test_symmetricDifferenceIsUnionMinusIntersection() {
    let inputs = samples()
    for (_, x) in inputs {
      for (_, y) in inputs {
        XCTAssertEqual(x.symmetricDifference(y), x.union(y).difference(x.intersection(y)))
      }
    }
  }
}
#endif
