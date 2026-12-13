import RedBlackTreeCollections
import XCTest

/// `RedBlackTreeMappedValuesView`(`Dictionary`/`MultiMap`の`.values`が返す型)の仕様。
/// ジェネリックな共有Viewのため、代表としてDictionaryのインスタンスで検証する。
final class RedBlackTreeMappedValuesViewTests: RedBlackTreeTestCase {

  func test_valuesSwapAt_swapsValuesWithoutChangingKeys() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    let first = dictionary.startIndex
    let last = dictionary.index(before: dictionary.endIndex)

    dictionary.values.swapAt(first, last)

    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
    XCTAssertEqual(dictionary.map(\.value), ["c", "b", "a"])
  }

  func test_valuesSwapAt_sameIndexDoesNothing() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b"]
    let index = dictionary.startIndex

    dictionary.values.swapAt(index, index)

    XCTAssertEqual(dictionary.map(\.value), ["a", "b"])
  }

  /// 共有中の木で、同じ位置どうしの`swapAt`は何も変えず、木をコピーしないこと（RBT-099）。
  func test_valuesSwapAt_sameIndexOnSharedTree_keepsSharedStorage() {
    let original: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b"]
    var shared = original
    let i = shared.index(after: shared.startIndex)

    shared.values.swapAt(i, i)

    XCTAssertEqual(shared.map(\.value), ["a", "b"])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "同じ位置のswapAtで木がコピーされた"
    )
  }

  func test_valuesSwapAt_preservesValueSemanticsAfterCopy() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    let first = dictionary.startIndex
    let last = dictionary.index(before: dictionary.endIndex)
    let copy = dictionary

    dictionary.values.swapAt(first, last)

    XCTAssertEqual(dictionary.map(\.value), ["c", "b", "a"])
    XCTAssertEqual(copy.map(\.value), ["a", "b", "c"])
  }

  func test_valuesSubscript_getReturnsValueAtPosition() {
    let dictionary: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
    let index = dictionary.index(dictionary.startIndex, offsetBy: 1)
    XCTAssertEqual(dictionary.values[index], "b")
  }

  func test_valuesSubscript_setReplacesValueWithoutChangingKeys() {
    var dictionary: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
    let index = dictionary.index(dictionary.startIndex, offsetBy: 1)

    dictionary.values[index] = "changed"

    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
    XCTAssertEqual(dictionary.map(\.value), ["a", "changed", "c"])
  }

  func test_valuesSubscript_setPreservesValueSemanticsAfterCopy() {
    var dictionary: RedBlackTreeDictionary = [1: "a", 2: "b"]
    let copy = dictionary
    let index = dictionary.startIndex

    dictionary.values[index] = "changed"

    XCTAssertEqual(dictionary.map(\.value), ["changed", "b"])
    XCTAssertEqual(copy.map(\.value), ["a", "b"])
  }

  func test_valuesCount_matchesDictionaryCount() {
    let dictionary: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
    XCTAssertEqual(dictionary.values.count, 3)
    XCTAssertEqual(RedBlackTreeDictionary<Int, String>().values.count, 0)
  }

  func test_valuesFirstAndLast_followKeyOrder() {
    let dictionary: RedBlackTreeDictionary = [3: "c", 1: "a", 2: "b"]
    XCTAssertEqual(dictionary.values.first, "a")
    XCTAssertEqual(dictionary.values.last, "c")
    XCTAssertNil(RedBlackTreeDictionary<Int, String>().values.first)
    XCTAssertNil(RedBlackTreeDictionary<Int, String>().values.last)
  }

  func test_valuesPopFirstAndPopLast_removeEndpointsAndReturnRemovedValue() {
    var dictionary: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]

    XCTAssertEqual(dictionary.values.popFirst(), "a")
    XCTAssertEqual(dictionary.map(\.key), [2, 3])

    XCTAssertEqual(dictionary.values.popLast(), "c")
    XCTAssertEqual(dictionary.map(\.key), [2])
  }

  /// 空のビューに対する削除操作で、バッファをコピーしないこと。
  func test_valuesRemovalMethods_onEmptyView_doNotTriggerCopyOnWrite() {
    var empty = RedBlackTreeDictionary<Int, String>()
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(empty._copyCount, 0)
    #endif

    XCTAssertNil(empty.values.popFirst())
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(empty._copyCount, 0)
    #endif

    XCTAssertNil(empty.values.popLast())
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(empty._copyCount, 0)

    empty.values.erase()
    XCTAssertEqual(empty._copyCount, 0)

    empty.values.erase(where: { _ in true })
    XCTAssertEqual(empty._copyCount, 0)
    #endif
  }

  func
    test_valuesRemoveFirstAndRemoveLast_removeEndpointsAndReturnRemovedValue()
  {
    var dictionary: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]

    XCTAssertEqual(dictionary.values.removeFirst(), "a")
    XCTAssertEqual(dictionary.map(\.key), [2, 3])

    XCTAssertEqual(dictionary.values.removeLast(), "c")
    XCTAssertEqual(dictionary.map(\.key), [2])
  }

  func test_valuesErase_removesAllElementsInView() {
    var dictionary: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
    dictionary.values.erase()
    XCTAssertTrue(dictionary.isEmpty)
  }

  func test_valuesEraseWhere_removesOnlyMatchingElements() {
    var dictionary: RedBlackTreeDictionary = [1: "a", 2: "bb", 3: "ccc"]
    dictionary.values.erase(where: { $0.count >= 2 })
    XCTAssertEqual(dictionary.map(\.key), [1])
  }

  func test_valuesIsElementAndIsEnd_describeIndexValidity() {
    let dictionary: RedBlackTreeDictionary = [1: "a", 2: "b"]
    let start = dictionary.startIndex
    let end = dictionary.endIndex

    XCTAssertTrue(dictionary.values.isElement(at: start))
    XCTAssertFalse(dictionary.values.isElement(at: end))
    XCTAssertTrue(dictionary.values.isEnd(end))
    XCTAssertFalse(dictionary.values.isEnd(start))
  }
}

