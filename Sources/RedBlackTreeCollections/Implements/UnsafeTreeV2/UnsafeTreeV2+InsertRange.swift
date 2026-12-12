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
  internal mutating func ___insert_range_unique<Other>(
    other __source: UnsafeTreeV2<Other>,
    _ __first: _NodePtr,
    _ __last: _NodePtr
  )
  where
    UnsafeTreeV2<Other>._Key == _Key,
    UnsafeTreeV2<Other>._PayloadValue == _PayloadValue
  {
    if __first == __last {
      return
    }

    var __first = __first

    if __root == nullptr, __first != __last {
      // Make sure we always have a root node
      ensureCapacity()
      __insert_node_at(
        end, end.__left_ref,
        __construct_node(__source.__value_(__first).pointee))
      __first = __source.__tree_next_iter(__first)
    }

    var __max_node = __tree_max(__root)

    while __first != __last {
      unsafeEnsureCapacity()
      let __nd = __construct_node(__source.__value_(__first).pointee)
      __first = __source.__tree_next_iter(__first)

      if value_comp(__get_value(__max_node).pointee, __get_value(__nd).pointee) {  // __node > __max_node
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__get_value(__nd).pointee)
        if __child.pointee == nullptr {
          __insert_node_at(__parent, __child, __nd)
        } else {
          destroy(__nd)
        }
      }
    }
  }
}

extension UnsafeTreeV2 {

  @inlinable
  internal mutating func ___insert_range_unique_if_not_present(
    other __source: Self,
    _ __first: _NodePtr,
    _ __last: _NodePtr
  ) {
    var __last = __last
    while __first != __last {
      let __prev = __source.__tree_prev_iter(__last)
      if __count_unique(__source.__get_value(__prev).pointee) == 0 {
        ensureUnique()
        ___insert_range_unique(other: __source, __first, __last)
        return
      }
      __last = __prev
    }
  }
}

extension UnsafeTreeV2 {

  @inlinable
  internal mutating func ___insert_range_unique_from_multi_if_not_present<Other>(
    other __source: UnsafeTreeV2<Other>,
    _ __first: _NodePtr,
    _ __last: _NodePtr
  )
  where
    UnsafeTreeV2<Other>._Key == _Key,
    UnsafeTreeV2<Other>._PayloadValue == _PayloadValue
  {
    func prev(_ i: _NodePtr) -> _NodePtr {
      i == __first ? nullptr : __source.__tree_prev_iter(i)
    }

    var end = __last
    var i = prev(end)
    while i != nullptr {
      let p = prev(i)
      let k = __source.__get_value(i).pointee

      if p == nullptr || value_comp(__source.__get_value(p).pointee, k),
         __count_unique(k) == 0 {
        ensureUnique()
        ___insert_range_unique(other: __source, __first, end)
        return
      }
      (end, i) = (i, p)
    }
  }
}

extension UnsafeTreeV2 where Base: PairValueTrait {

  @inlinable
  internal mutating func ___insert_range_unique<Other>(
    other __source: UnsafeTreeV2<Other>,
    _ __first: _NodePtr,
    _ __last: _NodePtr,
    uniquingKeysWith combine: (Base._MappedValue, Base._MappedValue) throws -> Base._MappedValue
  ) rethrows
  where
    UnsafeTreeV2<Other>._Key == _Key,
    UnsafeTreeV2<Other>._PayloadValue == _PayloadValue
  {
    if __first == __last {
      return
    }

    var __i = __first

    if __root == nullptr, __i != __last {  // Make sure we always have a root node
      ensureCapacity()
      __insert_node_at(
        end, end.__left_ref,
        __construct_node(__source.__value_(__i).pointee))
      __i = __source.__tree_next_iter(__i)
    }

    var __max_node = __tree_max(__root)

    while __i != __last {
      unsafeEnsureCapacity()
      let __nd = __construct_node(__source.__value_(__i).pointee)
      __i = __source.__tree_next_iter(__i)

      if value_comp(__get_value(__max_node).pointee, __get_value(__nd).pointee) {  // __node > __max_node
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__get_value(__nd).pointee)
        if __child.pointee == nullptr {
          __insert_node_at(__parent, __child, __nd)
        } else {
          defer { destroy(__nd) }
          Base.__mapped_value_ptr(__child).pointee = try combine(
            Base.__mapped_value_(__child),
            Base.__mapped_value_(__nd))
        }
      }
    }
  }
}

extension UnsafeTreeV2 where Base: PairValueTrait {

