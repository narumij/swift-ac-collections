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

// MARK: - CustomStringConvertible

extension UnsafeIndexV3Range: CustomStringConvertible {

  /// A string that shows the lower and upper bounds of the range.
  public var description: String {
    "\(range.lowerBound) ..< \(range.upperBound)"
  }
}

// MARK: - CustomDebugStringConvertible

extension UnsafeIndexV3Range: CustomDebugStringConvertible {

  /// A string that shows the lower and upper bounds of the range, suitable for debugging.
  public var debugDescription: String {
    description
  }
}
