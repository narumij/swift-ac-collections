import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapInsertionTests: RedBlackTreeTestCase {

  func test_insert_preservesInsertionOrderForEquivalentKeys() {
    var map = RedBlackTreeMultiMap<Int, String>()

    map.insert((1, "a"))
    map.insert((2, "x"))
    map.insert((1, "b"))
    map.insert((1, "c"))

    XCTAssertEqual(map.map(\.key), [1, 1, 1, 2])
    XCTAssertEqual(map.filter { $0.key == 1 }.map(\.value), ["a", "b", "c"])
  }

  func test_insertContentsOf_preservesEveryKeyValuePair() {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "a")]

    map.insert(contentsOf: [(1, "b"), (2, "c"), (2, "d")])

    XCTAssertEqual(map.map(\.key), [1, 1, 2, 2])
    XCTAssertEqual(map.map(\.value), ["a", "b", "c", "d"])
  }

  func test_insertContentsOf_emptyMultiMapIntoSharedMultiMapDoesNotCopy() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"),
    ]
    var shared = original

    shared.insert(contentsOf: RedBlackTreeMultiMap<Int, String>())

    XCTAssertEqual(shared.map(\.key), [1, 2, 2])
    XCTAssertEqual(shared.map(\.value), ["a", "b", "c"])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "空のMultiMapのinsert(contentsOf:)で木がコピーされた"
    )
  }

  func test_insertContentsOf_emptySequenceIntoSharedMultiMapDoesNotCopy() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"),
    ]
    var shared = original

    shared.insert(contentsOf: [(Int, String)]())

    XCTAssertEqual(shared.map(\.key), [1, 2, 2])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "空のSequenceのinsert(contentsOf:)で木がコピーされた"
    )
  }

  func test_insertContentsOf_singlePassSequenceConsumesEveryElementOnce() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (3, "c")]
    var map = original
    let source = SinglePassSequence([(0, "x"), (3, "y")])

    map.insert(contentsOf: source)

    XCTAssertEqual(map.map(\.key), [0, 1, 3, 3])
    XCTAssertEqual(map.map(\.value), ["x", "a", "c", "y"])
    XCTAssertEqual(original.map(\.value), ["a", "c"])
    XCTAssertEqual(source.makeIteratorCount, 1)
    XCTAssertTrue(source.isExhausted)
  }

  func test_reinsertingEquivalentKey_appendsAfterRemainingEquivalentEntries() {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c")]

    _ = map.remove(at: map.startIndex)
    map.insert((1, "d"))

    XCTAssertEqual(map.map(\.value), ["b", "c", "d"])
  }

  // MARK: - 同値キーの並び（RBT-074）

  /// キーと値の列からの初期化は、同値キーの値を入力の順に並べること（RBT-074）
  func test_initFromPairs_keepsInputOrderOfEquivalentKeys() {
    let pairs = [(2, "b1"), (1, "a1"), (2, "b2"), (1, "a2"), (2, "b3")]
    let expected = ["a1", "a2", "b1", "b2", "b3"]

    XCTAssertEqual(
      RedBlackTreeMultiMap<Int, String>(keysWithValues: pairs).map(\.value),
      expected
    )
    XCTAssertEqual(
      RedBlackTreeMultiMap<Int, String>(keysWithValues: AnySequence(pairs))
        .map(\.value),
      expected
    )
  }

  /// insert(contentsOf:)・inserting(contentsOf:)は、既存の同値キーの後ろに、
  /// 入力側の同値キーの値を入力の順で置くこと（RBT-074）
  func test_insertContentsOf_appendsEquivalentKeyPairsAfterExistingOnes() {
    let map = RedBlackTreeMultiMap<Int, String>(keysWithValues: [
      (1, "a0"), (5, "a1"), (5, "a2"), (9, "a9"),
    ])
    let other = [(5, "b1"), (5, "b2"), (5, "b3"), (7, "b7")]
    let expected = ["a0", "a1", "a2", "b1", "b2", "b3", "b7", "a9"]

    var fromMultiMap = map
    fromMultiMap.insert(
      contentsOf: RedBlackTreeMultiMap<Int, String>(keysWithValues: other)
    )
    XCTAssertEqual(fromMultiMap.map(\.value), expected)

    var fromSequence = map
    fromSequence.insert(contentsOf: other)
    XCTAssertEqual(fromSequence.map(\.value), expected)

    XCTAssertEqual(
      map.inserting(
        contentsOf: RedBlackTreeMultiMap<Int, String>(keysWithValues: other)
      )
      .map(\.value),
      expected
    )
    XCTAssertEqual(map.inserting(contentsOf: other).map(\.value), expected)
  }

  /// 固定シードの乱択入力でも、初期化とinsert(contentsOf:)の結果が、
  /// キーごとに「既存の並び→入力の並び」（安定なmerge）と一致すること（RBT-074）
  func test_insertContentsOf_matchesStableMergeForSeededInputs() {
    var random = InsertionOrderRandom(seed: 0x5EED_0074)

    for trial in 0 ..< 200 {
      let lhs = (0 ..< Int.random(in: 0 ... 40, using: &random))
        .map { (Int.random(in: 0 ... 5, using: &random), "a\($0)") }
      let rhs = (0 ..< Int.random(in: 0 ... 40, using: &random))
        .map { (Int.random(in: 0 ... 5, using: &random), "b\($0)") }
      let expected = (lhs + rhs).enumerated()
        .sorted { ($0.element.0, $0.offset) < ($1.element.0, $1.offset) }
        .map(\.element.1)

      var fromMultiMap = RedBlackTreeMultiMap<Int, String>(keysWithValues: lhs)
      fromMultiMap.insert(
        contentsOf: RedBlackTreeMultiMap<Int, String>(keysWithValues: rhs)
      )
      XCTAssertEqual(fromMultiMap.map(\.value), expected, "trial \(trial)")

      var fromSequence = RedBlackTreeMultiMap<Int, String>(keysWithValues: lhs)
      fromSequence.insert(contentsOf: rhs)
      XCTAssertEqual(fromSequence.map(\.value), expected, "trial \(trial)")
    }
  }

  func test_insertWithHint_handlesEquivalentGoodAndBadHints() {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "c"), (3, "x")]

    let duplicate = map.insert((1, "b"), hint: map.index(after: map.startIndex))
    XCTAssertEqual(map[duplicate].value, "b")

    let goodHint = map.firstIndex(of: 3)!
    let insertedWithGoodHint = map.insert((2, "good"), hint: goodHint)
    XCTAssertEqual(map[insertedWithGoodHint].value, "good")

    let insertedWithBadHint = map.insert((4, "bad"), hint: map.startIndex)
    XCTAssertEqual(map[insertedWithBadHint].value, "bad")
    XCTAssertEqual(map.map(\.key), [1, 1, 1, 2, 3, 4])
  }

  /// `insert(_:hint:)`は、std::multimapと同様にhintが示す位置そのものへ挿入する。
  /// hintが同値キー群の途中を指す場合、新しいpairは末尾ではなくその途中へ入る
  /// (通常の`insert(_:)`が常に同値キー群の末尾へ追加するのとは異なる)。
  /// 2026-10-03にユーザー確認: C++の`std::multimap::insert(hint, value)`に倣う。
  func test_insertWithHint_placesNewPairAtHintPositionWithinEquivalentKeyGroup()
  {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c")]
    let hint = map.index(after: map.startIndex)  // "b"を指す

    map.insert((1, "X"), hint: hint)

    XCTAssertEqual(map.map(\.value), ["a", "X", "b", "c"])
  }

  /// hintがそのまま使えない位置でも、hintは同値キー群の中の位置に影響する。
  /// std::multimapと同様にhintの直前にできるだけ近い位置へ入るため、
  /// hintが群より前なら群の先頭、群より後ろなら群の末尾になる。
  /// 「hintは性能にしか影響しない」というDocコメントの誤り（RBT-117）を受けて追加。
  func test_insertWithHint_outsideEquivalentKeyGroupPlacesPairAtNearestGroupEnd() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (0, "z"), (1, "a"), (1, "b"), (3, "y"),
    ]

    var hintBeforeGroup = original
    hintBeforeGroup.insert((1, "X"), hint: hintBeforeGroup.startIndex)  // "z"を指す
    XCTAssertEqual(hintBeforeGroup.map(\.key), [0, 1, 1, 1, 3])
    XCTAssertEqual(hintBeforeGroup.map(\.value), ["z", "X", "a", "b", "y"])

    var hintAfterGroup = original
    hintAfterGroup.insert((1, "X"), hint: hintAfterGroup.endIndex)
    XCTAssertEqual(hintAfterGroup.map(\.key), [0, 1, 1, 1, 3])
    XCTAssertEqual(hintAfterGroup.map(\.value), ["z", "a", "b", "X", "y"])

    var ordinary = original
    ordinary.insert((1, "X"))
    XCTAssertEqual(ordinary.map(\.value), ["z", "a", "b", "X", "y"])
  }

  func test_updateValue_replacesOnlyTheSpecifiedDuplicatePosition() {
    var map: RedBlackTreeMultiMap<Int, String> = [
      (1, "first"), (1, "middle"), (1, "last"),
    ]
    let index = map.index(after: map.startIndex)

    let oldValue = map.updateValue("new", at: index)

    XCTAssertEqual(oldValue, "middle")
    XCTAssertEqual(map.map(\.value), ["first", "new", "last"])
  }

  #if false
  // RBT-048: Previous nil-returning contract; retained for API review.
  func test_updateValue_rejectsEndIndex() {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "value")]

    XCTAssertNil(map.updateValue("new", at: map.endIndex))
    XCTAssertEqual(map.map(\.value), ["value"])
  }
  #endif

  func test_updateValue_preservesValueSemanticsAfterCopy() {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "old")]
    let copy = map

    XCTAssertEqual(map.updateValue("new", at: map.startIndex), "old")

    XCTAssertEqual(map.first?.value, "new")
    XCTAssertEqual(copy.first?.value, "old")
  }

  /// 同じkeyの群から中央を削除した後、保存していたIndexへのupdateValueはnilを返し、
  /// 残っているkey/valueを変えないこと（RBT-045 MM1）
  #if false
  // RBT-048: Previous nil-returning contract; retained for API review.
  func test_updateValue_atRemovedIndexReturnsNilAndKeepsSurvivors() {
    var map: RedBlackTreeMultiMap<Int, String> = [
      (1, "first"), (1, "middle"), (1, "last"), (2, "other"),
    ]
    let removedIndex = map.index(after: map.startIndex)
    XCTAssertEqual(map.remove(at: removedIndex).value, "middle")
    XCTAssertFalse(map.isElement(at: removedIndex), "削除した位置のIndexは無効になっていること")

    XCTAssertNil(map.updateValue("new", at: removedIndex))

    XCTAssertEqual(map.map(\.key), [1, 1, 2])
    XCTAssertEqual(map.map(\.value), ["first", "last", "other"])
    XCTAssertEqual(map.count(forKey: 1), 2)
  }
  #endif

  /// MultiMapはキー重複を許容するため、既存キーへの`index(inserting:)`も
  /// (Setのような一意挿入ではなく)常に新しいエントリとして挿入されること。
  func test_indexInserting_allowsDuplicateKeysAndErasesByIndex() {
    var map = RedBlackTreeMultiMap<Int, String>()

    let first = map.index(inserting: (1, "a"))
    XCTAssertTrue(first.inserted)

    let second = map.index(inserting: (1, "b"))
    XCTAssertTrue(second.inserted, "MultiMapなので同じキーでも挿入されるはず")
    XCTAssertNotEqual(first.index, second.index)

    XCTAssertEqual(map.map(\.key), [1, 1])
    XCTAssertEqual(map.map(\.value), ["a", "b"])

    let next = map.erase(exactly: first.index)
    XCTAssertEqual(next, map.startIndex)
    XCTAssertEqual(map.map(\.value), ["b"])

    let end = map.erase(exactly: second.index)
    XCTAssertEqual(end, map.endIndex)
    XCTAssertTrue(map.isEmpty)
    XCTAssertNil(map.erase(exactly: second.index))
  }

  /// 空のMultiMapに対して`erase(exactly:)`を呼んでもトラップせず、`nil`を返すこと。
  /// コピー回数の計測を有効にした構成では、バッファをコピーしないことも確認する。
  func test_eraseExactly_onEmptyMapReturnsNilWithoutTrapping() {
    var map = RedBlackTreeMultiMap<Int, String>()

    #if _TREE_COPY_COUNTER
    XCTAssertEqual(map._copyCount, 0)
    #endif
    XCTAssertNil(map.erase(exactly: map.startIndex))
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(map._copyCount, 0, "空の削除はnilを返すだけで、バッファのコピーを発生させないはず")
    #endif
    XCTAssertNil(map.erase(exactly: map.endIndex))
  }

  /// 共有中の空でない木に`endIndex`で`erase(exactly:)`しても、`nil`を返し木をコピーしないこと（RBT-081）。
  func test_eraseExactly_endIndexKeepsSharedStorage() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"),
    ]
    var shared = original

    XCTAssertNil(shared.erase(exactly: shared.endIndex))

    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "endIndexのerase(exactly:)で木がコピーされた"
    )
  }

  /// 共有中の空でない木に失効したIndexで`erase(exactly:)`しても、`nil`を返し木をコピーしないこと（RBT-081）。
  func test_eraseExactly_staleIndexKeepsSharedStorage() {
    var shared: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"),
    ]
    let i = shared.startIndex
    XCTAssertNotNil(shared.erase(exactly: i))
    let original = shared

    XCTAssertNil(shared.erase(exactly: i))

    XCTAssertEqual(shared.map(\.value), ["b", "c"])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "失効したIndexのerase(exactly:)で木がコピーされた"
    )
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapInsertContentsOfTests: RedBlackTreeTestCase {

  /// `insert(contentsOf:)`と`inserting(contentsOf:)`は、同値キーも含め全ての組を加えること。
  func testInsertAndInsertingContentsOfMultiMap() {
    let other = RedBlackTreeMultiMap<Int, String>(keysWithValues: [
      (1, "x"), (3, "c"),
    ])
    var m = RedBlackTreeMultiMap<Int, String>(keysWithValues: [
      (1, "a"), (2, "b"),
    ])
    let combined = m.inserting(contentsOf: other)
    XCTAssertEqual(combined.map(\.key), [1, 1, 2, 3])
    XCTAssertEqual(m.map(\.key), [1, 2], "insertingは元を変えない")
    XCTAssertEqual(combined.map(\.value), ["a", "x", "b", "c"])
    XCTAssertEqual(m.map(\.value), ["a", "b"])
    XCTAssertEqual(other.map(\.key), [1, 3])
    XCTAssertEqual(other.map(\.value), ["x", "c"])
    m.insert(contentsOf: other)
    XCTAssertEqual(m.map(\.key), [1, 1, 2, 3])
    XCTAssertEqual(m.map(\.value), ["a", "x", "b", "c"], "同値キーは既存の後ろに入る")
  }
}

