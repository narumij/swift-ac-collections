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
package protocol TreeAlgorithmBaseInterface: ~Copyable, _NodePtrType {
  @inlinable func __tree_is_left_child(_ __x: _NodePtr) -> Bool
  @inlinable func __tree_sub_invariant(_ __x: _NodePtr) -> UInt
  @inlinable func __tree_invariant(_ __root: _NodePtr) -> Bool
  @inlinable func __tree_min(_ __x: _NodePtr) -> _NodePtr
  @inlinable func __tree_max(_ __x: _NodePtr) -> _NodePtr
  @inlinable func __tree_next(_ __x: _NodePtr) -> _NodePtr
  @inlinable func __tree_next_iter(_ __x: _NodePtr) -> _NodePtr
  @inlinable func __tree_prev_iter(_ __x: _NodePtr) -> _NodePtr
  @inlinable func __tree_leaf(_ __x: _NodePtr) -> _NodePtr
}

@usableFromInline
package protocol TreeAlgorithmRotateInterface: ~Copyable, _NodePtrType {
  @inlinable func __tree_left_rotate(_ __x: _NodePtr)
  @inlinable func __tree_right_rotate(_ __x: _NodePtr)
}

@usableFromInline
protocol TreeAlgorithmInsertBalancingInterface: ~Copyable, _NodePtrType {
  @inlinable func _ptr__tree_balance_after_insert(_ __root: _NodePtr, _ __x: _NodePtr)
}

@usableFromInline
protocol TreeAlgorithmRemoveBalancingInterface: ~Copyable, _NodePtrType {
  @inlinable func _ptr__tree_remove(_ __root: _NodePtr, _ __z: _NodePtr)
}

@usableFromInline
protocol TreeAlgorithmInterface: ~Copyable, TreeAlgorithmInsertBalancingInterface & TreeAlgorithmRemoveBalancingInterface {
}
