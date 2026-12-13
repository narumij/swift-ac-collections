// このファイル自体は整理整頓時に消さないこと
// 新しいテストを最初に書く下書き場所。整理整頓では中身を各型の仕様ファイルへ移してよいが、
// このファイルと、ひな形のメソッドは残すこと。
import Foundation
import XCTest

#if DEBUG
@testable import RedBlackTreeCollections
#else
import RedBlackTreeCollections
#endif

/// 棚卸し用の雑多な検証置き場。
final class EtcTests: RedBlackTreeTestCase, _UnsafeNodePtrType {

  override func setUpWithError() throws { try super.setUpWithError() }

  override func tearDownWithError() throws { try super.tearDownWithError() }

  func test_このメソッドはひな形なので整理整頓時に消さないこと() throws {
    let set: RedBlackTreeSet<Int> = [1, 2, 3]
    XCTAssertEqual(set.count, 3)
  }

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

  /// 重複だけのマージでは、満杯でも木をコピーしたり容量を増やしたりしない。
  func test_set_merge_duplicatesOnlyKeepsSharedStorage() {
    var original = RedBlackTreeSet<Int>(minimumCapacity: 8)
    let capacity = original.capacity
    for i in 0..<capacity { original.insert(i) }

    var copy = original
    copy.merge(RedBlackTreeSet([0]))
    XCTAssertTrue(copy.isTriviallyIdentical(to: original))
    XCTAssertEqual(copy.capacity, capacity)
  }

  /// 最後の空きを埋めた後に重複が続いても、追加の容量を確保しない。
  func test_set_merging_trailingDuplicatesDoNotGrowCapacity() {
    var original = RedBlackTreeSet<Int>(minimumCapacity: 8)
    let capacity = original.capacity
    for i in 0..<(capacity - 1) { original.insert(2 * i) }

    let result = original.merging(RedBlackTreeSet([1, 2]))
    XCTAssertEqual(result.capacity, capacity)
    XCTAssertEqual(result.count, capacity)
    XCTAssertTrue(result.contains(1))
    XCTAssertFalse(original.contains(1))
  }

  /// 先頭と途中にも重複があるとき、末尾の重複群の直前まで挿入する。
  func test_set_merge_keepsLastNewElementBeforeTrailingDuplicates() {
    var set = RedBlackTreeSet<Int>(minimumCapacity: 8)
    let capacity = set.capacity
    for i in 0..<(capacity - 2) { set.insert(2 * i) }
    let existing = set.find(4)

    set.merge(RedBlackTreeSet([0, 1, 2, 3, 4, 6]))

    XCTAssertEqual(set.capacity, capacity)
    XCTAssertEqual(set.count, capacity)
    XCTAssertTrue(set.contains(1))
    XCTAssertTrue(set.contains(3))
    XCTAssertEqual(set[existing], 4)
  }

  /// 満杯の辞書で既存キーの値を結合しても、容量を増やさない。
  func test_dictionary_merge_existingKeyDoesNotGrowCapacity() {
    var dictionary = RedBlackTreeDictionary<Int, Int>(minimumCapacity: 8)
    let capacity = dictionary.capacity
    for i in 0..<capacity { dictionary[i] = i }
    let other: RedBlackTreeDictionary<Int, Int> = [1: 10]

    dictionary.merge(other, uniquingKeysWith: +)

    XCTAssertEqual(dictionary[1], 11)
    XCTAssertEqual(dictionary.capacity, capacity)
  }

  /// 満杯の辞書で最初の結合が失敗しても、容量を増やさない。
  func test_dictionary_merge_throwingCombineDoesNotGrowCapacity() {
    enum Failure: Error { case stop }
    var dictionary = RedBlackTreeDictionary<Int, Int>(minimumCapacity: 8)
    let capacity = dictionary.capacity
    for i in 0..<capacity { dictionary[i] = i }
    let other: RedBlackTreeDictionary<Int, Int> = [1: 10]

    XCTAssertThrowsError(try dictionary.merge(other) { _, _ in throw Failure.stop })
    XCTAssertEqual(dictionary.capacity, capacity)
  }

  func test_set_mergeMultiSet_duplicatesOnlyKeepsSharedStorage() {
    var original = RedBlackTreeSet<Int>(minimumCapacity: 8)
    let capacity = original.capacity
    for i in 0..<capacity { original.insert(i) }
    var copy = original

    copy.merge(RedBlackTreeMultiSet([0, 0, 1, 1]))

    XCTAssertTrue(copy.isTriviallyIdentical(to: original))
    XCTAssertEqual(copy.capacity, capacity)
  }

  func test_set_mergingMultiSet_keepsFirstEquivalentElementWithoutGrowingCapacity() {
    struct Item: Comparable {
      let key: Int
      let id: Int
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.key < rhs.key }
    }
    var original = RedBlackTreeSet<Item>(minimumCapacity: 8)
    let capacity = original.capacity
    for i in 0..<(capacity - 1) { original.insert(Item(key: 2 * i, id: i)) }
    let other = RedBlackTreeMultiSet([1, 1, 1, 2, 2].enumerated().map {
      Item(key: $0.element, id: $0.offset + 10)
    })

    let result = original.merging(other)

