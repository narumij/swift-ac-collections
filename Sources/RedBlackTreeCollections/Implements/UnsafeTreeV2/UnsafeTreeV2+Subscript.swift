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

  // subscript helperなので、__always
  @inlinable
  @inline(__always)
  func _unsafeAddress(_ position: UnsafeIndexV3) -> UnsafePointer<_PayloadValue> {
    return UnsafePointer(_unsafeMutableAddress(position))
  }

  // subscript helperなので、__always
  @inlinable
  @inline(__always)
  func _unsafeMutableAddress(_ position: UnsafeIndexV3) -> UnsafeMutablePointer<_PayloadValue> {
    switch __purified_(position).accessible {
    case .success(let sealed):
      return sealed.pointer.__value_()
    case .failure(let error):
      fatalError(errorMessage(error))
    }
  }
}

extension UnsafeTreeV2 where Base: _ScalarBaseType {

  @inlinable
  @inline(__always)
  func _unsafeAddress(_ position: RedBlackTreeKeyOnlyIndex<Base>) -> UnsafePointer<_PayloadValue> {
    _unsafeAddress(position._index)
  }

  @inlinable
  @inline(__always)
  func _unsafeMutableAddress(_ position: RedBlackTreeKeyOnlyIndex<Base>) -> UnsafeMutablePointer<_PayloadValue> {
    _unsafeMutableAddress(position._index)
  }
}

extension UnsafeTreeV2 where Base: _KeyValueBaseType {

  @inlinable
  @inline(__always)
  func _unsafeAddress(_ position: RedBlackTreeKeyValueIndex<Base>) -> UnsafePointer<_PayloadValue> {
    _unsafeAddress(position._index)
  }

  @inlinable
  @inline(__always)
  func _unsafeMutableAddress(_ position: RedBlackTreeKeyValueIndex<Base>) -> UnsafeMutablePointer<_PayloadValue> {
    _unsafeMutableAddress(position._index)
  }
}
