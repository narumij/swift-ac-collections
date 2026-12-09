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

@inlinable
func growth(from count: Int, to minimum: Int) -> Int {
  
  if count == 0 {
    return Swift.max(minimum, 2)
  }
  
  if count < 9 {
    // 0,  2,  8, 16, 24,  36,  54
    // 0, +2, +6, +8, +8, +12, +18
    // アロケーション発生タイミングを分散することで要素あたりのコストを下げたい
    // つまり、+1が混じらないようにしている
    
    // scale factor 4.0 when small amount
    return Swift.max(minimum, count &<< 2)
  }
  
  // scale factor 1.5
  return Swift.max(minimum, count &+ (count &>> 1))
}

// MARK: -

extension UnsafeTreeV2BufferHeader {

  @inlinable
  internal mutating func grow(_ newCapacity: Int) {
    assert(freshPoolCapacity < newCapacity, "増加要求であること")
    #if !DISABLE_OFFSET_OVERFLOW_GUARD
      pairLayout._preconditionOffsetDoesNotOverflow(forCount: newCapacity)
    #endif
    pushFreshBucket(additionalCapacity: newCapacity &- freshPoolCapacity)
  }

  @inlinable
  internal func _requestCapacity() -> (require: Int, request: Int) {
    let require = count &+ 1
    return (require, growth(from: count, to: require))
  }

  @inlinable
  internal func _requestCapacity(limit: Int) -> (require: Int, request: Int) {
    let require = count &+ 1
    return (min(limit, require), min(limit, growth(from: count, to: require)))
  }
}

extension UnsafeTreeV2BufferHeader {

  @usableFromInline // コールドパス化
  internal mutating func _ensureCapacitySlow() {
    grow(_requestCapacity().request)
  }

  @inlinable
  @inline(__always)
  internal mutating func _ensureCapacity() {
    if freshPoolCapacity == count { // ここはホットパス
      _ensureCapacitySlow() // ここはコールドパス
    }
  }

  // reserveCapacity用

  @usableFromInline  // 呼び出し元の命令キャッシュ圧低下を狙っている
  internal mutating func _ensureCapacitySlow(to minimumCapacity: Int) {
    guard freshPoolCapacity < minimumCapacity else {
      return
    }
    grow(minimumCapacity)
    //    grow(growth(from: freshPoolCapacity, to: minimumCapacity))
  }

  // LRU用

  @usableFromInline  // 呼び出し元の命令キャッシュ圧低下を狙っている
  internal mutating func _ensureCapacitySlow(limit: Int) {
    let cap = _requestCapacity(limit: limit)
    guard freshPoolCapacity < cap.require else {
      return
    }
    grow(cap.request)
  }
}

extension UnsafeTreeV2BufferHeader {

  // 通常経路のmutatingは性能上の理由で維持する。
  // ENABLE_EXPERIMENTAL_TSAN_SAFEを有効にすると、共有元とのTSanアクセス競合を避ける非mutating版に切り替わる。
  #if ENABLE_EXPERIMENTAL_TSAN_SAFE
  @usableFromInline
  internal func _ensureUniqueSlow<Base>(to minimumCapacity: Int) -> UnsafeTreeV2<Base> {
    copy(minimumCapacity: minimumCapacity)
  }

  @usableFromInline
  internal func _ensureUniqueSlow<Base>() -> UnsafeTreeV2<Base> {
    copy(minimumCapacity: _requestCapacity().request)
  }
  #else
  // reserveCapacity用

  @usableFromInline  // 呼び出し元の命令キャッシュ圧低下を狙っている
  internal mutating func _ensureUniqueSlow<Base>(to minimumCapacity: Int) -> UnsafeTreeV2<Base> {
    copy(minimumCapacity: minimumCapacity)
  }

  @usableFromInline  // 呼び出し元の命令キャッシュ圧低下を狙っている
  internal mutating func _ensureUniqueSlow<Base>() -> UnsafeTreeV2<Base> {
    copy(minimumCapacity: _requestCapacity().request)
  }
  #endif
}
