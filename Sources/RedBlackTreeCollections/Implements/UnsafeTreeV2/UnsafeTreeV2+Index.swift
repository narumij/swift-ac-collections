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

extension UnsafeTreeV2 where Base: ___TreeIndex {

  @usableFromInline
  package typealias Index = UnsafeIndexV3
}

extension UnsafeTreeV2 {

  public typealias _PayloadValues = RedBlackTreeIterator.Values<Base>
}

extension UnsafeTreeV2 where Base: PairValueTrait {

  public typealias _KeyValues = RedBlackTreeIterator.KeyValues<Base>
}

extension UnsafeTreeV2 {

  @inlinable
  func index(_ p: _NodePtr) -> _LazyTieWrappedPtrV2 {
    #if ENABLE_EXPERIMENTAL_TSAN_SAFE
    return .success(_buffer.withUnsafeMutablePointerToHeader { $0.index(p) })
    #else
    #if true
    return _buffer.withUnsafeMutablePointerToHeader { $0.index(p) }
    #else
    return _buffer.withUnsafeMutablePointerToHeader { $0.pointee.index(p) }
    #endif
    #endif
  }

  #if ENABLE_EXPERIMENTAL_TSAN_SAFE
  @inlinable
  func index(_ p: _NodePtr) -> _LazyTiedPtrV2 {
    return _buffer.withUnsafeMutablePointerToHeader { $0.index(p) }
  }

  @inlinable
  func index_or_nil(_ p: _NodePtr) -> _LazyTiedPtrV2? {
    return _buffer.withUnsafeMutablePointerToHeader { $0.index_or_nil(p) }
  }
  #else
  #if true
  @inlinable
  func index(_ p: _NodePtr) -> _LazyTiedPtrV2 {
    return _buffer.withUnsafeMutablePointerToHeader { $0.index(p) }
  }

  @inlinable
  func index_or_nil(_ p: _NodePtr) -> _LazyTiedPtrV2? {
    return _buffer.withUnsafeMutablePointerToHeader { $0.index_or_nil(p) }
  }
  #else
  @inlinable
  func index(_ p: _NodePtr) -> _LazyTiedPtrV2 {
    return withMutableHeader { $0.index(p) }
  }

  @inlinable
  func index_or_nil(_ p: _NodePtr) -> _LazyTiedPtrV2? {
    return withMutableHeader { $0.index_or_nil(p) }
  }
  #endif
  #endif
}

extension UnsafeTreeV2 where Base: _UnsafeNodePtrType & _BaseNode_SignedDistanceInterface {

  @inlinable
  internal func
    distance(from start: UnsafeIndexV3, to end: UnsafeIndexV3) -> Result<Int, SealError>
  {
    liftA2(
      __purified_(start).map(\.pointer),
      __purified_(end).map(\.pointer),
      Base.___signed_stable_distance
    )
  }

  @inlinable
  internal func
    distance(
      from start: RedBlackTreeBoundExpression<_Key>, to end: RedBlackTreeBoundExpression<_Key>
    ) -> Result<Int, SealError>
  {
    liftA2(
      start.evaluate(self),
      end.evaluate(self),
      Base.___signed_stable_distance
    )
  }
}

extension UnsafeTreeV2 where Base: _ScalarBaseType & _UnsafeNodePtrType & _BaseNode_SignedDistanceInterface {

  @inlinable
  internal func distance(
    from start: RedBlackTreeKeyOnlyIndex<Base>, to end: RedBlackTreeKeyOnlyIndex<Base>
  ) -> Result<Int, SealError> {
    distance(from: start._index, to: end._index)
  }
}

extension UnsafeTreeV2 where Base: _KeyValueBaseType & _UnsafeNodePtrType & _BaseNode_SignedDistanceInterface {

  @inlinable
  internal func distance(
    from start: RedBlackTreeKeyValueIndex<Base>, to end: RedBlackTreeKeyValueIndex<Base>
  ) -> Result<Int, SealError> {
    distance(from: start._index, to: end._index)
  }
}

