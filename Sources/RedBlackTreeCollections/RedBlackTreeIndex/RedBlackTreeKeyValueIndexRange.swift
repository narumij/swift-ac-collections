//
//  RedBlackTreeKeyValueIndexRange.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/12/07.
//


@frozen
@_documentation(visibility: internal)
public struct RedBlackTreeKeyValueIndexRange<Base: _KeyValueBaseType> {

  public typealias Key = Base._Key
  public typealias Value = Base._MappedValue

  @usableFromInline
  internal var range: _RawRange<UnsafeIndexV3>

  @inlinable
  internal init(_ range: _RawRange<UnsafeIndexV3>) {
    self.range = range
  }
}

extension RedBlackTreeKeyValueIndexRange: @unchecked Sendable where Key: Sendable, Value: Sendable {}

// MARK: - CustomStringConvertible

extension RedBlackTreeKeyValueIndexRange: CustomStringConvertible {

  /// A string that shows the lower and upper bounds of the range.
  public var description: String {
    "\(range.lowerBound.safeDescription) ..< \(range.upperBound.safeDescription)"
  }
}

// MARK: - CustomDebugStringConvertible

extension RedBlackTreeKeyValueIndexRange: CustomDebugStringConvertible {

  /// A string that shows the lower and upper bounds of the range, suitable for debugging.
  public var debugDescription: String {
    description
  }
}
