//
//  RedBlackTreeKeyOnlyIndexRange.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/12/07.
//


@frozen
@_documentation(visibility: internal)
public struct RedBlackTreeKeyOnlyIndexRange<Base: _ScalarBaseType> {
  
  public typealias Element = Base._Key

  @usableFromInline
  internal var range: _RawRange<UnsafeIndexV3>

  @inlinable
  internal init(_ range: _RawRange<UnsafeIndexV3>) {
    self.range = range
  }
}

extension RedBlackTreeKeyOnlyIndexRange: @unchecked Sendable where Element: Sendable {}

// MARK: - CustomStringConvertible

extension RedBlackTreeKeyOnlyIndexRange: CustomStringConvertible {

  /// A string that shows the lower and upper bounds of the range.
  public var description: String {
    "\(range.lowerBound.safeDescription) ..< \(range.upperBound.safeDescription)"
  }
}

// MARK: - CustomDebugStringConvertible

extension RedBlackTreeKeyOnlyIndexRange: CustomDebugStringConvertible {

  /// A string that shows the lower and upper bounds of the range, suitable for debugging.
  public var debugDescription: String {
    description
  }
}
