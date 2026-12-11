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
package final class _RedBlackTreeViewTag: ManagedBuffer<Void, Void> {}

extension _RedBlackTreeViewTag {

  @nonobjc
  @usableFromInline
  internal static func create() -> _RedBlackTreeViewTag {
    let storage = _RedBlackTreeViewTag.create(minimumCapacity: 0) { _ in }
    return unsafeDowncast(storage, to: _RedBlackTreeViewTag.self)
  }
}
