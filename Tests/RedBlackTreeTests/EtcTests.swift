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

  #if !THREAD_SANITIZER  // RBT-121: 原因未確定のためTSan時だけ保留。
  // 共有元を解放したあと、別々のコピーへ並行に insert する回帰テスト。
  // コピー元の寿命を保持する修正後もTSan報告が残る。
  // 実際の競合か、所有権移行をTSanが認識できない問題かは未確定。
  func test_concurrentInsertIntoCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [EtcSetBox]
      do {
        let base = RedBlackTreeSet(0..<64)
        copies = (0..<8).map { _ in EtcSetBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<64 { copies[t].set.insert(1000 * (t + 1) + i) }
        XCTAssertEqual(copies[t].set.count, 128)
      }
    }
  }

  // 共有元を解放したあと、別々のコピーから並行に削除する再現テスト。
  // 各コピーの最初の削除で CoW が起き、削除位置を複製元から引き直す。
  func test_concurrentRemoveFromCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [EtcSetBox]
      do {
        let base = RedBlackTreeSet(0..<64)
        copies = (0..<8).map { _ in EtcSetBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertEqual(copies[t].set.remove(i), i) }
        XCTAssertEqual(copies[t].set.count, 32)
      }
    }
  }

  func test_concurrentEraseExactlyFromCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [EtcSetBox]
      let index: RedBlackTreeSet<Int>.Index
      do {
        let base = RedBlackTreeSet(0..<64)
        index = base.index(base.startIndex, offsetBy: 10)
        copies = (0..<8).map { _ in EtcSetBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        XCTAssertNotNil(copies[t].set.erase(exactly: index))
        XCTAssertEqual(copies[t].set.count, 63)
        XCTAssertFalse(copies[t].set.contains(10))
      }
    }
  }

  func test_concurrentEraseWhereFromCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [EtcSetBox]
      do {
        let base = RedBlackTreeSet(0..<64)
        copies = (0..<8).map { _ in EtcSetBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        copies[t].set.erase(where: { $0 % 2 == 0 })
        XCTAssertEqual(copies[t].set.count, 32)
      }
    }
  }

  func test_concurrentEraseUniqueFromMultiSetCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [EtcMultiSetBox]
      do {
        let base = RedBlackTreeMultiSet((0..<64).flatMap { [$0, $0] })
        copies = (0..<8).map { _ in EtcMultiSetBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertTrue(copies[t].set.eraseUnique(i)) }
        XCTAssertEqual(copies[t].set.count, 96)
      }
    }
  }

  func test_concurrentEraseMultiFromMultiSetCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [EtcMultiSetBox]
      do {
        let base = RedBlackTreeMultiSet((0..<64).flatMap { [$0, $0] })
        copies = (0..<8).map { _ in EtcMultiSetBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertEqual(copies[t].set.eraseMulti(i), 2) }
        XCTAssertEqual(copies[t].set.count, 64)
      }
    }
  }

  // 共有元を解放したあと、別々のコピーへ並行に subscript で書き込む再現テスト。
  func test_concurrentSubscriptUpdateIntoDictionaryCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [EtcDictionaryBox]
      do {
        let base = RedBlackTreeDictionary(uniqueKeysWithValues: (0..<64).map { ($0, $0) })
        copies = (0..<8).map { _ in EtcDictionaryBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<64 { copies[t].dict[i] = -i }
        XCTAssertEqual(copies[t].dict.count, 64)
        XCTAssertEqual(copies[t].dict[10], -10)
      }
    }
  }

  func test_concurrentSubscriptInsertIntoDictionaryCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [EtcDictionaryBox]
      do {
        let base = RedBlackTreeDictionary(uniqueKeysWithValues: (0..<64).map { ($0, $0) })
        copies = (0..<8).map { _ in EtcDictionaryBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<64 { copies[t].dict[1000 * (t + 1) + i] = i }
        XCTAssertEqual(copies[t].dict.count, 128)
      }
    }
  }

  func test_concurrentSubscriptRemoveFromDictionaryCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [EtcDictionaryBox]
      do {
        let base = RedBlackTreeDictionary(uniqueKeysWithValues: (0..<64).map { ($0, $0) })
        copies = (0..<8).map { _ in EtcDictionaryBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { copies[t].dict[i] = nil }
        XCTAssertEqual(copies[t].dict.count, 32)
        XCTAssertNil(copies[t].dict[10])
      }
    }
  }
  #endif

  // 再現：Index の dump と、その木の所有者による removeAll が競合する（TSan で検出）。
  // dump は Mirror 経由で内部の description に届き、以前は _LazyTie の isDetached を読んでいた。
  func test_dumpIndexWhileOwnerRemovesAll() {
    for _ in 0..<200 {
      let owner = EtcSetBox(RedBlackTreeSet(0..<64))
      let index = owner.set.index(owner.set.startIndex, offsetBy: 5)
      DispatchQueue.concurrentPerform(iterations: 2) { t in
        if t == 0 {
          owner.set.removeAll(keepingCapacity: true)
        } else {
          var s = ""
          dump(index, to: &s)
          XCTAssertFalse(s.isEmpty)
        }
      }
    }
  }
}

private final class EtcSetBox: @unchecked Sendable {
  var set: RedBlackTreeSet<Int>
  init(_ set: RedBlackTreeSet<Int>) { self.set = set }
}

private final class EtcMultiSetBox: @unchecked Sendable {
  var set: RedBlackTreeMultiSet<Int>
  init(_ set: RedBlackTreeMultiSet<Int>) { self.set = set }
}

private final class EtcDictionaryBox: @unchecked Sendable {
  var dict: RedBlackTreeDictionary<Int, Int>
  init(_ dict: RedBlackTreeDictionary<Int, Int>) { self.dict = dict }
}
