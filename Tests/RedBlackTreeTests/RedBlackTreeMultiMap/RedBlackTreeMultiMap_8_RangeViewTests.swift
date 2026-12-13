import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapRangeViewTests: RedBlackTreeTestCase {

  func test_unboundedRangeView_containsEveryEntryInOrder() {
    let map: RedBlackTreeMultiMap = [(2, "c"), (1, "a"), (1, "b"), (3, "d")]
    let view = map[...]

    XCTAssertTrue(map.containsSubrange(...))
    XCTAssertEqual(view.map(\.key), [1, 1, 2, 3])
    XCTAssertEqual(view.map(\.value), ["a", "b", "c", "d"])
  }

  func test_boundedRangeView_distinguishesEqualKeysByPosition() {
    let map: RedBlackTreeMultiMap = [
      (0, "z"), (1, "a"), (1, "b"), (1, "c"), (2, "x"),
    ]
    let before = map.index(after: map.startIndex)
    let lower = map.index(after: before)
    let upper = map.index(map.startIndex, offsetBy: 4)
    let view = map[lower ..< upper]

    XCTAssertEqual(view.map(\.value), ["b", "c"])
    XCTAssertFalse(view.isElement(at: before))
    XCTAssertTrue(view.isElement(at: lower))
    XCTAssertFalse(view.isElement(at: upper))
  }

  func test_emptyRangeView_recognizesItsOwnEnd() {
    let map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c")]
    let index = map.index(after: map.startIndex)
    let view = map[index ..< index]

    XCTAssertTrue(view.isEmpty)
    XCTAssertFalse(view.isElement(at: index))
    XCTAssertTrue(view.isEnd(view.startIndex))
    XCTAssertTrue(view.isEnd(view.endIndex))
  }

  func test_closedAndPartialRangeViews_useIndexBounds() {
    let map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c"), (3, "d")]
    let lower = map.index(after: map.startIndex)
    let upper = map.index(lower, offsetBy: 1)

    XCTAssertEqual(map[lower ... upper].map(\.value), ["b", "c"])
    XCTAssertEqual(map[..<upper].map(\.value), ["a", "b"])
    XCTAssertEqual(map[...upper].map(\.value), ["a", "b", "c"])
    XCTAssertEqual(map[upper...].map(\.value), ["c", "d"])
  }

  func test_equalRangeView_containsEveryEntryForKey() {
    let map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c")]
    let range = map.equalRange(1)

    XCTAssertTrue(map.containsSubrange(range))
    XCTAssertEqual(map[range].map(\.value), ["a", "b"])
  }

  func test_mutatingRangeView_removesOnlyEntryInsideView() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c"), (3, "d")]
    let lower = map.index(after: map.startIndex)
    let upper = map.index(before: map.endIndex)

    XCTAssertEqual(map[lower ..< upper].popFirst()?.value, "b")
    XCTAssertEqual(map.map(\.value), ["a", "c", "d"])
  }

  func test_eraseRangeAndPredicate_modifyOnlySelectedEntries() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c"), (3, "d")]
    let range = map.equalRange(1)

    map.erase(range) { $0.value == "a" }
    XCTAssertEqual(map.map(\.value), ["b", "c", "d"])

    map[map.equalRange(1)].erase()
    XCTAssertEqual(map.map(\.value), ["c", "d"])
  }

  func test_keyValuesSwapAt_changesOnlyValuesForThatKey() {
    var map: RedBlackTreeMultiMap = [
      (0, "outside-before"), (1, "first"), (1, "middle"), (1, "last"),
      (2, "outside-after"),
    ]
    let range = map[1]
    let first = range.startIndex
    let last = map.index(before: range.endIndex)

    map[1].swapAt(first, last)

    XCTAssertEqual(map.map(\.key), [0, 1, 1, 1, 2])
    XCTAssertEqual(
      map.map(\.value),
      ["outside-before", "last", "middle", "first", "outside-after"]
    )
  }

  func test_containsSubrange_acceptsIndexRangeExpressionValue() {
    let map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c")]
    let lower = map.index(after: map.startIndex)
    let upper = map.index(before: map.endIndex)

    XCTAssertTrue(map.containsSubrange(lower ..< upper))
  }

  func test_unboundedRangeViewModify_mutatesThroughTheSubscript() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c")]

    XCTAssertEqual(map[...].popFirst()?.value, "a")
    XCTAssertEqual(map.map(\.value), ["b", "c"])
  }

  func test_eraseUnboundedRange_removesEveryEntry() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c")]

    map.erase(...)

    XCTAssertTrue(map.isEmpty)
  }

  func test_keyValuesSwapAt_preservesValueSemanticsAfterCopy() {
    var map: RedBlackTreeMultiMap = [(1, "first"), (1, "middle"), (1, "last")]
    let range = map[1]
    let first = range.startIndex
    let last = map.index(before: range.endIndex)
    let copy = map

    map[1].swapAt(first, last)

    XCTAssertEqual(map.map(\.value), ["last", "middle", "first"])
    XCTAssertEqual(copy.map(\.value), ["first", "middle", "last"])
  }
}

