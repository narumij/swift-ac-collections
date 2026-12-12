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

// 先頭ドキュメントは学習用途を想定し、実用的な使い方と誤用防止を優先して簡潔に記述する。

/// A red-black-tree multiset that stores elements in ascending order and retains duplicates.
///
/// ## Overview
///
/// Use `import AcCollections` to access this type.
///
/// Equivalent elements have distinct positions and appear consecutively. Ordinary insertion preserves insertion order within an equivalent group; a valid hint satisfying the ordering conditions can insert within that group. Unlike `Set` or `RedBlackTreeSet`, it retains multiplicities; unlike an `Array`, it maintains order across updates. Use `RedBlackTreeSet` when duplicates are not needed.
///
/// ```swift
/// var set: RedBlackTreeMultiSet<Int> = []
/// set.insert(3) // set: [3]
/// set.insert(1) // set: [1, 3]
/// set.insert(4) // set: [1, 3, 4]
/// set.insert(1) // set: [1, 1, 3, 4]
/// set.insert(5) // set: [1, 1, 3, 4, 5]
/// ```
///
/// ## Creating a Multiset
///
/// Create an empty instance, use a literal, or initialize from an input sequence. `init(minimumCapacity:)` sets initial capacity and `reserveCapacity(_:)` reserves storage. `capacity` is distinct from the element count. Array literals, sequences, collections, and ranges can supply the elements.
///
/// ## Searching and Accessing Elements
///
/// `contains(_:)` checks membership and `count(of:)` returns the number of matches.
///
/// `first` / `last` and `min()` / `max()` access the endpoints.
///
/// `firstIndex(of:)` returns `nil` when absent; `find(_:)` returns `endIndex`.
///
/// `lowerBound(_:)` finds the first value greater than or equal to its argument, and `upperBound(_:)` the first strictly greater value; both return the end if none exists. `equalRange(_:)` returns the half-open range of all equivalent elements. Move forward or backward from search results within the endpoint preconditions; the end cannot be dereferenced as an element.
///
/// Start at the first element not less than a value and read the remaining elements in order.
///
/// ```swift
/// let set: RedBlackTreeMultiSet<Int> = [1, 3, 3, 5, 7]
/// let start = set.lowerBound(3)
/// print(Array(set[start..<set.endIndex])) // Prints [3, 3, 5, 7]
/// ```
///
/// ## Insertion and Removal
///
/// Insertion adds an element without replacing equivalent elements. `insert(_:hint:)` can insert immediately before a valid hint when the ordering conditions fit. The hint can affect the insertion position among equivalent elements even when those ordering conditions do not fit. An invalid hint violates a precondition. `update(_:at:)` replaces an element only when old and new values compare equal with `==`, returning the old value. The index must be valid and must not be `endIndex`; an invalid index or an unequal replacement violates a precondition.
///
/// `eraseUnique(_:)` removes one match; `eraseMulti(_:)` removes all matches. `popFirst()` / `popLast()` return `nil` when empty; `removeFirst()` / `removeLast()` require a nonempty multiset. Predicate removal with `erase(where:)`, range removal, and `removeAll(keepingCapacity:)` are also available. For sequential removal, continue with the index returned by `erase(_:) -> Index`, not a deleted index.
///
/// ```swift
/// var set: RedBlackTreeMultiSet<Int> = [1, 1, 3, 4, 5]
/// set.eraseUnique(3) // set: [1, 1, 4, 5]
/// ```
///
/// ```swift
/// var set: RedBlackTreeMultiSet<Int> = [1, 1, 3, 4, 5]
/// set[set.lowerBound(4)..<set.endIndex].erase() // set: [1, 1, 3]
/// ```
///
/// ```swift
/// var set: RedBlackTreeMultiSet<Int> = [1, 1, 3, 4, 5]
/// set.erase(set.lowerBound(4)..<set.endIndex) // set: [1, 1, 3]
/// ```
///
/// ```swift
/// var set: RedBlackTreeMultiSet<Int> = [1, 1, 3, 4, 5]
/// var i = set.startIndex
/// while i != set.endIndex {
///   i = set.erase(i)
/// }
/// ```
///
/// ## Combining Multisets
///
/// `insert(contentsOf:)` inserts into this value; `inserting(contentsOf:)` returns the result. These operations insert elements into existing storage, copying it first when shared. The insertion APIs accept a set, multiset, or arbitrary sequence.
///
/// ## Multiset Algebra
///
/// For multiplicities a and b, `union` yields max(a,b), `intersection` min(a,b), `difference` max(a-b,0), and `symmetricDifference` abs(a-b). The corresponding `formUnion`, `formIntersection`, `formDifference`, and `formSymmetricDifference` methods mutate this value. These are multiset semantics; the type does not conform to the standard `SetAlgebra` protocol. To keep every occurrence from both operands (a+b), use `insert(contentsOf:)` or `inserting(contentsOf:)`.
///
/// ## Iterating over Elements
///
/// Normal iteration is ascending. `sorted()` and `reversed()` return ascending and descending arrays. `filter(_:)` returns a new multiset, retaining selected duplicates. Range views traverse in the same order.
///
/// ## Indices and Bound Expressions
///
/// An index represents an element position, not an integer offset. Indices support forward and backward movement within their endpoint preconditions. Inserting or deleting other elements preserves an index while its element exists. Deleting that element invalidates the index; inserting an equivalent element does not make the old index valid again. An index may identify the corresponding position in a copy-on-write copy, but it must still be valid in the copy where it is used. Use `isElement(at:)` or `isEnd(_:)` on that copy to check the position. Using an unrelated tree’s index violates a precondition and is not guaranteed to be detected.
///
/// Index-range subscripting returns a view without copying elements into an array. It uses the base’s index type but has its own range and endpoint. A view endpoint can identify an element in the base. Mutation directly through a subscript changes the base; mutation of a view stored separately is isolated through copy-on-write. `containsSubrange(_:)` checks a range, and `distance(from:to:)` accepts indices or bounds.
///
/// `Bound` specifies positions without directly manipulating indices. It provides `.start`, `.last`, `.end`, `.lowerBound`, `.upperBound`, `.find`, `.first`, `.before` / `.after`, and `.advanced(by:limit:)`. `.first(k)` selects the first element in traversal order whose key equals `k`, or the end if no such element exists. A single bound that resolves to the end or no position returns `nil` through subscripting. Invalid or reversed bound ranges return empty views.
///
/// ```swift
/// var set: RedBlackTreeMultiSet<Int> = [1, 1, 3, 4, 5]
/// print(set[.start.advanced(by: 1)]) // Optional containing 1
/// ```
///
/// ```swift
/// var set: RedBlackTreeMultiSet<Int> = [1, 1, 3, 4, 5]
/// print(set[.lowerBound(5)]) // Optional containing 5
/// print(set[.upperBound(5)]) // -> nil (equivalent to end)
/// print(set[.find(2)]) // -> nil (not found)
/// ```
///
/// ## Performance
///
/// These bounds assume constant-time comparisons and element operations, and exclude copying shared storage for copy-on-write. Copying retains deletion history and is not always bounded by the current count alone. Creating a view does not copy elements into an array, but a later mutation can require copy-on-write.
///
/// Resolving a valid index into the same storage takes O(1) time. An index from another
/// copy-on-write branch can require a scan of storage buckets. This can also happen in
/// the same collection after an element is removed and before its slot is reused.
/// Resolution takes time proportional to the number of buckets examined, up to all
/// buckets in the receiving collection.
///
/// | Operation | Complexity |
/// | --- | --- |
/// | `isEmpty`, `count`, `startIndex`, `endIndex` | O(1) |
/// | Lookup, lower/upper bound, insertion, lookup and removal of one element | O(log n) plus the cost of resolving a hint, if supplied |
/// | Removal at a known index, including rebalancing | Amortized O(1) plus index resolution |
/// | Lookup and removal/processing of K matching elements | O(log n + K) |
/// | `insert(contentsOf:)`, `inserting(contentsOf:)` (n incoming, m existing) | O(n log(m+n)), plus storage-copy costs |
/// | Union, intersection, difference, symmetric difference | O(n+m) |
///
/// ## Red-Black Tree
///
/// A red-black tree is a self-balancing binary search tree that maintains logarithmic height through recoloring and rotations.
///
/// ## Concurrency
///
/// This type conforms to `Sendable` when `Element` conforms to `Sendable`.
/// Concurrent access to the same variable is not synchronized by this type.
@frozen
public struct RedBlackTreeMultiSet<Element: Comparable> {

