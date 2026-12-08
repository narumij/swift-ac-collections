//
//  RedBlackTreeIndexRange+Testing.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/05/10.
//

#if DEBUG
  @testable import RedBlackTreeCollections

  /// 内部Indexから型付きIndexを作れる型。テストで範囲の両端を取り出すために使う。
  protocol RawIndexWrapping {
    init(_ rawIndex: UnsafeIndexV3)
  }

  extension RedBlackTreeKeyOnlyIndex: RawIndexWrapping {}
  extension RedBlackTreeKeyValueIndex: RawIndexWrapping {}

  extension RedBlackTreeIndexRange where Bound: RawIndexWrapping {

    var lower: Bound {
      .init(range.lowerBound)
    }

    var upper: Bound {
      .init(range.upperBound)
    }
  }
#endif
