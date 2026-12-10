// このファイル自体は整理整頓時に消さないこと
// 新しいテストを最初に書く下書き場所。整理整頓では中身を各型の仕様ファイルへ移してよいが、
// このファイルと、ひな形のメソッドは残すこと。
import XCTest

#if ENABLE_HEAVY_PERFORMANCE_TEST && ENABLE_UNSAFE_LAZY_DETACH
import Dispatch
import Synchronization
#endif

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

  // 再現：共有元を誰も保持しないまま、別々のコピーへ並行に insert すると落ちる。
  // 既存の並行テストは共有元を最後まで保持しているため、この組み合わせを通らない。
  // Debug では UnsafeTreeV2+BufferHeader.swift の「特殊ノードの取得要求をされないこと」で止まる。
  func test_concurrentInsertIntoCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies = UnsafeMutablePointer<RedBlackTreeSet<Int>>.allocate(capacity: 8)
      do {
        let base = RedBlackTreeSet(0..<64)
        for t in 0..<8 { (copies + t).initialize(to: base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<64 { copies[t].insert(1000 * (t + 1) + i) }
        XCTAssertEqual(copies[t].count, 128)
      }
      copies.deinitialize(count: 8)
      copies.deallocate()
    }
  }

  // 再現：Index の dump と、その木の所有者による removeAll が競合する（TSan で検出）。
  // dump は Mirror 経由で内部の description に届き、_LazyTie の isDetached を読む。
  func test_dumpIndexWhileOwnerRemovesAll() {
    for _ in 0..<200 {
      let owner = UnsafeMutablePointer<RedBlackTreeSet<Int>>.allocate(capacity: 1)
      owner.initialize(to: RedBlackTreeSet(0..<64))
      let index = owner.pointee.index(owner.pointee.startIndex, offsetBy: 5)
      DispatchQueue.concurrentPerform(iterations: 2) { t in
        if t == 0 {
          owner.pointee.removeAll(keepingCapacity: true)
        } else {
          var s = ""
          dump(index, to: &s)
          XCTAssertFalse(s.isEmpty)
        }
      }
      owner.deinitialize(count: 1)
      owner.deallocate()
    }
  }

  #if DEBUG && !ENABLE_UNSAFE_LAZY_DETACH
  // 再現：内部 Iterator 4 型の Sendable 条件に Source が含まれず、非 Sendable な Source でも通る。
  // このメソッドがコンパイルできること自体が穴の再現。条件を直すとコンパイルエラーになる。
  func test_internalIteratorsAcceptNonSendableSource() {
    func requireSendable<T: Sendable>(_: T.Type) {}
    requireSendable(UnsafeIterator._Payload<RedBlackTreeSet<Int>.Base, _NonSendableNodeSource>.self)
    requireSendable(UnsafeIterator._Key<RedBlackTreeDictionary<Int, Int>.Base, _NonSendableNodeSource>.self)
    requireSendable(UnsafeIterator._MappedValue<RedBlackTreeDictionary<Int, Int>.Base, _NonSendableNodeSource>.self)
    requireSendable(UnsafeIterator._KeyValue<RedBlackTreeDictionary<Int, Int>.Base, _NonSendableNodeSource>.self)
  }
  #endif

  #if ENABLE_HEAVY_PERFORMANCE_TEST && ENABLE_UNSAFE_LAZY_DETACH
  // 従来版の初回公開は競合し得るため、TSan とは別に Release で実行する。
  // 初回公開で同じ参照と初期化済みの値を観測することを確認する。
  // 有限回の実行であり、公開順序が崩れていても必ず検出できるとは限らない。
  func test_concurrentFirstIndexReadsObserveSameInitializedReference() throws {
    for round in 0..<1_000 {
      // 容量を指定し、初期化済みの空シングルトンを避ける。ここではまだ Index を作らない。
      // Sendable に適合しない従来版を、この競合の観測に限って意図的に共有する。
      nonisolated(unsafe) let set = RedBlackTreeSet<Int>(minimumCapacity: 1)
      let observations = Mutex<[(ObjectIdentifier, Bool)]>([])
      DispatchQueue.concurrentPerform(iterations: 6) { _ in
        let tie = set.endIndex.lazyDetach
        // isDetached と同じ Bool を、結果記録用ロックを取る前に読む。
        let detached = tie.withUnsafeMutablePointerToHeader { $0.pointee }
        let id = ObjectIdentifier(tie)
        observations.withLock { $0.append((id, detached)) }
      }
      let published = set.endIndex.lazyDetach
      XCTAssertFalse(published === _emptyLazyDetach, "round \(round)")
      observations.withLock { results in
        for (id, detached) in results {
          XCTAssertEqual(id, ObjectIdentifier(published), "round \(round)")
          XCTAssertFalse(detached, "round \(round)")
        }
      }
    }
  }
  #endif

}

#if DEBUG && !ENABLE_UNSAFE_LAZY_DETACH
// 非 Sendable な参照を持つ Source。内部 Iterator の Sendable 条件の再現に使う。
final class _NonSendableNodeSource: IteratorProtocol {
  var count = 0
  func next() -> UnsafeMutablePointer<UnsafeNode>? { nil }
}
#endif