    XCTAssertEqual(result.count, capacity)
    XCTAssertEqual(result.capacity, capacity)
    XCTAssertEqual(result.first { $0.key == 1 }?.id, other.first?.id)
    XCTAssertEqual(result.first { $0.key == 2 }?.id, 1)
    XCTAssertEqual(original.count, capacity - 1)
  }

  func test_set_mergeSequence_duplicatesOnlyKeepsSharedStorage() {
    var original = RedBlackTreeSet<Int>(minimumCapacity: 8)
    let capacity = original.capacity
    for i in 0..<capacity { original.insert(i) }
    var copy = original

    copy.merge([1, 0, 1])

    XCTAssertTrue(copy.isTriviallyIdentical(to: original))
    XCTAssertEqual(copy.capacity, capacity)
  }

  func test_set_mergeSequence_trailingDuplicatesDoNotGrowCapacity() {
    var set = RedBlackTreeSet<Int>(minimumCapacity: 8)
    let capacity = set.capacity
    for i in 0..<(capacity - 2) { set.insert(2 * i) }

    set.merge([2, 1, 2 * capacity, 1, 0])

    XCTAssertEqual(set.capacity, capacity)
    XCTAssertEqual(set.count, capacity)
    XCTAssertTrue(set.contains(1))
    XCTAssertTrue(set.contains(2 * capacity))
  }

  func test_dictionary_mergeSequence_existingKeysDoNotGrowCapacity() {
    var dictionary = RedBlackTreeDictionary<Int, Int>(minimumCapacity: 8)
    let capacity = dictionary.capacity
    for i in 0..<capacity { dictionary[i] = i }

    dictionary.merge([(1, 2), (0, 4), (1, 3)]) { $0 * 10 + $1 }

    XCTAssertEqual(dictionary[1], 123)
    XCTAssertEqual(dictionary[0], 4)
    XCTAssertEqual(dictionary.capacity, capacity)
  }

  func test_dictionary_merge_throwingOnFirstPairKeepsSharedStorage() {
    enum Failure: Error { case stop }
    let original: RedBlackTreeDictionary<Int, Int> = [1: 10, 3: 30]
    let other: RedBlackTreeDictionary<Int, Int> = [1: 2, 2: 4]
    var copy = original

    XCTAssertThrowsError(try copy.merge(other) { _, _ in throw Failure.stop })

    XCTAssertTrue(copy.isTriviallyIdentical(to: original))
  }

  func test_dictionary_merge_sharedFirstCollisionCombinesOnceAndContinues() {
    let original: RedBlackTreeDictionary<Int, Int> = [1: 10, 3: 30]
    let other: RedBlackTreeDictionary<Int, Int> = [1: 2, 2: 4, 3: 6]
    var copy = original

    copy.merge(other, uniquingKeysWith: -)

    XCTAssertEqual(copy, [1: 8, 2: 4, 3: 24])
    XCTAssertEqual(original, [1: 10, 3: 30])
  }

  
  func testHoge() throws {
    var set = RedBlackTreeSet([2,4])
    let i = set.find(4)
    let j = set.find(2)
    XCTAssertFalse(set.containsSubrange(i..<j))
    XCTAssertFalse(set.containsSubrange(set.find(4)...set.find(2)))
    set.insert(3)
    XCTAssertFalse(set.containsSubrange(i..<j))
    XCTAssertFalse(set.containsSubrange(i...j))  // false
  }

  #if DEBUG
  func test_indexFromBranchOnly_isMissingInOriginal() {
    var original = RedBlackTreeSet<Int>(minimumCapacity: 9)
    original.insert(0)
    var branch = original
    branch.insert(1)
    let index = branch.find(1)

    XCTAssertTrue(branch.isElement(at: index))
    XCTAssertFalse(original.isElement(at: index))
    XCTAssertEqual(original.__tree_.__purified_(index).error, .missing)
  }

  func test_eraseReversedRange_throwsInvalidRangeWithoutRemovingElements() {
    var set: RedBlackTreeSet<Int> = [1, 2, 3]
    let range = set.__tree_.__purified_safe_(set.find(3)..<set.find(1)).relative(to: set.__tree_)

    XCTAssertThrowsError(try set.__tree_.___erase_range_with_many_care(_range: range)) {
      XCTAssertEqual($0 as? SealError, .invalidRange)
    }
    XCTAssertEqual(Array(set), [1, 2, 3])
  }

  func test_eraseWhereReversedRange_returnsInvalidRangeBeforeEvaluatingPredicate() {
    var set: RedBlackTreeSet<Int> = [1, 2, 3]
    let range = set.__tree_.__purified_safe_(set.find(3)..<set.find(1)).relative(to: set.__tree_)

    let result = set.__tree_.___erase_validate_range_if_with_many_care(range) { _ in
      XCTFail("逆順の範囲では述語を評価しない")
      return true
    }
    XCTAssertEqual(result.error, .invalidRange)
    XCTAssertEqual(Array(set), [1, 2, 3])
  }
  #endif

  func test_set_eraseConcreteRange_rethrowsAfterFirstMatch() {
    struct Stop: Error {}
    var set: RedBlackTreeSet<Int> = [0, 2, 8, 10]
    let range: RedBlackTreeSet<Int>.IndexRange = set.equalRange(2)
    set.insert(4)
    set.insert(6)
    let original = set
    var visited: [Int] = []

    XCTAssertThrowsError(try set.erase(range) { value in
      visited.append(value)
      if value == 4 { throw Stop() }
      return true
    }) { XCTAssertTrue($0 is Stop) }

    XCTAssertEqual(visited, [2, 4])
    XCTAssertEqual(Array(set).filter { $0 < 2 || $0 >= 8 }, [0, 8, 10])
    XCTAssertEqual(Array(original), [0, 2, 4, 6, 8, 10])
  }

  func test_multiMap_standaloneValuesRemainUsableAfterThrow() {
    struct Stop: Error {}
    let original: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (2, 20), (2, 21), (2, 22), (3, 30)]
    var values = original[2]
    var visited: [Int] = []

    XCTAssertThrowsError(try values.erase { value in
      visited.append(value)
      if value == 21 { throw Stop() }
      return true
    }) { XCTAssertTrue($0 is Stop) }

    XCTAssertEqual(visited, [20, 21])
    let remaining = Array(values)
    XCTAssertEqual(remaining, [20, 21, 22].filter { remaining.contains($0) })
    XCTAssertEqual(values.count, remaining.count)
    XCTAssertEqual(values.first, remaining.first)
    XCTAssertEqual(values.last, remaining.last)
    XCTAssertEqual(Array(values), remaining)
    values.erase { _ in true }
    XCTAssertTrue(values.isEmpty)
    XCTAssertEqual(values.startIndex, values.endIndex)
    XCTAssertEqual(original.map(\.key), [1, 2, 2, 2, 3])
    XCTAssertEqual(original.map(\.value), [10, 20, 21, 22, 30])
  }

  func test_dictionary_merge_stopsAtSecondCollisionAndRemainsUsable() {
    final class Box {}
    struct Stop: Error {}
    let left = [0, 2, 4].map { ($0, Box()) }
    let right = (0...5).map { ($0, Box()) }
    let original = RedBlackTreeDictionary(uniqueKeysWithValues: left)
    let other = RedBlackTreeDictionary(uniqueKeysWithValues: right)

    for useSequence in [false, true] {
      var copy = original
      var calls = 0
      func combine(_ old: Box, _ new: Box) throws -> Box {
        calls += 1
        if calls == 2 { throw Stop() }
        return Box()
      }

      if useSequence {
        XCTAssertThrowsError(try copy.merge(right, uniquingKeysWith: combine)) {
          XCTAssertTrue($0 is Stop)
        }
      } else {
        XCTAssertThrowsError(try copy.merge(other, uniquingKeysWith: combine)) {
          XCTAssertTrue($0 is Stop)
        }
      }

      XCTAssertEqual(calls, 2)
      let keys = copy.map(\.key)
      XCTAssertEqual(copy.count, keys.count)
      let added = Box()
      copy[6] = added
      XCTAssertTrue(copy.removeValue(forKey: 6) === added)
      XCTAssertEqual(copy.map(\.key), keys)
      XCTAssertEqual(copy.count, keys.count)
      XCTAssertTrue(original.elementsEqual(left) { $0.key == $1.0 && $0.value === $1.1 })
      XCTAssertTrue(other.elementsEqual(right) { $0.key == $1.0 && $0.value === $1.1 })
    }
  }

  func test_dictionary_merging_releasesIntermediateValueOnSecondCollision() {
    final class Box {}
    struct Stop: Error {}
    let left = [0, 2, 4].map { ($0, Box()) }
    let right = (0...5).map { ($0, Box()) }
    let original = RedBlackTreeDictionary(uniqueKeysWithValues: left)
    let other = RedBlackTreeDictionary(uniqueKeysWithValues: right)

    for useSequence in [false, true] {
      weak var intermediate: Box?
      var calls = 0
      func combine(_ old: Box, _ new: Box) throws -> Box {
        calls += 1
        if calls == 2 { throw Stop() }
        let value = Box()
        intermediate = value
        return value
      }

      if useSequence {
        XCTAssertThrowsError(try original.merging(right, uniquingKeysWith: combine)) {
          XCTAssertTrue($0 is Stop)
        }
      } else {
        XCTAssertThrowsError(try original.merging(other, uniquingKeysWith: combine)) {
          XCTAssertTrue($0 is Stop)
        }
      }

      XCTAssertEqual(calls, 2)
      XCTAssertNil(intermediate)
      XCTAssertTrue(original.elementsEqual(left) { $0.key == $1.0 && $0.value === $1.1 })
      XCTAssertTrue(other.elementsEqual(right) { $0.key == $1.0 && $0.value === $1.1 })
    }
  }

  func test_multiSet_differences_cancelEqualMultiplicities() {
    let lhs = RedBlackTreeMultiSet([1, 1, 1, 2, 2, 3])
    let rhs = RedBlackTreeMultiSet([1, 2, 2, 3, 3, 3])

    XCTAssertEqual(Array(lhs.difference(rhs)), [1, 1])
    XCTAssertEqual(Array(lhs.symmetricDifference(rhs)), [1, 1, 3, 3])

    var difference = lhs
    difference.formDifference(rhs)
    XCTAssertEqual(Array(difference), [1, 1])

    var symmetricDifference = lhs
    symmetricDifference.formSymmetricDifference(rhs)
    XCTAssertEqual(Array(symmetricDifference), [1, 1, 3, 3])

    XCTAssertEqual(Array(lhs), [1, 1, 1, 2, 2, 3])
    XCTAssertEqual(Array(rhs), [1, 2, 2, 3, 3, 3])
  }

  func test_multiSet_equalRange_missingKeyIsEmptyAtInsertionPosition() {
    let set = RedBlackTreeMultiSet([10, 10, 20, 20])
    let position = set.index(set.startIndex, offsetBy: 2)
    let view = set[set.equalRange(15)]

    XCTAssertEqual(view.startIndex, position)
    XCTAssertEqual(view.endIndex, position)
  }

  func test_dictionary_storedNilIsDistinctFromMissingKeyOnUpdateAndRemoval() {
    for useHint in [false, true] {
      var dictionary = RedBlackTreeDictionary<Int, Int?>()
      func update(_ value: Int?) -> Int?? {
        if useHint {
          return dictionary.updateValue(value, forKey: 1, hint: dictionary.endIndex)
        }
        return dictionary.updateValue(value, forKey: 1)
      }

      XCTAssertEqual(update(nil), .none)
      XCTAssertEqual(update(7), .some(.none))
      XCTAssertEqual(update(nil), .some(.some(7)))
      XCTAssertEqual(dictionary.removeValue(forKey: 1), .some(.none))
      XCTAssertEqual(dictionary.removeValue(forKey: 1), .none)
    }
  }

  func test_collections_encodeInSortedOrder() throws {
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    let set = RedBlackTreeSet([2, 1])
    let multiset = RedBlackTreeMultiSet([2, 1, 1])
    let dictionary: RedBlackTreeDictionary<Int, Int> = [2: 20, 1: 10]
    let map: RedBlackTreeMultiMap<Int, Int> = [(2, 20), (1, 10), (1, 11)]

    XCTAssertEqual(try decoder.decode([Int].self, from: encoder.encode(set)), [1, 2])
    XCTAssertEqual(try decoder.decode([Int].self, from: encoder.encode(multiset)), [1, 1, 2])
    XCTAssertEqual(
      try decoder.decode([[Int]].self, from: encoder.encode(dictionary)),
      [[1, 10], [2, 20]]
    )
    XCTAssertEqual(
      try decoder.decode([[Int]].self, from: encoder.encode(map)),
      [[1, 10], [1, 11], [2, 20]]
    )
  }

  func test_multiMap_insert_returnsNewPairForExistingKey() {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "a")]

    let pair = map.insert((1, "b"))
    XCTAssertTrue(pair.inserted)
    XCTAssertEqual(pair.memberAfterInsert.key, 1)
    XCTAssertEqual(pair.memberAfterInsert.value, "b")

    let labeled = map.insert(key: 1, value: "c")
    XCTAssertTrue(labeled.inserted)
    XCTAssertEqual(labeled.memberAfterInsert.key, 1)
    XCTAssertEqual(labeled.memberAfterInsert.value, "c")
    XCTAssertEqual(Array(map[1]), ["a", "b", "c"])
  }

  func test_valueRangeSubscripts_duplicateUpperBound() {
    let set = RedBlackTreeMultiSet([1, 2, 2, 3])
    XCTAssertEqual(Array(set[1 ..< 2]), [1])
    XCTAssertEqual(Array(set[1 ... 2]), [1, 2, 2])

    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c"), (3, "d")]
    XCTAssertEqual(map[1 ..< 2].map(\.value), ["a"])
    XCTAssertEqual(map[1 ... 2].map(\.value), ["a", "b", "c"])
  }

  func test_multiMap_eraseBound_removesSelectedOccurrence() {
    let original: RedBlackTreeMultiMap<Int, String> = [(0, "a"), (1, "b"), (1, "c"), (2, "d")]
    var map = original

    let last = map.erase(.upperBound(1).before)
    XCTAssertEqual(last?.key, 1)
    XCTAssertEqual(last?.value, "c")
    XCTAssertEqual(map.map(\.value), ["a", "b", "d"])

    let first = map.erase(.first(1))
    XCTAssertEqual(first?.key, 1)
    XCTAssertEqual(first?.value, "b")
    XCTAssertEqual(map.map(\.value), ["a", "d"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
  }

  func test_multiMap_keyGroupEnd_canBeParentElement() {
    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c"), (3, "d")]
    let values = map[2]
    let next = map.lowerBound(3)

    XCTAssertTrue(map.isElement(at: next))
    XCTAssertTrue(values.isEnd(next))
    XCTAssertFalse(values.isElement(at: next))
    XCTAssertFalse(values.isEnd(map.endIndex))
    XCTAssertFalse(values.isElement(at: map.startIndex))
  }

  func test_rangeViews_sharingOneEndpoint_compareByContents() {
    func check<View: Comparable>(_ prefix: View, _ whole: View, _ suffix: View) {
      XCTAssertNotEqual(prefix, whole)
      XCTAssertLessThan(prefix, whole)
      XCTAssertNotEqual(whole, suffix)
      XCTAssertLessThan(whole, suffix)
    }

    let set = RedBlackTreeSet([1, 2, 3])
    check(set[..<set.find(3)], set[...], set[set.find(2)...])

    let dictionary: RedBlackTreeDictionary<Int, Int> = [1: 10, 2: 20, 3: 30]
    check(dictionary[..<dictionary.find(3)], dictionary[...], dictionary[dictionary.find(2)...])
  }

  func test_multiSet_popFirst_insideEquivalentGroup_removesFirstMemberOfView() {
    struct Member: Comparable {
      let key: Int
      let label: String
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.key < rhs.key }
    }
    let original = RedBlackTreeMultiSet([
      Member(key: 1, label: "1"), Member(key: 2, label: "2a"),
      Member(key: 2, label: "2b"), Member(key: 2, label: "2c"),
      Member(key: 3, label: "3"),
    ])
    var copy = original
    let lower = copy.index(copy.startIndex, offsetBy: 2)
    let upper = copy.index(before: copy.endIndex)

    let removed = copy[lower ..< upper].popFirst()

    XCTAssertEqual(removed?.label, "2b")
    XCTAssertEqual(copy.map(\.label), ["1", "2a", "2c", "3"])
    XCTAssertEqual(original.map(\.label), ["1", "2a", "2b", "2c", "3"])
  }

  func test_rangeViews_removeAllWhere_removesOnlyMatchesWithinBounds() {
    var set = RedBlackTreeSet([0, 2, 3, 4, 6])
    let range = set.find(2) ..< set.find(6)
    set[range].removeAll { $0.isMultiple(of: 2) }
    XCTAssertEqual(Array(set), [0, 3, 6])

    var dictionary: RedBlackTreeDictionary<Int, Int> = [1: 0, 2: 0, 3: 1, 4: 0, 5: 0]
    let bounds = dictionary.find(2) ..< dictionary.find(5)
    dictionary[bounds].removeAll { $0.value == 0 }
    XCTAssertEqual(dictionary, [1: 0, 3: 1, 5: 0])
  }

  func test_multiMap_removeAllWhere_keepsMatchesOutsideKeyGroup() {
    let original: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (2, 0), (2, 1), (2, 0), (3, 0)]
    var map = original

    map[2].removeAll { $0 == 0 }

    XCTAssertEqual(map.map(\.key), [1, 2, 3])
    XCTAssertEqual(map.map(\.value), [0, 1, 0])
    XCTAssertEqual(original.map(\.key), [1, 2, 2, 2, 3])
    XCTAssertEqual(original.map(\.value), [0, 0, 1, 0, 0])
  }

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

  func test_sortedKeysWithValues_acceptsSinglePassInput() {
    let dictionary = RedBlackTreeDictionary(
      sortedKeysWithValues: SinglePassSequence([(1, "a"), (3, "c")])
    )
    XCTAssertEqual(dictionary.map(\.key), [1, 3])
    XCTAssertEqual(dictionary.map(\.value), ["a", "c"])

    let map = RedBlackTreeMultiMap(
      sortedKeysWithValues: SinglePassSequence([(1, "a"), (1, "b"), (3, "c")])
    )
    XCTAssertEqual(map.map(\.key), [1, 1, 3])
    XCTAssertEqual(map.map(\.value), ["a", "b", "c"])
  }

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

  func test_multiMap_lessThan_commonPrefixAndFirstDifferingKey() {
    let prefix: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (1, 9)]
    let lhs: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (1, 9), (3, 0)]
    let rhs: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (2, 1)]

    XCTAssertTrue(prefix < lhs)
    XCTAssertFalse(lhs < prefix)
    XCTAssertTrue(lhs < rhs)
    XCTAssertFalse(rhs < lhs)
  }

  func test_decodingPairs_distinguishesNullValueFromMissingValue() throws {
    typealias DictionaryType = RedBlackTreeDictionary<Int, Int?>
    typealias MultiMap = RedBlackTreeMultiMap<Int, Int?>
    let decoder = JSONDecoder()
    let data = Data("[[1,10],[2,null],[3,30]]".utf8)
    let dictionary = try decoder.decode(DictionaryType.self, from: data)
    let map = try decoder.decode(MultiMap.self, from: data)

    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
    XCTAssertEqual(dictionary.map(\.value), [10, nil, 30])
    XCTAssertEqual(map.map(\.key), [1, 2, 3])
    XCTAssertEqual(map.map(\.value), [10, nil, 30])

    for pair in ["[2]", "[]"] {
      let incomplete = Data("[[1,10],\(pair),[3,30]]".utf8)
      XCTAssertThrowsError(try decoder.decode(DictionaryType.self, from: incomplete))
      XCTAssertThrowsError(try decoder.decode(MultiMap.self, from: incomplete))
    }
  }

  func test_multiMap_iteratorKeepsUnreadPairsAfterErasingKeyGroup() throws {
    var map: RedBlackTreeMultiMap<Int, Int> = [(1, 0), (1, 1), (2, 2)]
    var iterator = map.makeIterator()
    let first = try XCTUnwrap(iterator.next())
    XCTAssertEqual(first.key, 1)
    XCTAssertEqual(first.value, 0)

    XCTAssertEqual(map.eraseMulti(1), 2)

    let second = try XCTUnwrap(iterator.next())
    XCTAssertEqual(second.key, 1)
    XCTAssertEqual(second.value, 1)
    let last = try XCTUnwrap(iterator.next())
    XCTAssertEqual(last.key, 2)
    XCTAssertEqual(last.value, 2)
    XCTAssertNil(iterator.next())
    XCTAssertEqual(map.map(\.key), [2])
    XCTAssertEqual(map.map(\.value), [2])
  }

  func test_dictionary_updateValuePreservesStoredKeyForEquivalentKey() {
    struct Key: Comparable {
      let order: Int
      let label: String
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.order == rhs.order }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.order < rhs.order }
    }
    let original: RedBlackTreeDictionary<Key, Int> = [Key(order: 1, label: "old"): 10]
    let key = Key(order: 1, label: "new")

    for useHint in [false, true] {
      var copy = original
      let previous = useHint
        ? copy.updateValue(99, forKey: key, hint: copy.endIndex)
        : copy.updateValue(99, forKey: key)

      XCTAssertEqual(previous, 10)
      XCTAssertEqual(copy.map(\.key.label), ["old"])
      XCTAssertEqual(copy[key], 99)
      XCTAssertEqual(original.map(\.key.label), ["old"])
      XCTAssertEqual(original[key], 10)
    }
  }

  func test_dictionary_uniquingKeysCombinesWithPreviousResult() {
    let pairs = [(1, 1), (1, 2), (2, 9), (1, 3)]
    let dictionary = RedBlackTreeDictionary(pairs, uniquingKeysWith: { $0 * 10 + $1 })

    XCTAssertEqual(dictionary, [1: 123, 2: 9])
  }

  func test_negativeOffset_stopsAtLimitOnlyWhenCrossingIt() {
    func check<Index: Equatable>(
      _ start: Index,
      after: (Index) -> Index,
      index: (Index, Int, Index) -> Index?,
      formIndex: (inout Index, Int, Index) -> Bool
    ) {
      let limit = after(start)
      let middle = after(limit)
      let last = after(middle)

      XCTAssertEqual(index(last, -1, limit), middle)
      XCTAssertEqual(index(last, -2, limit), limit)
      XCTAssertNil(index(last, -3, limit))
      XCTAssertEqual(index(middle, -1, last), limit)

      var position = last
      XCTAssertTrue(formIndex(&position, -1, limit))
      XCTAssertEqual(position, middle)
      position = last
      XCTAssertTrue(formIndex(&position, -2, limit))
      XCTAssertEqual(position, limit)
      position = last
      XCTAssertFalse(formIndex(&position, -3, limit))
      XCTAssertEqual(position, limit)
      position = middle
      XCTAssertTrue(formIndex(&position, -1, last))
      XCTAssertEqual(position, limit)
    }

    let set = RedBlackTreeSet([0, 1, 2, 3])
    check(
      set.startIndex, after: set.index(after:),
      index: set.index(_:offsetBy:limitedBy:),
      formIndex: set.formIndex(_:offsetBy:limitedBy:)
    )
    let multiset = RedBlackTreeMultiSet([0, 1, 1, 2])
    check(
      multiset.startIndex, after: multiset.index(after:),
      index: multiset.index(_:offsetBy:limitedBy:),
      formIndex: multiset.formIndex(_:offsetBy:limitedBy:)
    )
    let dictionary: RedBlackTreeDictionary<Int, Int> = [0: 0, 1: 1, 2: 2, 3: 3]
    check(
      dictionary.startIndex, after: dictionary.index(after:),
      index: dictionary.index(_:offsetBy:limitedBy:),
      formIndex: dictionary.formIndex(_:offsetBy:limitedBy:)
    )
    let map: RedBlackTreeMultiMap<Int, Int> = [(0, 0), (1, 1), (1, 2), (2, 3)]
    check(
      map.startIndex, after: map.index(after:),
      index: map.index(_:offsetBy:limitedBy:),
      formIndex: map.formIndex(_:offsetBy:limitedBy:)
    )
  }

  func test_multiMap_limitedAdvance_stopsAtSpecifiedOccurrence() {
    let map: RedBlackTreeMultiMap<Int, String> = [(0, "a"), (1, "b"), (1, "c"), (2, "d")]
    let lower = RedBlackTreeBoundExpression.first(1)
    let upper = RedBlackTreeBoundExpression.upperBound(1).before

    XCTAssertEqual(map[lower.advanced(by: 2, limit: upper)]?.value, "c")
    XCTAssertEqual(map[upper.advanced(by: -2, limit: lower)]?.value, "b")
  }

  func test_set_strictInclusion_excludesEqualSets() {
    let set = RedBlackTreeSet([1, 2])
    let equal = RedBlackTreeSet([2, 1, 1])
    let larger = RedBlackTreeSet([1, 2, 3])

    XCTAssertTrue(set.isSubset(of: equal))
    XCTAssertTrue(set.isSuperset(of: equal))
    XCTAssertFalse(set.isStrictSubset(of: equal))
    XCTAssertFalse(set.isStrictSuperset(of: equal))
    XCTAssertTrue(set.isStrictSubset(of: larger))
    XCTAssertTrue(larger.isStrictSuperset(of: set))
  }

  func test_multiSet_removesExtremeOccurrencesWithinEquivalentGroups() {
    struct Member: Comparable {
      let key: Int
      let label: String
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.key < rhs.key }
    }
    let original = RedBlackTreeMultiSet([
      Member(key: 1, label: "a"), Member(key: 1, label: "b"),
      Member(key: 2, label: "c"), Member(key: 2, label: "d"),
    ])

    var popped = original
    XCTAssertEqual(popped.popFirst()?.label, "a")
    XCTAssertEqual(popped.popLast()?.label, "d")
    XCTAssertEqual(popped.map(\.label), ["b", "c"])

    var removed = original
    XCTAssertEqual(removed.removeFirst().label, "a")
    XCTAssertEqual(removed.removeLast().label, "d")
    XCTAssertEqual(removed.map(\.label), ["b", "c"])
    XCTAssertEqual(original.map(\.label), ["a", "b", "c", "d"])
  }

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

  func test_multiMap_selfInsertion_appendsEachEquivalentGroupInOrder() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (2, "c")]
    var map = original
    map.insert(contentsOf: map)

    XCTAssertEqual(map.map(\.key), [1, 1, 1, 1, 2, 2])
    XCTAssertEqual(map.map(\.value), ["a", "b", "a", "b", "c", "c"])
    XCTAssertEqual(original.map(\.key), [1, 1, 2])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c"])
  }

  func test_multiMap_storedNil_isDistinctFromAnEmptyKeyGroup() {
    var map: RedBlackTreeMultiMap<Int, Int?> = [(0, 0), (1, nil), (1, 7), (1, nil), (2, 2)]

    XCTAssertEqual(map[1].first, .some(.none))
    XCTAssertEqual(map[1].last, .some(.none))
    XCTAssertEqual(map[1].popFirst(), .some(.none))
    XCTAssertEqual(map[1].count, 2)
    XCTAssertEqual(map[1].popLast(), .some(.none))
    XCTAssertEqual(map[1].count, 1)
    XCTAssertEqual(map[1].popFirst(), .some(.some(7)))
    XCTAssertTrue(map[1].isEmpty)
    XCTAssertEqual(map[1].first, .none)
    XCTAssertEqual(map[1].last, .none)
    XCTAssertEqual(map[1].popFirst(), .none)
    XCTAssertEqual(map[1].popLast(), .none)
    XCTAssertEqual(map.map(\.key), [0, 2])
    XCTAssertEqual(map.map(\.value), [0, 2])
  }

  func test_multiMap_keyedValues_writeBackMutationBeforeThrow() {
    struct Stop: Error {}
    func changeThenThrow(_ value: inout Int) throws {
      value += 1000
      throw Stop()
    }

    let original: RedBlackTreeMultiMap<Int, Int> = [(0, 0), (1, 1), (1, 2), (1, 3), (2, 4)]
    var copy = original
    let i = copy.index(after: copy.lowerBound(1))
    XCTAssertThrowsError(try changeThenThrow(&copy[1][i]))
    XCTAssertEqual(copy.map(\.key), [0, 1, 1, 1, 2])
    XCTAssertEqual(copy.map(\.value), [0, 1, 1002, 3, 4])
    XCTAssertEqual(original.map(\.value), [0, 1, 2, 3, 4])
  }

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

  func test_multiSet_filter_selectsOnlyTheRequestedEquivalentMember() {
    final class Member: Comparable {
      let key: Int
      init(_ key: Int) { self.key = key }
      static func == (lhs: Member, rhs: Member) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Member, rhs: Member) -> Bool { lhs.key < rhs.key }
    }

    let a = Member(2), b = Member(2), c = Member(2)
    let source = RedBlackTreeMultiSet([a, b, c])
    let result: RedBlackTreeMultiSet<Member> = source.filter { $0 === b }

    XCTAssertEqual(result.count, 1)
    XCTAssertTrue(result.first === b)
    XCTAssertEqual(source.map(ObjectIdentifier.init), [a, b, c].map(ObjectIdentifier.init))
  }

  func test_multiSet_eraseWhere_middleEquivalentMemberInvalidatesOnlyItsIndex() {
    final class Member: Comparable {
      let key: Int
      init(_ key: Int) { self.key = key }
      static func == (lhs: Member, rhs: Member) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Member, rhs: Member) -> Bool { lhs.key < rhs.key }
    }

    let a = Member(2), b = Member(2), c = Member(2)
    let source = RedBlackTreeMultiSet([a, b, c])
    let indices = [
      source.startIndex,
      source.index(after: source.startIndex),
      source.index(before: source.endIndex),
    ]
    var copy = source
    copy.erase { $0 === b }

    XCTAssertEqual(copy.map(ObjectIdentifier.init), [a, c].map(ObjectIdentifier.init))
    XCTAssertEqual(indices.map { copy.isElement(at: $0) }, [true, false, true])
    XCTAssertEqual(source.map(ObjectIdentifier.init), [a, b, c].map(ObjectIdentifier.init))
    XCTAssertTrue(indices.allSatisfy { source.isElement(at: $0) })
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

  func test_multiMap_sameHintKeepsPointingToOriginalPairAcrossInsertions() {
    let source: RedBlackTreeMultiMap<Int, Int> = [(0, 0), (1, 10), (1, 11), (1, 12), (2, 99)]
    let hint = source.index(after: source.lowerBound(1))
    var copy = source
    copy.eraseMulti(0)

    for value in [50, 51] {
      let before = copy
      let previousValues = before.map(\.value)
      let inserted = copy.insert((1, value), hint: hint)
      XCTAssertEqual(copy[inserted].value, value)
      XCTAssertEqual(copy[copy.index(after: inserted)].value, 11)
      XCTAssertEqual(copy[hint].value, 11)
      XCTAssertEqual(before.map(\.value), previousValues)
    }
    XCTAssertEqual(copy.map(\.value), [10, 50, 51, 11, 12, 99])
    XCTAssertEqual(source.map(\.value), [0, 10, 11, 12, 99])
  }

  func test_grouping_preservesRepeatedValuesInInputOrderWithinEachKey() {
    let input = [12, 20, 11, 12, 13]
    let dictionary = RedBlackTreeDictionary(grouping: AnySequence(input), by: { $0 / 10 })
    let map = RedBlackTreeMultiMap(grouping: AnySequence(input), by: { $0 / 10 })

    XCTAssertEqual(dictionary.map(\.key), [1, 2])
    XCTAssertEqual(dictionary.map(\.value), [[12, 11, 12, 13], [20]])
    XCTAssertEqual(map.map(\.key), [1, 1, 1, 1, 2])
    XCTAssertEqual(map.map(\.value), [12, 11, 12, 13, 20])
  }

  func test_partialKeyRanges_includeOrExcludeTheEntireBoundaryGroup() {
    let set: RedBlackTreeSet = [1, 2, 3]
    XCTAssertEqual(Array(set[2...]), [2, 3])
    XCTAssertEqual(Array(set[..<2]), [1])
    XCTAssertEqual(Array(set[...2]), [1, 2])

    let multiset: RedBlackTreeMultiSet = [1, 2, 2, 3]
    XCTAssertEqual(Array(multiset[2...]), [2, 2, 3])
    XCTAssertEqual(Array(multiset[..<2]), [1])
    XCTAssertEqual(Array(multiset[...2]), [1, 2, 2])

    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c"), (3, "d")]
    XCTAssertEqual(map[2...].map(\.value), ["b", "c", "d"])
    XCTAssertEqual(map[..<2].map(\.value), ["a"])
    XCTAssertEqual(map[...2].map(\.value), ["a", "b", "c"])
  }

  func test_outsideKeys_findFirstAndLastOccurrences() {
    let set: RedBlackTreeSet = [20]
    XCTAssertEqual(set.firstIndex(after: 10), set.startIndex)
    XCTAssertEqual(set.lastIndex(before: 30), set.startIndex)

    let multiset: RedBlackTreeMultiSet = [20, 20, 20]
    XCTAssertEqual(multiset.firstIndex(of: 20), multiset.startIndex)
    XCTAssertEqual(multiset.count(of: 20), 3)
    XCTAssertEqual(multiset.firstIndex(after: 10), multiset.startIndex)
    XCTAssertEqual(multiset.lastIndex(before: 30), multiset.index(before: multiset.endIndex))

    let map: RedBlackTreeMultiMap<Int, String> = [(20, "a"), (20, "b"), (20, "c")]
    XCTAssertEqual(map.firstIndex(after: 10), map.startIndex)
    XCTAssertEqual(map.firstIndex(after: 10).map { map[$0].value }, "a")
    XCTAssertEqual(map.lastIndex(before: 30).map { map[$0].value }, "c")
  }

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

  func test_multiMap_iteratorsKeepUnreadRangeAfterParentErasesUpperBoundGroup() {
    func makeMap() -> RedBlackTreeMultiMap<Int, String> {
      [(0, "z"), (1, "a"), (1, "b"), (2, "c"), (2, "d"), (3, "e")]
    }

    do {
      var map = makeMap()
      let lower = map.index(after: map.lowerBound(1))
      let upper = map.index(after: map.lowerBound(2))
      var keys = map[lower ..< upper].keys.makeIterator()
      XCTAssertEqual(keys.next(), 1)
      map.eraseMulti(2)
      XCTAssertEqual(keys.next(), 2)
      XCTAssertNil(keys.next())
      XCTAssertEqual(map.map(\.value), ["z", "a", "b", "e"])
    }

    do {
      var map = makeMap()
      let lower = map.index(after: map.lowerBound(1))
      let upper = map.index(after: map.lowerBound(2))
      var values = map[lower ..< upper].values.makeIterator()
      XCTAssertEqual(values.next(), "b")
      map.eraseMulti(2)
      XCTAssertEqual(values.next(), "c")
      XCTAssertNil(values.next())
      XCTAssertEqual(map.map(\.value), ["z", "a", "b", "e"])
    }
  }

  func test_multiMap_indexInserting_returnsNewOccurrenceBeforeNextKey() {
    var map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (3, "z")]
    let result = map.index(inserting: (1, "b"))

    XCTAssertTrue(result.inserted)
    XCTAssertEqual(map[result.index].value, "b")
    XCTAssertEqual(map.map(\.value), ["a", "b", "z"])
  }

  func test_multiMap_singleClosedRangeRemovesOnlyTheMiddleOccurrence() {
    let original: RedBlackTreeMultiMap<Int, String> = [(2, "a"), (2, "b"), (2, "c")]
    let i = original.index(after: original.startIndex)
    var copy = original
    copy.removeSubrange(i...i)

    XCTAssertEqual(copy.map(\.value), ["a", "c"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c"])
  }

  func test_set_mergeSequence_keepsExistingMembersBeforeAndAfterFirstInsertion() {
    struct Member: Comparable {
      let key: Int
      let label: String
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.key < rhs.key }
    }

    let original: RedBlackTreeSet<Member> = [
      Member(key: 1, label: "1a"), Member(key: 3, label: "3a"),
    ]
    let input = [
      Member(key: 1, label: "1b"), Member(key: 2, label: "2b"), Member(key: 3, label: "3b"),
    ]
    var copy = original
    copy.merge(SinglePassSequence(input))
    let result = original.merging(SinglePassSequence(input))

    XCTAssertEqual(copy.map(\.label), ["1a", "2b", "3a"])
    XCTAssertEqual(result.map(\.label), ["1a", "2b", "3a"])
    XCTAssertEqual(original.map(\.label), ["1a", "3a"])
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

  func test_dictionary_swapAtUsesIndicesFromBeforeAndAfterCopy() throws {
    let original: RedBlackTreeDictionary<Int, Int> = [1: 10, 2: 20, 3: 30]
    let oldIndex = try XCTUnwrap(original.index(forKey: 2))
    var copy = original
    copy.removeValue(forKey: 1)
    copy[4] = 40
    let newIndex = try XCTUnwrap(copy.index(forKey: 4))
    let beforeSwap = copy
    copy.values.swapAt(oldIndex, newIndex)

    XCTAssertEqual(copy.map(\.key), [2, 3, 4])
    XCTAssertEqual(copy.map(\.value), [40, 30, 20])
    XCTAssertEqual(original.map(\.value), [10, 20, 30])
    XCTAssertEqual(beforeSwap.map(\.value), [20, 30, 40])
  }

  func test_dictionary_nilTransformResultIsKeptOnlyByMapValues() {
    let original: RedBlackTreeDictionary = [1: 10, 2: 20, 3: 30]
    func transform(_ value: Int) -> Int? { value == 20 ? nil : value + 1 }

    let mapped = original.mapValues(transform)
    let compacted = original.compactMapValues(transform)

    XCTAssertEqual(mapped.map(\.key), [1, 2, 3])
    XCTAssertEqual(mapped.map(\.value), [11, nil, 31])
    XCTAssertEqual(compacted.map(\.key), [1, 3])
    XCTAssertEqual(compacted.map(\.value), [11, 31])
    XCTAssertEqual(original.map(\.value), [10, 20, 30])
  }

  private struct LabeledKey: Comparable, Hashable {
    let order: Int
    let label: String
    func hash(into hasher: inout Hasher) { hasher.combine(order) }
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.order == rhs.order }
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.order < rhs.order }
  }

  func test_multiMap_compactMapValues_retainedPairKeepsItsOwnKey() {
    let map: RedBlackTreeMultiMap<LabeledKey, Int> = [
      (LabeledKey(order: 1, label: "a"), 10), (LabeledKey(order: 1, label: "b"), 20),
    ]

    let result = map.compactMapValues { $0 == 10 ? nil : $0 * 2 }

    XCTAssertEqual(result.map(\.key.label), ["b"])
    XCTAssertEqual(result.map(\.value), [40])
  }

  func test_multiSet_eraseBoundRange_insideEquivalentGroupVisitsOnlySelectedMembers() {
    let a = LabeledKey(order: 1, label: "a")
    let original = RedBlackTreeMultiSet([
      a, LabeledKey(order: 1, label: "b"), LabeledKey(order: 1, label: "c"),
      LabeledKey(order: 1, label: "d"),
    ])
    var copy = original
    var visited: [String] = []

    copy.erase(lowerBound(a).after ..< upperBound(a).before) {
      visited.append($0.label)
      return $0.label != "c"
    }

    XCTAssertEqual(visited, ["b", "c"])
    XCTAssertEqual(copy.map(\.label), ["a", "c", "d"])
    XCTAssertEqual(original.map(\.label), ["a", "b", "c", "d"])
  }

  func test_dictionary_selfMergeCombinesEachKeyOnce() {
    let original: RedBlackTreeDictionary = [1: 2, 2: 3]

    for useMutatingMerge in [true, false] {
      var calls: [[Int]] = []
      func combine(_ old: Int, _ new: Int) -> Int {
        calls.append([old, new])
        return old + new
      }

      var result = original
      if useMutatingMerge {
        result.merge(result, uniquingKeysWith: combine)
      } else {
        result = original.merging(original, uniquingKeysWith: combine)
      }

      XCTAssertEqual(calls.sorted { $0[0] < $1[0] }, [[2, 2], [3, 3]])
      XCTAssertEqual(result, [1: 4, 2: 6])
      XCTAssertEqual(original, [1: 2, 2: 3])
    }
  }

  func test_dictionary_nilCombineResultBecomesExistingValueForNextCollision() {
    let original: RedBlackTreeDictionary<Int, Int?> = [1: 10]

    for useMutatingMerge in [true, false] {
      let input = SinglePassSequence<(Int, Int?)>([(1, 1), (2, nil), (1, 2)])
      var oldValues: [Int?] = []
      var newValues: [Int?] = []
      func combine(_ old: Int?, _ new: Int?) -> Int? {
        oldValues.append(old)
        newValues.append(new)
        return nil
      }

      var result = original
      if useMutatingMerge {
        result.merge(input, uniquingKeysWith: combine)
      } else {
        result = original.merging(input, uniquingKeysWith: combine)
      }

      XCTAssertEqual(oldValues, [10, nil])
      XCTAssertEqual(newValues, [1, 2])
      XCTAssertEqual(result.map(\.key), [1, 2])
      XCTAssertEqual(result.map(\.value), [nil, nil])
      XCTAssertEqual(original, [1: 10])
    }
  }

  func test_multiMap_eraseViewReturnsNextEquivalentOccurrence() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c")]
    let lower = original.index(after: original.startIndex)
    let upper = original.index(after: lower)
    var copy = original

    let next = copy[lower ..< upper].erase()

    XCTAssertEqual(next, copy.index(after: copy.startIndex))
    XCTAssertEqual(copy.map(\.value), ["a", "c"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c"])
  }

  func test_dictionary_duplicateHintInsertionKeepsOriginalKeyAndValue() {
    var dictionary: RedBlackTreeDictionary<LabeledKey, Int> = [
      LabeledKey(order: 1, label: "1a"): 10,
      LabeledKey(order: 2, label: "2a"): 20,
    ]

    let result = dictionary.insert(
      key: LabeledKey(order: 1, label: "1b"),
      value: 99,
      hint: dictionary.endIndex
    )

    XCTAssertFalse(result.inserted)
    XCTAssertEqual(dictionary[result.indexAfterInsert].key.label, "1a")
    XCTAssertEqual(dictionary[result.indexAfterInsert].value, 10)
    XCTAssertEqual(dictionary.map(\.key.label), ["1a", "2a"])
  }

  func test_dictionaryAndMultiMap_encodeNilAsSecondPairElement() throws {
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    let dictionary: RedBlackTreeDictionary<Int, Int?> = [2: 20, 1: nil]
    let map: RedBlackTreeMultiMap<Int, Int?> = [(2, 20), (1, nil), (1, 10)]

    XCTAssertEqual(
      try decoder.decode([[Int?]].self, from: encoder.encode(dictionary)),
      [[1, nil], [2, 20]]
    )
    XCTAssertEqual(
      try decoder.decode([[Int?]].self, from: encoder.encode(map)),
      [[1, nil], [1, 10], [2, 20]]
    )
  }

  func test_collections_encodeThrowsForInfinityWhenEncoderRejectsIt() {
    let encoder = JSONEncoder()
    encoder.nonConformingFloatEncodingStrategy = .throw
    let set: RedBlackTreeSet<Double> = [1, .infinity]
    let multiset: RedBlackTreeMultiSet<Double> = [1, 1, .infinity]
    let dictionary: RedBlackTreeDictionary<Int, Double> = [1: 10, 2: .infinity, 3: 30]
    let map: RedBlackTreeMultiMap<Int, Double> = [(1, 10), (1, .infinity), (2, 30)]

    XCTAssertThrowsError(try encoder.encode(set))
    XCTAssertThrowsError(try encoder.encode(multiset))
    XCTAssertThrowsError(try encoder.encode(dictionary))
    XCTAssertThrowsError(try encoder.encode(map))
  }

  func test_multiMap_savedRangesExpireWhenOnlyTheirUpperBoundIsRemoved() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (2, "c"), (3, "d")]
    let range = original.equalRange(1)
    let lower = original.lowerBound(1)
    let bounds = lower ..< original.lowerBound(2)
    var copy = original
    copy.eraseMulti(2)

    func checkRanges() {
      XCTAssertFalse(copy.containsSubrange(range))
      XCTAssertFalse(copy.containsSubrange(bounds))
      XCTAssertTrue(copy.isElement(at: lower))
      XCTAssertTrue(copy.containsSubrange(copy.equalRange(1)))
      XCTAssertEqual(Array(copy[1]), ["a", "b"])
    }

    checkRanges()
    copy.insert((2, "new"))
    checkRanges()
    XCTAssertTrue(original.containsSubrange(range))
    XCTAssertTrue(original.containsSubrange(bounds))
  }

  func test_multiMap_oldLimitStopsAtTheSameOccurrenceAfterInsertion() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (2, "c")]
    let limit = original.index(after: original.startIndex)
    var copy = original
    copy.insert((0, "z"))

    let start = copy.startIndex
    let reached = copy.index(start, offsetBy: 2, limitedBy: limit)
    XCTAssertEqual(reached.map { copy[$0].value }, "b")
    XCTAssertNil(copy.index(start, offsetBy: 3, limitedBy: limit))
    var position = start
    XCTAssertFalse(copy.formIndex(&position, offsetBy: 3, limitedBy: limit))
    XCTAssertEqual(copy[position].value, "b")
  }

  func test_selfDifferenceAndSymmetricDifferenceEmptyTheCopy() {
    let set: RedBlackTreeSet = [1, 2]
    var difference = set
    var symmetric = set
    difference.formDifference(difference)
    symmetric.formSymmetricDifference(symmetric)
    XCTAssertTrue(difference.isEmpty)
    XCTAssertTrue(symmetric.isEmpty)
    XCTAssertEqual(Array(set), [1, 2])

    let multiset: RedBlackTreeMultiSet = [1, 1, 2]
    var multiDifference = multiset
    var multiSymmetric = multiset
    multiDifference.formDifference(multiDifference)
    multiSymmetric.formSymmetricDifference(multiSymmetric)
    XCTAssertTrue(multiDifference.isEmpty)
    XCTAssertTrue(multiSymmetric.isEmpty)
    XCTAssertEqual(Array(multiset), [1, 1, 2])
  }

  func test_multiMap_keyGroupIteratorDistinguishesNilFromEnd() {
    let map: RedBlackTreeMultiMap<Int, Int?> = [(0, 0), (1, nil), (1, 7), (1, nil), (2, 100)]
    var iterator = map[1].makeIterator()

    XCTAssertEqual(iterator.next(), .some(.none))
    XCTAssertEqual(iterator.next(), .some(.some(7)))
    XCTAssertEqual(iterator.next(), .some(.none))
    XCTAssertEqual(iterator.next(), .none)
    XCTAssertEqual(iterator.next(), .none)
  }

  func test_partialViews_sortedAndReversedRespectPositionsWithinEquivalentGroup() {
    let map: RedBlackTreeMultiMap<Int, Int> = [(0, 0), (1, 4), (1, 3), (1, 2), (1, 1), (2, 0)]
    let lower = map.index(after: map.lowerBound(1))
    let upper = map.index(before: map.upperBound(1))
    let view = map[lower ..< upper]
    let sorted = view.sorted()
    XCTAssertEqual(sorted.map(\.key), [1, 1])
    XCTAssertEqual(sorted.map(\.value), [3, 2])
    XCTAssertEqual(view.reversed().map(\.value), [2, 3])

    let set = RedBlackTreeMultiSet(["d", "c", "b", "a"].map { LabeledKey(order: 1, label: $0) })
    let middle = set[set.index(after: set.startIndex) ..< set.index(before: set.endIndex)]
    XCTAssertEqual(middle.sorted().map(\.label), ["c", "b"])
    XCTAssertEqual(middle.reversed().map(\.label), ["b", "c"])
  }

  func test_emptyRangesAreValidSubranges() {
    let set = RedBlackTreeSet<Int>()
    XCTAssertTrue(set.containsSubrange(...))
    XCTAssertTrue(set.containsSubrange(set.equalRange(1)))
    XCTAssertTrue(set.containsSubrange(set.endIndex ..< set.endIndex))

    let multiset = RedBlackTreeMultiSet<Int>()
    XCTAssertTrue(multiset.containsSubrange(...))
    XCTAssertTrue(multiset.containsSubrange(multiset.equalRange(1)))
    XCTAssertTrue(multiset.containsSubrange(multiset.endIndex ..< multiset.endIndex))

    let dictionary = RedBlackTreeDictionary<Int, Int>()
    XCTAssertTrue(dictionary.containsSubrange(...))
    XCTAssertTrue(dictionary.containsSubrange(dictionary.equalRange(1)))
    XCTAssertTrue(dictionary.containsSubrange(dictionary.endIndex ..< dictionary.endIndex))

    let map = RedBlackTreeMultiMap<Int, Int>()
    XCTAssertTrue(map.containsSubrange(...))
    XCTAssertTrue(map.containsSubrange(map.equalRange(1)))
    XCTAssertTrue(map.containsSubrange(map.endIndex ..< map.endIndex))

    let nonempty: RedBlackTreeSet = [1, 3]
    XCTAssertTrue(nonempty.containsSubrange(nonempty.equalRange(2)))
  }

  func test_rangeDirectionMattersWithinEquivalentGroup() {
    let set: RedBlackTreeMultiSet = [1, 1]
    let second = set.index(after: set.startIndex)
    XCTAssertTrue(set.containsSubrange(set.startIndex ..< second))
    XCTAssertFalse(set.containsSubrange(second ..< set.startIndex))

    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b")]
    let last = map.index(after: map.startIndex)
    XCTAssertTrue(map.containsSubrange(map.startIndex ..< last))
    XCTAssertFalse(map.containsSubrange(last ..< map.startIndex))
  }

  func test_unlimitedNegativeOffsetMovesBackTwoPositionsFromEnd() {
    func check<Index: Equatable>(
      _ end: Index,
      before: (Index) -> Index,
      formIndex: (inout Index, Int) -> Void
    ) {
      var position = end
      formIndex(&position, -2)
      XCTAssertEqual(position, before(before(end)))
    }

    let set: RedBlackTreeSet = [1, 2, 3]
    let multiset: RedBlackTreeMultiSet = [1, 2, 2, 3]
    let dictionary: RedBlackTreeDictionary = [1: 1, 2: 2, 3: 3]
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 1), (2, 2), (2, 3), (3, 4)]
    check(set.endIndex, before: set.index(before:), formIndex: set.formIndex(_:offsetBy:))
    check(multiset.endIndex, before: multiset.index(before:), formIndex: multiset.formIndex(_:offsetBy:))
    check(dictionary.endIndex, before: dictionary.index(before:), formIndex: dictionary.formIndex(_:offsetBy:))
    check(map.endIndex, before: map.index(before:), formIndex: map.formIndex(_:offsetBy:))
  }

  func test_multiSet_equivalentExtremesPreserveFirstAndLastOccurrences() {
    var set = RedBlackTreeMultiSet<LabeledKey>()
    for label in ["a", "b", "c"] {
      set.insert(LabeledKey(order: 1, label: label))
    }

    XCTAssertEqual(set.first?.label, "a")
    XCTAssertEqual(set.min()?.label, "a")
    XCTAssertEqual(set.last?.label, "c")
    XCTAssertEqual(set.max()?.label, "c")
  }

  func test_set_differenceKeepsRemainingLeftElementsAfterLastMatch() {
    let lhs: RedBlackTreeSet = [1, 3, 5, 7]
    let rhs: RedBlackTreeSet = [0, 3]
    var copy = lhs
    copy.formDifference(rhs)

    XCTAssertEqual(Array(lhs.difference(rhs)), [1, 5, 7])
    XCTAssertEqual(Array(copy), [1, 5, 7])
    XCTAssertEqual(Array(lhs), [1, 3, 5, 7])
    XCTAssertEqual(Array(rhs), [0, 3])
  }

  func test_set_emptyReceiverTakesRightElementsInUnionAndSymmetricDifference() {
    let empty = RedBlackTreeSet<Int>()
    let rhs: RedBlackTreeSet = [1, 3]
    var union = empty
    var symmetric = empty
    union.formUnion(rhs)
    symmetric.formSymmetricDifference(rhs)

    XCTAssertEqual(Array(union), [1, 3])
    XCTAssertEqual(Array(symmetric), [1, 3])
    XCTAssertTrue(empty.isEmpty)
    XCTAssertEqual(Array(rhs), [1, 3])
  }

  func test_set_missingFirstResolvesToEndWhilePastEndFails() {
    let original: RedBlackTreeSet = [0, 2, 4]
    let missing = RedBlackTreeSet<Int>.Bound.first(1)
    let failed = RedBlackTreeSet<Int>.Bound.end.after
    XCTAssertNil(original[missing])
    XCTAssertNil(original[failed])
    XCTAssertEqual(original[missing.before], 4)
    XCTAssertNil(original[failed.before])

    let full = RedBlackTreeSet<Int>.Bound.start ..< missing
    let invalid = RedBlackTreeSet<Int>.Bound.start ..< failed
    XCTAssertEqual(Array(original[full]), [0, 2, 4])
    XCTAssertTrue(original[invalid].isEmpty)

    var copy = original
    copy.erase(full)
    XCTAssertTrue(copy.isEmpty)
    copy = original
    copy.erase(invalid)
    XCTAssertEqual(Array(copy), [0, 2, 4])

    var visited: [Int] = []
    copy = original
    copy.erase(full) {
      visited.append($0)
      return $0 == 2
    }
    XCTAssertEqual(visited, [0, 2, 4])
    XCTAssertEqual(Array(copy), [0, 4])

    copy = original
    copy.erase(invalid) { _ in
      XCTFail("An invalid range must not visit elements")
      return true
    }
    XCTAssertEqual(Array(copy), [0, 2, 4])
  }

  func test_multiSet_eraseFirstOffsetReturnsSelectedOccurrence() {
    let members = ["a", "b", "c", "d"].map { LabeledKey(order: 1, label: $0) }
    let original = RedBlackTreeMultiSet(members)
    var copy = original

    XCTAssertEqual(copy.erase(.first(members[0]).after)?.label, "b")
    XCTAssertEqual(copy.map(\.label), ["a", "c", "d"])
    XCTAssertEqual(original.map(\.label), ["a", "b", "c", "d"])
  }

  func test_multiMap_boundRangeInsideEquivalentGroupSelectsMiddleOccurrences() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c"), (1, "d")]
    let bounds: RedBlackTreeMultiMap<Int, String>.BoundRangeExpression =
      .first(1).after ..< .upperBound(1).before

    var popped = original
    let removed = popped[bounds].popLast()
    XCTAssertEqual(removed?.key, 1)
    XCTAssertEqual(removed?.value, "c")
    XCTAssertEqual(popped.map(\.value), ["a", "b", "d"])

    var erased = original
    erased.erase(bounds)
    XCTAssertEqual(erased.map(\.value), ["a", "d"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c", "d"])
  }

  func test_set_eraseReturnsSuccessorForEmptyAndNonemptyEqualRanges() {
    var set: RedBlackTreeSet = [1, 3, 5]
    let next = set.erase(set.equalRange(2))
    XCTAssertEqual(next, set.find(3))
    XCTAssertEqual(Array(set), [1, 3, 5])

    let successor = set.erase(set.equalRange(3))
    XCTAssertEqual(successor, set.find(5))
    XCTAssertEqual(Array(set), [1, 5])
  }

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

  func test_multiSet_popOnlyElementFromEitherEndEmptiesCopy() {
    let original: RedBlackTreeMultiSet = [7]
    var front = original
    XCTAssertEqual(front.popFirst(), 7)
    XCTAssertTrue(front.isEmpty)
    XCTAssertNil(front.popFirst())

    var back = original
    XCTAssertEqual(back.popLast(), 7)
    XCTAssertTrue(back.isEmpty)
    XCTAssertNil(back.popLast())
    XCTAssertEqual(Array(original), [7])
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

  func test_multiSet_sharedMiddleUpdatePreservesOccurrenceInBothTrees() {
    let original = RedBlackTreeMultiSet(["a", "b", "c"].map { LabeledKey(order: 1, label: $0) })
    let i = original.index(after: original.startIndex)
    var copy = original
    let old = copy.update(LabeledKey(order: 1, label: "X"), at: i)

    XCTAssertEqual(old.label, "b")
    XCTAssertEqual(copy.map(\.label), ["a", "X", "c"])
    XCTAssertEqual(original.map(\.label), ["a", "b", "c"])
    XCTAssertTrue(copy.isElement(at: i))
    XCTAssertTrue(original.isElement(at: i))
    XCTAssertEqual(copy[i].label, "X")
    XCTAssertEqual(original[i].label, "b")
  }

  func test_multiMap_sharedMiddleUpdatePreservesOccurrenceInBothTrees() {
    let original: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c")]
    let i = original.index(after: original.startIndex)
    var copy = original
    let old = copy.updateValue("X", at: i)

    XCTAssertEqual(old, "b")
    XCTAssertEqual(copy.map(\.value), ["a", "X", "c"])
    XCTAssertEqual(original.map(\.value), ["a", "b", "c"])
    XCTAssertTrue(copy.isElement(at: i))
    XCTAssertTrue(original.isElement(at: i))
    XCTAssertEqual(copy[i].value, "X")
    XCTAssertEqual(original[i].value, "b")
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

  func test_set_mergeSetKeepsLeftMembersOnCollision() {
    let lhs = RedBlackTreeSet([1, 3].map { LabeledKey(order: $0, label: "\($0)a") })
    let rhs = RedBlackTreeSet([1, 2, 3].map { LabeledKey(order: $0, label: "\($0)b") })
    var copy = lhs
    copy.merge(rhs)

    XCTAssertEqual(copy.map(\.label), ["1a", "2b", "3a"])
    XCTAssertEqual(lhs.merging(rhs).map(\.label), ["1a", "2b", "3a"])
    XCTAssertEqual(lhs.map(\.label), ["1a", "3a"])
    XCTAssertEqual(rhs.map(\.label), ["1b", "2b", "3b"])
  }

  func test_multiSet_selfInsertionRepeatsEachGroupInOrder() {
    let original: RedBlackTreeMultiSet<LabeledKey> = [
      LabeledKey(order: 1, label: "a"), LabeledKey(order: 1, label: "b"),
      LabeledKey(order: 2, label: "c"),
    ]
    var copy = original
    copy.insert(contentsOf: copy)
    let result = original.inserting(contentsOf: original)

    let expected = ["a", "b", "a", "b", "c", "c"]
    XCTAssertEqual(copy.map(\.label), expected)
    XCTAssertEqual(result.map(\.label), expected)
    XCTAssertEqual(original.map(\.label), ["a", "b", "c"])
  }

  func test_multiMap_bulkInsertionPreservesIndexOfExistingOccurrence() {
    let original: RedBlackTreeMultiMap<Int, String> = [(2, "a"), (2, "b")]
    let i = original.index(after: original.startIndex)
    let pairs = [(1, "x"), (2, "c")]

    for useSequence in [false, true] {
      var copy = original
      if useSequence {
        copy.insert(contentsOf: SinglePassSequence(pairs))
      } else {
        copy.insert(contentsOf: RedBlackTreeMultiMap(keysWithValues: pairs))
      }

      XCTAssertEqual(copy.map(\.value), ["x", "a", "b", "c"])
      XCTAssertEqual(original.map(\.value), ["a", "b"])
      guard copy.isElement(at: i) else { return XCTFail("Expected the saved index to remain valid") }
      XCTAssertEqual(copy[i].value, "b")
      XCTAssertTrue(original.isElement(at: i))
      XCTAssertEqual(original[i].value, "b")
    }
  }

  func test_singlePassInitializationKeepsTheFirstElement() {
    let unique = SinglePassSequence([3, 1, 2, 1])
    XCTAssertEqual(Array(RedBlackTreeSet(unique)), [1, 2, 3])
    XCTAssertTrue(unique.isExhausted)
    XCTAssertEqual(unique.makeIteratorCount, 1)

    let multi = SinglePassSequence([3, 1, 2, 1])
    XCTAssertEqual(Array(RedBlackTreeMultiSet(multi)), [1, 1, 2, 3])
    XCTAssertTrue(multi.isExhausted)
    XCTAssertEqual(multi.makeIteratorCount, 1)
  }

  func test_multiMap_groupingKeepsEachComputedKey() {
    let map = RedBlackTreeMultiMap(grouping: [12, 20, 11]) {
      LabeledKey(order: $0 / 10, label: String($0))
    }
    XCTAssertEqual(map.map(\.key.label), ["12", "11", "20"])
    XCTAssertEqual(map.map(\.value), [12, 11, 20])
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

  func test_dictionary_subscriptWritesBackInsertionAndRemovalOnThrow() {
    struct Stop: Error {}
    func assignThenThrow(_ value: inout Int?, _ replacement: Int?) throws {
      value = replacement
      throw Stop()
    }

    let original: RedBlackTreeDictionary = [1: 10, 3: 30]
    var inserted = original
    XCTAssertThrowsError(try assignThenThrow(&inserted[2], 20)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(inserted, [1: 10, 2: 20, 3: 30])

    var removed = original
    XCTAssertThrowsError(try assignThenThrow(&removed[1], nil)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(removed, [3: 30])
    XCTAssertEqual(original, [1: 10, 3: 30])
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

  func test_interiorMissingKeyDoesNotMatchNextLargerKey() {
    let set: RedBlackTreeSet = [1, 3]
    let multiset: RedBlackTreeMultiSet = [1, 3, 3]
    let dictionary: RedBlackTreeDictionary = [1: 10, 3: 30]
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (3, 30), (3, 31)]

    XCTAssertEqual(set.find(2), set.endIndex)
    XCTAssertEqual(set.lowerBound(2), set.index(after: set.startIndex))
    XCTAssertNil(set.firstIndex(of: 2))
    XCTAssertEqual(set.count(of: 2), 0)
    XCTAssertEqual(set.count(of: 3), 1)

    XCTAssertEqual(multiset.find(2), multiset.endIndex)
    XCTAssertEqual(multiset.lowerBound(2), multiset.index(after: multiset.startIndex))
    XCTAssertFalse(multiset.contains(2))
    XCTAssertNil(multiset.firstIndex(of: 2))
    XCTAssertEqual(multiset.count(of: 2), 0)

    let next = dictionary.index(after: dictionary.startIndex)
    let range = dictionary[dictionary.equalRange(2)]
    XCTAssertEqual(dictionary.find(2), dictionary.endIndex)
    XCTAssertNil(dictionary.index(forKey: 2))
    XCTAssertEqual(dictionary.lowerBound(2), next)
    XCTAssertEqual(dictionary.upperBound(2), next)
    XCTAssertEqual(range.startIndex, next)
    XCTAssertEqual(range.endIndex, next)
    XCTAssertFalse(dictionary.contains(key: 2))
    XCTAssertEqual(dictionary.count(forKey: 2), 0)

    let mapNext = map.index(after: map.startIndex)
    let mapRange = map[map.equalRange(2)]
    XCTAssertEqual(map.find(2), map.endIndex)
    XCTAssertEqual(map.lowerBound(2), mapNext)
    XCTAssertEqual(mapRange.startIndex, mapNext)
    XCTAssertEqual(mapRange.endIndex, mapNext)
    XCTAssertFalse(map.contains(key: 2))
    XCTAssertEqual(map.count(forKey: 2), 0)
  }

  func test_rangeAtIntMaxIsEmptyOrSingletonDependingOnUpperBound() {
    XCTAssertTrue(RedBlackTreeSet(Int.max ..< Int.max).isEmpty)
    XCTAssertEqual(Array(RedBlackTreeSet(Int.max ... Int.max)), [Int.max])
    XCTAssertTrue(RedBlackTreeMultiSet(Int.max ..< Int.max).isEmpty)
    XCTAssertEqual(Array(RedBlackTreeMultiSet(Int.max ... Int.max)), [Int.max])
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

  func test_views_removeAllPropagatesThrowAfterFirstMatch() {
    struct Stop: Error {}
    var visited: [Int] = []
    func remove(_ value: Int) throws -> Bool {
      visited.append(value)
      if value == 3 { throw Stop() }
      return value == 2
    }

    let set: RedBlackTreeSet = [1, 2, 3, 4, 5]
    var setCopy = set
    let keys = set.find(2) ..< set.find(5)
    XCTAssertThrowsError(try setCopy[keys].removeAll(where: remove)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(visited, [2, 3])
    XCTAssertEqual(setCopy.first, 1)
    XCTAssertEqual(setCopy.last, 5)
    XCTAssertEqual(Array(set), [1, 2, 3, 4, 5])

    visited = []
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 1), (1, 2), (1, 3), (1, 4), (1, 5)]
    var mapCopy = map
    let range = map.index(after: map.startIndex) ..< map.index(before: map.endIndex)
    XCTAssertThrowsError(try mapCopy[range].removeAll { try remove($0.value) }) {
      XCTAssertTrue($0 is Stop)
    }
    XCTAssertEqual(visited, [2, 3])
    XCTAssertEqual(mapCopy.first?.value, 1)
    XCTAssertEqual(mapCopy.last?.value, 5)
    XCTAssertEqual(map.map(\.value), [1, 2, 3, 4, 5])

    visited = []
    let grouped: RedBlackTreeMultiMap<Int, Int> = [(1, 1), (2, 2), (2, 3), (2, 4), (3, 5)]
    var copy = grouped
    XCTAssertThrowsError(try copy[2].removeAll(where: remove)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(visited, [2, 3])
    XCTAssertEqual(Array(copy[1]), [1])
    XCTAssertEqual(Array(copy[3]), [5])
    XCTAssertEqual(grouped.map(\.value), [1, 2, 3, 4, 5])
  }

  func test_independentKeyGroupEraseKeepsPrefixBeforeFirstMatch() {
    let map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c"), (2, "d"), (3, "e")]
    var values = map[2]
    var visited: [String] = []
    values.erase {
      visited.append($0)
      return $0 == "c"
    }

    XCTAssertEqual(visited, ["b", "c", "d"])
    XCTAssertEqual(Array(values), ["b", "d"])
    XCTAssertEqual(map.map(\.value), ["a", "b", "c", "d", "e"])
  }

  func test_wholeValuesWriteBackRemovalOnThrowAfterRemoveFirst() {
    struct Stop: Error {}
    typealias Dict = RedBlackTreeDictionary<Int, Int>
    typealias Map = RedBlackTreeMultiMap<Int, Int>
    func editDictionary(_ values: inout Dict.Values) throws {
      XCTAssertEqual(values.removeFirst(), 10)
      throw Stop()
    }
    func editMultiMap(_ values: inout Map.Values) throws {
      XCTAssertEqual(values.removeFirst(), 10)
      throw Stop()
    }

    let dictionary: Dict = [1: 10, 2: 20, 3: 30]
    var d = dictionary
    XCTAssertThrowsError(try editDictionary(&d.values)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(d, [2: 20, 3: 30])
    XCTAssertEqual(dictionary, [1: 10, 2: 20, 3: 30])

    let map: Map = [(1, 10), (1, 11), (2, 20)]
    var m = map
    XCTAssertThrowsError(try editMultiMap(&m.values)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(m, [(1, 11), (2, 20)])
    XCTAssertEqual(map, [(1, 10), (1, 11), (2, 20)])
  }

  func test_multiSet_rangeEraseReturnsSurvivingEquivalentMember() {
    let original = RedBlackTreeMultiSet(["a", "b", "c", "d"].map { LabeledKey(order: 1, label: $0) })
    let range = original.index(after: original.startIndex) ..< original.index(before: original.endIndex)
    var copy = original
    let next = copy[range].erase()

    XCTAssertEqual(copy.map(\.label), ["a", "d"])
    XCTAssertEqual(copy[next].label, "d")
    XCTAssertEqual(original.map(\.label), ["a", "b", "c", "d"])
  }

  func test_multiMap_keyGroupEraseReturnsFirstOfNextGroup() {
    let original: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (2, 20), (2, 21), (3, 30), (3, 31)]
    var copy = original
    let next = copy[2].erase()

    XCTAssertEqual(next, copy.lowerBound(3))
    XCTAssertEqual(copy[next].key, 3)
    XCTAssertEqual(copy[next].value, 30)
    XCTAssertEqual(copy.map(\.value), [10, 30, 31])
    XCTAssertEqual(original.map(\.value), [10, 20, 21, 30, 31])
  }

  func test_multiSet_viewRecognizesOldIndicesAfterPopFirst() {
    let source = RedBlackTreeMultiSet(["a", "b", "c", "d", "e"].map { LabeledKey(order: 1, label: $0) })
    let lower = source.index(after: source.startIndex)
    let survivor = source.index(after: lower)
    let upper = source.index(before: source.endIndex)
    var view = source[lower ..< upper]

    XCTAssertEqual(view.popFirst()?.label, "b")
    XCTAssertEqual(view.map(\.label), ["c", "d"])
    XCTAssertTrue(view.isElement(at: survivor))
    XCTAssertFalse(view.isElement(at: lower))
    XCTAssertFalse(view.isElement(at: upper))
    XCTAssertTrue(view.isEnd(upper))
    XCTAssertFalse(view.isEnd(source.endIndex))
    XCTAssertEqual(source[upper].label, "e")
    XCTAssertEqual(source.map(\.label), ["a", "b", "c", "d", "e"])
  }

  func test_multiSet_emptyViewAfterRemovingEntireRangeByCountFromEitherEnd() {
    let source = RedBlackTreeMultiSet(["a", "b", "c", "d"].map { LabeledKey(order: 1, label: $0) })
    let range = source.index(after: source.startIndex) ..< source.index(before: source.endIndex)
    for fromFront in [true, false] {
      var copy = source
      var view = source[range]
      if fromFront {
        copy[range].removeFirst(2)
        view.removeFirst(2)
      } else {
        copy[range].removeLast(2)
        view.removeLast(2)
      }
      XCTAssertEqual(copy.map(\.label), ["a", "d"])
      XCTAssertTrue(view.isEmpty)
      XCTAssertEqual(view.startIndex, view.endIndex)
    }
    XCTAssertEqual(source.map(\.label), ["a", "b", "c", "d"])
  }

  func test_multiMap_viewRecognizesOldIndicesAfterPopFirst() {
    let source: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c"), (1, "d"), (1, "e")]
    let lower = source.index(after: source.startIndex)
    let survivor = source.index(after: lower)
    let upper = source.index(before: source.endIndex)
    var view = source[lower ..< upper]

    XCTAssertEqual(view.popFirst()?.value, "b")
    XCTAssertEqual(view.map(\.value), ["c", "d"])
    XCTAssertTrue(view.isElement(at: survivor))
    XCTAssertFalse(view.isElement(at: lower))
    XCTAssertFalse(view.isElement(at: upper))
    XCTAssertTrue(view.isEnd(upper))
    XCTAssertFalse(view.isEnd(source.endIndex))
    XCTAssertEqual(source[upper].value, "e")
    XCTAssertEqual(source.map(\.value), ["a", "b", "c", "d", "e"])
  }

  func test_multiMap_emptyViewAfterRemovingEntireRangeByCountFromEitherEnd() {
    let source: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (1, "b"), (1, "c"), (1, "d")]
    let range = source.index(after: source.startIndex) ..< source.index(before: source.endIndex)
    for fromFront in [true, false] {
      var copy = source
      var view = source[range]
      if fromFront {
        copy[range].removeFirst(2)
        view.removeFirst(2)
      } else {
        copy[range].removeLast(2)
        view.removeLast(2)
      }
      XCTAssertEqual(copy.map(\.value), ["a", "d"])
      XCTAssertTrue(view.isEmpty)
      XCTAssertEqual(view.startIndex, view.endIndex)
    }
    XCTAssertEqual(source.map(\.value), ["a", "b", "c", "d"])
  }

  func test_keyGroup_viewRecognizesOldIndicesAfterPopFirst() {
    let source: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c"), (2, "d"), (3, "e")]
    let lower = source.index(after: source.startIndex)
    let survivor = source.index(after: lower)
    let upper = source.index(before: source.endIndex)
    var view = source[2]

    XCTAssertEqual(view.popFirst(), "b")
    XCTAssertEqual(Array(view), ["c", "d"])
    XCTAssertTrue(view.isElement(at: survivor))
    XCTAssertFalse(view.isElement(at: lower))
    XCTAssertFalse(view.isElement(at: upper))
    XCTAssertTrue(view.isEnd(upper))
    XCTAssertFalse(view.isEnd(source.endIndex))
    XCTAssertEqual(source[upper].value, "e")
    XCTAssertEqual(source.map(\.value), ["a", "b", "c", "d", "e"])
  }

  func test_multiMap_rangesCompareSecondValueWhenKeysMatch() {
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (1, 20), (1, 10), (1, 30)]
    let middle = map.index(map.startIndex, offsetBy: 2)
    let left = map[..<middle]
    let right = map[middle...]

    XCTAssertNotEqual(left, right)
    XCTAssertLessThan(left, right)
    XCTAssertFalse(right < left)
  }

  func test_multiSet_rangesCompareInteriorWhenEndpointsAndCountMatch() {
    let set: RedBlackTreeMultiSet = [0, 1, 1, 2, 2, 3]
    let first = set.lowerBound(1)
    let last = set.lowerBound(3)
    let left = set[first ..< set.index(before: last)]
    let right = set[set.index(after: first) ..< last]

    XCTAssertNotEqual(left, right)
    XCTAssertLessThan(left, right)
    XCTAssertFalse(right < left)
  }

  func test_multiMap_distinctKeyGroupsWithEqualValuesCompareEqual() {
    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 30), (2, 10), (3, 30)]

    XCTAssertEqual(map[1], map[3])
    XCTAssertFalse(map[1] < map[3])
    XCTAssertFalse(map[3] < map[1])
    XCTAssertLessThan(map[2], map[1])
  }

  func test_multiMap_keyGroupCanSwapInteriorValuesUsingSavedIndices() {
    let original: RedBlackTreeMultiMap<Int, Int> = [(1, 1), (2, 2), (2, 3), (2, 4), (3, 5)]
    let i = original.index(after: original.lowerBound(2))
    var copy = original
    let j = copy.insert((2, 7), hint: i)
    let beforeEdit = copy
    copy[2][i] = 8
    let beforeSwap = copy
    copy[2].swapAt(j, i)

    XCTAssertEqual(copy.map(\.value), [1, 2, 8, 7, 4, 5])
    XCTAssertEqual(beforeSwap.map(\.value), [1, 2, 7, 8, 4, 5])
    XCTAssertEqual(beforeEdit.map(\.value), [1, 2, 7, 3, 4, 5])
    XCTAssertEqual(original.map(\.value), [1, 2, 3, 4, 5])
  }

  private func makeBoundTestMap() -> RedBlackTreeMultiMap<Int, String> {
    [(0, "z"), (1, "a"), (1, "b"), (1, "c"), (3, "e")]
  }

  func test_bounds_distanceIsNegativeWhenMovingBackward() {
    let set: RedBlackTreeSet = [0, 1, 2, 3]
    let dictionary: RedBlackTreeDictionary = [0: "z", 1: "a", 2: "b", 3: "c"]
    let multiSet: RedBlackTreeMultiSet = [0, 1, 1, 1, 3]
    let map = makeBoundTestMap()

    XCTAssertEqual(set.distance(from: .end, to: .first(1)), -3)
    XCTAssertEqual(dictionary.distance(from: .end, to: .first(1)), -3)
    XCTAssertEqual(multiSet.distance(from: .upperBound(1), to: .first(1)), -3)
    XCTAssertEqual(map.distance(from: .upperBound(1), to: .first(1)), -3)
  }

  func test_bounds_limitedAdvanceReturnsDestinationWhenLimitIsNotReached() {
    let set: RedBlackTreeSet = [0, 1, 2, 3]
    let second = RedBlackTreeSet<Int>.Bound.start.after

    XCTAssertEqual(set[second.advanced(by: 1, limit: .last)], 2)
    XCTAssertEqual(set[second.advanced(by: 1, limit: .start)], 2)
    XCTAssertEqual(set[second.advanced(by: 0, limit: .last)], 1)
    XCTAssertEqual(set[.last.advanced(by: -1, limit: .start)], 2)
  }

  func test_bounds_beforeMissingFindStepsBackFromEnd() {
    let map = makeBoundTestMap()

    XCTAssertNil(map[.find(2)])
    XCTAssertEqual(map[.find(2).before]?.value, "e")
    XCTAssertEqual(map[.lowerBound(2).before]?.value, "c")
  }

  func test_bounds_extendingExpressionInEitherDirectionPreservesOriginal() {
    let set: RedBlackTreeSet = [0, 1, 2, 3]
    let root = RedBlackTreeSet<Int>.Bound.start.after.after.before
    let next = root.after
    let previous = root.before

    XCTAssertEqual(set[next], 2)
    XCTAssertEqual(set[previous], 0)
    XCTAssertEqual(set[root], 1)
  }

  func test_bounds_equalEndpointsSelectOneOccurrenceOnlyInClosedRange() {
    let map = makeBoundTestMap()
    let p = RedBlackTreeMultiMap<Int, String>.Bound.first(1).after
    XCTAssertEqual(map[p...p].map(\.value), ["b"])
    XCTAssertTrue(map[p ..< p].isEmpty)

    var copy = map
    XCTAssertEqual(copy[p...p].popFirst()?.value, "b")
    XCTAssertEqual(copy.map(\.value), ["z", "a", "c", "e"])
    XCTAssertEqual(map.map(\.value), ["z", "a", "b", "c", "e"])
  }

  func test_bounds_partialRangesSplitEquivalentKeysAtSelectedOccurrence() {
    let map = makeBoundTestMap()
    let p = RedBlackTreeMultiMap<Int, String>.Bound.first(1).after
    XCTAssertEqual(map[..<p].map(\.value), ["z", "a"])
    XCTAssertEqual(map[...p].map(\.value), ["z", "a", "b"])
    XCTAssertEqual(map[p...].map(\.value), ["b", "c", "e"])

    var copy = map
    XCTAssertEqual(copy[...p].popLast()?.value, "b")
    XCTAssertEqual(copy.map(\.value), ["z", "a", "c", "e"])
    XCTAssertEqual(map.map(\.value), ["z", "a", "b", "c", "e"])
  }

  func test_bounds_missingEqualRangeLeavesNextKeyUntouched() {
    let map = makeBoundTestMap()
    XCTAssertTrue(map[.equalRange(2)].isEmpty)

    var copy = map
    XCTAssertNil(copy[.equalRange(2)].popLast())
    XCTAssertEqual(copy, map)
    XCTAssertEqual(map.map(\.value), ["z", "a", "b", "c", "e"])
  }

  func test_bounds_equalRangeWritesBackCompletedRemovalOnThrow() {
    struct Stop: Error {}
    func edit(_ view: inout RedBlackTreeMultiMap<Int, String>.View) throws {
      XCTAssertEqual(view.popLast()?.value, "c")
      throw Stop()
    }

    let map = makeBoundTestMap()
    var copy = map
    XCTAssertThrowsError(try edit(&copy[.equalRange(1)])) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(copy.map(\.value), ["z", "a", "b", "e"])
    XCTAssertEqual(map.map(\.value), ["z", "a", "b", "c", "e"])
  }

  func test_multiSet_unionAndIntersectionKeepLeftMembersForEqualInputs() {
    let lhs = RedBlackTreeMultiSet(["a", "b"].map { LabeledKey(order: 1, label: $0) })
    let rhs = RedBlackTreeMultiSet(["x", "y"].map { LabeledKey(order: 1, label: $0) })
    XCTAssertEqual(lhs, rhs)
    XCTAssertEqual(lhs.union(rhs).map(\.label), ["a", "b"])
    XCTAssertEqual(lhs.intersection(rhs).map(\.label), ["a", "b"])

    var union = lhs
    union.formUnion(rhs)
    var intersection = lhs
    intersection.formIntersection(rhs)
    XCTAssertEqual(union.map(\.label), ["a", "b"])
    XCTAssertEqual(intersection.map(\.label), ["a", "b"])
    XCTAssertEqual(lhs.map(\.label), ["a", "b"])
    XCTAssertEqual(rhs.map(\.label), ["x", "y"])
  }

  func test_multiSet_intersectionKeepsLeftMembersWhenRightIsSmaller() {
    let lhs: RedBlackTreeMultiSet<LabeledKey> = [
      .init(order: 1, label: "a"), .init(order: 2, label: "b"),
      .init(order: 2, label: "c"), .init(order: 3, label: "d"),
    ]
    let rhs = RedBlackTreeMultiSet(["x", "y"].map { LabeledKey(order: 2, label: $0) })
    var copy = lhs
    copy.formIntersection(rhs)

    XCTAssertEqual(lhs.intersection(rhs).map(\.label), ["b", "c"])
    XCTAssertEqual(copy.map(\.label), ["b", "c"])
    XCTAssertEqual(lhs.map(\.label), ["a", "b", "c", "d"])
    XCTAssertEqual(rhs.map(\.label), ["x", "y"])
  }

  func test_differenceWithSelfIsEmptyAndPreservesInput() {
    let set: RedBlackTreeSet = [1, 3]
    let multi: RedBlackTreeMultiSet = [1, 2, 2, 3]
    XCTAssertTrue(set.difference(set).isEmpty)
    XCTAssertTrue(multi.difference(multi).isEmpty)
    XCTAssertTrue(multi.symmetricDifference(multi).isEmpty)
    XCTAssertEqual(Array(set), [1, 3])
    XCTAssertEqual(Array(multi), [1, 2, 2, 3])
  }

  func test_multiSet_emptyRightOperandClearsIntersectionAndPreservesDifferences() {
    let lhs: RedBlackTreeMultiSet = [1, 2, 2, 3]
    let empty = RedBlackTreeMultiSet<Int>()
    XCTAssertTrue(lhs.intersection(empty).isEmpty)
    XCTAssertEqual(lhs.difference(empty), lhs)
    XCTAssertEqual(lhs.symmetricDifference(empty), lhs)

    var intersection = lhs
    intersection.formIntersection(empty)
    var difference = lhs
    difference.formDifference(empty)
    var symmetricDifference = lhs
    symmetricDifference.formSymmetricDifference(empty)
    XCTAssertTrue(intersection.isEmpty)
    XCTAssertEqual(difference, lhs)
    XCTAssertEqual(symmetricDifference, lhs)
    XCTAssertEqual(Array(lhs), [1, 2, 2, 3])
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

  func test_multiSet_insertingKeepsFirstMemberOfSinglePassInput() {
    let original = RedBlackTreeMultiSet(["a", "b"].map { LabeledKey(order: 1, label: $0) })
    let input = SinglePassSequence([
      LabeledKey(order: 0, label: "z"), LabeledKey(order: 1, label: "c"),
      LabeledKey(order: 1, label: "d"),
    ])
    let result = original.inserting(contentsOf: input)

    XCTAssertEqual(result.map(\.label), ["z", "a", "b", "c", "d"])
    XCTAssertEqual(original.map(\.label), ["a", "b"])
    XCTAssertEqual(input.makeIteratorCount, 1)
    XCTAssertTrue(input.isExhausted)
  }

  func test_multiSet_bulkInsertionPreservesIndexOfSecondEquivalentMember() {
    let original = RedBlackTreeMultiSet(["a", "b"].map { LabeledKey(order: 1, label: $0) })
    let i = original.index(after: original.startIndex)
    let input = [LabeledKey(order: 0, label: "z"), LabeledKey(order: 1, label: "c")]

    func check(_ copy: RedBlackTreeMultiSet<LabeledKey>) {
      XCTAssertEqual(copy.map(\.label), ["z", "a", "b", "c"])
      guard copy.isElement(at: i) else { return XCTFail("Saved index must remain valid") }
      XCTAssertEqual(copy[i].label, "b")
    }

    var copy = original
    copy.insert(contentsOf: RedBlackTreeSet(input))
    check(copy)
    copy = original
    copy.insert(contentsOf: RedBlackTreeMultiSet(input))
    check(copy)
    copy = original
    copy.insert(contentsOf: SinglePassSequence(input))
    check(copy)
    XCTAssertEqual(original[i].label, "b")
    XCTAssertEqual(original.map(\.label), ["a", "b"])
  }

  func test_set_mergeMultiSetPreservesExistingMemberAndFirstNewMembers() {
    let lhs: RedBlackTreeSet<LabeledKey> = [.init(order: 1, label: "a"), .init(order: 3, label: "b")]
    let rhs: RedBlackTreeMultiSet<LabeledKey> = [
      .init(order: 0, label: "u"),
      .init(order: 1, label: "x"), .init(order: 1, label: "y"),
      .init(order: 2, label: "c"), .init(order: 2, label: "d"),
      .init(order: 4, label: "e"), .init(order: 4, label: "f"),
    ]
    let i = lhs.startIndex
    var copy = lhs
    copy.merge(rhs)

    XCTAssertEqual(copy.map(\.label), ["u", "a", "c", "b", "e"])
    XCTAssertEqual(lhs.merging(rhs).map(\.label), ["u", "a", "c", "b", "e"])
    XCTAssertEqual(lhs.map(\.label), ["a", "b"])
    XCTAssertEqual(rhs.map(\.label), ["u", "x", "y", "c", "d", "e", "f"])
    guard copy.isElement(at: i) else { return XCTFail("Saved index must remain valid") }
    XCTAssertEqual(copy[i].label, "a")
  }

  func test_codable_emptyTreesEncodeAsEmptyArrays() throws {
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    XCTAssertEqual(try decoder.decode([Int].self, from: encoder.encode(RedBlackTreeSet<Int>())), [])
    XCTAssertEqual(try decoder.decode([Int].self, from: encoder.encode(RedBlackTreeMultiSet<Int>())), [])
    XCTAssertEqual(
      try decoder.decode([[Int]].self, from: encoder.encode(RedBlackTreeDictionary<Int, Int>())), [])
    XCTAssertEqual(
      try decoder.decode([[Int]].self, from: encoder.encode(RedBlackTreeMultiMap<Int, Int>())), [])
  }

  private struct UnknownCountDecoder: Decoder {
    let base: Decoder
    var codingPath: [CodingKey] { base.codingPath }
    var userInfo: [CodingUserInfoKey: Any] { base.userInfo }

    func container<Key: CodingKey>(keyedBy type: Key.Type) throws -> KeyedDecodingContainer<Key> {
      try base.container(keyedBy: type)
    }

    func singleValueContainer() throws -> SingleValueDecodingContainer {
      try base.singleValueContainer()
    }

    func unkeyedContainer() throws -> UnkeyedDecodingContainer {
      Container(base: try base.unkeyedContainer())
    }

    private struct Container: UnkeyedDecodingContainer {
      var base: UnkeyedDecodingContainer
      var count: Int? { nil }
      var codingPath: [CodingKey] { base.codingPath }
      var isAtEnd: Bool { base.isAtEnd }
      var currentIndex: Int { base.currentIndex }

      mutating func decodeNil() throws -> Bool { try base.decodeNil() }
      mutating func decode<T: Decodable>(_ type: T.Type) throws -> T { try base.decode(type) }
      mutating func superDecoder() throws -> Decoder { try base.superDecoder() }

      mutating func nestedUnkeyedContainer() throws -> UnkeyedDecodingContainer {
        try base.nestedUnkeyedContainer()
      }

      mutating func nestedContainer<Key: CodingKey>(
        keyedBy type: Key.Type
      ) throws -> KeyedDecodingContainer<Key> {
        try base.nestedContainer(keyedBy: type)
      }
    }
  }

  private struct UnknownCount<T: Decodable>: Decodable {
    let value: T

    init(from decoder: Decoder) throws {
      value = try T(from: UnknownCountDecoder(base: decoder))
    }
  }

  func test_codable_unknownCountReadsThroughEndOfInput() throws {
    let decoder = JSONDecoder()
    let elements = Data("[3,1,2]".utf8)
    let pairs = Data("[[3,30],[1,10],[2,20]]".utf8)
    let set = try decoder.decode(UnknownCount<RedBlackTreeSet<Int>>.self, from: elements)
    let multi = try decoder.decode(UnknownCount<RedBlackTreeMultiSet<Int>>.self, from: elements)
    let dict = try decoder.decode(UnknownCount<RedBlackTreeDictionary<Int, Int>>.self, from: pairs)
    let map = try decoder.decode(UnknownCount<RedBlackTreeMultiMap<Int, Int>>.self, from: pairs)

    XCTAssertEqual(Array(set.value), [1, 2, 3])
    XCTAssertEqual(Array(multi.value), [1, 2, 3])
    XCTAssertEqual(dict.value, [1: 10, 2: 20, 3: 30])
    XCTAssertEqual(map.value, [(1, 10), (2, 20), (3, 30)])
  }

  func test_codable_rejectsNonArraysAndInvalidElementsAfterValidPrefix() {
    let decoder = JSONDecoder()
    for json in ["null", "{}", "[1,null,2]", #"[1,"bad",2]"#, "[1,2,false]"] {
      let data = Data(json.utf8)
      XCTAssertThrowsError(try decoder.decode(RedBlackTreeSet<Int>.self, from: data), json)
      XCTAssertThrowsError(try decoder.decode(RedBlackTreeMultiSet<Int>.self, from: data), json)
    }
    for json in [
      "null", "{}", "[[1,10],null,[2,20]]", #"[[1,10],[2,"bad"],[3,30]]"#, "[[1,10],[2,20],false]",
    ] {
      let data = Data(json.utf8)
      XCTAssertThrowsError(try decoder.decode(RedBlackTreeDictionary<Int, Int?>.self, from: data), json)
      XCTAssertThrowsError(try decoder.decode(RedBlackTreeMultiMap<Int, Int?>.self, from: data), json)
    }
  }

  func test_codable_rejectsThirdPairItemEvenWhenNull() {
    let data = Data("[[1,10],[2,20,null]]".utf8)
    func check<T: Decodable>(_ type: T.Type) {
      XCTAssertThrowsError(try JSONDecoder().decode(type, from: data)) { error in
        guard case DecodingError.dataCorrupted = error else {
          return XCTFail("Expected dataCorrupted, got \(error)")
        }
      }
    }
    check(RedBlackTreeDictionary<Int, Int?>.self)
    check(RedBlackTreeMultiMap<Int, Int?>.self)
  }

  private struct CodableMember: Comparable, Codable {
    let raw: Int
    private struct Stop: Error {}

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.raw / 10 == rhs.raw / 10 }
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.raw / 10 < rhs.raw / 10 }

    init(_ raw: Int) { self.raw = raw }

    init(from decoder: Decoder) throws {
      raw = try decoder.singleValueContainer().decode(Int.self)
      if raw == 99 { throw Stop() }
    }

    func encode(to encoder: Encoder) throws {
      if raw == 99 { throw Stop() }
      var container = encoder.singleValueContainer()
      try container.encode(raw)
    }
  }

  func test_codable_equivalentMembersRetainRepresentationsAndPairedValues() throws {
    let elements = [21, 10, 23, 30, 22]
    let pairs = [[21, 1], [10, 2], [23, 3], [30, 4], [22, 5]]
    let expected = [[10, 2], [21, 1], [22, 5], [23, 3], [30, 4]]
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    let multi = try decoder.decode(
      RedBlackTreeMultiSet<CodableMember>.self, from: encoder.encode(elements))
    let map = try decoder.decode(
      RedBlackTreeMultiMap<CodableMember, Int>.self, from: encoder.encode(pairs))
    XCTAssertEqual(multi.map(\.raw).sorted(), elements.sorted())
    XCTAssertEqual(map.map { [$0.key.raw, $0.value] }.sorted { $0[0] < $1[0] }, expected)

    var source = RedBlackTreeMultiSet<CodableMember>()
    var sourceMap = RedBlackTreeMultiMap<CodableMember, Int>()
    for pair in pairs {
      let member = CodableMember(pair[0])
      source.insert(member)
      sourceMap.insert((member, pair[1]))
    }
    let encoded = try decoder.decode([Int].self, from: encoder.encode(source))
    let encodedPairs = try decoder.decode([[Int]].self, from: encoder.encode(sourceMap))
    XCTAssertEqual(encoded.sorted(), elements.sorted())
    XCTAssertEqual(encodedPairs.sorted { $0.lexicographicallyPrecedes($1) }, expected)
  }

  func test_codable_propagatesMemberAndKeyDecodingErrors() {
    let decoder = JSONDecoder()
    let elements = Data("[10,99,20]".utf8)
    let pairs = Data("[[10,1],[99,2],[20,3]]".utf8)
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeSet<CodableMember>.self, from: elements))
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeMultiSet<CodableMember>.self, from: elements))
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeDictionary<CodableMember, Int>.self, from: pairs))
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeMultiMap<CodableMember, Int>.self, from: pairs))
  }

  func test_codable_propagatesMemberAndKeyEncodingErrors() {
    let encoder = JSONEncoder()
    let members = [10, 99, 100].map(CodableMember.init)
    let pairs = members.map { ($0, $0.raw) }
    XCTAssertThrowsError(try encoder.encode(RedBlackTreeSet(members)))
    XCTAssertThrowsError(try encoder.encode(RedBlackTreeMultiSet(members)))
    XCTAssertThrowsError(try encoder.encode(RedBlackTreeDictionary(uniqueKeysWithValues: pairs)))
    XCTAssertThrowsError(try encoder.encode(RedBlackTreeMultiMap(keysWithValues: pairs)))
  }

  func test_codable_missingRequiredFieldDoesNotEndInput() throws {
    struct Member: Decodable, Comparable {
      let k: Int
      let values: [Int]
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.k == rhs.k }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.k < rhs.k }
    }
    let decoder = JSONDecoder()
    let valid = Data(#"[{"k":1,"values":[]}]"#.utf8)
    let invalid = Data(#"[{"k":1,"values":[]},{"k":2}]"#.utf8)
    XCTAssertEqual(try decoder.decode(RedBlackTreeSet<Member>.self, from: valid).first?.values, [])
    XCTAssertEqual(try decoder.decode(RedBlackTreeMultiSet<Member>.self, from: valid).first?.values, [])
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeSet<Member>.self, from: invalid))
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeMultiSet<Member>.self, from: invalid))
  }

  func test_viewComparisonsKeepFirstElementOfSinglePassInput() {
    let empty = RedBlackTreeSet<Int>()[...]
    let keys = RedBlackTreeSet([1, 2])[...]
    XCTAssertFalse(empty.elementsEqual(SinglePassSequence([1])))
    XCTAssertTrue(empty.lexicographicallyPrecedes(SinglePassSequence([1])))
    XCTAssertTrue(keys.elementsEqual(SinglePassSequence([1, 2])))
    XCTAssertFalse(keys.lexicographicallyPrecedes(SinglePassSequence([1, 2])))

    let emptyPairs = RedBlackTreeDictionary<Int, Int>()[...]
    let dictionary: RedBlackTreeDictionary = [1: 0, 2: 9]
    let first = [(key: 1, value: 0)]
    let pairs = [(key: 1, value: 0), (key: 2, value: 9)]
    XCTAssertFalse(emptyPairs.elementsEqual(SinglePassSequence(first)))
    XCTAssertTrue(emptyPairs.lexicographicallyPrecedes(SinglePassSequence(first)))
    XCTAssertTrue(dictionary[...].elementsEqual(SinglePassSequence(pairs)))
    XCTAssertFalse(dictionary[...].lexicographicallyPrecedes(SinglePassSequence(pairs)))

    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 1), (1, 2)]
    XCTAssertFalse(map[0].elementsEqual(SinglePassSequence([1])))
    XCTAssertTrue(map[0].lexicographicallyPrecedes(SinglePassSequence([1])))
    XCTAssertTrue(map[1].elementsEqual(SinglePassSequence([1, 2])))
    XCTAssertFalse(map[1].lexicographicallyPrecedes(SinglePassSequence([1, 2])))
  }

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

  func test_distinctRangesOfSameTreeCompareEqualWhenContentsMatch() {
    let multi: RedBlackTreeMultiSet = [1, 1, 1, 1]
    let i = multi.index(multi.startIndex, offsetBy: 2)
    XCTAssertEqual(multi[..<i], multi[i...])
    XCTAssertFalse(multi[..<i] < multi[i...])
    XCTAssertFalse(multi[i...] < multi[..<i])

    let map: RedBlackTreeMultiMap<Int, Int> = [(1, 10), (1, 20), (1, 10), (1, 20)]
    let j = map.index(map.startIndex, offsetBy: 2)
    XCTAssertEqual(map[..<j], map[j...])
    XCTAssertFalse(map[..<j] < map[j...])
    XCTAssertFalse(map[j...] < map[..<j])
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

  func test_keyValueRangeComparisonIncludesKeys() {
    let dictionary: RedBlackTreeDictionary = [1: 30, 2: 10, 3: 30]
    let a = dictionary[1...1]
    let b = dictionary[2...2]
    let c = dictionary[3...3]
    XCTAssertNotEqual(a, c)
    XCTAssertLessThan(a, b)
    XCTAssertFalse(b < a)
  }

  func test_keyGroupComparisonUsesInteriorValues() {
    let map: RedBlackTreeMultiMap<Int, Int> = [
      (1, 10), (1, 30), (1, 40), (2, 10), (2, 20), (2, 40),
    ]
    XCTAssertNotEqual(map[1], map[2])
    XCTAssertLessThan(map[2], map[1])
    XCTAssertFalse(map[1] < map[2])
  }
}