extension RedBlackTreeMultiMapRangeViewTests {
  /// 同じキーの並びの中で前後が逆になった境界式は、空のビューになること。
  /// 多重系だけが通る、同値キーを木の位置で比べ直す経路を確かめる。
  func test_invertedBoundRangeWithinEqualKeys_isEmpty() {
    typealias Bound = RedBlackTreeBoundExpression<Int>
    let map: RedBlackTreeMultiMap = [
      (0, "z"), (1, "a"), (1, "b"), (1, "c"), (2, "x"),
    ]
    let view = map[
      Bound.lowerBound(1).advanced(by: 2)
        ..< Bound.lowerBound(1).advanced(by: 1)
    ]
    XCTAssertTrue(view.isEmpty)
    XCTAssertEqual(view.map(\.value), [])
    XCTAssertEqual(view.reversed().map(\.value), [])
  }
}

extension RedBlackTreeMultiMapRangeViewTests {

  func test_rangeKeysAndValues_distinguishEqualKeysByPosition() {
    let map: RedBlackTreeMultiMap = [
      (0, "z"), (1, "a"), (1, "b"), (1, "c"), (2, "x"),
    ]
    let lower = map.index(map.startIndex, offsetBy: 2)
    let upper = map.index(map.startIndex, offsetBy: 4)
    let view = map[lower ..< upper]

    XCTAssertEqual(Array(view.keys), [1, 1])
    XCTAssertEqual(Array(view.values), ["b", "c"])
  }

  func test_rangeValues_keepContentsAfterBaseIsMutated() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c")]
    let values = map[...].values

    map.insert(key: 1, value: "added")
    _ = map.removeFirst()

    XCTAssertEqual(Array(values), ["a", "b", "c"])
    XCTAssertEqual(Array(map.values), ["b", "added", "c"])
  }
}

extension RedBlackTreeMultiMapRangeViewTests {

  func test_multiMap_standaloneValuesRemainUsableAfterThrow() {
    struct Stop: Error {}
    let original: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (2, 20), (2, 21), (2, 22), (3, 30)]
    var values = original[2]
    var visited: [Int] = []

    XCTAssertThrowsError(try values.erase { value in
      visited.append(value)
      if value == 21 { throw Stop() }
      return true
    }) { XCTAssertTrue($0 is Stop) }

