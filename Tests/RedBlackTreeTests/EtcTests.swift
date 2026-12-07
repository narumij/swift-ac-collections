// このファイル自体は整理整頓時に消さないこと
import XCTest

#if DEBUG
@testable import RedBlackTreeCollections
#else
import RedBlackTreeCollections
#endif

/// 棚卸し用の雑多な検証置き場。
final class EtcTests: RedBlackTreeTestCase, _UnsafeNodePtrType {

  #if ENABLE_PERFORMANCE_TESTING
  func testRemovingMillionElementsInRandomOrderMatchesRecordedCounts() throws {
    let count = 1_000_000
    var set = RedBlackTreeSet<Int>(0 ..< count)
    var expectedCounts: [Int: Int] = [:]
    for value in 0 ..< count { expectedCounts[value, default: 0] += 1 }

    var rng = SplitMix64(seed: 0)
    let removalOrder = (0 ..< count).shuffled(using: &rng)
    var removedCounts: [Int: Int] = [:]
    var remainingCount = count
    XCTAssertEqual(set.count, count)

    for value in removalOrder {
      let removed = try XCTUnwrap(set.remove(value))
      XCTAssertEqual(removed, value)
      removedCounts[removed, default: 0] += 1
      remainingCount -= 1
      XCTAssertEqual(set.count, remainingCount)
      XCTAssertFalse(set.contains(value))
    }

    XCTAssertEqual(removedCounts, expectedCounts)
    XCTAssertTrue(set.isEmpty)
    XCTAssertEqual(Array(set), [])
  }

  func testRemovingMillionDictionaryElementsInRandomOrderMatchesRecordedCounts()
    throws
  {
    let count = 1_000_000
    var dictionary = RedBlackTreeDictionary<Int, Int>(
      uniqueKeysWithValues: (0 ..< count).map { ($0, $0) }
    )
    var expectedCounts: [Int: Int] = [:]
    for value in 0 ..< count { expectedCounts[value, default: 0] += 1 }

    var rng = SplitMix64(seed: 0)
    let removalOrder = (0 ..< count).shuffled(using: &rng)
    var removedCounts: [Int: Int] = [:]
    var remainingCount = count
    XCTAssertEqual(dictionary.count, count)

    for key in removalOrder {
      let removed = try XCTUnwrap(dictionary.removeValue(forKey: key))
      XCTAssertEqual(removed, key)
      removedCounts[removed, default: 0] += 1
      remainingCount -= 1
      XCTAssertEqual(dictionary.count, remainingCount)
      XCTAssertNil(dictionary[key])
    }

    XCTAssertEqual(removedCounts, expectedCounts)
    XCTAssertTrue(dictionary.isEmpty)
    XCTAssertEqual(Array(dictionary).count, 0)
  }

  func testRemovingMillionMultiSetElementsInRandomOrderMatchesRecordedCounts()
    throws
  {
    let count = 1_000_000
    var set = RedBlackTreeMultiSet<Int>(0 ..< count)
    var expectedCounts: [Int: Int] = [:]
    for value in 0 ..< count { expectedCounts[value, default: 0] += 1 }

    var rng = SplitMix64(seed: 0)
    let removalOrder = (0 ..< count).shuffled(using: &rng)
    var removedCounts: [Int: Int] = [:]
    var remainingCount = count
    XCTAssertEqual(set.count, count)

    for value in removalOrder {
      let index = try XCTUnwrap(set.firstIndex(of: value))
      let removed = set.remove(at: index)
      XCTAssertEqual(removed, value)
      removedCounts[removed, default: 0] += 1
      remainingCount -= 1
      XCTAssertEqual(set.count, remainingCount)
      XCTAssertFalse(set.contains(value))
    }

    XCTAssertEqual(removedCounts, expectedCounts)
    XCTAssertTrue(set.isEmpty)
    XCTAssertEqual(Array(set), [])
  }

  func testRemovingMillionMultiMapElementsInRandomOrderMatchesRecordedCounts()
    throws
  {
    let count = 1_000_000
    var map = RedBlackTreeMultiMap<Int, Int>(
      keysWithValues: (0 ..< count).map { ($0, $0) }
    )
    var expectedCounts: [Int: Int] = [:]
    for value in 0 ..< count { expectedCounts[value, default: 0] += 1 }

    var rng = SplitMix64(seed: 0)
    let removalOrder = (0 ..< count).shuffled(using: &rng)
    var removedCounts: [Int: Int] = [:]
    var remainingCount = count
    XCTAssertEqual(map.count, count)

    for key in removalOrder {
      let index = try XCTUnwrap(map.firstIndex(of: key))
      let removed = map.remove(at: index)
      XCTAssertEqual(removed.key, key)
      XCTAssertEqual(removed.value, key)
      removedCounts[removed.value, default: 0] += 1
      remainingCount -= 1
      XCTAssertEqual(map.count, remainingCount)
      XCTAssertNil(map.firstIndex(of: key))
    }

    XCTAssertEqual(removedCounts, expectedCounts)
    XCTAssertTrue(map.isEmpty)
    XCTAssertEqual(Array(map).count, 0)
  }
  #endif

