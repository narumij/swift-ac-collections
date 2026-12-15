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

#if DEBUG
  extension _UnsafeNode {

    @usableFromInline
    package func equiv(with tree: _UnsafeNode) -> Bool {
      #if false
      _ASSERT_INTERNAL(___tracking_tag == tree.___tracking_tag)
      _ASSERT_INTERNAL(__left_.pointee.___tracking_tag == tree.__left_.pointee.___tracking_tag)
      _ASSERT_INTERNAL(__right_.pointee.___tracking_tag == tree.__right_.pointee.___tracking_tag)
      _ASSERT_INTERNAL(__parent_.pointee.___tracking_tag == tree.__parent_.pointee.___tracking_tag)
      _ASSERT_INTERNAL(__is_black_ == tree.__is_black_)
      _ASSERT_INTERNAL(___has_payload_content == tree.___has_payload_content)
      #endif
      guard
        ___tracking_tag == tree.___tracking_tag,
        __left_.pointee.___tracking_tag == tree.__left_.pointee.___tracking_tag,
        __right_.pointee.___tracking_tag == tree.__right_.pointee.___tracking_tag,
        __parent_.pointee.___tracking_tag == tree.__parent_.pointee.___tracking_tag,
        __is_black_ == tree.__is_black_,
        ___has_payload_content == tree.___has_payload_content
      else {
        return false
      }
      return true
    }
  }

  extension _UnsafeNode {

    @usableFromInline
    package func nullCheck() -> Bool {
      #if false
        assert(___tracking_tag == .nullptr)
        assert(__left_ == _UnsafeNode.nullptr)
        assert(__right_ == _UnsafeNode.nullptr)
        assert(__parent_ == _UnsafeNode.nullptr)
        assert(__is_black_ == false)
        assert(___has_payload_content == false)
      #endif
      guard
        ___tracking_tag == .nullptr,
        __right_ == _UnsafeNode.nullptr,
        __right_ == _UnsafeNode.nullptr,
        __parent_ == _UnsafeNode.nullptr,
        __is_black_ == false,
        ___has_payload_content == false
      else {
        return false
      }
      return true
    }

    @usableFromInline
    package func endCheck() -> Bool {
      #if false
        assert(___tracking_tag == .end)
        assert(__right_ == _UnsafeNode.nullptr)
        assert(__parent_ == _UnsafeNode.nullptr)
        assert(__is_black_ == false)
        assert(___has_payload_content == false)
      #endif
      guard
        ___tracking_tag == .end,
        __right_ == _UnsafeNode.nullptr,
        __parent_ == _UnsafeNode.nullptr,
        __is_black_ == false,
        ___has_payload_content == false
      else {
        return false
      }
      return true
    }
  }
#endif
