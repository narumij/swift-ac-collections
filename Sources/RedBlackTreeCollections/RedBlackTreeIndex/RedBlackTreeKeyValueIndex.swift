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

public struct RedBlackTreeKeyValueIndex<Key,Value> {
  @usableFromInline
  internal var _index: UnsafeIndexV3
  
  @inlinable
  @inline(__always)
  internal init(_ _index: UnsafeIndexV3) {
    self._index = _index
  }
}

extension RedBlackTreeKeyValueIndex: Equatable { }
extension RedBlackTreeKeyValueIndex: @unchecked Sendable where Key: Sendable, Value: Sendable { }