  @inlinable
  internal mutating func ___insert_range_unique_if_not_present(
    other __source: Self,
    _ __first: _NodePtr,
    _ __last: _NodePtr,
    uniquingKeysWith combine: (Base._MappedValue, Base._MappedValue) throws -> Base._MappedValue
  ) rethrows {
    var __i = __first

    if __root != nullptr {
      let __max_node = __tree_max(__root)
      while __i != __last {
        let __k = __source.__get_value(__i).pointee
        if value_comp(__get_value(__max_node).pointee, __k) { break }

        let (__parent, __child) = __find_equal(__k)
        if __child.pointee == nullptr {
          unsafeEnsureCapacity()
          __insert_node_at(__parent, __child, __construct_node(__source.__value_(__i).pointee))
        } else {
          Base.__mapped_value_ptr(__child).pointee = try combine(
            Base.__mapped_value_(__child),
            Base.__mapped_value_(__i))
        }
        __i = __source.__tree_next_iter(__i)
      }
    }


    try ___insert_range_unique(other: __source, __i, __last, uniquingKeysWith: combine)
  }
}

extension UnsafeTreeV2 {

  @inlinable
  internal mutating func ___insert_range_multi<Other>(
    other __source: UnsafeTreeV2<Other>,
    _ __first: _NodePtr,
    _ __last: _NodePtr
  )
  where
    UnsafeTreeV2<Other>._Key == _Key,
    UnsafeTreeV2<Other>._PayloadValue == _PayloadValue
  {
    if __first == __last {
      return
    }
    
    assert(isUnique())

    unsafeEnsureCapacity(to: __size_ + __source.__size_)

    var __first = __first

    if __root == nullptr, __first != __last {
      // Make sure we always have a root node
      __insert_node_at(
        end, end.__left_ref,
        __construct_node(__source.__value_(__first).pointee))
      __first = __source.__tree_next_iter(__first)
    }

    var __max_node = __tree_max(__root)

    while __first != __last {
      let __nd = __construct_node(__source.__value_(__first).pointee)
      __first = __source.__tree_next_iter(__first)

      // Always check the max node first. This optimizes for sorted ranges inserted at the end.
      if !value_comp(__get_value(__nd).pointee, __get_value(__max_node).pointee) {  // __node >= __max_val
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        var __parent: _NodePtr = nullptr
        let __child = __find_leaf_high(&__parent, __get_value(__nd).pointee)
        __insert_node_at(__parent, __child, __nd)
      }
    }
  }
}

extension UnsafeTreeV2 {

  @inlinable
  internal mutating func ___insert_range_unique<S>(_ __source: S)
  where Base._PayloadValue == S.Element, S: Sequence {

    var it = __source.makeIterator()

    if __root == nullptr, let __element = it.next() {  // Make sure we always have a root node
      ensureCapacity()
      __insert_node_at(
        end, end.__left_ref, __construct_node(__element)
      )
    }

    if __root == nullptr { return }

    var __max_node = __tree_max(__root)

    while let __element = it.next() {
      unsafeEnsureCapacity()
      let __nd = __construct_node(__element)
      if value_comp(__get_value(__max_node).pointee, __get_value(__nd).pointee) {  // __node > __max_node
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__get_value(__nd).pointee)
        if __child.pointee == nullptr {
          __insert_node_at(__parent, __child, __nd)
        } else {
          destroy(__nd)
        }
      }
    }
  }

  @inlinable
  internal mutating func ___insert_range_unique<S>(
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
        if __child.pointee == nullptr {
          __insert_node_at(__parent, __child, __nd)
        } else {
          fatalError("Duplicate values for key: '\(__get_value(__nd))'")
        }
      }
    }
  }
}

#if false
extension UnsafeTreeV2 {

  @inlinable
  internal mutating func ___insert_range_unique_if_not_present<S>(_ __source: S)
  where Base._PayloadValue == S.Element, S: Sequence {
    var it = __source.makeIterator()
    repeat {
      guard let __element = it.next() else { return }
      if ___insert_unique_if_not_present(__element).__inserted { break }
    } while true

    var __max_node = __tree_max(__root)

    while let __element = it.next() {
      let __k = __key(__element)
      if value_comp(__get_value(__max_node).pointee, __k) {
        unsafeEnsureCapacity()
        let __nd = __construct_node(__element)
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__k)
        if __child.pointee == nullptr {
          unsafeEnsureCapacity()
          __insert_node_at(__parent, __child, __construct_node(__element))
        }
      }
    }
  }
}
#endif

#if false
extension UnsafeTreeV2 {

