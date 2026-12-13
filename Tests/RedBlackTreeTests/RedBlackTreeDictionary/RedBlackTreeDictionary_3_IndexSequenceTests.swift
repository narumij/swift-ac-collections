import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionaryIndexRangeTests: RedBlackTreeTestCase {

  func test_distance_isPositiveForwardAndNegativeBackward() {
    let dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c"]

    XCTAssertEqual(
      dictionary.distance(from: dictionary.startIndex, to: dictionary.endIndex),
      dictionary.count
    )
    XCTAssertEqual(
      dictionary.distance(from: dictionary.endIndex, to: dictionary.startIndex),
      -dictionary.count
    )
  }

  func test_indexAndFormIndex_moveForwardAndBackwardSymmetrically() {
    let dictionary: RedBlackTreeDictionary<Int, Int> = [
      1: 10, 2: 20, 3: 30, 4: 40, 5: 50,
    ]

    var i = dictionary.startIndex
    for _ in 0 ..< dictionary.count {
      let next = dictionary.index(after: i)
      XCTAssertEqual(dictionary.distance(from: i, to: next), 1)
      i = next
    }
    XCTAssertEqual(i, dictionary.endIndex)

    for _ in 0 ..< dictionary.count {
      let previous = dictionary.index(before: i)
      XCTAssertEqual(dictionary.distance(from: i, to: previous), -1)
      i = previous
    }
    XCTAssertEqual(i, dictionary.startIndex)

    for _ in 0 ..< dictionary.count { dictionary.formIndex(after: &i) }
    XCTAssertEqual(i, dictionary.endIndex)

    for _ in 0 ..< dictionary.count { dictionary.formIndex(before: &i) }
    XCTAssertEqual(i, dictionary.startIndex)
  }

  func testIsElementAndIsEndDistinguishElementFromEnd() {
    let dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c"]

    XCTAssertTrue(dictionary.isElement(at: dictionary.startIndex))
    XCTAssertFalse(dictionary.isEnd(dictionary.startIndex))

    for tree in [dictionary, RedBlackTreeDictionary<Int, String>()] {
      XCTAssertFalse(tree.isElement(at: tree.endIndex), "count = \(tree.count)")
      XCTAssertTrue(tree.isEnd(tree.endIndex), "count = \(tree.count)")
    }
  }

  func testIsElementAndIsEndRejectStaleIndex() {
    var dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c"]
    let index = dictionary.index(forKey: 1)!

    dictionary.remove(at: index)
    XCTAssertFalse(dictionary.isElement(at: index))
    XCTAssertFalse(dictionary.isEnd(index))
  }

  func testIsElementAndIsEndResolveIndicesInCopiedTree() {
    let source: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c"]
    let copy = source

    XCTAssertTrue(copy.isElement(at: source.index(forKey: 1)!))
    XCTAssertTrue(copy.isEnd(source.endIndex))
  }

  /// 発行元の木が解放されたIndexでも、CoWで分岐して生き残った木では対応する要素へ
  /// 解決できること(`IndexValidity.md`の「元ストレージ解放済み」行)。
  func testIndexOutlivingItsOriginResolvesInSurvivingCopy() {
    @inline(never)
    func makeSurvivingCopyAndIndex() -> (
      RedBlackTreeDictionary<Int, String>,
      RedBlackTreeDictionary<Int, String>.Index
    ) {
      let source: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c"]
      var copy = source
      copy.insert((3, "d"))  // CoWでcopyが専用のバッファを持ち、sourceは元のバッファを持つ
      return (copy, source.index(forKey: 1)!)
    }

    // ここでsourceのバッファが解放され、Indexの発行元は失われる
    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertTrue(copy.isElement(at: index))
    XCTAssertEqual(copy[index].key, 1)
    XCTAssertEqual(copy[index].value, "b")
  }

  /// 発行元の木が解放されたIndexは、生き残った木で対応する要素を削除した後、
  /// 同じキーを挿入し直しても無効のままであること(`IndexValidity.md`の「元ストレージ解放済み + 世代違い」行)。
  func testIndexOutlivingItsOriginIsRejectedAfterSurvivingCopyRemovesAndReinsertsItsElement()
  {
    @inline(never)
    func makeSurvivingCopyAndIndex() -> (
      RedBlackTreeDictionary<Int, String>,
      RedBlackTreeDictionary<Int, String>.Index
    ) {
      let source: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c"]
      var copy = source
      copy.remove(at: copy.index(forKey: 1)!)  // copy側で対応する要素を削除する
      copy.insert((1, "z"))  // 同じキーを挿入し直す
      return (copy, source.index(forKey: 1)!)
    }

    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertEqual(copy.count, 3, "削除・再挿入後のcopyの要素数は元と同じ")
    XCTAssertFalse(copy.isElement(at: index))
    XCTAssertFalse(copy.isEnd(index))
    XCTAssertEqual(copy[1], "z", "キー自体はcopyに存在する")
  }

  /// index(_:offsetBy:) が指定距離のエントリを指すこと
  func test_index_offsetBy() {
    let dictionary: RedBlackTreeDictionary = [
      10: "a", 20: "b", 30: "c", 40: "d", 50: "e",
    ]
    let start = dictionary.startIndex

    let idx = dictionary.index(start, offsetBy: 2)

    XCTAssertEqual(dictionary[idx].key, 30)
  }

  /// index(_:offsetBy:limitedBy:) が制限範囲内では移動し、超過した場合はnilを返すこと
  func test_index_offsetBy_limitedBy() {
    let dictionary: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
    let start = dictionary.startIndex
    let limit = dictionary.index(after: start)

    let limitedIndex = dictionary.index(start, offsetBy: 2, limitedBy: limit)

    XCTAssertNil(limitedIndex)
  }

  /// formIndex(_:offsetBy:) が正しく指定距離のエントリ位置に移動できること
  func test_formIndex_offsetBy() {
    let dictionary: RedBlackTreeDictionary = [
      10: "a", 20: "b", 30: "c", 40: "d", 50: "e",
    ]
    var idx = dictionary.startIndex

    dictionary.formIndex(&idx, offsetBy: 3)

    XCTAssertEqual(dictionary[idx].key, 40)
  }

  /// formIndex(_:offsetBy:limitedBy:) が制限範囲内では移動し、超過した場合は失敗すること
  func test_formIndex_offsetBy_limitedBy() {
    let dictionary: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
    let start = dictionary.startIndex
    let limit = dictionary.index(after: start)

    var idx = start
    let success = dictionary.formIndex(&idx, offsetBy: 2, limitedBy: limit)

    XCTAssertFalse(success)
  }
}