  public typealias Element = Element

  @usableFromInline
  package var __tree_: Tree

  @inlinable
  internal init(__tree_: Tree) {
    self.__tree_ = __tree_
  }
}

extension RedBlackTreeMultiSet {
  @frozen
  public enum Base {
    public typealias _Key = Element
    public typealias _PayloadValue = Element
  }
}

extension RedBlackTreeMultiSet.Base: MultiMultiplicity {}
extension RedBlackTreeMultiSet.Base: ScalarValueTrait {}
extension RedBlackTreeMultiSet.Base: _ScalarBasePayload_KeyProtocol_ptr {}
extension RedBlackTreeMultiSet.Base: _BaseNode_NodeCompareProtocol {}
extension RedBlackTreeMultiSet.Base: _BaseNode_SignedDistanceProtocol {}

extension RedBlackTreeMultiSet: _RedBlackTreeKeyOnlyV2 {}

// MARK: - Inspecting a MultiSet

extension RedBlackTreeMultiSet {

  /// The total number of elements that the multi set can contain without allocating new storage.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var capacity: Int {
    __tree_.capacity
  }
}

extension RedBlackTreeMultiSet {

  /// A Boolean value that indicates whether the multi set is empty.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var isEmpty: Bool {
    count == 0
  }

  /// The number of elements in the multi set.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var count: Int {
    __tree_.count
  }
}

