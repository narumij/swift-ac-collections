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

// multimap, dictionary用のView, SubView

@frozen
/// A mutable view of mapped values in a contiguous dictionary or multimap range.
///
/// Assigning through this view changes mapped values without changing their
/// keys or the collection's key order.
public struct RedBlackTreeMappedValuesView<Container>: UnsafeMutableTreeHostV2
where Container: ___Root, Container.Base: ___TreeBase & PairValueTrait {

  @inlinable
  internal init(
    __tree_: UnsafeTreeV2<Base>,
    _start: _SealedPtr,
    _end: _SealedPtr
  ) {
    self.__tree_ = __tree_
    self._sealed_start = _start
    self._sealed_end = _end
  }

  public typealias Base = Container.Base
  public typealias Index = RedBlackTreeKeyValueIndex<Container.Base>
  public typealias Element = Container.Base._MappedValue
  public typealias Key = Container.Base._Key
  public typealias Value = Container.Base._MappedValue

  @usableFromInline
  internal var __tree_: Tree

  /// The position of the first mapped value in a nonempty view.
  ///
  /// Equal to `endIndex` when the view is empty.
  ///
  /// - Complexity: O(1)
  public var startIndex: Index { ___index(_sealed_start.pointer!) }

  /// The view's “past the end” position.
  ///
  /// - Complexity: O(1)
  public var endIndex: Index { ___index(_sealed_end.pointer!) }

  @usableFromInline
  var _sealed_start: _SealedPtr
  @usableFromInline
  var _sealed_end: _SealedPtr
}

#if _TREE_COPY_COUNTER
extension RedBlackTreeMappedValuesView {
  package var _copyCount: UInt { __tree_.copyCount }
}
#endif

extension RedBlackTreeMappedValuesView {

  #if true
  @inlinable
  internal mutating func _ensureUnique() {
    _ = _ensureUniqueKeepingPrevious()
  }

  @inlinable
  internal mutating func _ensureUniqueKeepingPrevious() -> Tree? {
    // 異なる木のインデックスを無効扱いにするための準備措置
    // Viewだけはインデックス引き継ぎが必要

    // 元の木がユニーク参照では無かった場合、コピーが発生する
    guard let previous = __tree_.ensureUniqueKeepingPrevious() else { return nil }

    // コピーが発生した場合インデックス引き継ぎを行う
    withExtendedLifetime(previous) {
      // コピー木であることがわかっているので千本引きが確実に行える（ハズレ無し）
      _sealed_start = __tree_.__retrieve_(_sealed_start.purified.tag)
      _sealed_end = __tree_.__retrieve_(_sealed_end.purified.tag)
    }
    return previous
  }
  #else
  @inlinable
  internal mutating func _ensureUnique() {
    // 異なる木のインデックスを無効扱いにするための準備措置
    // Viewだけはインデックス引き継ぎが必要

    // 元の木がユニーク参照では無かった場合、コピーが発生する
    let copied = __tree_.__ensureUnique()

    // コピーが発生した場合インデックス引き継ぎを行う
    if copied {
      // コピー木であることがわかっているので千本引きが確実に行える（ハズレ無し）
      _sealed_start = __tree_.__retrieve_(_sealed_start.purified.tag)
      _sealed_end = __tree_.__retrieve_(_sealed_end.purified.tag)
    }
  }
  #endif
}

extension RedBlackTreeMappedValuesView {

  @inlinable
  var _raw_range: (_NodePtr, _NodePtr) {
    guard let _start = _sealed_start.purified.pointer,
      let _end = _sealed_end.purified.pointer
    else { return (__tree_.__end_node, __tree_.__end_node) }
    return (_start, _end)
  }
}


extension RedBlackTreeMappedValuesView {

  @inlinable
  func ___index(_ p: _NodePtr) -> Index { .init(__tree_.index(p)) }
}


extension RedBlackTreeMappedValuesView: Sequence {}

extension RedBlackTreeMappedValuesView {

  /// Returns an iterator over mapped values in ascending key order.
  ///
  /// - Complexity: O(1)
  @inlinable
  public __consuming func makeIterator()
    -> UnsafeIterator.Trap.MappedValueObverse<Base>
  {
    let (_start, _end) = _raw_range
    return .init(start: _start, end: _end, tree: __tree_)
  }
}

