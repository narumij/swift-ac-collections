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

@usableFromInline
package protocol CountProtocol_ptr: ~Copyable, CountUniqueProtocol_ptr, CountMultiProtocol_ptr {}

@usableFromInline
package protocol CountCommonProtocol: ~Copyable, _NodePtrType {}

extension CountCommonProtocol where Self: ~Copyable {

  @usableFromInline
  package typealias size_type = Int

  @usableFromInline
  typealias __node_pointer = _NodePtr

  @usableFromInline
  typealias __iter_pointer = _NodePtr
}

@usableFromInline
package protocol CountUniqueProtocol_ptr: ~Copyable,
  _UnsafeNodePtrType
    & _TreeKey_ThreeWayCompInterface
    & _TreeNode_KeyInterface
    & RootInterface
    & NullPtrInterface
    & CountCommonProtocol
{}

extension CountUniqueProtocol_ptr where Self: ~Copyable {

  @inlinable
  package func __count_unique(_ __k: borrowing _Key) -> size_type {
    var __rt: __node_pointer = __root
    // let __comp = __lazy_synth_three_way_comparator
    while __rt != nullptr {
      let __comp_res = __comp(__k, __get_value(__rt).pointee)
      if __comp_res.__less() {
        __rt = __rt.__left_
      } else if __comp_res.__greater() {
        __rt = __rt.__right_
      } else {
        return 1
      }
    }
    return 0
  }
}

@usableFromInline
package protocol CountMultiProtocol_ptr: ~Copyable,
  _UnsafeNodePtrType
    & _TreeKey_ThreeWayCompInterface
    & _TreeNode_KeyInterface
    & RootInterface
    & NullPtrInterface
    & CountCommonProtocol
    & EndNodeInterface
    & BoundBasicInterface
{}

extension CountMultiProtocol_ptr where Self: ~Copyable {

  @inlinable
  internal func __count_multi(_ __k: borrowing _Key) -> size_type {
    var __result: __iter_pointer = __end_node
    var __rt: __node_pointer = __root
    // let __comp = __lazy_synth_three_way_comparator
    while __rt != nullptr {
      let __comp_res = __comp(__k, __get_value(__rt).pointee)
      if __comp_res.__less() {
        __result = __rt
        __rt = __rt.__left_
      } else if __comp_res.__greater() {
        __rt = __rt.__right_
      } else {
        return try! ___safe_distance(
          __lower_bound_multi(__k, __rt.__left_, __rt),
          __upper_bound_multi(__k, __rt.__right_, __result)
        )
        .get()
      }
    }
    return 0
  }
}
