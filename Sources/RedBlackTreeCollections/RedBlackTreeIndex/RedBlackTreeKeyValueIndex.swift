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

public struct RedBlackTreeKeyValueIndex<Base: _KeyValueBaseType> {
  
  public typealias Key = Base._Key
  public typealias Value = Base._MappedValue

  @usableFromInline
  package let _index: UnsafeIndexV3
  
  @inlinable
  @inline(__always)
  internal init(_ _index: UnsafeIndexV3) {
    self._index = _index
  }
}

extension RedBlackTreeKeyValueIndex: Equatable {
  
  @inlinable
  public static func == (lhs: Self, rhs: Self) -> Bool {
    lhs._index == rhs._index
  }
}

extension RedBlackTreeKeyValueIndex: Hashable { }
#if !ENABLE_UNSAFE_LAZY_DETACH
extension RedBlackTreeKeyValueIndex: @unchecked Sendable where Key: Sendable, Value: Sendable { }
#endif

extension RedBlackTreeKeyValueIndex: CustomStringConvertible {
  
  public var description: String {
    _index.safeDescription
  }
}

extension RedBlackTreeKeyValueIndex: CustomDebugStringConvertible {
  public var debugDescription: String { description }
}
