import XCTest
import RedBlackTreeCollections

// The numbered RedBlackTreeDictionary tests are the canonical Test as Spec suite.
// Keep public, current behavior here; implementation and stress tests may remain elsewhere.
final class RedBlackTreeDictionaryInitializationTests: RedBlackTreeTestCase {

  func testKeysWithValuesKeepsLastKeyAndValueRegardlessOfTupleLabels() {
    struct Key: Comparable {
      let order: Int
      let tag: String
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.order < rhs.order }
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.order == rhs.order }
    }
    let pairs = [
      (Key(order: 2, tag: "first"), 10), (Key(order: 1, tag: "other"), 20),
      (Key(order: 2, tag: "last"), 30),
    ]
    let unlabeled = RedBlackTreeDictionary(keysWithValues: AnySequence(pairs))
    let labeled = RedBlackTreeDictionary(
      keysWithValues: pairs.map { (key: $0.0, value: $0.1) }
    )
    let combined = RedBlackTreeDictionary(pairs, uniquingKeysWith: +)
    XCTAssertEqual(combined.map { $0.key.tag }, ["other", "first"])
    XCTAssertEqual(combined.map { $0.value }, [20, 40])
    for dictionary in [unlabeled, labeled] {
      XCTAssertEqual(dictionary.map { $0.key.order }, [1, 2])
      XCTAssertEqual(dictionary.map { $0.key.tag }, ["other", "last"])
      XCTAssertEqual(dictionary.map { $0.value }, [20, 30])
    }
  }

  // MARK: - 「空なものは空である」と「空でないものは空ではない」のトートロジー

  let elements = [("apple", 1), ("cherry", 3), ("banana", 2)]
  let duplicate = [("apple", 1), ("banana", 2), ("apple", 3)]
  let items = ["banana", "apple", "blueberry", "apricot"]

  /// 空の辞書を初期化したときの動作を確認
  func testInitEmptyDictionary() {
    let dict = RedBlackTreeDictionary<String, Int>()
    XCTAssertTrue(dict.isEmpty, "初期化直後は空であるべき")
    XCTAssertEqual(dict.count, 0, "要素数は0であるべき")
  }

  /// シーケンスで初期化（配列・AnySequence使用）
  func testInitWithUniqueKeys() {
    let expected = [("apple", 1), ("banana", 2), ("cherry", 3)]

    func check(_ dict: RedBlackTreeDictionary<String, Int>, line: UInt = #line) {
      XCTAssertEqual(dict.count, elements.count, line: line)
      XCTAssertEqual(dict.map { $0.key }, expected.map { $0.0 }, line: line)
      XCTAssertEqual(dict.map { $0.value }, expected.map { $0.1 }, line: line)
    }

    check(RedBlackTreeDictionary<String, Int>(uniqueKeysWithValues: elements))
    check(RedBlackTreeDictionary<String, Int>(uniqueKeysWithValues: AnySequence(elements)))
  }

  /// 重複キーあり（マージルール適用）配列・AnySequence使用
  func testInitWithDuplicateKeysMergingValues() {
    let expect = [("apple", 4), ("banana", 2)]

    func check(_ dict: RedBlackTreeDictionary<String, Int>, line: UInt = #line) {
      XCTAssertEqual(dict.count, 2, line: line)
      XCTAssertEqual(dict.map { $0.key }, expect.map { $0.0 }, line: line)
      XCTAssertEqual(dict.map { $0.value }, expect.map { $0.1 }, line: line)
    }

    check(RedBlackTreeDictionary<String, Int>(duplicate, uniquingKeysWith: +))
    check(RedBlackTreeDictionary<String, Int>(AnySequence(duplicate), uniquingKeysWith: +))
  }

  /// グルーピング初期化（配列・AnySequence使用）
  func testInitGroupingValuesByFirstCharacter() {
    let expect = [
      ("a", ["apple", "apricot"]), ("b", ["banana", "blueberry"]),
    ]

    func check(_ dict: RedBlackTreeDictionary<String, [String]>, line: UInt = #line) {
      XCTAssertEqual(dict.count, 2, line: line)
      XCTAssertEqual(dict.map { $0.key }, expect.map { $0.0 }, line: line)
      XCTAssertEqual(dict.map { $0.value }, expect.map { $0.1 }, line: line)
    }

    check(RedBlackTreeDictionary<String, [String]>(grouping: items, by: { String($0.first!) }))
    check(RedBlackTreeDictionary<String, [String]>(grouping: AnySequence(items), by: { String($0.first!) }))
  }

  // 重複キーを含む`init(uniqueKeysWithValues:)`の停止は、子processで実行する
  // `RedBlackTreeDictionary_99_DeathTests.swift`の`duplicateKeysInUniqueKeysInitializer_terminateProcess`
  // が検査する。Death Testは`DEATH_TEST`定義時（macOSでは既定、Linuxでは`ENABLE_DEATH_TESTS` trait）
  // だけ実行される（RBT-044 D6）。

  /// 最小容量指定で初期化
  func testInitWithMinimumCapacity() {
    let dict = RedBlackTreeDictionary<String, Int>(minimumCapacity: 10)
    XCTAssertGreaterThanOrEqual(dict.capacity, 10, "指定したサイズ以上であること")
    XCTAssertTrue(dict.isEmpty, "最小容量指定後も空であること")
  }

  // MARK: - キャパシティは別腹

  /// reserveCapacityにより容量が指定値以上に増加すること
  func test_reserveCapacity_shouldIncreaseCapacity() {
    // 事前条件: 空集合を生成
    var dict = RedBlackTreeDictionary<String, Int>()
    let initialCapacity = dict.capacity

    // 実行: reserveCapacity(20)
    dict.reserveCapacity(20)

    // 事後条件:
    XCTAssertGreaterThanOrEqual(dict.capacity, 20, "指定したサイズ以上であること")
    XCTAssertGreaterThanOrEqual(dict.capacity, initialCapacity, "初期サイズ以上であること")
    XCTAssertTrue(dict.isEmpty, "容量予約後も要素は追加されない")
  }
  private final class Box {
    let id: Int;
    init(_ id: Int) { self.id = id }
  }
  private struct StopError: Error, Equatable {}
  private final class WeakBox {
    weak var box: Box?
    init(_ box: Box) { self.box = box }
  }

  /// 重複統合closureのエラーはそのまま投げられ、投げた後はclosureを呼ばないこと。
  /// 途中まで作られた辞書が保持した参照値も、エラーの後に残らないこと（RBT-044 D2）
  func testInitUniquingKeysRethrowsCombineErrorAndReleasesPartialValues() {

    var observers: [WeakBox] = []
    do {
      let boxes = (0 ..< 4).map(Box.init)
      observers = boxes.map(WeakBox.init)
      var combined: [(Int, Int)] = []
      XCTAssertThrowsError(
        try RedBlackTreeDictionary<Int, Box>(boxes.map { (1, $0) }) {
          current,
          new in
          combined.append((current.id, new.id))
          if combined.count == 2 { throw StopError() }
          return new
        }
      ) { error in XCTAssertEqual(error as? StopError, StopError()) }
      XCTAssertEqual(combined.map(\.0), [0, 1])
      XCTAssertEqual(combined.map(\.1), [1, 2], "エラーの後に残りの要素を統合しないこと")
    }
    XCTAssertTrue(
      observers.allSatisfy { $0.box == nil },
      "途中まで作られた辞書が参照値を保持していないこと"
    )
  }

  /// grouping初期化のキー関数のエラーはそのまま投げられ、投げた後はキー関数を呼ばないこと。
  /// 途中まで作られたgroupが保持した要素も、エラーの後に残らないこと（RBT-044 D2）
  func testInitGroupingRethrowsKeyErrorAndReleasesPartialGroups() {

    var observers: [WeakBox] = []
    do {
      let boxes = (0 ..< 4).map(Box.init)
      observers = boxes.map(WeakBox.init)
      var visited: [Int] = []
      XCTAssertThrowsError(
        try RedBlackTreeDictionary<Int, [Box]>(grouping: boxes) { box in
          visited.append(box.id)
          if box.id == 2 { throw StopError() }
          return box.id % 2
        }
      ) { error in XCTAssertEqual(error as? StopError, StopError()) }
      XCTAssertEqual(visited, [0, 1, 2])
    }
    XCTAssertTrue(
      observers.allSatisfy { $0.box == nil },
      "途中まで作られたgroupが要素を保持していないこと"
    )
  }
}

