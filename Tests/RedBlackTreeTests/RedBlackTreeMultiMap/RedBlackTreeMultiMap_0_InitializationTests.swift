import RedBlackTreeCollections
import XCTest

// The numbered RedBlackTreeMultiMap tests are the canonical Test as Spec suite.
// Keep public, current behavior here; implementation and stress tests may remain elsewhere.
final class RedBlackTreeMultiMapInitializationTests: RedBlackTreeTestCase {

  // MARK: - 「空なものは空である」と「空でないものは空ではない」のトートロジー

  /// 共通テストデータ
  let elements: [(String, Int)] = [
    ("cherry", 4), ("apple", 1), ("banana", 2), ("apple", 3),
  ]

  /// 空初期化テスト
  func testEmptyInitialization() {
    // 事前条件: 空のマルチマップを初期化
    let multiMap = RedBlackTreeMultiMap<String, Int>()

    XCTAssertTrue(multiMap.isEmpty, "空であること")
    XCTAssertEqual(multiMap.count, 0, "要素数0であること")
  }

  /// 最小容量指定初期化が成功し、空であること
  func test_minimumCapacityInitialization() {
    // 事前条件: 最小容量10で初期化
    let multiMap = RedBlackTreeMultiMap<String, Int>(minimumCapacity: 10)

    // 事後条件: 空であること、容量が最低10以上
    XCTAssertTrue(multiMap.isEmpty, "空であること")
    XCTAssertEqual(multiMap.count, 0, "要素数0であること")
    XCTAssertGreaterThanOrEqual(multiMap.capacity, 10, "指定したサイズ以上であること")
  }

  /// シーケンス初期化テスト（配列使用）
  func testSequenceInitialization() {
    let multiMap = RedBlackTreeMultiMap<String, Int>(keysWithValues: elements)

    let expected = [("apple", 1), ("apple", 3), ("banana", 2), ("cherry", 4)]

    XCTAssertFalse(multiMap.isEmpty, "空ではないこと")
    XCTAssertEqual(multiMap.count, expected.count, "要素数が期待通りであること")
  }

  /// シーケンス初期化テスト（AnySequence使用）
  func testSequenceInitializationWithAnySequence() {
    let multiMap = RedBlackTreeMultiMap<String, Int>(
      keysWithValues: AnySequence(elements)
    )

    let expected = [("apple", 1), ("apple", 3), ("banana", 2), ("cherry", 4)]

    XCTAssertFalse(multiMap.isEmpty, "空ではないこと")
    XCTAssertEqual(multiMap.count, expected.count, "要素数が期待通りであること")
  }

  func test_literalInitialization_preservesEveryValueForDuplicateKeys() {
    let multiMap: RedBlackTreeMultiMap<Int, String> = [
      1: "first", 1: "second", 2: "third",
    ]

    XCTAssertEqual(multiMap.map(\.key), [1, 1, 2])
    XCTAssertEqual(multiMap.map(\.value), ["first", "second", "third"])
  }

  func test_groupingInitialization_groupsElementsWithoutCollapsingEqualKeys() {
    let words = ["ant", "ape", "bear", "bird"]

    let multiMap = RedBlackTreeMultiMap(grouping: words, by: { $0.first! })

    XCTAssertEqual(multiMap.map(\.key), ["a", "a", "b", "b"])
    XCTAssertEqual(multiMap.map(\.value), words)
  }

  func test_groupingInitialization_acceptsAnySequence() {
    let numbers = AnySequence(0 ..< 6)

    let multiMap = RedBlackTreeMultiMap(grouping: numbers, by: { $0 % 2 })

    XCTAssertEqual(multiMap.map(\.key), [0, 0, 0, 1, 1, 1])
    XCTAssertEqual(multiMap.map(\.value), [0, 2, 4, 1, 3, 5])
  }


  // MARK: - キャパシティは別腹

  /// reserveCapacityにより容量が指定値以上に増加すること
  func test_empty_reserveCapacity_shouldIncreaseCapacity() {
    // 事前条件: 空集合を生成
    var multiMap = RedBlackTreeMultiMap<String, Int>()

    // 実行: reserveCapacity(20)
    multiMap.reserveCapacity(20)

    // 事後条件:
    XCTAssertGreaterThanOrEqual(multiMap.capacity, 20, "指定したサイズ以上であること")
    XCTAssertTrue(multiMap.isEmpty, "空であること")
  }