extension RedBlackTreeMappedValuesViewTests {
  private final class Ref {}
  private struct Probe {
    var ref = Ref()
    mutating func isUnique() -> Bool { isKnownUniquelyReferenced(&ref) }
  }

  /// `values[i]`で値をその場で変更するとき、値を取り出してコピーせず、格納された値を直接変更すること（RBT-093）。
  func test_subscript_modifyInPlace_doesNotCopyValue() {
    var dictionary: RedBlackTreeDictionary<Int, Probe> = [0: Probe()]
    let i = dictionary.startIndex

    XCTAssertEqual(dictionary.values[i].isUnique(), true)
  }

  /// MultiMapの`values[i]`でも、値をその場で変更するときに値をコピーしないこと（RBT-093）。
  func test_subscript_modifyInPlace_doesNotCopyValue_multiMap() {
    var multiMap: RedBlackTreeMultiMap<Int, Probe> = [
      (0, Probe()), (0, Probe()),
    ]
    let m = multiMap.index(after: multiMap.startIndex)
    XCTAssertEqual(multiMap.values[m].isUnique(), true)

  }

  /// 木を共有している辞書で`values[i]`を変更しても、共有元の値は変わらないこと（RBT-093）。
  func test_subscript_mutationOnSharedTree_keepsOriginal() {
    let original: RedBlackTreeDictionary<Int, [Int]> = [0: [1], 1: [2]]
    var shared = original
    let i = shared.index(after: shared.startIndex)

    shared.values[i].append(3)

    XCTAssertEqual(shared[1], [2, 3])
    XCTAssertEqual(original[1], [2])
    XCTAssertEqual(original[0], [1])
  }

}


extension RedBlackTreeMappedValuesViewTests {

