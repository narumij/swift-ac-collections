import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiSetIndexRangeTests: RedBlackTreeTestCase {

  func testIsElementAndIsEndDistinguishElementFromEnd() {
    let multiset: RedBlackTreeMultiSet = [0, 1, 1, 2]

    XCTAssertTrue(multiset.isElement(at: multiset.startIndex))
    XCTAssertFalse(multiset.isEnd(multiset.startIndex))

    for tree in [multiset, RedBlackTreeMultiSet<Int>()] {
      XCTAssertFalse(tree.isElement(at: tree.endIndex), "count = \(tree.count)")
      XCTAssertTrue(tree.isEnd(tree.endIndex), "count = \(tree.count)")
    }
  }

  func testIsElementAndIsEndRejectStaleIndex() {
    var multiset: RedBlackTreeMultiSet = [0, 1, 1, 2]
    let index = multiset.firstIndex(of: 1)!

    XCTAssertEqual(multiset.remove(at: index), 1)
    XCTAssertFalse(multiset.isElement(at: index))
    XCTAssertFalse(multiset.isEnd(index))
  }

  func testIsElementAndIsEndResolveIndicesInCopiedTree() {
    let source: RedBlackTreeMultiSet = [0, 1, 1, 2]
    let copy = source

    XCTAssertTrue(copy.isElement(at: source.firstIndex(of: 1)!))
    XCTAssertTrue(copy.isEnd(source.endIndex))
  }

  /// 発行元の木が解放されたIndexでも、CoWで分岐して生き残った木では対応する要素へ
  /// 解決できること(`IndexValidity.md`の「元ストレージ解放済み」行)。
  func testIndexOutlivingItsOriginResolvesInSurvivingCopy() {
    @inline(never)
    func makeSurvivingCopyAndIndex() -> (
      RedBlackTreeMultiSet<Int>, RedBlackTreeMultiSet<Int>.Index
    ) {
      let source: RedBlackTreeMultiSet = [0, 1, 1, 2]
      var copy = source
      copy.insert(3)  // CoWでcopyが専用のバッファを持ち、sourceは元のバッファを持つ
      return (copy, source.firstIndex(of: 1)!)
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
      RedBlackTreeMultiSet<Int>, RedBlackTreeMultiSet<Int>.Index
    ) {
      let source: RedBlackTreeMultiSet = [0, 1, 1, 2]
      var copy = source
      copy.remove(at: copy.firstIndex(of: 1)!)  // copy側で対応する要素を削除する
      copy.insert(1)  // 同じキーを挿入し直す
      return (copy, source.firstIndex(of: 1)!)
    }

    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertEqual(copy.count, 4, "削除・再挿入後のcopyの要素数は元と同じ")
    XCTAssertFalse(copy.isElement(at: index))
    XCTAssertFalse(copy.isEnd(index))
    XCTAssertEqual(copy.count(of: 1), 2, "要素自体はcopyに存在する")
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiSetFormIndexLimitedTests: RedBlackTreeTestCase {

  /// `formIndex(_:offsetBy:limitedBy:)`は、限界までの移動は`true`、超過する移動は限界で止まって`false`を返すこと。
  func testFormIndexOffsetByLimitedBy() {
    let m = RedBlackTreeMultiSet<Int>([1, 2, 2, 3])
    var i = m.startIndex
    XCTAssertTrue(m.formIndex(&i, offsetBy: 2, limitedBy: m.endIndex))
    XCTAssertEqual(m[i], 2)
    XCTAssertFalse(m.formIndex(&i, offsetBy: 10, limitedBy: m.endIndex))
    XCTAssertEqual(i, m.endIndex)
  }
}

// MARK: - CustomStringConvertible / CustomDebugStringConvertible

// 表示の書式は契約ではないので固定しない。削除済みのIndexや、木が先に解放されたIndexを表示しても
// 止まらないことだけを確かめる。
extension RedBlackTreeMultiSetIndexRangeTests {

  func test_description_smoke_forValidEndRemovedAndOrphanedIndices() {
    var container: RedBlackTreeMultiSet<Int> = [1, 3, 3, 5]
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

    var orphan: RedBlackTreeMultiSet<Int>.Index
    do {
      let temporary: RedBlackTreeMultiSet<Int> = [1, 3, 3, 5]
      orphan = temporary.startIndex
    }
    XCTAssertFalse(orphan.description.isEmpty)
  }
}

extension RedBlackTreeMultiSetIndexRangeTests {

  func test_multiSet_savedIndicesAndRangesAcrossSuccessiveCopies() {
    typealias Tree = RedBlackTreeMultiSet<LabeledKey>
    func label(_ element: Tree.Element) -> String {
      element.label
    }

    var original = Tree()
    original.insert(LabeledKey(order: 5, label: "5"))
    original.insert(LabeledKey(order: 1, label: "1a"))
    original.insert(LabeledKey(order: 6, label: "6"))
    original.insert(LabeledKey(order: 0, label: "0"))
    original.insert(LabeledKey(order: 1, label: "1b"))
    let one = original.index(before: original.upperBound(LabeledKey(order: 1, label: "1")))
    let end = original.endIndex
    let ones = original.equalRange(LabeledKey(order: 1, label: "1"))
    let gap = original.equalRange(LabeledKey(order: 2, label: "2"))
    let last = original.equalRange(LabeledKey(order: 6, label: "6"))

    var middle = original
    middle.insert(LabeledKey(order: 3, label: "3"))
    let five = middle.lowerBound(LabeledKey(order: 5, label: "5"))
    var tree = middle
    tree.insert(LabeledKey(order: 2, label: "2"))
    tree.insert(LabeledKey(order: 4, label: "4"))
    tree.insert(LabeledKey(order: 7, label: "7"))
    tree.insert(LabeledKey(order: -1, label: "-1"))

    let currentOne = tree.index(before: tree.upperBound(LabeledKey(order: 1, label: "1")))
    let currentFive = tree.lowerBound(LabeledKey(order: 5, label: "5"))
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
    checkLimit(five, one, -4, "1b")

    XCTAssertTrue(tree.containsSubrange(one ..< currentOne))
    XCTAssertTrue(tree.containsSubrange(one ... currentOne))
    XCTAssertTrue(tree[one ..< currentOne].isEmpty)
    XCTAssertEqual(tree[one ... currentOne].map(label), ["1b"])
    XCTAssertTrue(tree.containsSubrange(one ..< five))
    XCTAssertTrue(tree.containsSubrange(one ... five))
    XCTAssertEqual(tree[one ..< five].map(label), ["1b", "2", "3", "4"])
    XCTAssertEqual(tree[one ... five].map(label), ["1b", "2", "3", "4", "5"])
    XCTAssertFalse(tree.containsSubrange(tree.lowerBound(LabeledKey(order: 2, label: "2")) ... one))

    XCTAssertTrue(tree.containsSubrange(..<one))
    XCTAssertTrue(tree.containsSubrange(...one))
    XCTAssertTrue(tree.containsSubrange(one...))
    XCTAssertTrue(tree.containsSubrange(..<end))
    XCTAssertTrue(tree.containsSubrange(end...))
    XCTAssertFalse(tree.containsSubrange(...end))
    XCTAssertEqual(tree[..<one].map(label), ["-1", "0", "1a"])
    XCTAssertEqual(tree[...one].map(label), ["-1", "0", "1a", "1b"])
    XCTAssertEqual(tree[one...].map(label), ["1b", "2", "3", "4", "5", "6", "7"])
    XCTAssertEqual(tree[..<end].map(label), tree.map(label))
    XCTAssertTrue(tree[end...].isEmpty)

    XCTAssertTrue(tree.containsSubrange(ones))
    XCTAssertTrue(tree.containsSubrange(gap))
    XCTAssertTrue(tree.containsSubrange(last))
    XCTAssertEqual(tree[ones].map(label), ["1a", "1b", "2", "3", "4"])
    XCTAssertTrue(tree[gap].isEmpty)
    check(tree[gap].startIndex, "5")
    XCTAssertEqual(tree[last].map(label), ["6", "7"])
    XCTAssertEqual(tree[tree.equalRange(LabeledKey(order: 1, label: "1"))].map(label), ["1a", "1b"])
    XCTAssertEqual(tree[tree.equalRange(LabeledKey(order: 2, label: "2"))].map(label), ["2"])

    XCTAssertEqual(original.map(label), ["0", "1a", "1b", "5", "6"])
    XCTAssertEqual(middle.map(label), ["0", "1a", "1b", "3", "5", "6"])
  }
}
