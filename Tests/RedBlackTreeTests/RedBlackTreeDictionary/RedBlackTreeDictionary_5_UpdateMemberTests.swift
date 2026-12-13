import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionaryUpdateMemberTests: RedBlackTreeTestCase {

  func test_update_insertsMissingKeyAndReturnsNil() {
    var dictionary = RedBlackTreeDictionary<Int, String>()

    XCTAssertNil(dictionary.update((2, "two")))
    XCTAssertNil(dictionary.update((1, "one")))
    XCTAssertNil(dictionary.update((3, "three")))

    XCTAssertEqual(dictionary.count, 3)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
    XCTAssertEqual(dictionary.map(\.value), ["one", "two", "three"])
  }

  func test_update_replacesExistingPairAndReturnsPreviousPair() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [1: "one", 2: "two", 3: "three"]

    let first = dictionary.update((2, "updated"))
    XCTAssertEqual(first?.key, 2)
    XCTAssertEqual(first?.value, "two")
    let second = dictionary.update((2, "again"))
    XCTAssertEqual(second?.key, 2)
    XCTAssertEqual(second?.value, "updated")

    XCTAssertEqual(dictionary.count, 3)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
    XCTAssertEqual(dictionary.map(\.value), ["one", "again", "three"])
  }

  private struct Key: Comparable {
    let order: Int
    let label: String

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.order == rhs.order }
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.order < rhs.order }
  }

  func test_update_replacesEquivalentKeyAsWellAsValue() {
    var dictionary = RedBlackTreeDictionary<Key, String>()
    dictionary.insert((Key(order: 1, label: "left"), "one"))
    dictionary.insert((Key(order: 2, label: "old"), "two"))
    dictionary.insert((Key(order: 3, label: "right"), "three"))
    let replacement = Key(order: 2, label: "new")

    let previous = dictionary.update((replacement, "updated"))
    XCTAssertEqual(previous?.key.order, 2)
    XCTAssertEqual(previous?.key.label, "old")
    XCTAssertEqual(previous?.value, "two")

    XCTAssertEqual(dictionary.count, 3)
    XCTAssertEqual(dictionary.map { $0.key.order }, [1, 2, 3])
    XCTAssertEqual(dictionary.map { $0.key.label }, ["left", "new", "right"])
    XCTAssertEqual(dictionary[Key(order: 2, label: "query")], "updated")
  }

  func test_update_preservesSharedOriginalWhenReplacingKeyAndInserting() {
    let key = Key(order: 2, label: "original")
    let original = RedBlackTreeDictionary<Key, String>(uniqueKeysWithValues: [(key, "two")])
    var copy = original

    let previous = copy.update((Key(order: 2, label: "replacement"), "updated"))
    XCTAssertEqual(previous?.key.order, 2)
    XCTAssertEqual(previous?.key.label, "original")
    XCTAssertEqual(previous?.value, "two")
    XCTAssertNil(copy.update((Key(order: 1, label: "inserted"), "one")))

    XCTAssertEqual(original.map { $0.key.label }, ["original"])
    XCTAssertEqual(original.map(\.value), ["two"])
    XCTAssertEqual(copy.map { $0.key.label }, ["inserted", "replacement"])
    XCTAssertEqual(copy.map(\.value), ["one", "updated"])
  }

  func test_update_insertingIntoSharedDictionaryPreservesOriginal() {
    let original: RedBlackTreeDictionary<Int, String> = [2: "two"]
    var copy = original

    XCTAssertNil(copy.update((1, "one")))

    XCTAssertEqual(original.map(\.key), [2])
    XCTAssertEqual(original.map(\.value), ["two"])
    XCTAssertEqual(copy.map(\.key), [1, 2])
    XCTAssertEqual(copy.map(\.value), ["one", "two"])
  }

  func test_update_optionalValueDistinguishesInsertionFromReplacingStoredNil() {
    var dictionary = RedBlackTreeDictionary<Int, Int?>()

    let inserted = dictionary.update((1, nil))
    guard case .none = inserted else { return XCTFail("Insertion must return nil") }
    XCTAssertEqual(dictionary.count, 1)

    let replacedNil = dictionary.update((1, 42))
    guard case .some((key: 1, value: .none)) = replacedNil else { return XCTFail("The previous stored value was nil") }

    let replacedValue = dictionary.update((1, nil))
    guard case .some((key: 1, value: .some(42))) = replacedValue else { return XCTFail("The previous stored value was 42") }
    guard case .some(.none) = dictionary[1] else { return XCTFail("Updating to nil must retain the key") }
    XCTAssertEqual(dictionary.count, 1)
  }

  func test_update_returnsOldReferenceWithoutRetainingItInDictionary() {
    final class Value {}
    var dictionary = RedBlackTreeDictionary<Int, Value>()
    var old: Value? = Value()
    weak var observedOld = old
    dictionary.update((1, old!))
    old = nil
    let replacement = Value()

    var returned = dictionary.update((1, replacement))

    XCTAssertNotNil(observedOld)
    XCTAssertEqual(returned?.key, 1)
    XCTAssertTrue(returned?.value === observedOld)
    XCTAssertTrue(dictionary[1] === replacement)
    returned = nil
    XCTAssertNil(observedOld)
  }

  func test_updateWithHint_replacesEquivalentKeyAsWellAsValue() {
    for useEndHint in [false, true] {
      var dictionary = RedBlackTreeDictionary<Key, String>(uniqueKeysWithValues: [
        (Key(order: 1, label: "left"), "one"),
        (Key(order: 2, label: "old"), "two"),
        (Key(order: 3, label: "right"), "three"),
      ])
      let hint = useEndHint ? dictionary.endIndex : dictionary.startIndex
      let previous = dictionary.update((Key(order: 2, label: "new"), "updated"), hint: hint)

      XCTAssertEqual(previous?.key.label, "old")
      XCTAssertEqual(previous?.value, "two")
      XCTAssertEqual(dictionary.count, 3)
      XCTAssertEqual(dictionary.map { $0.key.label }, ["left", "new", "right"])
      XCTAssertEqual(dictionary.map(\.value), ["one", "updated", "three"])
    }
  }

  func test_modifyValue_evaluatesDefaultOnlyForMissingKeyAndReturnsBodyResult() {
    var dictionary: RedBlackTreeDictionary<Int, Int> = [1: 10]
    var defaults = 0
    func makeDefault() -> Int {
      defaults += 1
      return 20
    }

    let existing = dictionary.modifyValue(forKey: 1, default: makeDefault()) { value in
      XCTAssertEqual(value, 10)
      value += 1
      return "existing"
    }
    XCTAssertEqual(existing, "existing")
    XCTAssertEqual(defaults, 0)
    XCTAssertEqual(dictionary[1], 11)

    let missing = dictionary.modifyValue(forKey: 2, default: makeDefault()) { value in
      XCTAssertEqual(value, 20)
      value += 2
      return "inserted"
    }
    XCTAssertEqual(missing, "inserted")
    XCTAssertEqual(defaults, 1)
    XCTAssertEqual(dictionary[2], 22)
    XCTAssertEqual(dictionary.count, 2)
  }

  func test_modifyValue_rethrowsWithoutInsertingMissingKeyAndKeepsExistingEdits() {
    struct Failure: Error, Equatable {}
    let original: RedBlackTreeDictionary<Int, Int> = [1: 10]
    var dictionary = original
    var defaults = 0
    func makeDefault() -> Int {
      defaults += 1
      return 20
    }

    for key in [1, 2] {
      XCTAssertThrowsError(
        try dictionary.modifyValue(forKey: key, default: makeDefault()) { value -> Void in
          value += 5
          throw Failure()
        }
      ) { error in
        XCTAssertEqual(error as? Failure, Failure())
      }
    }
    XCTAssertEqual(defaults, 1)
    XCTAssertEqual(dictionary[1], 15)
    XCTAssertNil(dictionary[2])
    XCTAssertEqual(dictionary.count, 1)
    XCTAssertEqual(original[1], 10)
  }

}

