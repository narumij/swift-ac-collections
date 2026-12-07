// 順序崩れのテストの前提
// - 赤黒木の形は回転と色の付け替えだけで決まり、キーの比較を使わない。そのため、比較が全順序でなくても、
//   木は正しい赤黒木のままで、範囲を使わない木全体の走査は安全に動く。
// - 問題になるのは、比較の結果を位置の前後として使う場所（Viewの範囲、distance、範囲のerase）だけである。
//   そこは、位置で決め直すか、端を越える前に止めることで、メモリ安全性を守る。
// - 保証するのはメモリ安全性だけで、結果の正しさは保証しない。
//
// Premise of the broken-order tests
// - The shape of a red-black tree is decided only by rotations and recoloring, which do not use key
//   comparison. So even when the comparison is not a total order, the tree stays a valid red-black tree,
//   and whole-tree traversal that uses no range runs safely.
// - The problems arise only where a comparison result is used as the order of positions (view ranges,
//   distance, range erase). Those places keep memory safety by deciding again from positions, or by
//   stopping before passing an end.
// - Only memory safety is guaranteed; the correctness of results is not.

@testable import RedBlackTreeCollections
import XCTest

private typealias BE = RedBlackTreeBoundExpression
private var reversedBounds: RedBlackTreeBoundRangeExpression<BrokenOrderElement>
{
  BE.lowerBound(BrokenOrderElement(1)) ..< BE.upperBound(BrokenOrderElement(2))
}

/// 指定した値で、推移律を満たさない要素の木を作る。既定は{0, 1, 5}。
private func make(
  _ values: [Int] = [0, 1, 5]
) -> RedBlackTreeMultiSet<BrokenOrderElement> {
  var t = RedBlackTreeMultiSet<BrokenOrderElement>()
  for v in values { t.insert(BrokenOrderElement(v)) }
  return t
}

/// 決まった種から作る、0...200の値の並び。
private func seededValues(_ count: Int, seed: UInt64) -> [Int] {
  var g = SplitMix64(seed: seed)
  return (0 ..< count).map { _ in Int.random(in: 0 ... 200, using: &g) }
}


/// `<`が全順序にならない要素で、範囲が逆向きになる場合の振る舞い。
final class RedBlackTreeMultiSetBrokenOrderTests: RedBlackTreeTestCase {

  /// 逆向きの範囲のViewでも、`last`と`popLast()`は範囲外を読まずに`nil`を返し、要素を消さないこと。
  func test_reversedRange_lastAndPopLastReturnNil() {
    let tree = make()

    XCTAssertNil(tree[reversedBounds].last)

    var boundView = tree[reversedBounds]
    XCTAssertNil(boundView.popLast())

    let i = tree.lowerBound(BrokenOrderElement(1))
    let j = tree.upperBound(BrokenOrderElement(2))
    var indexView = tree[i._index ..< j._index]
    XCTAssertNil(indexView.popLast())

    var keyView = tree[BrokenOrderElement(1) ..< BrokenOrderElement(2)]
    XCTAssertNil(keyView.popLast())

    XCTAssertEqual(tree.count, 3)
  }

  /// 逆向きの範囲のViewでも、`first`・`count`・`isEmpty`は止まらずに返り、`first`は木の要素であること。
  func test_reversedRange_firstCountAndIsEmptyReturn() {
    let tree = make()
    let view = tree[reversedBounds]

    if let f = view.first { XCTAssertTrue(tree.contains(f)) }
    XCTAssertGreaterThanOrEqual(view.count, 0)
    _ = view.isEmpty
  }

  /// 逆向きの範囲のViewで先頭から消し続けても、範囲外を読まずに`nil`で止まり、そのあとの`first`も`nil`になること。
  func test_reversedRange_popFirstEndsWithNil() {
    func drain(_ v: inout RedBlackTreeMultiSet<BrokenOrderElement>.View) -> Int?
    {
      var n = 0
      while let x = v.popFirst() {
        _ = x.s.count;
        n += 1;
        if n > 3 { return nil }
      }
      return v.popFirst() == nil ? n : nil
    }

    var tree = make()
    var view = tree[reversedBounds]
    XCTAssertNotNil(drain(&view))
    XCTAssertNil(view.first)

    tree = make()
    var alternating = tree[reversedBounds]
    for _ in 0 ..< 4 {
      _ = alternating.popLast()
      if let x = alternating.popFirst() { _ = x.s.count }
    }
    XCTAssertNil(alternating.popFirst())

    tree = make()
    let i = tree.lowerBound(BrokenOrderElement(1))
    let j = tree.upperBound(BrokenOrderElement(2))
    var indexView = tree[i._index ..< j._index]
    XCTAssertNotNil(drain(&indexView))

    tree = make()
    var keyView = tree[BrokenOrderElement(1) ..< BrokenOrderElement(2)]
    XCTAssertNotNil(drain(&keyView))

    XCTAssertEqual(Array(tree).count, tree.count)
  }

