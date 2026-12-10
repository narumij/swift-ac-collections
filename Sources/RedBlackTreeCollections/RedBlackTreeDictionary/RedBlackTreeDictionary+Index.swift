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

extension RedBlackTreeDictionary {

  /// - Important:
  ///   When an element or its corresponding node is removed, any related index becomes invalid.
  ///   Using an invalid index may result in a runtime error or undefined behavior.
  public typealias Index = RedBlackTreeKeyValueIndex<Base>
}


extension RedBlackTreeDictionary {
  @inlinable
  func ___index(_ p: _NodePtr) -> _LazyTiedPtrV2 {
    __tree_.index(p)
  }

  @inlinable
  func ___index_or_nil(_ p: _NodePtr) -> _LazyTiedPtrV2? {
    __tree_.index_or_nil(p)
  }
}

extension RedBlackTreeDictionary {
  @inlinable
  func ___index(_ p: _NodePtr) -> _LazyTiedPtrV3 {
    __tree_.index(p)
  }

  @inlinable
  func ___index_or_nil(_ p: _NodePtr) -> _LazyTiedPtrV3? {
    __tree_.index_or_nil(p)
  }
}

extension RedBlackTreeDictionary {
  /// Returns the index of the element with the given key.
  ///
  /// - Parameter key: The key to find.
  /// - Returns: The matching index, or `nil` if the dictionary doesn't contain `key`.
  /// - Complexity: O(log `count`)
  @inlinable
  public func firstIndex(of key: Key) -> Index? {
    ___index_or_nil(__tree_.read { $0.find_first(key) })
  }
}

extension RedBlackTreeDictionary {
  /// Returns the index of the element with the given key.
  ///
  /// - Parameter key: The key to find.
  /// - Returns: The matching index, or `nil` if the dictionary doesn't contain `key`.
  /// - Complexity: O(log `count`)
  @inlinable
  public func index(forKey key: Key) -> Index? {
    ___index_or_nil(__tree_.read { $0.find_first(key) })
  }
}

extension RedBlackTreeDictionary {

  /// The position of the first element in a nonempty dictionary.
  ///
  /// Equal to `endIndex` when the collection is empty.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var startIndex: Index { ___index(_start) }

  /// The dictionary's “past the end” position.
  ///
  /// - Complexity: O(1)
  @inlinable
  public var endIndex: Index { ___index(_end) }
}

extension RedBlackTreeDictionary {

  /// Returns the distance between two indices.
  ///
  /// The result is negative when `end` precedes `start`.
  ///
  /// - Parameters:
  ///   - start: A valid index of this dictionary.
  ///   - end: Another valid index of this dictionary.
  /// - Returns: The number of index steps from `start` to `end`.
  /// - Precondition: Both indices are valid for this dictionary.
  /// - Complexity: O(log *n* + *k*), where *n* is the collection’s count
  ///   and *k* is the absolute distance between the indices.
  @inlinable
    public func distance(from start: Index, to end: Index)
    -> Int
  {
    __tree_.distance(from: start, to: end).unsafeGet()
  }
}

extension RedBlackTreeDictionary {

  /// Returns the index of the first element whose key is not less than the given key.
  ///
  /// `lowerBound(_:)` returns the first position (`Index`) whose element has a key
  /// greater than or equal to the specified `key`.
  ///
  /// For example, given a key-sorted sequence `[1: "a", 3: "c", 5: "e", 7: "g", 9: "i"]`:
  /// - `lowerBound(0)` returns the position of the first element `(1, "a")` (i.e. `startIndex`).
  /// - `lowerBound(3)` returns the position of the element with key `3`, `(3, "c")`.
  /// - `lowerBound(4)` returns the position of `(5, "e")` (the first key ≥ `4`).
  /// - `lowerBound(10)` returns `endIndex`.
  ///
  /// - Parameter key: The key to search for using binary search.
  /// - Returns: The first `Index` whose element’s key is greater than or equal to `key`.
  /// - Complexity: O(log *n*), where *n* is the number of elements.
  @inlinable
  public func lowerBound(_ key: Key) -> Index {
    ___index(__tree_.lower_bound(key))
  }