extension RedBlackTreeDictionaryUpdateMemberTests {

  func test_dictionary_modifyValue_keepsChangeToStoredNilAfterThrow() {
    struct Stop: Error {}
    let original: RedBlackTreeDictionary<Int, Int?> = [1: nil]
    var dictionary = original
    var calls = 0
    func fallback() -> Int? {
      calls += 1
      return 42
    }

    XCTAssertThrowsError(try dictionary.modifyValue(forKey: 1, default: fallback()) { value in
      XCTAssertNil(value)
      value = 7
      throw Stop()
    }) { XCTAssertTrue($0 is Stop) }

    XCTAssertEqual(calls, 0)
    XCTAssertEqual(dictionary[1], .some(.some(7)))
    XCTAssertEqual(original[1], .some(.none))
  }

  func test_dictionary_missingKeyAfterThrow_isInsertedOnlyByDefaultSubscript() {
    struct Stop: Error {}
    var defaults = 0
    func fallback() -> Int {
      defaults += 1
      return 20
    }
    func edit(_ value: inout Int) throws {
      value += 5
      throw Stop()
    }

    let original: RedBlackTreeDictionary<Int, Int> = [1: 10]
    var subscriptCopy = original
    XCTAssertThrowsError(try edit(&subscriptCopy[2, default: fallback()])) {
      XCTAssertTrue($0 is Stop)
    }
    XCTAssertEqual(defaults, 1)
    XCTAssertEqual(subscriptCopy[2], 25)

    var modifyCopy = original
    XCTAssertThrowsError(try modifyCopy.modifyValue(forKey: 2, default: fallback(), edit)) {
      XCTAssertTrue($0 is Stop)
    }
    XCTAssertEqual(defaults, 2)
    XCTAssertNil(modifyCopy[2])
    XCTAssertNil(original[2])
  }

