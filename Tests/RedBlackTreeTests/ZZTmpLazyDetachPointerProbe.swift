import Foundation
import RedBlackTreeCollections
import XCTest

// 一時ファイル：共有した木から一斉にIndexを作ったときのTSan報告の種類を見る。
final class ZZTmpLazyDetachPointerProbe: XCTestCase {

  func test_sharedFirstIndex() {
    for _ in 0..<200 {
      var base = RedBlackTreeSet(0..<64)
      base.insert(64)  // lazyDetach未生成の新しいバッファにする
      let shared = base
      DispatchQueue.concurrentPerform(iterations: 8) { _ in
        var i = shared.startIndex
        var c = 0
        while i != shared.endIndex {
          c += 1
          i = shared.index(after: i)
        }
        XCTAssertEqual(c, 65)
      }
    }
  }
}
