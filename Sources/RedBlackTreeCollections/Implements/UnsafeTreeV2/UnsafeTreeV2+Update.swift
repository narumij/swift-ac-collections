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
  mutating func __update_hint_unique_mapped_value(
    _ value: Base._MappedValue,
    forKey key: Base._Key,
    hint: _NodePtr
  ) -> Base._MappedValue? {
    let (__r, __inserted) = __emplace_hint_unique_if_not_present(
      Base.__payload_((key: key, value: value)), hint)
    guard !__inserted else { return nil }

    var __node = __r
    if let previous = ensureUniqueKeepingPrevious() {
      withExtendedLifetime(previous) {
        __node = __simple_retrieve(__r)
      }
    }
    let oldMember = Base.__mapped_value_(__node)
    Base.__mapped_value_ptr(__node).pointee = value
    return oldMember
  }
}
