import Foundation
import RedBlackTreeCollections
import XCTest

// 別スレッドへ渡したIndexと、元の木の解放が重なっても競合しないこと。
// データ競合の検出はThread Sanitizerで行う。
// `swift test --sanitize=thread --filter RedBlackTreeSetConcurrencyTests`
final class RedBlackTreeSetConcurrencyTests: RedBlackTreeTestCase {}

private final class SetBox: @unchecked Sendable {
  var set: RedBlackTreeSet<Int>?
}

extension RedBlackTreeSetConcurrencyTests {

  func test_indexDescription_whileOriginalTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let index = box.set!.startIndex
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          _ = index.description
          _ = index.debugDescription
        }
      }
    }
  }

  func test_indexValidation_onCopy_whileOriginalTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let index = box.set!.startIndex
      let end = box.set!.endIndex
      var other = box.set!
      other.insert(16)  // CoWで分離し、元の木を解放できる状態にする。
      let copy = other
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          XCTAssertTrue(copy.isElement(at: index))
          XCTAssertTrue(copy.isEnd(end))
        }
      }
    }
  }

  func test_indexRangeDescription_whileOriginalTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let range = box.set!.equalRange(8)
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          _ = range.description
          _ = range.debugDescription
        }
      }
    }
  }

  func test_indexRangeExpressionDescription_whileOriginalTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let expression = box.set!.startIndex ..< box.set!.endIndex
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          _ = expression.description
          _ = expression.debugDescription
        }
      }
    }
  }
}

extension RedBlackTreeSetConcurrencyTests {

  func test_sharedSet_concurrentIndexTraversal_preservesElements() {
    for _ in 0..<5 {
      let shared = RedBlackTreeSet(0..<64)
      DispatchQueue.concurrentPerform(iterations: 8) { _ in
        var values: [Int] = []
        var index = shared.startIndex
        while index != shared.endIndex {
          values.append(shared[index])
          index = shared.index(after: index)
        }
        XCTAssertEqual(values, Array(0..<64))
      }
    }
  }

  func test_sharedSet_readsWhileCopiesMutate_preservesOriginal() {
    for _ in 0..<5 {
      let shared = RedBlackTreeSet(0..<64)
      DispatchQueue.concurrentPerform(iterations: 8) { thread in
        if thread % 2 == 0 {
          var copy = shared
          // 容量指定あり・なしの両方で、共有元からのコピーを確かめる。
          if thread == 0 { copy.reserveCapacity(128) }
          copy.insert(1000 + thread)
          XCTAssertEqual(Array(copy), Array(0..<64) + [1000 + thread])
        } else {
          XCTAssertTrue(shared.contains(thread))
          XCTAssertEqual(shared.count, 64)
        }
      }
      XCTAssertEqual(Array(shared), Array(0..<64))
    }
  }
}

// 共有元を手放したあと、別々のコピーを並行に変更しても、各コピーが正しい結果になること。
// Thread Sanitizerでは、最後の所有者への移行を同期として認識しない報告が出るため保留する。
// 同じ報告は普通のクラスとisKnownUniquelyReferencedだけのCoWでも再現する（RBT-121 #1602・#1604）。
#if !THREAD_SANITIZER
extension RedBlackTreeSetConcurrencyTests {

  // 共有元を解放したあと、別々のコピーへ並行に insert する回帰テスト。
  // コピー元の寿命を保持する修正後もTSan報告が残る。
  // 実際の競合か、所有権移行をTSanが認識できない問題かは未確定。
  func test_concurrentInsertIntoCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeSet<Int>>]
      do {
        let base = RedBlackTreeSet(0..<64)
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<64 { copies[t].value.insert(1000 * (t + 1) + i) }
        XCTAssertEqual(copies[t].value.count, 128)
      }
    }
  }

  // 共有元を解放したあと、別々のコピーから並行に削除する再現テスト。
  // 各コピーの最初の削除で CoW が起き、削除位置を複製元から引き直す。
  func test_concurrentRemoveFromCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeSet<Int>>]
      do {
        let base = RedBlackTreeSet(0..<64)
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertEqual(copies[t].value.remove(i), i) }
        XCTAssertEqual(copies[t].value.count, 32)
      }
    }
  }

  func test_concurrentEraseExactlyFromCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeSet<Int>>]
      let index: RedBlackTreeSet<Int>.Index
      do {
        let base = RedBlackTreeSet(0..<64)
        index = base.index(base.startIndex, offsetBy: 10)
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        XCTAssertNotNil(copies[t].value.erase(exactly: index))
        XCTAssertEqual(copies[t].value.count, 63)
        XCTAssertFalse(copies[t].value.contains(10))
      }
    }
  }

  func test_concurrentEraseWhereFromCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeSet<Int>>]
      do {
        let base = RedBlackTreeSet(0..<64)
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        copies[t].value.erase(where: { $0 % 2 == 0 })
        XCTAssertEqual(copies[t].value.count, 32)
      }
    }
  }

  // 共有元を解放したあと、別々のコピーから境界式で並行に削除する再現テスト。
  func test_concurrentEraseBoundFromSetCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeSet<Int>>]
      do {
        let base = RedBlackTreeSet(0..<64)
        copies = (0..<8).map { _ in CopyBox(base) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertEqual(copies[t].value.erase(lowerBound(i)), i) }
        XCTAssertEqual(copies[t].value.count, 32)
      }
    }
  }

  // 共有元を解放したあと、別々に保持した範囲ビューのコピーから並行に取り出す再現テスト。
  // ビューを変数に取り出して共有したときに、ビュー側の一意化で複製が起きる。
  // 解放済みの複製元ノードを読む問題は Debug のアサーションでは止まらず、ASan で検出する。
  func test_concurrentRangeViewPopFirstFromSetCopiesAfterSourceReleased() {
    for _ in 0..<200 {
      let copies: [CopyBox<RedBlackTreeSet<Int>.SubSequence>]
      do {
        let base = RedBlackTreeSet(0..<64)
        let view = base[lowerBound(0) ..< upperBound(63)]
        copies = (0..<8).map { _ in CopyBox(view) }
      }
      DispatchQueue.concurrentPerform(iterations: 8) { t in
        for i in 0..<32 { XCTAssertEqual(copies[t].value.popFirst(), i) }
        XCTAssertEqual(copies[t].value.count, 32)
      }
    }
  }
}
#endif

extension RedBlackTreeSetConcurrencyTests {

  // 再現：Index の dump と、その木の所有者による removeAll が競合する（TSan で検出）。
  // dump は Mirror 経由で内部の description に届き、以前は _LazyTie の isDetached を読んでいた。
  func test_dumpIndexWhileOwnerRemovesAll() {
    for _ in 0..<200 {
      let owner = CopyBox(RedBlackTreeSet(0..<64))
      let index = owner.value.index(owner.value.startIndex, offsetBy: 5)
      DispatchQueue.concurrentPerform(iterations: 2) { t in
        if t == 0 {
          owner.value.removeAll(keepingCapacity: true)
        } else {
          var s = ""
          dump(index, to: &s)
          XCTAssertFalse(s.isEmpty)
        }
      }
    }
  }
}

private final class CopyBox<Value>: @unchecked Sendable {
  var value: Value
  init(_ value: Value) { self.value = value }
}
