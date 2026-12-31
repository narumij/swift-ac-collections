// このファイル自体は整理整頓時に消さないこと
// 新しいテストを最初に書く下書き場所。整理整頓では中身を各型の仕様ファイルへ移してよいが、
// このファイルと、ひな形のメソッドは残すこと。
import Foundation
import XCTest

#if DEBUG
@testable import RedBlackTreeCollections
#else
import RedBlackTreeCollections
#endif

/// 棚卸し用の雑多な検証置き場。
final class EtcTests: RedBlackTreeTestCase, _UnsafeNodePtrType {

  override func setUpWithError() throws { try super.setUpWithError() }

  override func tearDownWithError() throws { try super.tearDownWithError() }

  func test_このメソッドはひな形なので整理整頓時に消さないこと() throws {
    let set: RedBlackTreeSet<Int> = [1, 2, 3]
    XCTAssertEqual(set.count, 3)
  }

  #if DEBUG
    func testNodeHolder_recyclesNodeExactlyOnceOnScopeExit() {
      var set = RedBlackTreeSet(1...1)
      let node = set.__tree_.__begin_node_
      let generation = node.pointee.___recycle_count
      _ = set.__tree_.__remove_node_pointer(node)

      do {
        let holder = set.__tree_.__node_holder_(node)
        XCTAssertEqual(node.pointee.___recycle_count, generation)
        XCTAssertEqual(holder.get(), node)
      }

      XCTAssertTrue(set.isEmpty)
      XCTAssertFalse(node.pointee.___has_payload_content)
      XCTAssertEqual(node.pointee.___recycle_count, generation &+ 1)
    }

    func testNodeHolder_releaseDefersRecyclingUntilTheReceiverDestroysTheNode() {
      var set = RedBlackTreeSet(1...1)
      let node = set.__tree_.__begin_node_
      let generation = node.pointee.___recycle_count
      _ = set.__tree_.__remove_node_pointer(node)
      let taken = set.__tree_.__node_holder_(node).release()
      XCTAssertEqual(taken, node)
      XCTAssertEqual(set.__tree_.__begin_node_, set.__tree_.__end_node)
      XCTAssertEqual(set.__tree_.__size_, 1)
      XCTAssertTrue(node.pointee.___has_payload_content)
      XCTAssertEqual(node.pointee.___recycle_count, generation)

      set.__tree_.destroy(taken)
      XCTAssertTrue(set.isEmpty)
      XCTAssertFalse(node.pointee.___has_payload_content)
      XCTAssertEqual(node.pointee.___recycle_count, generation &+ 1)
      XCTAssertTrue(set.insert(2).inserted)
      XCTAssertEqual(set.__tree_.__begin_node_, node)
    }
  #endif
}
