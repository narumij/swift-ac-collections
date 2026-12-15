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
package protocol _BaseNode_NodeCompareProtocol: ~Copyable,
  _BaseNode_PtrCompInterface
    & _BaseNode_PtrRangeCompInterface
    & _Base_MultiplicityHelperInterface
{}

extension _BaseNode_NodeCompareProtocol {

  @inlinable
  public static func ___ptr_comp(_ l: _NodePtr, _ r: _NodePtr) -> Bool {
    _MultiplicityHelper.___ptr_comp(l, r)
  }

  @inlinable
  public static func ___ptr_range_comp(_ __f: _NodePtr, _ __p: _NodePtr, _ __l: _NodePtr) -> Bool {
    _MultiplicityHelper.___ptr_range_comp(__f, __p, __l)
  }
}

// MARK: -

@usableFromInline
package struct __UniqueHelper<Base: ~Copyable>: MultiplicityHelper, _UnsafeNodePtrType
where Base: _UnsafeNodePtrType & _BaseNode_KeyInterface, Base._Key: Comparable {

  @inlinable
  static func ___ptr_comp_unique(_ l: _NodePtr, _ r: _NodePtr) -> Bool {
    return Base.__get_value(l).pointee < Base.__get_value(r).pointee
  }

  @inlinable
  public static func ___ptr_comp(_ l: _NodePtr, _ r: _NodePtr) -> Bool {
    _TREE_ASSERT_INTERNAL(l.___is_end || !l.__parent_.___is_null)
    _TREE_ASSERT_INTERNAL(r.___is_end || !r.__parent_.___is_null)

    guard
      l != r,
      !r.___is_end,
      !l.___is_end
    else {
      return !l.___is_end && r.___is_end
    }

    return ___ptr_comp_unique(l, r)
  }

  // ptrのrange判定
  @inlinable
  public static func ___ptr_range_comp(_ __f: _NodePtr, _ __p: _NodePtr, _ __l: _NodePtr) -> Bool {

    _TREE_ASSERT_INTERNAL(!__f.___is_null)
    _TREE_ASSERT_INTERNAL(!__p.___is_null)
    _TREE_ASSERT_INTERNAL(!__l.___is_null)
    _TREE_ASSERT_INTERNAL(__l.___is_end || __f.___has_payload_content)
    _TREE_ASSERT_INTERNAL(__l.___is_end || __p.___has_payload_content)
    _TREE_ASSERT_INTERNAL(__l.___is_end || __l.___has_payload_content)

    guard !__f.___is_end else {
      // end <= end <= endは有効
      return __p.___is_end && __l.___is_end
    }

    guard !__l.___is_end else {

      // __f <= __p
      return !___ptr_comp(__p, __f)
    }

    // __f <= __p && __p <= __l
    return !___ptr_comp_unique(__p, __f) && !___ptr_comp_unique(__l, __p)
  }
}

@usableFromInline
package struct __MultiHelper<Base: ~Copyable>: MultiplicityHelper, _UnsafeNodePtrType
where Base: _UnsafeNodePtrType & _BaseNode_KeyInterface, Base._Key: Comparable {

  @inlinable
  static func ___ptr_comp_unique(_ l: _NodePtr, _ r: _NodePtr) -> Bool {
    return Base.__get_value(l).pointee < Base.__get_value(r).pointee
  }

  @inlinable
  public static func ___ptr_comp(_ l: _NodePtr, _ r: _NodePtr) -> Bool {
    _TREE_ASSERT_INTERNAL(l.___is_end || !l.__parent_.___is_null)
    _TREE_ASSERT_INTERNAL(r.___is_end || !r.__parent_.___is_null)

    guard
      l != r,
      !r.___is_end,
      !l.___is_end
    else {
      return !l.___is_end && r.___is_end
    }

    #if true
      // ポインタ化によりこちらのほうが速くなった
      return ___ptr_comp_unique(l, r) || (!___ptr_comp_unique(r, l) && ___ptr_comp_multi(l, r))
    #else
      return ___ptr_comp_unique(l, r) || (!___ptr_comp_unique(r, l) && ___ptr_comp_path_bitmap(l, r))
    #endif
  }

  // ptrのrange判定
  @inlinable
  public static func ___ptr_range_comp(_ __f: _NodePtr, _ __p: _NodePtr, _ __l: _NodePtr) -> Bool {

    _TREE_ASSERT_INTERNAL(!__f.___is_null)
    _TREE_ASSERT_INTERNAL(!__p.___is_null)
    _TREE_ASSERT_INTERNAL(!__l.___is_null)
    
    _TREE_ASSERT_INTERNAL(__f.___is_end || __f.___has_payload_content)
    _TREE_ASSERT_INTERNAL(__p.___is_end || __p.___has_payload_content)
    _TREE_ASSERT_INTERNAL(__l.___is_end || __l.___has_payload_content)

    guard !__f.___is_end else {
      // end <= end <= endは有効
      return __p.___is_end && __l.___is_end
    }

    guard !__l.___is_end else {

      // __f <= __p
      return !___ptr_comp(__p, __f)
    }
    
    #if USE_PATH_BITMAP_64
    let (f, p, l) = (
      __f.___ptr_path_bitmap_64(),
      __p.___ptr_path_bitmap_64(),
      __l.___ptr_path_bitmap_64()
    )

    return f <= p && p <= l
    #else
      let (f, p, l) = (
        __f.___ptr_path_bitmap_128(),
        __p.___ptr_path_bitmap_128(),
        __l.___ptr_path_bitmap_128()
      )

      return f <= p && p <= l
    #endif
  }
}
