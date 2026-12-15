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

// 結束バンド V3
@frozen
@usableFromInline
package struct _TieWrap {
  
  @usableFromInline
  package typealias RawValue = _NodePtrSealing

  @usableFromInline
  package let rawValue: _NodePtrSealing

  @usableFromInline
  let end: End

  @inlinable
  package init(rawValue: RawValue, end: UnsafeMutablePointer<_UnsafeNode>) {
    self.rawValue = rawValue
    self.end = .init(end: end)
  }
}

extension _TieWrap: Equatable {

  @inlinable
  public static func == (lhs: _TieWrap, rhs: _TieWrap) -> Bool {
    lhs.rawValue == rhs.rawValue && lhs.end == rhs.end
  }
}

extension _TieWrap: Hashable {

  @inlinable
  public func hash(into hasher: inout Hasher) { rawValue.hash(into: &hasher) }
}

extension _TieWrap {

  @inlinable
  package var _purified: Result<Self, _SealError> {
    rawValue.isUnsealed ? .failure(.unsealed) : .success(self)
  }
}

extension _TieWrap {
  
  @inlinable
  var isBlessed: Bool {
    rawValue.pointer.pointee.___has_payload_content
  }
}

extension _TieWrap {

  @usableFromInline
  package typealias _NodePtr = UnsafeMutablePointer<_UnsafeNode>

  @inlinable
  @inline(__always)
  static func unchecked(
    _ _p: _NodePtr,
    end_ptr: _NodePtr
  ) -> Self { .init(rawValue: .init(_p: _p), end: end_ptr) }

  @inlinable
  package var purified: _SealedPtr { rawValue.purified }

  @usableFromInline
  package var isValid: Bool {
    switch _purified {
    case .success: true
    default: false
    }
  }

  @inlinable
  package var tag: _SealedTag {
    rawValue.trackingTag == .nullptr ? .failure(.null) : rawValue.tag
  }
}

extension _TieWrap: CustomStringConvertible, CustomDebugStringConvertible {

  public var description: String {
    "success(node: \(rawValue.pointer), tag: \(rawValue.trackingTag), seal: \(rawValue.seal))"
  }

  public var debugDescription: String {
    description
  }
}

#if DEBUG
extension _TieWrap {
  @usableFromInline
  static var nullptr: Self {
    Self(unsafeNull: .init(unsafe: .nullptr))
  }

  private init(unsafeNull: _NodePtrSealing) {
    rawValue = unsafeNull
    end = .empty
  }
}
#endif

#if DEBUG
extension _TieWrap {
  package static func unsafe<Base: ___TreeBase>(
    tree: UnsafeTreeV2<Base>,
    rawTag: _TrackingTag
  ) -> Self {
    if rawTag == .nullptr { return .nullptr }

    return
      (try? tree.__retrieve_(rawTag).flatMap(\.uncheckedSeal)
      .flatMap { $0.band(tree) }.get()) ?? .nullptr
  }
}
#endif

#if DEBUG
extension _NodePtrSealing {

  @inlinable
  package func band<Base>(_ __tree_: UnsafeTreeV2<Base>) -> _TieWrap {
    .init(rawValue: self, end: __tree_.end)
  }
}
#endif

#if DEBUG
extension _NodePtrSealing {

  @inlinable
  package func band<Base>(_ __tree_: UnsafeTreeV2<Base>) -> Result<_TieWrap, _SealError>
  { .success(.init(rawValue: self, end: __tree_.end)) }
}
#endif

// 外部に出す場合、あるいは木が常に一致するとは限らない場合に使うポインタ
//
// `_NodePtr`は内部用の最速
//
// `_SealedPtr`は外部での変更リスクがある場合に使う
//
// `_TieWrap`は`_SealedPtr`に木の判定を付与したもの
