import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapRemovalTests: RedBlackTreeTestCase {

  func test_popFirstAndPopLast_removeOneExtremeEntry() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c"), (3, "d")]

    XCTAssertEqual(map.popFirst()?.value, "a")
    XCTAssertEqual(map.popLast()?.value, "d")
    XCTAssertEqual(map.map(\.value), ["b", "c"])
  }

  /// 空のコンテナに対する削除操作で、バッファをコピーしないこと。
  func test_popFirstAndPopLast_onEmptyMultiMap_doNotTriggerCopyOnWrite() {
    var empty = RedBlackTreeMultiMap<Int, String>()
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(empty._copyCount, 0)
    #endif

    XCTAssertNil(empty.popFirst())
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(empty._copyCount, 0)
    #endif

    XCTAssertNil(empty.popLast())
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(empty._copyCount, 0)

    empty.removeAll(keepingCapacity: true)
    XCTAssertEqual(
      empty._copyCount,
      0,
      "空のMultiMapへのremoveAll(keepingCapacity: true)は退避コピーを発生させないはず"
    )

    var predicateCalled = false
    empty.erase(where: { _ in
      predicateCalled = true
      return true
    })
    XCTAssertFalse(predicateCalled, "空のMultiMapへのerase(where:)は述語を呼ばないはず")
    XCTAssertEqual(
      empty._copyCount,
      0,
      "空のMultiMapへのerase(where:)は退避コピーを発生させないはず"
    )
    #endif
  }

  func test_removeFirstAndRemoveLast_followKeyOrder() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c"), (3, "d")]

    XCTAssertEqual(map.removeFirst().value, "a")
    XCTAssertEqual(map.removeLast().value, "d")
    XCTAssertEqual(map.map(\.value), ["b", "c"])
  }

  func test_removeAt_removesOnlyTheSelectedDuplicate() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (1, "c"), (2, "d")]
    let middle = map.index(after: map.startIndex)

    let removed = map.remove(at: middle)

    XCTAssertEqual(removed.key, 1)
    XCTAssertEqual(removed.value, "b")
    XCTAssertEqual(map.map(\.value), ["a", "c", "d"])
  }

  func test_eraseUnique_removesOneEntryForKey() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c")]

    XCTAssertTrue(map.eraseUnique(1))
    XCTAssertEqual(map.count(forKey: 1), 1)
    XCTAssertFalse(map.eraseUnique(3))
  }

  func test_eraseMulti_removesEveryEntryForKey() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c")]

    XCTAssertEqual(map.eraseMulti(1), 2)
    XCTAssertEqual(map.map(\.key), [2])
    XCTAssertEqual(map.eraseMulti(1), 0)
  }

  func test_eraseWhere_removesEveryMatchingEntry() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (1, "b"), (2, "c"), (3, "d")]

    map.erase { $0.key.isMultiple(of: 2) || $0.value == "b" }

    XCTAssertEqual(map.map(\.value), ["a", "d"])
  }

  /// erase(where:)は重複keyの値を区別した入力でも述語のエラーをそのまま投げ、投げた後は述語を呼ばないこと。
  /// 共有していた元のmultimapのkey/valueは変わらないこと。変更側の途中状態は、元のエントリだけを
  /// key順に持つことだけを確かめる（RBT-045 MM2）
  func test_eraseWhere_rethrowsPredicateErrorAndKeepsSharedOriginal() {
    struct StopError: Error, Equatable {}
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (1, "b"), (1, "c"), (2, "d"),
    ]
    var map = original
    var visited: [String] = []

    XCTAssertThrowsError(
      try map.erase { element in
        visited.append(element.value)
        if element.value == "c" { throw StopError() }
        return element.value == "b"
      }
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(visited, ["a", "b", "c"])
    XCTAssertEqual(original.map(\.key), [1, 1, 1, 2])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
    XCTAssertEqual(map.map(\.key), map.map(\.key).sorted())
    XCTAssertTrue(
      map.allSatisfy { element in
        original.contains { $0.key == element.key && $0.value == element.value }
      }
    )
  }

  /// 同じ参照Valueを複数のエントリに格納し共有コピーを残したとき、一部の削除・置換の後も残るエントリ・
  /// 共有コピー・取り出した旧値が参照を保持し、最後の保持を解いたときに解放されること（RBT-045 MM3）
  func test_sameReferenceValueInManyEntriesIsReleasedAfterTheLastOwner() {
    final class Box {
      let id: Int;
      init(_ id: Int) { self.id = id }
    }
    weak var weakShared: Box?
    var map: RedBlackTreeMultiMap<Int, Box>
    do {
      let shared = Box(1)
      weakShared = shared
      map = [(1, shared), (1, shared), (2, shared), (3, Box(3))]
    }
    var copy = map

    // 一部のエントリの削除と置換。旧値は戻り値として取り出す
    do {
      let removed = map.remove(at: map.startIndex)
      XCTAssertTrue(removed.value === weakShared)
    }
    var replaced: Box? = map.updateValue(Box(10), at: map.startIndex)
    XCTAssertTrue(replaced === weakShared)
    XCTAssertEqual(map.map(\.key), [1, 2, 3])
    XCTAssertEqual(map.map(\.value.id), [10, 1, 3])
    XCTAssertNotNil(weakShared, "残るエントリが参照を保持すること")

    // 変更側から残りのエントリも消す。共有コピーと取り出した旧値が保持する
    XCTAssertEqual(map.eraseMulti(2), 1)
    XCTAssertNotNil(weakShared)
    XCTAssertEqual(copy.map(\.key), [1, 1, 2, 3])
    XCTAssertTrue(
      copy.prefix(3).allSatisfy { $0.value === weakShared },
      "共有コピーは元の参照を保つこと"
    )

    copy.removeAll()
    XCTAssertNotNil(weakShared, "取り出した旧値を保持している間は生存すること")
    replaced = nil
    XCTAssertNil(weakShared, "最後の保持を解いたときに解放されること")
  }

  func test_removeAll_clearsEntriesAndHonorsCapacityChoice() {
    var keepingCapacity = RedBlackTreeMultiMap(
      keysWithValues: (0 ..< 10).map { ($0, $0) }
    )
    let originalCapacity = keepingCapacity.capacity

    keepingCapacity.removeAll(keepingCapacity: true)
    XCTAssertTrue(keepingCapacity.isEmpty)
    XCTAssertEqual(keepingCapacity.capacity, originalCapacity)

    var releasingCapacity = RedBlackTreeMultiMap(
      keysWithValues: (0 ..< 10).map { ($0, $0) }
    )
    releasingCapacity.removeAll()
    XCTAssertTrue(releasingCapacity.isEmpty)
  }

  /// popFirst/popLast/eraseMulti/removeAllが、保持していた参照型の値(重複キーを含む)を
  /// 正しく解放すること(二重解放やリークがないこと)
  func test_variousRemovalMethods_releaseRetainedReferenceValuesExactlyOnce() {
    final class DeinitializeCounter {
      nonisolated(unsafe) static var count = 0
      init() { Self.count += 1 }
      deinit { Self.count -= 1 }
    }

    var map = RedBlackTreeMultiMap<Int, DeinitializeCounter>(
      keysWithValues: [1, 1, 2, 3, 3].map { ($0, DeinitializeCounter()) }
    )
    XCTAssertEqual(DeinitializeCounter.count, 5)

    _ = map.popFirst()
    XCTAssertEqual(DeinitializeCounter.count, 4)

    _ = map.popLast()
    XCTAssertEqual(DeinitializeCounter.count, 3)

    let erasedCount = map.eraseMulti(3)
    XCTAssertEqual(erasedCount, 1)
    XCTAssertEqual(
      DeinitializeCounter.count,
      2,
      "キー検索に値の一時生成は不要なので、削除された分だけ減ること"
    )

    map.removeAll()
    XCTAssertEqual(DeinitializeCounter.count, 0)
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapEraseIndexTests: RedBlackTreeTestCase {

  /// 共有状態で削除しても元を保ち、削除位置の次のIndexを返すこと（RBT-056）。
  func test_eraseIndex_preservesSharedOriginalAndReturnsSuccessor() {
    let expected = ["a", "b", "c", "d"]
    for offset in expected.indices {
      let original = RedBlackTreeMultiMap<Int, String>(keysWithValues: [
        (1, "a"), (2, "b"), (2, "c"), (3, "d"),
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

  /// `erase(_:)`はIndexの位置の組を取り除き、その次の位置を返すこと。
  func testEraseIndexReturnsFollowingIndex() {
    var m = RedBlackTreeMultiMap<Int, String>(keysWithValues: [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"),
    ])
    let next = m.erase(m.index(after: m.startIndex))
    XCTAssertEqual(m[next].value, "c")
    XCTAssertEqual(m.map(\.value), ["a", "c", "d"])
    let last = m.erase(m.index(before: m.endIndex))
    XCTAssertEqual(last, m.endIndex)
  }
}

extension RedBlackTreeMultiMapRemovalTests {
  /// 何も消さない削除や空での削除は、共有中のストレージをコピーしないこと。
  func test_noOpRemoval_keepsSharedStorage() {
    let multiMap = RedBlackTreeMultiMap(
      keysWithValues: (0 ..< 100).map { ($0, $0) }
    )
    var copy = multiMap
    _ = copy.eraseUnique(-1)
    _ = copy.eraseMulti(-1)
    XCTAssertTrue(multiMap.isTriviallyIdentical(to: copy))

    let empty = RedBlackTreeMultiMap<Int, Int>()
    var emptyCopy = empty
    _ = emptyCopy.eraseUnique(0)
    _ = emptyCopy.eraseMulti(0)
    XCTAssertTrue(empty.isTriviallyIdentical(to: emptyCopy))
  }

  /// 空でない共有中の木から空のIndex範囲（`i ..< i`）を消しても、ストレージをコピーしないこと（RBT-081）。
  func test_eraseEmptyIndexRange_keepsSharedStorage() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"),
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
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"),
    ]
    var shared = original
    var visited: [(Int, String)] = []

    shared.erase {
      visited.append(($0.key, $0.value))
      return false
    }

    XCTAssertEqual(visited.map { $0.0 }, [1, 2, 2])
    XCTAssertEqual(visited.map { $0.1 }, ["a", "b", "c"])
    XCTAssertEqual(shared.map(\.key), [1, 2, 2])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "何も消さないerase(where:)で木がコピーされた"
    )
  }

  /// 共有中の木で`erase(where:)`が要素を消すときも、述語は各要素に1回ずつ順に呼ばれ、共有元は変わらないこと（RBT-088）。
  func test_eraseWhere_someMatch_callsPredicateOncePerElement() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"),
    ]
    var shared = original
    var visited: [(Int, String)] = []

    shared.erase {
      visited.append(($0.key, $0.value))
      return $0.key % 2 == 0
    }

    XCTAssertEqual(visited.map { $0.0 }, [1, 2, 2, 3])
    XCTAssertEqual(visited.map { $0.1 }, ["a", "b", "c", "d"])
    XCTAssertEqual(shared.map(\.key), [1, 3])
    XCTAssertEqual(original.map(\.key), [1, 2, 2, 3])
  }

  /// 共有中の空でない木で、範囲内に何も一致しない述語の`erase(_:where:)`（両端指定のIndexRangeExpression）をしても、木をコピーしないこと。述語は範囲内の各要素に1回ずつ順に呼ばれること（RBT-081）。
  func test_eraseBoundedIndexRangeExpressionWhere_nothingMatches_keepsSharedStorage() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"), (4, "e"),
    ]
    var shared = original
    let lo = shared.index(after: shared.startIndex)
    let hi = shared.index(lo, offsetBy: 3)
    var visited: [(Int, String)] = []

    shared.erase(lo ..< hi) {
      visited.append(($0.key, $0.value))
      return false
    }

    XCTAssertEqual(visited.map { $0.0 }, [2, 2, 3])
    XCTAssertEqual(visited.map { $0.1 }, ["b", "c", "d"])
    XCTAssertEqual(shared.map(\.key), [1, 2, 2, 3, 4])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "何も消さないerase(_:where:)で木がコピーされた"
    )
  }

  /// 共有中の空でない木で、範囲内に何も一致しない述語の`erase(_:where:)`（IndexRangeExpression）をしても、木をコピーしないこと。述語は範囲内の各要素に1回ずつ順に呼ばれること（RBT-081）。
  func test_eraseIndexRangeExpressionWhere_nothingMatches_keepsSharedStorage() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"), (4, "e"),
    ]
    var shared = original
    let lo = shared.index(after: shared.startIndex)
    var visited: [(Int, String)] = []

    shared.erase(lo...) {
      visited.append(($0.key, $0.value))
      return false
    }

    XCTAssertEqual(visited.map { $0.0 }, [2, 2, 3, 4])
    XCTAssertEqual(visited.map { $0.1 }, ["b", "c", "d", "e"])
    XCTAssertEqual(shared.map(\.key), [1, 2, 2, 3, 4])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "何も消さないerase(_:where:)で木がコピーされた"
    )
  }

  /// `erase(where:)`が最初の一致より前で投げても、エラーをそのまま呼出元へ投げ、投げた後は述語を呼ばないこと。
  /// 共有していた元のmultimapのkey/valueは変わらないこと。変更側の途中状態は、元の要素だけをキー順に持つことだけを確かめる（RBT-094）。
  func test_eraseWhere_throwsBeforeFirstMatch_keepsSharedOriginal() {
    struct StopError: Error, Equatable {}
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"),
    ]
    var map = original
    var visited: [String] = []

    XCTAssertThrowsError(
      try map.erase { element in
        visited.append(element.value)
        if element.value == "b" { throw StopError() }
        return false
      }
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(visited, ["a", "b"])
    XCTAssertEqual(original.map(\.key), [1, 2, 2, 3])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
    XCTAssertEqual(map.map(\.key), map.map(\.key).sorted())
    XCTAssertTrue(
      map.allSatisfy { element in
        original.contains { $0.key == element.key && $0.value == element.value }
      }
    )
  }

  /// 共有中の木で`erase(where:)`の述語がすべての要素に一致するとき、述語は各要素に1回ずつ順に呼ばれ、
  /// multimapは空になり、共有元は変わらないこと（RBT-094）。
  func test_eraseWhere_allMatch_emptiesMultiMapAndKeepsSharedOriginal() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"),
    ]
    var map = original
    var visited: [String] = []

    map.erase {
      visited.append($0.value);
      return true
    }

    XCTAssertEqual(visited, ["a", "b", "c", "d"])
    XCTAssertTrue(map.isEmpty)
    XCTAssertEqual(map.startIndex, map.endIndex)
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
  }

  /// `erase(_:where:)`（両端指定のIndexRangeExpression）は述語のエラーをそのまま呼出元へ投げ、投げた後は述語を呼ばず、範囲外のkey/valueに触れないこと。
  /// 共有していた元のmultimapは変わらないこと。変更側の途中状態は契約がないため、範囲外のエントリが残り、元のエントリだけをkey順に持つことだけを確かめる（RBT-094）。
  func test_eraseBoundedIndexRangeExpressionWhere_rethrowsPredicateErrorAndKeepsSharedOriginal()
  {
    struct StopError: Error, Equatable {}
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"), (4, "e"), (5, "f"),
    ]
    var map = original
    let lo = map.index(after: map.startIndex)
    let hi = map.index(map.startIndex, offsetBy: 5)
    var visited: [String] = []

    XCTAssertThrowsError(
      try map.erase(lo ..< hi) { element in
        visited.append(element.value)
        if element.value == "d" { throw StopError() }
        return element.value == "b"
      }
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(visited, ["b", "c", "d"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "e", "f"])
    XCTAssertTrue(map.contains { $0.key == 1 })
    XCTAssertTrue(map.contains { $0.key == 5 })
    XCTAssertEqual(map.map(\.key), map.map(\.key).sorted())
    XCTAssertTrue(
      map.allSatisfy { element in
        original.contains { $0.key == element.key && $0.value == element.value }
      }
    )
  }

  /// 共有中の木で`erase(_:where:)`（両端指定のIndexRangeExpression）の述語が範囲内のすべての要素に一致するとき、範囲だけが消え、共有元は変わらないこと（RBT-094）。
  func test_eraseBoundedIndexRangeExpressionWhere_allMatch_removesOnlyTheRange() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"), (4, "e"),
    ]
    var map = original
    let lo = map.index(after: map.startIndex)
    let hi = map.index(lo, offsetBy: 3)
    var visited: [String] = []

    map.erase(lo ..< hi) {
      visited.append($0.value);
      return true
    }

    XCTAssertEqual(visited, ["b", "c", "d"])
    XCTAssertEqual(map.map(\.key), [1, 4])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "e"])
  }

  /// `erase(_:where:)`（IndexRangeExpression）は述語のエラーをそのまま呼出元へ投げ、投げた後は述語を呼ばず、範囲外のkey/valueに触れないこと。
  /// 共有していた元のmultimapは変わらないこと。変更側の途中状態は契約がないため、範囲外のエントリが残り、元のエントリだけをkey順に持つことだけを確かめる（RBT-094）。
  func
    test_eraseIndexRangeExpressionWhere_rethrowsPredicateErrorAndKeepsSharedOriginal()
  {
    struct StopError: Error, Equatable {}
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"), (4, "e"),
    ]
    var map = original
    let lo = map.index(after: map.startIndex)
    var visited: [String] = []

    XCTAssertThrowsError(
      try map.erase(lo...) { element in
        visited.append(element.value)
        if element.value == "d" { throw StopError() }
        return element.value == "b"
      }
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(visited, ["b", "c", "d"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "e"])
    XCTAssertTrue(map.contains { $0.key == 1 })
    XCTAssertEqual(map.map(\.key), map.map(\.key).sorted())
    XCTAssertTrue(
      map.allSatisfy { element in
        original.contains { $0.key == element.key && $0.value == element.value }
      }
    )
  }

  /// 共有中の木で`erase(_:where:)`（IndexRangeExpression）の述語が範囲内のすべての要素に一致するとき、範囲だけが消え、共有元は変わらないこと（RBT-094）。
  func test_eraseIndexRangeExpressionWhere_allMatch_removesOnlyTheRange() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"), (4, "e"),
    ]
    var map = original
    let lo = map.index(after: map.startIndex)
    var visited: [String] = []

    map.erase(lo...) {
      visited.append($0.value);
      return true
    }

    XCTAssertEqual(visited, ["b", "c", "d", "e"])
    XCTAssertEqual(map.map(\.key), [1])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "e"])
  }

  #if _TREE_COPY_COUNTER
  /// 共有中の空でない木に`removeAll(keepingCapacity: true)`しても、木を全コピーせず、容量を保って空になり、共有元は変わらないこと（RBT-081 B2）。
  func test_removeAllKeepingCapacity_fromSharedTree_doesNotCopy() {
    let original: RedBlackTreeMultiMap<Int, String> = [
      (1, "a"), (2, "b"), (2, "c"), (3, "d"), (4, "e"),
    ]
    var shared = original

    shared.removeAll(keepingCapacity: true)

    XCTAssertTrue(shared.isEmpty)
    XCTAssertGreaterThanOrEqual(shared.capacity, original.count)
    XCTAssertEqual(original.map(\.key), [1, 2, 2, 3, 4])
    XCTAssertEqual(
      shared._copyCount,
      0,
      "removeAll(keepingCapacity: true)で木が全コピーされた"
    )
  }
  #endif

  /// 容量の確認に使う木の形。予約した木・挿入で育った木・削除で疎になった木を、呼ぶたびに新しく作る。
  private func removeAllKeepingCapacityShapes() -> [(
    String, () -> RedBlackTreeMultiMap<Int, Int>
  )] {
    [
      (
        "reserved",
        {
          var multiMap = RedBlackTreeMultiMap<Int, Int>(minimumCapacity: 100)
          for i in 0 ..< 5 { multiMap.insert(key: i, value: i) }
          return multiMap
        }
      ),
      (
        "grown",
        {
          var multiMap = RedBlackTreeMultiMap<Int, Int>()
          for i in 0 ..< 1000 { multiMap.insert(key: i / 2, value: i) }
          return multiMap
        }
      ),
      (
        "sparse",
        {
          var multiMap = RedBlackTreeMultiMap(
            keysWithValues: (0 ..< 1000).map { ($0, $0) }
          )
          multiMap.erase { $0.key % 10 != 0 }
          return multiMap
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

extension RedBlackTreeMultiMapRemovalTests {

  /// `removeFirst(_:)` counts entries, not keys, and may split the entries of one key.
  func test_removeFirstCount_removesPrefixIncludingZeroSplitGroupAndAll() {
    let entries = [(1, "a"), (2, "b"), (2, "c"), (2, "d"), (3, "e")]
    for count in [0, 1, 2, 5] {
      var map = RedBlackTreeMultiMap(keysWithValues: entries)
      map.removeFirst(count)
      XCTAssertEqual(map.map(\.key), entries.dropFirst(count).map(\.0))
      XCTAssertEqual(map.map(\.value), entries.dropFirst(count).map(\.1))
      map.removeFirst(0)
      XCTAssertEqual(map.count, entries.count - count)
    }
  }

  /// `removeLast(_:)` counts entries, not keys, and may split the entries of one key.
  func test_removeLastCount_removesSuffixIncludingZeroSplitGroupAndAll() {
    let entries = [(1, "a"), (2, "b"), (2, "c"), (2, "d"), (3, "e")]
    for count in [0, 1, 2, 5] {
      var map = RedBlackTreeMultiMap(keysWithValues: entries)
      map.removeLast(count)
      XCTAssertEqual(map.map(\.key), entries.dropLast(count).map(\.0))
      XCTAssertEqual(map.map(\.value), entries.dropLast(count).map(\.1))
      map.removeLast(0)
      XCTAssertEqual(map.count, entries.count - count)
    }
  }
}

extension RedBlackTreeMultiMapRemovalTests {

  /// removeSubrange() が両端指定・片側指定の範囲式と全範囲で、その範囲の組だけを削除すること。
  /// 同値キーの群の途中で切る範囲では、範囲外の同値キーの組が残ること。
  func test_removeSubrange_indexRangeExpressionAndUnbounded() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (2, "b"), (2, "c"), (2, "d"), (3, "e")]
    let start = map.index(after: map.startIndex)
    map.removeSubrange(start ..< map.index(start, offsetBy: 2))
    XCTAssertEqual(map.map(\.key), [1, 2, 3])
    XCTAssertEqual(map.map(\.value), ["a", "d", "e"])
    map.removeSubrange(map.lowerBound(3)...)
    XCTAssertEqual(map.map(\.key), [1, 2])
    map.removeSubrange(...)
    XCTAssertTrue(map.isEmpty)
  }
}

extension RedBlackTreeMultiMapRemovalTests {

  /// removeAll(where:)は条件を満たす組だけを削除し、同値キーの残りの組は保つこと。
  /// 述語のエラーはそのまま投げ、共有していた元のマップは変えないこと。
  func test_removeAllWhere_removesMatchesAndRethrows() {
    var map: RedBlackTreeMultiMap = [(1, "a"), (2, "b"), (2, "c"), (2, "d"), (3, "e")]
    map.removeAll { $0.value == "c" || $0.key == 3 }
    XCTAssertEqual(map.map(\.key), [1, 2, 2])
    XCTAssertEqual(map.map(\.value), ["a", "b", "d"])

    struct StopError: Error, Equatable {}
    let original = map
    XCTAssertThrowsError(try map.removeAll { _ in throw StopError() }) { error in
      XCTAssertEqual(error as? StopError, StopError())
    }
    XCTAssertEqual(original.map(\.value), ["a", "b", "d"])
  }
}


extension RedBlackTreeMultiMapRemovalTests {

  /// 具体的なIndexRangeのremoveSubrangeは、保存した両端の間を削除し、共有元を保つこと。
  func test_removeSubrange_concreteIndexRange_keepsOutsideAndSharedOriginal() {
    var tree: RedBlackTreeMultiMap<Int, String> = [(0, "a"), (2, "b"), (2, "c"), (8, "h"), (10, "j")]
    let range: RedBlackTreeMultiMap<Int, String>.IndexRange = tree.equalRange(2)
    tree.insert((4, "d"))
    tree.insert((6, "f"))
    let original = tree

    tree.removeSubrange(range)

    XCTAssertEqual(tree.map(\.key), [0, 8, 10])
    XCTAssertEqual(tree.map(\.value), ["a", "h", "j"])
    XCTAssertEqual(original.map(\.key), [0, 2, 2, 4, 6, 8, 10])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "f", "h", "j"])
  }

  /// 具体的なIndexRangeの述語付き削除は、範囲内を順に評価し、一致する要素だけを消すこと。
  func test_eraseConcreteIndexRangeWhere_removesMatchesAndKeepsSharedOriginal() {
    var tree: RedBlackTreeMultiMap<Int, String> = [(0, "a"), (2, "b"), (2, "c"), (8, "h"), (10, "j")]
    let range: RedBlackTreeMultiMap<Int, String>.IndexRange = tree.equalRange(2)
    tree.insert((4, "d"))
    tree.insert((6, "f"))
    let original = tree
    var visited: [(Int, String)] = []

    tree.erase(range) {
      visited.append(($0.key, $0.value))
      return $0.key != 4
    }

    XCTAssertEqual(visited.map { $0.0 }, [2, 2, 4, 6])
    XCTAssertEqual(visited.map { $0.1 }, ["b", "c", "d", "f"])
    XCTAssertEqual(tree.map(\.key), [0, 4, 8, 10])
    XCTAssertEqual(tree.map(\.value), ["a", "d", "h", "j"])
    XCTAssertEqual(original.map(\.key), [0, 2, 2, 4, 6, 8, 10])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d", "f", "h", "j"])
  }
}

