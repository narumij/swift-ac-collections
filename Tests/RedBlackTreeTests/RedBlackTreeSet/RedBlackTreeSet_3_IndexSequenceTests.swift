import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetIndexRangeTests: RedBlackTreeTestCase {

  func testIsElementAndIsEndDistinguishElementFromEnd() {
    let set: RedBlackTreeSet = [0, 1, 2]

    XCTAssertTrue(set.isElement(at: set.startIndex))
    XCTAssertFalse(set.isEnd(set.startIndex))

    for tree in [set, RedBlackTreeSet<Int>()] {
      XCTAssertFalse(tree.isElement(at: tree.endIndex), "count = \(tree.count)")
      XCTAssertTrue(tree.isEnd(tree.endIndex), "count = \(tree.count)")
    }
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
  /// 解決できること(`IndexValidity.md`の「元ストレージ解放済み」行)。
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

  /// 発行元の木が解放されたIndexは、生き残った木で対応する要素を削除した後、
  /// 同じキーを挿入し直しても無効のままであること(`IndexValidity.md`の「元ストレージ解放済み + 世代違い」行)。
  func testIndexOutlivingItsOriginIsRejectedAfterSurvivingCopyRemovesAndReinsertsItsElement()
  {
    @inline(never)
    func makeSurvivingCopyAndIndex() -> (
      RedBlackTreeSet<Int>, RedBlackTreeSet<Int>.Index
    ) {
      let source: RedBlackTreeSet = [0, 1, 2]
      var copy = source
      copy.remove(1)  // copy側で対応する要素を削除する
      copy.insert(1)  // 同じキーを挿入し直す
      return (copy, source.find(1))
    }

    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertEqual(copy.count, 3, "削除・再挿入後のcopyは3要素を持つ")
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

    // CoWで分岐した相手の変更は、このIndexの有効性に影響しない(`Design-RuntimeChecks.md`の
    // 「状態ごとの結果」、`IndexValidity.md`の「CoWで分岐した木」列)。
    XCTAssertTrue(a.isElement(at: b0), "直感に反するが、発行元では引き続き要素として扱われる")
    XCTAssertEqual(b.sorted(), Array(1 ..< 20))

    XCTAssertFalse(b.isElement(at: b0), "CoW後のb自身に対しては無効化されていること")
  }

  /// コピー側で末尾を削除してから取得した先頭Indexは、先頭の削除後にはコピー側で無効となる。
  /// 変更していない元の集合では、対応する要素を引き続き参照できること。
  func testIndexValidityAfterConsecutiveRemovalsInCopy()
    throws
  {
    var b = RedBlackTreeSet<Int>(0 ..< 20)
    let a = b
    XCTAssertTrue(b.isElement(at: a.startIndex))
    XCTAssertTrue(a.isElement(at: b.startIndex))
    XCTAssertEqual(a.startIndex, b.startIndex)

    b.removeLast()  // この時点でCoWが発生する
    let b0 = b.startIndex
    b.removeFirst()  // b0が指していた要素を削除する

    XCTAssertFalse(b.isElement(at: b0))
    XCTAssertTrue(a.isElement(at: b0), "元の集合には対応する要素が残っている")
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

// 旧lazyDetachの初回公開競合に対する回帰テスト。現在のIndex生成でも一致を確認する。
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

// MARK: - CustomStringConvertible / CustomDebugStringConvertible

// 表示の書式は契約ではないので固定しない。削除済みのIndexや、木が先に解放されたIndexを表示しても
// 止まらないことだけを確かめる。
extension RedBlackTreeSetIndexRangeTests {

  func test_description_smoke_forValidEndRemovedAndOrphanedIndices() {
    var container: RedBlackTreeSet<Int> = [1, 3, 5]
    let index = container.lowerBound(3)

    let indices = [index, container.startIndex, container.endIndex]
    for index in indices {
      XCTAssertFalse(index.description.isEmpty)
      XCTAssertFalse(index.debugDescription.isEmpty)
    }

    let ranges = [container.equalRange(3), container.equalRange(9)]
    for range in ranges {
      XCTAssertFalse(range.description.isEmpty)
      XCTAssertFalse(range.debugDescription.isEmpty)
    }

    let expressions = [
      container.startIndex ..< container.endIndex,
      container.startIndex ... index,
      ..<container.endIndex,
      ...index,
      index...,
    ]
    for expression in expressions {
      XCTAssertFalse(expression.description.isEmpty)
      XCTAssertFalse(expression.debugDescription.isEmpty)
    }

    _ = container.remove(at: index)
    XCTAssertFalse(index.description.isEmpty)

    var orphan: RedBlackTreeSet<Int>.Index
    do {
      let temporary: RedBlackTreeSet<Int> = [1, 3, 5]
      orphan = temporary.startIndex
    }
    XCTAssertFalse(orphan.description.isEmpty)
  }
}

extension RedBlackTreeSetIndexRangeTests {

  func test_containsSubrange_rejectsReversedEndpointsBeforeAndAfterInsertion() throws {
    var set = RedBlackTreeSet([2,4])
    let i = set.find(4)
    let j = set.find(2)
    XCTAssertFalse(set.containsSubrange(i..<j))
    XCTAssertFalse(set.containsSubrange(set.find(4)...set.find(2)))
    set.insert(3)
    XCTAssertFalse(set.containsSubrange(i..<j))
    XCTAssertFalse(set.containsSubrange(i...j))  // false
  }

  func test_set_savedIndicesAndRangesAcrossSuccessiveCopies() {
    typealias Tree = RedBlackTreeSet<Int>
    func label(_ element: Tree.Element) -> String {
      String(element)
    }

    var original = Tree()
    original.insert(5)
    original.insert(1)
    original.insert(6)
    original.insert(0)
    let one = original.index(before: original.upperBound(1))
    let end = original.endIndex
    let ones = original.equalRange(1)
    let gap = original.equalRange(2)
    let last = original.equalRange(6)

    var middle = original
    middle.insert(3)
    let five = middle.lowerBound(5)
    var tree = middle
    tree.insert(2)
    tree.insert(4)
    tree.insert(7)
    tree.insert(-1)

    let currentOne = tree.index(before: tree.upperBound(1))
    let currentFive = tree.lowerBound(5)
    XCTAssertEqual(tree.distance(from: one, to: five), 4)
    XCTAssertEqual(tree.distance(from: currentFive, to: one), -4)
    XCTAssertEqual(tree.distance(from: end, to: one), -7)
    XCTAssertEqual(tree.distance(from: one, to: currentOne), 0)

    func check(_ index: Tree.Index, _ expected: String, line: UInt = #line) {
      guard tree.isElement(at: index) else { return XCTFail("Expected an element", line: line) }
      XCTAssertEqual(label(tree[index]), expected, line: line)
    }
    check(tree.index(after: one), "2")
    check(tree.index(before: end), "7")
    check(tree.index(end, offsetBy: -3), "5")
    var position = one
    tree.formIndex(&position, offsetBy: 7)
    XCTAssertTrue(tree.isEnd(position))

    func checkLimit(_ start: Tree.Index, _ limit: Tree.Index, _ distance: Int, _ expected: String) {
      guard let reached = tree.index(start, offsetBy: distance, limitedBy: limit) else {
        return XCTFail("Expected to reach the limit")
      }
      check(reached, expected)
      let past = distance + distance.signum()
      XCTAssertNil(tree.index(start, offsetBy: past, limitedBy: limit))
      var index = start
      XCTAssertFalse(tree.formIndex(&index, offsetBy: past, limitedBy: limit))
      check(index, expected)
    }
    checkLimit(one, five, 4, "5")
    checkLimit(one, currentFive, 4, "5")
    checkLimit(five, one, -4, "1")

    XCTAssertTrue(tree.containsSubrange(one ..< currentOne))
    XCTAssertTrue(tree.containsSubrange(one ... currentOne))
    XCTAssertTrue(tree[one ..< currentOne].isEmpty)
    XCTAssertEqual(tree[one ... currentOne].map(label), ["1"])
    XCTAssertTrue(tree.containsSubrange(one ..< five))
    XCTAssertTrue(tree.containsSubrange(one ... five))
    XCTAssertEqual(tree[one ..< five].map(label), ["1", "2", "3", "4"])
    XCTAssertEqual(tree[one ... five].map(label), ["1", "2", "3", "4", "5"])
    XCTAssertFalse(tree.containsSubrange(tree.lowerBound(2) ... one))

    XCTAssertTrue(tree.containsSubrange(..<one))
    XCTAssertTrue(tree.containsSubrange(...one))
    XCTAssertTrue(tree.containsSubrange(one...))
    XCTAssertTrue(tree.containsSubrange(..<end))
    XCTAssertTrue(tree.containsSubrange(end...))
    XCTAssertFalse(tree.containsSubrange(...end))
    XCTAssertEqual(tree[..<one].map(label), ["-1", "0"])
    XCTAssertEqual(tree[...one].map(label), ["-1", "0", "1"])
    XCTAssertEqual(tree[one...].map(label), ["1", "2", "3", "4", "5", "6", "7"])
    XCTAssertEqual(tree[..<end].map(label), tree.map(label))
    XCTAssertTrue(tree[end...].isEmpty)

    XCTAssertTrue(tree.containsSubrange(ones))
    XCTAssertTrue(tree.containsSubrange(gap))
    XCTAssertTrue(tree.containsSubrange(last))
    XCTAssertEqual(tree[ones].map(label), ["1", "2", "3", "4"])
    XCTAssertTrue(tree[gap].isEmpty)
    check(tree[gap].startIndex, "5")
    XCTAssertEqual(tree[last].map(label), ["6", "7"])
    XCTAssertEqual(tree[tree.equalRange(1)].map(label), ["1"])
    XCTAssertEqual(tree[tree.equalRange(2)].map(label), ["2"])

    XCTAssertEqual(original.map(label), ["0", "1", "5", "6"])
    XCTAssertEqual(middle.map(label), ["0", "1", "3", "5", "6"])
  }
}
