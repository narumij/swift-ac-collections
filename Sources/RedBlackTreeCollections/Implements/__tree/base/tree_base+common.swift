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

public protocol _BaseNode_PayloadValueProtocol:
  ~Copyable, _UnsafeNodePtrType & _PayloadValueType & _BaseNode_PayloadValueInterface
where _NodePtr == UnsafeMutablePointer<_UnsafeNode> {}

extension _BaseNode_PayloadValueProtocol where Self: ~Copyable {

  @inlinable
  public static func __value_(_ p: _NodePtr) -> UnsafePointer<_PayloadValue> {
    UnsafeRawPointer(p.advanced(by: 1))
      .assumingMemoryBound(to: _PayloadValue.self)
  }
}

public protocol _BaseNode_KeyProtocol:
  ~Copyable,
  _BaseNode_KeyInterface
    & _BasePayloadValue_KeyInterface
    & _BaseNode_PayloadValueInterface
{}

extension _BaseNode_KeyProtocol where Self: ~Copyable {

  // `__key(_:)`が定義されてる場合に`__get_value(_:)`を定義する
  @inlinable
  public static func __get_value(_ p: _NodePtr) -> UnsafePointer<_Key> {
    __key(__value_(p))
  }
}

public protocol _BaseComparableKey_LessThanProtocol: ~Copyable, _BaseKey_LessThanInterface
where _Key: Comparable {}

extension _BaseComparableKey_LessThanProtocol where Self: ~Copyable {
  // Comparableプロトコルの場合の標準実装
  @inlinable
  public static func value_comp(_ a: _Key, _ b: _Key) -> Bool {
    a < b
  }
}