extension RedBlackTreeMultiSet {

  /// Returns the number of elements equal to the given value.
  ///
  /// - Parameter element: The element to count.
  /// - Returns: The number of occurrences of `element` in the multiset.
  /// - Complexity: O(log `count` + `distance`), where `distance` is the number of matching elements.
  @inlinable
  public func count(of element: Element) -> Int {
    __tree_.read { $0.__count_multi(element) }
  }
}

// MARK: - Testing for Membership

extension RedBlackTreeMultiSet {

  /// Returns a Boolean value that indicates whether the given element exists in the multiset.
  ///
  /// - Parameter element: The element to look for.
  /// - Returns: `true` if the multiset contains at least one occurrence of `element`; otherwise, `false`.
  /// - Complexity: O(log `count`)
  @inlinable
  public func contains(_ element: Element) -> Bool {
    __tree_.read { $0.__count_unique(element) != 0 }
  }
}

// MARK: - Accessing Elements

extension RedBlackTreeMultiSet {

  /// The first element of the collection.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var first: Element? {
    isEmpty ? nil : Base.__payload_(_start)
  }

  /// The last element of the collection.
  ///
  /// - Complexity: O(log `count`)
  @inlinable
  public var last: Element? {
    __tree_.___max()
  }
}

extension RedBlackTreeMultiSet {

  /// Returns the minimum element in the sequence.
  ///
  /// - Complexity: O(1)
  @inlinable
  public func min() -> Element? {
    isEmpty ? nil : Base.__payload_(_start)
  }

  /// Returns the maximum element in the sequence.
  ///
  /// - Complexity: O(log `count`)
  @inlinable
  public func max() -> Element? {
    __tree_.___max()
  }
}

// MARK: - Insertion

extension RedBlackTreeMultiSet {

  /// Inserts the given element into the multiset, including when an equivalent element is already present.
  ///
  /// New elements are placed after existing equivalent elements, preserving
  /// insertion order within each group of equivalent elements.
  ///
  /// - Parameter newMember: An element to insert.
  /// - Returns: `(true, newMember)`; a multiset always inserts another occurrence.
  /// - Complexity: O(log *n*)
  /// - SeeAlso: `index(inserting:)`, which returns the index of the newly inserted occurrence.
  @inlinable
  @discardableResult
  public mutating func insert(_ newMember: Element) -> (
    inserted: Bool, memberAfterInsert: Element
  ) {
    __tree_.ensureUniqueAndCapacity()
    _ = __tree_.update { $0.__insert_multi(newMember) }
    return (true, newMember)
  }
}

extension RedBlackTreeMultiSet {

