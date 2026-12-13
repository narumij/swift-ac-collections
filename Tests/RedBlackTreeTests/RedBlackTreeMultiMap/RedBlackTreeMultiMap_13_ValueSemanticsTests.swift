import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapValueSemanticsTests: RedBlackTreeTestCase {

  /// コピーを変更しても元のマルチマップは変更されないこと
  func test_copyOnWrite_mutatingCopyPreservesOriginal() {
    let original: RedBlackTreeMultiMap = [1: "a", 2: "b", 2: "b2", 3: "c"]
    var copy = original

    copy.insert(key: 99, value: "z")
    copy.eraseMulti(2)

    XCTAssertEqual(Array(original.map(\.key)), [1, 2, 2, 3])
    XCTAssertEqual(Array(copy.map(\.key)), [1, 3, 99])
    XCTAssertEqual(original.map(\.value), ["a", "b", "b2", "c"])
    XCTAssertEqual(copy.map(\.value), ["a", "c", "z"])
  }

  /// コピーした後、元の側とコピーの側をそれぞれクロージャの中で変更しても、互いに影響しないこと
  func test_copyOnWrite_mutatingInsideClosuresKeepsCopiesIndependent() {
    var original: RedBlackTreeMultiMap = [1: "a", 2: "b", 2: "b2", 3: "c"]
    original.insert(key: 0, value: "o")
    var copy = original

    // 変更はassertionの@autoclosureの中で行う。Swift 6.4の`-O`では、この形でCoWが壊れる型が
    // あった(`NextPermutationsSequence`、2026-10-07)。赤黒木では再現しなかった
    XCTAssertTrue(original.insert(key: 99, value: "z").inserted)
    XCTAssertTrue(copy.insert(key: 99, value: "z").inserted)

    XCTAssertEqual(Array(original.map(\.key)), [0, 1, 2, 2, 3, 99])
    XCTAssertEqual(Array(copy.map(\.key)), [0, 1, 2, 2, 3, 99])
  }
}

extension RedBlackTreeMultiMapValueSemanticsTests {
  /// 位置添字で、同値キーの要素を挿入順どおりに読めること（RBT-102）。
  func test_positionSubscript_readsEquivalentKeysInOrder() {
    var map = RedBlackTreeMultiMap<String, String>()
    for (key, value) in [("b", "b0"), ("a", "a0"), ("b", "b1"), ("a", "a1"), ("b", "b2")] {
      map.insert(key: key, value: value)
    }

    var pairs: [String] = []
    var i = map.startIndex
    while i != map.endIndex {
      pairs.append("\(map[i].key):\(map[i].value)")
      i = map.index(after: i)
    }
    XCTAssertEqual(pairs, ["a:a0", "a:a1", "b:b0", "b:b1", "b:b2"])
  }

  /// 位置添字で取り出した要素は、マルチマップを後から変更・削除しても壊れないこと（RBT-102）。
  func test_positionSubscript_elementsOutliveMutation() {
    final class Box {
      let id: Int
      init(_ id: Int) { self.id = id }
    }
    var map = RedBlackTreeMultiMap<String, Box>()
    for i in 0 ..< 200 { map.insert(key: "key\(i / 2)", value: Box(i)) }

    var taken: [(key: String, value: Box)] = []
    var i = map.startIndex
    while i != map.endIndex {
      taken.append(map[i])
      i = map.index(after: i)
    }

    map.removeAll()
    for j in 0 ..< 200 { map.insert(key: "other\(j)", value: Box(-j)) }

    XCTAssertEqual(taken.count, 200)
    for (key, value) in taken { XCTAssertEqual(key, "key\(value.id / 2)") }
  }

  /// 共有中のマルチマップから位置添字で読んでも共有を保ち、読んだ値は元の側の変更に影響されないこと（RBT-102）。
  func test_positionSubscript_onSharedTreeKeepsSharedStorage() {
    var original = RedBlackTreeMultiMap<String, [Int]>()
    original.insert(key: "a", value: [1])
    original.insert(key: "a", value: [2])
    let shared = original

    let element = shared[shared.index(after: shared.startIndex)]

    XCTAssertEqual(element.key, "a")
    XCTAssertEqual(element.value, [2])
    XCTAssertTrue(shared.isTriviallyIdentical(to: original))
    original.insert(key: "a", value: [3])
    XCTAssertEqual(element.value, [2])
    XCTAssertEqual(shared.map(\.value), [[1], [2]])
  }
}

extension RedBlackTreeMultiMapValueSemanticsTests {

  func test_multiMap_reserveCapacity_preservesIndexOfSecondEquivalentMember() {
    var source: RedBlackTreeMultiMap<Int, Int> = [(0, 0), (1, 10), (1, 11), (2, 20)]
    source.eraseMulti(0)
    let i = source.index(after: source.startIndex)
    let end = source.endIndex
    var copy = source
    let requested = source.capacity + 1
    copy.reserveCapacity(requested)

    XCTAssertGreaterThanOrEqual(copy.capacity, requested)
    guard copy.isElement(at: i) else { return XCTFail("Expected a valid element index") }
    XCTAssertEqual(copy[i].value, 11)
    XCTAssertTrue(copy.isEnd(end))
    XCTAssertEqual(copy.map(\.value), [10, 11, 20])
    XCTAssertEqual(source.map(\.value), [10, 11, 20])
  }

  func test_multiMap_clearingOrReplacingInCopyLeavesSourceIntact() {
    let source: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (2, 20)]
    var grown = source
    let requested = source.capacity + 17
    grown.reserveCapacity(requested)
    XCTAssertGreaterThanOrEqual(grown.capacity, requested)
    XCTAssertGreaterThan(grown.capacity, source.capacity)
    XCTAssertFalse(source.isTriviallyIdentical(to: grown))
    XCTAssertFalse(grown.isTriviallyIdentical(to: source))
    checkEqualHashes(source, grown)
    var replaced = source
    _ = replaced.removeLast()
    replaced.insert(key: 9, value: 90)
    XCTAssertEqual(replaced.count, source.count)
    XCTAssertNotEqual(replaced, source)
    XCTAssertFalse(replaced.isTriviallyIdentical(to: source))
    XCTAssertFalse(source.isTriviallyIdentical(to: replaced))

    for explicit in [false, true] {
      var copy = source
      if explicit {
        copy.removeAll(keepingCapacity: false)
      } else {
        copy.removeAll()
      }
      XCTAssertTrue(copy.isEmpty)
      copy.insert(key: 9, value: 90)
      XCTAssertEqual(copy, [(9, 90)])
      XCTAssertEqual(source, [(1, 10), (2, 20)])
    }
  }
}