  func test_equality_requiresOnlyEquatableValues() {
    struct Value: Equatable { let text: String }

    let lhs: RedBlackTreeDictionary<Int, Value> = [
      1: Value(text: "a"), 2: Value(text: "b"),
    ]
    let equal: RedBlackTreeDictionary<Int, Value> = [
      3: Value(text: "a"), 4: Value(text: "b"),
    ]
    let different: RedBlackTreeDictionary<Int, Value> = [
      1: Value(text: "a"), 2: Value(text: "c"),
    ]

    XCTAssertEqual(lhs.values, equal.values)
    XCTAssertNotEqual(lhs.values, different.values)
    XCTAssertTrue(
      lhs.values.elementsEqual([Value(text: "a"), Value(text: "b")])
    )
    XCTAssertFalse(
      lhs.values.elementsEqual([Value(text: "a"), Value(text: "c")])
    )
  }

  func test_comparison_usesValuesInKeyOrderRatherThanKeys() {
    let lhs: RedBlackTreeDictionary<Int, Int> = [1: 30, 2: 10]
    let rhs: RedBlackTreeDictionary<Int, Int> = [7: 30, 9: 10]
    let reversed: RedBlackTreeDictionary<Int, Int> = [1: 10, 2: 30]

    XCTAssertEqual(lhs.values, rhs.values)
    XCTAssertFalse(lhs.values < rhs.values)
    XCTAssertFalse(rhs.values < lhs.values)
    XCTAssertTrue(lhs.values.elementsEqual([30, 10]))
    XCTAssertFalse(lhs.values.elementsEqual([10, 30]))
    XCTAssertNotEqual(lhs.values, reversed.values)
    XCTAssertTrue(reversed.values < lhs.values)
    XCTAssertTrue(reversed.values.lexicographicallyPrecedes([30, 10]))
    XCTAssertFalse(lhs.values.lexicographicallyPrecedes([10, 30]))
  }

  func test_comparison_handlesEmptyViewsAndCommonPrefixes() {
    let empty = RedBlackTreeDictionary<Int, Int>().values
    let short = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [(1, 10)]
    )
    .values
    let long = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [
      (1, 10), (2, 20),
    ])
    .values

    XCTAssertEqual(empty, empty)
    XCTAssertTrue(empty.elementsEqual([Int]()))
    XCTAssertFalse(empty < empty)
    XCTAssertFalse(empty.lexicographicallyPrecedes([Int]()))
    XCTAssertTrue(empty < short)
    XCTAssertFalse(short < empty)
    XCTAssertNotEqual(short, long)
    XCTAssertTrue(short < long)
    XCTAssertFalse(long < short)
    XCTAssertTrue(short.lexicographicallyPrecedes([10, 20]))
    XCTAssertFalse(long.lexicographicallyPrecedes([10]))
    XCTAssertFalse(short.elementsEqual([10, 20]))
    XCTAssertFalse(long.elementsEqual([10]))
  }

  func test_comparison_observesCopyOnWriteMutation() {
    let dictionary: RedBlackTreeDictionary<Int, Int> = [1: 10, 2: 20]
    let original = dictionary.values
    var copy = original
    XCTAssertEqual(original, copy)

    copy[copy.startIndex] = 30

    XCTAssertTrue(original.elementsEqual([10, 20]))
    XCTAssertTrue(copy.elementsEqual([30, 20]))
    XCTAssertNotEqual(original, copy)
    XCTAssertTrue(original < copy)
    XCTAssertFalse(copy < original)
  }

  func test_comparison_multiMapPreservesDuplicateValuesAndTheirOrder() {
    let lhs = RedBlackTreeMultiMap(keysWithValues: [(1, 10), (1, 10), (2, 20)])
      .values
    let rhs = RedBlackTreeMultiMap(keysWithValues: [(3, 10), (3, 10), (4, 20)])
      .values
    let shorter = RedBlackTreeMultiMap(keysWithValues: [(1, 10), (2, 20)])
      .values

    XCTAssertEqual(lhs, rhs)
    XCTAssertFalse(lhs < rhs)
    XCTAssertTrue(lhs.elementsEqual([10, 10, 20]))
    XCTAssertNotEqual(lhs, shorter)
    XCTAssertTrue(lhs < shorter)
    XCTAssertTrue(lhs.lexicographicallyPrecedes([10, 20]))
  }
}

