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

// （遅延）結束バンド
@frozen
public struct _LazyTieWrapV3 {
  
  @usableFromInline
  package typealias RawValue = _NodePtrSealing

  @usableFromInline
  package let rawValue: _NodePtrSealing

  @usableFromInline
  package let end: _NodePtrSealing

  @inlinable
  package init(rawValue: RawValue, end: UnsafeMutablePointer<UnsafeNode>) {
    self.rawValue = rawValue
    self.end = .init(_p: end)
  }
}

public typealias _LazyTiedPtrV3 = _LazyTieWrapV3

extension _LazyTieWrapV3: Equatable {

  @inlinable
  public static func == (lhs: _LazyTieWrapV3, rhs: _LazyTieWrapV3) -> Bool {
    lhs.rawValue == rhs.rawValue && lhs.end == rhs.end
  }
}

extension _LazyTieWrapV3: Hashable {

  @inlinable
  public func hash(into hasher: inout Hasher) { rawValue.hash(into: &hasher) }
}

extension _LazyTieWrapV3 {

  @inlinable
  package var purified: Result<Self, SealError> {
    rawValue.isUnsealed ? .failure(.unsealed) : .success(self)
  }
}

extension _LazyTieWrapV3 {
  
  @inlinable
  var isBlessed: Bool {
    rawValue.pointer.pointee.___has_payload_content
  }
}

extension _LazyTieWrapV3 {

  @usableFromInline
  package typealias _NodePtr = UnsafeMutablePointer<UnsafeNode>

  @inlinable
  @inline(__always)
  static func unchecked(
    _ _p: _NodePtr,
    end_ptr: _NodePtr,
    lazyDetach: _LazyTie
  ) -> Self { .unchecked(_p, end_ptr: end_ptr) }
  
  @inlinable
  @inline(__always)
  static func unchecked(
    _ _p: _NodePtr,
    end_ptr: _NodePtr
  ) -> Self { .init(rawValue: .init(_p: _p), end: end_ptr) }

  @inlinable
  package var sealed: _SealedPtr { rawValue.purified }

  @usableFromInline
  package var isValid: Bool {
    switch purified {
    case .success: true
    default: false
    }
  }

  @inlinable
  package var tag: _SealedTag {
    rawValue.trackingTag == .nullptr ? .failure(.null) : rawValue.tag
  }
}

#if DEBUG
extension _NodePtrSealing {

  @inlinable
  package func band<Base>(_ __tree_: UnsafeTreeV2<Base>) -> _LazyTieWrapV3 {
    .init(rawValue: self, end: __tree_.end)
  }
}
#endif

#if DEBUG
extension _LazyTieWrapV3 {
  @usableFromInline
  static var nullptr: Self {
    .init(rawValue: .init(unsafe: .nullptr), end: .nullptr)
  }
}
#endif

extension _LazyTieWrapV3: CustomStringConvertible, CustomDebugStringConvertible {

  public var description: String {
    "success(node: \(rawValue.pointer), tag: \(rawValue.trackingTag), seal: \(rawValue.seal))"
  }

  public var debugDescription: String {
    description
  }
}