  @inlinable
  internal mutating func ___insert_range_unique_if_not_present<S>(_ __source: S)
  where Base._PayloadValue == S.Element, S: Sequence {
    var it = __source.makeIterator()
    repeat {
      guard let __element = it.next() else { return }
      if ___insert_unique_if_not_present(__element).__inserted { break }
    } while true

    var __max_node = __tree_max(__root)

    while let __element = it.next() {
      if _slowPath(count == capacity) {
        let (_, __child) = __find_equal(__key(__element))
        if __child.pointee != nullptr {
          continue
        }
        unsafeEnsureCapacity()
      }

      let __nd = __construct_node(__element)
      if value_comp(__get_value(__max_node).pointee, __get_value(__nd).pointee) {
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__get_value(__nd).pointee)
        if __child.pointee == nullptr {
          __insert_node_at(__parent, __child, __nd)
        } else {
          destroy(__nd)
        }
      }
    }
  }
}
#endif



extension UnsafeTreeV2 where Base: PairValueTrait {
  
  @inlinable
  internal mutating func ___insert_range_unique<S>(
    _ __k: S.Element,
    _ __source: S,
    uniquingKeysWith combine: (Base._MappedValue, Base._MappedValue) throws -> Base._MappedValue,
    transform __t_: (S.Element) -> Base._PayloadValue
  )
    rethrows
  where
    S: Sequence
  {
    let (__r, __inserted) = update { $0.__insert_unique(__t_(__k)) }
    
    if !__inserted {
      Base.__mapped_value_ptr(__r).pointee = try combine(
        Base.__mapped_value_(__r),
        Base.__mapped_value_(__t_(__k)))
    }
    
    return try ___insert_range_unique(__source, uniquingKeysWith: combine, transform: __t_)
  }

  @inlinable
  internal mutating func ___insert_range_unique<S>(
    _ __source: S,
    uniquingKeysWith combine: (Base._MappedValue, Base._MappedValue) throws -> Base._MappedValue,
    transform __t_: (S.Element) -> Base._PayloadValue
  )
    rethrows
  where
    S: Sequence
  {
    var it = __source.makeIterator()

    if __root == nullptr, let __element = it.next().map(__t_) {  // Make sure we always have a root node
      ensureCapacity()
      __insert_node_at(
        end, end.__left_ref,
        __construct_node(__element))
    }

    if __root == nullptr { return }

    var __max_node = __tree_max(__root)

    while let __element = it.next().map(__t_) {
      unsafeEnsureCapacity()
      let __nd = __construct_node(__element)
      if value_comp(__get_value(__max_node).pointee, __get_value(__nd).pointee) {  // __node > __max_node
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__get_value(__nd).pointee)
        if __child.pointee == nullptr {
          __insert_node_at(__parent, __child, __nd)
        } else {
          defer { destroy(__nd) }
          Base.__mapped_value_ptr(__child).pointee = try combine(
            Base.__mapped_value_(__child),
            Base.__mapped_value_(__nd))
        }
      }
    }
  }

  @inlinable
  internal mutating func ___insert_range_unique<S>(
    grouping values: S,
    by keyForValue: (S.Element) throws -> _Key
  )
    rethrows
  where
    S: Sequence, Base._MappedValue == [S.Element]
  {
    var it = values.makeIterator()

    func __payload(_ e: S.Element) throws -> _PayloadValue {
      Base.__payload_((key: try keyForValue(e), value: [e]))
    }

    if __root == nullptr, let __element = it.next() {  // Make sure we always have a root node
      ensureCapacity()
      __insert_node_at(
        end, end.__left_ref,
        __construct_node(try __payload(__element)))
    }

    if __root == nullptr { return }

    var __max_node = __tree_max(__root)

    while let __element = it.next() {
      unsafeEnsureCapacity()
      let __nd = __construct_node(try __payload(__element))
      if value_comp(__get_value(__max_node).pointee, __get_value(__nd).pointee) {  // __node > __max_node
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__get_value(__nd).pointee)
        if __child.pointee == nullptr {
          __insert_node_at(__parent, __child, __nd)
        } else {
          Base.__mapped_value_ptr(__child).pointee.append(__element)
          destroy(__nd)
        }
      }
    }
  }
}

#if false
extension UnsafeTreeV2 where Base: PairValueTrait {

  @inlinable
  internal mutating func ___insert_range_unique_if_not_present<S>(
    _ __source: S,
    uniquingKeysWith combine: (Base._MappedValue, Base._MappedValue) throws -> Base._MappedValue,
    transform __t_: (S.Element) -> Base._PayloadValue
  ) rethrows where S: Sequence {
    var it = __source.makeIterator()
    guard let __first = it.next().map(__t_) else { return }
    let (__r, __inserted) = ___insert_unique_if_not_present(__first)
    if !__inserted {
      let value = try combine(Base.__mapped_value_(__r), Base.__mapped_value_(__first))
      _ = __replace_mapped_value(__r, value)
    }

    var __max_node = __tree_max(__root)

    while let __element = it.next().map(__t_) {
      let __k = __key(__element)
      if value_comp(__get_value(__max_node).pointee, __k) {
        unsafeEnsureCapacity()
        let __nd = __construct_node(__element)
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__k)
        if __child.pointee == nullptr {
          unsafeEnsureCapacity()
          __insert_node_at(__parent, __child, __construct_node(__element))
        } else {
          Base.__mapped_value_ptr(__child).pointee = try combine(
            Base.__mapped_value_(__child),
            Base.__mapped_value_(__element))
        }
      }
    }
  }
}
#endif