  /// Returns the index of the first element whose key is greater than the given key.
  ///
  /// `upperBound(_:)` returns the first position (`Index`) whose element has a key
  /// strictly greater than the specified `key`.
  ///
  /// For example, given a key-sorted sequence `[1: "a", 3: "c", 5: "e", 7: "g", 9: "i"]`:
  /// - `upperBound(3)` returns the position of the element with key `5`, `(5, "e")`
  ///   (the first key greater than `3`).
  /// - `upperBound(5)` returns the position of the element with key `7`, `(7, "g")`.
  /// - `upperBound(9)` returns `endIndex`.
  ///
  /// - Parameter key: The key to search for using binary search.
  /// - Returns: The first `Index` whose element’s key is strictly greater than `key`.
  /// - Complexity: O(log *n*), where *n* is the number of elements.
  @inlinable
  public func upperBound(_ key: Key) -> Index {
    ___index(__tree_.upper_bound(key))
  }
}

extension RedBlackTreeDictionary {

  /// Returns the index of the element with the given key.
  ///
  /// - Parameter key: The key to find.
  /// - Returns: The matching index, or `endIndex` if the dictionary doesn't contain `key`.
  /// - Complexity: O(log `count`)
  @inlinable
  public func find(_ key: Key) -> Index {
    ___index(__tree_.find(key))
  }
}

extension RedBlackTreeDictionary {

  /// Returns the range of indices containing the element with the given key.
  ///
  /// A dictionary contains at most one matching key. If `key` isn't present,
  /// the returned range is empty at the position where it could be inserted.
  ///
  /// - Parameter key: The key whose range to find.
  /// - Returns: A half-open range from `lowerBound(key)` to `upperBound(key)`.
  /// - Complexity: O(log *n*), where *n* is the number of elements.
  @inlinable
  public func equalRange(_ key: Key) -> IndexRange {
    let (lower, upper) = __tree_.__equal_range_unique(key)
    return .init(.init(lowerBound: ___index(lower), upperBound: ___index(upper)))
  }
}

extension RedBlackTreeDictionary {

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
  ) -> Index? {
    __tree_.index_or_nil(i._index, offsetBy: distance, limitedBy: limit._index).map { .init($0) }
  }
}

extension RedBlackTreeDictionary {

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

extension RedBlackTreeDictionary {

  /// Returns whether the given index refers to an accessible element.
  ///
  /// `endIndex` is a valid collection boundary, but it is not an element,
  /// so this method returns `false` for `endIndex`.
  ///
  /// - Parameter index: The index to validate.
  /// - Returns: `true` if `index` identifies an accessible element of this dictionary; otherwise, `false`.
  /// - Complexity: O(1)
  @inlinable
  public func isElement(at index: Index) -> Bool {
    __tree_.__purified_(index).accessible.error == nil
  }

  /// Returns whether the given index is this dictionary's valid end position.
  ///
  /// An invalid or stale index returns `false`.
  ///
  /// - Parameter index: The index to validate.
  /// - Returns: `true` if `index` is this dictionary's `endIndex`; otherwise, `false`.
  /// - Complexity: O(1)
  @inlinable
  public func isEnd(_ index: Index) -> Bool {
    __tree_.__purified_(index).pointer?.___is_end == true
  }
}

extension RedBlackTreeDictionary {

  // CoW分の生木をずっともってしまうと重いので、!USE_LAZY_DETACH専用にする

  /// Returns the index of the given key-value pair's key, inserting the pair if necessary.
  ///
  /// If the key is inserted, `inserted` is `true` and `index` refers to the
  /// newly inserted key-value pair. If the key is already present, the
  /// existing value isn't replaced, `inserted` is `false`, and `index` refers
  /// to the existing key-value pair.
  ///
  /// - Complexity: O(log **n**), where **n** is the number of key-value pairs.
  @inlinable
  @discardableResult
    public mutating func index(inserting newMember: Element) -> (
    inserted: Bool, index: Index
  ) {
    let (__r, __inserted) = __tree_.___insert_unique_if_not_present(
          Base.__payload_(newMember))
    return (__inserted, ___index(__r))
  }
}

extension RedBlackTreeDictionary {

  // index(inserting:)で取得したIndexでもりもり消したい場合に過剰にチェックしなくて済むように追加
  // remove(at:)では世代違いをトラップするので、isValidチェックを2回行うことになるので。
  // ただ、オーバーフローで一周した場合への対策はなにもない

  /// Removes the key-value pair at the given index if the index is still valid.
  ///
  /// - Parameter index: An index that was created for this dictionary.
  /// - Returns: The index that followed `index` before removal, or `nil` if
  ///   `index` doesn't refer to an accessible key-value pair of the dictionary.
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

extension RedBlackTreeDictionary {
  @inlinable
  func ___index(_ p: _NodePtr) -> Index {
    .init(___index(p))
  }

  @inlinable
  func ___index_or_nil(_ p: _NodePtr) -> Index? {
    ___index_or_nil(p).map { .init($0) }
  }
}
