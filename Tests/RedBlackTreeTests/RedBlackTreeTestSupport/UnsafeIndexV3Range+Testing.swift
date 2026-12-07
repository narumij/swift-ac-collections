//
//  UnsafeIndexV3Range+Testing.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/05/10.
//

#if DEBUG
  @testable import RedBlackTreeCollections

  // 互換維持の為のコード。互換廃止の際に削ること

  extension RedBlackTreeKeyValueIndexRange {

    package var lower: RedBlackTreeKeyValueIndex<Base> {
      .init(range.lowerBound)
    }

    package var upper: RedBlackTreeKeyValueIndex<Base> {
      .init(range.upperBound)
    }
  }
#endif

#if DEBUG
  extension RedBlackTreeKeyOnlyIndexRange {

    package var lower: RedBlackTreeKeyOnlyIndex<Base> {
      .init(range.lowerBound)
    }

    package var upper: RedBlackTreeKeyOnlyIndex<Base> {
      .init(range.upperBound)
    }
  }
#endif
