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

/// A red-black-tree dictionary that stores unique keys in ascending order.
///
/// ## Overview
///
/// Use `import AcCollections` to access this type.
///
/// Assigning to an existing key replaces its mapped value. Insertion, removal, and value updates preserve key order. Unlike the standard `Dictionary`, it supports ordered traversal and lower- and upper-bound searches. Use `RedBlackTreeMultiMap` when a key must retain multiple values.
///
/// ```swift
/// var dict: RedBlackTreeDictionary<Int, String> = [:]
/// dict[3] = "c"   // dict: [3: "c"]
/// dict[1] = "a"   // dict: [1: "a", 3: "c"]
/// dict[4] = "d"   // dict: [1: "a", 3: "c", 4: "d"]
/// dict[1] = "aa"  // dict: [1: "aa", 3: "c", 4: "d"] (updated)
/// ```
///
/// ## Creating a Dictionary
///
/// Create an empty dictionary with `init()` or an empty dictionary literal. Supply unique keys to dictionary literals and `init(uniqueKeysWithValues:)`. For duplicate keys, use `init(_:uniquingKeysWith:)`; its closure receives the stored value followed by the incoming value. `init(grouping:by:)` associates each key with an array in source order.
///
/// Use `init(minimumCapacity:)` or `reserveCapacity(_:)` to reserve storage. `capacity` describes storage capacity rather than the number of elements.
///
/// ## Searching and Accessing Elements
///
/// Key subscripting returns `nil` when the key is absent. The default-value subscript returns its default without inserting it on a read. `contains(key:)` checks membership; `count(forKey:)` returns zero or one.
///
/// `first` / `last` and `min()` / `max()` access the endpoints in key order.
///
/// `firstIndex(of:)` / `index(forKey:)` return `nil` for an absent key, while `find(_:)` returns `endIndex`.
///
/// `lowerBound(_:)` finds the first key greater than or equal to its argument; `upperBound(_:)` finds the first strictly greater key. Both return the end when no such key exists. `equalRange(_:)` describes the matching half-open range. When moving with `index(after:)` or `index(before:)`, respect the endpoint preconditions.
///
/// Start at the first key not less than a value and read the remaining values in key order.
///
/// ```swift
/// let map: RedBlackTreeDictionary<Int, String> = [1: "a", 3: "b", 5: "c"]
/// let start = map.lowerBound(3)
/// print(Array(map[start..<map.endIndex].values)) // Prints ["b", "c"]
/// ```
///
/// ## Insertion, Updating, and Removal
///
/// Assign a value through key subscripting to insert or update; assign `nil` to remove. Mutation through the default-value subscript inserts the default first when the key is absent. `updateValue(_:forKey:)` returns the previous value, or `nil` for a new key. `removeValue(forKey:)` removes the matching element.
///
/// Use range removal for consecutive elements. Do not advance from an index after deleting its element. For sequential removal, use the next index returned by `erase(_:) -> Index`.
///
/// ```swift
/// var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 3: "c", 4: "d", 5: "e"]
/// dict.removeValue(forKey: 3) // dict: [1: "a", 4: "d", 5: "e"]
/// ```
///
/// ```swift
/// var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 3: "c", 4: "d", 5: "e"]
/// dict[dict.lowerBound(4)..<dict.endIndex].erase() // dict: [1: "a", 3: "c"]
/// ```
///
/// ```swift
/// var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 3: "c", 4: "d", 5: "e"]
/// dict.erase(dict.lowerBound(4)..<dict.endIndex) // dict: [1: "a", 3: "c"]
/// ```
///
/// ```swift
/// var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 3: "c", 4: "d", 5: "e"]
/// var i = dict.startIndex
/// while i != dict.endIndex {
///   i = dict.erase(i)
/// }
/// ```
///
/// ## Transforming and Combining Dictionaries
///
/// `filter(_:)` returns a dictionary containing the selected pairs. `mapValues(_:)` transforms values without changing keys; `compactMapValues(_:)` omits pairs whose transformed value is `nil`. These operations retain key order.
///
/// `merge(_:uniquingKeysWith:)` modifies this dictionary; `merging(_:uniquingKeysWith:)` returns a result. For duplicate keys, the closure receives the existing value and then the incoming value; its result becomes the value for that key.
///
/// ## Iterating over Keys and Values
///
/// Elements are `(key: Key, value: Value)` pairs. Normal iteration follows ascending key order. `keys` traverses keys lazily, and `values` is a mapped-values view. `sorted()` returns an ascending array and `reversed()` a descending array. An index-range view also exposes pairs, keys, and values.
///
/// ## Indices and Bound Expressions
///
/// Indices represent element positions, not integer offsets. Inserting or removing other elements preserves them; deleting the indexed element invalidates its index, even if an equivalent element is inserted later. An index may identify the corresponding position in a copy-on-write copy, but it must still be valid in the copy where it is used. Use `isElement(at:)` or `isEnd(_:)` on that copy to check the position. Using an unrelated tree’s index violates a precondition and is not guaranteed to be detected.
///
/// Index-range subscripting returns a pair view without copying elements into an array. The view has its own endpoint. Mutating directly through the subscript changes the base; mutating a view stored in a separate variable is isolated through copy-on-write. `containsSubrange(_:)` checks a range, and `distance(from:to:)` accepts indices or bounds.
///
/// `Bound` provides `.start`, `.last`, `.end`, `.lowerBound`, `.upperBound`, `.find`, `.first`, `.before`, `.after`, and `.advanced(by:limit:)`. `.first(k)` selects the first element in traversal order whose key equals `k`, or the end if no such element exists. A single bound resolving to the end or no position returns `nil` through subscripting. Invalid or reversed bound ranges produce empty views.
///
/// ```swift
/// var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 3: "c", 4: "d", 5: "e"]
/// print(dict[.lowerBound(4)]) // Optional containing (4, "d")
/// print(dict[.upperBound(5)]) // -> nil (equivalent to end)
/// print(dict[.find(2)])       // -> nil (not found)
/// ```
///
/// ## Performance
///
/// The following assumes constant-time comparisons and element operations, and excludes copying shared storage for copy-on-write. Copying can retain deletion history, so its cost is not always determined by the current element count.
///
/// Resolving a valid index into the same storage takes O(1) time. An index from another
/// copy-on-write branch can require a scan of storage buckets. This can also happen in
/// the same collection after an element is removed and before its slot is reused.
/// Resolution takes time proportional to the number of buckets examined, up to all
/// buckets in the receiving collection.
///
/// Creating a view does not copy elements into an array. Mutating a view stored in a separate variable can trigger copy-on-write.
///
/// | Operation | Complexity |
/// | --- | --- |
/// | `isEmpty`, `count`, `startIndex`, `endIndex` | O(1) |
/// | Key lookup, lower/upper bound, insertion, key-based update/removal | O(log n) plus the cost of resolving a hint, if supplied |
/// | Removal at a known index, including rebalancing | Amortized O(1) plus index resolution |
/// | `filter`, `mapValues`, `compactMapValues` | O(n), plus closure costs |
/// | `merge`, `merging` with m existing and n incoming pairs | O(n log(m+n)), plus closure and storage-copy costs |
///
/// ## Red-Black Tree
///
/// The red-black tree orders elements by key and maintains logarithmic height through recoloring and rotations.
///
/// ## Concurrency
///
/// This type conforms to `Sendable` when both `Key` and `Value` conform to `Sendable`.
/// Concurrent access to the same variable is not synchronized by this type.
@frozen
public struct RedBlackTreeDictionary<Key: Comparable, Value> {