extension EtcTests {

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

  private func checkEqualHashes<T: Hashable>(_ lhs: T, _ rhs: T, line: UInt = #line) {
    XCTAssertEqual(lhs, rhs, line: line)
    var left = Hasher()
    var right = left
    lhs.hash(into: &left)
    rhs.hash(into: &right)
    XCTAssertEqual(left.finalize(), right.finalize(), line: line)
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

  func test_reservedEmptyCopiesKeepCapacityWhenCleared() {
    func check<T: Hashable>(
      _ source: T, capacity: KeyPath<T, Int>, empty: KeyPath<T, Bool>,
      reserve: (inout T, Int) -> Void, clear: (inout T) -> Void,
      identical: (T, T) -> Bool
    ) {
      let initial = source[keyPath: capacity]
      XCTAssertGreaterThanOrEqual(initial, 33)
      XCTAssertTrue(source[keyPath: empty])
      var copy = source
      clear(&copy)
      XCTAssertTrue(copy[keyPath: empty])
      XCTAssertEqual(copy[keyPath: capacity], initial)

      var grown = source
      XCTAssertTrue(identical(source, grown))
      XCTAssertTrue(identical(grown, source))
      reserve(&grown, initial + 17)
      XCTAssertGreaterThanOrEqual(grown[keyPath: capacity], initial + 17)
      XCTAssertFalse(identical(source, grown))
      XCTAssertFalse(identical(grown, source))
      checkEqualHashes(source, grown)
      XCTAssertEqual(source[keyPath: capacity], initial)
    }

    check(
      RedBlackTreeSet<Int>(minimumCapacity: 33), capacity: \.capacity, empty: \.isEmpty,
      reserve: { $0.reserveCapacity($1) }, clear: { $0.removeAll(keepingCapacity: true) },
      identical: { $0.isTriviallyIdentical(to: $1) })
    check(
      RedBlackTreeMultiSet<Int>(minimumCapacity: 33), capacity: \.capacity, empty: \.isEmpty,
      reserve: { $0.reserveCapacity($1) }, clear: { $0.removeAll(keepingCapacity: true) },
      identical: { $0.isTriviallyIdentical(to: $1) })
    check(
      RedBlackTreeDictionary<Int, Int>(minimumCapacity: 33), capacity: \.capacity, empty: \.isEmpty,
      reserve: { $0.reserveCapacity($1) }, clear: { $0.removeAll(keepingCapacity: true) },
      identical: { $0.isTriviallyIdentical(to: $1) })
    check(
      RedBlackTreeMultiMap<Int, Int>(minimumCapacity: 33), capacity: \.capacity, empty: \.isEmpty,
      reserve: { $0.reserveCapacity($1) }, clear: { $0.removeAll(keepingCapacity: true) },
      identical: { $0.isTriviallyIdentical(to: $1) })
  }

  func test_reserveCapacityHonorsOddMinimum() {
    var set = RedBlackTreeSet<Int>()
    var multiSet = RedBlackTreeMultiSet<Int>()
    var dictionary = RedBlackTreeDictionary<Int, Int>()
    set.reserveCapacity(33)
    XCTAssertGreaterThanOrEqual(set.capacity, 33)
    multiSet.reserveCapacity(33)
    XCTAssertGreaterThanOrEqual(multiSet.capacity, 33)
    dictionary.reserveCapacity(33)
    XCTAssertGreaterThanOrEqual(dictionary.capacity, 33)
  }

  func test_set_clearingOrReplacingInCopyLeavesSourceIntact() {
    let source: RedBlackTreeSet<Int> = [1, 2]
    var replaced = source
    _ = replaced.removeLast()
    replaced.insert(9)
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
      copy.insert(9)
      XCTAssertEqual(copy, [9])
      XCTAssertEqual(source, [1, 2])
    }
  }