/// SplitMix64. 並びのテストで、再現できる乱択入力を作る
private struct InsertionOrderRandom: RandomNumberGenerator {
  var state: UInt64
  init(seed: UInt64) { state = seed }
  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var z = state
    z = (z ^ (z &>> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z &>> 27)) &* 0x94D0_49BB_1331_11EB
    return z ^ (z &>> 31)
  }
}

extension RedBlackTreeMultiMapInsertionTests {

  /// A hint at `startIndex` or `endIndex` is accepted, including on an empty map
  /// and for a key equal to the first entry.
  func test_insertWithHint_acceptsStartAndEndIndexBoundaries() {
    var empty = RedBlackTreeMultiMap<Int, String>()
    let intoEmpty = empty.insert((10, "a"), hint: empty.endIndex)
    XCTAssertEqual(empty[intoEmpty].value, "a")
    XCTAssertEqual(empty.map(\.key), [10])

    var map: RedBlackTreeMultiMap = [(10, "a"), (20, "b")]
    let atEnd = map.insert((30, "c"), hint: map.endIndex)
    XCTAssertEqual(map[atEnd].value, "c")
    XCTAssertEqual(map.index(after: atEnd), map.endIndex)

    let newLeast = map.insert((5, "z"), hint: map.startIndex)
    XCTAssertEqual(newLeast, map.startIndex)
    XCTAssertEqual(map.map(\.key), [5, 10, 20, 30])

    var group: RedBlackTreeMultiMap = [(1, "first")]
    let atStart = group.insert((1, "new"), hint: group.startIndex)
    XCTAssertEqual(atStart, group.startIndex)
    XCTAssertEqual(group.map(\.value), ["new", "first"])
  }
}