  public
    typealias Element = (key: Key, value: Value)

  @usableFromInline
  package var __tree_: Tree

  @inlinable
  internal init(__tree_: Tree) {
    self.__tree_ = __tree_
  }
}

extension RedBlackTreeDictionary {
  @frozen
  public enum Base {
    public typealias Element = (key: Key, value: Value)
    public typealias _Key = Key
    public typealias _MappedValue = Value
    public typealias _PayloadValue = RedBlackTreePair<Key, Value>
  }
}

extension RedBlackTreeDictionary.Base: UniqueMultiplicity {}
extension RedBlackTreeDictionary.Base: PairValueTrait {}
extension RedBlackTreeDictionary.Base: _PairBasePayload_KeyProtocol_ptr {}
extension RedBlackTreeDictionary.Base: _BaseNode_NodeCompareProtocol {}
extension RedBlackTreeDictionary.Base: _BaseNode_SignedDistanceProtocol {}

extension RedBlackTreeDictionary: _RedBlackTreeKeyValuesV2 {}

// MARK: - Inspecting a MultiMap

extension RedBlackTreeDictionary {

  /// The total number of key-value pairs that the dictionary can contain without allocating new storage.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var capacity: Int {
    __tree_.capacity
  }
}

extension RedBlackTreeDictionary {

  /// A Boolean value that indicates whether the dictionary is empty.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var isEmpty: Bool {
    count == 0
  }

  /// The number of key-value pairs in the dictionary.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var count: Int {
    __tree_.count
  }
}

extension RedBlackTreeDictionary {

