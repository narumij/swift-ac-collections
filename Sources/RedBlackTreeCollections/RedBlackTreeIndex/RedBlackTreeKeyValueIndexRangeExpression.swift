//
//  RedBlackTreeKeyValueIndexRangeExpression.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/12/07.
//

@frozen
@_documentation(visibility: internal)
public struct RedBlackTreeKeyValueIndexRangeExpression<Base: _KeyValueBaseType> {

  public typealias Key = Base._Key
  public typealias Value = Base._MappedValue

  @usableFromInline
  internal var rangeExpression: _RawRangeExpression<UnsafeIndexV3>

  @inlinable
  internal init(_ rangeExpression: _RawRangeExpression<UnsafeIndexV3>) {
    self.rangeExpression = rangeExpression
  }
}

extension RedBlackTreeKeyValueIndexRangeExpression: @unchecked Sendable where Key: Sendable, Value: Sendable {}

// 削除の悩みがつきまとうので、Sequence適合せず、ループはできないようにする

// MARK: - Range Expression

@inlinable
public func ..< <Base: _KeyValueBaseType>(lhs: RedBlackTreeKeyValueIndex<Base>, rhs: RedBlackTreeKeyValueIndex<Base>)
  -> RedBlackTreeKeyValueIndexRangeExpression<Base>
{
  return .init(.range(from: lhs._index, to: rhs._index))
}

@inlinable
public func ... <Base: _KeyValueBaseType>(lhs: RedBlackTreeKeyValueIndex<Base>, rhs: RedBlackTreeKeyValueIndex<Base>)
  -> RedBlackTreeKeyValueIndexRangeExpression<Base>
{
  return .init(.closedRange(from: lhs._index, through: rhs._index))
}

@inlinable
public prefix func ..< <Base: _KeyValueBaseType>(rhs: RedBlackTreeKeyValueIndex<Base>) -> RedBlackTreeKeyValueIndexRangeExpression<Base> {
  return .init(.partialRangeTo(rhs._index))
}

@inlinable
public prefix func ... <Base: _KeyValueBaseType>(rhs: RedBlackTreeKeyValueIndex<Base>) -> RedBlackTreeKeyValueIndexRangeExpression<Base> {
  return .init(.partialRangeThrough(rhs._index))
}

@inlinable
public postfix func ... <Base: _KeyValueBaseType>(lhs: RedBlackTreeKeyValueIndex<Base>) -> RedBlackTreeKeyValueIndexRangeExpression<Base> {
  return .init(.partialRangeFrom(lhs._index))
}

// MARK: - CustomStringConvertible

extension RedBlackTreeKeyValueIndexRangeExpression: CustomStringConvertible {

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

extension RedBlackTreeKeyValueIndexRangeExpression: CustomDebugStringConvertible {

  /// A string that shows the range expression with its index bounds, suitable for debugging.
  public var debugDescription: String {
    description
  }
}