  /// 逆向きの範囲のViewで`removeFirst()`を呼んでも、止まらずに要素を返し、木は壊れず走査できること。
  func test_reversedRange_removeFirstKeepsTreeTraversable() {
    let tree = make()
    var view = tree[reversedBounds]
    _ = view.removeFirst()
    XCTAssertEqual(Array(tree).count, tree.count)
  }

  /// 逆向きの範囲のViewで`erase(where:)`・`removeAll(where:)`を呼んでも、止まらずに返り、木は壊れず走査できること。
  func test_reversedRange_eraseWhereKeepsTreeTraversable() {
    var tree = make()
    var erasing = tree[reversedBounds]
    erasing.erase(where: { _ in true })
    XCTAssertEqual(Array(tree).count, tree.count)

    tree = make()
    var removing = tree[reversedBounds]
    removing.removeAll(where: { _ in true })
    XCTAssertEqual(Array(tree).count, tree.count)
  }

  /// 逆向きの範囲の境界式で`erase`を呼んでも、木は壊れず走査できること。
  func test_reversedBounds_eraseKeepsTreeTraversable() {
    var tree = make()
    tree.erase(reversedBounds)
    XCTAssertEqual(Array(tree).count, tree.count)
    XCTAssertEqual(tree.reversed().count, tree.count)

    tree = make()
    tree.erase(reversedBounds, where: { _ in true })
    XCTAssertEqual(Array(tree).count, tree.count)
  }

  /// 逆向きのIndex範囲でも、`containsSubrange`は止まらずに返ること。
  func test_reversedIndexRange_containsSubrangeReturns() {
    let tree = make()
    _ = tree.containsSubrange(
      tree.lowerBound(BrokenOrderElement(1))._index
        ..< tree.upperBound(BrokenOrderElement(2))._index
    )
  }

  /// 片側だけのキー範囲のViewは、順序が壊れていても走査できること。
  func test_partialKeyRanges_traverse() {
    let tree = make()
    for x in tree[BrokenOrderElement(2)...] { _ = x.s.count }
    for x in tree[..<BrokenOrderElement(1)] { _ = x.s.count }
    for x in tree[...BrokenOrderElement(1)] { _ = x.s.count }
  }

  /// 順序が壊れていても、検索系（`find`・`lowerBound`・`upperBound`・`firstIndex`・`equalRange`・`count`と、
  /// 境界式の`.find`・`.lowerBound`・`.upperBound`）は止まらずに返り、返す位置は木の要素か終端であること（スモークテスト）。
  func test_lookups_returnPositionsInTree() {
    let tree = make(seededValues(60, seed: 9))
    func check(
      _ i: RedBlackTreeMultiSet<BrokenOrderElement>.Index?,
      file: StaticString = #filePath,
      line: UInt = #line
    ) {
      guard let i, i != tree.endIndex else { return }
      XCTAssertTrue(tree.isElement(at: i), file: file, line: line)
      _ = tree[i].s.count
    }
    for v in 0 ... 200 {
      let k = BrokenOrderElement(v)
      check(tree.find(k))
      check(tree.lowerBound(k))
      check(tree.upperBound(k))
      check(tree.firstIndex(of: k))
      check(tree.firstIndex(after: k))
      check(tree.lastIndex(before: k))
      for x in tree[tree.equalRange(k)] { _ = x }
      XCTAssertGreaterThanOrEqual(tree.count(of: k), 0)
      for b in [
        RedBlackTreeBoundExpression.find(k), .lowerBound(k), .upperBound(k),
      ] { if let e = tree[b] { _ = e.s.count } }
    }
  }

