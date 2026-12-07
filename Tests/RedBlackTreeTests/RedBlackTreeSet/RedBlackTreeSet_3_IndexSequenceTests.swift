@testable import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetIndexRangeTests: RedBlackTreeTestCase {

  func testIsElementAndIsEndDistinguishElementFromEnd() {
    let set: RedBlackTreeSet = [0, 1, 2]

    XCTAssertTrue(set.isElement(at: set.startIndex))
    XCTAssertFalse(set.isEnd(set.startIndex))
    XCTAssertFalse(set.isElement(at: set.endIndex))
    XCTAssertTrue(set.isEnd(set.endIndex))
  }

  func testIsEndRecognizesEmptySetEndIndex() {
    let set = RedBlackTreeSet<Int>()

    XCTAssertFalse(set.isElement(at: set.endIndex))
    XCTAssertTrue(set.isEnd(set.endIndex))
  }

  func testIsElementAndIsEndRejectStaleIndex() {
    var set: RedBlackTreeSet = [0, 1, 2]
    let index = set.find(1)

    XCTAssertEqual(set.remove(at: index), 1)
    XCTAssertFalse(set.isElement(at: index))
    XCTAssertFalse(set.isEnd(index))
  }

  func testIsElementAndIsEndResolveIndicesInCopiedTree() {
    let source: RedBlackTreeSet = [0, 1, 2]
    let copy = source

    XCTAssertTrue(copy.isElement(at: source.find(1)))
    XCTAssertTrue(copy.isEnd(source.endIndex))
  }

  /// 発行元の木が解放されたIndexでも、CoWで分岐して生き残った木では対応する要素へ
  /// 解決できること(`IndexValidity.md`の「デタッチ済み」行)。
  func testIndexOutlivingItsOriginResolvesInSurvivingCopy() {
    @inline(never)
    func makeSurvivingCopyAndIndex() -> (
      RedBlackTreeSet<Int>, RedBlackTreeSet<Int>.Index
    ) {
      let source: RedBlackTreeSet = [0, 1, 2]
      var copy = source
      copy.insert(3)  // CoWでcopyが専用のバッファを持ち、sourceは元のバッファを持つ
      return (copy, source.find(1))
    }

    // ここでsourceのバッファが解放され、Indexの発行元は失われる
    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertTrue(copy.isElement(at: index))
    XCTAssertEqual(copy[index], 1)
  }

  /// 発行元の木が解放されたIndexは、生き残った木で対応するnodeが削除・再利用されて
  /// いれば拒否されること(`IndexValidity.md`の「デタッチ済み + 世代違い」行)。
  func testIndexOutlivingItsOriginIsRejectedAfterSurvivingCopyRecyclesItsNode()
  {
    @inline(never)
    func makeSurvivingCopyAndIndex() -> (
      RedBlackTreeSet<Int>, RedBlackTreeSet<Int>.Index
    ) {
      let source: RedBlackTreeSet = [0, 1, 2]
      var copy = source
      copy.remove(1)  // CoWが起き、copyでnodeが削除される
      copy.insert(1)  // 同じslotが新しい世代で再利用される
      return (copy, source.find(1))
    }

    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertFalse(copy.isElement(at: index))
    XCTAssertFalse(copy.isEnd(index))
    XCTAssertTrue(copy.contains(1), "要素自体はcopyに存在する")
  }

  /// コピー後に片方をCoW変異させても、発行元(コピー元)に対するIndexの有効性チェックは影響を受けないこと
  func testIndexValidityAgainstOriginIsUnaffectedByCopyThenMutateCoW() throws {
    var b = RedBlackTreeSet<Int>(0 ..< 20)
    let a = b
    XCTAssertTrue(b.isElement(at: a.startIndex))
    XCTAssertTrue(a.isElement(at: b.startIndex))
    XCTAssertEqual(a.startIndex, b.startIndex)

    let b0 = b.startIndex
    b.removeFirst()  // この時点でCoWが発生する

    XCTAssertTrue(b0._index.isValid, "発行元(a)に対するチェックは有効を示す")
    // CoWで分岐した相手の変更は、このIndexの有効性に影響しない(`Design-RuntimeChecks.md`の
    // 「状態ごとの結果」、`IndexValidity.md`の「CoWで分岐した木」列)。
    XCTAssertTrue(a.isElement(at: b0), "直感に反するが、発行元では引き続き要素として扱われる")
    XCTAssertEqual(b.sorted(), Array(1 ..< 20))

    XCTAssertFalse(b.isElement(at: b0), "CoW後のb自身に対しては無効化されていること")
  }

  /// コピー後に連続してCoW変異(removeLast→removeFirst)させた場合、2回目以降はCoWが発生せず、Indexが正しく無効化されること
  func testIndexValidityAfterConsecutiveMutationsWithOnlyFirstTriggeringCoW()
    throws
  {
    var b = RedBlackTreeSet<Int>(0 ..< 20)
    let a = b
    XCTAssertTrue(b.isElement(at: a.startIndex))
    XCTAssertTrue(a.isElement(at: b.startIndex))
    XCTAssertEqual(a.startIndex, b.startIndex)

    b.removeLast()  // この時点でCoWが発生する
    let b0 = b.startIndex
    b.removeFirst()  // CoWは発生しない(既にユニーク)

    XCTAssertFalse(b0._index.isValid)
    XCTAssertFalse(b.isElement(at: b0))
    // Indexは受け取り側の木のnodeとだけ照合する(`Design-RuntimeChecks.md`の「状態ごとの結果」)。
    XCTAssertTrue(a.isElement(at: b0), "ソース側世代チェックが省略されているため")
    XCTAssertEqual(b.sorted(), Array(1 ..< 19))
  }

  /// formIndex(after:)/(before:) がindex(after:)/(before:)と同じ順序で全要素を辿り、境界で正しく停止すること
  func testFormIndexAfterAndBeforeMatchIndexAfterAndBeforeTraversal() {
    let set = RedBlackTreeSet<Int>(0 ..< 5)

    var forward: [Int] = []
    var i = set.startIndex
    while i != set.endIndex {
      forward.append(set[i])
      set.formIndex(after: &i)
    }
    XCTAssertEqual(forward, [0, 1, 2, 3, 4])
    XCTAssertEqual(i, set.endIndex)

    var backward: [Int] = []
    var j = set.endIndex
    while j != set.startIndex {
      set.formIndex(before: &j)
      backward.append(set[j])
    }
    XCTAssertEqual(backward, [4, 3, 2, 1, 0])
  }
}

