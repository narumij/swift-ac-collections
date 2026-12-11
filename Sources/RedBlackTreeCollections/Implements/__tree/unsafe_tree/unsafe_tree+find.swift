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
protocol FindLeafProtocol_ptr: ~Copyable,
  _UnsafeNodePtrType
    & _TreeNode_KeyInterface
    & _TreeKey_CompInterface
    & FindLeafInterface
    & RootInterface
    & RootPtrInterface
    & EndNodeInterface
    & NullPtrInterface
{}

extension FindLeafProtocol_ptr where Self: ~Copyable {

  @inlinable
  internal func
    __find_leaf_low(_ __parent: inout _NodePtr, _ __v: _Key) -> _NodeRef
  {
    var __nd: _NodePtr = __root
    if __nd != nullptr {
      while true {
        if value_comp(__get_value(__nd).pointee, __v) {
          if __nd.__right_ != nullptr {
            __nd = __nd.__right_
          } else {
            __parent = __nd
            return __nd.__right_ref
          }
        } else {
          if __nd.__left_ != nullptr {
            __nd = __nd.__left_
          } else {
            __parent = __nd
            return __parent.__left_ref
          }
        }
      }
    }
    __parent = __end_node
    return __parent.__left_ref
  }

  @inlinable
  internal func
    __find_leaf_high(_ __parent: inout _NodePtr, _ __v: _Key) -> _NodeRef
  {
    var __nd: _NodePtr = __root
    if __nd != nullptr {
      while true {
        if value_comp(__v, __get_value(__nd).pointee) {
          if __nd.__left_ != nullptr {
            __nd = __nd.__left_
          } else {
            __parent = __nd
            return __parent.__left_ref
          }
        } else {
          if __nd.__right_ != nullptr {
            __nd = __nd.__right_
          } else {
            __parent = __nd
            return __nd.__right_ref
          }
        }
      }
    }
    __parent = __end_node
    return __parent.__left_ref
  }
}

@usableFromInline
protocol FindHintLeafProtocol_ptr: ~Copyable,
  _UnsafeNodePtrType
    & _TreeNode_KeyInterface
    & _TreeKey_CompInterface
    & FindLeafInterface
    & EndInterface
    & BeginNodeInterface
    & NullPtrInterface
{}

extension FindHintLeafProtocol_ptr where Self: ~Copyable {

  // コメントと実装にずれがあるらしいが、C++由来なのでそのまま
  
  /// Find leaf place to insert closest to `__hint`
  /// First check prior to `__hint`.
  /// Next check after `__hint`.
  /// Next do O(log N) search.
  /// Set `__parent` to parent of null leaf
  /// Return reference to null leaf
  @inlinable
  internal func __find_leaf(
    _ __hint: _NodePtr, _ __parent: inout _NodePtr, _ __v: _Key
  ) -> _NodeRef {
    if __hint == end || !value_comp(__get_value(__hint).pointee, __v)  // check before
    {
      var __prior = __hint
      // __v <= *__hint
      let prefixDecrement = {
        __prior = __tree_prev_iter(__prior)
        return __prior
      }
      if __prior == __begin_node_ || !value_comp(__v, __get_value(prefixDecrement()).pointee) {
        // *prev(__hint) <= __v <= *__hint
        if __hint.__left_ == nullptr {
          __parent = __hint
          return __parent.__left_ref
        } else {
          __parent = __prior
          return __prior.__right_ref
        }
      }
      // __v < *prev(__hint)
      return __find_leaf_high(&__parent, __v)
    }
    // else __v > *__hint
    return __find_leaf_low(&__parent, __v)
  }
}

@usableFromInline
protocol FindEqualProtocol_ptr: ~Copyable,
  _UnsafeNodePtrType
    & _TreeKey_ThreeWayCompInterface
    & _TreeNode_KeyInterface
    & EndNodeInterface
    & EndInterface
    & RootInterface
    & RootPtrInterface
    & NullPtrInterface
{}

