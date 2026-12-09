#if DEBUG
  import XCTest
  @testable import RedBlackTreeCollections

  // `___graphviz()`の使い方の見本を兼ねる。
  // 出力はGraphvizのdigraphで、`print`した内容をGraphvizのビューアに貼れば木の形を見られる。
  // デバッガからは `p print(set.___graphviz())` で同じものを出せる。
  final class UnsafeTreeV2GraphvizDebugTests: XCTestCase {

    func test_graphviz_drawsLiveAndRecycledNodes() {
      var set: RedBlackTreeSet<Int> = [10, 20, 30, 40]
      set.remove(20)

      let dot = "\(set.___graphviz())"

      // digraphとして出力される
      XCTAssertTrue(dot.hasPrefix("digraph {"))
      XCTAssertTrue(dot.hasSuffix("}"))
      // 要素を持つノードは値をラベルに含む
      for value in [10, 30, 40] {
        XCTAssertTrue(dot.contains("label = \"\(value)\\n"), "missing node for \(value)")
      }
      // 削除した要素は回収済みノードとして灰色で描かれ、回収スタックから破線でたどれる
      XCTAssertFalse(dot.contains("label = \"20\\n"))
      XCTAssertTrue(dot.contains("fillcolor = gray"))
      XCTAssertTrue(dot.contains("stack:s -> "))
      XCTAssertTrue(dot.contains("style = dashed"))
      // ヘッダーに件数と木の不変条件が出る
      XCTAssertTrue(dot.contains("count: 3"))
      XCTAssertTrue(dot.contains("__tree_invariant: true"))
    }
  }
#endif
