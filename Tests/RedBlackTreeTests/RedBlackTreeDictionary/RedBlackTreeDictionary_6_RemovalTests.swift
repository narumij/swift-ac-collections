import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionaryRemovalTests: RedBlackTreeTestCase {

  func test_removeValueForKey_returnsRemovedValue() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]

    XCTAssertNil(dictionary.removeValue(forKey: 0))
    XCTAssertEqual(dictionary.removeValue(forKey: 2), "b")
    XCTAssertEqual(dictionary.map(\.key), [1, 3])
  }

  func test_removeAt_removesSelectedEntry() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    let index = dictionary.firstIndex(of: 2)!

    let removed = dictionary.remove(at: index)

    XCTAssertEqual(removed.key, 2)
    XCTAssertEqual(removed.value, "b")
    XCTAssertEqual(dictionary.map(\.key), [1, 3])
  }

  /// 共有状態で削除しても元を保ち、削除位置の次のIndexを返すこと（RBT-056）。
  func test_eraseIndex_preservesSharedOriginalAndReturnsSuccessor() {
    let expected = ["a", "b", "c"]
    for offset in expected.indices {
      let original = RedBlackTreeDictionary<Int, String>(keysWithValues: [
        (1, "a"), (2, "b"), (3, "c"),
      ])
      var copy = original
      let index = copy.index(copy.startIndex, offsetBy: offset)

      let next = copy.erase(index)

      var remaining = expected
      remaining.remove(at: offset)
      XCTAssertEqual(original.map(\.value), expected)
      XCTAssertEqual(copy.map(\.value), remaining)
      if offset == remaining.count {
        XCTAssertEqual(next, copy.endIndex)
      } else {
        XCTAssertEqual(copy[next].value, remaining[offset])
      }
    }
  }

  func test_erase_returnsTheFollowingIndex() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    let removed = dictionary.firstIndex(of: 2)!

    let next = dictionary.erase(removed)

    XCTAssertEqual(dictionary[next].key, 3)
    XCTAssertEqual(dictionary.map(\.key), [1, 3])
  }

  func test_eraseWhere_removesEveryMatchingEntry() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "keep", 2: "remove", 3: "keep", 4: "remove",
    ]

    dictionary.erase { $0.key.isMultiple(of: 2) }

    XCTAssertEqual(dictionary.map(\.key), [1, 3])
  }

  /// erase(where:)は述語のエラーをそのまま投げ、投げた後は述語を呼ばないこと。
  /// 共有していた元の辞書のkey/valueは変わらないこと。変更側の途中状態は、元の要素だけを
  /// キー順に持つことだけを確かめる（RBT-044 D2）
  func test_eraseWhere_rethrowsPredicateErrorAndKeepsSharedOriginal() {
    struct StopError: Error, Equatable {}
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d",
    ]
    var dictionary = original
    var visited: [Int] = []

    XCTAssertThrowsError(
      try dictionary.erase { element in
        visited.append(element.key)
        if element.key == 3 { throw StopError() }
        return element.key == 2
      }
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(visited, [1, 2, 3])
    XCTAssertEqual(original.map(\.key), [1, 2, 3, 4])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
    XCTAssertEqual(dictionary.map(\.key), dictionary.map(\.key).sorted())
    XCTAssertTrue(dictionary.allSatisfy { original[$0.key] == $0.value })
  }

  /// 共有コピーを残して参照Valueを置換・削除しても、共有元は元の参照を保ち、
  /// 戻り値として取り出した旧値は保持している間は生存し、最後の保持を解いたときに解放されること（RBT-044 D4）
  func test_sharedReferenceValuesSurviveReplacementAndRemovalUntilTheLastOwner()
  {
    final class Box {
      let id: Int;
      init(_ id: Int) { self.id = id }
    }
    weak var weakFirst: Box?
    weak var weakSecond: Box?
    var dictionary: RedBlackTreeDictionary<Int, Box>
    do {
      let first = Box(1)
      let second = Box(2)
      weakFirst = first
      weakSecond = second
      dictionary = [1: first, 2: second]
    }
    var shared = dictionary

    var oldFirst = dictionary.updateValue(Box(10), forKey: 1)
    var oldSecond = dictionary.removeValue(forKey: 2)
    XCTAssertTrue(oldFirst === weakFirst)
    XCTAssertTrue(oldSecond === weakSecond)
    XCTAssertEqual(dictionary.map(\.key), [1])
    XCTAssertEqual(dictionary[1]?.id, 10)
    XCTAssertEqual(shared.map(\.key), [1, 2])
    XCTAssertTrue(shared[1] === weakFirst, "共有元は元の参照を保つこと")
    XCTAssertTrue(shared[2] === weakSecond)

    shared = [:]
    XCTAssertNotNil(weakFirst, "取り出した旧値を保持している間は生存すること")
    XCTAssertNotNil(weakSecond)

    oldFirst = nil
    XCTAssertNil(weakFirst, "最後の保持を解いたときに解放されること")
    XCTAssertNotNil(weakSecond)
    oldSecond = nil
    XCTAssertNil(weakSecond)
  }

  func test_popFirst_removesLowestKey() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      3: "c", 1: "a", 2: "b",
    ]

    XCTAssertEqual(dictionary.popFirst()?.key, 1)
    XCTAssertEqual(dictionary.map(\.key), [2, 3])
  }

  func test_popLast_keepsFirstUntilEmptyAndPreservesSharedOriginal() {
    let original: RedBlackTreeDictionary<Int, String> = [
      4: "d", 2: "b", 6: "f", 1: "a", 3: "c", 5: "e", 7: "g",
    ]
    var copy = original

    for key in (1...7).reversed() {
      XCTAssertEqual(copy.first?.key, 1)
      let removed = copy.popLast()
      XCTAssertEqual(removed?.key, key)
      XCTAssertEqual(removed?.value, original[key])
      XCTAssertEqual(copy.count, key - 1)
    }
    XCTAssertEqual(copy.startIndex, copy.endIndex)
    XCTAssertNil(copy.popLast())
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "e", "f", "g"])
  }

  /// 空のコンテナに対する削除操作で、バッファをコピーしないこと。
  func test_removalMethods_onEmptyDictionary_doNotTriggerCopyOnWrite() {
    var empty = RedBlackTreeDictionary<Int, String>()
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(empty._copyCount, 0)
    #endif

    XCTAssertNil(empty.popFirst())
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(empty._copyCount, 0)

    XCTAssertNil(empty.popLast())
    XCTAssertEqual(empty._copyCount, 0)

    XCTAssertNil(empty.removeValue(forKey: 1))
    XCTAssertEqual(empty._copyCount, 0)

    empty.removeAll(keepingCapacity: true)
    XCTAssertEqual(
      empty._copyCount,
      0,
      "空の辞書へのremoveAll(keepingCapacity: true)は退避コピーを発生させないはず"
    )

    var predicateCalled = false
    empty.erase(where: { _ in
      predicateCalled = true
      return true
    })
    XCTAssertFalse(predicateCalled, "空の辞書へのerase(where:)は述語を呼ばないはず")
    XCTAssertEqual(empty._copyCount, 0, "空の辞書へのerase(where:)は退避コピーを発生させないはず")
    #endif
  }

  func test_removeFirstAndRemoveLast_followKeyOrder() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      3: "c", 1: "a", 2: "b",
    ]

    XCTAssertEqual(dictionary.removeFirst().key, 1)
    XCTAssertEqual(dictionary.removeLast().key, 3)
    XCTAssertEqual(dictionary.first?.key, 2)
    XCTAssertEqual(dictionary.last?.key, 2)
  }

  func test_removeAll_clearsEntriesAndHonorsCapacityChoice() {
    var keepingCapacity = RedBlackTreeDictionary(
      uniqueKeysWithValues: (0 ..< 10).map { ($0, $0) }
    )
    let originalCapacity = keepingCapacity.capacity

    keepingCapacity.removeAll(keepingCapacity: true)
    XCTAssertTrue(keepingCapacity.isEmpty)
    XCTAssertEqual(keepingCapacity.capacity, originalCapacity)

    var releasingCapacity = RedBlackTreeDictionary(
      uniqueKeysWithValues: (0 ..< 10).map { ($0, $0) }
    )
    releasingCapacity.removeAll()
    XCTAssertTrue(releasingCapacity.isEmpty)
  }

  /// popFirst/popLast/removeValue(forKey:)/removeAllが、保持していた参照型の値を
  /// 正しく解放すること(二重解放やリークがないこと)
  func test_variousRemovalMethods_releaseRetainedReferenceValuesExactlyOnce() {
    final class DeinitializeCounter {
      nonisolated(unsafe) static var count = 0
      init() { Self.count += 1 }
      deinit { Self.count -= 1 }
    }

    var dictionary = RedBlackTreeDictionary<Int, DeinitializeCounter>(
      uniqueKeysWithValues: (0 ..< 4).map { ($0, DeinitializeCounter()) }
    )
    XCTAssertEqual(DeinitializeCounter.count, 4)

    _ = dictionary.popFirst()
    XCTAssertEqual(DeinitializeCounter.count, 3)

    _ = dictionary.popLast()
    XCTAssertEqual(DeinitializeCounter.count, 2)

    _ = dictionary.removeValue(forKey: 1)
    XCTAssertEqual(DeinitializeCounter.count, 1)

    dictionary.removeAll()
    XCTAssertEqual(DeinitializeCounter.count, 0)
  }

  /// `subscript(key:)`へのnil代入(キー削除)が、参照型Valueを二重解放せずに
  /// ちょうど1回だけ解放すること(2026-10-03発見・修正済みの回帰防止テスト)
  func test_subscriptAssignNil_releasesRetainedReferenceValueExactlyOnce() {
    final class DeinitializeCounter {
      nonisolated(unsafe) static var count = 0
      init() { Self.count += 1 }
      deinit { Self.count -= 1 }
    }

    var dictionary = RedBlackTreeDictionary<Int, DeinitializeCounter>(
      uniqueKeysWithValues: (0 ..< 3).map { ($0, DeinitializeCounter()) }
    )
    XCTAssertEqual(DeinitializeCounter.count, 3)

    dictionary[1] = nil

    XCTAssertEqual(DeinitializeCounter.count, 2)
  }

  /// `subscript(key:)`へ既存キーの新しい値を代入したとき、古い参照型Valueが
  /// リークせずちょうど1回だけ解放されること(`.move()`廃止に伴う回帰防止テスト)
  func test_subscriptOverwriteExistingKey_releasesOldReferenceValueExactlyOnce()
  {
    final class DeinitializeCounter {
      nonisolated(unsafe) static var count = 0
      init() { Self.count += 1 }
      deinit { Self.count -= 1 }
    }

    var dictionary = RedBlackTreeDictionary<Int, DeinitializeCounter>(
      uniqueKeysWithValues: (0 ..< 3).map { ($0, DeinitializeCounter()) }
    )
    XCTAssertEqual(DeinitializeCounter.count, 3)

    dictionary[1] = DeinitializeCounter()
    XCTAssertEqual(
      DeinitializeCounter.count,
      3,
      "古い値が解放され、新しい値が1つ増えるので差し引き変化なし"
    )

    dictionary.removeAll()
    XCTAssertEqual(DeinitializeCounter.count, 0)
  }
}

