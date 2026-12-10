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

// 木の解放を記録するオブジェクト
//
// 解放済みの木への不正なメモリアクセスを予防する
//
@usableFromInline
package final class _LazyTie: ManagedBuffer<Void, Void> {

  #if false
  // このフラグは未使用の可能性が非常に高い
  @inlinable
  var isDetached: Bool {
    @inline(__always)
    unsafeAddress {
      UnsafePointer(withUnsafeMutablePointerToHeader { $0 })
    }
    @inline(__always)
    unsafeMutableAddress {
      withUnsafeMutablePointerToHeader { $0 }
    }
  }
  #endif
}

extension _LazyTie {

  @nonobjc
  @usableFromInline
  internal static func create() -> _LazyTie {
    let storage = _LazyTie.create(minimumCapacity: 0) { _ in }
    return unsafeDowncast(storage, to: _LazyTie.self)
  }
}

/// The type-punned empty singleton storage instance.
@usableFromInline
nonisolated(unsafe) package let _emptyLazyDetach = _LazyTie.create()

#if false
extension _LazyTie {

  @inlinable
  package func release() {
    if self === _emptyLazyDetach {
      return
    }
    isDetached = true
  }
}
#endif
