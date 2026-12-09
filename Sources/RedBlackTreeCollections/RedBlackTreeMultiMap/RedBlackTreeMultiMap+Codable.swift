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

// MARK: - Codable

extension RedBlackTreeMultiMap: Encodable where Key: Encodable, Value: Encodable {

  /// Encodes the elements of this multimap into the given encoder in an unkeyed
  /// container.
  ///
  /// Every key-value pair is encoded in sorted key order, including pairs with
  /// equivalent keys.
  ///
  /// This function throws an error if any values are invalid for the given
  /// encoder's format.
  ///
  /// - Parameter encoder: The encoder to write data to.
  @inlinable
  public func encode(to encoder: Encoder) throws {
    var container = encoder.unkeyedContainer()
    for element in __tree_.unsafeValues(__tree_.__begin_node_, __tree_.__end_node) {
      try container.encode(element)
    }
  }
}

extension RedBlackTreeMultiMap: Decodable where Key: Decodable, Value: Decodable {

  /// Creates a new multimap by decoding from the given decoder.
  ///
  /// Each entry is an unkeyed container containing exactly two elements: a key
  /// followed by its value. Extra elements in a pair cause
  /// `DecodingError.dataCorrupted` to be thrown.
  /// Entries may appear in any key order. Every decoded pair is retained,
  /// including pairs with equivalent keys.
  ///
  /// This initializer throws an error if reading from the decoder fails, or
  /// if the data read is corrupted or otherwise invalid.
  ///
  /// - Parameter decoder: The decoder to read data from.
  @inlinable
  public init(from decoder: Decoder) throws {
    self.init(__tree_: try .createMulti(from: decoder))
  }
}
