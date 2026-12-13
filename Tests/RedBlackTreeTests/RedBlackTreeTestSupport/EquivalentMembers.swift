final class EquivalentMember: Comparable {
  let key: Int
  init(_ key: Int) { self.key = key }
  static func == (lhs: EquivalentMember, rhs: EquivalentMember) -> Bool { lhs.key == rhs.key }
  static func < (lhs: EquivalentMember, rhs: EquivalentMember) -> Bool { lhs.key < rhs.key }
}

struct LabeledKey: Comparable, Hashable {
  let order: Int
  let label: String
  func hash(into hasher: inout Hasher) { hasher.combine(order) }
  static func == (lhs: Self, rhs: Self) -> Bool { lhs.order == rhs.order }
  static func < (lhs: Self, rhs: Self) -> Bool { lhs.order < rhs.order }
}