extension RedBlackTreeDictionaryInitializationTests {
  /// RBT-069: 負の最小容量を渡しても、確保領域の外に書き込まずに使えること（ASanで検出）。
  func test_negativeMinimumCapacity_isUsable() {
    var negative = RedBlackTreeDictionary<Int, Int>(minimumCapacity: -1)
    for value in 0 ..< 20 { negative[value] = value }
    XCTAssertEqual(negative.map(\.key), Array(0 ..< 20))
  }
}

extension RedBlackTreeDictionaryInitializationTests {
  func test_sortedKeysWithValues_acceptsEmptySingletonAndStrictlyIncreasingInput() {
    for pairs in [[], [(1, "a"), (3, "c")], [(2, "two")], [(1, "one"), (3, "three"), (5, "five")]] {
      let unlabeled = RedBlackTreeDictionary<Int, String>(sortedKeysWithValues: AnySequence(pairs))
      let labeled = RedBlackTreeDictionary<Int, String>(
        sortedKeysWithValues: pairs.map { (key: $0.0, value: $0.1) })
      let singlePass = RedBlackTreeDictionary(sortedKeysWithValues: SinglePassSequence(pairs))
      for dictionary in [unlabeled, labeled, singlePass] {
        XCTAssertEqual(dictionary.count, pairs.count)
        XCTAssertEqual(dictionary.map(\.key), pairs.map(\.0))
        XCTAssertEqual(dictionary.map(\.value), pairs.map(\.1))
      }
    }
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

extension RedBlackTreeDictionaryInitializationTests {

  func test_keysWithValues_withUnrelatedGenericRangeOperator() {
    let container = RedBlackTreeDictionary(keysWithValues: (0..<10).map { ($0, $0) })
    XCTAssertEqual(container.count, 10)
  }

  func test_sortedKeysWithValues_withUnrelatedGenericRangeOperator() {
    let container = RedBlackTreeDictionary(sortedKeysWithValues: (0..<10).map { ($0, $0) })
    XCTAssertEqual(container.count, 10)
  }
}

extension RedBlackTreeDictionaryInitializationTests {

  func test_dictionary_uniquingKeysCombinesWithPreviousResult() {
    let pairs = [(1, 1), (1, 2), (2, 9), (1, 3)]
    let dictionary = RedBlackTreeDictionary(pairs, uniquingKeysWith: { $0 * 10 + $1 })

    XCTAssertEqual(dictionary, [1: 123, 2: 9])
  }

  func test_dictionary_lastNilPairReplacesBothKeyAndValue() {
    let input = SinglePassSequence<(LabeledKey, Int?)>([
      (LabeledKey(order: 1, label: "a"), 10),
      (LabeledKey(order: 1, label: "b"), 20),
      (LabeledKey(order: 2, label: "x"), 30),
      (LabeledKey(order: 1, label: "c"), nil),
    ])
    let dictionary = RedBlackTreeDictionary(keysWithValues: input)
    XCTAssertEqual(dictionary.map(\.key.label), ["c", "x"])
    XCTAssertEqual(dictionary.map(\.value), [nil, 30])
  }

  func test_dictionary_keysWithValues_keepsLeadingUniquePairFromSinglePassInput() {
    let input = SinglePassSequence<(LabeledKey, Int?)>([
      (.init(order: 0, label: "z"), nil),
      (.init(order: 1, label: "a"), 10),
      (.init(order: 2, label: "b"), 20),
      (.init(order: 1, label: "c"), 30),
    ])
    let dictionary = RedBlackTreeDictionary(keysWithValues: input)

    XCTAssertTrue(input.isExhausted)
    XCTAssertEqual(dictionary.map(\.key.label), ["z", "c", "b"])
    XCTAssertEqual(dictionary.map(\.value), [nil, 30, 20])
  }

  func test_dictionary_uniquingKeys_passesNilResultToNextCollision() {
    let input = SinglePassSequence<(Int, Int?)>([(1, 1), (2, 7), (1, 2), (2, 8), (1, 3)])
    var calls: [[Int?]: Int] = [:]
    let dictionary = RedBlackTreeDictionary(input, uniquingKeysWith: { old, new in
      calls[[old, new], default: 0] += 1
      if old == 1, new == 2 { return nil }
      return (old ?? 10) * 10 + (new ?? 0)
    })

    XCTAssertTrue(input.isExhausted)
    XCTAssertEqual(calls, [[1, 2]: 1, [7, 8]: 1, [nil, 3]: 1])
    XCTAssertEqual(dictionary, [1: 103, 2: 78])
  }

  func test_dictionary_grouping_classifiesEveryNilInSinglePassInput() {
    let input = SinglePassSequence<Int?>([nil, 21, 12, nil, 11])
    var calls: [Int?: Int] = [:]
    let dictionary = RedBlackTreeDictionary(grouping: input) { value in
      calls[value, default: 0] += 1
      return (value ?? 10) / 10
    }

    XCTAssertTrue(input.isExhausted)
    XCTAssertEqual(calls, [nil: 2, 21: 1, 12: 1, 11: 1])
    XCTAssertEqual(dictionary, [1: [nil, 12, nil, 11], 2: [21]])
  }

  func test_dictionaryInitializers_readBeyondPositiveUnderestimatedCount() {
    let unique = SinglePassWithLowerBound<(Int, Int?)>([(3, nil), (1, 10), (2, 20)])
    let dictionary = RedBlackTreeDictionary(uniqueKeysWithValues: unique)
    XCTAssertTrue(unique.input.isExhausted)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
    XCTAssertEqual(dictionary.map(\.value), [10, 20, nil])

    let sorted = SinglePassWithLowerBound<(Int, Int?)>([(1, 10), (2, 20), (3, nil)])
    let ordered = RedBlackTreeDictionary(sortedKeysWithValues: sorted)
    XCTAssertTrue(sorted.input.isExhausted)
    XCTAssertEqual(ordered.map(\.key), [1, 2, 3])
    XCTAssertEqual(ordered.map(\.value), [10, 20, nil])
  }
}