extension RedBlackTreeDictionaryRemovalTests {
  /// 何も消さない削除や空での削除は、共有中のストレージをコピーしないこと（Swift.Dictionaryと同じ）。
  func test_noOpRemoval_keepsSharedStorage() {
    let dictionary = RedBlackTreeDictionary(
      uniqueKeysWithValues: (0 ..< 100).map { ($0, $0) }
    )
    var copy = dictionary
    _ = copy.removeValue(forKey: -1)
    XCTAssertTrue(dictionary.isTriviallyIdentical(to: copy))

    let empty = RedBlackTreeDictionary<Int, Int>()
    var emptyCopy = empty
    _ = emptyCopy.removeValue(forKey: 0)
    XCTAssertTrue(empty.isTriviallyIdentical(to: emptyCopy))
  }

  /// 空でない共有中の木から空のIndex範囲（`i ..< i`）を消しても、ストレージをコピーしないこと（RBT-081）。
  func test_eraseEmptyIndexRange_keepsSharedStorage() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    var shared = original
    let i = shared.index(after: shared.startIndex)

    shared.erase(i ..< i)

    XCTAssertEqual(shared.map(\.value), ["a", "b", "c"])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "空のIndex範囲のeraseで木がコピーされた"
    )
  }

  /// 共有中の空でない木に、何も消さない述語で`erase(where:)`しても、木をコピーしないこと。述語は各要素に1回ずつ順に呼ばれること（RBT-081/RBT-088）。
  func test_eraseWhere_nothingMatches_keepsSharedStorage() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    var shared = original
    var visited: [Int] = []

    shared.erase {
      visited.append($0.key);
      return false
    }

    XCTAssertEqual(visited, [1, 2, 3])
    XCTAssertEqual(shared.map(\.key), [1, 2, 3])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "何も消さないerase(where:)で木がコピーされた"
    )
  }

  /// 共有中の木で`erase(where:)`が要素を消すときも、述語は各要素に1回ずつ順に呼ばれ、共有元は変わらないこと（RBT-088）。
  func test_eraseWhere_someMatch_callsPredicateOncePerElement() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d",
    ]
    var shared = original
    var visited: [Int] = []

    shared.erase {
      visited.append($0.key);
      return $0.key % 2 == 0
    }

    XCTAssertEqual(visited, [1, 2, 3, 4])
    XCTAssertEqual(shared.map(\.key), [1, 3])
    XCTAssertEqual(original.map(\.key), [1, 2, 3, 4])
  }

  /// 共有中の空でない木で、範囲内に何も一致しない述語の`erase(_:where:)`（両端指定のIndexRangeExpression）をしても、木をコピーしないこと。述語は範囲内の各要素に1回ずつ順に呼ばれること（RBT-081）。
  func test_eraseBoundedIndexRangeExpressionWhere_nothingMatches_keepsSharedStorage() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d", 5: "e",
    ]
    var shared = original
    let lo = shared.index(after: shared.startIndex)
    let hi = shared.index(lo, offsetBy: 3)
    var visited: [Int] = []

    shared.erase(lo ..< hi) {
      visited.append($0.key);
      return false
    }

    XCTAssertEqual(visited, [2, 3, 4])
    XCTAssertEqual(shared.map(\.key), [1, 2, 3, 4, 5])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "何も消さないerase(_:where:)で木がコピーされた"
    )
  }

  /// 共有中の空でない木で、範囲内に何も一致しない述語の`erase(_:where:)`（IndexRangeExpression）をしても、木をコピーしないこと。述語は範囲内の各要素に1回ずつ順に呼ばれること（RBT-081）。
  func test_eraseIndexRangeExpressionWhere_nothingMatches_keepsSharedStorage() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d", 5: "e",
    ]
    var shared = original
    let lo = shared.index(after: shared.startIndex)
    var visited: [Int] = []

    shared.erase(lo...) {
      visited.append($0.key);
      return false
    }

    XCTAssertEqual(visited, [2, 3, 4, 5])
    XCTAssertEqual(shared.map(\.key), [1, 2, 3, 4, 5])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "何も消さないerase(_:where:)で木がコピーされた"
    )
  }

  /// `erase(where:)`が最初の一致より前で投げても、エラーをそのまま呼出元へ投げ、投げた後は述語を呼ばないこと。
  /// 共有していた元の辞書のkey/valueは変わらないこと。変更側の途中状態は、元の要素だけをキー順に持つことだけを確かめる（RBT-094）。
  func test_eraseWhere_throwsBeforeFirstMatch_keepsSharedOriginal() {
    struct StopError: Error, Equatable {}
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d",
    ]
    var dictionary = original
    var visited: [Int] = []

    XCTAssertThrowsError(
      try dictionary.erase { element in
        visited.append(element.key)
        if element.key == 2 { throw StopError() }
        return false
      }
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(visited, [1, 2])
    XCTAssertEqual(original.map(\.key), [1, 2, 3, 4])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
    XCTAssertEqual(dictionary.map(\.key), dictionary.map(\.key).sorted())
    XCTAssertTrue(dictionary.allSatisfy { original[$0.key] == $0.value })
  }

  /// 共有中の木で`erase(where:)`の述語がすべての要素に一致するとき、述語は各要素に1回ずつ順に呼ばれ、
  /// 辞書は空になり、共有元は変わらないこと（RBT-094）。
  func test_eraseWhere_allMatch_emptiesDictionaryAndKeepsSharedOriginal() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d",
    ]
    var dictionary = original
    var visited: [Int] = []

    dictionary.erase {
      visited.append($0.key);
      return true
    }

    XCTAssertEqual(visited, [1, 2, 3, 4])
    XCTAssertTrue(dictionary.isEmpty)
    XCTAssertEqual(dictionary.startIndex, dictionary.endIndex)
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
  }

  /// `erase(_:where:)`（両端指定のIndexRangeExpression）は述語のエラーをそのまま呼出元へ投げ、投げた後は述語を呼ばず、範囲外のkey/valueに触れないこと。
  /// 共有していた元の辞書は変わらないこと。変更側の途中状態は契約がないため、範囲外のエントリが残り、元のエントリだけをkey順に持つことだけを確かめる（RBT-094）。
  func test_eraseBoundedIndexRangeExpressionWhere_rethrowsPredicateErrorAndKeepsSharedOriginal()
  {
    struct StopError: Error, Equatable {}
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d", 5: "e", 6: "f",
    ]
    var dictionary = original
    let lo = dictionary.index(after: dictionary.startIndex)
    let hi = dictionary.index(dictionary.startIndex, offsetBy: 5)
    var visited: [Int] = []

    XCTAssertThrowsError(
      try dictionary.erase(lo ..< hi) { element in
        visited.append(element.key)
        if element.key == 4 { throw StopError() }
        return element.key == 2
      }
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(visited, [2, 3, 4])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "e", "f"])
    XCTAssertEqual(dictionary[1], "a")
    XCTAssertEqual(dictionary[6], "f")
    XCTAssertEqual(dictionary.map(\.key), dictionary.map(\.key).sorted())
    XCTAssertTrue(dictionary.allSatisfy { original[$0.key] == $0.value })
  }

  /// 共有中の木で`erase(_:where:)`（両端指定のIndexRangeExpression）の述語が範囲内のすべての要素に一致するとき、範囲だけが消え、共有元は変わらないこと（RBT-094）。
  func test_eraseBoundedIndexRangeExpressionWhere_allMatch_removesOnlyTheRange() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d", 5: "e",
    ]
    var dictionary = original
    let lo = dictionary.index(after: dictionary.startIndex)
    let hi = dictionary.index(lo, offsetBy: 3)
    var visited: [Int] = []

    dictionary.erase(lo ..< hi) {
      visited.append($0.key);
      return true
    }

    XCTAssertEqual(visited, [2, 3, 4])
    XCTAssertEqual(dictionary.map(\.key), [1, 5])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "e"])
  }

  /// `erase(_:where:)`（IndexRangeExpression）は述語のエラーをそのまま呼出元へ投げ、投げた後は述語を呼ばず、範囲外のkey/valueに触れないこと。
  /// 共有していた元の辞書は変わらないこと。変更側の途中状態は契約がないため、範囲外のエントリが残り、元のエントリだけをkey順に持つことだけを確かめる（RBT-094）。
  func
    test_eraseIndexRangeExpressionWhere_rethrowsPredicateErrorAndKeepsSharedOriginal()
  {
    struct StopError: Error, Equatable {}
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d", 5: "e",
    ]
    var dictionary = original
    let lo = dictionary.index(after: dictionary.startIndex)
    var visited: [Int] = []

    XCTAssertThrowsError(
      try dictionary.erase(lo...) { element in
        visited.append(element.key)
        if element.key == 4 { throw StopError() }
        return element.key == 2
      }
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(visited, [2, 3, 4])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "e"])
    XCTAssertEqual(dictionary[1], "a")
    XCTAssertEqual(dictionary.map(\.key), dictionary.map(\.key).sorted())
    XCTAssertTrue(dictionary.allSatisfy { original[$0.key] == $0.value })
  }

  /// 共有中の木で`erase(_:where:)`（IndexRangeExpression）の述語が範囲内のすべての要素に一致するとき、範囲だけが消え、共有元は変わらないこと（RBT-094）。
  func test_eraseIndexRangeExpressionWhere_allMatch_removesOnlyTheRange() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d", 5: "e",
    ]
    var dictionary = original
    let lo = dictionary.index(after: dictionary.startIndex)
    var visited: [Int] = []

    dictionary.erase(lo...) {
      visited.append($0.key);
      return true
    }

    XCTAssertEqual(visited, [2, 3, 4, 5])
    XCTAssertEqual(dictionary.map(\.key), [1])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "e"])
  }

  #if _TREE_COPY_COUNTER
  /// 共有中の空でない木に`removeAll(keepingCapacity: true)`しても、木を全コピーせず、容量を保って空になり、共有元は変わらないこと（RBT-081 B2）。
  func test_removeAllKeepingCapacity_fromSharedTree_doesNotCopy() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c", 4: "d", 5: "e",
    ]
    var shared = original

    shared.removeAll(keepingCapacity: true)

    XCTAssertTrue(shared.isEmpty)
    XCTAssertGreaterThanOrEqual(shared.capacity, original.count)
    XCTAssertEqual(original.map(\.key), [1, 2, 3, 4, 5])
    XCTAssertEqual(
      shared._copyCount,
      0,
      "removeAll(keepingCapacity: true)で木が全コピーされた"
    )
  }
  #endif

  /// 容量の確認に使う木の形。予約した木・挿入で育った木・削除で疎になった木を、呼ぶたびに新しく作る。
  private func removeAllKeepingCapacityShapes() -> [(
    String, () -> RedBlackTreeDictionary<Int, Int>
  )] {
    [
      (
        "reserved",
        {
          var dictionary = RedBlackTreeDictionary<Int, Int>(
            minimumCapacity: 100
          )
          for i in 0 ..< 5 { dictionary[i] = i }
          return dictionary
        }
      ),
      (
        "grown",
        {
          var dictionary = RedBlackTreeDictionary<Int, Int>()
          for i in 0 ..< 1000 { dictionary[i] = i }
          return dictionary
        }
      ),
      (
        "sparse",
        {
          var dictionary = RedBlackTreeDictionary(
            uniqueKeysWithValues: (0 ..< 1000).map { ($0, $0) }
          )
          dictionary.erase { $0.key % 10 != 0 }
          return dictionary
        }
      ),
    ]
  }

  /// 共有中の木に`removeAll(keepingCapacity: true)`すると、空になり、容量は変更前を下回らないこと。
  /// 共有元の中身と容量は変わらないこと（RBT-095/RBT-096）。
  func test_removeAllKeepingCapacity_onSharedTree_keepsCapacityAndOriginal() {
    for (name, make) in removeAllKeepingCapacityShapes() {
      let original = make()
      let contents = original.map { [$0.key, $0.value] }
      let capacity = original.capacity
      var shared = original
      #if DEBUG
      XCTAssertFalse(shared._isUnique, "前提: \(name)は共有中")
      #endif

      shared.removeAll(keepingCapacity: true)

      XCTAssertTrue(shared.isEmpty, name)
      XCTAssertGreaterThanOrEqual(shared.capacity, capacity, name)
      XCTAssertEqual(original.map { [$0.key, $0.value] }, contents, name)
      XCTAssertEqual(original.capacity, capacity, name)
    }
  }

  /// 他に参照のない木に`removeAll(keepingCapacity: true)`すると、空になり、容量は変更前と同じであること。
  /// 一意性は、作った値をそのまま変数に受ける構成で担保する（RBT-095/RBT-096）。
  func test_removeAllKeepingCapacity_onUniqueTree_keepsCapacity() {
    for (name, make) in removeAllKeepingCapacityShapes() {
      var unique = make()
      #if DEBUG
      XCTAssertTrue(unique._isUnique, "前提: \(name)は一意")
      #endif
      let capacity = unique.capacity

      unique.removeAll(keepingCapacity: true)

      XCTAssertTrue(unique.isEmpty, name)
      XCTAssertEqual(unique.capacity, capacity, name)
    }
  }
}