extension RedBlackTreeMultiMapInsertionTests {

  func test_multiMap_insert_returnsNewPairForExistingKey() {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "a")]

    let pair = map.insert((1, "b"))
    XCTAssertTrue(pair.inserted)
    XCTAssertEqual(pair.memberAfterInsert.key, 1)
    XCTAssertEqual(pair.memberAfterInsert.value, "b")

    let labeled = map.insert(key: 1, value: "c")
    XCTAssertTrue(labeled.inserted)
    XCTAssertEqual(labeled.memberAfterInsert.key, 1)
    XCTAssertEqual(labeled.memberAfterInsert.value, "c")
    XCTAssertEqual(Array(map[1]), ["a", "b", "c"])
  }

  func test_multiMap_sameHintKeepsPointingToOriginalPairAcrossInsertions() {
    let source: RedBlackTreeMultiMap<Int, Int> = [(0, 0), (1, 10), (1, 11), (1, 12), (2, 99)]
    let hint = source.index(after: source.lowerBound(1))
    var copy = source
    copy.eraseMulti(0)

    for value in [50, 51] {
      let before = copy
      let previousValues = before.map(\.value)
      let inserted = copy.insert((1, value), hint: hint)
      XCTAssertEqual(copy[inserted].value, value)
      XCTAssertEqual(copy[copy.index(after: inserted)].value, 11)
      XCTAssertEqual(copy[hint].value, 11)
      XCTAssertEqual(before.map(\.value), previousValues)
    }
    XCTAssertEqual(copy.map(\.value), [10, 50, 51, 11, 12, 99])
    XCTAssertEqual(source.map(\.value), [0, 10, 11, 12, 99])
  }

  func test_multiMap_indexInserting_returnsNewOccurrenceBeforeNextKey() {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (3, "z")]
    let result = map.index(inserting: (1, "b"))

    XCTAssertTrue(result.inserted)
    XCTAssertEqual(map[result.index].value, "b")
    XCTAssertEqual(map.map(\.value), ["a", "b", "z"])
  }

  func test_multiMap_sharedMiddleUpdatePreservesOccurrenceInBothTrees() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c")]
    let i = original.index(after: original.startIndex)
    var copy = original
    let old = copy.updateValue("X", at: i)

    XCTAssertEqual(old, "b")
    XCTAssertEqual(copy.map(\.value), ["a", "X", "c"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c"])
    XCTAssertTrue(copy.isElement(at: i))
    XCTAssertTrue(original.isElement(at: i))
    XCTAssertEqual(copy[i].value, "X")
    XCTAssertEqual(original[i].value, "b")
  }
}