extension UnsafeTreeV2 {
  
  @inlinable
  func prev_iter(_ i: _LazyTiedPtrV2) -> _LazyTiedPtrV2 {
    __purified_(i)
      .flatMap { ___tree_prev_iter($0.pointer) }
      .flatMap { index($0) }
      .unsafeGet()
  }
  
  @inlinable
  func next_iter(_ i: _LazyTiedPtrV2) -> _LazyTiedPtrV2 {
    __purified_(i)
      .flatMap { ___tree_next_iter($0.pointer) }
      .flatMap { index($0) }
      .unsafeGet()
  }
  
  @inlinable
  func adv_iter(_ i: _LazyTiedPtrV2, offsetBy distance: Int) -> _LazyTiedPtrV2 {
    __purified_(i)
      .flatMap { ___tree_adv_iter($0.pointer, distance) }
      .flatMap { index($0) }
      .unsafeGet()
  }
  
  @inlinable
  func adv_iter(
    _ i: _LazyTiedPtrV2, offsetBy distance: Int, limitedBy limit: _LazyTiedPtrV2
  )
  -> _LazyTieWrappedPtrV2
  {
    __purified_(limit).flatMap { limit in
      __purified_(i)
        .flatMap { ___tree_adv_iter($0.pointer, distance, .success(limit.pointer)) }
        .flatMap { index($0) }
    }
  }
  
  // なんだこのメソッド名
  @inlinable
  func index_or_nil(
    _ i: _LazyTiedPtrV2, offsetBy distance: Int, limitedBy limit: _LazyTiedPtrV2
  )
  -> _LazyTiedPtrV2?
  {
    switch adv_iter(i, offsetBy: distance, limitedBy: limit) {
    case .success(let index):
      return index
    case .failure(.limit):
      return nil
    case .failure(let error):
      fatalError(errorMessage(error))
    }
  }
}

#if false
extension UnsafeTreeV2 {

  @inlinable
  func form_index(
    _ i: inout _LazyTiedPtrV2, offsetBy distance: Int, limitedBy limit: _LazyTiedPtrV2
  )
    -> Bool
  {
    let advanced = adv_iter(i, offsetBy: distance, limitedBy: limit)
    switch advanced {
    case .success:
      if case .success(let index) = advanced {
        i = index
      }
      return true
    case .failure(.limit):
      i = limit
      return false
    case .failure(let error):
      fatalError(errorMessage(error))
    }
  }
}
#endif

extension UnsafeTreeV2 where Base: _ScalarBaseType {
  
  @inlinable
  func form_index(
    _ i: inout RedBlackTreeKeyOnlyIndex<Base>, offsetBy distance: Int, limitedBy limit: RedBlackTreeKeyOnlyIndex<Base>
  )
    -> Bool
  {
    let advanced = adv_iter(i._index, offsetBy: distance, limitedBy: limit._index)
    switch advanced {
    case .success:
      if case .success(let index) = advanced {
        i = .init(index)
      }
      return true
    case .failure(.limit):
      i = limit
      return false
    case .failure(let error):
      fatalError(errorMessage(error))
    }
  }
}

extension UnsafeTreeV2 where Base: _KeyValueBaseType {
  
  @inlinable
  func form_index(
    _ i: inout RedBlackTreeKeyValueIndex<Base>, offsetBy distance: Int, limitedBy limit: RedBlackTreeKeyValueIndex<Base>
  )
    -> Bool
  {
    let advanced = adv_iter(i._index, offsetBy: distance, limitedBy: limit._index)
    switch advanced {
    case .success:
      if case .success(let index) = advanced {
        i = .init(index)
      }
      return true
    case .failure(.limit):
      i = limit
      return false
    case .failure(let error):
      fatalError(errorMessage(error))
    }
  }
}
