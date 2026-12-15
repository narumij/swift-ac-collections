//
//  UnsafeTreeMemoryTests.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/01/07.
//

import RedBlackTreeCollections
import XCTest

final class UnsafeTreeMemoryTests: RedBlackTreeTestCase {

  override func setUpWithError() throws {
    // Put setup code here. This method is called before the invocation of each test method in the class.
  }

  override func tearDownWithError() throws {
    // Put teardown code here. This method is called after the invocation of each test method in the class.
  }

  /// `_UnsafeNode`/`_Bucket`のサイズが64バイト以内であり、各`_RedBlackTreePair`の
  /// 組み合わせが期待通りのサイズになること。
  func testSizes() throws {
    XCTAssertLessThanOrEqual(MemoryLayout<_UnsafeNode>.size, 64)
    XCTAssertLessThanOrEqual(MemoryLayout<_Bucket>.size, 64)

    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int32, Int32>>.size, 8)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int32, Int>>.size, 16)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int, Int32>>.size, 12)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int, Int>>.size, 16)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int32, SIMD4<Float>>>.size, 32)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<SIMD4<Float>, Int32>>.size, 20)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int, SIMD4<Int>>>.size, 48)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<SIMD4<Int>, Int>>.size, 40)
  }

  /// Releaseビルドでの`_Bucket`/`_UnsafeNode`のサイズ・歩幅が、
  /// `USE_COMPACT_NODE_METADATA`の有無それぞれで期待値と一致すること。
  func testStride() throws {

    #if !DEBUG
    XCTAssertEqual(MemoryLayout<_Bucket>.size, 24)
    #endif

    #if !DEBUG && USE_COMPACT_NODE_METADATA
    XCTAssertEqual(MemoryLayout<_UnsafeNode>.stride, 32)
    #endif

    #if !DEBUG && !USE_COMPACT_NODE_METADATA
    XCTAssertEqual(MemoryLayout<_UnsafeNode>.stride, 40)
    #endif
  }

  /// `_UnsafeNode`と`UnsafeTreeV2BufferHeader`のアライメントが一致すること。
  func testAligments0() throws {
    XCTAssertEqual(
      MemoryLayout<_UnsafeNode>.alignment,
      MemoryLayout<UnsafeTreeV2BufferHeader>.alignment
    )
  }

  /// 各`_RedBlackTreePair`の組み合わせのアライメント・歩幅が期待値と一致すること。
  func testPairAlignmentsAndStrides() throws {
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int32, Int32>>.alignment, 4)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int32, Int32>>.stride, 8)

    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int32, Int>>.alignment, 8)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int32, Int>>.stride, 16)

    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int, Int32>>.alignment, 8)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int, Int32>>.stride, 16)

    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int, Int>>.alignment, 8)
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int, Int>>.stride, 16)

    XCTAssertEqual(
      MemoryLayout<_RedBlackTreePair<Int32, SIMD4<Float>>>.alignment,
      16
    )
    XCTAssertEqual(
      MemoryLayout<_RedBlackTreePair<Int32, SIMD4<Float>>>.stride,
      32
    )

    XCTAssertEqual(
      MemoryLayout<_RedBlackTreePair<SIMD4<Float>, Int32>>.alignment,
      16
    )
    XCTAssertEqual(
      MemoryLayout<_RedBlackTreePair<SIMD4<Float>, Int32>>.stride,
      32
    )

    XCTAssertEqual(
      MemoryLayout<_RedBlackTreePair<Int, SIMD4<Int>>>.alignment,
      16
    )
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<Int, SIMD4<Int>>>.stride, 48)

    XCTAssertEqual(
      MemoryLayout<_RedBlackTreePair<SIMD4<Int>, Int>>.alignment,
      16
    )
    XCTAssertEqual(MemoryLayout<_RedBlackTreePair<SIMD4<Int>, Int>>.stride, 48)
  }
}
