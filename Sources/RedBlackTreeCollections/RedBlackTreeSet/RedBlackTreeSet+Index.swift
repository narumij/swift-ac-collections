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

extension RedBlackTreeSet {

  /// - Important:
  ///   When an element or its corresponding node is removed, any related index becomes invalid.
  ///   `formUnion`, `formIntersection`, `formSymmetricDifference`, and `formDifference`
  ///   invalidate all existing indices, including `endIndex`, even for elements retained in the result.
  ///   An index must be valid in the collection where it is used.
  ///   Use `isElement(at:)` or `isEnd(_:)` on that collection to check its position.
  ///   Using an unrelated collection’s index violates a precondition and is not guaranteed to be detected.
  ///   Invalidation by the set-algebra operations above is also not guaranteed to be detected.
  public typealias Index = RedBlackTreeKeyOnlyIndex<Base>
}

// MARK: -

extension RedBlackTreeSet {

  /// Returns whether the given index refers to an accessible element.
  ///
  /// `endIndex` is a valid collection boundary, but it is not an element,
  /// so this method returns `false` for `endIndex`.
  ///
  /// - Parameter index: The index to validate.
  /// - Returns: `true` if `index` identifies an accessible element of this set; otherwise, `false`.
  /// - Complexity: O(1)
  @inlinable
  public func isElement(at index: Index) -> Bool {
    __tree_.__purified_(index).accessible.error == nil
  }

  /// Returns whether the given index is this set's valid end position.
  ///
  /// An invalid or stale index returns `false`.
  ///
  /// - Parameter index: The index to validate.
  /// - Returns: `true` if `index` is this set's `endIndex`; otherwise, `false`.
  /// - Complexity: O(1)
  @inlinable
  public func isEnd(_ index: Index) -> Bool {
    __tree_.__purified_(index).pointer?.___is_end == true
  }
}

extension RedBlackTreeSet {

  /// Returns the distance between two indices.
  ///
  /// The result is negative when `end` precedes `start`.
  ///
  /// - Parameters:
  ///   - start: A valid index of this set.
  ///   - end: Another valid index of this set.
  /// - Returns: The number of index steps from `start` to `end`.
  /// - Precondition: Both indices are valid for this set.
  /// - Complexity: O(log *n* + *k*), where *n* is the collection’s count
  ///   and *k* is the absolute distance between the indices.
  @inlinable
  public func distance(from start: Index, to end: Index)
    -> Int
  {
    __tree_.distance(from: start, to: end).unsafeGet()
  }
}

extension RedBlackTreeSet {

  /// Returns the index of `member` in the set.
  ///
  /// - Parameter member: The element to find.
  /// - Returns: The index of `member`, or `nil` if the set doesn't contain it.
  /// - Complexity: O(log `count`)
  @inlinable
  public func firstIndex(of member: Element) -> Index? {
    ___index_or_nil(__tree_.find(member))
  }
}

extension RedBlackTreeSet {

  /// The position of the first element in a nonempty set.
  ///
  /// Equal to `endIndex` when the collection is empty.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var startIndex: Index { ___index(_start) }

  /// The set's “past the end” position.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var endIndex: Index { ___index(_end) }
}

extension RedBlackTreeSet {

  /// Returns the position immediately before the given index.
  ///
  /// - Precondition: `i` is valid and is not `startIndex`.
  /// - Complexity: O(log n) in the worst case, where n is the collection’s count.
  @inlinable
  public func index(before i: Index) -> Index {
    .init(__tree_.prev_iter(i._index))
  }

  /// Returns the position immediately after the given index.
  ///
  /// - Precondition: `i` is valid and is not `endIndex`.
  /// - Complexity: O(log n) in the worst case, where n is the collection’s count.
  @inlinable
  public func index(after i: Index) -> Index {
    .init(__tree_.next_iter(i._index))
  }

  /// Returns an index that is the specified distance from the given index.
  ///
  /// - Precondition: `i` is valid, and the result lies in `startIndex...endIndex`.
  /// - Complexity: O(*k* + log *n*), where *k* is the absolute value of `distance`
  ///   and *n* is the collection’s count.
  @inlinable
  public func index(_ i: Index, offsetBy distance: Int) -> Index {
    .init(__tree_.adv_iter(i._index, offsetBy: distance))
  }