extension RedBlackTreeMultiMapRemovalTests {

  func test_multiMap_removesExtremeOccurrencesWithinEquivalentGroups() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (2, "c"), (2, "d")]

    var popped = original
    XCTAssertEqual(popped.popFirst()?.value, "a")
    XCTAssertEqual(popped.popLast()?.value, "d")
    XCTAssertEqual(popped.map(\.value), ["b", "c"])

    var removed = original
    XCTAssertEqual(removed.removeFirst().value, "a")
    XCTAssertEqual(removed.removeLast().value, "d")
    XCTAssertEqual(removed.map(\.value), ["b", "c"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
  }

  func test_multiMap_singleClosedRangeRemovesOnlyTheMiddleOccurrence() {
    let original: RedBlackTreeMultiMap<Int, String> = [(2, "a"), (2, "b"), (2, "c")]
    let i = original.index(after: original.startIndex)
    var copy = original
    copy.removeSubrange(i...i)

    XCTAssertEqual(copy.map(\.value), ["a", "c"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c"])
  }

  func test_multiMap_closedRangePredicateFirstMatchesAtUpperBound() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c"), (1, "d")]
    let lower = original.index(after: original.startIndex)
    let upper = original.index(after: lower)
    var copy = original
    var visited: [String] = []

    copy.erase(lower...upper) {
      visited.append($0.value)
      return $0.value == "c"
    }

    XCTAssertEqual(visited, ["b", "c"])
    XCTAssertEqual(copy.map(\.value), ["a", "b", "d"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
  }

  func test_multiMap_partialRemovalIncludesUpperOccurrenceOnlyForClosedRange() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c"), (1, "d")]
    let upper = original.index(after: original.startIndex)
    let next = original.index(after: upper)

    var before = original
    before.removeSubrange(..<upper)
    XCTAssertEqual(before.map(\.value), ["b", "c", "d"])
    XCTAssertTrue(before.isElement(at: upper))
    XCTAssertTrue(before.isElement(at: next))

    var through = original
    through.removeSubrange(...upper)
    XCTAssertEqual(through.map(\.value), ["c", "d"])
    XCTAssertFalse(through.isElement(at: upper))
    XCTAssertTrue(through.isElement(at: next))
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
  }

  func test_multiMap_popOnlyPairFromEitherEndEmptiesCopy() {
    let original: RedBlackTreeMultiMap<Int, String> = [(7, "a")]
    var front = original
    let first = front.popFirst()
    XCTAssertEqual(first?.key, 7)
    XCTAssertEqual(first?.value, "a")
    XCTAssertTrue(front.isEmpty)
    XCTAssertNil(front.popFirst())

    var back = original
    let last = back.popLast()
    XCTAssertEqual(last?.key, 7)
    XCTAssertEqual(last?.value, "a")
    XCTAssertTrue(back.isEmpty)
    XCTAssertNil(back.popLast())
    XCTAssertEqual(original.map(\.key), [7])
    XCTAssertEqual(original.map(\.value), ["a"])
  }
}

extension RedBlackTreeMultiMapEraseIndexTests {

  func test_multiMap_eraseReturnsNextEquivalentOccurrenceInCopy() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c"), (1, "d")]
    let middle = original.index(after: original.startIndex)
    let successor = original.index(after: middle)
    var copy = original
    let next = copy.erase(middle...middle)

    XCTAssertEqual(copy.map(\.value), ["a", "c", "d"])
    XCTAssertEqual(next, copy.index(after: copy.startIndex))
    guard copy.isElement(at: next), copy.isElement(at: successor) else {
      return XCTFail("Expected both indices to identify the surviving element")
    }
    XCTAssertEqual(copy[next].value, "c")
    XCTAssertEqual(copy[successor].value, "c")
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
  }
}
