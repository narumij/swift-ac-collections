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

import Builtin

@usableFromInline
protocol AllocationNodeHolderInterface: ~Copyable, _PayloadValueType & _NodeHolderType {
  // ノードを構築する
  @inlinable
  mutating func __construct_node(_ k: _PayloadValue) -> __node_holder
}

@usableFromInline
package protocol TreeNodeHolderProtocol_ptr: ~Copyable, _UnsafeNodeHolderType & NodeHolderInterface
    & DellocationInterface
{}

extension TreeNodeHolderProtocol_ptr where Self: ~Copyable {

  @inlinable
  package mutating func __node_holder_(_ __p: _NodePtr) -> __node_holder {
    NodeHolder<Self>(UnsafeMutablePointer(Builtin.addressof(&self)), __p)
  }
}

@usableFromInline
protocol TreeNodeHolderAllocationProtocol_ptr: ~Copyable, AllocationNodeHolderInterface & AllocationInterface
    & NodeHolderInterface
{}

extension TreeNodeHolderAllocationProtocol_ptr where Self: ~Copyable {

  @inlinable
  mutating func __construct_node(_ k: _PayloadValue) -> __node_holder {
    __node_holder_(__construct_node(k))
  }
}
