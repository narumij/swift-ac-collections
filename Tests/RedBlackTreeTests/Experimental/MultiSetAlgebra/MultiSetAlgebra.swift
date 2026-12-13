// SPDX-License-Identifier: Apache-2.0

#if DEBUG

/// 有限多重集合。要素の同値関係は適合型ごとに固定する。
/// 各同値類の出現回数は非負整数で、すべての出現回数が一致するとき、かつそのときに限り等しい。
/// 空の多重集合ではすべて 0 回。リテラルと有限列からの初期化では重複をすべて数える。
///
/// 以下の a, b は任意の同値類の左辺・右辺での出現回数。変更版は同じ結果で自身を置き換える。
/// 単発の操作は対象の同値類だけを変更する。各式は結果を表現できる範囲で適用する。
/// 包含はすべての同値類で a ≤ b、真包含はさらに少なくとも一つで a < b。
/// 互いに素である条件はすべての同値類で min(a, b) = 0。subtracting と subtract は
/// difference と formDifference と同じ差を取る。
protocol MultiSetAlgebra<Element>: Equatable, ExpressibleByArrayLiteral
where ArrayLiteralElement == Element {
  associatedtype Element

  init()
  func count(of element: Element) -> Int

  /// max(a, b)
  func union(_ other: Self) -> Self
  mutating func formUnion(_ other: Self)

  /// min(a, b)
  func intersection(_ other: Self) -> Self
  mutating func formIntersection(_ other: Self)

  /// max(a - b, 0)
  func difference(_ other: Self) -> Self
  mutating func formDifference(_ other: Self)

  /// abs(a - b)
  func symmetricDifference(_ other: Self) -> Self
  mutating func formSymmetricDifference(_ other: Self)

  /// a + b
  func inserting(contentsOf other: Self) -> Self
  mutating func insert(contentsOf other: Self)

  /// 同値の要素があっても 1 件追加し、(true, newMember) を返す。
  @discardableResult
  mutating func insert(_ newMember: Element) -> (
    inserted: Bool, memberAfterInsert: Element
  )

  /// 同値の要素を 1 件削除できた場合に true を返す。
  @discardableResult
  mutating func eraseUnique(_ member: Element) -> Bool

  init<S: Sequence>(_ sequence: S) where S.Element == Element
  var isEmpty: Bool { get }

  func isSubset(of other: Self) -> Bool
  func isSuperset(of other: Self) -> Bool
  func isDisjoint(with other: Self) -> Bool

  func subtracting(_ other: Self) -> Self
  mutating func subtract(_ other: Self)
}

extension MultiSetAlgebra {

  init<S: Sequence>(_ sequence: S) where S.Element == Element {
    self.init()
    for element in sequence {
      insert(element)
    }
  }

  init(arrayLiteral elements: Element...) {
    self.init(elements)
  }

  var isEmpty: Bool {
    self == Self()
  }

  func isSubset(of other: Self) -> Bool {
    intersection(other) == self
  }

  func isSuperset(of other: Self) -> Bool {
    other.isSubset(of: self)
  }

  func isStrictSubset(of other: Self) -> Bool {
    other.isStrictSuperset(of: self)
  }

  func isStrictSuperset(of other: Self) -> Bool {
    isSuperset(of: other) && self != other
  }

  func isDisjoint(with other: Self) -> Bool {
    intersection(other).isEmpty
  }

  func subtracting(_ other: Self) -> Self {
    difference(other)
  }

  mutating func subtract(_ other: Self) {
    formDifference(other)
  }
}
#endif