extension RedBlackTreeMappedValuesView
where Base: _BaseNode_KeyInterface, Base._Key: Comparable {

  /// Accesses the mapped value at the specified position.
  ///
  /// - Parameter position: A valid element index within this view.
  /// - Precondition: `position` identifies an element inside the view.
  /// - Complexity: O(1)
  @inlinable
  public subscript(position: Index) -> Element {
    @inline(__always)
    unsafeAddress {
      Base.__mapped_value_ptr(__tree_._unsafeAddress(position))
    }
    @inline(__always)
    unsafeMutableAddress {
      _ensureUnique()
      return Base.__mapped_value_ptr(__tree_._unsafeMutableAddress(position))
    }
  }
}

extension RedBlackTreeMappedValuesView
where Base: _BaseNode_KeyInterface, Base._Key: Comparable {

  #if true
  /// Exchanges the mapped values at two positions without changing their keys.
  ///
  /// - Parameters:
  ///   - i: A valid element index within this view.
  ///   - j: Another valid element index within this view.
  /// - Precondition: Both indices identify elements inside the view.
  /// - Complexity: O(1).
  public mutating func swapAt(_ i: Index, _ j: Index) {
    let __i = __tree_.__purified_(i)
    let __j = __tree_.__purified_(j)
    guard var i = __i.accessible.pointer, var j = __j.accessible.pointer else {
      fatalError(.invalidIndex)
    }
    guard i != j else { return }
    if let previous = _ensureUniqueKeepingPrevious() {
      withExtendedLifetime(previous) {
        (i, j) = __tree_.__simple_retrieve(i, j)
      }
    }
    swap(
      &Base.__mapped_value_ptr(i).pointee,
      &Base.__mapped_value_ptr(j).pointee
    )
  }
  #else
  /// Exchanges the mapped values at two positions without changing their keys.
  ///
  /// - Parameters:
  ///   - i: A valid element index within this view.
  ///   - j: Another valid element index within this view.
  /// - Precondition: Both indices identify elements inside the view.
  /// - Complexity: O(1).
  public mutating func swapAt(_ i: Index, _ j: Index) {
    let __i = __tree_.__purified_(i)
    let __j = __tree_.__purified_(j)
    guard var i = __i.accessible.pointer, var j = __j.accessible.pointer else {
      fatalError(.invalidIndex)
    }
    guard i != j else { return }
    let __e = __tree_.__end_node
    _ensureUnique()
    if __e != __tree_.__end_node { (i, j) = __tree_.__simple_retrieve(i, j) }
    swap(
      &Base.__mapped_value_ptr(i).pointee,
      &Base.__mapped_value_ptr(j).pointee
    )
  }
  #endif
}

// MARK: -

extension RedBlackTreeMappedValuesView {

  /// A Boolean value indicating whether the view contains no mapped values.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var isEmpty: Bool {
    let (l, u) = _raw_range
    return l == u
  }

  /// The number of mapped values in the view.
  ///
  /// - Complexity: O(*k* + log *n*), where *k* is the number of elements in the view
  ///   and *n* is the base collection’s count.
  @inlinable
  public var count: Int {
    let (l, u) = _raw_range
    return (try? ___safe_distance(l, u).get()) ?? 0
  }
}

extension RedBlackTreeMappedValuesView {

  /// The first mapped value, or `nil` if the view is empty.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var first: Element? {
    let (_start, _end) = _raw_range
    guard _start != _end, _start != __tree_.__end_node else { return nil }
    return Base.__mapped_value_(_start)
  }

  /// The last mapped value, or `nil` if the view is empty.
  ///
  /// - Complexity: O(log *n*) in the worst case, where *n* is the base collection’s count.
  @inlinable
  public var last: Element? {
    let (_start, _end) = _raw_range
    guard _start != _end else { return nil }
    return try? __tree_.___tree_prev_iter(_end).map(Base.__mapped_value_).get()
  }
}

extension RedBlackTreeMappedValuesView {

