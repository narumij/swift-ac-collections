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

// MARK: - _TreeNode_KeyProtocol

extension UnsafeTreeV2: _TreeNode_KeyProtocol {}

// MARK: - BeginNodeInterface

extension UnsafeTreeV2 {

  @inlinable
  package var __begin_node_: _NodePtr {

    @inline(__always)
    @_transparent
    unsafeAddress {
      UnsafePointer(_buffer.withUnsafeMutablePointerToHeader { $0.pointee.begin_ptr })
    }

    @inline(__always)
    @_transparent
    nonmutating unsafeMutableAddress {
      _buffer.withUnsafeMutablePointerToHeader { $0.pointee.begin_ptr }
    }
  }
}

// MARK: - EndNodeInterface

extension UnsafeTreeV2 {

  @inlinable
  package var __end_node: _NodePtr {
    _buffer.header.end_ptr // 計算プロパティなのでこの書き方が一番素直
  }
}

// MARK: - RootInterface

extension UnsafeTreeV2 {

  @inlinable
  package var __root: _NodePtr {
    @inline(__always)
    unsafeAddress { UnsafePointer(__root_ptr()) }
  }

  // MARK: - RootPtrInterface

  @inlinable
  package func __root_ptr() -> _NodeRef {
    _buffer.withUnsafeMutablePointerToHeader { $0.pointee.root_ptr }
  }
}

// MARK: - SizeInterface

extension UnsafeTreeV2 {

  @inlinable
  package var __size_: Int {
    get {
      _buffer.withUnsafeMutablePointerToHeader { $0.pointee.count }
    }
    nonmutating set {
      /* NOP */
    }
  }
}

// MARK: - AllocationInterface / DellocationInterface

extension UnsafeTreeV2 {

  @inlinable
  package mutating func __construct_node(_ k: _PayloadValue) -> _NodePtr {
    let __node = withMutableHeader {
      $0.__construct_raw_node()
    }
    __node.__value_().initialize(to: k)
    #if _TREE_ALLOCATION_COUNTER
    payloadInitializedCount += 1
    #endif
    return __node
  }

  @inlinable
  package mutating func destroy(_ p: _NodePtr) {
    withMutableHeader {
      $0.___pushRecycle(p)
    }
  }
}

extension UnsafeTreeV2: _PayloadValueBridge_Key & _ValueCompBridge {}

extension UnsafeTreeV2: BoundBothInterface {

  @inlinable
  public var isMulti: Bool {
    Base.isMulti
  }
}

extension UnsafeTreeV2: IntThreeWayComparator {}

extension UnsafeTreeV2: FindProtocol_ptr {}
extension UnsafeTreeV2: FindEqualInterface, FindEqualProtocol_ptr {

  @inlinable
  package func __comp(_ __lhs: Base._Key, _ __rhs: Base._Key) -> __compare_result {
    __lazy_synth_three_way_comparator(__lhs, __rhs)
  }
}
extension UnsafeTreeV2: FindLeafProtocol_ptr {}
extension UnsafeTreeV2: InsertNodeAtInterface, InsertNodeAtProtocol_ptr {}
extension UnsafeTreeV2: InsertUniqueInterface, InsertUniqueProtocol_ptr {}
extension UnsafeTreeV2: InsertMultiProtocol {}
extension UnsafeTreeV2: BoundBothProtocol, BoundAlgorithmProtocol_ptr {}
extension UnsafeTreeV2: EqualProtocol_ptr {}
extension UnsafeTreeV2: RemoveNodePointerInterface, RemoveNodePointerProtocol_ptr {}
extension UnsafeTreeV2: EraseProtocol {}
extension UnsafeTreeV2: EraseUniqueProtocol {}
extension UnsafeTreeV2: EraseMultiProtocol {}
extension UnsafeTreeV2: CountProtocol_ptr {}
extension UnsafeTreeV2: InsertLastProtocol_ptr {}
extension UnsafeTreeV2: TreeAlgorithmBaseProtocol_ptr {}
extension UnsafeTreeV2: TreeAlgorithmRotateProtocol_ptr {}

extension UnsafeTreeV2: FindHintEqualProtocol_ptr {}
extension UnsafeTreeV2: EmplaceHintUniqueProtocol_ptr {}

extension UnsafeTreeV2: FindHintLeafProtocol_ptr {}
extension UnsafeTreeV2: EmplaceHintMultiProtocol_ptr {}

extension UnsafeTreeV2: TreeNodeHolderProtocol_ptr {}
extension UnsafeTreeV2: TreeNodeHolderAllocationProtocol_ptr {}

extension UnsafeTreeV2 {

  #if false
    // 資料的に残してある
    @inlinable
    internal func ___min() -> _PayloadValue? {
      __root == nullptr ? nil : Base.__payload_(__tree_min(__root))
    }
  #endif

  @inlinable
  internal func ___max() -> _PayloadValue? {
    __root == nullptr ? nil : Base.__payload_(__tree_max(__root))
  }

  @inlinable
  internal func ___max() -> _NodePtr? {
    __root == nullptr ? nil : __tree_max(__root)
  }
}

extension UnsafeTreeV2: FindFirstProtocol_ptr {}
extension UnsafeTreeV2: TreeAdvanceProtocol_ptr {}
