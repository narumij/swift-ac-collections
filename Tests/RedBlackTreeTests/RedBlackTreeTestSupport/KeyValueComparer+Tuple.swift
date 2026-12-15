//
//  KeyValueComparer.swift
//  swift-ac-collections
//
//  Created by narumij on 2025/12/23.
//

import RedBlackTreeCollections

// KeyValueの内部実装はPairに移行済み
// 以下はテストでのみ使っている

extension _KeyValueTrait where _PayloadValue == (key: _Key, value: _MappedValue) {

  @inlinable
  @inline(__always)
  public static func __key(_ element: _PayloadValue) -> _Key { element.key }

  @inlinable
  @inline(__always)
  public static func __mapped_value_(_ element: _PayloadValue) -> _MappedValue { element.value }
}
