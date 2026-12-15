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


extension RedBlackTreeMultiMap {

  /// A mutable view over a contiguous range of this multimap.
  public typealias View = RedBlackTreeKeyValueRangeView<Self>
  /// A concrete half-open range of red-black-tree indices.
  public typealias IndexRange = RedBlackTreeIndexRange<Index>
  /// A range expression whose bounds are resolved against a red-black tree.
  public typealias IndexRangeExpression = RedBlackTreeIndexRangeExpression<Index>
}

// MARK: -

extension RedBlackTreeMultiMap {

  /// Returns the range of indices containing elements with the given key.
  ///
  /// The returned range contains every key-value pair whose key is equal to
  /// `key`. If the key isn't present, the range is empty at the position where
  /// it could be inserted.
  ///
  /// - Parameter key: The key whose range to find.
  /// - Returns: A half-open range from `lowerBound(key)` to `upperBound(key)`.
  /// - Complexity: O(log *n*), where *n* is the number of elements.
  @inlinable
  public func equalRange(_ key: Key) -> IndexRange {
    let (lower, upper) = __tree_.__equal_range_multi(key)
    return .init(__tree_.indexRange(lowerBound: lower, upperBound: upper))
  }
}

// MARK: -

extension RedBlackTreeMultiMap {

  /// Returns whether the whole collection forms a valid subrange.
  ///
  /// - Parameter bounds: The unbounded range expression (`...`).
  /// - Returns: `true` when this multimap's complete index range is valid.
  @inlinable
  public func containsSubrange(_ bounds: UnboundedRange) -> Bool {
    return __tree_.isValid(range: ___safe_range)
  }

  /// Returns whether `bounds` identifies a valid subrange of this multimap.
  ///
  /// - Parameter bounds: The concrete index range to validate.
  /// - Returns: `true` if both bounds belong to this multimap and are in ascending order; otherwise, `false`.
  /// - Complexity: O(log *n*) in the worst case, plus the cost of resolving the bounds.
  @inlinable
  public func containsSubrange(_ bounds: IndexRange) -> Bool {
    let range = __tree_.__purified_safe_(bounds)
    return __tree_.isValid(range: range)
  }

  /// Returns whether `bounds` resolves to a valid subrange of this multimap.
  ///
  /// - Parameter bounds: The range expression to resolve and validate.
  /// - Returns: `true` if the resolved bounds belong to this multimap and are in ascending order; otherwise, `false`.
  /// - Complexity: O(log *n*) in the worst case, plus the cost of resolving the bounds.
  @inlinable
  public func containsSubrange(_ bounds: IndexRangeExpression) -> Bool {
    let range = __tree_.__purified_safe_(bounds).relative(to: __tree_)
    return __tree_.isValid(range: range)
  }

}

extension RedBlackTreeMultiMap {

  /// Accesses a view spanning the whole multimap.
  ///
  /// - Precondition: Do not replace the view itself with another view, either by
  ///   assignment to this subscript or through an `inout` parameter.
  /// - Parameter bounds: The unbounded range expression (`...`).
  @inlinable
  public subscript(bounds: UnboundedRange) -> View {
    @inline(__always) get {
      self[_safeRange: ___safe_range]
    }
    @inline(__always) _modify {
      yield &self[_safeRange: ___safe_range]
    }
  }

  /// Accesses a view over the specified concrete index range.
  ///
  /// The index range must be valid and ordered; otherwise, a runtime error occurs.
  ///
  /// - Precondition: Do not replace the view itself with another view, either by
  ///   assignment to this subscript or through an `inout` parameter.
  /// - Parameter bounds: The concrete index range to access.
  /// - Complexity: O(log *n*) in the worst case, plus the cost of resolving the bounds.
  @inlinable
  public subscript(bounds: IndexRange) -> View {
    @inline(__always) get {
      let range = __tree_.__purified_safe_(bounds)
      return self[_safeRange: range]
    }
    @inline(__always) _modify {
      let range = __tree_.__purified_safe_(bounds)
      yield &self[_safeRange: range]
    }
  }

  /// Accesses a view over the specified range expression.
  ///
  /// The expression must resolve to a valid, ordered index range; otherwise, a runtime error occurs.
  ///
  /// - Precondition: Do not replace the view itself with another view, either by
  ///   assignment to this subscript or through an `inout` parameter.
  /// - Parameter bounds: The range expression to resolve and access.
  /// - Complexity: O(log *n*) in the worst case, plus the cost of resolving the bounds.
  @inlinable
  public subscript(bounds: IndexRangeExpression) -> View {
    @inline(__always) get {
      let range = __tree_.__purified_safe_(bounds).relative(to: __tree_)
      return self[_safeRange: range]
    }
    @inline(__always) _modify {
      let range = __tree_.__purified_safe_(bounds).relative(to: __tree_)
      yield &self[_safeRange: range]
    }
  }
}

extension RedBlackTreeMultiMap {

  /// Removes every key-value pair from the multimap.
  ///
  /// - Parameter bounds: The unbounded range expression (`...`).
  /// - Returns: The resulting `endIndex`.
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   removed elements and *n* is the collection’s count.
  @inlinable
  @discardableResult
  public mutating func erase(_ bounds: UnboundedRange) -> Index {
    return erase(_range: ___safe_range)
  }

