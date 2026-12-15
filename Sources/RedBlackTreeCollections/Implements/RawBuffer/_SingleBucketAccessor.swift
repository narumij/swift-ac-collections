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

// CoW直後専用
@frozen
@usableFromInline
struct _SingleBucketAccessor: ~Copyable, _UnsafeNodePtrType {

  @inlinable
  init(startNode: _NodePtr, pairStride: Int) {
    self.startNode = startNode
    self.pairStride = pairStride
  }

  @usableFromInline let startNode: _NodePtr
  @usableFromInline let pairStride: Int

  @inlinable
  subscript(index: Int) -> _NodePtr {
    _read {
      yield
      UnsafeMutableRawPointer(startNode)
        .advanced(by: pairStride &* index)
        .assumingMemoryBound(to: _UnsafeNode.self)
    }
  }
}

extension UnsafeMutablePointer where Pointee == _Bucket {

  @inlinable
  func singleBucketAccessor(pairLayout: _MemoryLayout) -> _SingleBucketAccessor {
    .init(
      startNode: start(
        storage: primaryStorage(), payloadOrPairAlignment: pairLayout.alignment),
      pairStride: pairLayout.stride)
  }
}