#if false
extension UnsafeTreeV2 where Base: PairValueTrait {

  @inlinable
  internal mutating func ___insert_range_unique_if_not_present<S>(
    _ __source: S,
    uniquingKeysWith combine: (Base._MappedValue, Base._MappedValue) throws -> Base._MappedValue,
    transform __t_: (S.Element) -> Base._PayloadValue
  ) rethrows where S: Sequence {
    var it = __source.makeIterator()
    guard let __first = it.next().map(__t_) else { return }
    let (__r, __inserted) = ___insert_unique_if_not_present(__first)
    if !__inserted {
      let value = try combine(Base.__mapped_value_(__r), Base.__mapped_value_(__first))
      _ = __replace_mapped_value(__r, value)
    }

    var __max_node = __tree_max(__root)

    while let __element = it.next().map(__t_) {
      if _slowPath(count == capacity) {
        let (_, __child) = __find_equal(__key(__element))
        if __child.pointee != nullptr {
          Base.__mapped_value_ptr(__child).pointee = try combine(
            Base.__mapped_value_(__child),
            Base.__mapped_value_(__element))
          continue
        }
        unsafeEnsureCapacity()
      }

      let __nd = __construct_node(__element)
      if value_comp(__get_value(__max_node).pointee, __get_value(__nd).pointee) {
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__get_value(__nd).pointee)
        if __child.pointee == nullptr {
          __insert_node_at(__parent, __child, __nd)
        } else {
          defer { destroy(__nd) }
          Base.__mapped_value_ptr(__child).pointee = try combine(
            Base.__mapped_value_(__child),
            Base.__mapped_value_(__nd))
        }
      }
    }
  }
}
#endif

extension UnsafeTreeV2 where Base: PairValueTrait {

  // MEMO: ___insert_range_uniqueと混ぜてDRYしていたが、最適化アンラッキーが発生したので、分けた
  @inlinable
  internal mutating func ___insert_range_unique_replacing_key<S>(
    _ __source: S,
    uniquingKeysWith combine: (Base._MappedValue, Base._MappedValue) throws -> Base._MappedValue,
    transform __t_: (S.Element) -> Base._PayloadValue
  )
    rethrows
  where
    S: Sequence
  {
    var it = __source.makeIterator()

    if __root == nullptr, let __element = it.next().map(__t_) {
      ensureCapacity()
      __insert_node_at(
        end, end.__left_ref,
        __construct_node(__element))
    }

    if __root == nullptr { return }

    var __max_node = __tree_max(__root)

    while let __element = it.next().map(__t_) {
      unsafeEnsureCapacity()
      let __nd = __construct_node(__element)
      if value_comp(__get_value(__max_node).pointee, __get_value(__nd).pointee) {
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        let (__parent, __child) = __find_equal(__get_value(__nd).pointee)
        if __child.pointee == nullptr {
          __insert_node_at(__parent, __child, __nd)
        } else {
          defer { destroy(__nd) }
          Base.__mapped_value_ptr(__child).pointee = try combine(
            Base.__mapped_value_(__child),
            Base.__mapped_value_(__nd))
          Base.__key_ptr(__child).pointee = Base.__key_(__nd)
        }
      }
    }
  }
}

extension UnsafeTreeV2 {

  @inlinable
  internal mutating func
    ___insert_range_multi<S>(
      _ __source: S,
      transform: (S.Element) throws -> Base._PayloadValue
    ) rethrows
  where S: Sequence {

    var it = __source.makeIterator()

    if __root == nullptr, let __element = it.next() {  // Make sure we always have a root node
      ensureCapacity()
      __insert_node_at(
        end, end.__left_ref, __construct_node(try transform(__element))
      )
    }

    if __root == nullptr { return }

    var __max_node = __tree_max(__root)

    while let __element = it.next() {
      unsafeEnsureCapacity()
      let __nd = __construct_node(try transform(__element))
      // Always check the max node first. This optimizes for sorted ranges inserted at the end.
      if !value_comp(__get_value(__nd).pointee, __get_value(__max_node).pointee) {  // __node >= __max_val
        __insert_node_at(__max_node, __max_node.__right_ref, __nd)
        __max_node = __nd
      } else {
        var __parent: _NodePtr = nullptr
        let __child = __find_leaf_high(&__parent, __get_value(__nd).pointee)
        __insert_node_at(__parent, __child, __nd)
      }
    }
  }
}
