//
//  PurifiedTests.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/05/26.
//

#if DEBUG
import XCTest
@testable import RedBlackTreeCollections

extension Result where Success == _LazyTieWrapV2, Failure == SealError {

  var __recycle_count: UnsafeNode.Seal? {
    try? map { $0.rawValue.pointer.pointee.___recycle_count }.get()
  }

  var seal: UnsafeNode.Seal? { try? map { $0.rawValue.seal }.get() }

  var ___tracking_tag: _TrackingTag? {
    try? map { $0.rawValue.pointer.pointee.___tracking_tag }.get()
  }
}

extension _LazyTieWrapV2 {
  var __recycle_count: UnsafeNode.Seal? {
    rawValue.pointer.pointee.___recycle_count
  }

  var seal: UnsafeNode.Seal? { rawValue.seal }

  var ___tracking_tag: _TrackingTag? {
    rawValue.pointer.pointee.___tracking_tag
  }
}

extension _LazyTieWrapV3 {
  var __recycle_count: UnsafeNode.Seal? {
    rawValue.pointer.pointee.___recycle_count
  }

  var seal: UnsafeNode.Seal? { rawValue.seal }

  var ___tracking_tag: _TrackingTag? {
    rawValue.pointer.pointee.___tracking_tag
  }
}

extension RedBlackTreeKeyOnlyIndex {
  var __recycle_count: UnsafeNode.Seal? { _index.__recycle_count }
  var seal: UnsafeNode.Seal? { _index.seal }
  var ___tracking_tag: _TrackingTag? { _index.___tracking_tag }
}

final class PurifiedTests: RedBlackTreeTestCase {

  func testExample0() throws {
    var a = RedBlackTreeSet<Int>(0 ..< 10)
    let i0 = a.find(5)
    XCTAssertEqual(i0.__recycle_count, 0)
    XCTAssertEqual(i0.seal, 0)
    XCTAssertNil(a.__tree_.__purified_(i0).error)
    a.remove(5)
    XCTAssertEqual(i0.__recycle_count, 1)
    XCTAssertEqual(i0.seal, 0)
    a.insert(5)
    XCTAssertEqual(i0.__recycle_count, 1)
    XCTAssertEqual(i0.seal, 0)
    a.remove(5)
    XCTAssertEqual(i0.__recycle_count, 2)
    XCTAssertEqual(i0.seal, 0)
    XCTAssertEqual(a.__tree_.__purified_(i0).error, .garbaged)
    var b = a
    b.insert(5)
    let i1 = b.find(5)
    XCTAssertEqual(i0.___tracking_tag, i1.___tracking_tag)
    XCTAssertEqual(i0.__recycle_count, 2)
    XCTAssertEqual(i1.__recycle_count, 2)

    XCTAssertEqual(b.__tree_.__purified_(i0).error, .unsealed)
  }

  func testExample1() throws {
    let a = RedBlackTreeSet<Int>(0 ..< 10)

    let i0 = a.find(5)
    XCTAssertEqual(i0.__recycle_count, 0)
    XCTAssertNil(a.__tree_.__purified_(i0).error)

    var b = a
    b.remove(5)
    XCTAssertEqual(i0.__recycle_count, 0)
    // 同じtracking tagのノードがCoW先で削除済み(payload破棄済み)のため、
    // Design-MemorySafety.mdの定義通り.garbagedになる。意図した挙動。
    XCTAssertEqual(b.__tree_.__purified_(i0).error, .garbaged)
    b.insert(5)

    let i1 = b.find(5)
    XCTAssertEqual(i0.___tracking_tag, i1.___tracking_tag)
    XCTAssertEqual(i0.__recycle_count, 0)
    XCTAssertEqual(i1.__recycle_count, 1)
    XCTAssertEqual(b.__tree_.__purified_(i0).error, .unsealed)
  }

  func testExample2() throws {
    let a = RedBlackTreeSet<Int>()
    XCTAssertEqual(
      a.__tree_.__purified_(a.startIndex).accessible.error,
      .garbaged
    )
    XCTAssertEqual(
      a.__tree_.__purified_(a.endIndex).accessible.error,
      .garbaged
    )
  }

}
#endif
