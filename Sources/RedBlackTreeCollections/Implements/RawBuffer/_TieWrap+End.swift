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

extension _TieWrap {
  
  // 触ってはいけないという不変条件をともなう、封印付きポインタ
  // Endでしか用いないので、特化した名前になっている
  @frozen
  @usableFromInline
  struct End {
    
    @usableFromInline
    var pointer: UInt
    
    @usableFromInline
    var seal: _UnsafeNode.Seal
  }
}

extension _TieWrap.End {

  public typealias _NodePtr = UnsafeMutablePointer<_UnsafeNode>
  
  @inlinable
  init(end: _NodePtr) {
    _TREE_ASSERT_INTERNAL(end.___is_end)
    pointer = UInt(bitPattern: end)
    seal = end.pointee.___recycle_count
  }
}

extension _TieWrap.End: Equatable {}

#if DEBUG
extension _TieWrap.End {
  static var empty: Self {
    .init(pointer: 0, seal: .max)
  }
}
#endif