// RBT-117: 文書精査（第4回）で、Docコメントの主張にテストが無いと分かったもの。
extension RedBlackTreeMappedValuesViewTests {

  /// 削除済みのIndexは、Viewの`isElement(at:)`でも`isEnd(_:)`でも`false`になる。
  func test_isElementAndIsEnd_areFalseForRemovedIndex() {
    var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
    let removed = dict.index(forKey: 2)!
    dict.remove(at: removed)
    let values = dict.values
    XCTAssertFalse(values.isElement(at: removed))
    XCTAssertFalse(values.isEnd(removed))
  }

}

// MARK: - CustomStringConvertible / CustomDebugStringConvertible

// 表示の書式は契約ではないので固定しない。空のビューでも表示が止まらないことだけを確かめる。
extension RedBlackTreeMappedValuesViewTests {

  func test_description_smoke_forFilledAndEmptyViews() {
    var map = RedBlackTreeMultiMap<Int, String>()
    map.insert(key: 2, value: "b")
    map.insert(key: 2, value: "c")
    let dictionary: RedBlackTreeDictionary<Int, String> = [1: "x"]

    for view in [map[2], map[9]] {
      XCTAssertFalse(view.description.isEmpty)
      XCTAssertFalse(view.debugDescription.isEmpty)
    }
    XCTAssertFalse(dictionary.values.description.isEmpty)
    XCTAssertFalse(dictionary.values.debugDescription.isEmpty)
  }
}

// MARK: - 部分範囲（MultiMapのキー添字）

/// 範囲Viewの`values`が読み取り専用になったため、本体の一部だけを表すValuesは
/// MultiMapのキー添字`map[key]`だけになった。範囲外を持つValuesの仕様はこちらで確かめる。
extension RedBlackTreeMappedValuesViewTests {

  private struct ComparisonCountingKey: Comparable {
    nonisolated(unsafe) static var comparisonCount = 0

    let value: Int

    static func < (lhs: Self, rhs: Self) -> Bool {
      comparisonCount += 1
      return lhs.value < rhs.value
    }
  }

  private func makeKeyGroupMap() -> RedBlackTreeMultiMap<Int, String> {
    [(1, "outside-before"), (2, "b"), (2, "c"), (2, "d"), (3, "outside-after")]
  }

  /// 取り出したキー群のValuesで、位置1つの読み書きと`swapAt`はキーを比較しないこと。
  func test_keyGroupSingleIndexOperations_doNotCompareKeys() {
    let map = RedBlackTreeMultiMap<ComparisonCountingKey, String>(
      keysWithValues: [(0, "0"), (1, "1"), (1, "2"), (1, "3"), (2, "4")]
        .map { (ComparisonCountingKey(value: $0), $1) }
    )
    var values = map[ComparisonCountingKey(value: 1)]
    let first = values.startIndex
    let last = map.index(before: values.endIndex)

    ComparisonCountingKey.comparisonCount = 0
    XCTAssertEqual(values[first], "1")
    XCTAssertEqual(ComparisonCountingKey.comparisonCount, 0)

    values[first] = "changed"
    XCTAssertEqual(ComparisonCountingKey.comparisonCount, 0)
    XCTAssertEqual(Array(values), ["changed", "2", "3"])

    values.swapAt(first, last)
    XCTAssertEqual(ComparisonCountingKey.comparisonCount, 0)
    XCTAssertEqual(Array(values), ["3", "2", "changed"])
    XCTAssertEqual(map.map(\.value), ["0", "1", "2", "3", "4"])
  }

  /// `map[key][i]`で値をその場で変更するとき、値をコピーしないこと（RBT-093）。
  func test_keyGroupSubscript_modifyInPlace_doesNotCopyValue() {
    var map: RedBlackTreeMultiMap<Int, Probe> = [
      (0, Probe()), (1, Probe()), (1, Probe()), (2, Probe()),
    ]
    let i = map.index(after: map.index(after: map.startIndex))
    XCTAssertEqual(map[1][i].isUnique(), true)
  }