extension FindEqualProtocol_ptr where Self: ~Copyable {

  @inlinable
  internal func
    __find_equal(_ __v: _Key) -> (__parent: _NodePtr, __child: _NodeRef)
  {
    var __nd = __root
    if __nd == nullptr {
      // return (__end_node, end.__left_ref)
      return (__end_node, __root_ptr())
    }
    var __nd_ptr = __root_ptr()
    // let __comp = __lazy_synth_three_way_comparator

    while true {

      let __comp_res = __comp(__v, __get_value(__nd).pointee)

      if __comp_res.__less() {
        if __nd.__left_ == nullptr {
          return (__nd, __nd.__left_ref)
        }

        __nd_ptr = __nd.__left_ref
        __nd = __nd.__left_
      } else if __comp_res.__greater() {
        if __nd.__right_ == nullptr {
          return (__nd, __nd.__right_ref)
        }

        __nd_ptr = __nd.__right_ref
        __nd = __nd.__right_
      } else {
        return (__nd, __nd_ptr)
      }
    }
  }
}

@usableFromInline
protocol FindEqualProtocol_ptr_old: ~Copyable,
  _UnsafeNodePtrType
    & _TreeKey_CompInterface
    & _TreeNode_KeyInterface
    & RootInterface
    & RootPtrInterface
    & EndNodeInterface
    & EndInterface
    & NullPtrInterface
{}

extension FindEqualProtocol_ptr_old where Self: ~Copyable {

  @inlinable
  func
    __find_equal(_ __v: _Key) -> (__parent: _NodePtr, __child: _NodeRef)
  {
    var __parent: _NodePtr = end
    var __nd = __root
    var __nd_ptr = __root_ptr()
    if __nd != nullptr {
      while true {
        if value_comp(__v, __get_value(__nd).pointee) {
          if __nd.__left_ != nullptr {
            __nd_ptr = __nd.__left_ref
            __nd = __nd.__left_
          } else {
            __parent = __nd
            return (__parent, __parent.__left_ref)
          }
        } else if value_comp(__get_value(__nd).pointee, __v) {
          if __nd.__right_ != nullptr {
            __nd_ptr = __nd.__right_ref
            __nd = __nd.__right_
          } else {
            __parent = __nd
            return (__parent, __nd.__right_ref)
          }
        } else {
          __parent = __nd
          return (__parent, __nd_ptr)
        }
      }
    }
    __parent = __end_node
    return (__parent, __parent.__left_ref)
  }
}

@usableFromInline
protocol FindProtocol_find_equal_ptr: ~Copyable,
  _UnsafeNodePtrType
    & FindInteface
    & FindEqualInterface
    & EndInterface
    & NullPtrInterface
{}

extension FindProtocol_find_equal_ptr where Self: ~Copyable {

  @inlinable
  internal func find(_ __v: _Key) -> _NodePtr {
    // llvmの__treeに寄せたが、multimapの挙動が変わってしまうので保留

    // chat gptが言うには、multimapでfindが何を返すかは未規定だから仕様違反ではないそう
    // でもますます使えないことになる

    // https://en.cppreference.com/w/cpp/container/multimap/find.html

    // 1,2) Finds an element with key equivalent to key.If there are several elements with the requested key in the container, any of them may be returned.
    // 確かにどれか返せばいいことになってる

    // https://learn.microsoft.com/en-us/cpp/standard-library/multimap-class?view=msvc-170&utm_source=chatgpt.com

    // Returns an iterator addressing the first location of an element in a multimap that has a key equivalent to a specified key.
    // MSは、先頭になっている

    // 戻すのもありではあるけど、先頭を消す操作はViewで可能なので、注意だけ書く方向にしそう。でもモヤる

    // https://en.cppreference.com/w/cpp/container/multimap.html?utm_source=chatgpt.com

    // The order of the key-value pairs whose keys compare equivalent is the order of insertion and does not change.

    // 同値キーの場合は挿入順となることが保証されている

    let (_, __match) = __find_equal(__v)
    if __match.pointee == nullptr {
      return end
    }
    return __match.pointee
  }
}