extension RedBlackTreeDictionaryRemovalTests {
  func test_removeFirstCount_removesPrefixIncludingZeroAndAll() {
    for count in [0, 1, 2, 4] {
      var tree = RedBlackTreeDictionary<Int, String>(uniqueKeysWithValues: [(4, "d"), (1, "a"), (3, "c"), (2, "b")])
      tree.removeFirst(count)
      XCTAssertEqual(tree.map(\.key), Array((1...4).dropFirst(count)))
      XCTAssertEqual(tree.map(\.value), Array(["a", "b", "c", "d"].dropFirst(count)))
      XCTAssertEqual(tree.count, 4 - count)
      tree.removeFirst(0)
      XCTAssertEqual(tree.count, 4 - count)
    }
  }

  func test_removeLastCount_removesSuffixIncludingZeroAndAll() {
    for count in [0, 1, 2, 4] {
      var tree = RedBlackTreeDictionary<Int, String>(uniqueKeysWithValues: [(4, "d"), (1, "a"), (3, "c"), (2, "b")])
      tree.removeLast(count)
      XCTAssertEqual(tree.map(\.key), Array((1...4).dropLast(count)))
      XCTAssertEqual(tree.map(\.value), Array(["a", "b", "c", "d"].dropLast(count)))
      XCTAssertEqual(tree.count, 4 - count)
      tree.removeLast(0)
      XCTAssertEqual(tree.count, 4 - count)
    }
  }
}

