@testable import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiSetIndexRangeTests: RedBlackTreeTestCase {

  func testIsElementAndIsEndDistinguishElementFromEnd() {
    let multiset: RedBlackTreeMultiSet = [0, 1, 1, 2]

    XCTAssertTrue(multiset.isElement(at: multiset.startIndex))
    XCTAssertFalse(multiset.isEnd(multiset.startIndex))
    XCTAssertFalse(multiset.isElement(at: multiset.endIndex))
    XCTAssertTrue(multiset.isEnd(multiset.endIndex))
  }

  func testIsEndRecognizesEmptyMultiSetEndIndex() {
    let multiset = RedBlackTreeMultiSet<Int>()

    XCTAssertFalse(multiset.isElement(at: multiset.endIndex))
    XCTAssertTrue(multiset.isEnd(multiset.endIndex))
  }

  func testIsElementAndIsEndRejectStaleIndex() {
    var multiset: RedBlackTreeMultiSet = [0, 1, 1, 2]
    let index = multiset.firstIndex(of: 1)!

    XCTAssertEqual(multiset.remove(at: index), 1)
    XCTAssertFalse(multiset.isElement(at: index))
    XCTAssertFalse(multiset.isEnd(index))
  }

  func testIsElementAndIsEndResolveIndicesInCopiedTree() {
    let source: RedBlackTreeMultiSet = [0, 1, 1, 2]
    let copy = source

    XCTAssertTrue(copy.isElement(at: source.firstIndex(of: 1)!))
    XCTAssertTrue(copy.isEnd(source.endIndex))
  }

  /// 発行元の木が解放されたIndexでも、CoWで分岐して生き残った木では対応する要素へ
  /// 解決できること(`IndexValidity.md`の「デタッチ済み」行)。
  func testIndexOutlivingItsOriginResolvesInSurvivingCopy() {
    @inline(never)
    func makeSurvivingCopyAndIndex() -> (
      RedBlackTreeMultiSet<Int>, RedBlackTreeMultiSet<Int>.Index
    ) {
      let source: RedBlackTreeMultiSet = [0, 1, 1, 2]
      var copy = source
      copy.insert(3)  // CoWでcopyが専用のバッファを持ち、sourceは元のバッファを持つ
      return (copy, source.firstIndex(of: 1)!)
    }

    // ここでsourceのバッファが解放され、Indexの発行元は失われる
    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertTrue(copy.isElement(at: index))
    XCTAssertEqual(copy[index], 1)
  }

  /// 発行元の木が解放されたIndexは、生き残った木で対応するnodeが削除・再利用されて
  /// いれば拒否されること(`IndexValidity.md`の「デタッチ済み + 世代違い」行)。
  func testIndexOutlivingItsOriginIsRejectedAfterSurvivingCopyRecyclesItsNode()
  {
    @inline(never)
    func makeSurvivingCopyAndIndex() -> (
      RedBlackTreeMultiSet<Int>, RedBlackTreeMultiSet<Int>.Index
    ) {
      let source: RedBlackTreeMultiSet = [0, 1, 1, 2]
      var copy = source
      copy.remove(at: copy.firstIndex(of: 1)!)  // CoWが起き、copyでnodeが削除される
      copy.insert(1)  // 同じslotが新しい世代で再利用される
      return (copy, source.firstIndex(of: 1)!)
    }

    let (copy, index) = makeSurvivingCopyAndIndex()

    XCTAssertFalse(copy.isElement(at: index))
    XCTAssertFalse(copy.isEnd(index))
    XCTAssertEqual(copy.count(of: 1), 2, "要素自体はcopyに存在する")
  }
}

@testable import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiSetFormIndexLimitedTests: RedBlackTreeTestCase {

  /// `formIndex(_:offsetBy:limitedBy:)`は、限界に届かなければ移動して`true`、届けば限界で止まって`false`を返すこと。
  func testFormIndexOffsetByLimitedBy() {
    let m = RedBlackTreeMultiSet<Int>([1, 2, 2, 3])
    var i = m.startIndex
    XCTAssertTrue(m.formIndex(&i, offsetBy: 2, limitedBy: m.endIndex))
    XCTAssertEqual(m[i], 2)
    XCTAssertFalse(m.formIndex(&i, offsetBy: 10, limitedBy: m.endIndex))
    XCTAssertEqual(i, m.endIndex)
  }
}

// IndexのComparable準拠はDebugビルドだけにある。
#if DEBUG
extension RedBlackTreeMultiSetIndexRangeTests {
  /// 重複キーとendIndexを含む生きたIndexどうしの`<`が、並び順どおりになること。
  func testLiveIndicesKeepTreeOrderIncludingDuplicatesAndEnd() {
    let tree: RedBlackTreeMultiSet<Int> = [3, 1, 3, 2]
    var indices = [tree.startIndex]
    while indices.last! != tree.endIndex {
      indices.append(tree.index(after: indices.last!))
    }
    withExtendedLifetime(tree) {
      for i in indices.indices {
        for j in indices.indices {
          XCTAssertEqual(indices[i]._index < indices[j]._index, i < j)
        }
      }
    }
  }
}
#endif

// MARK: - CustomStringConvertible / CustomDebugStringConvertible

// 表示の書式は契約ではないので固定しない。削除済みのIndexや、木が先に解放されたIndexを表示しても
// 止まらないことだけを確かめる。
extension RedBlackTreeMultiSetIndexRangeTests {

  func test_description_smoke_forValidEndRemovedAndOrphanedIndices() {
    var container: RedBlackTreeMultiSet<Int> = [1, 3, 3, 5]
    let index = container.lowerBound(3)

    let indices = [index, container.startIndex, container.endIndex]
    for index in indices {
      XCTAssertFalse(index._index.description.isEmpty)
      XCTAssertFalse(index._index.debugDescription.isEmpty)
    }

    let ranges = [container.equalRange(3), container.equalRange(9)]
    for range in ranges {
      XCTAssertFalse(range.description.isEmpty)
      XCTAssertFalse(range.debugDescription.isEmpty)
    }

    let expressions = [
      container.startIndex._index ..< container.endIndex._index,
      container.startIndex._index ... index._index,
      ..<container.endIndex._index,
      ...index._index,
      index._index...,
    ]
    for expression in expressions {
      XCTAssertFalse(expression.description.isEmpty)
      XCTAssertFalse(expression.debugDescription.isEmpty)
    }

    _ = container.remove(at: index)
    XCTAssertFalse(index._index.description.isEmpty)

    var orphan: RedBlackTreeMultiSet<Int>.Index
    do {
      let temporary: RedBlackTreeMultiSet<Int> = [1, 3, 3, 5]
      orphan = temporary.startIndex
    }
    XCTAssertFalse(orphan._index.description.isEmpty)
  }
}
