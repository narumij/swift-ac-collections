// SPDX-License-Identifier: Apache-2.0

#if DEBUG
import XCTest

// 多重集合の一つの同値類に注目し、3 つの出現回数 a, b, c を非負整数とする。
// 具体的な木を生成せず、各法則を破る a, b, c が存在するかを調べる。
final class MultiSetAlgebraLawTests: XCTestCase {

  private let a = Expression([1, 0, 0])
  private let b = Expression([0, 1, 0])
  private let c = Expression([0, 0, 1])
  private let zero = Expression([0, 0, 0])

  func test_multiplicityLaws() {
    func equal(_ x: Expression, _ y: Expression, line: UInt = #line) {
      XCTAssertFalse(hasUnequalValues(x, y), "等式に反例あり", line: line)
    }

    // x ≥ 0 ⇔ y ≥ 0
    func equivalent(_ x: Expression, _ y: Expression, line: UInt = #line) {
      XCTAssertFalse(hasDifferentSigns(x, y), "同値条件に反例あり", line: line)
    }

    equal(minimum(a, a), a)
    equal(minimum(a, b), minimum(b, a))
    equal(minimum(minimum(a, b), c), minimum(a, minimum(b, c)))
    equal(minimum(a, maximum(a, b)), a)
    equal(minimum(a, maximum(b, c)), maximum(minimum(a, b), minimum(a, c)))

    equal(maximum(a, a), a)
    equal(maximum(a, b), maximum(b, a))
    equal(maximum(maximum(a, b), c), maximum(a, maximum(b, c)))
    equal(maximum(a, minimum(a, b)), a)
    equal(maximum(a, minimum(b, c)), minimum(maximum(a, b), maximum(a, c)))

    equal(maximum(a, zero), a)
    equal(minimum(a, zero), zero)
    equal(a + zero, a)
    equal(a + b, b + a)
    equal((a + b) + c, a + (b + c))
    equal(difference(a, b) + minimum(a, b), a)
    equal(maximum(a, b) + minimum(a, b), a + b)
    equal(symmetricDifference(a, b), maximum(difference(a, b), difference(b, a)))
    equal(symmetricDifference(a, b), symmetricDifference(b, a))
    equal(symmetricDifference(a, a), zero)

    // a − b ≤ c ⇔ a ≤ b + c （左辺の差は 0 で打ち切る）
    equivalent(c - difference(a, b), b + c - a)

    // a ≤ b ⇔ min(a,b) = a ⇔ max(a,b) = b ⇔ a − b = 0
    equivalent(b - a, minimum(a, b) - a)
    equivalent(b - a, b - maximum(a, b))
    equivalent(b - a, zero - difference(a, b))

    // a + c = b + c ⇔ a = b。絶対差の符号を反転すると、0 以上になるのは等しいときだけ。
    equivalent(zero - symmetricDifference(a + c, b + c), zero - symmetricDifference(a, b))
    equal(difference(difference(a, b), c), difference(a, b + c))
    equal(difference(a + c, b + c), difference(a, b))
    equal(minimum(a, b) + c, minimum(a + c, b + c))
    equal(symmetricDifference(a, b), difference(maximum(a, b), minimum(a, b)))
  }

  func test_detectsCounterexamples() {
    XCTAssertTrue(hasUnequalValues(zero, a))
    XCTAssertTrue(hasDifferentSigns(zero - a, zero))

    // a = 1, b = 2 では SetAlgebra の差の式は 1、多重集合の差は 0。
    XCTAssertTrue(hasUnequalValues(minimum(a, symmetricDifference(a, b)), difference(a, b)))
    // a = 2, b = 1 では差と右辺の積に 1 個残る。
    XCTAssertTrue(hasUnequalValues(minimum(difference(a, b), b), zero))
    // a = b = 1, c = 2 では左辺が 2、右辺が 0。
    XCTAssertTrue(hasUnequalValues(
      symmetricDifference(symmetricDifference(a, b), c),
      symmetricDifference(a, symmetricDifference(b, c))))
    // a ≤ b ⇔ a = b は a = 0, b = 1 で破れる。
    XCTAssertTrue(hasDifferentSigns(b - a, zero - symmetricDifference(a, b)))
  }