#if ENABLE_EXPERIMENTAL_TSAN_SAFE
// TODO: いつかなおす
// withMutableHeaderを経由するため、書き込みが衝突してると判定される
// withMutableHeaderを経由してる理由は性能だったので、安直に触れないのであとまわし
extension RedBlackTreeSetIndexRangeTests {
  /// letで共有した木から複数スレッドが同時に最初のIndexを作っても、同じ位置のIndexが一致すること
  /// （RBT-008: _lazyDetachの初回生成の競合。修正前はReleaseで食い違い、TSanでdata raceになった）。
  func testConcurrentFirstIndexCreationAgrees() {
    nonisolated(unsafe) let indices = UnsafeMutablePointer<
      RedBlackTreeSet<Int>.Index?
    >
    .allocate(capacity: 2)
    indices.initialize(repeating: nil, count: 2)
    defer {
      indices.deinitialize(count: 2);
      indices.deallocate()
    }
    var mismatches = 0
    for trial in 0 ..< 20_000 {
      var set = RedBlackTreeSet<Int>()
      set.insert(trial)
      let shared = set
      DispatchQueue.concurrentPerform(iterations: 2) { thread in
        indices[thread] = shared.startIndex
      }
      if indices[0]! != indices[1]! || indices[0]! != shared.startIndex {
        mismatches += 1
      }
    }
    XCTAssertEqual(mismatches, 0)
  }
}
#endif

// MARK: - CustomStringConvertible / CustomDebugStringConvertible

// 表示の書式は契約ではないので固定しない。削除済みのIndexや、木が先に解放されたIndexを表示しても
// 止まらないことだけを確かめる。
extension RedBlackTreeSetIndexRangeTests {

  func test_description_smoke_forValidEndRemovedAndOrphanedIndices() {
    var container: RedBlackTreeSet<Int> = [1, 3, 5]
    let index = container.lowerBound(3)

    let indices = [index, container.startIndex, container.endIndex]
    for index in indices {
      XCTAssertFalse(index._index.description.isEmpty)
      XCTAssertFalse(index._index.debugDescription.isEmpty)
    }

    let ranges = [container.equalRange(3), container.equalRange(9)]
    for range in ranges {
      XCTAssertFalse(range.description.isEmpty)
      XCTAssertFalse(range.debugDescription.isEmpty)
    }

    let expressions = [
      container.startIndex._index ..< container.endIndex._index,
      container.startIndex._index ... index._index,
      ..<container.endIndex._index,
      ...index._index,
      index._index...,
    ]
    for expression in expressions {
      XCTAssertFalse(expression.description.isEmpty)
      XCTAssertFalse(expression.debugDescription.isEmpty)
    }

    _ = container.remove(at: index)
    XCTAssertFalse(index._index.description.isEmpty)

    var orphan: RedBlackTreeSet<Int>.Index
    do {
      let temporary: RedBlackTreeSet<Int> = [1, 3, 5]
      orphan = temporary.startIndex
    }
    XCTAssertFalse(orphan._index.description.isEmpty)
  }
}
