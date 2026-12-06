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
  internal mutating func ___insert_dictionary_literal<S>(
    _ __source: S,
    transform: (S.Element) -> Base._PayloadValue
  )
  where S: Sequence {

    var it = __source.makeIterator()

    if __root == nullptr, let __element = it.next() {  // Make sure we always have a root node
      ensureCapacity()
      __insert_node_at(
        end, end.__left_ref, __construct_node(transform(__element))
      )
    }

    if __root == nullptr { return }

    var __max_node = __tree_max(__root)

    while let __element = it.next() {
      unsafeEnsureCapacity()
      let __nd = __construct_node(transform(__element))
      if value_comp(__get_value(__max_node).pointee, __get_value(__nd).pointee) {  // __node > __max_node
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__get_value(__nd).pointee)
        precondition(__child.pointee == nullptr, "Duplicate values for key: '\(__get_value(__nd))'")
        __insert_node_at(__parent, __child, __nd)
      }
    }
  }
}