  /// reserveCapacityにより容量が指定値以上に増加すること
  func test_reserveCapacity_shouldIncreaseCapacity2() {
    var multiset = RedBlackTreeMultiMap<String, Int>(keysWithValues: [("a", 1)])
    let initialCount = multiset.count

    // 事前条件:
    XCTAssertFalse(multiset.isEmpty, "空では無いこと")
    XCTAssertEqual(multiset.count, 1, "要素数1であること")
    XCTAssertEqual(multiset.count, initialCount)

    // 実行: reserveCapacity(20)
    multiset.reserveCapacity(20)

    // 事後条件:
    XCTAssertGreaterThanOrEqual(multiset.capacity, 20, "指定したサイズ以上であること")
    XCTAssertFalse(multiset.isEmpty, "空ではないまま変化しないこと")
    XCTAssertEqual(multiset.count, initialCount, "要素数1のまま変化しないこと")
  }
}

extension RedBlackTreeMultiMapInitializationTests {
  /// RBT-069: 負の最小容量を渡しても、確保領域の外に書き込まずに使えること（ASanで検出）。
  func test_negativeMinimumCapacity_isUsable() {
    var negative = RedBlackTreeMultiMap<Int, Int>(minimumCapacity: -1)
    for value in 0 ..< 20 { negative.insert(key: value, value: value) }
    XCTAssertEqual(negative.map(\.key), Array(0 ..< 20))
  }
}

// MARK: - 無関係なジェネリック範囲演算子との共存

// 利用者側に無関係なジェネリックな `..<` があっても、範囲から作った組の列で初期化できること。
private struct UnrelatedRange<Element> {}

private func ..< <Element>(
  _ lhs: UnrelatedRange<Element>, _ rhs: UnrelatedRange<Element>
) -> UnrelatedRange<Element> {
  fatalError()
}

extension RedBlackTreeMultiMapInitializationTests {

  func test_keysWithValues_withUnrelatedGenericRangeOperator() {
    let container = RedBlackTreeMultiMap(keysWithValues: (0..<10).map { ($0, $0) })
    XCTAssertEqual(container.count, 10)
  }

  func test_sortedKeysWithValues_withUnrelatedGenericRangeOperator() {
    let container = RedBlackTreeMultiMap(sortedKeysWithValues: (0..<10).map { ($0, $0) })
    XCTAssertEqual(container.count, 10)
  }
}


extension RedBlackTreeMultiMapInitializationTests {

  /// ソート済みの入力から、空・単一要素・同値キーを含む全ペアを入力順のまま保持すること。
  func test_sortedKeysWithValues_preservesPairsIncludingEqualKeys() {
    for pairs in [[], [(2, "only")], [(1, "a"), (2, "b"), (2, "c"), (3, "d")]] {
      let fromArray = RedBlackTreeMultiMap<Int, String>(sortedKeysWithValues: pairs)
      let fromSequence = RedBlackTreeMultiMap<Int, String>(
        sortedKeysWithValues: AnySequence(pairs))
      for map in [fromArray, fromSequence] {
        XCTAssertEqual(map.map(\.key), pairs.map(\.0))
        XCTAssertEqual(map.map(\.value), pairs.map(\.1))
      }
    }
  }

  /// grouping初期化はキー関数のエラーをそのまま投げ、以降の要素のキーを求めないこと。
  /// 途中まで作られたマップが要素を保持し続けないこと。
  func test_groupingInitialization_rethrowsAndReleasesPartialResult() {
    final class Box {
      let id: Int
      init(_ id: Int) { self.id = id }
    }
    struct StopError: Error, Equatable {}
    weak var first: Box?
    do {
      let boxes = (0 ..< 4).map(Box.init)
      first = boxes[0]
      var visited: [Int] = []
      XCTAssertThrowsError(
        try RedBlackTreeMultiMap<Int, Box>(grouping: AnySequence(boxes)) { box in
          visited.append(box.id)
          if box.id == 2 { throw StopError() }
          return box.id % 2
        }
      ) { error in
        XCTAssertEqual(error as? StopError, StopError())
      }
      XCTAssertEqual(visited, [0, 1, 2])
    }
    XCTAssertNil(first, "失敗した初期化が要素を保持し続けないこと")
  }
}