  /// Replaces the element at `i` with an equal element under `==`.
  ///
  /// Requiring equivalence preserves the multiset's sorted order.
  ///
  /// - Parameters:
  ///   - newMember: The replacement element.
  ///   - i: The index of the element to replace.
  /// - Returns: The replaced element.
  /// - Precondition: `i` is valid for this multiset and is not `endIndex`.
  ///   `newMember == self[i]` must hold; this operation does not reposition elements.
  /// - Complexity: O(1) for a valid index into the same storage. In the worst case,
  ///   linear in the number of storage buckets.
  @inlinable
  @discardableResult
  public mutating func update(_ newMember: Element, at i: Index) -> Element {
    #if true
    let __i = __tree_.__purified_(i)
    guard
      __i.accessible.error == nil,
      let i = __i.pointer
    else {
      fatalError(.invalidIndex)
    }

    precondition(Base.__key_(i) == newMember, "Replacement must be equal to the existing element")
    return __tree_.__replace_payload(i, newMember)
    #else
    __tree_.ensureUnique()
    let __i = __tree_.__purified_(i)
    guard
      __i.accessible.error == nil,
      let i = __i.pointer
    else {
      fatalError(.invalidIndex)
    }

    let oldMember = Base.__key_(i)
    precondition(oldMember == newMember, "Replacement must be equal to the existing element")

    Base.__key_ptr(i).pointee = newMember
    return oldMember
    #endif
  }

}

extension RedBlackTreeMultiSet {

  /// Inserts another occurrence, using `hint` as a suggested insertion position.
  ///
  /// When `hint` is usable, the new occurrence is inserted at that position,
  /// including within a group of equivalent elements. The hint can affect the position
  /// among equivalent elements even when it cannot be used directly.
  /// `endIndex` is a valid hint.
  ///
  /// - Parameters:
  ///   - newMember: An element to insert.
  ///   - hint: A valid index of this multiset to use as an insertion hint.
  /// - Returns: The index of the newly inserted occurrence.
  /// - Precondition: `hint` is valid for this multiset.
  /// - Complexity: O(log *n*) in the worst case, plus the cost of resolving the hint.
  @inlinable
  @discardableResult
  public mutating func insert(_ newMember: Element, hint: Index) -> Index {
    __tree_.ensureUniqueAndCapacity()
    let p = __tree_.__purified_(hint)
    guard let __p = p.pointer else {
      fatalError(.invalidIndex)
    }
    let __r = __tree_.__emplace_hint_multi(__p, newMember)
    return ___index(__r)
  }
}

// MARK: - Remove

extension RedBlackTreeMultiSet {

  /// Removes and returns the first element in iteration order.
  ///
  /// When several elements are equivalent to the least one, the first of them is removed.
  ///
  /// Returns `nil` if the multiset is empty.
  ///
  /// - Returns: The removed element, or `nil` if the multiset was empty.
  /// - Complexity: Amortized O(1)
  @inlinable
  public mutating func popFirst() -> Element? {
    guard __tree_.count > 0 else { return nil }
    __tree_.ensureUnique()
    return __tree_.___remove_first()
  }
}

extension RedBlackTreeMultiSet {

  /// Removes and returns the last element in iteration order.
  ///
  /// When several elements are equivalent to the greatest one, the last of them is removed.
  ///
  /// Returns `nil` if the multiset is empty.
  ///
  /// - Returns: The removed element, or `nil` if the multiset was empty.
  /// - Complexity: O(log `count`)
  @inlinable
  public mutating func popLast() -> Element? {
    guard __tree_.count > 0 else { return nil }
    __tree_.ensureUnique()
    return __tree_.___remove_last()
  }
}

extension RedBlackTreeMultiSet {

  /// Removes and returns the first element in iteration order.
  ///
  /// When several elements are equivalent to the least one, the first of them is removed.
  ///
  /// - Returns: The removed element.
  /// - Precondition: The multiset isn't empty.
  /// - Complexity: Amortized O(1)
  @inlinable
  @discardableResult
  public mutating func removeFirst() -> Element {
    guard let element = popFirst() else {
      preconditionFailure(.emptyFirst)
    }
    return element
  }
}

extension RedBlackTreeMultiSet {