  /// Returns the number of elements with the given key.
  ///
  /// Because a dictionary stores unique keys, the result is either `0` or `1`.
  ///
  /// - Parameter key: The key to count.
  /// - Returns: `1` if the dictionary contains `key`; otherwise, `0`.
  /// - Complexity: O(log `count`)
  @inlinable
  public func count(forKey key: Key) -> Int {
    __tree_.read { $0.__count_unique(key) }
  }
}

// MARK: - Testing for Membership

extension RedBlackTreeDictionary {

  /// Returns a Boolean value that indicates whether the given key exists in the dictionary.
  ///
  /// - Parameter key: The key to look for.
  /// - Returns: `true` if the dictionary contains `key`; otherwise, `false`.
  /// - Complexity: O(log `count`)
  @inlinable
  public func contains(key: Key) -> Bool {
    __tree_.read { $0.__count_unique(key) != 0 }
  }
}

// MARK: - Accessing Keys and Values

extension RedBlackTreeDictionary {

  /// The first element of the collection.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var first: Element? {
    isEmpty ? nil : __element_(_start)
  }

  /// The last element of the collection.
  ///
  /// - Complexity: O(log `count`)
  @inlinable
  public var last: Element? {
    __tree_.___max().map(__element_)
  }
}

extension RedBlackTreeDictionary {

  /// Returns the minimum element in the sequence.
  ///
  /// - Complexity: O(1)
  @inlinable
  public func min() -> Element? {
    isEmpty ? nil : __element_(_start)
  }

  /// Returns the maximum element in the sequence.
  ///
  /// - Complexity: O(log `count`)
  @inlinable
  public func max() -> Element? {
    __tree_.___max().map(__element_)
  }
}

// MARK: - Insert

extension RedBlackTreeDictionary {
  // multi mapとの統一感のために復活

  /// Inserts the given key-value pair into the dictionary if its key is not already present.
  ///
  /// - Parameters:
  ///   - key: The key to insert.
  ///   - value: The value to associate with `key` when insertion succeeds.
  /// - Returns: Whether insertion occurred and the inserted or existing key-value pair.
  /// - Complexity: O(log *n*)
  @inlinable
  @discardableResult
  public mutating func insert(key: Key, value: Value)
    -> (inserted: Bool, memberAfterInsert: Element)
  {
    insert((key: key, value: value))
  }

  /// Inserts the given key-value pair into the dictionary if its key is not already present.
  ///
  /// - Parameter newMember: A key-value pair to insert.
  /// - Returns: Whether insertion occurred and the inserted or existing key-value pair.
  /// - Complexity: O(log *n*)
  /// - SeeAlso: `index(inserting:)`, which also returns the index of the inserted or existing element.
  @inlinable
  @discardableResult
  public mutating func insert(_ newMember: Element)
    -> (inserted: Bool, memberAfterInsert: Element)
  {
    let (__r, __inserted) = __tree_.___insert_unique_if_not_present(Base.__payload_(newMember))
    return (__inserted, Base.__element_(__r))
  }
}

extension RedBlackTreeDictionary {

  /// Inserts the given key-value pair, replacing the entire pair if an equivalent key already exists.
  ///
  /// Unlike `updateValue(_:forKey:)`, this method replaces the stored key as well as its value.
  /// Replacing an existing pair does not change the number of elements.
  ///
  /// - Parameter newMember: The key-value pair to store.
  /// - Returns: The previous key-value pair if an equivalent key existed, or `nil` if a new pair was inserted.
  ///   The returned pair contains the original stored key. An optional `Value` of `nil`
  ///   remains a value in the returned pair; it does not indicate insertion.
  /// - Complexity: O(log *n*)
  @inlinable
  @discardableResult
  public mutating func update(_ newMember: Element) -> Element? {
    #if true
    return __tree_.__update_unique_if_not_present(Base.__payload_(newMember))
      .map { Base.__element_($0) }
    #else
    __tree_.ensureUniqueAndCapacity()
    let (__r, __inserted) = __tree_.__insert_unique(Base.__payload_(newMember))
    guard !__inserted else { return nil }
    let old = Base.__element_(__r)
    Base.__payload_ptr(__r).pointee = Base.__payload_(newMember)
    return old
    #endif
  }
}

extension RedBlackTreeDictionary {

