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

  // (Astra) 読取りだけでも共有ヘッダへのinoutアクセスを開始するため、共有元の参照には使わない。
  // 読取りにはwithUnsafeMutablePointerToHeaderで得たポインタを使う。
  // ENABLE_EXPERIMENTAL_TSAN_SAFEを有効にすると、Index生成はここを通らない実験経路に切り替わる。
  @inlinable
  @inline(__always)
  internal func withMutableHeader<R>(
    _ body: (inout UnsafeTreeV2BufferHeader) throws -> R
  )
    rethrows -> R
  {
    // withUnsafeMutablePointerToHeaderだとスタックが一個ふえてみづらいので
    try _buffer.withUnsafeMutablePointers { header, _ in
      return try body(&header.pointee)
    }
  }
}