  /// Removes and returns the last element in iteration order.
  ///
  /// When several elements are equivalent to the greatest one, the last of them is removed.
  ///
  /// - Returns: The removed element.
  /// - Precondition: The multiset isn't empty.
  /// - Complexity: O(log *n*)
  @inlinable
  @discardableResult
  public mutating func removeLast() -> Element {
    guard let element = popLast() else {
      preconditionFailure(.emptyLast)
    }
    return element
  }
}

extension RedBlackTreeMultiSet {

  /// Removes the occurrence at the given index of the multiset.
  ///
  /// - Parameter index: A valid index of the multiset. The index must refer
  ///   to an element, not the multiset's `endIndex`.
  /// - Returns: The removed element.
  /// - Precondition: `index` is valid for this multiset and isn't `endIndex`.
  /// - Complexity: Amortized O(1) plus the cost of index resolution.
  @inlinable
  @discardableResult
  public mutating func remove(at index: Index) -> Element {
    __tree_.ensureUnique()
    guard let __p = __tree_.__purified_(index).accessible.pointer else {
      fatalError(.invalidIndex)
    }
    return __tree_.___unchecked_remove(at: __p).payload
  }
}

extension RedBlackTreeMultiSet {

  /// Removes all elements from the multiset.
  ///
  /// - Parameter keepCapacity: Pass `true` to retain the multiset's allocated
  ///   storage for later use.
  /// - Complexity: O(`capacity`) in the worst case, including storage used
  ///   by previously removed elements.
  @inlinable
  public mutating func removeAll(keepingCapacity keepCapacity: Bool = false) {
    if keepCapacity && __tree_.count > 0 {
      if __tree_.isUnique() {
        __tree_.deinitialize()
      } else {
        __tree_ = .create(minimumCapacity: __tree_.capacity)
      }
    } else if !keepCapacity {
      __tree_ = .create()
    }
  }
}

// MARK: - Transformation

extension RedBlackTreeMultiSet {

  /// Removes the occurrence at the given position from the multiset and returns the index of the next element.
  ///
  /// - Parameter ptr: A valid index of the multiset. The index must refer to
  ///   an element, not the multiset's `endIndex`.
  /// - Returns: The index that followed `ptr` before removal, or `endIndex`
  ///   if the removed element was last.
  /// - Precondition: `ptr` is valid for this multiset and isn't `endIndex`.
  /// - Complexity: Amortized O(1) plus the cost of index resolution.
  @discardableResult
  @inlinable
  public mutating func erase(_ ptr: Index) -> Index {
    __tree_.ensureUnique()
    guard let __p = __tree_.__purified_(ptr).accessible.pointer else {
      fatalError(.invalidIndex)
    }
    return ___index(__tree_.erase(__p))
  }
}

extension RedBlackTreeMultiSet {

  /// Removes all elements that satisfy the given predicate.
  ///
  /// Rethrows errors from the predicate; the intermediate removal state is unspecified.
  ///
  /// - Parameter shouldBeRemoved: A closure that returns `true` for an
  ///   element that should be removed.
  /// - Complexity: O(n log n)
  @inlinable
  public mutating func erase(where shouldBeRemoved: (Element) throws -> Bool) rethrows {
    let __first = __tree_.__begin_node_.unchecked
    let __last = __tree_.__end_node.unchecked
    let result = try __tree_.___erase_range_if_with_many_care(
        __first, __last, shouldBeRemoved)
    assert(result.error == nil)
  }
}

extension RedBlackTreeMultiSet {

  /// Removes a single element equivalent to the given key.
  ///
  /// If multiple elements with an equivalent key exist, an arbitrary one is removed.
  ///
  /// - Parameter member: The element to remove.
  /// - Returns: `true` if an element was removed; otherwise `false`.
  /// - Complexity: O(log *n*)
  @inlinable
  @discardableResult
  public mutating func eraseUnique(_ member: Element) -> Bool {
    __tree_.___erase_unique_if_present(member)
  }
}

extension RedBlackTreeMultiSet {

  /// Removes all elements equivalent to the given key.
  ///
  /// - Parameter member: The element whose equivalent occurrences are removed.
  /// - Returns: The number of elements removed.
  /// - Complexity: O(log `count` + `distance`), where `distance` is the number of removed elements.
  @inlinable
  @discardableResult
  public mutating func eraseMulti(_ member: Element) -> Int {
    __tree_.___erase_multi_if_present(member)
  }
}
