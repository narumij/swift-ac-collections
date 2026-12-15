import XCTest

#if DEBUG
  @testable import RedBlackTreeCollections

  final class UnsafePointerPointerTests: RedBlackTreeTestCase {

    /// ポインタの配列(ポインタのポインタ、`_NodeRef`相当)経由で辿った先が、
    /// 元の`_UnsafeNode`そのものを指すこと(間接参照が正しく機能する)。
    func testPointerOfPointerPointsToOriginalNodes() {

      // 1. _UnsafeNode を10個分確保・初期化
      let nodeCount = 10
      let nodes = UnsafeMutablePointer<_UnsafeNode>.allocate(capacity: nodeCount)
      for i in 0..<nodeCount {
        (nodes + i).initialize(to: .create(tag: _TrackingTag(i), nullptr: _UnsafeNode.nullptr))
      }

      // 2. _UnsafeNode へのポインタを10個保持する生メモリを確保・初期化
      let ptrArray =
        UnsafeMutablePointer<UnsafeMutablePointer<_UnsafeNode>>
        .allocate(capacity: nodeCount)

      for i in 0..<nodeCount {
        (ptrArray + i).initialize(to: nodes + i)
      }

      // 3. 各ポインタが正しく元の _UnsafeNode を指しているか検証
      for i in 0..<nodeCount {
        let p = (ptrArray + i).pointee
        XCTAssertEqual(p.pointee.___tracking_tag, _TrackingTag(i))
        XCTAssertTrue(p == nodes + i)
      }

      // 後始末
      for i in 0..<nodeCount {
        (ptrArray + i).deinitialize(count: 1)
      }
      ptrArray.deallocate()

      for i in 0..<nodeCount {
        (nodes + i).deinitialize(count: 1)
      }
      nodes.deallocate()
    }
  }
#endif