@usableFromInline
protocol FindHintEqualProtocol_ptr: ~Copyable,
  _UnsafeNodePtrType
    & _TreeKey_CompInterface
    & _TreeNode_KeyInterface
    & EndInterface
    & BeginNodeInterface
    & NullPtrInterface
    & FindEqualInterface
{}

extension FindHintEqualProtocol_ptr where Self: ~Copyable {

  /// Find `__v`
  /// First check prior to `__hint`.
  /// Next check after `__hint`.
  /// Next do O(log N) search.
  /// If `__v` exists, return the parent of the node of `__v` and a /reference to the pointer to the node of `__v`.
  /// If `__v` doesn't exist, return the parent of the null leaf and a reference to the pointer to the null leaf.
  @inlinable
  internal func __find_equal(_ __hint: _NodePtr, _ __dummy: _NodeRef, _ __v: _Key)
    -> (__parent: _NodePtr, __child: _NodeRef)
  {
    if __hint == end || value_comp(__v, __get_value(__hint).pointee) {  // check before
      // __v < *__hint
      var __prior = __hint
      let prefixDecrement = {
        __prior = __tree_prev_iter(__prior)
        return __prior
      }
      if __prior == __begin_node_ || value_comp(__get_value(prefixDecrement()).pointee, __v) {
        // *prev(__hint) < __v < *__hint
        if __hint.__left_ == nullptr {
          return (__hint, __hint.__left_ref)
        }
        return (__prior, __prior.__right_ref)
      }
      // __v <= *prev(__hint)
      return __find_equal(__v)
    }

    if value_comp(__get_value(__hint).pointee, __v) {  // check after
      // *__hint < __v
      let __next = __tree_next_iter(__hint)
      if __next == end || value_comp(__v, __get_value(__next).pointee) {
        // *__hint < __v < *std::next(__hint)
        if __hint.__right_ == nullptr {
          return (__hint, __hint.__right_ref)
        }
        return (__next, __next.__left_ref)
      }
      // *next(__hint) <= __v
      return __find_equal(__v)
    }

    // else __v == *__hint
    __dummy.pointee = __hint
    return (__hint, __dummy)
  }
}

@usableFromInline
protocol FindProtocol_lower_bound_ptr: ~Copyable,
  _UnsafeNodePtrType
    & FindInteface
    & BoundInteface
    & EndInterface
    & _TreeNode_KeyInterface
    & _TreeKey_CompInterface
{}

extension FindProtocol_lower_bound_ptr where Self: ~Copyable {

  @inlinable
  internal func find(_ __v: _Key) -> _NodePtr {
    let __p = lower_bound(__v)
    if __p != end, !value_comp(__v, __get_value(__p).pointee) {
      return __p
    }
    return end
  }
}

#if ENABLE_LEGACY_TREE_LOWER_UPPER_BOUND
typealias FindProtocol_ptr = FindProtocol_lower_bound_ptr
#else
typealias FindProtocol_ptr = FindProtocol_find_equal_ptr
#endif

// よくよく考えてmulti系のfirstIndexの挙動が変わってしまっているので、修正が必要だった
@usableFromInline
protocol FindFirstProtocol_ptr: ~Copyable,
  _UnsafeNodePtrType
    & BoundInteface
    & EndInterface
    & _TreeKey_CompInterface
    & _TreeNode_KeyInterface
{}

extension FindFirstProtocol_ptr where Self: ~Copyable {

  // 旧型のfindと同じ挙動
  @inlinable
  internal func find_first(_ __v: _Key) -> _NodePtr {
    let __p = lower_bound(__v)
    if __p != end, !value_comp(__v, __get_value(__p).pointee) {
      return __p
    }
    return end
  }
}