extension RedBlackTreeDictionaryRemovalTests {

  /// removeSubrange() が両端指定・片側指定の範囲式と全範囲で、その範囲の組だけを削除すること。
  func test_removeSubrange_indexRangeExpressionAndUnbounded() {
    var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c", 4: "d", 5: "e"]
    let start = dict.index(after: dict.startIndex)
    dict.removeSubrange(start ..< dict.index(start, offsetBy: 2))
    XCTAssertEqual(dict.map(\.key), [1, 4, 5])
    XCTAssertEqual(dict.map(\.value), ["a", "d", "e"])
    dict.removeSubrange(dict.lowerBound(5)...)
    XCTAssertEqual(dict.map(\.key), [1, 4])
    dict.removeSubrange(...)
    XCTAssertTrue(dict.isEmpty)
  }
}

extension RedBlackTreeDictionaryRemovalTests {

  /// removeAll(where:)は条件を満たす組だけを削除し、述語のエラーはそのまま投げ、
  /// 共有していた元の辞書は変えないこと。
  func test_removeAllWhere_removesMatchesAndRethrows() {
    var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c", 4: "d"]
    dict.removeAll { $0.value == "b" || $0.key == 4 }
    XCTAssertEqual(dict.map(\.key), [1, 3])
    XCTAssertEqual(dict.map(\.value), ["a", "c"])

    struct StopError: Error, Equatable {}
    let original = dict
    XCTAssertThrowsError(try dict.removeAll { _ in throw StopError() }) { error in
      XCTAssertEqual(error as? StopError, StopError())
    }
    XCTAssertEqual(original.map(\.key), [1, 3])
  }
}


