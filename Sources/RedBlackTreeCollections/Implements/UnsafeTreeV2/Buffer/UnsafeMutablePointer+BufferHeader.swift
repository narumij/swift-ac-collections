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

extension UnsafeMutablePointer where Pointee == UnsafeTreeV2BufferHeader {
  
  @inlinable
  func index(_ p: UnsafeMutablePointer<UnsafeNode>) -> _LazyTieWrappedPtrV3 {
    .success(index(p))
  }

  @inlinable
  func index(_ p: UnsafeMutablePointer<UnsafeNode>) -> _LazyTiedPtrV3 {
    assert(p != .nullptr)
    return .unchecked(p, end_ptr: pointee.end_ptr)
  }
  
  @inlinable
  func index_or_nil(_ p: UnsafeMutablePointer<UnsafeNode>) -> _LazyTiedPtrV3? {
    p.___has_payload_content ? .some(index(p)) : .none
  }
}

#if !ENABLE_UNSAFE_LAZY_DETACH

extension UnsafeMutablePointer where Pointee == UnsafeTreeV2BufferHeader {
  
  @inlinable
  func index(_ p: UnsafeMutablePointer<UnsafeNode>) -> _LazyTieWrappedPtrV2 {
    .success(index(p))
  }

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

  // どちらの ensureReady も初回公開だけを対象とする。既存の参照を解放し得る世代交代や破棄は含めない。
  #if false  // 9.3 節の最適化が崩れたら true にして従来版に戻す。
  @inlinable
  func getTie() -> _LazyTie {
    ensureReady()
    return pointee.tie!
  }

  @usableFromInline
  @inline(never)
  @_effects(releasenone)
  func ensureReady() {
    if !pointee.ready.load(ordering: .acquiring) {
      createTie()
    }
  }
  #else
  @inlinable
  func getTie() -> _LazyTie {
    // 再帰は生成後の再確認 1 回に限る。Swift 6.4.2 では SIL の ARC 最適化後に LLVM が展開する（lazyDetach.md §9.3）。
    @_effects(releasenone)
    func ensureReady(_ canCreate: Bool = true) {
      if !pointee.ready.load(ordering: .acquiring) {
        precondition(canCreate)
        createTie()
        ensureReady(false)
      }
    }

    ensureReady()
    return pointee.tie!
  }
  #endif

  @usableFromInline
  @inline(never)
  func createTie() {
    pointee.lock.withLock { _ in
      if !pointee.ready.load(ordering: .relaxed) {
        precondition(pointee.tie == nil)
        pointee.tie = .create()
        pointee.ready.store(true, ordering: .releasing)
      }
    }
  }
}
#endif

#if ENABLE_UNSAFE_LAZY_DETACH
@usableFromInline
let _lazyDetachLock = Mutex<Void>(())

extension UnsafeMutablePointer where Pointee == UnsafeTreeV2BufferHeader {

  @inlinable
  var lazyDetach: _LazyTie {
    if pointee._lazyDetach == nil {
      _createLazyDetachLocked()
    }
    return pointee._lazyDetach!
  }

  @usableFromInline
  @inline(never)
  func _createLazyDetachLocked() {
    _lazyDetachLock.withLock { _ in
      if pointee._lazyDetach == nil {
        let t = _LazyTie.create()
        atomicMemoryFence(ordering: .releasing)
        pointee._lazyDetach = t
      }
    }
  }

  @inlinable
  func index(_ p: UnsafeMutablePointer<UnsafeNode>) -> _LazyTieWrappedPtrV2 {
    assert(p != .nullptr)
    return .unchecked(p, end_ptr: pointee.end_ptr, lazyDetach: lazyDetach)
  }

  @inlinable
  func index(_ p: UnsafeMutablePointer<UnsafeNode>) -> _LazyTiedPtrV2 {
    assert(p != .nullptr)
    return .unchecked(p, end_ptr: pointee.end_ptr, lazyDetach: lazyDetach)
  }

  @inlinable
  func index_or_nil(_ p: UnsafeMutablePointer<UnsafeNode>) -> _LazyTiedPtrV2? {
    assert(p != .nullptr)
    return p.___has_payload_content ? .some(index(p)) : .none
  }
}
#endif
