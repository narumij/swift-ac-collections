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
package enum _RawRangeExpression<Bound> {
  // `a..<b` のこと
  case range(from: Bound, to: Bound)
  // `a...b` のこと
  case closedRange(from: Bound, through: Bound)
  // `..<b` のこと
  case partialRangeTo(Bound)
  // `...b` のこと
  case partialRangeThrough(Bound)
  // `a...` のこと
  case partialRangeFrom(Bound)
  // `...` のこと
  case unboundedRange
}

extension _RawRangeExpression: Sendable where Bound: Sendable {}

extension _RawRangeExpression: Equatable where Bound: Equatable {
  
  @inlinable
  package static func == (lhs: Self, rhs: Self) -> Bool {
    switch (lhs, rhs) {
    case (.range(let lhsFrom, let lhsTo), .range(let rhsFrom, let rhsTo)):
      lhsFrom == rhsFrom && lhsTo == rhsTo
    case (.closedRange(let lhsFrom, let lhsThrough), .closedRange(let rhsFrom, let rhsThrough)):
      lhsFrom == rhsFrom && lhsThrough == rhsThrough
    case (.partialRangeTo(let lhs), .partialRangeTo(let rhs)):
      lhs == rhs
    case (.partialRangeThrough(let lhs), .partialRangeThrough(let rhs)):
      lhs == rhs
    case (.partialRangeFrom(let lhs), .partialRangeFrom(let rhs)):
      lhs == rhs
    case (.unboundedRange, .unboundedRange):
      true
    default:
      false
    }
  }

  @inlinable
  package static func != (lhs: Self, rhs: Self) -> Bool {
    !(lhs == rhs)
  }
}


extension _RawRangeExpression {

  @inlinable
  func _start<Base>(_ __tree_: UnsafeTreeV2<Base>) -> _SafePtr {
    __tree_.__begin_node_.unchecked
  }

  @inlinable
  func _end<Base>(_ __tree_: UnsafeTreeV2<Base>) -> _SafePtr {
    __tree_.__end_node.unchecked
  }
}

// つまり_SafeRangeExpressionに対する拡張
extension Result where Success == _NodeRangeExpression, Failure == _SealError {
  
  @usableFromInline
  func relative<Base>(to tree: UnsafeTreeV2<Base>) -> _SafeRange
  where Base: ___TreeBase {
    flatMap {
      sequence($0.relative(to: tree))
    }
  }
}

extension _NodeRangeExpression {
  
  @usableFromInline
  func relative<Base: ___TreeBase>(to tree: UnsafeTreeV2<Base>) -> _RawRange<_SafePtr> {
    switch self {
    case .range(let lhs, let rhs):
        return .init(
        lowerBound: lhs.unchecked,
        upperBound: rhs.unchecked)

    case .closedRange(let lhs, let rhs):
      let upper = ___tree_next_iter(rhs)
      return .init(
        lowerBound: lhs.unchecked,
        upperBound: upper != lhs.unchecked ? upper : .failure(.lowerOutOfBounds))

    case .partialRangeTo(let rhs):
      return .init(
        lowerBound: tree.__begin_node_.unchecked,
        upperBound: rhs.unchecked)

    case .partialRangeThrough(let rhs):
      return .init(
        lowerBound: tree.__begin_node_.unchecked,
        upperBound: ___tree_next_iter(rhs))

    case .partialRangeFrom(let lhs):
      return .init(
        lowerBound: lhs.unchecked,
        upperBound: tree.__end_node.unchecked)

    case .unboundedRange:
      return .init(
        lowerBound: tree.__begin_node_.unchecked,
        upperBound: tree.__end_node.unchecked)
    }
  }
}

extension _RawRangeExpression {

  @inlinable
  package func map<T>(_ f: (Bound) throws -> T) rethrows -> _RawRangeExpression<T> {
    switch self {
    case .range(let from, let to):
      .range(from: try f(from), to: try f(to))
    case .closedRange(let from, let through):
      .closedRange(from: try f(from), through: try f(through))
    case .partialRangeTo(let bound):
      .partialRangeTo(try f(bound))
    case .partialRangeThrough(let bound):
      .partialRangeThrough(try f(bound))
    case .partialRangeFrom(let bound):
      .partialRangeFrom(try f(bound))
    case .unboundedRange:
      .unboundedRange
    }
  }
}

@inlinable
package func sequence<T, E>(
  _ range: _RawRangeExpression<Result<T, E>>
) -> Result<_RawRangeExpression<T>, E> {
  switch range {
  case .range(let from, let to):
    liftA2(from, to) {
      .range(from: $0, to: $1)
    }

  case .closedRange(let from, let through):
    liftA2(from, through) {
      .closedRange(from: $0, through: $1)
    }

  case .partialRangeTo(let bound):
    bound.map {
      .partialRangeTo($0)
    }

  case .partialRangeThrough(let bound):
    bound.map {
      .partialRangeThrough($0)
    }

  case .partialRangeFrom(let bound):
    bound.map {
      .partialRangeFrom($0)
    }

  case .unboundedRange:
    .success(.unboundedRange)
  }
}

@inlinable
package func traverse<T, S, E>(
  _ range: _RawRangeExpression<T>,
  _ f: (T) -> Result<S, E>
) -> Result<_RawRangeExpression<S>, E> {
  sequence(range.map(f))
}

@usableFromInline
package typealias _NodeRangeExpression = _RawRangeExpression<UnsafeMutablePointer<_UnsafeNode>>

@usableFromInline
package typealias _SafeRangeExpression = Result<_NodeRangeExpression, _SealError>