  func test_set_reservingCapacityPreservesSavedPositions() {
    for shared in [false, true] {
      var tree = RedBlackTreeSet<LabeledKey>(minimumCapacity: 17)
      for (id, order) in [3, 2, 1, 2].enumerated() {
        let key = LabeledKey(order: order, label: String(id))
        tree.insert(key)
      }
      let capacity = tree.capacity
      let end = tree.endIndex
      let positions = (0..<tree.count).map { tree.index(tree.startIndex, offsetBy: $0) }
      let source = shared ? tree : nil
      tree.reserveCapacity(capacity + 17)
      XCTAssertGreaterThanOrEqual(tree.capacity, capacity + 17)
      XCTAssertTrue(tree.isEnd(end))
      let labels = ["2", "1", "0"]
      XCTAssertEqual(tree.map(\.label), labels)
      for (index, label) in zip(positions, labels) {
        guard tree.isElement(at: index) else { return XCTFail("Lost element at \(index)") }
        XCTAssertEqual(tree[index].label, label)
      }
      if let source {
        XCTAssertEqual(source.capacity, capacity)
        XCTAssertEqual(source.map(\.label), labels)
        XCTAssertFalse(tree.isTriviallyIdentical(to: source))
        XCTAssertFalse(source.isTriviallyIdentical(to: tree))
        checkEqualHashes(source, tree)
      }
    }
  }

