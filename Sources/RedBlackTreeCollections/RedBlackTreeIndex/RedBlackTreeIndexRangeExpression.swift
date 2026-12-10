//
//  RedBlackTreeIndexRangeExpression.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/12/09.
//

@_documentation(visibility: internal)
public protocol RedBlackTreeIndexRangeExpressionBound {
  
  static func _range(from: Self, to: Self) -> RedBlackTreeIndexRangeExpression<Self>
  static func _closedRange(from: Self, through: Self) -> RedBlackTreeIndexRangeExpression<Self>
  static func _partialRangeTo(_: Self) -> RedBlackTreeIndexRangeExpression<Self>
  static func _partialRangeThrough(_: Self) -> RedBlackTreeIndexRangeExpression<Self>
  static func _partialRangeFrom(_: Self) -> RedBlackTreeIndexRangeExpression<Self>
}

@frozen
@_documentation(visibility: internal)
public struct RedBlackTreeIndexRangeExpression<Bound: RedBlackTreeIndexRangeExpressionBound> {

  @usableFromInline
  internal var rangeExpression: _RawRangeExpression<UnsafeIndexV3>

  @inlinable
  internal init(_ rangeExpression: _RawRangeExpression<UnsafeIndexV3>) {
    self.rangeExpression = rangeExpression
  }
}

#if !ENABLE_UNSAFE_LAZY_DETACH
extension RedBlackTreeIndexRangeExpression: @unchecked Sendable where Bound: Sendable {}
#endif

// 削除の悩みがつきまとうので、Sequence適合せず、ループはできないようにする

// MARK: - Range Expression

@inlinable
public func ..< <Bound: RedBlackTreeIndexRangeExpressionBound>(lhs: Bound, rhs: Bound)
  -> RedBlackTreeIndexRangeExpression<Bound>
{
  Bound._range(from: lhs, to: rhs)
}

@inlinable
public func ... <Bound: RedBlackTreeIndexRangeExpressionBound>(lhs: Bound, rhs: Bound)
  -> RedBlackTreeIndexRangeExpression<Bound>
{
  Bound._closedRange(from: lhs, through: rhs)
}

@inlinable
public prefix func ..< <Bound: RedBlackTreeIndexRangeExpressionBound>(rhs: Bound) -> RedBlackTreeIndexRangeExpression<Bound> {
  Bound._partialRangeTo(rhs)
}

@inlinable
public prefix func ... <Bound: RedBlackTreeIndexRangeExpressionBound>(rhs: Bound) -> RedBlackTreeIndexRangeExpression<Bound> {
  Bound._partialRangeThrough(rhs)
}

@inlinable
public postfix func ... <Bound: RedBlackTreeIndexRangeExpressionBound>(lhs: Bound) -> RedBlackTreeIndexRangeExpression<Bound> {
  Bound._partialRangeFrom(lhs)
}

// MARK: - CustomStringConvertible

extension RedBlackTreeIndexRangeExpression: CustomStringConvertible {

  /// A string that shows the range expression with its index bounds.
  public var description: String {
    switch rangeExpression {
    case .range(let from, let to):
      "\(from.safeDescription) ..< \(to.safeDescription)"
    case .closedRange(let from, let through):
      "\(from.safeDescription) ... \(through.safeDescription)"
    case .partialRangeTo(let bound):
      "..<\(bound.safeDescription)"
    case .partialRangeThrough(let bound):
      "...\(bound.safeDescription)"
    case .partialRangeFrom(let bound):
      "\(bound.safeDescription)..."
    case .unboundedRange:
      "..."
    }
  }
}

// MARK: - CustomDebugStringConvertible

extension RedBlackTreeIndexRangeExpression: CustomDebugStringConvertible {

  /// A string that shows the range expression with its index bounds, suitable for debugging.
  public var debugDescription: String {
    description
  }
}

// MARK: _

extension RedBlackTreeKeyOnlyIndex: RedBlackTreeIndexRangeExpressionBound {
  
  public typealias _RangeExpression = RedBlackTreeIndexRangeExpression<Self>
  
  @inlinable
  public static func _range(from: Self, to: Self) -> _RangeExpression {
    .init(.range(from: from._index, to: to._index))
  }
  
  @inlinable
  public static func _closedRange(from: Self, through: Self) -> _RangeExpression {
    .init(.closedRange(from: from._index, through: through._index))
  }
  
  @inlinable
  public static func _partialRangeTo(_ to: Self) -> _RangeExpression {
    .init(.partialRangeTo(to._index))
  }
  
  @inlinable
  public static func _partialRangeThrough(_ through: Self) -> _RangeExpression {
    .init(.partialRangeThrough(through._index))
  }
  
  @inlinable
  public static func _partialRangeFrom(_ from: Self) -> _RangeExpression {
    .init(.partialRangeFrom(from._index))
  }
}

extension RedBlackTreeKeyValueIndex: RedBlackTreeIndexRangeExpressionBound {
 
  public typealias _RangeExpression = RedBlackTreeIndexRangeExpression<Self>
  
  @inlinable
  public static func _range(from: Self, to: Self) -> _RangeExpression {
    .init(.range(from: from._index, to: to._index))
  }
  
  @inlinable
  public static func _closedRange(from: Self, through: Self) -> _RangeExpression {
    .init(.closedRange(from: from._index, through: through._index))
  }
  
  @inlinable
  public static func _partialRangeTo(_ to: Self) -> _RangeExpression {
    .init(.partialRangeTo(to._index))
  }
  
  @inlinable
  public static func _partialRangeThrough(_ through: Self) -> _RangeExpression {
    .init(.partialRangeThrough(through._index))
  }
  
  @inlinable
  public static func _partialRangeFrom(_ from: Self) -> _RangeExpression {
    .init(.partialRangeFrom(from._index))
  }
}