  override func setUpWithError() throws { try super.setUpWithError() }

  override func tearDownWithError() throws { try super.tearDownWithError() }

  #if false  // RBT-063: 意味論の検討が必要なため、対応は後で行う。
  // 多重系の.lessThanOrEqual/.greaterThanOrEqualが同値の端ではなく途中の要素を指す。
  // findを__find_equal版にしている（unsafe_tree+find.swiftで保留中）ことの影響なので、findの扱いと合わせて判断する。

  #endif

  #if false && ENABLE_EXPERIMENTAL_LRU  // LRUはあとまわし
  // LRUのコピー側でgetしただけで、元の値の追い出し順が変わる。
  func testLRUGetOnCopyDoesNotAffectOriginal() {
    var original = ___LRUMemoizeStorage<Int, Int>(maxCount: 3)
    original[1] = 10
    original[2] = 20
    original[3] = 30
    var copy = original
    _ = copy[1]
    original[4] = 40  // originalだけなら1を追い出す
    original[5] = 50  // originalだけなら2を追い出す
    XCTAssertNil(original[1])
    XCTAssertNil(original[2])
    XCTAssertEqual(original[3], 30)
    XCTAssertEqual(original[4], 40)
    XCTAssertEqual(original[5], 50)
  }

  #endif

  #if false  // 木の作成時の世代管理の問題
  // 空にした木をコピーしてから挿入すると、削除前のIndexが新しい要素に解決する。
  func testIndexOfRemovedElementStaysInvalidAfterCopyingEmptyTree() {
    var set: RedBlackTreeSet<Int> = [1]
    let index = set.startIndex
    set.remove(1)
    var copy = set
    copy.insert(2)
    XCTAssertFalse(copy.isElement(at: index))
  }

  // コピーして両方に挿入すると、片方のIndexがもう片方の別の要素に解決する。
  func testIndexFromDivergedCopyIsNotElementOfOther() {
    var a: RedBlackTreeSet<Int> = [1]
    var b = a
    a.insert(5)
    b.insert(7)
    let index = a.firstIndex(of: 5)!
    XCTAssertFalse(b.isElement(at: index))
  }

  // form系で木を作り直すと、前のIndexが同じ番号の新しいノードに解決する。
  func testIndexIsInvalidAfterFormUnionRebuild() {
    var set = RedBlackTreeSet([0, 2, 4])
    let index = set.firstIndex(of: 4)!
    set.formUnion(RedBlackTreeSet([1, 3]))
    if set.isElement(at: index) { XCTAssertEqual(set[index], 4) }
  }

  #endif

}

// 無関係なジェネリック範囲演算子があると、下の初期化が曖昧になる再現例。
private struct AmbiguousRangeDummy<Element> {}

private func ..< <Element>(
  _ lhs: AmbiguousRangeDummy<Element>, _ rhs: AmbiguousRangeDummy<Element>
) -> AmbiguousRangeDummy<Element> {
  fatalError()
}

extension EtcTests {
  func testDictionaryInitializationWithGenericRangeOperator() {
    let dictionary = RedBlackTreeDictionary(
      keysWithValues: (0..<10).map { ($0, $0) }
    )
    XCTAssertEqual(dictionary.count, 10)
    XCTAssertEqual(dictionary[9], 9)
  }
}

// TSan用：Indexを別スレッドへ渡したときに競合しうる箇所の確認。
// `swift test --sanitize=thread --filter EtcTests/testIndex` で流す想定。
private final class SetBox: @unchecked Sendable {
  var set: RedBlackTreeSet<Int>?
}

extension EtcTests {

  // 木の解放（isDetachedの書込み）と、別スレッドでのIndex.description（isDetachedとノードの読込み）
  func testIndexDescriptionWhileTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let index = box.set!.startIndex
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          _ = index.description
        }
      }
    }
  }

  // 木の解放と、別スレッドで別の木に対してそのIndexを検証する操作
  func testIndexValidationWhileOriginalTreeIsReleased() {
    let other = RedBlackTreeSet(0..<16)
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let index = box.set!.startIndex
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          _ = other.isElement(at: index)
        }
      }
    }
  }
}

extension EtcTests {

  // 木の解放と、別スレッドでのIndexRange.description
  // IndexRangeの説明文は内部Indexのdescription（isDetachedとノードの読込み）を経由する
  func testIndexRangeDescriptionWhileTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let range = box.set!.equalRange(8)
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          _ = range.description
        }
      }
    }
  }

  // 木の解放と、別スレッドでのIndexRangeExpression.description
  func testIndexRangeExpressionDescriptionWhileTreeIsReleased() {
    for _ in 0..<100 {
      let box = SetBox()
      box.set = RedBlackTreeSet(0..<16)
      let expression = box.set!.startIndex ..< box.set!.endIndex
      DispatchQueue.concurrentPerform(iterations: 2) { i in
        if i == 0 {
          box.set = nil
        } else {
          _ = expression.description
        }
      }
    }
  }
}
