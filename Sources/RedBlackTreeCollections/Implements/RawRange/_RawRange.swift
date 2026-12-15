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
package struct _RawRange<Bound> {

  @usableFromInline
  package var lowerBound: Bound

  @usableFromInline
  package var upperBound: Bound

  @inlinable
  internal init(lowerBound: Bound, upperBound: Bound) {
    self.lowerBound = lowerBound
    self.upperBound = upperBound
  }
}

extension _RawRange: Sendable where Bound: Sendable {}

extension _RawRange {

  @inlinable
  func map<T>(_ f: (Bound) throws -> T) rethrows -> _RawRange<T> {
    .init(lowerBound: try f(lowerBound), upperBound: try f(upperBound))
  }

  @inlinable
  func fold<T>(_ f: (Bound, Bound) throws -> T) rethrows -> T {
    try f(lowerBound, upperBound)
  }
}

@inlinable
func sequence<T, E>(
  _ range: _RawRange<Result<T, E>>
) -> Result<_RawRange<T>, E> {
  range.fold {
    liftA2($0, $1) {
      _RawRange(lowerBound: $0, upperBound: $1)
    }
  }
}

@inlinable
func traverse<T, S, E>(
  _ range: _RawRange<T>,
  _ f: (T) -> Result<S, E>
) -> Result<_RawRange<S>, E> {
  range
    .map(f)
    .fold {
      liftA2($0, $1) {
        _RawRange(lowerBound: $0, upperBound: $1)
      }
    }
}

@inlinable
func liftA2<T, S, E>(_ a: Result<T, E>, _ b: Result<T, E>, _ f: (T, T) -> S) -> Result<S, E> {
  switch (a, b) {
  case (.success(let a), .success(let b)):
    return .success(f(a, b))
  case (.failure(let e), _):
    return .failure(e)
  case (_, .failure(let e)):
    return .failure(e)
  }
}

#if false
// 予備的に残す
@inlinable
func liftM2<T, S, E>(_ a: Result<T, E>, _ b: Result<T, E>, _ f: (T, T) -> Result<S, E>) -> Result<
  S, E
> {
  switch (a, b) {
  case (.success(let a), .success(let b)):
    return f(a, b)
  case (.failure(let e), _):
    return .failure(e)
  case (_, .failure(let e)):
    return .failure(e)
  }
}
#endif

@usableFromInline
package typealias _NodeRange = _RawRange<UnsafeMutablePointer<_UnsafeNode>>
// _SafeNodeRangeがいいという説がある
@usableFromInline
package typealias _SafeRange = Result<_NodeRange, _SealError>

extension _RawRange where Bound: Equatable {
  
  @inlinable
  var isEmpty: Bool { lowerBound == upperBound }
}

extension Result {

  @inlinable
  func flatMapThrowing<T>(
    _ transform: (Success) throws -> Result<T, Failure>
  ) rethrows -> Result<T, Failure> {
    switch self {
    case .success(let value):
      return try transform(value)
    case .failure(let error):
      return .failure(error)
    }
  }
}
