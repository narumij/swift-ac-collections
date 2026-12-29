//===----------------------------------------------------------------------===//
//
// This source file is part of the swift-ac-collections project.
//
// Copyright (c) 2024-2026 narumij.
// Licensed under the Apache License v2.0.
//
// SPDX-License-Identifier: Apache-2.0
//
// This implementation includes code derived from LLVM libc++'s red-black tree
// implementation, originally distributed under the Apache License v2.0 with
// LLVM Exceptions.
//
// Copyright © 2003-2026 The LLVM Project.
// Licensed under the Apache License v2.0 with LLVM Exceptions.
// The original license can be found at https://llvm.org/LICENSE.txt
//
// This Swift implementation includes modifications and adaptations made by
// narumij.
//
//===----------------------------------------------------------------------===//

@frozen
@_documentation(visibility: internal)
@usableFromInline
package struct UnsafeTreeV2<Base: ___TreeBase> {

  @inlinable
  internal init(_buffer: ManagedBufferPointer<Header, Element>) {
    self._buffer = _buffer
  }

  @usableFromInline var _buffer: BufferPointer
}

extension UnsafeTreeV2 {
  public typealias Base = Base
  public typealias Tree = UnsafeTreeV2<Base>
  public typealias _Key = Base._Key
  public typealias _PayloadValue = Base._PayloadValue
  public typealias _NodePtr = UnsafeMutablePointer<_UnsafeNode>
  public typealias _NodeRef = UnsafeMutablePointer<UnsafeMutablePointer<_UnsafeNode>>
  public typealias __node_holder = NodeHolder<Self>
  @usableFromInline typealias Header = UnsafeTreeV2BufferHeader
  @usableFromInline typealias Element = UnsafeTreeV2BufferElement
  @usableFromInline typealias BufferPointer = ManagedBufferPointer<Header, Element>
}

extension UnsafeTreeV2 {

  @inlinable
  package var nullptr: _NodePtr {
    _read {
      yield _buffer.withUnsafeMutablePointerToHeader { $0.pointee.nullptr }
    }
  }

  @inlinable
  package var end: _NodePtr {
    _buffer.header.end_ptr // 計算プロパティなのでこの書き方が一番素直
  }

  @inlinable
  var isReadOnly: Bool {
    _buffer.buffer === _emptyTreeStorage
  }

}

extension UnsafeTreeV2: CustomStringConvertible {
  public var description: String {
    "UnsafeTreeV2<\(Base._PayloadValue.self)>._Storage\(_buffer.header)"
  }
}

extension UnsafeTreeV2 {

  @inlinable
  var count: Int {
    @inline(__always)
    //    get { withMutableHeader { $0.count } }
    _read { yield _buffer.withUnsafeMutablePointerToHeader { $0.pointee.count } }
  }

  @inlinable
  var capacity: Int {
    @inline(__always)
    //    get { withMutableHeader { $0.freshPoolCapacity } }
    _read { yield _buffer.withUnsafeMutablePointerToHeader { $0.pointee.freshPoolCapacity } }
  }

  @inlinable
  var initializedCount: Int {
    _buffer.withUnsafeMutablePointerToHeader { $0.pointee.freshPoolUsedCount }
  }
}

extension UnsafeTreeV2 {

  @inlinable
  internal func deinitialize() {
    withMutableHeader { header in
      header.deinitialize()
    }
  }
}

// MARK: Index Resolver

extension UnsafeTreeV2 {

  @inlinable
  func __simple_retrieve(_ __p: _NodePtr) -> _NodePtr {
    __p.___is_end ? __end_node : _buffer.header[_with_single_bucket: __p.trackingTag]
  }
  
  @inlinable
  func __simple_retrieve(_ p1: _NodePtr,_ p2: _NodePtr) -> (_NodePtr,_NodePtr) {
    (__simple_retrieve(p1), __simple_retrieve(p2))
  }

  @inlinable
  func __simple_retrieve(
    _ __parent: _NodePtr,
    _ __child: _NodeRef
  ) -> (__parent: _NodePtr, __child: _NodeRef) {
    let __p = __simple_retrieve(__parent)
    if __parent.__left_ref == __child {
      return (__p, __p.__left_ref)
    } else if __parent.__right_ref == __child {
      return (__p, __p.__right_ref)
    } else {
      fatalError("Invalid parent child pair.")
    }
  }
}

extension UnsafeTreeV2 {

