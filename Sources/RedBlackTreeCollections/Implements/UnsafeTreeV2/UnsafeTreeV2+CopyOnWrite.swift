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

extension UnsafeTreeV2 {

  @inlinable
  internal mutating func isUnique() -> Bool {
    _buffer.isUniqueReference()
  }

  @inlinable
  internal mutating func ensureUnique() {
    let isUnique = isUnique()
    guard !isUnique else { return }
    self = copy()
  }

  @inlinable
  internal mutating func ensureUniqueKeepingPrevious() -> UnsafeTreeV2? {
    let isUnique = isUnique()
    guard !isUnique else { return nil }
    let source = self
    self = copy()
    return source
  }
}

extension UnsafeTreeV2 {

  @inlinable
  internal mutating func ensureUniqueAndCapacity(to minimumCapacity: Int) {

    if !isUnique() {
      self = _buffer.withUnsafeMutablePointerToHeader { $0.pointee._ensureUniqueSlow(to: minimumCapacity) }
    } else {
      withMutableHeader { $0._ensureCapacitySlow(to: minimumCapacity) }
    }
  }

  @inlinable
  internal mutating func ensureUniqueAndCapacity() {

    if !isUnique() {
      self = _buffer.withUnsafeMutablePointerToHeader { $0.pointee._ensureUniqueSlow() }
    } else {
      _buffer.withUnsafeMutablePointerToHeader { $0.pointee._ensureCapacity() }
    }
  }

  @inlinable
  internal mutating func ensureUniqueAndCapacityKeepingPrevious() -> UnsafeTreeV2? {

    if !isUnique() {
      let source = self
      self = _buffer.withUnsafeMutablePointerToHeader { $0.pointee._ensureUniqueSlow() }
      return source
    } else {
      _buffer.withUnsafeMutablePointerToHeader { $0.pointee._ensureCapacity() }
      return nil
    }
  }
}

extension UnsafeTreeV2 {

  @inlinable
  internal mutating func ensureCapacity() {

    if isReadOnly {
      self = _buffer.withUnsafeMutablePointerToHeader { $0.pointee._ensureUniqueSlow() }
    } else {
      withMutableHeader { $0._ensureCapacity() }
    }
  }

  @inlinable
  internal mutating func unsafeEnsureCapacity() {
    assert(isReadOnly == false, "変更禁止シングルトンではないこと")
    withMutableHeader { $0._ensureCapacity() }
  }

  @inlinable
  internal mutating func unsafeEnsureCapacity(to minimumCapacity: Int) {
    assert(isReadOnly == false, "変更禁止シングルトンではないこと")
    guard capacity < minimumCapacity else { return }
    withMutableHeader { $0._ensureCapacitySlow(to: growth(from: $0.count, to: minimumCapacity)) }
  }
}

extension UnsafeTreeV2 {

  // LRUキャッシュ用

  @inlinable
  internal mutating func ensureCapacity(limit: Int) {

    // 無条件で更新するとサイズが安定せず、増加してしまう恐れがある
    guard capacity < limit else { return }
    assert(!isReadOnly)
    withMutableHeader { $0._ensureCapacitySlow(limit: limit) }
  }
}

extension UnsafeTreeV2 {

  @inlinable
  mutating func withEnsuredUnique<T>(_ __r: _NodePtr, _ __f: (_NodePtr) -> T) -> T {
    var __r = __r
    if let previous = ensureUniqueKeepingPrevious() {
      withExtendedLifetime(previous) {
        __r = __simple_retrieve(__r)
      }
    }
    return __f(__r)
  }

  @inlinable
  mutating func withEnsuredUnique<T>(_ __r: _NodePtr, _ __f: (inout Self, _NodePtr) -> T) -> T {
    var __r = __r
    if let previous = ensureUniqueKeepingPrevious() {
      withExtendedLifetime(previous) {
        __r = __simple_retrieve(__r)
      }
    }
    return __f(&self, __r)
  }
  
  @inlinable
  mutating func withEnsuredUniqueAndCapacity<T>(_ __r: _NodePtr,_ __c: _NodeRef, _ __f: (inout Self, _NodePtr, _NodeRef) -> T) -> T {
    var __r = __r
    var __c = __c
    if let previous = ensureUniqueAndCapacityKeepingPrevious() {
      withExtendedLifetime(previous) {
        (__r, __c) = __simple_retrieve(__r,__c)
      }
    }
    return __f(&self, __r, __c)
  }

  @inlinable
  mutating func withEnsuredUnique<T>(
    _ __r: _NodeRange,
    _ __f: (inout Self, _NodeRange) throws -> T
  ) rethrows -> T {
    var __r = __r
    if count > 0, let previous = ensureUniqueKeepingPrevious() {
      withExtendedLifetime(previous) {
        __r = __simple_retrieve(__r)
      }
    }
    return try __f(&self, __r)
  }
}
