import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapTransformingAndCombiningTests: RedBlackTreeTestCase {

  func test_mapValues_transformsEveryValueAndPreservesDuplicateKeys() {
    let map: RedBlackTreeMultiMap = [(1, 10), (1, 20), (2, 30)]

    let result = map.mapValues { "value=\($0)" }

    XCTAssertEqual(result.map(\.key), [1, 1, 2])
    XCTAssertEqual(result.map(\.value), ["value=10", "value=20", "value=30"])
  }

  func test_compactMapValues_omitsNilResultsWithoutCollapsingKeys() {
    let map: RedBlackTreeMultiMap = [(1, 10), (1, 20), (2, 30), (2, 25), (2, 40)]

    let result = map.compactMapValues { $0 >= 30 ? String($0) : nil }

    XCTAssertEqual(result.map(\.key), [2, 2])
    XCTAssertEqual(result.map(\.value), ["30", "40"])
  }

  func test_insertingContentsOf_returnsChangedCopyAndPreservesOriginal() {
    let original: RedBlackTreeMultiMap = [(1, "a"), (1, "b")]

    let result = original.inserting(contentsOf: [(1, "c"), (2, "d")])

    XCTAssertEqual(original.map(\.key), [1, 1])
    XCTAssertEqual(original.map(\.value), ["a", "b"])
    XCTAssertEqual(result.map(\.key), [1, 1, 1, 2])
    XCTAssertEqual(result.map(\.value), ["a", "b", "c", "d"])
  }

  /// mapValues・compactMapValues・filterは、重複keyの値を区別した入力でもclosureのエラーをそのまま投げ、
  /// 投げた後はclosureを呼ばないこと。元のkey/valueは変わらず、途中まで作られた結果が参照値を
  /// 保持し続けないこと（RBT-045 MM2）
  func test_transformations_rethrowClosureErrorWithoutKeepingPartialResults() {
    final class Box { let id: Int; init(_ id: Int) { self.id = id } }
    struct StopError: Error, Equatable {}
    final class WeakBox { weak var box: Box? }

    let source: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (1, 11), (1, 12), (2, 20)]
    var produced: [WeakBox] = []
    func track(_ box: Box) -> Box {
      let observer = WeakBox()
      observer.box = box
      produced.append(observer)
      return box
    }

    var visited: [Int] = []
    XCTAssertThrowsError(
      try source.mapValues { value -> Box in
        visited.append(value)
        if value == 11 { throw StopError() }
        return track(Box(value))
      }
    ) { error in
      XCTAssertEqual(error as? StopError, StopError())
    }
    XCTAssertEqual(visited, [10, 11], "同じkeyの後続の値へclosureを呼ばないこと")

    visited = []
    XCTAssertThrowsError(
      try source.compactMapValues { value -> Box? in
        visited.append(value)
        if value == 12 { throw StopError() }
        return track(Box(value))
      }
    ) { error in
      XCTAssertEqual(error as? StopError, StopError())
    }
    XCTAssertEqual(visited, [10, 11, 12])

    XCTAssertEqual(produced.count, 3)
    XCTAssertTrue(produced.allSatisfy { $0.box == nil }, "途中まで作られた結果が変換後の値を保持していないこと")

    var observers: [WeakBox] = []
    do {
      let boxes: RedBlackTreeMultiMap<Int, Box> = [(1, Box(0)), (1, Box(1)), (1, Box(2)), (2, Box(3))]
      observers = boxes.map { element in
        let observer = WeakBox()
        observer.box = element.value
        return observer
      }
      var filtered: [Int] = []
      XCTAssertThrowsError(
        try boxes.filter { element in
          filtered.append(element.value.id)
          if element.value.id == 1 { throw StopError() }
          return true
        }
      ) { error in
        XCTAssertEqual(error as? StopError, StopError())
      }
      XCTAssertEqual(filtered, [0, 1])
      XCTAssertEqual(boxes.map(\.key), [1, 1, 1, 2])
      XCTAssertTrue(zip(boxes.map(\.value), observers).allSatisfy { $0 === $1.box })
    }
    XCTAssertTrue(observers.allSatisfy { $0.box == nil }, "元のmultimapを破棄した後、filterの途中結果が参照値を保持していないこと")

    XCTAssertEqual(source.map(\.key), [1, 1, 1, 2])
    XCTAssertEqual(source.map(\.value), [10, 11, 12, 20])
  }
}

extension RedBlackTreeMultiMapTransformingAndCombiningTests {

  func test_multiMap_filter_usesBothKeyAndValueWithinGroups() {
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (1, 11), (1, 12), (2, 10), (2, 11)]
    let result: RedBlackTreeMultiMap<Int, Int> = map.filter {
      $0.key == 1 ? $0.value.isMultiple(of: 2) : $0.value == 11
    }

    XCTAssertEqual(result.map(\.key), [1, 1, 2])
    XCTAssertEqual(result.map(\.value), [10, 12, 11])
    XCTAssertEqual(map.map(\.key), [1, 1, 1, 2, 2])
    XCTAssertEqual(map.map(\.value), [10, 11, 12, 10, 11])
  }

  func test_multiMap_compactMapValues_removesOnlyTheOuterNil() {
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (1, 20), (1, 30)]
    let result: RedBlackTreeMultiMap<Int, Int?> = map.compactMapValues { value -> Int?? in
      switch value {
      case 10: return .some(.none)
      case 20: return .none
      default: return .some(.some(value))
      }
    }

    XCTAssertEqual(result.map(\.key), [1, 1])
    XCTAssertEqual(result.map(\.value), [nil, 30])
  }

  func test_multiMap_compactMapValues_retainedPairKeepsItsOwnKey() {
    let map: RedBlackTreeMultiMap<LabeledKey, Int> = [
      (LabeledKey(order: 1, label: "a"), 10), (LabeledKey(order: 1, label: "b"), 20),
    ]

    let result = map.compactMapValues { $0 == 10 ? nil : $0 * 2 }

    XCTAssertEqual(result.map(\.key.label), ["b"])
    XCTAssertEqual(result.map(\.value), [40])
  }

  func test_multiMap_mapValuesKeepsEachKeyEvenForNilResults() {
    let original: RedBlackTreeMultiMap<LabeledKey, Int> = [
      (LabeledKey(order: 1, label: "a"), 10),
      (LabeledKey(order: 1, label: "b"), 20),
      (LabeledKey(order: 1, label: "c"), 30),
    ]
    let result = original.mapValues { $0 == 20 ? nil : $0 + 1 }

    XCTAssertEqual(result.map(\.key.label), ["a", "b", "c"])
    XCTAssertEqual(result.map(\.value), [11, nil, 31])
    XCTAssertEqual(original.map(\.key.label), ["a", "b", "c"])
    XCTAssertEqual(original.map(\.value), [10, 20, 30])
  }

  func test_multiMap_compactMapValuesKeepsLaterMatchesAfterSkippingOne() {
    let original: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (1, 11), (1, 12), (1, 13), (2, 20)]
    var visited: [Int] = []
    let result = original.compactMapValues { value -> Int? in
      visited.append(value)
      return value == 11 ? nil : value * 2
    }

    XCTAssertEqual(visited, [10, 11, 12, 13, 20])
    XCTAssertEqual(result.map(\.key), [1, 1, 1, 2])
    XCTAssertEqual(result.map(\.value), [20, 24, 26, 40])
    XCTAssertEqual(original.map(\.value), [10, 11, 12, 13, 20])
  }
}