  // 基本形のようで実は実運用でつかわれていなさそう
  @inlinable
  package func __retrieve_(_ tag: _TrackingTag) -> _SafePtr {
    switch tag {
    case .nullptr: .failure(.null)
    case .end: .success(end)
    // capacityでは未初期化範囲を含む
    // 少なからずノードが初期化されているのはinitializedCount
    default: tag < initializedCount ? .success(_buffer.header[tag]) : .failure(.missing)
    }
  }

  @inlinable
  @inline(never) // コールドパス化。usableFromInlineか悩むポイント
  package func ___retrieve(tag: _TrackingTagSealing) -> _SealedPtr {
    switch tag {
    case .end:
      return end.uncheckedSeal
    case .tag(let raw, let seal):
      // capacityでは未初期化範囲を含む
      // 少なからずノードが初期化されているのはinitializedCount
      guard raw < initializedCount else {
        return .failure(.missing)
      }
      return .success(.uncheckedSeal(_buffer.header[raw], seal))
    }
  }

  // つながりをたぐりよせる
  //
  // 日本人的にはお祭りなどによくある千本引きのイメージ
  @inlinable
  package func __retrieve_(_ tag: _SealedTag) -> _SealedPtr {
    tag.flatMap { ___retrieve(tag: $0) }
  }
}

extension UnsafeTreeV2 {
  
  @inlinable
  func approves(_ index: _TieWrap) -> Bool {
    _buffer.withUnsafeMutablePointerToHeader {
      $0.tieWrapEnd == index.end
    }
  }
}

extension UnsafeTreeV2 {

  // Index関連処理の計算量でAIが迷子だったり意見が割れたりを繰り返すのでメモ
  //
  // 結束バンド取得時に対し
  //
  // 同一の木でノード継続利用の場合、O(1)となる
  //  木判定成功O(1), 値保持判定成功O(1), 封印検査成功O(1)
  //
  // 同一の木でノード再利用の場合、O(1)となる
  //  木判定成功O(1), 値保持判定成功O(1), 封印検査失敗O(1)
  //
  // 同一の木でノード再利用待ちの場合、O(bucket)となる
  //  木判定成功O(1), 値保持判定失敗O(1), 千本引きO(bucket), お清めO(1)
  //
  // 異なる木の場合、O(bucket)となる
  //  木判定失敗O(1), ...............,　千本引きO(bucket), お清めO(1)
  //  ただし、CoW直後のフレッシュ生木の場合、bucketは常に1なので、実質O(1)といえるケースが多々ある
  //
  @inlinable
  package func __purified_(_ arrival: _TieWrap) -> _SealedPtr {
    approves(arrival) && arrival.isBlessed
      ? arrival.purified
      : __retrieve_(arrival.tag).deepPurified
  }
  
  @inlinable
  internal func __purified_safe_(_ index: _TieWrap) -> _SafePtr {
    __purified_(index).map(\.pointer)
  }
}

extension UnsafeTreeV2 where Base: _ScalarBaseType {

  @inlinable
  package func __purified_(_ arrival: RedBlackTreeKeyOnlyIndex<Base>) -> _SealedPtr {
    __purified_(arrival._index)
  }
}

extension UnsafeTreeV2 where Base: _KeyValueBaseType {

  @inlinable
  package func __purified_(_ arrival: RedBlackTreeKeyValueIndex<Base>) -> _SealedPtr {
    __purified_(arrival._index)
  }
}

extension UnsafeTreeV2 {
  
  @inlinable
  internal func __purified_safe_(
    _ range: _RawRange<UnsafeIndexV3>
  ) -> _SafeRange {
    traverse(range) {
      __purified_safe_($0)
    }
  }
}

extension UnsafeTreeV2 {

  @inlinable
  internal func __purified_safe_<Bound: RedBlackTreeIndexRangeBound>(
    _ range: RedBlackTreeIndexRange<Bound>
  ) -> _SafeRange {
    __purified_safe_(range.range)
  }
}

extension UnsafeTreeV2 {
  
  @inlinable
  internal func __purified_safe_(
    _ range: _RawRangeExpression<UnsafeIndexV3>
  ) -> _SafeRangeExpression {
    traverse(range) { __purified_safe_($0) }
  }
}

extension UnsafeTreeV2 {

  @inlinable
  internal func __purified_safe_<Bound: RedBlackTreeIndexRangeBound>(
    _ range: RedBlackTreeIndexRangeExpression<Bound>
  ) -> _SafeRangeExpression {
    __purified_safe_(range.rangeExpression)
  }
}
