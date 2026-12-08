//
//  UnsafeIndexV3Range+Testing.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/05/10.
//

#if DEBUG
  @testable import RedBlackTreeCollections
#endif

#if DEBUG
protocol RedBlackTreeIndexRangeBoundHoge {
  associatedtype RawIndex
  init(_ :RawIndex)
}

extension RedBlackTreeKeyOnlyIndex: RedBlackTreeIndexRangeBoundHoge {
  typealias RawIndex = UnsafeIndexV3
}

extension RedBlackTreeKeyValueIndex: RedBlackTreeIndexRangeBoundHoge {
  typealias RawIndex = UnsafeIndexV3
}

extension RedBlackTreeIndexRange where Bound: RedBlackTreeIndexRangeBoundHoge, Bound.RawIndex == UnsafeIndexV3 {

    var lower: Bound {
      .init(range.lowerBound)
    }

    var upper: Bound {
      .init(range.upperBound)
    }
  }
#endif

