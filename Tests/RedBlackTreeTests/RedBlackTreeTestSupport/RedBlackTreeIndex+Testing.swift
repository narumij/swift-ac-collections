#if DEBUG
@testable import RedBlackTreeCollections
#else
import RedBlackTreeCollections
#endif

extension RedBlackTreeKeyOnlyIndex {
  var isValid: Bool { _index.isValid }
//  var lazyDetach: _LazyTie { _index.lazyDetach }
  var lazyDetach: _LazyTie { .create() }
  var rawValue: _NodePtrSealing { _index.rawValue }
}

extension RedBlackTreeKeyValueIndex {
  var isValid: Bool { _index.isValid }
//  var lazyDetach: _LazyTie { _index.lazyDetach }
  var lazyDetach: _LazyTie { .create() }
  var rawValue: _NodePtrSealing { _index.rawValue }
}

#if DEBUG
extension RedBlackTreeKeyOnlyIndex where Base: ___TreeBase {
  var value: _TrackingTag { _index.value }

  static func unsafe(tree: UnsafeTreeV2<Base>, rawTag: _TrackingTag) -> Self {
    .init(.unsafe(tree: tree, rawTag: rawTag))
  }
}

extension RedBlackTreeKeyValueIndex where Base: ___TreeBase {
  var value: _TrackingTag { _index.value }

  static func unsafe(tree: UnsafeTreeV2<Base>, rawTag: _TrackingTag) -> Self {
    .init(.unsafe(tree: tree, rawTag: rawTag))
  }
}

extension RedBlackTreeBoundExpression {
  static func index<Base: _ScalarBaseType>(_ index: RedBlackTreeKeyOnlyIndex<Base>) -> Self
  where Key == Base._Key {
    .index(index._index)
  }

  static func index<Base: _KeyValueBaseType>(_ index: RedBlackTreeKeyValueIndex<Base>) -> Self
  where Key == Base._Key {
    .index(index._index)
  }
}
#endif
