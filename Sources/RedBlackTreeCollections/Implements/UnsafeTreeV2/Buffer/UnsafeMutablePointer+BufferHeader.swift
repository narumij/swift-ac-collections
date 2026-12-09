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

import Synchronization

#if ENABLE_EXPERIMENTAL_TSAN_SAFE

extension UnsafeMutablePointer where Pointee == UnsafeTreeV2BufferHeader {
  
  @inlinable
  func index(_ p: UnsafeMutablePointer<UnsafeNode>) -> _LazyTiedPtrV2 {
    assert(p != .nullptr)
    let slot = pointee.tieSlot!
    return .unchecked(p, end_ptr: pointee.end_ptr, lazyDetach: slot.getTie())
  }
  
  @inlinable
  func index_or_nil(_ p: UnsafeMutablePointer<UnsafeNode>) -> _LazyTiedPtrV2? {
    p.___has_payload_content ? .some(index(p)) : .none
  }
}

// バッファの要素領域に置く。初回の公開後は、バッファを単独所有するまで tie を変更しない。
@usableFromInline
struct _TieSlot: ~Copyable {
  @usableFromInline let lock = Mutex<Void>(())
  @usableFromInline let ready = Atomic<Bool>(false)
  @usableFromInline var tie: _LazyTie?

  @usableFromInline
  init() {}

  // 先頭バケットの整列用に確保済みの余白を共用する。
  @inlinable
  static func extraBytes(headAlignment: Int = 1) -> Int {
    MemoryLayout<Self>.stride + max(0, MemoryLayout<Self>.alignment - headAlignment)
  }
}

extension UnsafeMutablePointer where Pointee == _TieSlot {

  @inlinable
  func getTie() -> _LazyTie {
    if !pointee.ready.load(ordering: .acquiring) {
      createTie()
    }
    return pointee.tie!
  }

  @usableFromInline
  @inline(never)
  func createTie() {
    pointee.lock.withLock { _ in
      if !pointee.ready.load(ordering: .relaxed) {
        pointee.tie = .create()
        pointee.ready.store(true, ordering: .releasing)
      }
    }
  }
}
#endif