  /// Removes the first pair and returns its mapped value, or returns `nil` if the view is empty.
  ///
  /// The first pair of the view in iteration order is removed.
  /// When several pairs in the view share the least key,
  /// the first of them is removed.
  ///
  /// - Complexity: Amortized O(1)
  @inlinable
  @discardableResult
  public mutating func popFirst() -> Element? {
    guard _raw_range.0 != _raw_range.1 else { return nil }
    _ensureUnique()
    let (_start, _) = _raw_range
    guard _start != __tree_.__end_node else { return nil }
    let (_p, _r) = __tree_.___unchecked_remove(at: _start)
    _sealed_start = _p.uncheckedSeal
    return Base.__mapped_value_(_r)
  }

  /// Removes the last pair and returns its mapped value, or returns `nil` if the view is empty.
  ///
  /// The last pair of the view in iteration order is removed.
  /// When several pairs in the view share the greatest key,
  /// the last of them is removed.
  ///
  /// - Complexity: O(log *n*) in the worst case, where *n* is the base collection’s count.
  @inlinable
  @discardableResult
  public mutating func popLast() -> Element? {
    guard _raw_range.0 != _raw_range.1 else { return nil }
    _ensureUnique()
    let (_start, _end) = _raw_range
    guard let last = __tree_.___tree_prev_iter(_end).pointer else { return nil }
    if last == _start { _sealed_start = _sealed_end }
    return Base.__mapped_value_(__tree_.___unchecked_remove(at: last).payload)
  }

  /// Removes the first pair and returns its mapped value.
  ///
  /// The first pair of the view in iteration order is removed.
  /// When several pairs in the view share the least key,
  /// the first of them is removed.
  ///
  /// - Precondition: The view isn't empty.
  /// - Complexity: Amortized O(1)
  @inlinable
  @discardableResult
  public mutating func removeFirst() -> Element {
    guard let element = popFirst() else { preconditionFailure(.emptyFirst) }
    return element
  }

  /// Removes the last pair and returns its mapped value.
  ///
  /// The last pair of the view in iteration order is removed.
  /// When several pairs in the view share the greatest key,
  /// the last of them is removed.
  ///
  /// - Precondition: The view isn't empty.
  /// - Complexity: O(log *n*) in the worst case, where *n* is the base collection’s count.
  @inlinable
  @discardableResult
  public mutating func removeLast() -> Element {
    guard let element = popLast() else { preconditionFailure(.emptyLast) }
    return element
  }
}

extension RedBlackTreeMappedValuesView {

  /// Removes every key-value pair represented by this mapped-values view.
  ///
  /// - Returns: The index immediately following the removed range.
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the view and *n* is the base collection’s count.
  @inlinable
  @discardableResult
  public mutating func erase() -> Index {
    guard _raw_range.0 != _raw_range.1 else { return ___index(_raw_range.1) }
    _ensureUnique()
    let (_start, _end) = _raw_range
    // ややチェックが甘いので末端チェック付き削除が必要
    let next = try! __tree_.___erase_range(_start, _end).get()
    _sealed_start = next.uncheckedSeal
    return ___index(next)
  }

  /// Removes pairs whose mapped values satisfy `shouldBeRemoved`.
  ///
  /// Rethrows errors from the predicate; the intermediate removal state is unspecified.
  ///
  /// - Parameter shouldBeRemoved: A predicate that returns `true` for each mapped value to remove.
  /// - Complexity: O(log *n* + *k* log *n*) in the worst case, where *k* is the number of
  ///   elements in the view and *n* is the base collection’s count.
  @inlinable
  public mutating func erase(
    where shouldBeRemoved: (Element) throws -> Bool
  ) rethrows {
    let (_start, _end) = _raw_range
    var first = _start.unchecked
    var last = _end.unchecked
    defer {
      _sealed_start = first.pointer!.uncheckedSeal
      _sealed_end = last.pointer!.uncheckedSeal
    }
    _ = try __tree_.___erase_view_range_if_with_many_care(&first, &last) {
      try shouldBeRemoved(Base.__mapped_value_($0))
    }
  }
}

extension RedBlackTreeMappedValuesView where Element: Equatable {

  /// Returns whether this view and `other` contain equal elements in the same order.
  ///
  /// - Parameter other: A sequence to compare with this view.
  /// - Returns: `true` if both sequences contain the same elements in the same order.
  /// - Complexity: O(*m*), where *m* is the lesser of the length of the
  ///   sequence and the length of `other`.
  @inlinable
  public func elementsEqual<OtherSequence>(_ other: OtherSequence) -> Bool
  where OtherSequence: Sequence, Element == OtherSequence.Element {
    elementsEqual(other, by: ==)
  }
}

