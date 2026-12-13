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

  /// シーケンス初期化テスト（配列・AnySequence使用）
  func testSequenceInitialization() {
    let expected = [("apple", 1), ("apple", 3), ("banana", 2), ("cherry", 4)]

    func check(_ multiMap: RedBlackTreeMultiMap<String, Int>, line: UInt = #line) {
      XCTAssertFalse(multiMap.isEmpty, "空ではないこと", line: line)
      XCTAssertEqual(multiMap.count, expected.count, "要素数が期待通りであること", line: line)
    }

    check(RedBlackTreeMultiMap<String, Int>(keysWithValues: elements))
    check(RedBlackTreeMultiMap<String, Int>(keysWithValues: AnySequence(elements)))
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
  func test_reserveCapacity_shouldIncreaseCapacity() {
    for count in [0, 1] {
      var map = count == 0
        ? RedBlackTreeMultiMap<String, Int>()
        : RedBlackTreeMultiMap(keysWithValues: [("a", 1)])
      XCTAssertEqual(map.isEmpty, count == 0)
      XCTAssertEqual(map.count, count)

      map.reserveCapacity(20)

      XCTAssertGreaterThanOrEqual(map.capacity, 20)
      XCTAssertEqual(map.isEmpty, count == 0)
      XCTAssertEqual(map.count, count)
    }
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
    for pairs in [[], [(1, "a"), (1, "b"), (3, "c")], [(2, "only")], [(1, "a"), (2, "b"), (2, "c"), (3, "d")]] {
      let fromArray = RedBlackTreeMultiMap<Int, String>(sortedKeysWithValues: pairs)
      let fromSequence = RedBlackTreeMultiMap<Int, String>(
        sortedKeysWithValues: AnySequence(pairs))
      let singlePass = RedBlackTreeMultiMap(sortedKeysWithValues: SinglePassSequence(pairs))
      for map in [fromArray, fromSequence, singlePass] {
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

extension RedBlackTreeMultiMapInitializationTests {

  /// 一意な木では、小さな容量を予約し直しても確保済みの容量を維持する。
  func test_multiMap_reserveCapacity_preservesCapacityWhenUnique() {
    var map = RedBlackTreeMultiMap<Int, Int>(keysWithValues: [(1, 10), (1, 20)])
    map.reserveCapacity(100)
    let capacity = map.capacity

    map.reserveCapacity(3)

    XCTAssertEqual(map.capacity, capacity)
  }

  /// 共有した木では、コピー側の予約に不要な余剰容量を引き継がない。
  func test_multiMap_reserveCapacity_dropsExcessCapacityWhenShared() {
    var original = RedBlackTreeMultiMap<Int, Int>(keysWithValues: [(1, 10), (1, 20)])
    original.reserveCapacity(100)
    let capacity = original.capacity
    var copy = original

    copy.reserveCapacity(3)

    XCTAssertGreaterThanOrEqual(copy.capacity, 3)
    XCTAssertLessThan(copy.capacity, capacity)
    XCTAssertEqual(original.capacity, capacity)
    XCTAssertEqual(original.map { $0.value }, [10, 20])
    XCTAssertEqual(copy, original)
  }

  func test_multiMap_groupingKeepsEachComputedKey() {
    let map = RedBlackTreeMultiMap(grouping: [12, 20, 11]) {
      LabeledKey(order: $0 / 10, label: String($0))
    }
    XCTAssertEqual(map.map(\.key.label), ["12", "11", "20"])
    XCTAssertEqual(map.map(\.value), [12, 11, 20])
  }

  func test_multiMap_grouping_classifiesEveryNilInSinglePassInput() {
    let input = SinglePassSequence<Int?>([nil, 21, 12, nil, 11])
    var calls: [Int?: Int] = [:]
    let map = RedBlackTreeMultiMap(grouping: input) { value in
      calls[value, default: 0] += 1
      return (value ?? 10) / 10
    }

    XCTAssertTrue(input.isExhausted)
    XCTAssertEqual(calls, [nil: 2, 21: 1, 12: 1, 11: 1])
    XCTAssertEqual(map.map(\.key), [1, 1, 1, 1, 2])
    XCTAssertEqual(map.map(\.value), [nil, 12, nil, 11, 21])
  }

  func test_multiMap_keysWithValues_preservesEquivalentPairsFromSinglePassInput() {
    let input = SinglePassSequence<(LabeledKey, Int?)>([
      (.init(order: 2, label: "x"), 20),
      (.init(order: 1, label: "a"), 10),
      (.init(order: 2, label: "y"), nil),
      (.init(order: 1, label: "b"), 11),
      (.init(order: 1, label: "c"), nil),
    ])
    let map = RedBlackTreeMultiMap(keysWithValues: input)

    XCTAssertTrue(input.isExhausted)
    XCTAssertEqual(map.map(\.key.label), ["a", "b", "c", "x", "y"])
    XCTAssertEqual(map.map(\.value), [10, 11, nil, 20, nil])
  }

  func test_multiMap_sortedKeysWithValues_preservesEquivalentPairsFromSinglePassInput() {
    let input = SinglePassSequence<(LabeledKey, Int?)>([
      (.init(order: 1, label: "a"), 10),
      (.init(order: 1, label: "b"), 11),
      (.init(order: 1, label: "c"), nil),
      (.init(order: 2, label: "x"), 20),
      (.init(order: 2, label: "y"), nil),
    ])
    let map = RedBlackTreeMultiMap(sortedKeysWithValues: input)

    XCTAssertTrue(input.isExhausted)
    XCTAssertEqual(map.map(\.key.label), ["a", "b", "c", "x", "y"])
    XCTAssertEqual(map.map(\.value), [10, 11, nil, 20, nil])
  }
}
