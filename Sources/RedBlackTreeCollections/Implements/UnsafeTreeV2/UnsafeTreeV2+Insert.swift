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
  mutating func ___insert_unique_if_not_present(
    _ __k: _PayloadValue
  ) -> (__r: _NodePtr, __inserted: Bool) {
    
    let (__parent, __child) = __find_equal(__key(__k))
    
    if __child.pointee != nullptr { return (__child.pointee, false) }

    // これが問題で全体をupdate内には移せない
    return withEnsuredUniqueAndCapacity(__parent, __child)
    { __tree, __parent, __child in
      
      let __h = __tree.__construct_node(__k)
      __tree.__insert_node_at(__parent, __child, __h)
      return (__h, true)
    }
  }

  @inlinable
  mutating func __emplace_hint_unique_if_not_present(
    _ __k: _PayloadValue,_ __p: _NodePtr
  ) -> (__r: _NodePtr, __inserted: Bool) {
    
    var __dummy = nullptr

    let (__parent, __child) = __find_equal(__p, &__dummy, __key(__k))

    if __child.pointee != nullptr {
      return (__child.pointee, false)
    }

    return withEnsuredUniqueAndCapacity(__parent, __child)
    { __tree, __parent, __child in
      
      let __h = __tree.__construct_node(__k)
      __tree.__insert_node_at(__parent, __child, __h)
      return (__h, true)
    }
  }
}