  /// 順序が壊れていても、Index版・境界式版の`distance(from:to:)`は、木を先頭から列挙したときの位置の差を返すこと。
  /// 逆向きの範囲（`lowerBound(1)`が`upperBound(2)`より後ろ）でも停止せず、符号付きで返す。
  func test_distance_isDifferenceOfEnumeratedPositions() {
    for tree in [make(), make(seededValues(40, seed: 11))] {
      var indices: [RedBlackTreeMultiSet<BrokenOrderElement>.Index] = []
      var i = tree.startIndex
      while i != tree.endIndex {
        indices.append(i);
        i = tree.index(after: i)
      }
      indices.append(tree.endIndex)
      func position(_ x: RedBlackTreeMultiSet<BrokenOrderElement>.Index) -> Int
      { indices.firstIndex(of: x)! }

      for a in indices {
        for b in indices {
          XCTAssertEqual(
            tree.distance(from: a, to: b),
            position(b) - position(a)
          )
        }
      }

      let lower = tree.lowerBound(BrokenOrderElement(1))
      let upper = tree.upperBound(BrokenOrderElement(2))
      XCTAssertEqual(
        tree.distance(from: lower, to: upper),
        position(upper) - position(lower)
      )
      XCTAssertEqual(
        tree.distance(from: upper, to: lower),
        position(lower) - position(upper)
      )

      var bounds:
        [(
          RedBlackTreeBoundExpression<BrokenOrderElement>,
          RedBlackTreeMultiSet<BrokenOrderElement>.Index
        )] = [(.start, tree.startIndex), (.end, tree.endIndex)]
      for v in [0, 1, 2, 5, 7, 100, 199] {
        bounds.append(
          (
            .lowerBound(BrokenOrderElement(v)),
            tree.lowerBound(BrokenOrderElement(v))
          )
        )
        bounds.append(
          (
            .upperBound(BrokenOrderElement(v)),
            tree.upperBound(BrokenOrderElement(v))
          )
        )
      }
      for (ba, ia) in bounds {
        for (bb, ib) in bounds {
          XCTAssertEqual(
            tree.distance(from: ba, to: bb),
            position(ib) - position(ia)
          )
        }
      }
    }
  }

  /// NaNを含むDoubleでも、`distance(from:to:)`は列挙した位置の差を返すこと（逆向きのIndex範囲と、範囲の外を越える境界式を含む）。
  func test_distanceWithNaN_isDifferenceOfEnumeratedPositions() {
    for data in [[2.0, .nan, 2.0, 1.0], [10.0, .nan, 20.0, 1.0]] {
      var t = RedBlackTreeMultiSet<Double>()
      for x in data { t.insert(x) }
      var indices: [RedBlackTreeMultiSet<Double>.Index] = []
      var i = t.startIndex
      while i != t.endIndex {
        indices.append(i);
        i = t.index(after: i)
      }
      indices.append(t.endIndex)
      func position(_ x: RedBlackTreeMultiSet<Double>.Index) -> Int {
        indices.firstIndex(of: x)!
      }

      for a in indices {
        for b in indices {
          XCTAssertEqual(t.distance(from: a, to: b), position(b) - position(a))
        }
      }
      let upper = t.upperBound(0.5)
      XCTAssertEqual(t.distance(from: t.startIndex, to: upper), position(upper))
      XCTAssertEqual(
        t.distance(
          from: RedBlackTreeBoundExpression.start,
          to: .upperBound(0.5)
        ),
        position(upper)
      )
      XCTAssertEqual(
        t.distance(
          from: RedBlackTreeBoundExpression.upperBound(0.5),
          to: .start
        ),
        -position(upper)
      )
    }
  }

  /// 決まった種の乱数で作った多数の境界式の範囲（逆向きを含む）で、停止しない操作が範囲外を読まずに返り、
  /// 操作後も木を走査できること。メモリ安全性はASan付きの実行（CI）で確かめる。
  func test_randomBoundRanges_nonStoppingOperations() {
    var g = SplitMix64(seed: 12)
    let base = make(seededValues(60, seed: 13))
    for round in 0 ..< 300 {
      let a = BrokenOrderElement(Int.random(in: 0 ... 200, using: &g))
      let b = BrokenOrderElement(Int.random(in: 0 ... 200, using: &g))
      let rangeList: [RedBlackTreeBoundRangeExpression<BrokenOrderElement>] = [
        BE.lowerBound(a) ..< BE.upperBound(b),
        BE.lowerBound(a) ... BE.lowerBound(b),
        BE.upperBound(a) ..< BE.lowerBound(b),
      ]
      for bounds in rangeList {
        var tree = base
        let view = tree[bounds]
        if let e = view.first {
          XCTAssertTrue(tree.contains(e));
          _ = e.s.count
        }
        if let e = view.last {
          XCTAssertTrue(tree.contains(e));
          _ = e.s.count
        }
        XCTAssertGreaterThanOrEqual(view.count, 0)
        _ = view.isEmpty

        var popping = tree[bounds]
        var n = 0
        while let e = popping.popFirst() {
          _ = e.s.count;
          n += 1;
          if n > tree.count { break }
        }
        XCTAssertLessThanOrEqual(n, tree.count)
        popping = tree[bounds]
        n = 0
        while let e = popping.popLast() {
          _ = e.s.count;
          n += 1;
          if n > tree.count { break }
        }
        XCTAssertLessThanOrEqual(n, tree.count)

        var erasing = tree[bounds]
        erasing.erase(where: { _ in round % 2 == 0 })

        tree.erase(bounds)
        XCTAssertEqual(Array(tree).count, tree.count)
        XCTAssertTrue(tree.___tree_invariant_for_fuzz())
        XCTAssertEqual(tree.reversed().count, tree.count)
        tree = base
        tree.erase(bounds, where: { _ in round % 3 == 0 })
        XCTAssertEqual(Array(tree).count, tree.count)
        XCTAssertTrue(tree.___tree_invariant_for_fuzz())
      }
    }
  }

