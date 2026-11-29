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

#if !COMPATIBLE_ATCODER_2025
  extension UnsafeIterator {

    public struct _MappedValue<Base, Source>:
      _UnsafeNodePtrType,
      UnsafeAssosiatedIterator,
      IteratorProtocol,
      Sequence
    where
      Base: ___TreeBase & PairValueTrait,
      Source: IteratorProtocol,
      Source.Element == UnsafeMutablePointer<UnsafeNode>
    {
      public
        var _source: Source

      @inlinable
      public init(source: Source) {
        self._source = source
      }

      @inlinable
      @inline(__always)
      public mutating func next() -> Base._MappedValue? {
        switch _source.next() {
        case .some(let p):
          Base.__mapped_value_ptr(p).pointee
        case .none:
          nil
        }
      }
    }
  }
#endif

extension UnsafeIterator._MappedValue: @unchecked Sendable where Source: Sendable {}
