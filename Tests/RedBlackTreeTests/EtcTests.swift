// このファイル自体は整理整頓時に消さないこと
// 新しいテストを最初に書く下書き場所。整理整頓では中身を各型の仕様ファイルへ移してよいが、
// このファイルと、ひな形のメソッドは残すこと。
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

  #if false  // 共有元の寿命を保証する修正後に再開する。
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
  #endif

  #if false
  // 再現：Index の dump と、その木の所有者による removeAll が競合する（TSan で検出）。
  // dump は Mirror 経由で内部の description に届き、以前は _LazyTie の isDetached を読んでいた。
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
  #endif
}
