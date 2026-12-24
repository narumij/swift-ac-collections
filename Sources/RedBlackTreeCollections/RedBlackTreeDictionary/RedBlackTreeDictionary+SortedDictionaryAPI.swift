// Copyright (c) 2026 narumij.
// Licensed under the Apache License v2.0.
// SPDX-License-Identifier: Apache-2.0


extension RedBlackTreeDictionary {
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
}

extension RedBlackTreeDictionary {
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

extension RedBlackTreeDictionary {
  /// Creates a dictionary, keeping the last key-value pair for each equivalent key.
  @inlinable
  public init<S: Sequence>(keysWithValues pairs: S) where S.Element == (Key, Value) {
    var tree = _Tree.create()
    tree.___insert_range_unique_replacing_key(pairs, uniquingKeysWith: { $1 }) {
      Base.__payload_($0)
    }
    self.init(__tree_: tree)
  }

  #if false
  // 曖昧エラーになるので、提供しない
  
  /// Creates a dictionary, keeping the last key-value pair for each equivalent key.
  @inlinable
  public init<S: Sequence>(keysWithValues pairs: S) where S.Element == (key: Key, value: Value) {
    var tree = _Tree.create()
    tree.___insert_range_unique_replacing_key(pairs, uniquingKeysWith: { $1 }) {
      Base.__payload_($0)
    }
    self.init(__tree_: tree)
  }
  #endif

  /// Creates a dictionary from strictly ascending, unique keys in linear time.
  /// - Precondition: Each key is strictly greater than its predecessor.
  @inlinable
  public init<S: Sequence>(sortedKeysWithValues pairs: S) where S.Element == (Key, Value) {
    var previous: Key?
    self.init(uniqueKeysWithValues: pairs.lazy.map { pair in
        if let previous { precondition(previous < pair.0, "Keys must be strictly ascending") }
        previous = pair.0
        return pair
    })
  }

  #if false
  // 曖昧エラーになるので、使用停止
  
  // なんか変なコンパイルエラーでるし、(key:,value:)への切り替えはできなさそう
  
  /// Creates a dictionary from strictly ascending, unique keys in linear time.
  /// - Precondition: Each key is strictly greater than its predecessor.
  @inlinable
  public init<S: Sequence>(sortedKeysWithValues pairs: S) where S.Element == (key: Key, value: Value) {
    self.init(sortedKeysWithValues: pairs.lazy.map { ($0.key, $0.value) })
  }
  #endif

  /// Updates a value in place and returns the closure's result.
  /// The default is evaluated only for a missing key. If the closure throws,
  /// a missing key is not inserted; changes to an existing value remain applied.
  @inlinable
  public mutating func modifyValue<R>(
    forKey key: Key,
    default defaultValue: @autoclosure () -> Value,
    _ body: (inout Value) throws -> R
  ) rethrows -> R {
    if index(forKey: key) != nil {
      return try body(&self[key, default: defaultValue()])
    }
    var value = defaultValue()
    let result = try body(&value)
    updateValue(value, forKey: key)
    return result
  }
}