extension RedBlackTreeDictionaryRemovalTests {

  /// 具体的なIndexRangeのremoveSubrangeは、保存した両端の間を削除し、共有元を保つこと。
  func test_removeSubrange_concreteIndexRange_keepsOutsideAndSharedOriginal() {
    var tree: RedBlackTreeDictionary<Int, String> = [(0, "a"), (2, "b"), (8, "h"), (10, "j")]
    let range: RedBlackTreeDictionary<Int, String>.IndexRange = tree.equalRange(2)
    tree.insert((4, "d"))
    tree.insert((6, "f"))
    let original = tree

    tree.removeSubrange(range)

    XCTAssertEqual(tree.map(\.key), [0, 8, 10])
    XCTAssertEqual(tree.map(\.value), ["a", "h", "j"])
    XCTAssertEqual(original.map(\.key), [0, 2, 4, 6, 8, 10])
    XCTAssertEqual(original.map(\.value), ["a", "b", "d", "f", "h", "j"])
  }

  /// 具体的なIndexRangeの述語付き削除は、範囲内を順に評価し、一致する要素だけを消すこと。
  func test_eraseConcreteIndexRangeWhere_removesMatchesAndKeepsSharedOriginal() {
    var tree: RedBlackTreeDictionary<Int, String> = [(0, "a"), (2, "b"), (8, "h"), (10, "j")]
    let range: RedBlackTreeDictionary<Int, String>.IndexRange = tree.equalRange(2)
    tree.insert((4, "d"))
    tree.insert((6, "f"))
    let original = tree
    var visited: [(Int, String)] = []

    tree.erase(range) {
      visited.append(($0.key, $0.value))
      return $0.key != 4
    }

    XCTAssertEqual(visited.map { $0.0 }, [2, 4, 6])
    XCTAssertEqual(visited.map { $0.1 }, ["b", "d", "f"])
    XCTAssertEqual(tree.map(\.key), [0, 4, 8, 10])
    XCTAssertEqual(tree.map(\.value), ["a", "d", "h", "j"])
    XCTAssertEqual(original.map(\.key), [0, 2, 4, 6, 8, 10])
    XCTAssertEqual(original.map(\.value), ["a", "b", "d", "f", "h", "j"])
  }
}

extension RedBlackTreeDictionaryRemovalTests {

  func test_dictionary_reinsertingKeysAfterRemoveAllKeepingCapacity() {
    var dictionary: RedBlackTreeDictionary = [1: 10, 2: 20, 3: 30]
    XCTAssertEqual(dictionary.removeValue(forKey: 2), 20)
    dictionary.removeAll(keepingCapacity: true)

    XCTAssertTrue(dictionary.isEmpty)
    XCTAssertNil(dictionary.updateValue(-30, forKey: 3))
    XCTAssertNil(dictionary.updateValue(-20, forKey: 2))
    XCTAssertNil(dictionary[1])
    XCTAssertEqual(dictionary.map(\.key), [2, 3])
    XCTAssertEqual(dictionary.map(\.value), [-20, -30])
  }
}
