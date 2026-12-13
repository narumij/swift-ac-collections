import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapIndexRangeTests: RedBlackTreeTestCase {

  func test_distanceCountsDuplicatePositionsInBothDirections() {
    let multimap: RedBlackTreeMultiMap = [
      (0, "a"), (1, "b"), (1, "c"), (2, "d"),
    ]

    XCTAssertEqual(
      multimap.distance(from: multimap.startIndex, to: multimap.endIndex),
      multimap.count
    )
    XCTAssertEqual(
      multimap.distance(from: multimap.endIndex, to: multimap.startIndex),
      -multimap.count
    )
  }

  func test_indexAndFormIndex_moveForwardAndBackwardSymmetrically() {
    let multimap: RedBlackTreeMultiMap<Int, Int> = [
      (1, 10), (2, 20), (3, 30), (4, 40), (5, 50),
    ]

    var i = multimap.startIndex
    for _ in 0 ..< multimap.count {
      XCTAssertEqual(
        multimap.distance(from: i, to: multimap.index(after: i)),
        1
      )
      i = multimap.index(after: i)
    }
    XCTAssertEqual(i, multimap.endIndex)

    for _ in 0 ..< multimap.count {
      XCTAssertEqual(
        multimap.distance(from: i, to: multimap.index(before: i)),
        -1
      )
      i = multimap.index(before: i)
    }
    XCTAssertEqual(i, multimap.startIndex)

    for _ in 0 ..< multimap.count { multimap.formIndex(after: &i) }
    XCTAssertEqual(i, multimap.endIndex)

    for _ in 0 ..< multimap.count { multimap.formIndex(before: &i) }
    XCTAssertEqual(i, multimap.startIndex)
  }

  func testIsElementAndIsEndDistinguishElementFromEnd() {
    let multimap: RedBlackTreeMultiMap = [
      (0, "a"), (1, "b"), (1, "c"), (2, "d"),
    ]

    XCTAssertTrue(multimap.isElement(at: multimap.startIndex))
    XCTAssertFalse(multimap.isEnd(multimap.startIndex))
    XCTAssertFalse(multimap.isElement(at: multimap.endIndex))
    XCTAssertTrue(multimap.isEnd(multimap.endIndex))
  }

  func testIsEndRecognizesEmptyMultiMapEndIndex() {
    let multimap = RedBlackTreeMultiMap<Int, String>()

    XCTAssertFalse(multimap.isElement(at: multimap.endIndex))
    XCTAssertTrue(multimap.isEnd(multimap.endIndex))
  }

  func testIsElementAndIsEndRejectStaleIndex() {
    var multimap: RedBlackTreeMultiMap = [
      (0, "a"), (1, "b"), (1, "c"), (2, "d"),
    ]
    let index = multimap.firstIndex(of: 1)!

    multimap.remove(at: index)
    XCTAssertFalse(multimap.isElement(at: index))
    XCTAssertFalse(multimap.isEnd(index))
  }

  func testIsElementAndIsEndResolveIndicesInCopiedTree() {
    let source: RedBlackTreeMultiMap = [(0, "a"), (1, "b"), (1, "c"), (2, "d")]
    let copy = source

    XCTAssertTrue(copy.isElement(at: source.firstIndex(of: 1)!))
    XCTAssertTrue(copy.isEnd(source.endIndex))
  }

  /// コピー後に片方をCoW変異させた場合、変異させた側では削除した要素のIndexが
  /// 拒否され、変異させていない側では引き続き要素として扱われること
  /// (`IndexValidity.md`の「世代違い」行)。
  func testIndexValidityAgainstOriginIsUnaffectedByCopyThenMutateCoW() {
    var b: RedBlackTreeMultiMap = [(0, "a"), (1, "b"), (1, "c"), (2, "d")]
    let a = b
    let b0 = b.startIndex
    b.removeFirst()  // この時点でCoWが発生する

    XCTAssertFalse(b.isElement(at: b0), "CoW後のb自身に対しては無効化されていること")
    XCTAssertTrue(a.isElement(at: b0), "CoWで分岐した相手の変更は、aでの有効性に影響しない")
  }

  /// 発行元の木が解放されたIndexでも、CoWで分岐して生き残った木では対応する要素へ
  /// 解決できること(`IndexValidity.md`の「元ストレージ解放済み」行)。
  func testIndexOutlivingItsOriginResolvesInSurvivingCopy() {
    @inline(never)
    func makeSurvivingCopyAndIndex() -> (
      RedBlackTreeMultiMap<Int, String>, RedBlackTreeMultiMap<Int, String>.Index
    ) {
      let source: RedBlackTreeMultiMap = [
        (0, "a"), (1, "b"), (1, "c"), (2, "d"),
      ]
      var copy = source
      copy.insert((3, "e"))  // CoWでcopyが専用のバッファを持ち、sourceは元のバッファを持つ
      return (copy, source.firstIndex(of: 1)!)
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
      RedBlackTreeMultiMap<Int, String>, RedBlackTreeMultiMap<Int, String>.Index
    ) {
      let source: RedBlackTreeMultiMap = [
        (0, "a"), (1, "b"), (1, "c"), (2, "d"),
      ]
      var copy = source
      copy.remove(at: copy.firstIndex(of: 1)!)  // copy側で対応する要素を削除する
      copy.insert((1, "z"))  // 同じキーを挿入し直す
      return (copy, source.firstIndex(of: 1)!)
    }

    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertEqual(copy.count, 4, "削除・再挿入後のcopyの要素数は元と同じ")
    XCTAssertFalse(copy.isElement(at: index))
    XCTAssertFalse(copy.isEnd(index))
    XCTAssertEqual(copy.count(forKey: 1), 2, "キー自体はcopyに存在する")
  }

  /// index(_:offsetBy:) が指定距離のエントリを指すこと
  func test_index_offsetBy() {
    let multimap: RedBlackTreeMultiMap = [
      (10, "a"), (20, "b"), (30, "c"), (40, "d"), (50, "e"),
    ]
    let start = multimap.startIndex

    let idx = multimap.index(start, offsetBy: 2)

    XCTAssertEqual(multimap[idx].key, 30)
  }

  /// index(_:offsetBy:limitedBy:) が制限範囲内では移動し、超過した場合はnilを返すこと
  func test_index_offsetBy_limitedBy() {
    let multimap: RedBlackTreeMultiMap = [(1, "a"), (2, "b"), (3, "c")]
    let start = multimap.startIndex
    let limit = multimap.index(after: start)

    let limitedIndex = multimap.index(start, offsetBy: 2, limitedBy: limit)

    XCTAssertNil(limitedIndex)
  }

  /// formIndex(_:offsetBy:) が正しく指定距離のエントリ位置に移動できること
  func test_formIndex_offsetBy() {
    let multimap: RedBlackTreeMultiMap = [
      (10, "a"), (20, "b"), (30, "c"), (40, "d"), (50, "e"),
    ]
    var idx = multimap.startIndex

    multimap.formIndex(&idx, offsetBy: 3)

    XCTAssertEqual(multimap[idx].key, 40)
  }

  /// formIndex(_:offsetBy:limitedBy:) が制限範囲内では移動し、超過した場合は失敗すること
  func test_formIndex_offsetBy_limitedBy() {
    let multimap: RedBlackTreeMultiMap = [(1, "a"), (2, "b"), (3, "c")]
    let start = multimap.startIndex
    let limit = multimap.index(after: start)

    var idx = start
    let success = multimap.formIndex(&idx, offsetBy: 2, limitedBy: limit)

    XCTAssertFalse(success)
  }
}

