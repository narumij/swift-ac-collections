#if DEBUG
@testable import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetRemovalInternalXCTests: RedBlackTreeTestCase,
  _UnsafeNodePtrType
{

  func testNodeHolder_releaseDefersRecyclingUntilTheReceiverDestroysTheNode() {
    var set = RedBlackTreeSet(1...1)
    let node = set.__tree_.__begin_node_
    let generation = node.pointee.___recycle_count
    let taken = set.__tree_.__with_removed_node(node) {
      (holder: consuming NodeHolder<RedBlackTreeSet<Int>._Tree, _UnsafeNode>) in
      holder.release()
    }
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

  func testUncheckedRemovalAdvancesTheBeginNodeUntilEmpty() {
    var set = RedBlackTreeSet(0 ..< 5)

    for expected in 0 ..< 5 {
      let removed = set.__tree_.___unchecked_remove(
        at: set.__tree_.__begin_node_
      )
      XCTAssertEqual(removed.payload, expected)
      XCTAssertEqual(set + [], Array((expected + 1) ..< 5))
    }

    XCTAssertTrue(set.isEmpty)
  }

  func
    testEmplaceHintUniqueInsertsNewKeyRejectsDuplicateThenInsertsAnotherNewKey()
  {
    var set = RedBlackTreeSet<Int>(0 ..< 10)
    set.__tree_.ensureCapacity()

    let hint = set._start

    for (key, expectedInsert, count) in [(-1, true, 11), (-1, false, 11), (-2, true, 12)] {
      let (h, inserted) = set.__tree_.__emplace_hint_unique(hint, nil, key)
      XCTAssertEqual(inserted, expectedInsert)
      XCTAssertEqual(set.__tree_.__get_value(h).pointee, key)
      XCTAssertEqual(set.count, count)
      if expectedInsert { XCTAssertTrue(set.contains(key)) }
    }
  }

  func testFindEqualWithHintCoversEveryBranch() {
    let nullnode = _NodePtr.nullptr.pointee

    var set = RedBlackTreeSet<Int>(stride(from: 0, through: 90, by: 10))
    set.__tree_.ensureCapacity()

    let tree = set.__tree_

    func node(_ key: Int) -> _NodePtr {
      let (_, child) = tree.__find_equal(key)
      XCTAssertNotEqual(child.pointee, tree.nullptr)
      return child.pointee
    }

    var dummy = tree.nullptr

    func find(_ hint: _NodePtr, _ value: Int) -> (_NodePtr, _NodeRef, _NodePtr)
    {
      dummy = .nullptr
      let (parent, child) = tree.__find_equal(hint, &dummy, value)
      XCTAssertEqual(tree.nullptr.pointee, nullnode)
      return (parent, child, dummy)
    }

    // v == *hint
    do {
      let hint = node(40)
      let (parent, child, dummy) = find(hint, 40)
      XCTAssertEqual(parent, hint)
      XCTAssertEqual(child.pointee, hint)
      XCTAssertEqual(dummy, hint)
    }

    // before: hint == begin → prior == begin → hint.left == nullptr
    do {
      let hint = node(0)
      let (_, child, _) = find(hint, -5)
      XCTAssertEqual(child.pointee, tree.nullptr)
    }

    // before: prev < v < hint, hint.left != nullptr → return (prior, prior.right)
    do {
      let hint = stride(from: 0, through: 90, by: 10).map(node)
        .first { $0.__left_ != tree.nullptr }!
      let prior = tree.__tree_prev_iter(hint)
      let value =
        (tree.__get_value(prior).pointee + tree.__get_value(hint).pointee) / 2

      let (parent, child, _) = find(hint, value)
      XCTAssertEqual(parent, prior)
      XCTAssertEqual(child.pointee, tree.nullptr)
    }

    // before: v <= prev(hint) → fallback __find_equal(v)
    do {
      let hint = node(50)
      let (_, child, _) = find(hint, 5)
      XCTAssertEqual(child.pointee, tree.nullptr)
    }

    // after: hint == maximum → next == end → hint.right == nullptr
    do {
      let hint = node(90)
      let (_, child, _) = find(hint, 95)
      XCTAssertEqual(child.pointee, tree.nullptr)
    }

    // after: hint < v < next, hint.right != nullptr → return (next, next.left)
    do {
      let hint = stride(from: 0, through: 90, by: 10).map(node)
        .first { $0.__right_ != tree.nullptr }!
      let next = tree.__tree_next_iter(hint)
      let value =
        (tree.__get_value(hint).pointee + tree.__get_value(next).pointee) / 2

      let (parent, child, _) = find(hint, value)
      XCTAssertEqual(parent, next)
      XCTAssertEqual(child.pointee, tree.nullptr)
    }

    // after: next <= v → fallback __find_equal(v)
    do {
      let hint = node(40)
      let (_, child, _) = find(hint, 85)
      XCTAssertEqual(child.pointee, tree.nullptr)
    }

    // hint == end
    do {
      let (_, child, _) = find(tree.end, 95)
      XCTAssertEqual(child.pointee, tree.nullptr)
    }
  }

  /// 挿入・削除を繰り返しても、破棄済みスロットが再利用されバケットが増えないこと
  func testRepeatedInsertAndRemoveReusesSlotsWithoutGrowingFreshPool() {
    var set = RedBlackTreeSet<Int>(minimumCapacity: 100)

    for _ in 0 ..< 1000 {
      for i in 0 ..< 100 { set.insert(i) }
      for i in 0 ..< 100 { set.remove(i) }
    }

    XCTAssertEqual(
      set.__tree_._buffer.header.freshBucketHead?.pointee.count,
      100
    )
    XCTAssertEqual(set.capacity, 100)
  }

  /// removeAll(keepingCapacity: true)がバケット自体を保持したまま再利用可能な状態に戻すこと
  func testRemoveAllKeepingCapacityPreservesFreshBucketForReuse() {
    var set = RedBlackTreeSet<Int>(minimumCapacity: 100)
    let head = set.__tree_._buffer.header.freshBucketHead
    XCTAssertEqual(set.__tree_._buffer.header.freshPoolActualCapacity, 100)

    for i in 0 ..< 100 { set.insert(i) }
    for i in 0 ..< 100 { set.remove(i) }
    XCTAssertEqual(set.__tree_._buffer.header.freshPoolActualCapacity, 100)

    set.removeAll(keepingCapacity: true)
    XCTAssertEqual(set.__tree_._buffer.header.freshPoolActualCapacity, 100)
    XCTAssertEqual(set.__tree_._buffer.header.freshBucketHead, head)
    XCTAssertEqual(set.capacity, 100)
  }

  /// removeAll(keepingCapacity: false)がバケットを解放し、容量0の状態に戻すこと
  func testRemoveAllWithoutKeepingCapacityReleasesFreshBucket() {
    var set = RedBlackTreeSet<Int>()
    let head = set.__tree_._buffer.header.freshBucketHead
    XCTAssertEqual(set.__tree_._buffer.header.freshPoolActualCapacity, 0)

    for i in 0 ..< 100 { set.insert(i) }
    for i in 0 ..< 100 { set.remove(i) }
    set.removeAll(keepingCapacity: false)

    XCTAssertEqual(set.__tree_._buffer.header.freshPoolActualCapacity, 0)
    XCTAssertEqual(set.__tree_._buffer.header.freshBucketHead, head)
    XCTAssertEqual(set.capacity, 0)
  }
}

extension RedBlackTreeSetRemovalInternalXCTests {

  func test_eraseReversedRange_throwsInvalidRangeWithoutRemovingElements() {
    var set: RedBlackTreeSet<Int> = [1, 2, 3]
    let range = set.__tree_.__purified_safe_(set.find(3)..<set.find(1)).relative(to: set.__tree_)

    XCTAssertThrowsError(try set.__tree_.___erase_range_with_many_care(_range: range)) {
      XCTAssertEqual($0 as? _SealError, .invalidRange)
    }
    XCTAssertEqual(Array(set), [1, 2, 3])
  }

  func test_eraseWhereReversedRange_returnsInvalidRangeBeforeEvaluatingPredicate() {
    var set: RedBlackTreeSet<Int> = [1, 2, 3]
    let range = set.__tree_.__purified_safe_(set.find(3)..<set.find(1)).relative(to: set.__tree_)

    let result = set.__tree_.___erase_validate_range_if_with_many_care(range) { _ in
      XCTFail("逆順の範囲では述語を評価しない")
      return true
    }
    XCTAssertEqual(result.error, .invalidRange)
    XCTAssertEqual(Array(set), [1, 2, 3])
  }
}
#endif