extension RedBlackTreeDictionaryIndexRangeTests {
  /// 移動量0はlimit上（空のendIndexを含む）でも成功し、limitを越える移動は失敗すること。
  func testIndexLimitedByZeroMovement() {
    func check<I: Equatable>(
      _ indices: [I],
      index offset: (I, Int, I) -> I?,
      formIndex: (inout I, Int, I) -> Bool
    ) {
      for index in indices {
        XCTAssertEqual(offset(index, 0, index), index)
        var current = index
        XCTAssertTrue(formIndex(&current, 0, index))
        XCTAssertEqual(current, index)
        XCTAssertNil(offset(index, 1, index))
        XCTAssertNil(offset(index, -1, index))
      }
    }
    for values in [[], [0, 1, 2]] {
      let c = RedBlackTreeDictionary(keysWithValues: values.map { ($0, $0) })
      check(
        [c.startIndex, c.endIndex],
        index: c.index(_:offsetBy:limitedBy:),
        formIndex: c.formIndex(_:offsetBy:limitedBy:)
      )
    }
  }
}

extension RedBlackTreeDictionaryIndexRangeTests {
  /// index(_:offsetBy:limitedBy:)に巨大な距離を渡しても、範囲の外に出たところで止まってnilを返すこと。
  func testIndexOffsetByHugeDistanceTerminates() {
    let c = RedBlackTreeDictionary(
      uniqueKeysWithValues: (0 ..< 4).map { ($0, $0) }
    )
    XCTAssertNil(
      c.index(c.startIndex, offsetBy: Int.max, limitedBy: c.endIndex)
    )
    XCTAssertNil(
      c.index(c.endIndex, offsetBy: Int.min, limitedBy: c.startIndex)
    )
  }

  /// `formIndex(_:offsetBy:limitedBy:)`が`String`と同じく、limit到達時は成功し、
  /// 超過時はlimitまで移動して失敗を返すこと。
  func testFormIndexLimitedByMatchesString() {
    let c = RedBlackTreeDictionary(
      uniqueKeysWithValues: (0 ..< 4).map { ($0, $0) }
    )
    let limit = c.index(after: c.startIndex)

    var exact = c.startIndex
    XCTAssertTrue(c.formIndex(&exact, offsetBy: 1, limitedBy: limit))
    XCTAssertEqual(exact, limit)

    var over = c.startIndex
    XCTAssertFalse(c.formIndex(&over, offsetBy: 2, limitedBy: limit))
    XCTAssertEqual(over, limit)
  }
}

// MARK: - CustomStringConvertible / CustomDebugStringConvertible

// 表示の書式は契約ではないので固定しない。削除済みのIndexや、木が先に解放されたIndexを表示しても
// 止まらないことだけを確かめる。
extension RedBlackTreeDictionaryIndexRangeTests {

  func test_description_smoke_forValidEndRemovedAndOrphanedIndices() {
    var container: RedBlackTreeDictionary<Int, String> = [1: "a", 3: "c", 5: "e"]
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

    var orphan: RedBlackTreeDictionary<Int, String>.Index
    do {
      let temporary: RedBlackTreeDictionary<Int, String> = [1: "a", 3: "c", 5: "e"]
      orphan = temporary.startIndex
    }
    XCTAssertFalse(orphan.description.isEmpty)
  }
}

extension RedBlackTreeDictionaryIndexRangeTests {

  func test_dictionary_savedIndicesAndRangesAcrossSuccessiveCopies() {
    typealias Tree = RedBlackTreeDictionary<Int, String>
    func label(_ element: Tree.Element) -> String {
      XCTAssertEqual(String(element.key), element.value)
      return element.value
    }

    var original = Tree()
    original.insert(key: 5, value: "5")
    original.insert(key: 1, value: "1")
    original.insert(key: 6, value: "6")
    original.insert(key: 0, value: "0")
    let one = original.index(before: original.upperBound(1))
    let end = original.endIndex
    let ones = original.equalRange(1)
    let gap = original.equalRange(2)
    let last = original.equalRange(6)

    var middle = original
    middle.insert(key: 3, value: "3")
    let five = middle.lowerBound(5)
    var tree = middle
    tree.insert(key: 2, value: "2")
    tree.insert(key: 4, value: "4")
    tree.insert(key: 7, value: "7")
    tree.insert(key: -1, value: "-1")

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