  /// キー群の`erase()`はキー群のペアだけを消し、消した範囲の直後のIndexを返すこと。
  func test_keyGroupErase_returnsIndexAfterRemovedRangeAndKeepsOutside() {
    var map = makeKeyGroupMap()
    let next = map[2].erase()
    XCTAssertEqual(map[next].key, 3)
    XCTAssertEqual(map.map(\.value), ["outside-before", "outside-after"])
  }

  /// キー群の`removeAll()`はキー群のペアだけを消すこと。
  func test_keyGroupRemoveAll_keepsPairsOutside() {
    var map = makeKeyGroupMap()
    map[2].removeAll()
    XCTAssertEqual(map.map(\.value), ["outside-before", "outside-after"])
  }

  /// `removeFirst(_:)` / `removeLast(_:)`はキー群の先頭・末尾から指定件数のペアを消すこと。
  func test_keyGroupRemoveFirstAndLastCount_removePairsFromGroupEnds() {
    var oneFromFront = makeKeyGroupMap()
    var oneFromBack = makeKeyGroupMap()
    oneFromFront[2].removeFirst(0)
    oneFromBack[2].removeLast(0)
    let all = ["outside-before", "b", "c", "d", "outside-after"]
    XCTAssertEqual(oneFromFront.map(\.value), all)
    XCTAssertEqual(oneFromBack.map(\.value), all)
    oneFromFront[2].removeFirst(1)
    oneFromBack[2].removeLast(1)
    XCTAssertEqual(oneFromFront.map(\.value), ["outside-before", "c", "d", "outside-after"])
    XCTAssertEqual(oneFromBack.map(\.value), ["outside-before", "b", "c", "outside-after"])

    var front = makeKeyGroupMap()
    front[2].removeFirst(2)
    XCTAssertEqual(front.map(\.value), ["outside-before", "d", "outside-after"])

    var back = makeKeyGroupMap()
    back[2].removeLast(2)
    XCTAssertEqual(back.map(\.value), ["outside-before", "b", "outside-after"])

    let original = makeKeyGroupMap()
    var fromFront = original[2]
    fromFront.removeFirst(3)
    XCTAssertTrue(fromFront.isEmpty)
    XCTAssertEqual(fromFront.startIndex, fromFront.endIndex)

    var fromBack = original[2]
    fromBack.removeLast(3)
    XCTAssertTrue(fromBack.isEmpty)
    XCTAssertEqual(fromBack.startIndex, fromBack.endIndex)
    XCTAssertEqual(original.map(\.value), ["outside-before", "b", "c", "d", "outside-after"])
  }

  /// キー群の`erase(where:)`で先頭を消しても、取り出したValuesには残りが残ること。
  func test_keyGroupEraseWhere_removingFirstElement_keepsRest() {
    let map = makeKeyGroupMap()
    var values = map[2]
    values.erase(where: { $0 == "b" })
    XCTAssertEqual(Array(values), ["c", "d"])
  }

