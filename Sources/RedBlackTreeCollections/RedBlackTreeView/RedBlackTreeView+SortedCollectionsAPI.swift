// Copyright (c) 2026 narumij.
// Licensed under the Apache License v2.0.
// SPDX-License-Identifier: Apache-2.0

extension RedBlackTreeKeyOnlyRangeView {

  /// Removes the first `k` elements represented by this view.
  /// - Precondition: `k` is between zero and the view's count, inclusive.
  /// - Complexity: Amortized O(*k*)
  @inlinable
  public mutating func removeFirst(_ k: Int) {
    precondition(k >= 0, "Invalid removal count")
    for _ in 0 ..< k { removeFirst() }
  }

  /// Removes the last `k` elements represented by this view.
  /// - Precondition: `k` is between zero and the view's count, inclusive.
  /// - Complexity: O(*k* log *n*) in the worst case, where *n* is the base collection’s count.
  @inlinable
  public mutating func removeLast(_ k: Int) {
    precondition(k >= 0, "Invalid removal count")
    for _ in 0 ..< k { removeLast() }
  }

  /// Removes every element represented by this view, leaving outside elements intact.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the view and *n* is the base collection’s count.
  @inlinable
  public mutating func removeAll() { erase() }

  /// Removes represented elements satisfying the predicate.
  /// Rethrows errors from the predicate; the intermediate removal state is unspecified.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the view and *n* is the base collection’s count.
  @inlinable
  public mutating func removeAll(
    where shouldBeRemoved: (Element) throws -> Bool
  ) rethrows { try erase(where: shouldBeRemoved) }
}

extension RedBlackTreeKeyValueRangeView {

  /// Removes the first `k` elements represented by this view.
  /// - Precondition: `k` is between zero and the view's count, inclusive.
  /// - Complexity: Amortized O(*k*)
  @inlinable
  public mutating func removeFirst(_ k: Int) {
    precondition(k >= 0, "Invalid removal count")
    for _ in 0 ..< k { removeFirst() }
  }

  /// Removes the last `k` elements represented by this view.
  /// - Precondition: `k` is between zero and the view's count, inclusive.
  /// - Complexity: O(*k* log *n*) in the worst case, where *n* is the base collection’s count.
  @inlinable
  public mutating func removeLast(_ k: Int) {
    precondition(k >= 0, "Invalid removal count")
    for _ in 0 ..< k { removeLast() }
  }

  /// Removes every element represented by this view, leaving outside elements intact.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the view and *n* is the base collection’s count.
  @inlinable
  public mutating func removeAll() { erase() }

  /// Removes represented elements satisfying the predicate.
  /// Rethrows errors from the predicate; the intermediate removal state is unspecified.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the view and *n* is the base collection’s count.
  @inlinable
  public mutating func removeAll(
    where shouldBeRemoved: (Element) throws -> Bool
  ) rethrows { try erase(where: shouldBeRemoved) }
}

extension RedBlackTreeMappedValuesView {

  /// Removes the first `k` key-value pairs represented by this view.
  /// - Precondition: `k` is between zero and the view's count, inclusive.
  /// - Complexity: Amortized O(*k*)
  @inlinable
  public mutating func removeFirst(_ k: Int) {
    precondition(k >= 0, "Invalid removal count")
    for _ in 0 ..< k { removeFirst() }
  }

  /// Removes the last `k` key-value pairs represented by this view.
  /// - Precondition: `k` is between zero and the view's count, inclusive.
  /// - Complexity: O(*k* log *n*) in the worst case, where *n* is the base collection’s count.
  @inlinable
  public mutating func removeLast(_ k: Int) {
    precondition(k >= 0, "Invalid removal count")
    for _ in 0 ..< k { removeLast() }
  }

  /// Removes every key-value pair represented by this view, leaving outside pairs intact.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the view and *n* is the base collection’s count.
  @inlinable
  public mutating func removeAll() { erase() }

  /// Removes represented pairs whose mapped values satisfy the predicate.
  /// Rethrows errors from the predicate; the intermediate removal state is unspecified.
  ///
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the view and *n* is the base collection’s count.
  @inlinable
  public mutating func removeAll(
    where shouldBeRemoved: (Element) throws -> Bool
  ) rethrows { try erase(where: shouldBeRemoved) }
}