    XCTAssertEqual(visited, [20, 21])
    let remaining = Array(values)
    XCTAssertEqual(remaining, [20, 21, 22].filter { remaining.contains($0) })
    XCTAssertEqual(values.count, remaining.count)
    XCTAssertEqual(values.first, remaining.first)
    XCTAssertEqual(values.last, remaining.last)
    XCTAssertEqual(Array(values), remaining)
    values.erase { _ in true }
    XCTAssertTrue(values.isEmpty)
    XCTAssertEqual(values.startIndex, values.endIndex)
    XCTAssertEqual(original.map(\.key), [1, 2, 2, 2, 3])
    XCTAssertEqual(original.map(\.value), [10, 20, 21, 22, 30])
  }

  func test_multiMap_keyGroupEnd_canBeParentElement() {
    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c"), (3, "d")]
    let values = map[2]
    let next = map.lowerBound(3)

    XCTAssertTrue(map.isElement(at: next))
    XCTAssertTrue(values.isEnd(next))
    XCTAssertFalse(values.isElement(at: next))
    XCTAssertFalse(values.isEnd(map.endIndex))
    XCTAssertFalse(values.isElement(at: map.startIndex))
  }

  func test_multiMap_removeAllWhere_keepsMatchesOutsideKeyGroup() {
    let original: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (2, 0), (2, 1), (2, 0), (3, 0)]
    var map = original

    map[2].removeAll { $0 == 0 }

    XCTAssertEqual(map.map(\.key), [1, 2, 3])
    XCTAssertEqual(map.map(\.value), [0, 1, 0])
    XCTAssertEqual(original.map(\.key), [1, 2, 2, 2, 3])
    XCTAssertEqual(original.map(\.value), [0, 0, 1, 0, 0])
  }

  func test_multiMap_storedNil_isDistinctFromAnEmptyKeyGroup() {
    var map: RedBlackTreeMultiMap<Int, Int?> = [(0, 0), (1, nil), (1, 7), (1, nil), (2, 2)]

    XCTAssertEqual(map[1].first, .some(.none))
    XCTAssertEqual(map[1].last, .some(.none))
    XCTAssertEqual(map[1].popFirst(), .some(.none))
    XCTAssertEqual(map[1].count, 2)
    XCTAssertEqual(map[1].popLast(), .some(.none))
    XCTAssertEqual(map[1].count, 1)
    XCTAssertEqual(map[1].popFirst(), .some(.some(7)))
    XCTAssertTrue(map[1].isEmpty)
    XCTAssertEqual(map[1].first, .none)
    XCTAssertEqual(map[1].last, .none)
    XCTAssertEqual(map[1].popFirst(), .none)
    XCTAssertEqual(map[1].popLast(), .none)
    XCTAssertEqual(map.map(\.key), [0, 2])
    XCTAssertEqual(map.map(\.value), [0, 2])
  }

  func test_multiMap_keyedValues_writeBackMutationBeforeThrow() {
    struct Stop: Error {}
    func changeThenThrow(_ value: inout Int) throws {
      value += 1000
      throw Stop()
    }

    let original: RedBlackTreeMultiMap<Int, Int> = [(0, 0), (1, 1), (1, 2), (1, 3), (2, 4)]
    var copy = original
    let i = copy.index(after: copy.lowerBound(1))
    XCTAssertThrowsError(try changeThenThrow(&copy[1][i]))
    XCTAssertEqual(copy.map(\.key), [0, 1, 1, 1, 2])
    XCTAssertEqual(copy.map(\.value), [0, 1, 1002, 3, 4])
    XCTAssertEqual(original.map(\.value), [0, 1, 2, 3, 4])
  }

  func test_multiMap_iteratorsKeepUnreadRangeAfterParentErasesUpperBoundGroup() {
    func makeMap() -> RedBlackTreeMultiMap<Int, String> {
      [(0, "z"), (1, "a"), (1, "b"), (2, "c"), (2, "d"), (3, "e")]
    }

    do {
      var map = makeMap()
      let lower = map.index(after: map.lowerBound(1))
      let upper = map.index(after: map.lowerBound(2))
      var keys = map[lower ..< upper].keys.makeIterator()
      XCTAssertEqual(keys.next(), 1)
      map.eraseMulti(2)
      XCTAssertEqual(keys.next(), 2)
      XCTAssertNil(keys.next())
      XCTAssertEqual(map.map(\.value), ["z", "a", "b", "e"])
    }

    do {
      var map = makeMap()
      let lower = map.index(after: map.lowerBound(1))
      let upper = map.index(after: map.lowerBound(2))
      var values = map[lower ..< upper].values.makeIterator()
      XCTAssertEqual(values.next(), "b")
      map.eraseMulti(2)
      XCTAssertEqual(values.next(), "c")
      XCTAssertNil(values.next())
      XCTAssertEqual(map.map(\.value), ["z", "a", "b", "e"])
    }
  }

  func test_multiMap_eraseViewReturnsNextEquivalentOccurrence() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c")]
    let lower = original.index(after: original.startIndex)
    let upper = original.index(after: lower)
    var copy = original

    let next = copy[lower ..< upper].erase()

    XCTAssertEqual(next, copy.index(after: copy.startIndex))
    XCTAssertEqual(copy.map(\.value), ["a", "c"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c"])
  }

  func test_multiMap_keyGroupIteratorDistinguishesNilFromEnd() {
    let map: RedBlackTreeMultiMap<Int, Int?> = [(0, 0), (1, nil), (1, 7), (1, nil), (2, 100)]
    var iterator = map[1].makeIterator()

    XCTAssertEqual(iterator.next(), .some(.none))
    XCTAssertEqual(iterator.next(), .some(.some(7)))
    XCTAssertEqual(iterator.next(), .some(.none))
    XCTAssertEqual(iterator.next(), .none)
    XCTAssertEqual(iterator.next(), .none)
  }

  func test_independentKeyGroupEraseKeepsPrefixBeforeFirstMatch() {
    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c"), (2, "d"), (3, "e")]
    var values = map[2]
    var visited: [String] = []
    values.erase {
      visited.append($0)
      return $0 == "c"
    }

    XCTAssertEqual(visited, ["b", "c", "d"])
    XCTAssertEqual(Array(values), ["b", "d"])
    XCTAssertEqual(map.map(\.value), ["a", "b", "c", "d", "e"])
  }

  func test_multiMap_keyGroupEraseReturnsFirstOfNextGroup() {
    let original: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (2, 20), (2, 21), (3, 30), (3, 31)]
    var copy = original
    let next = copy[2].erase()

    XCTAssertEqual(next, copy.lowerBound(3))
    XCTAssertEqual(copy[next].key, 3)
    XCTAssertEqual(copy[next].value, 30)
    XCTAssertEqual(copy.map(\.value), [10, 30, 31])
    XCTAssertEqual(original.map(\.value), [10, 20, 21, 30, 31])
  }

  func test_multiMap_viewRecognizesOldIndicesAfterPopFirst() {
    let source: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c"), (1, "d"), (1, "e")]
    let lower = source.index(after: source.startIndex)
    let survivor = source.index(after: lower)
    let upper = source.index(before: source.endIndex)
    var view = source[lower ..< upper]

    XCTAssertEqual(view.popFirst()?.value, "b")
    XCTAssertEqual(view.map(\.value), ["c", "d"])
    XCTAssertTrue(view.isElement(at: survivor))
    XCTAssertFalse(view.isElement(at: lower))
    XCTAssertFalse(view.isElement(at: upper))
    XCTAssertTrue(view.isEnd(upper))
    XCTAssertFalse(view.isEnd(source.endIndex))
    XCTAssertEqual(source[upper].value, "e")
    XCTAssertEqual(source.map(\.value), ["a", "b", "c", "d", "e"])
  }

  func test_multiMap_emptyViewAfterRemovingEntireRangeByCountFromEitherEnd() {
    let source: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c"), (1, "d")]
    let range = source.index(after: source.startIndex) ..< source.index(before: source.endIndex)
    for fromFront in [true, false] {
      var copy = source
      var view = source[range]
      if fromFront {
        copy[range].removeFirst(2)
        view.removeFirst(2)
      } else {
        copy[range].removeLast(2)
        view.removeLast(2)
      }
      XCTAssertEqual(copy.map(\.value), ["a", "d"])
      XCTAssertTrue(view.isEmpty)
      XCTAssertEqual(view.startIndex, view.endIndex)
    }
    XCTAssertEqual(source.map(\.value), ["a", "b", "c", "d"])
  }

  func test_keyGroup_viewRecognizesOldIndicesAfterPopFirst() {
    let source: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c"), (2, "d"), (3, "e")]
    let lower = source.index(after: source.startIndex)
    let survivor = source.index(after: lower)
    let upper = source.index(before: source.endIndex)
    var view = source[2]

    XCTAssertEqual(view.popFirst(), "b")
    XCTAssertEqual(Array(view), ["c", "d"])
    XCTAssertTrue(view.isElement(at: survivor))
    XCTAssertFalse(view.isElement(at: lower))
    XCTAssertFalse(view.isElement(at: upper))
    XCTAssertTrue(view.isEnd(upper))
    XCTAssertFalse(view.isEnd(source.endIndex))
    XCTAssertEqual(source[upper].value, "e")
    XCTAssertEqual(source.map(\.value), ["a", "b", "c", "d", "e"])
  }

  func test_multiMap_rangesCompareSecondValueWhenKeysMatch() {
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (1, 20), (1, 10), (1, 30)]
    let middle = map.index(map.startIndex, offsetBy: 2)
    let left = map[..<middle]
    let right = map[middle...]

    XCTAssertNotEqual(left, right)
    XCTAssertLessThan(left, right)
    XCTAssertFalse(right < left)
  }

  func test_multiMap_distinctKeyGroupsWithEqualValuesCompareEqual() {
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 30), (2, 10), (3, 30)]

    XCTAssertEqual(map[1], map[3])
    XCTAssertFalse(map[1] < map[3])
    XCTAssertFalse(map[3] < map[1])
    XCTAssertLessThan(map[2], map[1])
  }

  func test_multiMap_keyGroupCanSwapInteriorValuesUsingSavedIndices() {
    let original: RedBlackTreeMultiMap<Int, Int> = [(1, 1), (2, 2), (2, 3), (2, 4), (3, 5)]
    let i = original.index(after: original.lowerBound(2))
    var copy = original
    let j = copy.insert((2, 7), hint: i)
    let beforeEdit = copy
    copy[2][i] = 8
    let beforeSwap = copy
    copy[2].swapAt(j, i)

    XCTAssertEqual(copy.map(\.value), [1, 2, 8, 7, 4, 5])
    XCTAssertEqual(beforeSwap.map(\.value), [1, 2, 7, 8, 4, 5])
    XCTAssertEqual(beforeEdit.map(\.value), [1, 2, 7, 3, 4, 5])
    XCTAssertEqual(original.map(\.value), [1, 2, 3, 4, 5])
  }

  func test_multiMap_pairIteratorStopsAtRemovedUpperBoundWithinKeyGroup() throws {
    var map: RedBlackTreeMultiMap<Int, Int> = [
      (0, 0), (1, 1), (1, 2), (1, 3), (1, 4), (1, 5), (2, 6),
    ]
    let lower = map.lowerBound(1)
    let upper = map.index(before: map.upperBound(1))
    var iterator = map[lower ..< upper].makeIterator()
    let first = try XCTUnwrap(iterator.next())
    XCTAssertEqual(first.key, 1)
    XCTAssertEqual(first.value, 1)
    map.eraseMulti(1)
    map.insert(key: 1, value: 9)

    for value in 2...4 {
      let pair = try XCTUnwrap(iterator.next())
      XCTAssertEqual(pair.key, 1)
      XCTAssertEqual(pair.value, value)
    }
    XCTAssertNil(iterator.next())
    XCTAssertNil(iterator.next())
    XCTAssertEqual(map.map(\.value), [0, 9, 6])
  }

  func test_multiMap_keyIteratorKeepsEquivalentKeysAfterGroupReplacement() {
    let b = LabeledKey(order: 1, label: "b")
    var map: RedBlackTreeMultiMap<LabeledKey, Int> = [
      (.init(order: 0, label: "a"), 0), (b, 1),
      (.init(order: 1, label: "c"), 2), (.init(order: 1, label: "d"), 3),
    ]
    var keys = map.keys.makeIterator()
    XCTAssertEqual(keys.next()?.label, "a")
    map.eraseMulti(b)
    map.insert(key: .init(order: 1, label: "x"), value: 9)

    for label in ["b", "c", "d"] {
      XCTAssertEqual(keys.next()?.label, label)
    }
    XCTAssertNil(keys.next())
    XCTAssertNil(keys.next())
    XCTAssertEqual(map.map(\.key.label), ["a", "x"])
  }

  func test_multiMap_groupIteratorDistinguishesStoredNilFromEndAfterErasure() {
    func makeMap() -> RedBlackTreeMultiMap<Int, Int?> {
      [(0, 0), (1, 1), (1, nil), (1, 3), (2, 4)]
    }

    func checkRemainder<I: IteratorProtocol>(_ iterator: inout I, line: UInt = #line)
    where I.Element == Int? {
      XCTAssertEqual(iterator.next(), .some(.none), line: line)
      XCTAssertEqual(iterator.next(), .some(.some(3)), line: line)
      XCTAssertEqual(iterator.next(), .none, line: line)
      XCTAssertEqual(iterator.next(), .none, line: line)
    }

    do {
      var map = makeMap()
      var iterator = map[1].makeIterator()
      XCTAssertEqual(iterator.next(), .some(.some(1)))
      map.eraseMulti(1)
      map.insert(key: 1, value: 9)

      checkRemainder(&iterator)
      XCTAssertEqual(map.map(\.value), [0, 9, 4])
    }

    do {
      var group = makeMap()[1]
      var iterator = group.makeIterator()
      XCTAssertEqual(iterator.next(), .some(.some(1)))
      group.erase()

      checkRemainder(&iterator)
      XCTAssertTrue(group.isEmpty)
    }
  }
}