  /// Returns an index at the specified distance, unless movement would pass `limit`.
  ///
  /// Reaching `limit` exactly succeeds. The method returns `nil` only when the
  /// requested movement would pass the limit in the direction of travel.
  ///
  /// - Precondition: `i` and `limit` are valid. Unless `limit` stops the movement first,
  ///   the result lies in `startIndex...endIndex`.
  /// - Complexity: O(*k* + log *n*), where *k* is the absolute value of `distance`
  ///   and *n* is the collection’s count.
  @inlinable
  public func index(
    _ i: Index, offsetBy distance: Int, limitedBy limit: Index
  )
    -> Index?
  {
    __tree_.index_or_nil(i._index, offsetBy: distance, limitedBy: limit._index).map { .init($0) }
  }
}

extension RedBlackTreeSet {

  /// Replaces the given index with its predecessor.
  ///
  /// - Precondition: `i` is valid and is not `startIndex`.
  /// - Complexity: O(log n) in the worst case, where n is the collection’s count.
  @inlinable
  public func formIndex(before i: inout Index) {
    i = .init(__tree_.prev_iter(i._index))
  }

  /// Replaces the given index with its successor.
  ///
  /// - Precondition: `i` is valid and is not `endIndex`.
  /// - Complexity: O(log n) in the worst case, where n is the collection’s count.
  @inlinable
  public func formIndex(after i: inout Index) {
    i = .init(__tree_.next_iter(i._index))
  }

  /// Offsets the given index by the specified distance.
  ///
  /// - Precondition: `i` is valid, and the result lies in `startIndex...endIndex`.
  /// - Complexity: O(*k* + log *n*), where *k* is the absolute value of `distance`
  ///   and *n* is the collection’s count.
  @inlinable
  public func formIndex(_ i: inout Index, offsetBy distance: Int) {
    i = .init(__tree_.adv_iter(i._index, offsetBy: distance))
  }

  /// Offsets the given index unless movement would pass `limit`.
  ///
  /// Reaching `limit` exactly succeeds and returns `true`. If movement would
  /// pass the limit, the index is moved to `limit` and the method returns `false`.
  ///
  /// - Precondition: `i` and `limit` are valid. Unless `limit` stops the movement first,
  ///   the result lies in `startIndex...endIndex`.
  /// - Complexity: O(*k* + log *n*), where *k* is the absolute value of `distance`
  ///   and *n* is the collection’s count.
  @inlinable
  public func formIndex(
    _ i: inout Index, offsetBy distance: Int, limitedBy limit: Index
  ) -> Bool {

    __tree_.form_index(&i, offsetBy: distance, limitedBy: limit)
  }
}

// MARK: -

extension RedBlackTreeSet {

  /// Returns the index of the first element that is not less than the given value.
  ///
  /// `lowerBound(_:)` returns the first position (`Index`) where the value is
  /// greater than or equal to the specified element `member`.
  ///
  /// For example, given a sorted sequence `[1, 3, 5, 7, 9]`:
  /// - `lowerBound(0)` returns the position of the first element `1` (i.e. `startIndex`).
  /// - `lowerBound(3)` returns the position of element `3`.
  /// - `lowerBound(4)` returns the position of element `5` (the first value ≥ `4`).
  /// - `lowerBound(10)` returns `endIndex`.
  ///
  /// - Parameter member: The element to search for using binary search.
  /// - Returns: The first `Index` whose value is greater than or equal to `member`.
  /// - Complexity: O(log *n*), where *n* is the number of elements.
  @inlinable
  public func lowerBound(_ member: Element) -> Index {
    ___index(__tree_.lower_bound(member))
  }

