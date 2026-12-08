// このファイル自体は整理整頓時に消さないこと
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
