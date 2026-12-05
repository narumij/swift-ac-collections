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

extension UnsafeIndexV3RangeExpression: CustomStringConvertible {

  /// A string that shows the range expression with its index bounds.
  public var description: String {
    switch rangeExpression {
    case .range(let from, let to):
      "\(from) ..< \(to)"
    case .closedRange(let from, let through):
      "\(from) ... \(through)"
    case .partialRangeTo(let bound):
      "..<\(bound)"
    case .partialRangeThrough(let bound):
      "...\(bound)"
    case .partialRangeFrom(let bound):
      "\(bound)..."
    case .unboundedRange:
      "..."
    }
  }
}

// MARK: - CustomDebugStringConvertible

extension UnsafeIndexV3RangeExpression: CustomDebugStringConvertible {

  /// A string that shows the range expression with its index bounds, suitable for debugging.
  public var debugDescription: String {
    description
  }
}
