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

extension UnsafeTreeV2 where Base: PairValueTrait {

  @inlinable
  mutating func __update_hint_unique_mapped_value_if_not_present(
    _ value: Base._MappedValue,
    forKey key: Base._Key,
    hint: _NodePtr
  ) -> Base._MappedValue? {
    let (__r, __inserted) = __emplace_hint_unique_if_not_present(
      Base.__payload_((key: key, value: value)), hint)
    guard !__inserted else { return nil }
    return __replace_mapped_value(__r, value)
  }
}

extension UnsafeTreeV2 {

  @inlinable
  mutating func __update_unique_if_not_present(_ __v: _PayloadValue) -> _PayloadValue? {
    let (__r, __inserted) = ___insert_unique_if_not_present(__v)
    guard !__inserted else { return nil }
    return __replace_payload(__r, __v)
  }

  @inlinable
  mutating func __update_hint_unique_if_not_present(_ __v: _PayloadValue, hint: _NodePtr) -> _PayloadValue? {
    let (__r, __inserted) = __emplace_hint_unique_if_not_present(__v, hint)
    guard !__inserted else { return nil }
    return __replace_payload(__r, __v)
  }
}

extension UnsafeTreeV2 {

  @inlinable
  mutating func __replace_payload(_ __r: _NodePtr, _ __v: _PayloadValue) -> _PayloadValue {
    __replace_(__r) { __node in
      let oldMember = Base.__payload_(__node)
      Base.__payload_ptr(__node).pointee = __v
      return oldMember
    }
  }

  @inlinable
  mutating func __replace_mapped_value(_ __r: _NodePtr, _ value: Base._MappedValue) -> Base._MappedValue
  where Base: PairValueTrait {
    __replace_(__r) { __node in
      let oldMember = Base.__mapped_value_(__node)
      Base.__mapped_value_ptr(__node).pointee = value
      return oldMember
    }
  }

  @inlinable
  mutating func __replace_<T>(_ __r: _NodePtr, _ f: (_NodePtr) -> T) -> T {
    var __node = __r
    if let previous = ensureUniqueKeepingPrevious() {
      withExtendedLifetime(previous) {
        __node = __simple_retrieve(__r)
      }
    }
    return f(__node)
  }

  @inlinable
  mutating func __replace2_<T>(_ __r: _NodePtr, _ f: (inout Self, _NodePtr) -> T) -> T {
    var __node = __r
    if let previous = ensureUniqueKeepingPrevious() {
      withExtendedLifetime(previous) {
        __node = __simple_retrieve(__r)
      }
    }
    return f(&self, __node)
  }
}