extension RedBlackTreeMultiMapIndexRangeTests {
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
      let c = RedBlackTreeMultiMap(keysWithValues: values.map { ($0, $0) })
      check(
        [c.startIndex, c.endIndex],
        index: c.index(_:offsetBy:limitedBy:),
        formIndex: c.formIndex(_:offsetBy:limitedBy:)
      )
    }
  }
}

extension RedBlackTreeMultiMapIndexRangeTests {
  /// index(_:offsetBy:limitedBy:)に巨大な距離を渡しても、範囲の外に出たところで止まってnilを返すこと。
  func testIndexOffsetByHugeDistanceTerminates() {
    let c = RedBlackTreeMultiMap(keysWithValues: (0 ..< 4).map { ($0, $0) })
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
    let c = RedBlackTreeMultiMap(keysWithValues: (0 ..< 4).map { ($0, $0) })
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
extension RedBlackTreeMultiMapIndexRangeTests {

  func test_description_smoke_forValidEndRemovedAndOrphanedIndices() {
    var container: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (3, "c"), (3, "d")]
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

    var orphan: RedBlackTreeMultiMap<Int, String>.Index
    do {
      let temporary: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (3, "c"), (3, "d")]
      orphan = temporary.startIndex
    }
    XCTAssertFalse(orphan.description.isEmpty)
  }
}
