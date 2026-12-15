//
//  BucketAccessorTests.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/01/21.
//

import RedBlackTreeCollections
import XCTest

final class BucketAccessorTests: RedBlackTreeTestCase {

  override func setUpWithError() throws {
    // Put setup code here. This method is called before the invocation of each test method in the class.
  }

  override func tearDownWithError() throws {
    // Put teardown code here. This method is called after the invocation of each test method in the class.
  }

  #if !DEBUG
  #if ENABLE_PERFORMANCE_TESTING && ENABLE_HEAVY_PERFORMANCE_TEST
  /// `_BucketAccessor`による要素アクセスの速度を測る性能テスト(仕様確認ではない)。
  func testPerformanceExample() throws {
    typealias _PayloadValue = Int
    let capacity = 1_000_000
    let allocator = _BucketAllocator(valueType: _PayloadValue.self) { _,_ in }
    let (byteSize, alignment) = (
      allocator._allocationSize(capacity: capacity),
      allocator.pairLayout.alignment
    )
    let storage = UnsafeMutableRawPointer.allocate(
      byteCount: byteSize,
      alignment: alignment
    )
    let header = storage.assumingMemoryBound(to: _Bucket.self)
    let accessor = _BucketAccessor(
      header: header,
      startNode: header.start(
        storage: header.secondaryStorage(),
        payloadOrPairAlignment: MemoryLayout<_PayloadValue>.alignment
      ),
      pairStride: allocator.pairLayout.stride
    )
    for i in 0 ..< capacity {
      accessor[i]
        .initialize(to: .create(tag: .zero, nullptr: _UnsafeNode.nullptr))
      accessor[i].__value_(as: _PayloadValue.self).initialize(to: .zero)
    }
    // This is an example of a performance test case.
    self.measure {
      // Put the code you want to measure the time of here.
      var sum = 0 as _TrackingTag
      for _ in 0 ..< 1_000_000 {
        for j in 0 ..< capacity { sum += accessor[j].pointee.___tracking_tag }
      }
    }
    storage.deallocate()
  }
  #endif
  #endif
}
