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

  func test_valuesSwapAt_selectedIndices_swapsValuesInsideExplicitIndexRange() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "outside-before", 2: "first", 3: "middle", 4: "last",
      5: "outside-after",
    ]
    let lower = dictionary.index(dictionary.startIndex, offsetBy: 1)
    let upper = dictionary.index(dictionary.startIndex, offsetBy: 4)
    let last = dictionary.index(before: upper)

    dictionary.values.swapAt(lower, last)

    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3, 4, 5])
    XCTAssertEqual(
      dictionary.map(\.value),
      ["outside-before", "last", "middle", "first", "outside-after"]
    )
  }

  func test_valuesSwapAt_selectedIndices_preservesValueSemanticsAfterCopy() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "outside-before", 2: "first", 3: "last", 4: "outside-after",
    ]
    let lower = dictionary.index(dictionary.startIndex, offsetBy: 1)
    let upper = dictionary.index(dictionary.startIndex, offsetBy: 3)
    let last = dictionary.index(before: upper)
    let copy = dictionary

    dictionary.values.swapAt(lower, last)

    XCTAssertEqual(
      dictionary.map(\.value),
      ["outside-before", "last", "first", "outside-after"]
    )
    XCTAssertEqual(
      copy.map(\.value),
      ["outside-before", "first", "last", "outside-after"]
    )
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

    var empty = RedBlackTreeDictionary<Int, String>()
    XCTAssertNil(empty.values.popFirst())
    XCTAssertNil(empty.values.popLast())
  }

  /// 空のビューに対する削除系操作は、トラップしない以上、無駄なCoW
  /// (共有される空シングルトンバッファからの退避)も発生させないこと。
  func test_valuesRemovalMethods_onEmptyView_doNotTriggerCopyOnWrite() {
    #if _TREE_COPY_COUNTER
    var empty = RedBlackTreeDictionary<Int, String>()
    XCTAssertEqual(empty._copyCount, 0)

    XCTAssertNil(empty.values.popFirst())
    XCTAssertEqual(empty._copyCount, 0)

    XCTAssertNil(empty.values.popLast())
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
  /// `values[i]`で値をその場で変更するとき、値を取り出してコピーせず、格納された値を直接変更すること（RBT-093）。
  func test_subscript_modifyInPlace_doesNotCopyValue() {
    final class Ref {}
    struct Probe {
      var ref = Ref()
      mutating func isUnique() -> Bool { isKnownUniquelyReferenced(&ref) }
    }
    var dictionary: RedBlackTreeDictionary<Int, Probe> = [0: Probe()]
    let i = dictionary.startIndex

    XCTAssertEqual(dictionary.values[i].isUnique(), true)
  }

  /// MultiMapの`values[i]`でも、値をその場で変更するときに値をコピーしないこと（RBT-093）。
  func test_subscript_modifyInPlace_doesNotCopyValue_multiMap() {
    final class Ref {}
    struct Probe {
      var ref = Ref()
      mutating func isUnique() -> Bool { isKnownUniquelyReferenced(&ref) }
    }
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