  /// 共有中の木で、キー群の`erase(where:)`が何も消さないとき、木をコピーしないこと。
  /// 述語はキー群の各値に1回ずつ順に呼ばれること（RBT-081）。
  func test_keyGroupEraseWhere_nothingMatches_keepsSharedStorage() {
    let original = makeKeyGroupMap()
    var shared = original
    var visited: [String] = []

    shared[2].erase {
      visited.append($0)
      return false
    }

    XCTAssertEqual(visited, ["b", "c", "d"])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "何も消さないerase(where:)で木がコピーされた"
    )
  }

  /// キー群の`erase(where:)`は述語のエラーをそのまま投げ、投げた後は述語を呼ばず、
  /// キー群の外のペアに触れないこと。共有していた元のMultiMapは変わらないこと。
  /// 変更側の途中状態は契約がないため、外のペアが残り、元のペアだけを持つことだけを確かめる（RBT-046 X2）。
  func test_keyGroupEraseWhere_rethrowsPredicateErrorAndKeepsSharedOriginal() {
    struct StopError: Error, Equatable {}
    var map = makeKeyGroupMap()
    let original = map
    var visited: [String] = []

    XCTAssertThrowsError(
      try map[2].erase(where: { value in
        visited.append(value)
        if value == "c" { throw StopError() }
        return value == "b"
      })
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(visited, ["b", "c"], "キー群の先頭から順に呼ばれ、エラーの後は呼ばれないこと")
    XCTAssertEqual(original.map(\.value), ["outside-before", "b", "c", "d", "outside-after"])
    XCTAssertEqual(map.first?.value, "outside-before")
    XCTAssertEqual(map.last?.value, "outside-after")
    XCTAssertTrue(map.allSatisfy { pair in original.contains { $0 == pair } })
  }

  /// 最初の一致より前で投げた場合も、同じく投げた後は述語を呼ばず、外のペアと共有元を変えないこと（RBT-094）。
  func test_keyGroupEraseWhere_throwsBeforeFirstMatchAndKeepsSharedOriginal() {
    struct StopError: Error, Equatable {}
    var map = makeKeyGroupMap()
    let original = map
    var visited: [String] = []

    XCTAssertThrowsError(
      try map[2].erase(where: { value in
        visited.append(value)
        if value == "c" { throw StopError() }
        return false
      })
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(visited, ["b", "c"])
    XCTAssertEqual(original.map(\.value), ["outside-before", "b", "c", "d", "outside-after"])
    XCTAssertEqual(map.first?.value, "outside-before")
    XCTAssertEqual(map.last?.value, "outside-after")
    XCTAssertTrue(map.allSatisfy { pair in original.contains { $0 == pair } })
  }

  /// 共有中の木から取り出したキー群のValuesで`erase(where:)`しても、
  /// Valuesには残りが残り、元のMultiMapは変わらないこと（RBT-094）。
  func test_keyGroupEraseWhere_onStandaloneValuesOfSharedTree_keepsRestAndOriginal() {
    let original = makeKeyGroupMap()
    var values = original[2]
    var visited: [String] = []

    values.erase {
      visited.append($0)
      return $0 != "c"
    }

    XCTAssertEqual(visited, ["b", "c", "d"])
    XCTAssertEqual(Array(values), ["c"])
    XCTAssertEqual(values.count, 1)
    XCTAssertEqual(original.map(\.value), ["outside-before", "b", "c", "d", "outside-after"])
  }

  /// 取り出したキー群のValuesで、述語がすべてに一致すると、Valuesは空になり
  /// startIndexとendIndexが一致し、元のMultiMapは変わらないこと（RBT-094）。
  func test_keyGroupEraseWhere_allMatchOnStandaloneValues_emptiesValues() {
    let original = makeKeyGroupMap()
    var values = original[2]

    values.erase { _ in true }

    XCTAssertTrue(values.isEmpty)
    XCTAssertEqual(values.startIndex, values.endIndex)
    XCTAssertEqual(original.map(\.value), ["outside-before", "b", "c", "d", "outside-after"])
  }

  /// 同じ木を共有するValuesどうしの比較は、それぞれが表す範囲の値で行うこと。
  func test_comparison_checksBothBoundsOfValuesSharingStorage() {
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (2, 20), (3, 30)]
    let whole = map.values

    XCTAssertEqual(whole, map.values)
    XCTAssertFalse(whole < map.values)
    XCTAssertNotEqual(whole, map[1])
    XCTAssertTrue(map[1] < whole)
    XCTAssertNotEqual(whole, map[2])
    XCTAssertTrue(whole < map[2])
  }
}


extension RedBlackTreeMappedValuesViewTests {

  /// erase()と最後のpopLast()で空にしたValuesは、両端が一致し、共有元を変更しないこと。
  func test_viewEmptiedByEraseOrPopLast_hasEqualBounds() {
    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (3, "c")]
    var erased = map[2]
    _ = erased.erase()
    XCTAssertTrue(erased.isEmpty)
    XCTAssertEqual(erased.startIndex, erased.endIndex)

