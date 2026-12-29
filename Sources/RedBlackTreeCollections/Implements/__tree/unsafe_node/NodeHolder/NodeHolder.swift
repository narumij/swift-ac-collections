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

// C++と似た書き味にするためだけに用意したものであって、extractを実現するためのものではない
// ~Escapableにはなってないが、木の外に渡してはならない。
@usableFromInline
@frozen
package struct NodeHolder<Owner: DellocationInterface & ~Copyable>: ~Copyable, _NodeHolder & _UnsafeNodePtrType
where Owner._NodePtr == UnsafeMutablePointer<_UnsafeNode> {
  @usableFromInline
  let __owner: UnsafeMutablePointer<Owner>
  @usableFromInline
  let __node: UnsafeMutablePointer<_UnsafeNode>

  @inlinable
  init(_ __owner: borrowing UnsafeMutablePointer<Owner>, _ __node: UnsafeMutablePointer<_UnsafeNode>) {
    self.__owner = copy __owner
    self.__node = __node
  }

  @inlinable
  deinit {
    __owner.pointee.destroy(__node)
  }

  @inlinable
  package func get() -> UnsafeMutablePointer<_UnsafeNode> {
    __node
  }

  // C++のunique_ptrの模倣であり、Objc的なreleaseとは挙動が異なる
  @inlinable
  package consuming func release() -> UnsafeMutablePointer<_UnsafeNode> {
    let __p = __node
    discard self
    return __p
  }
}