  /// Inserts a key-value pair, using `hint` as a suggested insertion position.
  ///
  /// A valid hint that is poorly positioned does not change the result; it can only affect performance.
  /// `endIndex` is a valid hint.
  ///
  /// - Parameters:
  ///   - key: The key to insert.
  ///   - value: The value to associate with `key` when insertion succeeds.
  ///   - hint: A valid index of this dictionary to use as an insertion hint.
  /// - Returns: Whether insertion occurred and the index of the inserted or existing pair.
  /// - Precondition: `hint` is valid for this dictionary.
  /// - Complexity: O(log *n*) in the worst case, plus the cost of resolving the hint.
  @inlinable
  @discardableResult
  public mutating func insert(key: Key, value: Value, hint: Index)
    -> (inserted: Bool, indexAfterInsert: Index)
  {
    insert((key: key, value: value), hint: hint)
  }

  /// Inserts a key-value pair, using `hint` as a suggested insertion position.
  ///
  /// A valid hint that is poorly positioned does not change the result; it can only affect performance.
  /// `endIndex` is a valid hint.
  ///
  /// - Parameters:
  ///   - newMember: A key-value pair to insert.
  ///   - hint: A valid index of this dictionary to use as an insertion hint.
  /// - Returns: Whether insertion occurred and the index of the inserted or existing pair.
  /// - Precondition: `hint` is valid for this dictionary.
  /// - Complexity: O(log *n*) in the worst case, plus the cost of resolving the hint.
  @inlinable
  @discardableResult
  public mutating func insert(_ newMember: Element, hint: Index)
    -> (inserted: Bool, indexAfterInsert: Index)
  {
    guard let __p = __tree_.__purified_(hint).pointer else {
      fatalError(.invalidIndex)
    }
    let (__r, __inserted) = __tree_.__emplace_hint_unique_if_not_present(
        Base.__payload_(newMember), __p)
    return (__inserted, ___index(__r))
  }

  /// Inserts or replaces a key-value pair, using `hint` as a suggested insertion position.
  ///
  /// A valid hint that is poorly positioned does not change the result; it can only affect performance.
  /// `endIndex` is a valid hint.
  ///
  /// Like `update(_:)`, this method replaces the stored key as well as its value.
  ///
  /// - Parameters:
  ///   - newMember: The pair to insert or use as a replacement.
  ///   - hint: A valid index of this dictionary to use as an insertion hint.
  /// - Returns: The replaced pair, or `nil` if `newMember` was newly inserted.
  /// - Precondition: `hint` is valid for this dictionary.
  /// - Complexity: O(log *n*) in the worst case, plus the cost of resolving the hint.
  @inlinable
  @discardableResult
  public mutating func update(_ newMember: Element, hint: Index)
    -> Element?
  {
    #if true
    let p = __tree_.__purified_(hint)
    guard let __p = p.pointer else {
      fatalError(.invalidIndex)
    }
    return __tree_.__update_hint_unique_if_not_present(Base.__payload_(newMember), hint: __p)
      .map { Base.__element_($0) }
    #else
    __tree_.ensureUniqueAndCapacity()
    let p = __tree_.__purified_(hint)
    guard let __p = p.pointer else {
      fatalError(.invalidIndex)
    }
    let (__r, __inserted) = __tree_.___emplace_hint_unique_(
      __p, newMember.key, Base.__payload_(newMember))
    guard !__inserted else { return nil }
    let old = Base.__element_(__r)
    Base.__payload_ptr(__r).pointee = Base.__payload_(newMember)
    return old
    #endif
  }
}

extension RedBlackTreeDictionary {

  /// Updates the value stored in the dictionary for the given key, or adds a new key-value pair if the key does not exist.
  ///
  /// - Parameters:
  ///   - value: The value to store.
  ///   - key: The key whose value to update.
  /// - Returns: The previous value, or `nil` if a new key-value pair was inserted.
  /// - Complexity: O(log *n*)
  @inlinable
  @discardableResult
  public mutating func updateValue(
    _ value: Value,
    forKey key: Key
  ) -> Value? {
    // 一見すると手抜きに見えるswap実装。舐めて速くできそうとかおもうと死ぬやつ。注意
    var previous: Value? = .some(value)
    swap(&self[key], &previous)
    return previous
  }
}

extension RedBlackTreeDictionary {

  /// Updates or inserts a value, using `hint` as a suggested insertion position.
  ///
  /// A valid hint that is poorly positioned does not change the result; it can only affect performance.
  /// `endIndex` is a valid hint.
  ///
  /// - Parameters:
  ///   - value: The value to store.
  ///   - key: The key whose value to update.
  ///   - hint: A valid index of this dictionary to use as an insertion hint.
  /// - Returns: The previous value, or `nil` if a new key-value pair was inserted.
  /// - Precondition: `hint` is valid for this dictionary.
  /// - Complexity: O(log *n*) in the worst case, plus the cost of resolving the hint.
  @inlinable
  @discardableResult
  public mutating func updateValue(
    _ value: Value,
    forKey key: Key,
    hint: Index
  ) -> Value? {
    guard let __p = __tree_.__purified_(hint).pointer else {
      fatalError(.invalidIndex)
    }
    return __tree_.__update_hint_unique_mapped_value_if_not_present(value, forKey: key, hint: __p)
  }
}