extension RedBlackTreeMappedValuesView where Element: Comparable {

  /// Returns whether this view precedes `other` in lexicographical order.
  ///
  /// - Parameter other: A sequence to compare with this view.
  /// - Returns: `true` if this view lexicographically precedes `other`.
  /// - Complexity: O(*m*), where *m* is the lesser of the length of the
  ///   sequence and the length of `other`.
  @inlinable
  public func lexicographicallyPrecedes<OtherSequence>(
    _ other: OtherSequence
  ) -> Bool where OtherSequence: Sequence, Element == OtherSequence.Element {
    lexicographicallyPrecedes(other, by: <)
  }
}

extension RedBlackTreeMappedValuesView: Equatable
where Element: Equatable {

  /// Returns whether both views contain equal elements in the same order.
  /// - Complexity: O(*m*), where *m* is the lesser of the length of `lhs` and `rhs`.
  @inlinable
  public static func == (lhs: Self, rhs: Self) -> Bool {
    lhs._isIdentical(to: rhs) || lhs.elementsEqual(rhs)
  }
}

extension RedBlackTreeMappedValuesView: Comparable
where Element: Comparable {

  /// Returns whether `lhs` lexicographically precedes `rhs`.
  /// - Complexity: O(*m*), where *m* is the lesser of the length of `lhs` and `rhs`.
  @inlinable
  public static func < (lhs: Self, rhs: Self) -> Bool {
    !lhs._isIdentical(to: rhs) && lhs.lexicographicallyPrecedes(rhs)
  }
}

#if swift(>=5.5)
#if false
extension RedBlackTreeMappedValuesView: @unchecked Sendable
where Element: Sendable {}
#else
extension RedBlackTreeMappedValuesView: @unchecked Sendable
where Key: Sendable, Value: Sendable {}
#endif
#endif

// MARK: - Is Identical To

extension RedBlackTreeMappedValuesView {

  /// Returns whether two views reference the same tree and the same range boundaries.
  ///
  /// Identity is stronger than element equality and can be checked without
  /// traversing the range.
  ///
  /// - Parameter other: Another view to compare by identity.
  /// - Returns: `true` if both views have identical storage and bounds;
  ///   otherwise, `false`.
  /// - Complexity: O(1)
  @inlinable
  internal func _isIdentical(to other: Self) -> Bool {
    let (_start, _end) = _raw_range
    let (_other_start, _other_end) = other._raw_range
    return __tree_.isIdentical(to: other.__tree_) && _start == _other_start
      && _end == _other_end
  }
}

// MARK: -

extension RedBlackTreeMappedValuesView
where Base: _BaseNode_KeyInterface, Base._Key: Comparable {

  /// Returns whether the given index refers to an element in this view.
  ///
  /// The view's end position is not an element. An index outside the view,
  /// or an invalid or stale index, returns `false`.
  ///
  /// - Parameter index: The index to validate.
  /// - Returns: `true` if `index` identifies an accessible element inside this view; otherwise, `false`.
  /// - Complexity: O(log *n*) in the worst case, where *n* is the base collection’s count.
  @inlinable
  public func isElement(at index: Index) -> Bool {
    guard let index = __tree_.__purified_(index).accessible.pointer,
      let start = _sealed_start.purified.pointer,
      let end = _sealed_end.purified.pointer
    else { return false }

    let result = _NodeKey<Base>
      .isInHalfOpenRange(
        first: (start, nil),
        position: (index, nil),
        last: (end, nil)
      )
    return result.result
  }
}

extension RedBlackTreeMappedValuesView {

  /// Returns whether the given index is this view's valid end position.
  ///
  /// A view's end position may refer to an element in its base collection.
  /// An invalid or stale index returns `false`.
  ///
  /// - Parameter index: The index to validate.
  /// - Returns: `true` if `index` is this view's `endIndex`; otherwise, `false`.
  /// - Complexity: O(1)
  @inlinable
  public func isEnd(_ index: Index) -> Bool {
    guard let index = __tree_.__purified_(index).pointer,
      let end = _sealed_end.purified.pointer
    else { return false }
    return index == end
  }
}
