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

public struct _LinkingPair<Key, Value>: _UnsafeNodePtrType {

  @inlinable
  public init(_ key: Key, _ prev: _NodePtr, _ next: _NodePtr, _ value: Value) {
    self.key = key
    self.prev = prev
    self.next = next
    self.value = value
  }

  public var key: Key
  public var prev: _NodePtr
  public var next: _NodePtr
  public var value: Value
}

@_documentation(visibility: internal)
public protocol LinkPairValueTrait: ~Copyable, _BaseNode_KeyProtocol & _KeyValueTrait & _Base_IsMultiInterface & _UnsafeNodePtrType
where _PayloadValue == _LinkingPair<_Key, _MappedValue> {}

extension LinkPairValueTrait where Self: ~Copyable {
  @inlinable
  public static var isMulti: Bool { true }
}

extension LinkPairValueTrait where Self: ~Copyable {

  @inlinable
  public static func __key(_ element: _PayloadValue) -> _Key { element.key }

  @inlinable
  public static func __key(_ __v: UnsafePointer<_PayloadValue>) -> UnsafePointer<_Key> { __v.pointer(to: \.key)! }

  @inlinable
  public static func __mapped_value_(_ element: _PayloadValue) -> _MappedValue {
    element.value
  }

  @inlinable
  public static func ___with_mapped_value<T>(
    _ element: inout _PayloadValue, _ f: (inout _MappedValue) throws -> T
  ) rethrows -> T {
    try f(&element.value)
  }
}

public enum ___LRULinkListBase<_Key: Comparable, _MappedValue>: LinkPairValueTrait
    & IntThreeWayComparator
{}