  /// 木を共有したまま、片方で逆向きの範囲を含むViewや境界式の操作をしても、もう片方の中身は変わらず、
  /// 両方とも正しい赤黒木のまま走査できること（Copy-on-Write）。
  func test_sharedTree_mutationsLeaveTheOtherCopyUnchanged() {
    var g = SplitMix64(seed: 18)
    let original = make(seededValues(40, seed: 19))
    let snapshot = original.map(\.v)
    for _ in 0 ..< 100 {
      let a = BrokenOrderElement(Int.random(in: 0 ... 200, using: &g))
      let b = BrokenOrderElement(Int.random(in: 0 ... 200, using: &g))
      let bounds = BE.lowerBound(a) ..< BE.upperBound(b)
      var tree = original

      var view = tree[bounds]
      while view.popFirst() != nil {}
      _ = view.popLast()
      var erasing = tree[bounds]
      erasing.erase(where: { _ in true })
      tree.erase(bounds)
      tree.erase(bounds, where: { _ in true })

      XCTAssertEqual(original.map(\.v), snapshot)
      XCTAssertEqual(original.count, snapshot.count)
      XCTAssertTrue(original.___tree_invariant_for_fuzz())
      XCTAssertEqual(Array(tree).count, tree.count)
      XCTAssertTrue(tree.___tree_invariant_for_fuzz())
    }
  }

  /// 範囲を使わない木全体の操作は、順序が壊れていても止まらず、走査した要素の数が`count`と一致すること。
  func test_wholeTreeOperations_keepCountConsistent() {
    func check(
      _ t: RedBlackTreeMultiSet<BrokenOrderElement>,
      file: StaticString = #filePath,
      line: UInt = #line
    ) {
      XCTAssertEqual(Array(t).count, t.count, file: file, line: line)
      XCTAssertEqual(t.reversed().count, t.count, file: file, line: line)
      XCTAssertTrue(
        t.___tree_invariant_for_fuzz(),
        "赤黒木の不変条件",
        file: file,
        line: line
      )
      _ = t.description
    }

    var t = make()
    for (k, v) in seededValues(3000, seed: 1).enumerated() {
      switch k % 4 {
      case 0: t.insert(BrokenOrderElement(v))
      case 1:
        if let i = t.firstIndex(of: BrokenOrderElement(v)) { t.remove(at: i) }
      case 2: _ = t.popFirst()
      default: _ = t.popLast()
      }
    }
    check(t)
    _ = Array(t.lazy.map { x in x.s.count }).count
    _ = t.lazy.filter { _ in true }.count
    _ = t.hashValue

    t = make(seededValues(60, seed: 2))
    for v in 0 ... 200 {
      _ = t.contains(BrokenOrderElement(v));
      _ = t.firstIndex(of: BrokenOrderElement(v));
      _ = t.lowerBound(BrokenOrderElement(v));
      _ = t.upperBound(BrokenOrderElement(v));
      _ = t.min();
      _ = t.max()
      for x in t[t.equalRange(BrokenOrderElement(v))] { _ = x.s.count }
    }
    check(t)
    for v in seededValues(300, seed: 4) {
      let h = t.lowerBound(BrokenOrderElement((v * 7) % 201))
      _ = t.insert(BrokenOrderElement(v), hint: h)
    }
    check(t)

    let a = make(seededValues(60, seed: 5))
    let b = make(seededValues(60, seed: 6))
    check(a.union(b));
    check(a.intersection(b));
    check(a.difference(b));
    check(a.symmetricDifference(b))
    var u = a;
    u.formUnion(b);
    check(u)
    var n = a;
    n.formIntersection(b);
    check(n)
    var d = a;
    d.formDifference(b);
    check(d)
    var s = a;
    s.formSymmetricDifference(b);
    check(s)
    var c = a;
    c.insert(contentsOf: b);
    check(c)
    check(
      RedBlackTreeMultiSet<BrokenOrderElement>(
        seededValues(200, seed: 8).map(BrokenOrderElement.init)
      )
    )
    _ = a == b
  }