    let next = map.lowerBound(3)
    var popped = map[2]
    XCTAssertEqual(popped.popLast(), "b")
    XCTAssertTrue(popped.isEmpty)
    XCTAssertEqual(popped.startIndex, popped.endIndex)
    XCTAssertTrue(popped.isEnd(next))
    XCTAssertFalse(popped.isElement(at: next))
    XCTAssertEqual(map.map(\.key), [1, 2, 3])
    XCTAssertEqual(map.map(\.value), ["a", "b", "c"])
  }

  /// 木の途中の空キー群をeraseしても、木は変わらず、その位置のIndexを返すこと。
  func test_eraseEmptyKeyGroup_returnsItsPositionAndKeepsSource() {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (3, "c")]
    let position = map.lowerBound(2)
    let next = map[2].erase()
    XCTAssertEqual(next, position)
    XCTAssertEqual(map[next].key, 3)
    XCTAssertEqual(map.map(\.key), [1, 3])
    XCTAssertEqual(map.map(\.value), ["a", "c"])
  }
}

extension RedBlackTreeMappedValuesViewTests {

  func test_dictionary_swapAtUsesIndicesFromBeforeAndAfterCopy() throws {
    let original: RedBlackTreeDictionary<Int, Int> = [1: 10, 2: 20, 3: 30]
    let oldIndex = try XCTUnwrap(original.index(forKey: 2))
    var copy = original
    copy.removeValue(forKey: 1)
    copy[4] = 40
    let newIndex = try XCTUnwrap(copy.index(forKey: 4))
    let beforeSwap = copy
    copy.values.swapAt(oldIndex, newIndex)

    XCTAssertEqual(copy.map(\.key), [2, 3, 4])
    XCTAssertEqual(copy.map(\.value), [40, 30, 20])
    XCTAssertEqual(original.map(\.value), [10, 20, 30])
    XCTAssertEqual(beforeSwap.map(\.value), [20, 30, 40])
  }

  func test_wholeValuesWriteBackRemovalOnThrowAfterRemoveFirst() {
    struct Stop: Error {}
    typealias Dict = RedBlackTreeDictionary<Int, Int>
    typealias Map = RedBlackTreeMultiMap<Int, Int>
    func editDictionary(_ values: inout Dict.Values) throws {
      XCTAssertEqual(values.removeFirst(), 10)
      throw Stop()
    }
    func editMultiMap(_ values: inout Map.Values) throws {
      XCTAssertEqual(values.removeFirst(), 10)
      throw Stop()
    }

    let dictionary: Dict = [1: 10, 2: 20, 3: 30]
    var d = dictionary
    XCTAssertThrowsError(try editDictionary(&d.values)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(d, [2: 20, 3: 30])
    XCTAssertEqual(dictionary, [1: 10, 2: 20, 3: 30])

    let map: Map = [(1, 10), (1, 11), (2, 20)]
    var m = map
    XCTAssertThrowsError(try editMultiMap(&m.values)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(m, [(1, 11), (2, 20)])
    XCTAssertEqual(map, [(1, 10), (1, 11), (2, 20)])
  }

  func test_keyGroupComparisonUsesInteriorValues() {
    let map: RedBlackTreeMultiMap<Int, Int> = [
      (1, 10), (1, 30), (1, 40), (2, 10), (2, 20), (2, 40),
    ]
    XCTAssertNotEqual(map[1], map[2])
    XCTAssertLessThan(map[2], map[1])
    XCTAssertFalse(map[1] < map[2])
  }

  func test_dictionary_valuesIteratorKeepsUnreadValuesAfterSwap() {
    var dictionary: RedBlackTreeDictionary<Int, Int?> = [0: 0, 1: nil, 2: 2, 3: 3]
    var values = dictionary.values.makeIterator()
    XCTAssertEqual(values.next(), .some(.some(0)))
    let i = dictionary.lowerBound(1)
    let j = dictionary.lowerBound(2)
    dictionary.values.swapAt(i, j)

    XCTAssertEqual(values.next(), .some(.none))
    XCTAssertEqual(values.next(), .some(.some(2)))
    XCTAssertEqual(values.next(), .some(.some(3)))
    XCTAssertEqual(values.next(), .none)
    XCTAssertEqual(values.next(), .none)
    XCTAssertEqual(Array(dictionary.values), [0, 2, nil, 3])
  }
}
