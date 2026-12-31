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

// ポインタベースの木の基本型定義
public protocol _UnsafeNodePtrType: ~Copyable, _NodePtrType
where
  _NodePtr == UnsafeMutablePointer<_UnsafeNode>,
  _NodeRef == UnsafeMutablePointer<UnsafeMutablePointer<_UnsafeNode>>
{}

@usableFromInline
package protocol _UnsafeNodeHolderType: ~Copyable & DellocationInterface & _NodeHolderType
where
  _NodePtr == UnsafeMutablePointer<_UnsafeNode>,
  __node_holder == NodeHolder<Self>
{}

// MARK: -
// 以下はヘルパー類

extension _KeyType where Self: ~Copyable,  Self: _UnsafeNodePtrType {
  public typealias _KeyPtr = UnsafePointer<_Key>
  public typealias _MutableKeyPtr = UnsafeMutablePointer<_Key>
}

extension _PayloadValueType where Self: ~Copyable, Self: _UnsafeNodePtrType {
  public typealias _PayloadPtr = UnsafePointer<_PayloadValue>
  public typealias _MutablePayloadPtr = UnsafeMutablePointer<_PayloadValue>
}

extension _MappedValueType where Self: ~Copyable, Self: _UnsafeNodePtrType {
  public typealias _MutableMappedValuePtr = UnsafeMutablePointer<_MappedValue>
  public typealias _MappedValuePtr = UnsafePointer<_MappedValue>
}

extension _ElementType where Self: ~Copyable, Self: _UnsafeNodePtrType {
  public typealias _MutableElementValuePtr = UnsafeMutablePointer<Element>
  public typealias _ElementValuePtr = UnsafePointer<Element>
}

extension _UnsafeNodePtrType where Self: ~Copyable, Self: _PayloadValueType {
  
  // ペイロードのポインタ
  //
  // ```
  // ...|Node|Payload|Node...
  //    |    ^--__payload_
  //    ^-- UnsafeMutablePointer<_UnsafeNode>
  // ```
  @inlinable
  static func __payload_ptr(_ p: _NodePtr) -> _MutablePayloadPtr {
    p.__value_()
  }
  @inlinable
  static func __payload_ptr(_ p: _NodeRef) -> _MutablePayloadPtr {
    p.pointee.__value_()
  }
  
  @inlinable
  @inline(__always)
  static func __payload_(_ p: _NodePtr) -> _PayloadValue {
    p.__value_().pointee
  }
  
  @inlinable
  @inline(__always)
  static func __payload_(_ p: _NodeRef) -> _PayloadValue {
    p.pointee.__value_().pointee
  }
}

extension _UnsafeNodePtrType where Self: ~Copyable, Self: _ScalarBaseType {

  // `_PayloadValue`と`_Key`が一致する場合に、 ペイロードをキーとみなしたポインタ
  //
  // ```
  // ...|Node|Key|Node...
  //    |    ^--__key_ptr
  //    ^-- UnsafeMutablePointer<_UnsafeNode>
  // ```
  @inlinable
  static func __key_ptr(_ p: _NodePtr) -> _MutableKeyPtr {
    __payload_ptr(p)
  }
  @inlinable
  static func __key_ptr(_ p: _NodeRef) -> _MutableKeyPtr {
    __payload_ptr(p)
  }

  @inlinable
  static func __key_(_ p: _NodePtr) -> _Key {
    __key_ptr(p).pointee
  }
  @inlinable
  static func __key_(_ p: _NodeRef) -> _Key {
    __key_ptr(p).pointee
  }
}

extension _UnsafeNodePtrType where Self: ~Copyable, Self: _PairBaseType {
  
  // `_PayloadValue`が`Pair`の場合のキーへのポインタ
  //
  // ```
  // ...|Node|Key|MappedValue|Node...
  //    |    ^--__key_ptr
  //    ^-- UnsafeMutablePointer<_UnsafeNode>
  // ```
  @inlinable
  static func __key_ptr(_ p: _NodePtr) -> _MutableKeyPtr {
    __payload_ptr(p).pointer(to: \.tuple.key)!
  }
  @inlinable
  static func __key_ptr(_ p: _NodeRef) -> _MutableKeyPtr {
    __payload_ptr(p.pointee).pointer(to: \.tuple.key)!
  }
  
  @inlinable
  static func __key_(_ p: _NodePtr) -> _Key {
    __payload_(p).tuple.key
  }
  @inlinable
  static func __key_(_ p: _NodeRef) -> _Key {
    __payload_(p).tuple.key
  }
  
  // `_PayloadValue`が`Pair`の場合のバリューへのポインタ
  //
  // ```
  // ...|Node|Key|MappedValue|Node...
  //    |        ^--__mapped_value_ptr
  //    ^-- UnsafeMutablePointer<_UnsafeNode>
  // ```
  @inlinable
  static func __mapped_value_ptr(_ p: _NodePtr) -> _MutableMappedValuePtr {
    __payload_ptr(p).pointer(to: \.tuple.value)!
  }
  @inlinable
  static func __mapped_value_ptr(_ p: _NodeRef) -> _MutableMappedValuePtr {
    __payload_ptr(p.pointee).pointer(to: \.tuple.value)!
  }
  
  @inlinable
  static func __mapped_value_ptr(_ p: _PayloadPtr) -> _MappedValuePtr {
    p.pointer(to: \.tuple.value)!
  }

  @inlinable
  static func __mapped_value_ptr(_ p: _MutablePayloadPtr) -> _MutableMappedValuePtr {
    p.pointer(to: \.tuple.value)!
  }

  @inlinable
  static func __mapped_value_(_ p: _NodePtr) -> _MappedValue {
    __payload_(p).tuple.value
  }
  @inlinable
  static func __mapped_value_(_ p: _NodeRef) -> _MappedValue {
    __payload_(p).tuple.value
  }
}

extension _UnsafeNodePtrType where Self: ~Copyable, Self: _PairBaseType & _KeyValueElementType {
  
  @inlinable
  static func __element_ptr(_ p: _NodePtr) -> _MutableElementValuePtr {
    __payload_ptr(p).pointer(to: \.tuple)!
  }
  
  @inlinable
  public static func __element_ptr(_ __value: _PayloadPtr) -> _ElementValuePtr {
    __value.pointer(to: \.tuple)!
  }

  @inlinable
  @inline(__always)
  static func __element_(_ p: _NodePtr) -> Element {
    __payload_(p).tuple
  }
}