  func test_multiSet_clearingOrReplacingInCopyLeavesSourceIntact() {
    let source: RedBlackTreeMultiSet<Int> = [1, 2]
    var replaced = source
    _ = replaced.removeLast()
    replaced.insert(9)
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
      copy.insert(9)
      XCTAssertEqual(copy, [9])
      XCTAssertEqual(source, [1, 2])
    }
  }

  func test_multiSet_reservingCapacityPreservesSavedPositions() {
    for shared in [false, true] {
      var tree = RedBlackTreeMultiSet<LabeledKey>(minimumCapacity: 17)
      for (id, order) in [3, 2, 1, 2].enumerated() {
        let key = LabeledKey(order: order, label: String(id))
        tree.insert(key)
      }
      let capacity = tree.capacity
      let end = tree.endIndex
      let positions = (0..<tree.count).map { tree.index(tree.startIndex, offsetBy: $0) }
      let source = shared ? tree : nil
      tree.reserveCapacity(capacity + 17)
      XCTAssertGreaterThanOrEqual(tree.capacity, capacity + 17)
      XCTAssertTrue(tree.isEnd(end))
      let labels = ["2", "1", "3", "0"]
      XCTAssertEqual(tree.map(\.label), labels)
      for (index, label) in zip(positions, labels) {
        guard tree.isElement(at: index) else { return XCTFail("Lost element at \(index)") }
        XCTAssertEqual(tree[index].label, label)
      }
      if let source {
        XCTAssertEqual(source.capacity, capacity)
        XCTAssertEqual(source.map(\.label), labels)
        XCTAssertFalse(tree.isTriviallyIdentical(to: source))
        XCTAssertFalse(source.isTriviallyIdentical(to: tree))
        checkEqualHashes(source, tree)
      }
    }
  }

  func test_dictionary_clearingOrReplacingInCopyLeavesSourceIntact() {
    let source: RedBlackTreeDictionary<Int, Int> = [(1, 10), (2, 20)]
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

  func test_dictionary_reservingCapacityPreservesSavedPositions() {
    for shared in [false, true] {
      var tree = RedBlackTreeDictionary<LabeledKey, Int>(minimumCapacity: 17)
      for (id, order) in [3, 2, 1, 2].enumerated() {
        let key = LabeledKey(order: order, label: String(id))
        tree.insert(key: key, value: id)
      }
      let capacity = tree.capacity
      let end = tree.endIndex
      let positions = (0..<tree.count).map { tree.index(tree.startIndex, offsetBy: $0) }
      let source = shared ? tree : nil
      tree.reserveCapacity(capacity + 17)
      XCTAssertGreaterThanOrEqual(tree.capacity, capacity + 17)
      XCTAssertTrue(tree.isEnd(end))
      let labels = ["2", "1", "0"]
      XCTAssertEqual(tree.map(\.key.label), labels)
      for (index, label) in zip(positions, labels) {
        guard tree.isElement(at: index) else { return XCTFail("Lost element at \(index)") }
        XCTAssertEqual(tree[index].key.label, label)
        XCTAssertEqual(String(tree[index].value), label)
      }
      if let source {
        XCTAssertEqual(source.capacity, capacity)
        XCTAssertEqual(source.map(\.key.label), labels)
        XCTAssertFalse(tree.isTriviallyIdentical(to: source))
        XCTAssertFalse(source.isTriviallyIdentical(to: tree))
        checkEqualHashes(source, tree)
      }
    }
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

extension EtcTests {

  func test_set_savedIndicesAndRangesAcrossSuccessiveCopies() {
    typealias Tree = RedBlackTreeSet<Int>
    func label(_ element: Tree.Element) -> String {
      String(element)
    }

    var original = Tree()
    original.insert(5)
    original.insert(1)
    original.insert(6)
    original.insert(0)
    let one = original.index(before: original.upperBound(1))
    let end = original.endIndex
    let ones = original.equalRange(1)
    let gap = original.equalRange(2)
    let last = original.equalRange(6)

    var middle = original
    middle.insert(3)
    let five = middle.lowerBound(5)
    var tree = middle
    tree.insert(2)
    tree.insert(4)
    tree.insert(7)
    tree.insert(-1)

    let currentOne = tree.index(before: tree.upperBound(1))
    let currentFive = tree.lowerBound(5)
    XCTAssertEqual(tree.distance(from: one, to: five), 4)
    XCTAssertEqual(tree.distance(from: currentFive, to: one), -4)
    XCTAssertEqual(tree.distance(from: end, to: one), -7)
    XCTAssertEqual(tree.distance(from: one, to: currentOne), 0)

    func check(_ index: Tree.Index, _ expected: String, line: UInt = #line) {
      guard tree.isElement(at: index) else { return XCTFail("Expected an element", line: line) }
      XCTAssertEqual(label(tree[index]), expected, line: line)
    }
    check(tree.index(after: one), "2")
    check(tree.index(before: end), "7")
    check(tree.index(end, offsetBy: -3), "5")
    var position = one
    tree.formIndex(&position, offsetBy: 7)
    XCTAssertTrue(tree.isEnd(position))

    func checkLimit(_ start: Tree.Index, _ limit: Tree.Index, _ distance: Int, _ expected: String) {
      guard let reached = tree.index(start, offsetBy: distance, limitedBy: limit) else {
        return XCTFail("Expected to reach the limit")
      }
      check(reached, expected)
      let past = distance + distance.signum()
      XCTAssertNil(tree.index(start, offsetBy: past, limitedBy: limit))
      var index = start
      XCTAssertFalse(tree.formIndex(&index, offsetBy: past, limitedBy: limit))
      check(index, expected)
    }
    checkLimit(one, five, 4, "5")
    checkLimit(one, currentFive, 4, "5")
    checkLimit(five, one, -4, "1")

    XCTAssertTrue(tree.containsSubrange(one ..< currentOne))
    XCTAssertTrue(tree.containsSubrange(one ... currentOne))
    XCTAssertTrue(tree[one ..< currentOne].isEmpty)
    XCTAssertEqual(tree[one ... currentOne].map(label), ["1"])
    XCTAssertTrue(tree.containsSubrange(one ..< five))
    XCTAssertTrue(tree.containsSubrange(one ... five))
    XCTAssertEqual(tree[one ..< five].map(label), ["1", "2", "3", "4"])
    XCTAssertEqual(tree[one ... five].map(label), ["1", "2", "3", "4", "5"])
    XCTAssertFalse(tree.containsSubrange(tree.lowerBound(2) ... one))

    XCTAssertTrue(tree.containsSubrange(..<one))
    XCTAssertTrue(tree.containsSubrange(...one))
    XCTAssertTrue(tree.containsSubrange(one...))
    XCTAssertTrue(tree.containsSubrange(..<end))
    XCTAssertTrue(tree.containsSubrange(end...))
    XCTAssertFalse(tree.containsSubrange(...end))
    XCTAssertEqual(tree[..<one].map(label), ["-1", "0"])
    XCTAssertEqual(tree[...one].map(label), ["-1", "0", "1"])
    XCTAssertEqual(tree[one...].map(label), ["1", "2", "3", "4", "5", "6", "7"])
    XCTAssertEqual(tree[..<end].map(label), tree.map(label))
    XCTAssertTrue(tree[end...].isEmpty)

    XCTAssertTrue(tree.containsSubrange(ones))
    XCTAssertTrue(tree.containsSubrange(gap))
    XCTAssertTrue(tree.containsSubrange(last))
    XCTAssertEqual(tree[ones].map(label), ["1", "2", "3", "4"])
    XCTAssertTrue(tree[gap].isEmpty)
    check(tree[gap].startIndex, "5")
    XCTAssertEqual(tree[last].map(label), ["6", "7"])
    XCTAssertEqual(tree[tree.equalRange(1)].map(label), ["1"])
    XCTAssertEqual(tree[tree.equalRange(2)].map(label), ["2"])

    XCTAssertEqual(original.map(label), ["0", "1", "5", "6"])
    XCTAssertEqual(middle.map(label), ["0", "1", "3", "5", "6"])
  }

  func test_multiSet_savedIndicesAndRangesAcrossSuccessiveCopies() {
    typealias Tree = RedBlackTreeMultiSet<LabeledKey>
    func label(_ element: Tree.Element) -> String {
      element.label
    }

    var original = Tree()
    original.insert(LabeledKey(order: 5, label: "5"))
    original.insert(LabeledKey(order: 1, label: "1a"))
    original.insert(LabeledKey(order: 6, label: "6"))
    original.insert(LabeledKey(order: 0, label: "0"))
    original.insert(LabeledKey(order: 1, label: "1b"))
    let one = original.index(before: original.upperBound(LabeledKey(order: 1, label: "1")))
    let end = original.endIndex
    let ones = original.equalRange(LabeledKey(order: 1, label: "1"))
    let gap = original.equalRange(LabeledKey(order: 2, label: "2"))
    let last = original.equalRange(LabeledKey(order: 6, label: "6"))

    var middle = original
    middle.insert(LabeledKey(order: 3, label: "3"))
    let five = middle.lowerBound(LabeledKey(order: 5, label: "5"))
    var tree = middle
    tree.insert(LabeledKey(order: 2, label: "2"))
    tree.insert(LabeledKey(order: 4, label: "4"))
    tree.insert(LabeledKey(order: 7, label: "7"))
    tree.insert(LabeledKey(order: -1, label: "-1"))

    let currentOne = tree.index(before: tree.upperBound(LabeledKey(order: 1, label: "1")))
    let currentFive = tree.lowerBound(LabeledKey(order: 5, label: "5"))
    XCTAssertEqual(tree.distance(from: one, to: five), 4)
    XCTAssertEqual(tree.distance(from: currentFive, to: one), -4)
    XCTAssertEqual(tree.distance(from: end, to: one), -7)
    XCTAssertEqual(tree.distance(from: one, to: currentOne), 0)

    func check(_ index: Tree.Index, _ expected: String, line: UInt = #line) {
      guard tree.isElement(at: index) else { return XCTFail("Expected an element", line: line) }
      XCTAssertEqual(label(tree[index]), expected, line: line)
    }
    check(tree.index(after: one), "2")
    check(tree.index(before: end), "7")
    check(tree.index(end, offsetBy: -3), "5")
    var position = one
    tree.formIndex(&position, offsetBy: 7)
    XCTAssertTrue(tree.isEnd(position))

    func checkLimit(_ start: Tree.Index, _ limit: Tree.Index, _ distance: Int, _ expected: String) {
      guard let reached = tree.index(start, offsetBy: distance, limitedBy: limit) else {
        return XCTFail("Expected to reach the limit")
      }
      check(reached, expected)
      let past = distance + distance.signum()
      XCTAssertNil(tree.index(start, offsetBy: past, limitedBy: limit))
      var index = start
      XCTAssertFalse(tree.formIndex(&index, offsetBy: past, limitedBy: limit))
      check(index, expected)
    }
    checkLimit(one, five, 4, "5")
    checkLimit(one, currentFive, 4, "5")
    checkLimit(five, one, -4, "1b")

    XCTAssertTrue(tree.containsSubrange(one ..< currentOne))
    XCTAssertTrue(tree.containsSubrange(one ... currentOne))
    XCTAssertTrue(tree[one ..< currentOne].isEmpty)
    XCTAssertEqual(tree[one ... currentOne].map(label), ["1b"])
    XCTAssertTrue(tree.containsSubrange(one ..< five))
    XCTAssertTrue(tree.containsSubrange(one ... five))
    XCTAssertEqual(tree[one ..< five].map(label), ["1b", "2", "3", "4"])
    XCTAssertEqual(tree[one ... five].map(label), ["1b", "2", "3", "4", "5"])
    XCTAssertFalse(tree.containsSubrange(tree.lowerBound(LabeledKey(order: 2, label: "2")) ... one))

    XCTAssertTrue(tree.containsSubrange(..<one))
    XCTAssertTrue(tree.containsSubrange(...one))
    XCTAssertTrue(tree.containsSubrange(one...))
    XCTAssertTrue(tree.containsSubrange(..<end))
    XCTAssertTrue(tree.containsSubrange(end...))
    XCTAssertFalse(tree.containsSubrange(...end))
    XCTAssertEqual(tree[..<one].map(label), ["-1", "0", "1a"])
    XCTAssertEqual(tree[...one].map(label), ["-1", "0", "1a", "1b"])
    XCTAssertEqual(tree[one...].map(label), ["1b", "2", "3", "4", "5", "6", "7"])
    XCTAssertEqual(tree[..<end].map(label), tree.map(label))
    XCTAssertTrue(tree[end...].isEmpty)

    XCTAssertTrue(tree.containsSubrange(ones))
    XCTAssertTrue(tree.containsSubrange(gap))
    XCTAssertTrue(tree.containsSubrange(last))
    XCTAssertEqual(tree[ones].map(label), ["1a", "1b", "2", "3", "4"])
    XCTAssertTrue(tree[gap].isEmpty)
    check(tree[gap].startIndex, "5")
    XCTAssertEqual(tree[last].map(label), ["6", "7"])
    XCTAssertEqual(tree[tree.equalRange(LabeledKey(order: 1, label: "1"))].map(label), ["1a", "1b"])
    XCTAssertEqual(tree[tree.equalRange(LabeledKey(order: 2, label: "2"))].map(label), ["2"])

    XCTAssertEqual(original.map(label), ["0", "1a", "1b", "5", "6"])
    XCTAssertEqual(middle.map(label), ["0", "1a", "1b", "3", "5", "6"])
  }

  func test_dictionary_savedIndicesAndRangesAcrossSuccessiveCopies() {
    typealias Tree = RedBlackTreeDictionary<Int, String>
    func label(_ element: Tree.Element) -> String {
      XCTAssertEqual(String(element.key), element.value)
      return element.value
    }

    var original = Tree()
    original.insert(key: 5, value: "5")
    original.insert(key: 1, value: "1")
    original.insert(key: 6, value: "6")
    original.insert(key: 0, value: "0")
    let one = original.index(before: original.upperBound(1))
    let end = original.endIndex
    let ones = original.equalRange(1)
    let gap = original.equalRange(2)
    let last = original.equalRange(6)

    var middle = original
    middle.insert(key: 3, value: "3")
    let five = middle.lowerBound(5)
    var tree = middle
    tree.insert(key: 2, value: "2")
    tree.insert(key: 4, value: "4")
    tree.insert(key: 7, value: "7")
    tree.insert(key: -1, value: "-1")

    let currentOne = tree.index(before: tree.upperBound(1))
    let currentFive = tree.lowerBound(5)
    XCTAssertEqual(tree.distance(from: one, to: five), 4)
    XCTAssertEqual(tree.distance(from: currentFive, to: one), -4)
    XCTAssertEqual(tree.distance(from: end, to: one), -7)
    XCTAssertEqual(tree.distance(from: one, to: currentOne), 0)

    func check(_ index: Tree.Index, _ expected: String, line: UInt = #line) {
      guard tree.isElement(at: index) else { return XCTFail("Expected an element", line: line) }
      XCTAssertEqual(label(tree[index]), expected, line: line)
    }
    check(tree.index(after: one), "2")
    check(tree.index(before: end), "7")
    check(tree.index(end, offsetBy: -3), "5")
    var position = one
    tree.formIndex(&position, offsetBy: 7)
    XCTAssertTrue(tree.isEnd(position))

    func checkLimit(_ start: Tree.Index, _ limit: Tree.Index, _ distance: Int, _ expected: String) {
      guard let reached = tree.index(start, offsetBy: distance, limitedBy: limit) else {
        return XCTFail("Expected to reach the limit")
      }
      check(reached, expected)
      let past = distance + distance.signum()
      XCTAssertNil(tree.index(start, offsetBy: past, limitedBy: limit))
      var index = start
      XCTAssertFalse(tree.formIndex(&index, offsetBy: past, limitedBy: limit))
      check(index, expected)
    }
    checkLimit(one, five, 4, "5")
    checkLimit(one, currentFive, 4, "5")
    checkLimit(five, one, -4, "1")

    XCTAssertTrue(tree.containsSubrange(one ..< currentOne))
    XCTAssertTrue(tree.containsSubrange(one ... currentOne))
    XCTAssertTrue(tree[one ..< currentOne].isEmpty)
    XCTAssertEqual(tree[one ... currentOne].map(label), ["1"])
    XCTAssertTrue(tree.containsSubrange(one ..< five))
    XCTAssertTrue(tree.containsSubrange(one ... five))
    XCTAssertEqual(tree[one ..< five].map(label), ["1", "2", "3", "4"])
    XCTAssertEqual(tree[one ... five].map(label), ["1", "2", "3", "4", "5"])
    XCTAssertFalse(tree.containsSubrange(tree.lowerBound(2) ... one))

    XCTAssertTrue(tree.containsSubrange(..<one))
    XCTAssertTrue(tree.containsSubrange(...one))
    XCTAssertTrue(tree.containsSubrange(one...))
    XCTAssertTrue(tree.containsSubrange(..<end))
    XCTAssertTrue(tree.containsSubrange(end...))
    XCTAssertFalse(tree.containsSubrange(...end))
    XCTAssertEqual(tree[..<one].map(label), ["-1", "0"])
    XCTAssertEqual(tree[...one].map(label), ["-1", "0", "1"])
    XCTAssertEqual(tree[one...].map(label), ["1", "2", "3", "4", "5", "6", "7"])
    XCTAssertEqual(tree[..<end].map(label), tree.map(label))
    XCTAssertTrue(tree[end...].isEmpty)

    XCTAssertTrue(tree.containsSubrange(ones))
    XCTAssertTrue(tree.containsSubrange(gap))
    XCTAssertTrue(tree.containsSubrange(last))
    XCTAssertEqual(tree[ones].map(label), ["1", "2", "3", "4"])
    XCTAssertTrue(tree[gap].isEmpty)
    check(tree[gap].startIndex, "5")
    XCTAssertEqual(tree[last].map(label), ["6", "7"])
    XCTAssertEqual(tree[tree.equalRange(1)].map(label), ["1"])
    XCTAssertEqual(tree[tree.equalRange(2)].map(label), ["2"])

    XCTAssertEqual(original.map(label), ["0", "1", "5", "6"])
    XCTAssertEqual(middle.map(label), ["0", "1", "3", "5", "6"])
  }

  func test_multiMap_savedIndicesAndRangesAcrossSuccessiveCopies() {
    typealias Tree = RedBlackTreeMultiMap<Int, String>
    func label(_ element: Tree.Element) -> String {
      let key = element.value == "1a" || element.value == "1b" ? "1" : element.value
      XCTAssertEqual(String(element.key), key)
      return element.value
    }

    var original = Tree()
    original.insert(key: 5, value: "5")
    original.insert(key: 1, value: "1a")
    original.insert(key: 6, value: "6")
    original.insert(key: 0, value: "0")
    original.insert(key: 1, value: "1b")
    let one = original.index(before: original.upperBound(1))
    let end = original.endIndex
    let ones = original.equalRange(1)
    let gap = original.equalRange(2)
    let last = original.equalRange(6)

    var middle = original
    middle.insert(key: 3, value: "3")
    let five = middle.lowerBound(5)
    var tree = middle
    tree.insert(key: 2, value: "2")
    tree.insert(key: 4, value: "4")
    tree.insert(key: 7, value: "7")
    tree.insert(key: -1, value: "-1")

    let currentOne = tree.index(before: tree.upperBound(1))
    let currentFive = tree.lowerBound(5)
    XCTAssertEqual(tree.distance(from: one, to: five), 4)
    XCTAssertEqual(tree.distance(from: currentFive, to: one), -4)
    XCTAssertEqual(tree.distance(from: end, to: one), -7)
    XCTAssertEqual(tree.distance(from: one, to: currentOne), 0)

    func check(_ index: Tree.Index, _ expected: String, line: UInt = #line) {
      guard tree.isElement(at: index) else { return XCTFail("Expected an element", line: line) }
      XCTAssertEqual(label(tree[index]), expected, line: line)
    }
    check(tree.index(after: one), "2")
    check(tree.index(before: end), "7")
    check(tree.index(end, offsetBy: -3), "5")
    var position = one
    tree.formIndex(&position, offsetBy: 7)
    XCTAssertTrue(tree.isEnd(position))

    func checkLimit(_ start: Tree.Index, _ limit: Tree.Index, _ distance: Int, _ expected: String) {
      guard let reached = tree.index(start, offsetBy: distance, limitedBy: limit) else {
        return XCTFail("Expected to reach the limit")
      }
      check(reached, expected)
      let past = distance + distance.signum()
      XCTAssertNil(tree.index(start, offsetBy: past, limitedBy: limit))
      var index = start
      XCTAssertFalse(tree.formIndex(&index, offsetBy: past, limitedBy: limit))
      check(index, expected)
    }
    checkLimit(one, five, 4, "5")
    checkLimit(one, currentFive, 4, "5")
    checkLimit(five, one, -4, "1b")

    XCTAssertTrue(tree.containsSubrange(one ..< currentOne))
    XCTAssertTrue(tree.containsSubrange(one ... currentOne))
    XCTAssertTrue(tree[one ..< currentOne].isEmpty)
    XCTAssertEqual(tree[one ... currentOne].map(label), ["1b"])
    XCTAssertTrue(tree.containsSubrange(one ..< five))
    XCTAssertTrue(tree.containsSubrange(one ... five))
    XCTAssertEqual(tree[one ..< five].map(label), ["1b", "2", "3", "4"])
    XCTAssertEqual(tree[one ... five].map(label), ["1b", "2", "3", "4", "5"])
    XCTAssertFalse(tree.containsSubrange(tree.lowerBound(2) ... one))

    XCTAssertTrue(tree.containsSubrange(..<one))
    XCTAssertTrue(tree.containsSubrange(...one))
    XCTAssertTrue(tree.containsSubrange(one...))
    XCTAssertTrue(tree.containsSubrange(..<end))
    XCTAssertTrue(tree.containsSubrange(end...))
    XCTAssertFalse(tree.containsSubrange(...end))
    XCTAssertEqual(tree[..<one].map(label), ["-1", "0", "1a"])
    XCTAssertEqual(tree[...one].map(label), ["-1", "0", "1a", "1b"])
    XCTAssertEqual(tree[one...].map(label), ["1b", "2", "3", "4", "5", "6", "7"])
    XCTAssertEqual(tree[..<end].map(label), tree.map(label))
    XCTAssertTrue(tree[end...].isEmpty)

    XCTAssertTrue(tree.containsSubrange(ones))
    XCTAssertTrue(tree.containsSubrange(gap))
    XCTAssertTrue(tree.containsSubrange(last))
    XCTAssertEqual(tree[ones].map(label), ["1a", "1b", "2", "3", "4"])
    XCTAssertTrue(tree[gap].isEmpty)
    check(tree[gap].startIndex, "5")
    XCTAssertEqual(tree[last].map(label), ["6", "7"])
    XCTAssertEqual(tree[tree.equalRange(1)].map(label), ["1a", "1b"])
    XCTAssertEqual(tree[tree.equalRange(2)].map(label), ["2"])

    XCTAssertEqual(original.map(label), ["0", "1a", "1b", "5", "6"])
    XCTAssertEqual(middle.map(label), ["0", "1a", "1b", "3", "5", "6"])
  }
}

extension EtcTests {

  func test_set_iteratorsKeepTheirOwnMembersAcrossUpdateAndRemoval() {
    var set: RedBlackTreeSet<LabeledKey> = [
      .init(order: 0, label: "a"), .init(order: 1, label: "b"),
      .init(order: 2, label: "c"), .init(order: 3, label: "d"),
    ]
    var before = set.makeIterator()
    XCTAssertEqual(before.next()?.label, "a")
    set.update(with: .init(order: 1, label: "x"))
    var after = set.makeIterator()
    XCTAssertEqual(after.next()?.label, "a")
    set.removeAll()

    XCTAssertEqual(before.next()?.label, "b")
    XCTAssertEqual(after.next()?.label, "x")
    for label in ["c", "d"] {
      XCTAssertEqual(before.next()?.label, label)
      XCTAssertEqual(after.next()?.label, label)
    }
    for _ in 0..<2 {
      XCTAssertNil(before.next())
      XCTAssertNil(after.next())
    }
    XCTAssertTrue(set.isEmpty)
  }

  func test_multiSet_iteratorsKeepTheirOwnMembersAcrossUpdateAndRemoval() {
    var set: RedBlackTreeMultiSet<LabeledKey> = [
      .init(order: 1, label: "a"), .init(order: 1, label: "b"),
      .init(order: 1, label: "c"), .init(order: 2, label: "d"),
    ]
    var before = set.makeIterator()
    XCTAssertEqual(before.next()?.label, "a")
    let second = set.index(after: set.startIndex)
    set.update(.init(order: 1, label: "x"), at: second)
    var after = set.makeIterator()
    XCTAssertEqual(after.next()?.label, "a")
    set.removeAll()

    XCTAssertEqual(before.next()?.label, "b")
    XCTAssertEqual(after.next()?.label, "x")
    for label in ["c", "d"] {
      XCTAssertEqual(before.next()?.label, label)
      XCTAssertEqual(after.next()?.label, label)
    }
    for _ in 0..<2 {
      XCTAssertNil(before.next())
      XCTAssertNil(after.next())
    }
    XCTAssertTrue(set.isEmpty)
  }

  func test_dictionary_iteratorsKeepTheirOwnPairsAcrossUpdateAndRemoval() throws {
    var map: RedBlackTreeDictionary<Int, Int?> = [0: 0, 1: nil, 2: 2, 3: 3]
    var before = map.makeIterator()
    let first = try XCTUnwrap(before.next())
    XCTAssertEqual(first.key, 0)
    XCTAssertEqual(first.value, 0)
    map.updateValue(9, forKey: 1)
    var after = map.makeIterator()
    let start = try XCTUnwrap(after.next())
    XCTAssertEqual(start.key, 0)
    XCTAssertEqual(start.value, 0)
    map.removeAll()

    for position in 1...3 {
      let old = try XCTUnwrap(before.next())
      let new = try XCTUnwrap(after.next())
      XCTAssertEqual(old.key, position)
      XCTAssertEqual(new.key, position)
      XCTAssertEqual(old.value, position == 1 ? nil : position)
      XCTAssertEqual(new.value, position == 1 ? 9 : position)
    }
    for _ in 0..<2 {
      XCTAssertNil(before.next())
      XCTAssertNil(after.next())
    }
    XCTAssertTrue(map.isEmpty)
  }

  func test_multiMap_iteratorsKeepTheirOwnPairsAcrossUpdateAndRemoval() throws {
    var map: RedBlackTreeMultiMap<Int, Int?> = [(1, 0), (1, nil), (1, 2), (1, 3)]
    var before = map.makeIterator()
    let first = try XCTUnwrap(before.next())
    XCTAssertEqual(first.key, 1)
    XCTAssertEqual(first.value, 0)
    let second = map.index(after: map.startIndex)
    map.updateValue(9, at: second)
    var after = map.makeIterator()
    let start = try XCTUnwrap(after.next())
    XCTAssertEqual(start.key, 1)
    XCTAssertEqual(start.value, 0)
    map.removeAll()

    for position in 1...3 {
      let old = try XCTUnwrap(before.next())
      let new = try XCTUnwrap(after.next())
      XCTAssertEqual(old.key, 1)
      XCTAssertEqual(new.key, 1)
      XCTAssertEqual(old.value, position == 1 ? nil : position)
      XCTAssertEqual(new.value, position == 1 ? 9 : position)
    }
    for _ in 0..<2 {
      XCTAssertNil(before.next())
      XCTAssertNil(after.next())
    }
    XCTAssertTrue(map.isEmpty)
  }

  func test_multiMap_pairIteratorStopsAtRemovedUpperBoundWithinKeyGroup() throws {
    var map: RedBlackTreeMultiMap<Int, Int> = [
      (0, 0), (1, 1), (1, 2), (1, 3), (1, 4), (1, 5), (2, 6),
    ]
    let lower = map.lowerBound(1)
    let upper = map.index(before: map.upperBound(1))
    var iterator = map[lower ..< upper].makeIterator()
    let first = try XCTUnwrap(iterator.next())
    XCTAssertEqual(first.key, 1)
    XCTAssertEqual(first.value, 1)
    map.eraseMulti(1)
    map.insert(key: 1, value: 9)

    for value in 2...4 {
      let pair = try XCTUnwrap(iterator.next())
      XCTAssertEqual(pair.key, 1)
      XCTAssertEqual(pair.value, value)
    }
    XCTAssertNil(iterator.next())
    XCTAssertNil(iterator.next())
    XCTAssertEqual(map.map(\.value), [0, 9, 6])
  }

  func test_multiMap_keyIteratorKeepsEquivalentKeysAfterGroupReplacement() {
    let b = LabeledKey(order: 1, label: "b")
    var map: RedBlackTreeMultiMap<LabeledKey, Int> = [
      (.init(order: 0, label: "a"), 0), (b, 1),
      (.init(order: 1, label: "c"), 2), (.init(order: 1, label: "d"), 3),
    ]
    var keys = map.keys.makeIterator()
    XCTAssertEqual(keys.next()?.label, "a")
    map.eraseMulti(b)
    map.insert(key: .init(order: 1, label: "x"), value: 9)

    for label in ["b", "c", "d"] {
      XCTAssertEqual(keys.next()?.label, label)
    }
    XCTAssertNil(keys.next())
    XCTAssertNil(keys.next())
    XCTAssertEqual(map.map(\.key.label), ["a", "x"])
  }

  func test_dictionary_valuesIteratorKeepsUnreadValuesAfterSwap() {
    var dictionary: RedBlackTreeDictionary<Int, Int?> = [0: 0, 1: nil, 2: 2, 3: 3]
    var values = dictionary.values.makeIterator()
    XCTAssertEqual(values.next(), .some(.some(0)))
    let i = dictionary.lowerBound(1)
    let j = dictionary.lowerBound(2)
    dictionary.values.swapAt(i, j)

    XCTAssertEqual(values.next(), .some(.none))
    XCTAssertEqual(values.next(), .some(.some(2)))
    XCTAssertEqual(values.next(), .some(.some(3)))
    XCTAssertEqual(values.next(), .none)
    XCTAssertEqual(values.next(), .none)
    XCTAssertEqual(Array(dictionary.values), [0, 2, nil, 3])
  }

  func test_multiMap_groupIteratorDistinguishesStoredNilFromEndAfterErasure() {
    func makeMap() -> RedBlackTreeMultiMap<Int, Int?> {
      [(0, 0), (1, 1), (1, nil), (1, 3), (2, 4)]
    }

    do {
      var map = makeMap()
      var iterator = map[1].makeIterator()
      XCTAssertEqual(iterator.next(), .some(.some(1)))
      map.eraseMulti(1)
      map.insert(key: 1, value: 9)

      XCTAssertEqual(iterator.next(), .some(.none))
      XCTAssertEqual(iterator.next(), .some(.some(3)))
      XCTAssertEqual(iterator.next(), .none)
      XCTAssertEqual(iterator.next(), .none)
      XCTAssertEqual(map.map(\.value), [0, 9, 4])
    }

    do {
      var group = makeMap()[1]
      var iterator = group.makeIterator()
      XCTAssertEqual(iterator.next(), .some(.some(1)))
      group.erase()

      XCTAssertEqual(iterator.next(), .some(.none))
      XCTAssertEqual(iterator.next(), .some(.some(3)))
      XCTAssertEqual(iterator.next(), .none)
      XCTAssertEqual(iterator.next(), .none)
      XCTAssertTrue(group.isEmpty)
    }
  }
}

extension EtcTests {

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

  private struct SinglePassWithLowerBound<Element>: Sequence {
    let input: SinglePassSequence<Element>

    init(_ elements: [Element]) { input = SinglePassSequence(elements) }

    var underestimatedCount: Int { input.isExhausted ? 0 : 1 }

    func makeIterator() -> SinglePassSequence<Element>.Iterator { input.makeIterator() }
  }

  func test_setInitializers_readBeyondPositiveUnderestimatedCount() {
    let unique = SinglePassWithLowerBound([3, 1, 3, 2])
    let set = RedBlackTreeSet(unique)
    XCTAssertTrue(unique.input.isExhausted)
    XCTAssertEqual(Array(set), [1, 2, 3])

    let multi = SinglePassWithLowerBound([3, 1, 3, 2])
    let multiSet = RedBlackTreeMultiSet(multi)
    XCTAssertTrue(multi.input.isExhausted)
    XCTAssertEqual(Array(multiSet), [1, 2, 3, 3])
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

extension EtcTests {

  func test_dictionary_singlePassMergeCombinesNilValuesAndRepeatedKeys() {
    func check(
      _ original: RedBlackTreeDictionary<Int, Int?>,
      _ pairs: [(Int, Int?)],
      calls expectedCalls: [[Int?]: Int],
      result expected: RedBlackTreeDictionary<Int, Int?>,
      line: UInt = #line
    ) {
      let keys = original.map(\.key)
      let values = original.map(\.value)
      for useMutatingMerge in [true, false] {
        let input = SinglePassSequence(pairs)
        var calls: [[Int?]: Int] = [:]
        func combine(_ old: Int?, _ new: Int?) -> Int? {
          calls[[old, new], default: 0] += 1
          return (old ?? 10) * 10 + (new ?? 9)
        }

        var result = original
        if useMutatingMerge {
          result.merge(input, uniquingKeysWith: combine)
        } else {
          result = original.merging(input, uniquingKeysWith: combine)
        }

        XCTAssertTrue(input.isExhausted, line: line)
        XCTAssertEqual(calls, expectedCalls, line: line)
        XCTAssertEqual(result, expected, line: line)
        XCTAssertEqual(original.map(\.key), keys, line: line)
        XCTAssertEqual(original.map(\.value), values, line: line)
      }
    }

    check(
      [1: nil, 2: 7], [(1, 2), (2, nil), (1, 3)],
      calls: [[nil, 2]: 1, [7, nil]: 1, [102, 3]: 1],
      result: [1: 1023, 2: 79])
    check(
      [:], [(2, 4), (1, nil), (2, 3), (1, 6)],
      calls: [[4, 3]: 1, [nil, 6]: 1],
      result: [1: 106, 2: 43])
    check(
      [0: 8], [(3, nil), (5, 4), (3, 6), (5, 2)],
      calls: [[nil, 6]: 1, [4, 2]: 1],
      result: [0: 8, 3: 106, 5: 42])
  }

  func test_dictionary_singlePassMergePropagatesErrorWithAccumulatedValueAndIncomingNil() {
    struct Stop: Error, Equatable {
      let call: Int
      let old: Int?
      let new: Int?
    }
    let original: RedBlackTreeDictionary<Int, Int?> = [1: 4]
    for useMutatingMerge in [true, false] {
      let input = SinglePassSequence<(Int, Int?)>([(1, 2), (1, nil), (1, 9), (1, 10)])
      var calls: [[Int?]] = []
      func combine(_ old: Int?, _ new: Int?) throws -> Int? {
        calls.append([old, new])
        if calls.count == 2 { throw Stop(call: calls.count, old: old, new: new) }
        return (old ?? 10) * 10 + (new ?? 9)
      }

      let expected = Stop(call: 2, old: 42, new: nil)
      if useMutatingMerge {
        var copy = original
        XCTAssertThrowsError(try copy.merge(input, uniquingKeysWith: combine)) {
          XCTAssertEqual($0 as? Stop, expected)
        }
        let keys = copy.map(\.key)
        XCTAssertEqual(copy.count, keys.count)
        copy[2] = 20
        XCTAssertEqual(copy.removeValue(forKey: 2), .some(.some(20)))
        XCTAssertEqual(copy.map(\.key), keys)
        XCTAssertEqual(copy.count, keys.count)
      } else {
        XCTAssertThrowsError(try original.merging(input, uniquingKeysWith: combine)) {
          XCTAssertEqual($0 as? Stop, expected)
        }
      }
      XCTAssertEqual(calls, [[4, 2], [42, nil]])
      XCTAssertEqual(original, [1: 4])
    }
  }

  func test_dictionary_mergePreservesSavedPositionsAndRangeAcrossInsertionAndUpdate() {
    let original: RedBlackTreeDictionary<Int, Int?> = [2: 20, 4: 40]
    let two = original.startIndex
    let four = original.index(after: two)
    let range = two ..< four
    let end = original.endIndex
    func combine(_ old: Int?, _ new: Int?) -> Int? { (old ?? 10) * 10 + (new ?? 9) }

    for useSequence in [true, false] {
      var copy = original
      if useSequence {
        let input = SinglePassSequence<(Int, Int?)>([(1, 10), (2, 3), (3, 30)])
        copy.merge(input, uniquingKeysWith: combine)
        XCTAssertTrue(input.isExhausted)
      } else {
        let other: RedBlackTreeDictionary<Int, Int?> = [1: 10, 2: 3, 3: 30]
        copy.merge(other, uniquingKeysWith: combine)
        XCTAssertEqual(other, [1: 10, 2: 3, 3: 30])
      }

      XCTAssertEqual(copy, [1: 10, 2: 203, 3: 30, 4: 40])
      guard copy.isElement(at: two), copy.isElement(at: four) else {
        return XCTFail("Expected both saved positions to remain valid")
      }
      XCTAssertEqual(copy[two].key, 2)
      XCTAssertEqual(copy[two].value, 203)
      XCTAssertEqual(copy[four].key, 4)
      XCTAssertEqual(copy[four].value, 40)
      guard copy.containsSubrange(range) else { return XCTFail("Lost saved range") }
      XCTAssertEqual(copy[range].map(\.key), [2, 3])
      XCTAssertEqual(copy[range].map(\.value), [203, 30])
      XCTAssertTrue(copy.isEnd(end))
      XCTAssertEqual(original, [2: 20, 4: 40])
    }
  }

  func test_dictionary_mergeCombinesCollisionsBeyondUnderestimatedCount() {
    let original: RedBlackTreeDictionary<Int, Int?> = [0: 7]
    for useMutatingMerge in [true, false] {
      let input = SinglePassWithLowerBound<(Int, Int?)>([(1, 2), (0, 3), (1, 4)])
      var calls: [[Int?]: Int] = [:]
      func combine(_ old: Int?, _ new: Int?) -> Int? {
        calls[[old, new], default: 0] += 1
        return (old ?? 10) * 10 + (new ?? 9)
      }

      var result = original
      if useMutatingMerge {
        result.merge(input, uniquingKeysWith: combine)
      } else {
        result = original.merging(input, uniquingKeysWith: combine)
      }
      XCTAssertTrue(input.input.isExhausted)
      XCTAssertEqual(calls, [[7, 3]: 1, [2, 4]: 1])
      XCTAssertEqual(result, [0: 73, 1: 24])
      XCTAssertEqual(original, [0: 7])
    }
  }

  func test_dictionary_mergeWithDictionaryCombinesNilOnEitherSide() {
    let original: RedBlackTreeDictionary<Int, Int?> = [1: nil, 2: 7]
    let other: RedBlackTreeDictionary<Int, Int?> = [1: 2, 2: nil]
    for useMutatingMerge in [true, false] {
      var calls: [[Int?]: Int] = [:]
      func combine(_ old: Int?, _ new: Int?) -> Int? {
        calls[[old, new], default: 0] += 1
        return (old ?? 10) * 10 + (new ?? 9)
      }

      var result = original
      if useMutatingMerge {
        result.merge(other, uniquingKeysWith: combine)
      } else {
        result = original.merging(other, uniquingKeysWith: combine)
      }
      XCTAssertEqual(calls, [[nil, 2]: 1, [7, nil]: 1])
      XCTAssertEqual(result, [1: 102, 2: 79])
      XCTAssertEqual(original, [1: nil, 2: 7])
      XCTAssertEqual(other, [1: 2, 2: nil])
    }
  }
}

extension EtcTests {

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
