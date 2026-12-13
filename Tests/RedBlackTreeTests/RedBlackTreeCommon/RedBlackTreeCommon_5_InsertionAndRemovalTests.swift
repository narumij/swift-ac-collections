import RedBlackTreeCollections
import XCTest

final class RedBlackTreeCommonInsertionAndRemovalTests: RedBlackTreeTestCase {

  func test_endpointPairsKeepTheirKeysAndValuesOnPopAndRemove() {
    func check(_ pair: (key: Int, value: String)?, _ key: Int, _ value: String, line: UInt = #line) {
      XCTAssertEqual(pair?.key, key, line: line)
      XCTAssertEqual(pair?.value, value, line: line)
    }

    let dictionary: RedBlackTreeDictionary = [1: "a", 2: "b"]
    var d = dictionary
    check(d.popFirst(), 1, "a")
    d = dictionary
    check(d.popLast(), 2, "b")
    d = dictionary
    check(d.removeFirst(), 1, "a")
    d = dictionary
    check(d.removeLast(), 2, "b")

    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b")]
    var m = map
    check(m.popFirst(), 1, "a")
    m = map
    check(m.popLast(), 2, "b")
    m = map
    check(m.removeFirst(), 1, "a")
    m = map
    check(m.removeLast(), 2, "b")
  }

  func test_duplicateInsertReturnsStoredKeyInDictionaryAndNewKeyInMultiMap() {
    let a = LabeledKey(order: 1, label: "a")
    let b = LabeledKey(order: 1, label: "b")
    let dictionary: RedBlackTreeDictionary<LabeledKey, Int> = [a: 10]
    let map: RedBlackTreeMultiMap<LabeledKey, Int> = [(a, 10)]

    for labeled in [false, true] {
      var unique = dictionary
      let rejected = labeled ? unique.insert(key: b, value: 99) : unique.insert((b, 99))
      XCTAssertFalse(rejected.inserted)
      XCTAssertEqual(rejected.memberAfterInsert.key.label, "a")
      XCTAssertEqual(rejected.memberAfterInsert.value, 10)
      XCTAssertEqual(unique.map(\.key.label), ["a"])
      XCTAssertEqual(unique.map(\.value), [10])

      var multi = map
      let added = labeled ? multi.insert(key: b, value: 99) : multi.insert((b, 99))
      XCTAssertTrue(added.inserted)
      XCTAssertEqual(added.memberAfterInsert.key.label, "b")
      XCTAssertEqual(added.memberAfterInsert.value, 99)
      XCTAssertEqual(multi.map(\.key.label), ["a", "b"])
      XCTAssertEqual(multi.map(\.value), [10, 99])
    }
  }

  func test_middleInsertionReturnsIndexOfNewMemberInSharedCopies() {
    let set: RedBlackTreeSet = [1, 3]
    var setCopy = set
    let member = setCopy.index(inserting: 2)
    XCTAssertTrue(member.inserted)
    XCTAssertEqual(member.index, setCopy.index(after: setCopy.startIndex))
    XCTAssertEqual(setCopy[member.index], 2)
    XCTAssertEqual(Array(setCopy), [1, 2, 3])
    XCTAssertEqual(Array(set), [1, 3])

    let dictionary: RedBlackTreeDictionary = [1: 10, 3: 30]
    var copy = dictionary
    let pair = copy.index(inserting: (2, 20))
    XCTAssertTrue(pair.inserted)
    XCTAssertEqual(pair.index, copy.index(after: copy.startIndex))
    XCTAssertEqual(copy[pair.index].key, 2)
    XCTAssertEqual(copy[pair.index].value, 20)
    XCTAssertEqual(copy, [1: 10, 2: 20, 3: 30])
    XCTAssertEqual(dictionary, [1: 10, 3: 30])
  }

  func test_emptyReceiversAcceptBulkInsertionFromTrees() {
    let set: RedBlackTreeSet = [1, 3]
    let multi: RedBlackTreeMultiSet = [1, 2, 2, 3]
    let emptySet = RedBlackTreeSet<Int>()
    let emptyMulti = RedBlackTreeMultiSet<Int>()
    var fromSet = emptySet
    fromSet.merge(set)
    var fromMulti = emptySet
    fromMulti.merge(multi)
    var inserted = emptyMulti
    inserted.insert(contentsOf: set)

    XCTAssertEqual(Array(fromSet), [1, 3])
    XCTAssertEqual(Array(emptySet.merging(set)), [1, 3])
    XCTAssertEqual(Array(fromMulti), [1, 2, 3])
    XCTAssertEqual(Array(emptySet.merging(multi)), [1, 2, 3])
    XCTAssertEqual(Array(inserted), [1, 3])
    XCTAssertEqual(Array(emptyMulti.inserting(contentsOf: set)), [1, 3])
    XCTAssertTrue(emptySet.isEmpty)
    XCTAssertTrue(emptyMulti.isEmpty)
  }
}