  /// 範囲を使わない木全体の走査は、すべての要素を訪れること。
  func test_wholeTreeIteration_visitsEveryElement() {
    XCTAssertEqual(Array(make()).count, 3)
    XCTAssertEqual(Array(make().reversed()).count, 3)
  }

  /// 順序が壊れた木でも、正しい向きの範囲ならViewと範囲の操作が止まらずに動き、数が合うこと（スモークテスト）。
  /// 範囲の端は、キーの比較と位置の前後が一致するもの（2番目の要素から終端まで）を使う。
  func test_forwardRange_sequenceOperationsSmoke() {
    let tree = make()
    let i0 = tree.index(after: tree.startIndex)
    let i2 = tree.endIndex
    let view = tree[i0._index ..< i2._index]

    var visited = 0
    for x in view {
      _ = x.s.count;
      visited += 1
    }
    XCTAssertEqual(visited, 2)
    XCTAssertEqual(Array(view).count, 2)
    XCTAssertEqual(view.map { x in x.s.count }.count, 2)
    XCTAssertEqual(view.reduce(0) { r, _ in r + 1 }, 2)
    XCTAssertEqual(Array(view.lazy.map { x in x.s.count }).count, 2)
    XCTAssertTrue(view.elementsEqual(Array(view)))
    XCTAssertEqual(view.sorted().count, 2)
    XCTAssertEqual(view.reversed().count, 2)
    XCTAssertNotNil(view.first)
    XCTAssertNotNil(view.last)
    XCTAssertEqual(view.count, 2)
    XCTAssertFalse(view.isEmpty)
    XCTAssertEqual(Array(tree[...]).count, 3)
    XCTAssertEqual(
      Array(tree[tree.startIndex._index ..< tree.index(after: tree.startIndex)._index]).count,
      1
    )

    var popping = tree[i0._index ..< i2._index]
    var n = 0
    while popping.popFirst() != nil { n += 1 }
    XCTAssertEqual(n, 2)
    popping = tree[i0._index ..< i2._index]
    n = 0
    while popping.popLast() != nil { n += 1 }
    XCTAssertEqual(n, 2)
    var removing = tree[i0._index ..< i2._index]
    _ = removing.removeFirst()
    _ = removing.removeLast()
    XCTAssertTrue(removing.isEmpty)
    removing = tree[i0._index ..< i2._index]
    removing.removeFirst(1)
    removing.removeLast(1)
    XCTAssertTrue(removing.isEmpty)
    var erasing = tree[i0._index ..< i2._index]
    _ = erasing.erase()
    XCTAssertTrue(erasing.isEmpty)
    erasing = tree[i0._index ..< i2._index]
    erasing.erase(where: { _ in true })
    XCTAssertTrue(erasing.isEmpty)
    erasing = tree[i0._index ..< i2._index]
    erasing.removeAll()
    XCTAssertTrue(erasing.isEmpty)
    erasing = tree[i0._index ..< i2._index]
    erasing.removeAll(where: { _ in true })
    XCTAssertTrue(erasing.isEmpty)

    XCTAssertEqual(tree.distance(from: i0, to: i2), 2)
    XCTAssertEqual(tree.distance(from: i2, to: i0), -2)
    XCTAssertEqual(tree.index(i0, offsetBy: 2, limitedBy: tree.endIndex), i2)
    XCTAssertEqual(tree.index(i2, offsetBy: -2, limitedBy: i0), i0)
    XCTAssertTrue(tree.containsSubrange(i0._index ..< i2._index))
    XCTAssertEqual(tree.distance(from: BE.start, to: BE.end), 3)

    var erasingTree = make()
    _ = erasingTree.erase(
      erasingTree.startIndex._index
        ..< erasingTree.index(after: erasingTree.startIndex)._index
    )
    XCTAssertEqual(erasingTree.count, 2)
    erasingTree = make()
    erasingTree.erase(
      erasingTree.startIndex._index ..< erasingTree.endIndex._index,
      where: { _ in true }
    )
    XCTAssertEqual(erasingTree.count, 0)
    var removingSub = make()
    removingSub.removeSubrange(
      removingSub.startIndex._index
        ..< removingSub.index(after: removingSub.startIndex)._index
    )
    XCTAssertEqual(removingSub.count, 2)

  }
}
