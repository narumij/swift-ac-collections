import RedBlackTreeCollections
import XCTest

final class RedBlackTreeCommonProtocolConformanceTests: RedBlackTreeTestCase {

  func test_pairOrderingUsesEarlierValueBeforeLaterKey() {
    let lhs: RedBlackTreeDictionary = [1: 0, 2: 1, 9: 9]
    let rhs: RedBlackTreeDictionary = [1: 0, 2: 2, 3: 0]
    XCTAssertLessThan(lhs, rhs)
    XCTAssertFalse(rhs < lhs)

    let a: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (2, 1), (9, 9)]
    let b: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (2, 2), (3, 0)]
    XCTAssertLessThan(a, b)
    XCTAssertFalse(b < a)
    XCTAssertLessThan(a[...], b[...])
    XCTAssertFalse(b[...] < a[...])
  }

  func test_lexicographicOrderingUsesLengthOnlyForPrefixes() {
    func check<T: Comparable>(_ lhs: T, _ rhs: T) {
      XCTAssertNotEqual(lhs, rhs)
      XCTAssertNotEqual(rhs, lhs)
      XCTAssertLessThan(lhs, rhs)
      XCTAssertFalse(rhs < lhs)
    }

    check(RedBlackTreeSet([1, 2]), [1, 2, 3])
    check(RedBlackTreeSet([1, 2, 9]), [1, 3])
    let multi: RedBlackTreeMultiSet = [1, 1, 2, 3]
    check([1, 1], multi)
    check(multi, [1, 2, 3])
    let prefix: RedBlackTreeDictionary = [1: 0, 2: 1]
    let longer: RedBlackTreeDictionary = [1: 0, 2: 9, 4: 0]
    check(prefix, [1: 0, 2: 1, 3: 9])
    check(longer, [1: 0, 3: 1])
  }

  func test_dictionaryEqualityChecksMiddleKeyAndValue() {
    let original: RedBlackTreeDictionary = [1: 0, 2: 9, 4: 0]
    let differentKey: RedBlackTreeDictionary = [1: 0, 3: 9, 4: 0]
    let differentValue: RedBlackTreeDictionary = [1: 0, 2: 8, 4: 0]
    XCTAssertNotEqual(original, differentKey)
    XCTAssertNotEqual(differentKey, original)
    XCTAssertNotEqual(original, differentValue)
    XCTAssertNotEqual(differentValue, original)

    let a: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (1, 1), (1, 0)]
    let b: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (1, 2), (1, 0)]
    XCTAssertNotEqual(a, b)
    XCTAssertNotEqual(b, a)
  }

  func test_emptyTreesExposeTheirMirrorStyle() {
    func check<T: CustomStringConvertible & CustomDebugStringConvertible & CustomReflectable>(
      _ tree: T, _ style: Mirror.DisplayStyle
    ) {
      let mirror = Mirror(reflecting: tree)
      XCTAssertEqual(mirror.displayStyle, style)
      XCTAssertTrue(mirror.children.isEmpty)
    }
    check(RedBlackTreeSet<Int>(), .set)
    check(RedBlackTreeMultiSet<Int>(), .set)
    check(RedBlackTreeDictionary<Int, Int>(), .dictionary)
    check(RedBlackTreeMultiMap<Int, Int>(), .dictionary)
  }

  func test_descriptionsAndMirrorsPreserveDistinctMembersAndPairs() {
    func check<T: CustomStringConvertible & CustomDebugStringConvertible>(
      _ tree: T, _ labels: [String]
    ) {
      for text in [tree.description, tree.debugDescription] {
        for label in labels {
          XCTAssertTrue(text.contains(label), "\(label) missing from \(text)")
        }
      }
    }

    let a = LabeledKey(order: 1, label: "firstKey")
    let b = LabeledKey(order: 1, label: "secondKey")
    let c = LabeledKey(order: 2, label: "thirdKey")
    let set: RedBlackTreeMultiSet = [a, b, c]
    let labels = Mirror(reflecting: set).children.compactMap { ($0.value as? LabeledKey)?.label }
    XCTAssertEqual(labels.sorted(), [a.label, b.label, c.label])
    check(set, [a.label, b.label, c.label])

    let dictionary: RedBlackTreeDictionary = [a: "redValue", c: "blueValue"]
    check(dictionary, [a.label, c.label, "redValue", "blueValue"])

    let map: RedBlackTreeMultiMap<LabeledKey, String> = [(a, "redValue"), (b, "greenValue"), (c, "blueValue")]
    let pairs = Mirror(reflecting: map).children.compactMap { child -> String? in
      guard let pair = child.value as? (key: LabeledKey, value: String) else { return nil }
      return "\(pair.key.label):\(pair.value)"
    }
    XCTAssertEqual(pairs.sorted(), ["firstKey:redValue", "secondKey:greenValue", "thirdKey:blueValue"])
    check(map, ["redValue", "greenValue", "blueValue"])
  }

  func test_equalHashesIgnoreLabelsOfEquivalentKeysAndValues() {
    let a = LabeledKey(order: 1, label: "first")
    let b = LabeledKey(order: 1, label: "second")
    checkEqualHashes(RedBlackTreeSet([a]), [b])
    checkEqualHashes(RedBlackTreeMultiSet([a]), [b])
    let dictionary: RedBlackTreeDictionary = [a: a]
    checkEqualHashes(dictionary, [b: a])
    checkEqualHashes(dictionary, [a: b])
    let map: RedBlackTreeMultiMap<LabeledKey, LabeledKey> = [(a, a)]
    checkEqualHashes(map, [(b, a)])
    checkEqualHashes(map, [(a, b)])
  }
}