  private func difference(_ x: Expression, _ y: Expression) -> Expression {
    maximum(x - y, zero)
  }

  private func symmetricDifference(_ x: Expression, _ y: Expression) -> Expression {
    maximum(x - y, y - x)
  }

  // [p, q, r] は p*a + q*b + r*c。各条件はこの式が 0 以上であることを表す。
  private typealias Linear = [Int]

  private struct Piece {
    let value: Linear
    let conditions: [Linear]
  }

  private struct Expression {
    let pieces: [Piece]

    init(_ coefficients: Linear) {
      pieces = [Piece(value: coefficients, conditions: [])]
    }

    init(_ x: Self, _ y: Self, combine: (Linear, Linear, [Linear]) -> [Piece]) {
      pieces = x.pieces.flatMap { lhs in
        y.pieces.flatMap { rhs in
          combine(lhs.value, rhs.value, lhs.conditions + rhs.conditions)
        }
      }
    }

    static func + (x: Self, y: Self) -> Self {
      Self(x, y) { a, b, conditions in
        [Piece(value: zip(a, b).map(+), conditions: conditions)]
      }
    }

    static func - (x: Self, y: Self) -> Self {
      Self(x, y) { a, b, conditions in
        [Piece(value: zip(a, b).map(-), conditions: conditions)]
      }
    }
  }

  private func maximum(_ x: Expression, _ y: Expression) -> Expression {
    Expression(x, y) { a, b, conditions in
      [
        Piece(value: a, conditions: conditions + [zip(a, b).map(-)]),
        Piece(value: b, conditions: conditions + [zip(b, a).map(-)]),
      ]
    }
  }

  private func minimum(_ x: Expression, _ y: Expression) -> Expression {
    zero - maximum(zero - x, zero - y)
  }

  private func hasUnequalValues(_ x: Expression, _ y: Expression) -> Bool {
    (x - y).pieces.contains { piece in
      feasible(piece.conditions, positive: piece.value)
        || feasible(piece.conditions, positive: piece.value.map(-))
    }
  }

  private func hasDifferentSigns(_ x: Expression, _ y: Expression) -> Bool {
    x.pieces.contains { lhs in
      y.pieces.contains { rhs in
        let conditions = lhs.conditions + rhs.conditions
        return feasible(conditions + [lhs.value], positive: rhs.value.map(-))
          || feasible(conditions + [rhs.value], positive: lhs.value.map(-))
      }
    }
  }

  // 反例には厳密な不等式が一つある。整数では p*a + q*b + r*c > 0 は ≥ 1 と同じ。
  // 有理数解があれば正の共通分母を掛けて整数解にできる（他の条件はすべて斉次）。
  // よって有理数上で Fourier–Motzkin 消去を行えばよい。
  private func feasible(_ conditions: [Linear], positive: Linear) -> Bool {
    // 各行 [p, q, r, s] は p*a + q*b + r*c + s ≥ 0。
    var rows = conditions.map { $0 + [0] }
    rows += [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], positive + [-1]]
    for i in 0..<3 {
      let lower = rows.filter { $0[i] > 0 }
      let upper = rows.filter { $0[i] < 0 }
      rows.removeAll { $0[i] != 0 }
      // 下限と上限の全組で、両辺を正の整数倍して第 i 変数を消す。
      for l in lower {
        for u in upper {
          rows.append(zip(l, u).map { $0 * (-u[i]) + $1 * l[i] })
        }
      }
    }
    return rows.allSatisfy { $0[3] >= 0 }
  }
}
#endif
