//
//  _LazyTieWrap.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/06/07.
//

#if DEBUG
@testable import RedBlackTreeCollections

extension Result where Success == _LazyTieWrapV2, Failure == SealError {

  @inlinable
  package static func == (lhs: Self, rhs: Self) -> Bool {
    switch (lhs, rhs) {
    case (.success(let lhs), .success(let rhs)): return lhs == rhs
    case (.failure(let lhs), .failure(let rhs)): return lhs == rhs
    default: return false
    }
  }

  @inlinable
  package static func != (lhs: Self, rhs: Self) -> Bool { !(lhs == rhs) }
}

extension Result where Success == _LazyTieWrapV2, Failure == SealError {

  @inlinable
  package var value: _TrackingTag {
    (try? map(\.rawValue.pointer.trackingTag).get()) ?? .nullptr
  }
}

extension _LazyTieWrapV2 {
  @inlinable
  package var value: _TrackingTag { rawValue.pointer.trackingTag }
}
#endif

#if DEBUG
extension Result where Success == _LazyTieWrapV3, Failure == SealError {

  @inlinable
  package static func == (lhs: Self, rhs: Self) -> Bool {
    switch (lhs, rhs) {
    case (.success(let lhs), .success(let rhs)): return lhs == rhs
    case (.failure(let lhs), .failure(let rhs)): return lhs == rhs
    default: return false
    }
  }

  @inlinable
  package static func != (lhs: Self, rhs: Self) -> Bool { !(lhs == rhs) }
}

extension Result where Success == _LazyTieWrapV3, Failure == SealError {

  @inlinable
  package var value: _TrackingTag {
    (try? map(\.rawValue.pointer.trackingTag).get()) ?? .nullptr
  }
}

extension _LazyTieWrapV3 {
  @inlinable
  package var value: _TrackingTag { rawValue.pointer.trackingTag }
}
#endif
