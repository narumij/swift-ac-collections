import XCTest
@_exported import RedBlackTreeFixture

#if DEBUG
@testable import RedBlackTreeCollections
#else
import RedBlackTreeCollections
#endif

@inline(never)
func blackHole<T>(_ value: T) { withExtendedLifetime(value) {} }

class RedBlackTreeTestCase: XCTestCase {

  override func setUpWithError() throws {
    #if _TREE_ALLOCATION_COUNTER
    // DONE: 以下のアサートが止まるケースがあることについて、理由を調査すること
    // 直前にこのクラスを継承してないテストが走り、事後処理がないためだった。
    // assert(deallocatedCount == 0) // アサート(a)
    // assert(payloadDeinitializedCount == 0)
    XCTAssertEqual(deallocatedCount, 0)
    XCTAssertEqual(nodeDeinitializedCount, 0)
    XCTAssertEqual(payloadDeinitializedCount, 0)
    // シングルトンはテストケース期間に開放されず、数があわなくなるので、その調整
    _ = RedBlackTreeSet<Int>()
    allocatedCount = 0
    // アサート(a)時はdeallocatedCount = 0をコメントアウト
    deallocatedCount = 0
    //      XCTAssertEqual(nodeInitializedCount, 0)
    nodeInitializedCount = 0
    nodeDeinitializedCount = 0
    payloadInitializedCount = 0
    payloadDeinitializedCount = 0
    #endif
  }

  override func tearDownWithError() throws {
    XCTAssertEqual(RedBlackTreeSet<Int>().capacity, 0, "\(name)")
    if RedBlackTreeSet<Int>().capacity != 0 {
      fatalError("singleton bufffer broken")
    }
    
    // 空シングルトンの構造検査はカウンターに依存しないため、Debug全体で行う。
    #if DEBUG
    // XCTAssertNil(_emptyTreeStorage.header._tied)
    XCTAssertEqual(_emptyTreeStorage.header.freshPoolActualCapacity, 0)
    XCTAssertEqual(_emptyTreeStorage.header.freshPoolActualCount, 0)
    #endif
    
    #if _TREE_ALLOCATION_COUNTER

    XCTAssertEqual(
      allocatedCount,
      deallocatedCount,
      "このチェックに通過しない場合、メモリリークの可能性がある"
    )
    // これで止まるケースは、スコープ外での初期化の影響のケースがあった
    assert(allocatedCount == deallocatedCount)
    XCTAssertEqual(
      nodeInitializedCount,
      nodeDeinitializedCount,
      "このチェックに通過しない場合、メモリリークの可能性がある"
    )
    assert(nodeInitializedCount == nodeDeinitializedCount)
    XCTAssertEqual(
      payloadInitializedCount,
      payloadDeinitializedCount,
      "このチェックに通過しない場合、メモリリークの可能性がある (\(nodeInitializedCount))"
    )
    assert(payloadInitializedCount == payloadDeinitializedCount)
    allocatedCount = 0
    deallocatedCount = 0
    nodeInitializedCount = 0
    nodeDeinitializedCount = 0
    payloadInitializedCount = 0
    payloadDeinitializedCount = 0
    #endif

    #if DEBUG
    assert(_UnsafeNode.nullptr.pointee.__left_ == .nullptr)
    assert(_UnsafeNode.nullptr.pointee.__right_ == .nullptr)
    assert(_UnsafeNode.nullptr.pointee.__parent_ == .nullptr)
    assert(_UnsafeNode.nullptr.pointee.__is_black_ == false)
    assert(_UnsafeNode.nullptr.pointee.___has_payload_content == false)
    assert(_UnsafeNode.nullptr.pointee.___recycle_count == 0)
    assert(_UnsafeNode.nullptr.pointee.___tracking_tag == .nullptr)
    #endif
  }
}

extension RedBlackTreeTestCase {

  func keyValue<K, V>(_ k: K, _ v: V) -> (key: K, value: V) { (k, v) }
  func keyValue<K, V>(_ kv: (K, V)) -> (key: K, value: V) { (kv.0, kv.1) }
  func _value<K, V>(_ k: K, _ v: V) -> _RedBlackTreePair<K, V> {
    _RedBlackTreePair(key: k, value: v)
  }
  func _value<K, V>(_ kv: (K, V)) -> _RedBlackTreePair<K, V> {
    _RedBlackTreePair(key: kv.0, value: kv.1)
  }
}

class PointerRedBlackTreeTestCase: RedBlackTreeTestCase, _UnsafeNodePtrType {}

extension RedBlackTreeTestCase {

  func checkEqualHashes<T: Hashable>(
    _ lhs: T, _ rhs: T, file: StaticString = #filePath, line: UInt = #line
  ) {
    XCTAssertEqual(lhs, rhs, file: file, line: line)
    var left = Hasher()
    var right = left
    lhs.hash(into: &left)
    rhs.hash(into: &right)
    XCTAssertEqual(left.finalize(), right.finalize(), file: file, line: line)
  }
}
