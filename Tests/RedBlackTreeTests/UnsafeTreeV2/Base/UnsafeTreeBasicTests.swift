//
//  MemoryTests.swift
//  TrailingArrayTest
//
//  Created by narumij on 2025/12/28.
//

import XCTest

#if DEBUG
  @testable import RedBlackTreeCollections

  final class UnsafeTreeBasicTests: RedBlackTreeTestCase {

    enum Base: _ScalarValueTrait & UniqueMultiplicity & IntThreeWayComparator
        & _ScalarBasePayloadValue_KeyProtocol, _UnsafeNodePtrType
    {
      static func __get_value(_ p: UnsafeMutablePointer<_UnsafeNode>) -> Int {
        p.__value_(as: _PayloadValue.self).pointee
      }
      static func __get_value(_ p: UnsafeMutablePointer<_UnsafeNode>) -> UnsafePointer<Int> {
        UnsafePointer(p.__value_(as: _PayloadValue.self))
      }
      static func __value_(_ p: UnsafeMutablePointer<RedBlackTreeCollections._UnsafeNode>) -> Int {
        fatalError()
      }
      typealias _Key = Int
      typealias Element = Int
    }

    /// `.create()`(容量0)が、空の木として正しい初期状態(capacity/count/root/begin_node)になること。
    func testCreateZero() async throws {
      let storage = UnsafeTreeV2<Base>.create()
      XCTAssertEqual(storage.capacity, 0)
      XCTAssertEqual(storage.count, 0)
      XCTAssertEqual(storage.__root, storage.nullptr)
      XCTAssertEqual(storage.__begin_node_, storage.end)
    }

    /// `.create(minimumCapacity:)`が指定容量以上を確保し、空の木として正しい初期状態になること。
    func testCreate() async throws {
      let storage = UnsafeTreeV2<Base>.create(minimumCapacity: 4)
      XCTAssertGreaterThanOrEqual(storage.capacity, 4)
      XCTAssertEqual(storage.count, 0)
      XCTAssertEqual(storage.__root, storage.nullptr)
      XCTAssertEqual(storage.__begin_node_, storage.end)
    }

    /// `__construct_node(_:)`で生成したノードから、`__value_`で元の値を読み出せること。
    func testConstruct() async throws {
      var storage = UnsafeTreeV2<Base>.create(minimumCapacity: 4)
      XCTAssertGreaterThanOrEqual(storage.capacity, 4)
      let ptr = storage.__construct_node(100)
      XCTAssertEqual(storage.__value_(ptr).pointee, 100)
      //      storage.___element(ptr, 20)
      //      XCTAssertEqual(storage.__value_(ptr), 20)
      //      storage.___element(ptr, 50)
      //      XCTAssertEqual(storage.__value_(ptr), 50)
    }

    /// `makeUsedNodeIterator()`が、構築済みノードを`___tracking_tag`の昇順(=挿入順)で
    /// 列挙し、未使用分に到達したら`nil`を返すこと。
    func testPoolIterator() async throws {
      var storage = UnsafeTreeV2<Base>.create(minimumCapacity: 4)
      XCTAssertGreaterThanOrEqual(storage.capacity, 4)
      _ = storage.__construct_node(100)
      _ = storage.__construct_node(200)
      _ = storage.__construct_node(300)
      _ = storage.__construct_node(400)

      do {
        var it = storage.makeUsedNodeIterator()
        XCTAssertEqual(it.next().map(\.pointee.___tracking_tag), 0)
        XCTAssertEqual(it.next().map(\.pointee.___tracking_tag), 1)
        XCTAssertEqual(it.next().map(\.pointee.___tracking_tag), 2)
        XCTAssertEqual(it.next().map(\.pointee.___tracking_tag), 3)
        XCTAssertEqual(it.next().map(\.pointee.___tracking_tag), nil)
        XCTAssertEqual(it.next().map(\.pointee.___tracking_tag), nil)
      }

      XCTAssertEqual(
        storage.makeUsedNodeIterator().map(\.pointee.___tracking_tag),
        [0, 1, 2, 3])

      XCTAssertEqual(
        storage.makeUsedNodeIterator().map { $0.__value_().pointee },
        [100, 200, 300, 400])
    }

    /// destroyでpayloadを破棄し、次の構築では新しい値を保持すること。
    func testDestroy0() async throws {
      var storage = UnsafeTreeV2<Base>.create(minimumCapacity: 4)
      let ptr = storage.__construct_node(100)
      XCTAssertEqual(storage.__value_(ptr).pointee, 100)
      storage.destroy(ptr)
      XCTAssertEqual(storage.count, 0)
      XCTAssertFalse(ptr.pointee.___has_payload_content)
      let next = storage.__construct_node(200)
      XCTAssertEqual(storage.count, 1)
      XCTAssertEqual(storage.__value_(next).pointee, 200)
    }

    #if _TREE_ALLOCATION_COUNTER
    /// `___pushRecycle`/`___popRecycle`が、破棄したノードをLIFO(スタック)順に
    /// 積み下ろしし、その都度`recycleCount`とpayloadの初期化/破棄カウントが整合すること。
    func testDestroyStack() async throws {
      var storage = UnsafeTreeV2<Base>.create(minimumCapacity: 4)
      //    storage.initializedCount = 4
      _ = storage.__construct_node(0)
      _ = storage.__construct_node(2)
      _ = storage.__construct_node(4)
      _ = storage.__construct_node(8)
      XCTAssertEqual(storage._buffer.header[0].index, 0)
      XCTAssertEqual(storage._buffer.header[1].index, 1)
      XCTAssertEqual(storage._buffer.header[2].index, 2)
      XCTAssertEqual(storage._buffer.header[3].index, 3)
      XCTAssertEqual(storage._buffer.header.recycleHead, storage.nullptr)

      func checkPool(_ nodes: [_TrackingTag], deinitialized: Int, line: UInt = #line) {
        XCTAssertEqual(storage._buffer.header.___recycleNodes, nodes, line: line)
        XCTAssertEqual(storage._buffer.header.recycleCount, nodes.count, line: line)
        XCTAssertEqual(payloadInitializedCount, 4, line: line)
        XCTAssertEqual(payloadDeinitializedCount, deinitialized, line: line)
      }

      checkPool([], deinitialized: 0)
      storage._buffer.header.___pushRecycle(storage._buffer.header[0])
      XCTAssertEqual(storage._buffer.header.recycleHead, storage._buffer.header[0])
      XCTAssertEqual(storage._buffer.header[0].__left_, storage.nullptr)
      checkPool([0], deinitialized: 1)
      storage._buffer.header.___pushRecycle(storage._buffer.header[1])
      checkPool([1, 0], deinitialized: 2)
      storage._buffer.header.___pushRecycle(storage._buffer.header[2])
      checkPool([2, 1, 0], deinitialized: 3)
      storage._buffer.header.___pushRecycle(storage._buffer.header[3])
      checkPool([3, 2, 1, 0], deinitialized: 4)
      XCTAssertEqual(storage._buffer.header.___popRecycle(), storage._buffer.header[3])
      checkPool([2, 1, 0], deinitialized: 4)
      XCTAssertEqual(storage._buffer.header.___popRecycle(), storage._buffer.header[2])
      checkPool([1, 0], deinitialized: 4)
      XCTAssertEqual(storage._buffer.header.___popRecycle(), storage._buffer.header[1])
      checkPool([0], deinitialized: 4)
      XCTAssertEqual(storage._buffer.header.___popRecycle(), storage._buffer.header[0])
      checkPool([], deinitialized: 4)

      for i in 0..<4 {
        // pop時にtrueにする仕様なため
        XCTAssertTrue(storage._buffer.header[_TrackingTag(i)].pointee.___has_payload_content)
        storage._buffer.header[_TrackingTag(i)].pointee.___has_payload_content = false
      }
    }
    #endif
    
    /// recycle pool(破棄済みノードの連結リスト)の構造が、`.copy()`後も
    /// 元の木と同じ形(連結順・左右の子のindex)を保つこと。
    func testDestroyStack2() async throws {
      var storage = UnsafeTreeV2<Base>.create(minimumCapacity: 4)
      _ = storage.__construct_node(0)
      _ = storage.__construct_node(2)
      _ = storage.__construct_node(4)
      _ = storage.__construct_node(8)
      storage._buffer.header.___pushRecycle(storage._buffer.header[0])
      storage._buffer.header.___pushRecycle(storage._buffer.header[1])
      storage._buffer.header.___pushRecycle(storage._buffer.header[2])
      storage._buffer.header.___pushRecycle(storage._buffer.header[3])
      XCTAssertTrue(storage.check())
      storage.withMutableHeader { $0.count = 4 }
      let copy = storage.copy(minimumCapacity: 100)
      XCTAssertEqual(storage._buffer.header.___recycleNodes, copy._buffer.header.___recycleNodes)
      var (s, c) = (storage._buffer.header.recycleHead, copy._buffer.header.recycleHead)
      while s != storage.nullptr, c != storage.nullptr {
        XCTAssertEqual(
          s.pointee.__right_.index, c.pointee.__right_.index)
        XCTAssertEqual(
          s.pointee.__left_.index, c.pointee.__left_.index)
        (s, c) = (s.__left_, c.__left_)
      }
    }

    /// 入れ子の`do`ブロックで構築→破棄を繰り返した場合でも、recycle poolが
    /// 正しいLIFO順でノードを積み重ねること(ネストしたスコープでも整合する)。
    func testConstructDestroy() async throws {
      var storage = UnsafeTreeV2<Base>.create(minimumCapacity: 4)

      func checkPool(_ nodes: [_TrackingTag], line: UInt = #line) {
        XCTAssertEqual(storage._buffer.header.recycleHead.index, nodes[0], line: line)
        XCTAssertEqual(storage._buffer.header.___recycleNodes, nodes, line: line)
        XCTAssertEqual(storage._buffer.header.recycleCount, nodes.count, line: line)
      }

        do {
          let p = storage.__construct_node(-1)
          XCTAssertEqual(storage.count, 1)
          XCTAssertEqual(p.index, 0)
          storage.destroy(p)
          XCTAssertEqual(storage.count, 0)
          checkPool([0])
          XCTAssertEqual(storage.__left_(0), .nullptr)
        }
        do {
          let p = storage.__construct_node(-1)
          XCTAssertEqual(storage.count, 1)
          XCTAssertEqual(p.index, 0)
          do {
            let p = storage.__construct_node(-1)
            XCTAssertEqual(storage.count, 2)
            XCTAssertEqual(p.index, 1)
            storage.destroy(p)
            XCTAssertEqual(storage.count, 1)
            checkPool([1])
          }
          storage.destroy(p)
          XCTAssertEqual(storage.count, 0)
          checkPool([0, 1])
          XCTAssertEqual(storage.__left_(1), .nullptr)
        }
        do {
          let p = storage.__construct_node(-1)
          XCTAssertEqual(storage.count, 1)
          XCTAssertEqual(p.index, 0)
          do {
            let p = storage.__construct_node(-1)
            XCTAssertEqual(storage.count, 2)
            XCTAssertEqual(p.index, 1)
            do {
              let p = storage.__construct_node(-1)
              XCTAssertEqual(storage.count, 3)
              XCTAssertEqual(p.index, 2)
              storage.destroy(p)
              XCTAssertEqual(storage.count, 2)
              checkPool([2])
              XCTAssertEqual(storage.__left_(2), .nullptr)
            }
            storage.destroy(p)
            XCTAssertEqual(storage.count, 1)
            checkPool([1, 2])
            XCTAssertEqual(storage.__left_(2), .nullptr)
          }
          storage.destroy(p)
          checkPool([0, 1, 2])
          XCTAssertEqual(storage.__left_(2), .nullptr)
        }
    }

    /// `__insert_unique`で0..<5を挿入した木が`__tree_invariant`を満たし、
    /// `lower_bound`と前進走査(`__tree_next_iter`)で昇順に正しく値を返すこと。
    func testInsert() async throws {
      var storage = UnsafeTreeV2<Base>.create(minimumCapacity: 5)
      for i in 0..<5 {
        _ = storage.__insert_unique(i)
        XCTAssertTrue(storage.__tree_invariant(storage.__root))
      }
      checkTraversal(storage)
    }

    /// `.copy()`した木が、元の木と同じ構造(root/begin_nodeのindexと左右の子)を持ち、
    /// 走査結果も一致すること(CoWコピーの構造的忠実性)。
    func testInsert2() async throws {
      var storage = UnsafeTreeV2<Base>.create(minimumCapacity: 5)
      for i in 0..<5 {
        _ = storage.__insert_unique(i)
        XCTAssertTrue(storage.__tree_invariant(storage.__root))
      }
      let copy = storage.copy()
      XCTAssertTrue(copy.__tree_invariant(copy.__root))
      XCTAssertEqual(
        copy.__root.index,
        storage.__root.index)
      XCTAssertEqual(
        copy.__root.pointee.__left_.index,
        storage.__root.pointee.__left_.index)
      XCTAssertEqual(
        copy.__root.pointee.__right_.index,
        storage.__root.pointee.__right_.index)
      XCTAssertEqual(
        copy.__begin_node_.index, storage.__begin_node_.index)
      XCTAssertEqual(
        copy.__begin_node_.pointee.__parent_.index,
        storage.__begin_node_.pointee.__parent_.index)
      XCTAssertEqual(
        copy.__begin_node_.pointee.__right_.index,
        storage.__begin_node_.pointee.__right_.index)

      checkTraversal(copy)
      XCTAssertTrue(__tree_invariant(storage.__root))
    }

    private func checkTraversal(_ tree: UnsafeTreeV2<Base>, line: UInt = #line) {
      XCTAssertEqual(tree.lower_bound(3).index, 3, line: line)
      var node = tree.__begin_node_
      for expected in 0..<5 {
        XCTAssertEqual(node.__value_().pointee, expected, line: line)
        node = tree.__tree_next_iter(node)
      }
      XCTAssertEqual(node, tree.end, line: line)
    }

    /// `__retrieve_(.nullptr)`が`.failure(.null)`になること。
    func testRetrieveEtc() throws {
      let storage = UnsafeTreeV2<Base>.create(minimumCapacity: 5)
      XCTAssertEqual(storage.__retrieve_(.nullptr), .failure(.null))
    }

    /// 対応するノードがないタグを`___retrieve(tag:)`に渡すと`.failure(.missing)`になること。
    func testRetrieveMissingNode() throws {
      let storage = UnsafeTreeV2<Base>.create(minimumCapacity: 5)
      XCTAssertEqual(
        storage.___retrieve(tag: .tag(raw: 6, seal: 0)),
        .failure(.missing))
    }
    
    /// `description`に型名`"UnsafeTreeV2"`が含まれること。
    func testDescription() throws {
      let storage = UnsafeTreeV2<Base>.create(minimumCapacity: 5)
      XCTAssertTrue(storage.description.contains("UnsafeTreeV2"))
    }
  }
#endif
