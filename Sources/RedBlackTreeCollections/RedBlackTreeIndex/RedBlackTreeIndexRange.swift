//
//  RedBlackTreeIndexRange.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/12/09.
//

@_documentation(visibility: internal)
public protocol RedBlackTreeIndexRangeBound {}

extension RedBlackTreeKeyOnlyIndex: RedBlackTreeIndexRangeBound {}
extension RedBlackTreeKeyValueIndex: RedBlackTreeIndexRangeBound { }

@frozen
@_documentation(visibility: internal)
public struct RedBlackTreeIndexRange<Bound: RedBlackTreeIndexRangeBound> {
  
  @usableFromInline
  internal var range: _RawRange<UnsafeIndexV3>

  @inlinable
  internal init(_ range: _RawRange<UnsafeIndexV3>) {
    self.range = range
  }
}

#if !ENABLE_UNSAFE_LAZY_DETACH
extension RedBlackTreeIndexRange: @unchecked Sendable where Bound: Sendable {}
#endif

// 削除の悩みがつきまとうので、Sequence適合せず、ループはできないようにする

// MARK: - CustomStringConvertible

extension RedBlackTreeIndexRange: CustomStringConvertible {

  /// A string that shows the lower and upper bounds of the range.
  public var description: String {
    "\(range.lowerBound.safeDescription) ..< \(range.upperBound.safeDescription)"
  }
}

// MARK: - CustomDebugStringConvertible

extension RedBlackTreeIndexRange: CustomDebugStringConvertible {

  /// A string that shows the lower and upper bounds of the range, suitable for debugging.
  public var debugDescription: String {
    description
  }
}
