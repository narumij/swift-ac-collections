//===----------------------------------------------------------------------===//
//
// This source file is part of the swift-ac-collections project.
//
// Copyright (c) 2024-2026 narumij.
// Licensed under the Apache License v2.0.
//
// SPDX-License-Identifier: Apache-2.0
//
// This implementation includes code derived from LLVM libc++'s red-black tree
// implementation, originally distributed under the Apache License v2.0 with
// LLVM Exceptions.
//
// Copyright © 2003-2026 The LLVM Project.
// Licensed under the Apache License v2.0 with LLVM Exceptions.
// The original license can be found at https://llvm.org/LICENSE.txt
//
// This Swift implementation includes modifications and adaptations made by
// narumij.
//
//===----------------------------------------------------------------------===//


extension RedBlackTreeMultiMap {}

extension RedBlackTreeMultiMap {

  /// A shorthand for `RedBlackTreeBoundExpression<Key>`.
  ///
  /// This type is used to describe element positions in the tree,
  /// such as the first element, bounds, or relative offsets.
  ///
  /// - SeeAlso: `RedBlackTreeBoundExpression`
  public typealias Bound = RedBlackTreeBoundExpression<Key>

  /// A shorthand for `RedBlackTreeBoundRangeExpression<Key>`.
  ///
  /// This type represents ranges over the tree using `Bound` expressions
  /// as endpoints.
  ///
  /// ## Example
  ///
  /// ```
  /// let tree: RedBlackTreeMultiMap<Int, String> = [
  ///   (1, "a"), (3, "b"), (5, "c"), (7, "d"), (9, "e"),
  /// ]
  ///
  /// // Pairs whose keys are in [3, 9)
  /// let r1 = tree[.lowerBound(3) ..< .lowerBound(9)]
  ///
  /// // Pairs whose keys are in [5, ...]
  /// let r2 = tree[.lowerBound(5)...]
  ///
  /// // Pairs whose keys are less than 7
  /// let r3 = tree[..<lowerBound(7)]
  ///
  /// // Pairs whose keys are equal to 5
  /// let r4 = tree[equalRange(5)]
  /// ```
  ///
  /// - Note:
  ///   - Endpoints are evaluated in the tree's key order.
  ///   - Reversed or otherwise unusable ranges produce an empty view.
  ///
  /// - SeeAlso:
  ///   - `RedBlackTreeBoundRangeExpression`
  ///   - `RedBlackTreeBoundExpression`
  public typealias BoundRangeExpression = RedBlackTreeBoundRangeExpression<Key>
}

extension RedBlackTreeMultiMap {

  /// Returns the signed distance between the two evaluated positions.
  ///
  /// The result is negative when `end` precedes `start`. The past-the-end
  /// position is valid. Evaluation failure, such as moving before the start
  /// or past the end, causes a runtime error.
  ///
  @inlinable
  public func distance(from start: Bound, to end: Bound)
    -> Int
  {
    __tree_.distance(from: start, to: end).unsafeGet()
  }
}

extension RedBlackTreeMultiMap {

  /// Returns the element at the evaluated position.
  ///
  /// If the evaluated position is `endIndex` or the lookup fails, `nil` is returned.
  ///
  @inlinable
  public subscript(bound: Bound) -> Element? {

    @inline(__always)
    get {
      guard case .success(let p) = bound.evaluate(__tree_),
        p != __tree_.__end_node
      else { return nil }
      return Base.__element_ptr(p).pointee
    }
  }
}

extension RedBlackTreeMultiMap {

  #if true
  /// Removes and returns the key-value pair at the position selected by a bound expression.
  ///
  /// When equivalent keys exist, the expression determines which position is removed.
  ///
  /// - Parameter bound: A bound expression that selects a position in the multimap.
  /// - Returns: The removed key-value pair, or `nil` if the expression selects
  ///   `endIndex` or can't be evaluated.
  @inlinable
  public mutating func erase(_ bound: Bound) -> Element? {

    guard var p = bound.evaluate(__tree_).accessible.pointer else { return nil }
    if let previous = __tree_.ensureUniqueKeepingPrevious() {
      withExtendedLifetime(previous) {
        p = __tree_.__simple_retrieve(p)
      }
    }
    return Base.__element_(__tree_.___unchecked_remove(at: p).payload)
  }
  #else
  /// Removes and returns the key-value pair at the position selected by a bound expression.
  ///
  /// When equivalent keys exist, the expression determines which position is removed.
  ///
  /// - Parameter bound: A bound expression that selects a position in the multimap.
  /// - Returns: The removed key-value pair, or `nil` if the expression selects
  ///   `endIndex` or can't be evaluated.
  @inlinable
  public mutating func erase(_ bound: Bound) -> Element? {

    let __e = __tree_.__end_node
    guard var p = bound.evaluate(__tree_).accessible.pointer else { return nil }
    __tree_.ensureUnique()
    if __e != __tree_.__end_node {
      p = __tree_.__simple_retrieve(p)
    }
    return Base.__element_(__tree_.___unchecked_remove(at: p).payload)
  }
  #endif
}

extension RedBlackTreeMultiMap {

  /// Accesses a view of the key-value pairs selected by a bound range expression.
  ///
  /// Mutating through this subscript modifies this multimap.
  /// Mutating a view stored in a separate variable leaves this multimap unchanged.
  ///
  /// The view retains every selected pair, including pairs with equivalent keys.
  /// A range that evaluates to no ordered positions produces an empty view.
  ///
  /// - Parameter bounds: A bound range expression evaluated against the
  ///   multimap's keys.
  /// - Returns: A view over the selected key-value pairs.
  @inlinable
  public subscript(bounds: BoundRangeExpression) -> View {

    @inline(__always) get {
      self[_sanitize: bounds.evaluate(__tree_).relative(to: __tree_)]
    }

    @inline(__always) _modify {
      yield &self[_sanitize: bounds.evaluate(__tree_).relative(to: __tree_)]
    }
  }
}

extension RedBlackTreeMultiMap {

  /// Removes the key-value pairs in the range selected by a bound range expression.
  ///
  /// Evaluating `bounds` incurs additional cost.
  ///
  /// - Parameter bounds: A bound range expression that selects the key-value
  ///   pairs to remove.
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   removed elements and *n* is the collection’s count.
  @inlinable
  public mutating func erase(_ bounds: BoundRangeExpression) {

    _ = __tree_.___erase_sanitize_range_with_many_care(
      _range:
        bounds.evaluate(__tree_)
        .relative(to: __tree_))
  }

  /// Removes the key-value pairs in the selected range that satisfy a predicate.
  ///
  /// Evaluating `bounds` incurs additional cost.
  ///
  /// - Parameters:
  ///   - bounds: A bound range expression that selects the key-value pairs to examine.
  ///   - shouldBeRemoved: A closure that returns `true` for a key-value pair
  ///     that should be removed.
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the range and *n* is the collection’s count.
  @inlinable
  public mutating func erase(
    _ bounds: BoundRangeExpression, where shouldBeRemoved: (Element) throws -> Bool
  ) rethrows {

    _ = try __tree_.___erase_sanitize_range_if_with_many_care(
      bounds.evaluate(__tree_).relative(to: __tree_)
    ) {
      try shouldBeRemoved(Base.__element_($0))
    }
  }
}
