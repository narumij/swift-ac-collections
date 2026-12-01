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

#if DEBUG
@usableFromInline
protocol _FreshPoolDebug: _UnsafeNodePtrType {
  var freshBucketHead: _BucketPointer? { get set }
  var freshBucketCurrent: _BucketQueue? { get set }
  var freshBucketLast: _BucketPointer? { get set }
  var freshPoolCapacity: Int { get set }
  var freshPoolUsedCount: Int { get set }
  var count: Int { get set }
  var nullptr: _NodePtr { get }
  var freshBucketCount: Int { get set }
  var freshBucketAllocator: _BucketAllocator { get }
  var payloadLayout: _MemoryLayout { get }
}

extension _FreshPoolDebug {

  public typealias _BucketPointer = UnsafeMutablePointer<_Bucket>

  @inlinable
  var freshPoolActualCapacity: Int {
    var count = 0
    var p = freshBucketHead
    while let h = p {
      count += h.pointee.capacity
      p = h.pointee.next
    }
    return count
  }

  @inlinable
  var freshPoolActualCount: Int {
    var count = 0
    var p = freshBucketHead
    while let h = p {
      count += h.pointee.count
      p = h.pointee.next
    }
    return count
  }
}
#endif
