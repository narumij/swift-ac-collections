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

extension _UnsafeIterator {

  public struct _KeyValue<Base, Source>:
    _UnsafeNodePtrType,
    _UnsafeAssosiatedIterator,
    IteratorProtocol,
    Sequence
  where
    Base: ___TreeBase & _PairValueTrait,
    Source: IteratorProtocol,
    Source.Element == UnsafeMutablePointer<_UnsafeNode>
  {
    @usableFromInline
    var _source: Source

    @inlinable
    public init(_source: Source) {
      self._source = _source
    }

    @inlinable
    @inline(__always)
    public mutating func next() -> (key: Base._Key, value: Base._MappedValue)? {
      switch _source.next() {
      case .some(let p):
        Base.__element_ptr(p).pointee
      case .none:
        nil
      }
    }
  }
}

extension _UnsafeIterator._KeyValue: @unchecked Sendable where Base._Key: Sendable, Base._MappedValue: Sendable {}

extension _UnsafeIterator._KeyValue {
  /// - Complexity: O(1)
  @inlinable
  public func keys() -> _UnsafeIterator._Key<Base, Source> {
    .init(_source: _source)
  }

  /// - Complexity: O(1)
  @inlinable
  public func values() -> _UnsafeIterator._MappedValue<Base, Source> {
    .init(_source: _source)
  }
}