  /// Removes the key-value pairs in the specified concrete index range.
  ///
  /// - Parameter bounds: A valid range of this multimap.
  /// - Returns: The index immediately following the removed elements.
  /// - Precondition: `bounds` is a valid, ascending subrange of this multimap.
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   removed elements and *n* is the collection’s count.
  ///   Resolving the bounds adds to this cost.
  @inlinable
  @discardableResult
  public mutating func erase(_ bounds: IndexRange) -> Index {
    let range = __tree_.__purified_safe_(bounds)
    return erase(_range: range)
  }

  /// Removes the key-value pairs selected by the specified range expression.
  ///
  /// - Parameter bounds: A range expression that resolves to a valid subrange of this multimap.
  /// - Returns: The index immediately following the removed elements.
  /// - Precondition: The resolved range is a valid, ascending subrange of this multimap.
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   removed elements and *n* is the collection’s count.
  ///   Resolving the bounds adds to this cost.
  @inlinable
  @discardableResult
  public mutating func erase(_ bounds: IndexRangeExpression) -> Index {
    let range = __tree_.__purified_safe_(bounds).relative(to: __tree_)
    return erase(_range: range)
  }
}

extension RedBlackTreeMultiMap {

  /// Removes key-value pairs in `bounds` that satisfy `shouldBeRemoved`.
  ///
  /// - Parameters:
  ///   - bounds: A valid range of this multimap.
  ///   - shouldBeRemoved: A predicate that returns `true` for each element to remove.
  /// - Precondition: `bounds` is a valid, ascending subrange of this multimap.
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the range and *n* is the collection’s count.
  ///   Resolving the bounds adds to this cost.
  @inlinable
  public mutating func erase(
    _ bounds: IndexRange, where shouldBeRemoved: (Element) throws -> Bool
  )
    rethrows
  {
    let range = __tree_.__purified_safe_(bounds)
    return try erase(_safeRange: range, where: shouldBeRemoved)
  }

  /// Removes key-value pairs in the resolved range that satisfy `shouldBeRemoved`.
  ///
  /// - Parameters:
  ///   - bounds: A range expression that resolves to a valid subrange of this multimap.
  ///   - shouldBeRemoved: A predicate that returns `true` for each element to remove.
  /// - Precondition: The resolved range is a valid, ascending subrange of this multimap.
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the range and *n* is the collection’s count.
  ///   Resolving the bounds adds to this cost.
  @inlinable
  public mutating func erase(
    _ bounds: IndexRangeExpression, where shouldBeRemoved: (Element) throws -> Bool
  )
    rethrows
  {
    let range = __tree_.__purified_safe_(bounds).relative(to: __tree_)
    return try erase(_safeRange: range, where: shouldBeRemoved)
  }
}

extension RedBlackTreeMultiMap {

  @inlinable
  mutating func erase(_range range: _SafeRange) -> Index {
    do {
      let __p = try __tree_.___erase_range_with_many_care(_range: range)
      return ___index(__p)
    } catch {
      fatalError("\(error)")
    }
  }

  @inlinable
  mutating func erase(
    _safeRange range: _SafeRange,
    where shouldBeRemoved: (Element) throws -> Bool
  )
    rethrows
  {
    let result = try __tree_.___erase_validate_range_if_with_many_care(range) {
      try shouldBeRemoved(Base.__element_($0))
    }
    switch result {
    case .success: break
    case .failure(let error): fatalError("\(error)")
    }
  }
}

extension RedBlackTreeMultiMap {

  @inlinable
  func makeView(range: _NodeRange) -> View {
    View(
      __tree_: __tree_,
      _start: range.lowerBound.uncheckedSeal,
      _end: range.upperBound.uncheckedSeal)
  }

  @inlinable
  func makeViewWithValidate(range: _SafeRange) -> Result<View, _SealError> {
    range
      .flatMap(__tree_.validated(range:))
      .map(makeView(range:))
  }

  @inlinable
  func makeViewWithSanitize(range: _SafeRange) -> Result<View, _SealError> {
    __tree_.sanitize(range)
      .map(makeView(range:))
  }

  @inlinable
  subscript(_safeRange range: _SafeRange) -> View {

    @inline(__always) get {
      do {
        return try makeViewWithValidate(range: range).get()
      } catch {
        fatalError("\(error)")
      }
    }

    @inline(__always) _modify {
      do {
        var view = try makeViewWithValidate(range: range).get()
        let tag = view._tag
        self = Self()  // yield中のCoWキャンセル。考えた人賢い
        defer {
          precondition(tag === view._tag, "Cannot replace a range view with another view")
          self = Self(__tree_: view.__tree_)
        }
        yield &view
      } catch {
        fatalError("\(error)")
      }
    }
  }

  @inlinable
  subscript(_sanitize range: _SafeRange) -> View {

    @inline(__always) get {
      do {
        return try makeViewWithSanitize(range: range).get()
      } catch {
        fatalError("\(error)")
      }
    }

    @inline(__always) _modify {
      do {
        var view = try makeViewWithSanitize(range: range).get()
        let tag = view._tag
        self = Self()  // yield中のCoWキャンセル。考えた人賢い
        defer {
          precondition(tag === view._tag, "Cannot replace a range view with another view")
          self = Self(__tree_: view.__tree_)
        }
        yield &view
      } catch {
        fatalError("\(error)")
      }
    }
  }
}
