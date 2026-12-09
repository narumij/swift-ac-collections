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

@frozen
@usableFromInline
package struct _MemoryLayout {

  @inlinable
  internal init<T0: ~Copyable, T1: ~Copyable>(_ t0: T0.Type, _ t1: T1.Type) {
    let alignment = max(MemoryLayout<T0>.alignment, MemoryLayout<T1>.alignment)
    let size = MemoryLayout<T0>.stride &+ MemoryLayout<T1>.stride
    self.stride = (size &+ alignment &- 1) & -alignment
    self.alignment = alignment
  }

  @inlinable
  internal init(stride: Int, alignment: Int) {
    self.stride = stride
    self.alignment = alignment
  }

  @usableFromInline package var stride: Int
  @usableFromInline package var alignment: Int
}

extension _MemoryLayout {

  // 比較方式の見直しができるまで、これが上限値となる
  @inlinable
  var maximumCountByPathBitmap: Int {
    #if USE_PATH_BITMAP_64
    // 64bit環境ながら、2 ^ 32 ノードが上限となる
    (1 << (UInt64.bitWidth >> 1)) - 1
    #else
    // 2 ^ 64 ノードまで使える
    // (1 << (UInt128.bitWidth >> 1)) - 1
    Int.max // 計算出来ないので代替値
    #endif
  }

  @inlinable
  var maximumCountByMemoryLimit: Int {
    #if USE_COMPACT_NODE_METADATA
    // メタデータ制限の場合、CoW可能な上限を限度とする
    Int(_TrackingTag.max)
    #else
    (Int.max &- _allocationOverhead) / stride
    #endif
  }

  @inlinable
  var _allocationOverhead: Int {
    #if ENABLE_EXPERIMENTAL_TSAN_SAFE && USE_HEAD_BUCKET_PAIRING
    let extra = _TieSlot.extraBytes(headAlignment: alignment)
    #else
    let extra = 0
    #endif
    return extra &+ MemoryLayout<_Bucket>.stride
      &+ MemoryLayout<UnsafeMutablePointer<UnsafeNode>>.stride
      &+ MemoryLayout<UnsafeNode>.stride
      &+ (alignment &- 1) &* 2
  }

  // オーバーフローによるメモリ破壊を予防するための限度
  @inlinable
  var maximumCount: Int {
    Swift.min(maximumCountByMemoryLimit, maximumCountByPathBitmap)
  }

  // オーバーフローによるメモリ破壊を予防するための限度のチェック
  @inlinable
  func _preconditionOffsetDoesNotOverflow(forCount count: Int) {
    precondition(count <= maximumCount)
  }
}

extension MemoryLayout where T: ~Copyable {

  @inlinable
  static var _memoryLayout: _MemoryLayout { .init(stride: stride, alignment: alignment) }

  @inlinable
  static var _pairLayout: _MemoryLayout { .init(UnsafeNode.self, T.self) }
}

#if DEBUG
  extension _MemoryLayout {
    internal init<T: ~Copyable>(_ t: T.Type) {
      self = MemoryLayout<T>._memoryLayout
    }
  }
#endif
