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

// DictionaryやMultiMapの内部保持に用いるデータ型
//
// Swift6.2でタプルの速度低下がみられたので、構造体を採用している
//
@frozen
@_documentation(visibility: internal)
public struct _RedBlackTreePair<Key, Value> {

  public typealias Element = (key: Key, value: Value)

  @inlinable
  package init(tuple: Element) {
    self.tuple = tuple
  }

  // elementにリネームしたい衝動がある
  public var tuple: Element
}

extension _RedBlackTreePair {}

extension _RedBlackTreePair: Sendable where Key: Sendable, Value: Sendable {}

extension _RedBlackTreePair: Hashable where Key: Hashable, Value: Hashable {
  public func hash(into hasher: inout Hasher) {
    hasher.combine(tuple.key)
    hasher.combine(tuple.value)
  }
}

extension _RedBlackTreePair: Equatable where Key: Equatable, Value: Equatable {
  @inlinable
  public static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.tuple.key == rhs.tuple.key
      && lhs.tuple.value == rhs.tuple.value
  }

  @inlinable
  public static func != (lhs: Self, rhs: Self) -> Bool {
    !(lhs == rhs)
  }
}

extension _RedBlackTreePair: Comparable where Key: Comparable, Value: Comparable {
  @inlinable
  public static func < (lhs: Self, rhs: Self) -> Bool {
    lhs.tuple < rhs.tuple
  }
}

extension _RedBlackTreePair: Encodable where Key: Encodable, Value: Encodable {

  @inlinable
  public func encode(to encoder: Encoder) throws {
    var container = encoder.unkeyedContainer()
    try container.encode(tuple.key)
    try container.encode(tuple.value)
  }
}

extension _RedBlackTreePair: Decodable where Key: Decodable, Value: Decodable {
  @inlinable
  public init(from decoder: Decoder) throws {
    var container = try decoder.unkeyedContainer()
    let key = try container.decode(Key.self)
    let value = try container.decode(Value.self)
    guard container.isAtEnd else {
      throw DecodingError.dataCorrupted(
        DecodingError.Context(
          codingPath: container.codingPath,
          debugDescription: "Unkeyed container has extra elements after key-value pair"))
    }
    self.init(tuple: (key: key, value: value))
  }
}
