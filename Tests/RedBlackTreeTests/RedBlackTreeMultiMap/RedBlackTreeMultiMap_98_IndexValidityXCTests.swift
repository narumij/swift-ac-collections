#if DEBUG
@testable import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapIndexValidityXCTests: RedBlackTreeTestCase {

  func testEmptyArrayLiteralUsesReadOnlyStorage() {
    let multiMap: RedBlackTreeMultiMap<Int, Int> = []

    XCTAssertTrue(multiMap.__tree_.isReadOnly)
  }

  func testEmptyDictionaryLiteralUsesReadOnlyStorage() {
    let multiMap: RedBlackTreeMultiMap<Int, Int> = [:]

    XCTAssertTrue(multiMap.__tree_.isReadOnly)
  }

  func testUnsafeRawIndicesAreValidOnlyForLiveNodes() {
    let multiMap: RedBlackTreeMultiMap = [
      (1, "a"), (2, "b"), (3, "c"), (4, "d"), (5, "e"),
    ]
    typealias Index = RedBlackTreeMultiMap<Int, String>.Index

    XCTAssertEqual(
      Index.unsafe(tree: multiMap.__tree_, rawTag: .end).value,
      .end
    )
    XCTAssertEqual(
      Index.unsafe(tree: multiMap.__tree_, rawTag: 5).value,
      .nullptr
    )
    XCTAssertFalse(
      multiMap.isElement(
        at: .unsafe(tree: multiMap.__tree_, rawTag: .nullptr as _TrackingTag)
      )
    )
    for rawTag in 0 ..< 5 {
      XCTAssertTrue(
        multiMap.isElement(
          at: .unsafe(tree: multiMap.__tree_, rawTag: _TrackingTag(rawTag))
        )
      )
    }
    XCTAssertFalse(
      multiMap.isElement(at: .unsafe(tree: multiMap.__tree_, rawTag: 5))
    )
  }

  func testSubrangeRejectsRawIndicesOutsideItsBounds() {
    let base: RedBlackTreeMultiMap = [
      (1, "a"), (2, "b"), (3, "c"), (4, "d"), (5, "e"), (6, "f"), (7, "g"),
    ]
    let range = base.elements(in: 2 ..< 6)
    typealias Index = RedBlackTreeMultiMap<Int, String>.Index

    XCTAssertEqual(Index.unsafe(tree: range.__tree_, rawTag: .end).value, .end)
    XCTAssertEqual(Index.unsafe(tree: range.__tree_, rawTag: 5).value, 5)
    XCTAssertFalse(
      range.isValid(
        index: .unsafe(tree: range.__tree_, rawTag: .nullptr as _TrackingTag)
      )
    )
    XCTAssertFalse(
      range.isValid(index: .unsafe(tree: range.__tree_, rawTag: 0))
    )
    for rawTag in 1 ... 5 {
      XCTAssertTrue(
        range.isValid(
          index: .unsafe(tree: range.__tree_, rawTag: _TrackingTag(rawTag))
        )
      )
    }
    XCTAssertFalse(
      range.isValid(index: .unsafe(tree: range.__tree_, rawTag: 6))
    )
  }

  func testStaleIndexAfterSlotRecycledWithNewGenerationIsRejected() {
    var multiMap = RedBlackTreeMultiMap<Int, Int>(
      keysWithValues: (0 ..< 10).map { ($0, $0) }
    )
    let stale = multiMap.index(after: multiMap.startIndex)  // 1を指す

    multiMap.eraseMulti(1)
    multiMap.insert(key: 1, value: 1)  // 同じスロットが新しい世代で再利用される可能性がある

    XCTAssertFalse(multiMap.isElement(at: stale))
  }

  /// 発行元を手放した後も、CoWコピーに残る要素へIndexを解決できること。
  func testIndexFromFreedOriginResolvesInSurvivingCopy() {
    typealias Collection = RedBlackTreeMultiMap<Int, String>

    @inline(never)
    func makeSurvivingCopyAndIndex() -> (Collection, Collection.Index) {
      let source: Collection = [(0, "a"), (1, "b"), (1, "c"), (2, "d")]
      var copy = source
      copy.insert((3, "e"))
      let index = source.firstIndex(of: 1)!
      return (copy, index)
    }

    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertTrue(copy.isElement(at: index))
  }

  /// コピー側で対象要素を削除・再挿入した後、発行元のIndexは拒否されること。
  func
    testIndexFromFreedOriginIsRejectedAfterRemovalAndReinsertionInCopy()
  {
    typealias Collection = RedBlackTreeMultiMap<Int, String>

    @inline(never)
    func makeSurvivingCopyAndIndex() -> (Collection, Collection.Index) {
      let source: Collection = [(0, "a"), (1, "b"), (1, "c"), (2, "d")]
      var copy = source
      copy.remove(at: copy.firstIndex(of: 1)!)
      copy.insert((1, "z"))
      return (copy, source.firstIndex(of: 1)!)
    }

    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertEqual(copy.count, 4, "削除・再挿入後のcopyの要素数は元と同じ")
    XCTAssertFalse(copy.isElement(at: index))
  }
}
#endif

#if DEBUG
extension RedBlackTreeMultiMapIndexValidityXCTests {
  #if false
  // 性能退行があるので、RBT-071で再検討
  /// removeAll(keepingCapacity: true)の前に取ったIndexは無効と判定されること
  /// （有効と判定されると解放済みの要素を読む。ASanでheap-use-after-free）。
  func testIndexBeforeRemoveAllKeepingCapacityIsInvalid() {
    var c = RedBlackTreeMultiMap(keysWithValues: [(1, 1)])
    let index = c.startIndex
    c.removeAll(keepingCapacity: true)
    XCTAssertFalse(c.isElement(at: index))
  }
  #endif

  /// 解放済みの木のIndexを文字列化しても、解放済みのノードを読まないこと（ASanでheap-use-after-free）。
  func testDescribingIndexOfFreedTreeDoesNotReadFreedMemory() {
    func make() -> RedBlackTreeMultiMap<Int, Int>.Index {
      let c = RedBlackTreeMultiMap(keysWithValues: (1 ... 5).map { ($0, $0) })
      return c.index(after: c.startIndex)
    }
    let index = make()
    XCTAssertFalse(String(describing: index).isEmpty)
  }
}
#endif