// MARK: - Remove

extension RedBlackTreeDictionary {

  /// Removes and returns the key-value pair with the least key.
  ///
  /// Returns `nil` if the dictionary is empty.
  ///
  /// - Returns: The removed key-value pair, or `nil` if the dictionary was empty.
  /// - Complexity: Amortized O(1)
  @inlinable
  public mutating func popFirst() -> Element? {
    guard __tree_.count > 0 else { return nil }
    __tree_.ensureUnique()
    return __tree_.___remove_first().map { Base.__element_($0) }
  }
}

extension RedBlackTreeDictionary {

  /// Removes and returns the key-value pair with the greatest key.
  ///
  /// Returns `nil` if the dictionary is empty.
  ///
  /// - Returns: The removed key-value pair, or `nil` if the dictionary was empty.
  /// - Complexity: O(log `count`)
  @inlinable
  public mutating func popLast() -> Element? {
    guard __tree_.count > 0 else { return nil }
    __tree_.ensureUnique()
    return __tree_.___remove_last().map { Base.__element_($0) }
  }
}

extension RedBlackTreeDictionary {

  /// Removes and returns the key-value pair with the least key.
  ///
  /// - Returns: The removed key-value pair.
  /// - Precondition: The dictionary isn't empty.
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

extension RedBlackTreeDictionary {

  /// Removes and returns the key-value pair with the greatest key.
  ///
  /// - Returns: The removed key-value pair.
  /// - Precondition: The dictionary isn't empty.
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

extension RedBlackTreeDictionary {

  /// Removes the key-value pair at the given index of the dictionary.
  ///
  /// - Parameter index: A valid index of the dictionary. The index must refer
  ///   to an element, not the dictionary's `endIndex`.
  /// - Returns: The removed key-value pair.
  /// - Precondition: `index` is valid for this dictionary and isn't `endIndex`.
  /// - Complexity: Amortized O(1) plus the cost of index resolution.
  @inlinable
  @discardableResult
  public mutating func remove(at index: Index) -> Element {
    __tree_.ensureUnique()
    guard case .success(let __p) = __tree_.__purified_(index).accessible else {
      fatalError(.invalidIndex)
    }
    return Base.__element_(__tree_.___unchecked_remove(at: __p.pointer).payload)
  }
}

extension RedBlackTreeDictionary {

  /// Removes the key-value pair for the specified key.
  ///
  /// - Parameter key: The key to remove along with its value.
  /// - Returns: The removed value, or `nil` if the key wasn't present.
  /// - Important: Indices that refer to removed members become invalid.
  /// - Complexity: O(log *n*)
  @inlinable
  @discardableResult
  public mutating func removeValue(forKey key: Key) -> Value? {
    __tree_.___remove_if_present(key).map(Base.__mapped_value_)
  }
}

extension RedBlackTreeDictionary {

  /// Removes all key-value pairs from the dictionary.
  ///
  /// - Parameter keepCapacity: Pass `true` to retain the dictionary's
  ///   allocated storage for later use.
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

extension RedBlackTreeDictionary {

  /// Removes the key-value pair at the given position from the dictionary and returns the index of the next element.
  ///
  /// - Parameter ptr: A valid index of the dictionary. The index must refer
  ///   to an element, not the dictionary's `endIndex`.
  /// - Returns: The index that followed `ptr` before removal, or `endIndex`
  ///   if the removed key-value pair was last.
  /// - Precondition: `ptr` is valid for this dictionary and isn't `endIndex`.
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

extension RedBlackTreeDictionary {

  /// Removes all elements that satisfy the given predicate.
  ///
  /// Rethrows errors from the predicate; the intermediate removal state is unspecified.
  ///
  /// - Parameter shouldBeRemoved: A closure that returns `true` for a
  ///   key-value pair that should be removed.
  /// - Complexity: O(n log n)
  @inlinable
  public mutating func erase(where shouldBeRemoved: (Element) throws -> Bool) rethrows {
    let __first = __tree_.__begin_node_.unchecked
    let __last = __tree_.__end_node.unchecked
    let result = try __tree_.___erase_range_if_with_many_care(
        __first, __last, { try shouldBeRemoved(Base.__element_($0)) })
    assert(result.error == nil)
  }
}
