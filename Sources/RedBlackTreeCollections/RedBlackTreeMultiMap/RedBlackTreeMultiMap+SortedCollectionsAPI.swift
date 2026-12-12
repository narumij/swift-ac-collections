// Copyright (c) 2026 narumij.
// Licensed under the Apache License v2.0.
// SPDX-License-Identifier: Apache-2.0


extension RedBlackTreeMultiMap {


  /// Returns the pairs greater than or equal to the lower bound and less than the upper bound.
  @inlinable
  public subscript(bounds: Range<Key>) -> View {
    self[.lowerBound(bounds.lowerBound) ..< .lowerBound(bounds.upperBound)]
  }

  /// Returns the pairs between the bounds, including both endpoint keys.
  @inlinable
  public subscript(bounds: ClosedRange<Key>) -> View {
    self[.lowerBound(bounds.lowerBound) ..< .upperBound(bounds.upperBound)]
  }

  /// Returns the pairs greater than or equal to the lower bound.
  @inlinable
  public subscript(bounds: PartialRangeFrom<Key>) -> View {
    self[Bound.lowerBound(bounds.lowerBound)...]
  }

  /// Returns the pairs strictly less than the upper bound.
  @inlinable
  public subscript(bounds: PartialRangeUpTo<Key>) -> View {
    self[..<Bound.lowerBound(bounds.upperBound)]
  }

  /// Returns the pairs less than or equal to the upper bound.
  @inlinable
  public subscript(bounds: PartialRangeThrough<Key>) -> View {
    self[..<Bound.upperBound(bounds.upperBound)]
  }
}

extension RedBlackTreeMultiMap {

  /// Removes the first `k` elements in ascending order.
  ///
  /// - Precondition: `k` is between zero and `count`, inclusive.
  @inlinable
  public mutating func removeFirst(_ k: Int) {
    precondition(k >= 0 && k <= count, "Invalid removal count")
    guard k > 0 else { return }
    let start = __tree_.__begin_node_
    let range = __tree_.___tree_adv_iter(start, k).map {
      _NodeRange(lowerBound: start, upperBound: $0)
    }
    erase(_range: range)
  }

  /// Removes the last `k` elements in ascending order.
  ///
  /// - Precondition: `k` is between zero and `count`, inclusive.
  @inlinable
  public mutating func removeLast(_ k: Int) {
    precondition(k >= 0 && k <= count, "Invalid removal count")
    guard k > 0 else { return }
    let end = __tree_.__end_node
    let range = __tree_.___tree_adv_iter(end, -k).map {
      _NodeRange(lowerBound: $0, upperBound: end)
    }
    erase(_range: range)
  }

  /// Returns the position of the first pair whose key is strictly greater than `key`.
  /// Returns `nil` if no such member exists. The supplied value need not be a member.
  @inlinable
  public func firstIndex(after key: Key) -> Index? {
    let result = upperBound(key)
    return result == endIndex ? nil : result
  }

  /// Returns the position of the last pair whose key is strictly less than `key`.
  /// Returns `nil` if no such member exists. The supplied value need not be a member.
  @inlinable
  public func lastIndex(before key: Key) -> Index? {
    let result = lowerBound(key)
    return result == startIndex ? nil : index(before: result)
  }
}

extension RedBlackTreeMultiMap {

  /// Removes the pairs selected by a valid, ascending index range.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   removed elements and *n* is the collection’s count.
  ///   Resolving the bounds adds to this cost.
  @inlinable
  public mutating func removeSubrange(_ bounds: IndexRange) {
    erase(bounds)
  }

  /// Removes the pairs selected by a valid index range expression.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   removed elements and *n* is the collection’s count.
  ///   Resolving the bounds adds to this cost.
  @inlinable
  public mutating func removeSubrange(_ bounds: IndexRangeExpression) {
    erase(bounds)
  }

  /// Removes all pairs.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   removed elements and *n* is the collection’s count.
  @inlinable
  public mutating func removeSubrange(_ bounds: UnboundedRange) {
    erase(bounds)
  }

  /// Removes each member for which `shouldBeRemoved` returns `true`.
  /// Rethrows errors from the predicate; the intermediate removal state is unspecified.
  ///
  /// - Complexity: O(n log n)
  @inlinable
  public mutating func removeAll(where shouldBeRemoved: (Element) throws -> Bool) rethrows {
    try erase(where: shouldBeRemoved)
  }
}
extension RedBlackTreeMultiMap {

  #if false
  // 曖昧エラーになるので、提供しない

  /// Creates a multimap retaining every labeled key-value pair, including duplicate keys.
  @inlinable
  public init<S: Sequence>(keysWithValues pairs: S) where S.Element == (key: Key, value: Value) {
    self.init(keysWithValues: pairs.lazy.map { ($0.key, $0.value) })
  }
  #endif

  /// Creates a multimap from nondecreasing keys in linear time, retaining duplicates.
  /// - Precondition: No key compares less than its predecessor.
  @inlinable
  public init<S: Sequence>(sortedKeysWithValues pairs: S) where S.Element == (Key, Value) {
    var previous: Key?
    let checked: LazyMapSequence<S, (Key, Value)> = pairs.lazy.map { pair in
      if let previous { precondition(!(pair.0 < previous), "Keys must be nondecreasing") }
      previous = pair.0
      return pair
    }
    self.init(keysWithValues: checked)
  }

  #if false
  // 曖昧エラーになるので、提供しない

  /// Creates a multimap from nondecreasing keys in linear time, retaining every labeled pair.
  /// - Precondition: No key compares less than its predecessor.
  @inlinable
  public init<S: Sequence>(sortedKeysWithValues pairs: S) where S.Element == (key: Key, value: Value) {
    self.init(sortedKeysWithValues: pairs.lazy.map { ($0.key, $0.value) })
  }
  #endif
}