  func test_dictionary_settingValueToNilBeforeThrowKeepsTheKey() {
    struct Stop: Error {}
    let original: RedBlackTreeDictionary<Int, Int?> = [1: 7]
    func fallback() -> Int? {
      XCTFail("An existing key must not evaluate the default")
      return 99
    }
    func clear(_ value: inout Int?) throws {
      XCTAssertEqual(value, 7)
      value = nil
      throw Stop()
    }

    for useSubscript in [true, false] {
      var copy = original
      if useSubscript {
        XCTAssertThrowsError(try clear(&copy[1, default: fallback()])) { XCTAssertTrue($0 is Stop) }
      } else {
        XCTAssertThrowsError(try copy.modifyValue(forKey: 1, default: fallback(), clear)) {
          XCTAssertTrue($0 is Stop)
        }
      }
      XCTAssertEqual(copy.count, 1)
      XCTAssertEqual(copy[1], .some(.none))
      XCTAssertEqual(original[1], .some(.some(7)))
    }
  }

  func test_dictionary_modifyValuePreservesStoredKeyForEquivalentKey() throws {
    struct Stop: Error {}
    let stored = LabeledKey(order: 1, label: "stored")
    let query = LabeledKey(order: 1, label: "query")
    let original: RedBlackTreeDictionary = [stored: 7]
    let position = original.startIndex

    for shouldThrow in [false, true] {
      var copy = original
      func edit(_ value: inout Int) throws {
        value += 5
        if shouldThrow { throw Stop() }
      }
      if shouldThrow {
        XCTAssertThrowsError(try copy.modifyValue(forKey: query, default: 0, edit)) {
          XCTAssertTrue($0 is Stop)
        }
      } else {
        try copy.modifyValue(forKey: query, default: 0, edit)
      }

      XCTAssertEqual(copy.map(\.key.label), ["stored"])
      guard copy.isElement(at: position) else { return XCTFail("Lost the updated entry") }
      XCTAssertEqual(copy[position].key.label, "stored")
      XCTAssertEqual(copy[position].value, 12)
      XCTAssertEqual(original[position].key.label, "stored")
      XCTAssertEqual(original[position].value, 7)
    }
  }

  func test_dictionary_modifyValueInsertingBeforeSavedIndicesPreservesTheirEntries() {
    let original: RedBlackTreeDictionary = [2: 20, 4: 40]
    let two = original.startIndex
    let four = original.index(after: two)
    let end = original.endIndex
    var copy = original

    copy.modifyValue(forKey: 1, default: 9) { $0 += 1 }

    XCTAssertEqual(copy, [1: 10, 2: 20, 4: 40])
    XCTAssertEqual(original, [2: 20, 4: 40])
    XCTAssertTrue(copy.isEnd(end))
    guard copy.isElement(at: two), copy.isElement(at: four) else {
      return XCTFail("Lost a saved entry after insertion")
    }
    XCTAssertEqual(copy[two].key, 2)
    XCTAssertEqual(copy[two].value, 20)
    XCTAssertEqual(copy[four].key, 4)
    XCTAssertEqual(copy[four].value, 40)
  }
}