extension RedBlackTreeMultiMapInsertContentsOfTests {

  func test_multiMap_selfInsertion_appendsEachEquivalentGroupInOrder() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (2, "c")]
    var map = original
    map.insert(contentsOf: map)

    XCTAssertEqual(map.map(\.key), [1, 1, 1, 1, 2, 2])
    XCTAssertEqual(map.map(\.value), ["a", "b", "a", "b", "c", "c"])
    XCTAssertEqual(original.map(\.key), [1, 1, 2])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c"])
  }

  func test_multiMap_bulkInsertionPreservesIndexOfExistingOccurrence() {
    let original: RedBlackTreeMultiMap<Int, String> = [(2, "a"), (2, "b")]
    let i = original.index(after: original.startIndex)
    let pairs = [(1, "x"), (2, "c")]

    for useSequence in [false, true] {
      var copy = original
      if useSequence {
        copy.insert(contentsOf: SinglePassSequence(pairs))
      } else {
        copy.insert(contentsOf: RedBlackTreeMultiMap(keysWithValues: pairs))
      }

      XCTAssertEqual(copy.map(\.value), ["x", "a", "b", "c"])
      XCTAssertEqual(original.map(\.value), ["a", "b"])
      guard copy.isElement(at: i) else { return XCTFail("Expected the saved index to remain valid") }
      XCTAssertEqual(copy[i].value, "b")
      XCTAssertTrue(original.isElement(at: i))
      XCTAssertEqual(original[i].value, "b")
    }
  }
}
