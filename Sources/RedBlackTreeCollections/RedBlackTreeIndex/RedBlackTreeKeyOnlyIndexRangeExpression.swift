//
//  RedBlackTreeKeyOnlyIndexRangeExpression.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/12/07.
//

@frozen
@_documentation(visibility: internal)
public struct RedBlackTreeKeyOnlyIndexRangeExpression<Base: _ScalarBaseType> {

  public typealias Element = Base._Key

  @usableFromInline
  internal var rangeExpression: _RawRangeExpression<UnsafeIndexV3>

  @inlinable
  internal init(_ rangeExpression: _RawRangeExpression<UnsafeIndexV3>) {
    self.rangeExpression = rangeExpression
  }
}

extension RedBlackTreeKeyOnlyIndexRangeExpression: @unchecked Sendable where Element: Sendable {}

// 削除の悩みがつきまとうので、Sequence適合せず、ループはできないようにする

// MARK: - Range Expression

@inlinable
public func ..< <Base: _ScalarBaseType>(lhs: RedBlackTreeKeyOnlyIndex<Base>, rhs: RedBlackTreeKeyOnlyIndex<Base>)
  -> RedBlackTreeKeyOnlyIndexRangeExpression<Base>
{
  return .init(.range(from: lhs._index, to: rhs._index))
}

@inlinable
public func ... <Base: _ScalarBaseType>(lhs: RedBlackTreeKeyOnlyIndex<Base>, rhs: RedBlackTreeKeyOnlyIndex<Base>)
  -> RedBlackTreeKeyOnlyIndexRangeExpression<Base>
{
  return .init(.closedRange(from: lhs._index, through: rhs._index))
}

@inlinable
public prefix func ..< <Base: _ScalarBaseType>(rhs: RedBlackTreeKeyOnlyIndex<Base>) -> RedBlackTreeKeyOnlyIndexRangeExpression<Base> {
  return .init(.partialRangeTo(rhs._index))
}

@inlinable
public prefix func ... <Base: _ScalarBaseType>(rhs: RedBlackTreeKeyOnlyIndex<Base>) -> RedBlackTreeKeyOnlyIndexRangeExpression<Base> {
  return .init(.partialRangeThrough(rhs._index))
}

@inlinable
public postfix func ... <Base: _ScalarBaseType>(lhs: RedBlackTreeKeyOnlyIndex<Base>) -> RedBlackTreeKeyOnlyIndexRangeExpression<Base> {
  return .init(.partialRangeFrom(lhs._index))
}

// MARK: - CustomStringConvertible

extension RedBlackTreeKeyOnlyIndexRangeExpression: CustomStringConvertible {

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

extension RedBlackTreeKeyOnlyIndexRangeExpression: CustomDebugStringConvertible {

  /// A string that shows the range expression with its index bounds, suitable for debugging.
  public var debugDescription: String {
    description
  }
}