  /// Returns the index of the first element that is greater than the given value.
  ///
  /// `upperBound(_:)` returns the first position (`Index`) where the value is
  /// strictly greater than the specified element `member`.
  ///
  /// For example, given a sorted sequence `[1, 3, 5, 7, 9]`:
  /// - `upperBound(3)` returns the position of element `5`
  ///   (the first value greater than `3`).
  /// - `upperBound(5)` returns the position of element `7`
  ///   (the element equal to `5` is excluded).
  /// - `upperBound(9)` returns `endIndex`.
  ///
  /// - Parameter member: The element to search for using binary search.
  /// - Returns: The first `Index` whose value is strictly greater than `member`.
  /// - Complexity: O(log *n*), where *n* is the number of elements.
  @inlinable
  public func upperBound(_ member: Element) -> Index {
    ___index(__tree_.upper_bound(member))
  }
}

extension RedBlackTreeSet {

  /// Returns the index of `member` in the set.
  ///
  /// - Parameter member: The element to find.
  /// - Returns: The index of `member`, or `endIndex` if the set doesn't contain it.
  /// - Complexity: O(log `count`)
  @inlinable
  public func find(_ member: Element) -> Index {
    ___index(__tree_.read { $0.find(member) })
  }
}

extension RedBlackTreeSet {

  // SetAlgebra都合でinsertの戻りが変えられない。
  // Linuxのスケジューラの様な使い方をするには欠かせないので、追加
  // CoW分の生木をずっともってしまうと重いので、!USE_LAZY_DETACH専用にする

  /// Returns the index of the given element, inserting it if necessary.
  ///
  /// If the element is inserted, `inserted` is `true` and `index` refers to
  /// the newly inserted element. If an equivalent element is already present,
  /// `inserted` is `false` and `index` refers to the existing element.
  ///
  /// - Complexity: O(log **n**), where **n** is the number of elements.
  @inlinable
  @discardableResult
    public mutating func index(inserting newMember: Element) -> (
    inserted: Bool, index: Index
  ) {
    #if false
    // 資料的にのこしてある
    __tree_.ensureUniqueAndCapacity()
    let (__r, __inserted) = __tree_.update { $0.__insert_unique(newMember) }
    return (__inserted, ___index(__r))
    #else
    let (__r, __inserted) = __tree_.___insert_unique_if_not_present(newMember)
    return (__inserted, ___index(__r))
    #endif
  }
}

extension RedBlackTreeSet {

  // index(inserting:)で取得したIndexでもりもり消したい場合に過剰にチェックしなくて済むように追加
  // remove(at:)では世代違いをトラップするので、isValidチェックを2回行うことになるので。
  // ただ、オーバーフローで一周した場合への対策はなにもない

  /// Removes the element at the given index if the index is still valid.
  ///
  /// - Parameter index: An index that was created for this set.
  /// - Returns: The index that followed `index` before removal, or `nil` if
  ///   `index` doesn't refer to an accessible element of the set.
  /// - Complexity: Amortized O(1)
  /// - SeeAlso: `index(inserting:)`, which returns an index to pass to this method.
  @inlinable
  @discardableResult
  public mutating func erase(exactly index: Index) -> Index? {
    guard let __p = __tree_.__purified_(index).accessible.pointer else {
      return nil
    }
    let __r = __tree_.___erase_with_many_care(__p)
    return ___index(__r)
  }
}

// MARK: -

extension RedBlackTreeSet {

  /// Returns the range of indices containing `element`.
  ///
  /// A set contains at most one matching element. If `element` isn't present,
  /// the returned range is empty at the position where it could be inserted.
  ///
  /// - Parameter element: The element whose range to find.
  /// - Returns: A half-open range from `lowerBound(element)` to `upperBound(element)`.
  /// - Complexity: O(log *n*), where *n* is the number of elements.
  @inlinable
  public func equalRange(_ element: Element) -> IndexRange {
    let (lower, upper) = __tree_.__equal_range_unique(element)
    return .init(__tree_.indexRange(lowerBound: lower, upperBound: upper))
  }
}

// MARK: -

extension RedBlackTreeSet {

  @inlinable
  func ___index(_ p: _NodePtr) -> Index {
    .init(__tree_.index(p))
  }

  @inlinable
  func ___index_or_nil(_ p: _NodePtr) -> Index? {
    __tree_.index_or_nil(p).map{ .init($0) }
  }
}
