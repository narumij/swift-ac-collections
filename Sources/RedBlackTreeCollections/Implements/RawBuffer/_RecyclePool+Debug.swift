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

#if DEBUG || GRAPHVIZ_DEBUG
  @usableFromInline
  protocol _RecyclePoolDebug: _UnsafeNodePtrType {
    var recycleHead: _NodePtr { get set }
    var count: Int { get set }
    var freshPoolUsedCount: Int { get set }
    var nullptr: _NodePtr { get }
  }

  extension _RecyclePoolDebug {

      @usableFromInline
      var recycleCount: Int {
        freshPoolUsedCount - count
      }

      @usableFromInline
      internal var ___recycleNodes: [_TrackingTag] {
        var nodes: [_TrackingTag] = []
        var last = recycleHead
        while last != nullptr {
          nodes.append(last.pointee.___tracking_tag)
          last = last.pointee.__left_
        }
        return nodes
      }
  }
#endif
