//
//  UnsafeTreeV2+Testing.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/06/01.
//

#if DEBUG
  @testable import RedBlackTreeCollections

  extension UnsafeTreeV2 {

    /// `.nullptr`/`.end`はどのノードにも紐付かない特殊タグなので、`__retrieve_`を経由せず直接解決する。
    @usableFromInline
    package func ___resolve_(_ tag: _TrackingTag) -> _NodePtr {
      switch tag {
      case .nullptr: return nullptr
      case .end: return end
      default: return try! __retrieve_(tag).get()
      }
    }

    @usableFromInline
    package func __left_(_ p: _TrackingTag) -> _TrackingTag {
      try! __retrieve_(p).get().pointee.__left_.trackingTag
    }

    @usableFromInline
    package func __left_(_ p: _TrackingTag, _ l: _TrackingTag) {
      try! __retrieve_(p).get().pointee.__left_ = ___resolve_(l)
    }

    @usableFromInline
    package func __right_(_ p: _TrackingTag) -> _TrackingTag {
      try! __retrieve_(p).get().pointee.__right_.trackingTag
    }

    @usableFromInline
    package func __right_(_ p: _TrackingTag, _ l: _TrackingTag) {
      try! __retrieve_(p).get().pointee.__right_ = ___resolve_(l)
    }

    @usableFromInline
    package func __parent_(_ p: _TrackingTag) -> _TrackingTag {
      try! __retrieve_(p).get().pointee.__parent_.trackingTag
    }

    @usableFromInline
    package func __parent_(_ p: _TrackingTag, _ l: _TrackingTag) {
      try! __retrieve_(p).get().pointee.__parent_ = ___resolve_(l)
    }

    @usableFromInline
    package func __is_black_(_ p: _TrackingTag) -> Bool {
      try! __retrieve_(p).get().pointee.__is_black_
    }

    @usableFromInline
    package func __is_black_(_ p: _TrackingTag, _ b: Bool) {
      try! __retrieve_(p).get().pointee.__is_black_ = b
    }

    @usableFromInline
    package func __value_(_ p: _TrackingTag) -> _PayloadValue {
      __value_(try! __retrieve_(p).get()).pointee
    }

    @usableFromInline
    package func ___element(_ p: _TrackingTag, _ __v: _PayloadValue) {
      //      ___element(try! __retrieve_(p).get(), __v)
      try! __retrieve_(p).get().__value_().pointee = __v
    }
  }

  extension UnsafeTreeV2 {

    @usableFromInline
    package func destroy(_ p: _TrackingTag) {
      _buffer.withUnsafeMutablePointerToHeader { header in
        header.pointee.___pushRecycle(_buffer.header[p])
      }
    }
  }

  extension UnsafeTreeV2 {

    // 木のコピーを作成する
    //
    // - Parameters:
    //   - minimumCapacity: 新しいバッファに確保する最小容量。
    //     - コピー元の初期化済みノード数と指定値の大きい方を、確保する最小容量とする。
    internal func copy(minimumCapacity: Int) -> UnsafeTreeV2 {
      assert(__check(self), "一括チェックに合格すること")
      let tree = _buffer.withUnsafeMutablePointerToHeader { header in
        UnsafeTreeV2._create(
          unsafeBufferObject:
              header.pointee.copyBuffer(Base._PayloadValue.self, minimumCapacity: minimumCapacity))
      }
      _UNSAFE_TREE_ASSERT_INTERNAL(count == 0 || initializedCount == tree.initializedCount, "コピー前後で初期化済み数が一致すること")
      _UNSAFE_TREE_ASSERT_INTERNAL(count == 0 || __equiv(self, tree), "コピー前後で等価であること")
      _UNSAFE_TREE_ASSERT_INTERNAL(__check(tree), "一括チェックに合格すること")
      return tree
    }

  }
#endif
