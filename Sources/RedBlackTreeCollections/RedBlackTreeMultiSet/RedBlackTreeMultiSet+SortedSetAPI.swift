// Copyright (c) 2026 narumij.
// Licensed under the Apache License v2.0.
// SPDX-License-Identifier: Apache-2.0

// API naming reference: Swift Collections SortedSet, commit
// 7b371ce850bbca30f7dbd05ea1e38897c5e1f0e1, Sources/SortedCollections/SortedSet.
// https://github.com/apple/swift-collections/tree/7b371ce850bbca30f7dbd05ea1e38897c5e1f0e1/Sources/SortedCollections/SortedSet
// Implementations below compose this library's existing operations; they do not
// copy the referenced B-tree implementation or its index invalidation rules.

// MultiSet adaptation of RedBlackTreeSet+SortedSetAPI.swift.
// Ranges include all duplicates at included endpoints. Strict before/after
// searches skip all elements equal to the supplied value.
extension RedBlackTreeMultiSet {

  // Value endpoints need not be present in the set. Resolve them through the
  // existing bound expressions. These subscripts expose read-only views.

  /// Returns the members greater than or equal to the lower bound and less than the upper bound.
  @inlinable
  public subscript(bounds: Range<Element>) -> View {
    self[.lowerBound(bounds.lowerBound) ..< .lowerBound(bounds.upperBound)]
  }

  /// Returns the members between the bounds, including both endpoint values.
  @inlinable
  public subscript(bounds: ClosedRange<Element>) -> View {
    self[.lowerBound(bounds.lowerBound) ..< .upperBound(bounds.upperBound)]
  }

  /// Returns the members greater than or equal to the lower bound.
  @inlinable
  public subscript(bounds: PartialRangeFrom<Element>) -> View {
    self[Bound.lowerBound(bounds.lowerBound)...]
  }

  /// Returns the members strictly less than the upper bound.
  @inlinable
  public subscript(bounds: PartialRangeUpTo<Element>) -> View {
    self[..<Bound.lowerBound(bounds.upperBound)]
  }

  /// Returns the members less than or equal to the upper bound.
  @inlinable
  public subscript(bounds: PartialRangeThrough<Element>) -> View {
    self[..<Bound.upperBound(bounds.upperBound)]
  }
}

extension RedBlackTreeMultiSet {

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

  /// Returns the position of the first member strictly greater than `element`.
  /// Returns `nil` if no such member exists. The supplied value need not be a member.
  @inlinable
  public func firstIndex(after element: Element) -> Index? {
    let result = upperBound(element)
    return result == endIndex ? nil : result
  }

  /// Returns the position of the last member strictly less than `element`.
  /// Returns `nil` if no such member exists. The supplied value need not be a member.
  @inlinable
  public func lastIndex(before element: Element) -> Index? {
    let result = lowerBound(element)
    return result == startIndex ? nil : index(before: result)
  }
}

// Swift-style removal names over the existing erase operations.
// The referenced SortedSet has internal removeSubrange, but no
// removeAll(where:). These wrappers use standard Swift removal naming.
extension RedBlackTreeMultiSet {

  /// Removes the members selected by a valid, ascending index range.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   removed elements and *n* is the collection’s count.
  ///   Resolving the bounds adds to this cost.
  @inlinable
  public mutating func removeSubrange(_ bounds: IndexRange) {
    erase(bounds)
  }

  /// Removes the members selected by a valid index range expression.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   removed elements and *n* is the collection’s count.
  ///   Resolving the bounds adds to this cost.
  @inlinable
  public mutating func removeSubrange(_ bounds: IndexRangeExpression) {
    erase(bounds)
  }

  /// Removes all members.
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
