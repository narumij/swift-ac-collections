import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetValueSemanticsTests: RedBlackTreeTestCase {

  /// コピーを変更しても元の集合は変更されないこと
  func test_copyOnWrite_mutatingCopyPreservesOriginal() {
    let original: RedBlackTreeSet = [1, 2, 3]
    var copy = original

    XCTAssertTrue(copy.insert(99).inserted)
    XCTAssertEqual(copy.remove(2), 2)

    XCTAssertEqual(Array(original), [1, 2, 3])
    XCTAssertEqual(Array(copy), [1, 3, 99])
  }

  /// コピー後の片方を変異させてCoWが発生しても、共有されていた参照型要素が
  /// 両バッファから参照され続ける間は解放されず、両方が破棄された後にちょうど
  /// 1回ずつ解放されること(二重解放・リークいずれも無いこと)
  func test_copyOnWrite_sharedReferenceElementsReleaseExactlyOnceAfterBothCopiesDeinit() {
    final class DeinitializeCounter: Comparable {
      static func < (lhs: DeinitializeCounter, rhs: DeinitializeCounter) -> Bool {
        lhs.num < rhs.num
      }
      static func == (lhs: DeinitializeCounter, rhs: DeinitializeCounter) -> Bool {
        lhs.num == rhs.num
      }
      nonisolated(unsafe) static var count = 0
      let num: Int
      init(num: Int) {
        self.num = num
        Self.count += 1
      }
      deinit { Self.count -= 1 }
    }

    func scenario() {
      var original = RedBlackTreeSet<DeinitializeCounter>((0..<4).map { DeinitializeCounter(num: $0) })
      XCTAssertEqual(DeinitializeCounter.count, 4)

      var copy = original
      XCTAssertEqual(DeinitializeCounter.count, 4, "コピー直後はバッファ共有のみで要素数は変わらないこと")

      // 片方だけ変異させ、CoWでバッファが分岐する。共有されていた既存要素(0...3)は
      // 新バッファへ引き継がれ、この時点でもインスタンス数自体は変わらないこと。
      _ = copy.insert(DeinitializeCounter(num: 99))
      XCTAssertEqual(DeinitializeCounter.count, 5, "新規追加分の1個だけ増えること")
      XCTAssertEqual(original.count, 4, "元のoriginalはCoWの影響を受けないこと")

      // originalから要素0を削除しても、CoW分岐後の`copy`が依然として同じ
      // インスタンスを参照し続けているため、この時点ではまだ解放されないこと。
      // (検索キー用の一時インスタンスだけは解放されるので、+1-1で差し引き変化なし)
      func removeFromOriginal() {
        _ = original.remove(DeinitializeCounter(num: 0))
      }
      removeFromOriginal()
      XCTAssertEqual(
        DeinitializeCounter.count, 5,
        "copyがまだ要素0を参照しているため、originalから消しても解放されないこと")
      XCTAssertEqual(original.sorted(by: { $0.num < $1.num }).map(\.num), [1, 2, 3])
      XCTAssertEqual(copy.sorted(by: { $0.num < $1.num }).map(\.num), [0, 1, 2, 3, 99])
    }

    scenario()

    XCTAssertEqual(
      DeinitializeCounter.count, 0,
      "両コピーが破棄された後、共有されていた要素(削除済みの0を含む)も全て解放されていること")
  }

  /// コピーした後、元の側とコピーの側をそれぞれクロージャの中で変更しても、互いに影響しないこと
  func test_copyOnWrite_mutatingInsideClosuresKeepsCopiesIndependent() {
    var original: RedBlackTreeSet = [1, 2, 3]
    _ = original.insert(0)
    var copy = original

    // 変更はassertionの@autoclosureの中で行う。Swift 6.4の`-O`では、この形でCoWが壊れる型が
    // あった(`NextPermutationsSequence`、2026-10-07)。赤黒木では再現しなかった
    XCTAssertTrue(original.insert(99).inserted)
    XCTAssertTrue(copy.insert(99).inserted)

    XCTAssertEqual(Array(original), [0, 1, 2, 3, 99])
    XCTAssertEqual(Array(copy), [0, 1, 2, 3, 99])
  }
}

#if !_TREE_ALLOCATION_COUNTER && !_TREE_COPY_COUNTER
  // 並行CoW: 共有した値を各タスクへコピーして同時に変更しても、互いと元の値に影響しないこと。
  // Debugのprocess-globalな寿命カウンタ自体は並行更新に対応しないため、カウンタ無効時だけ実行する。
  extension RedBlackTreeSetValueSemanticsTests {
    func testSetConcurrentCopies() async {
      let original = RedBlackTreeSet(0 ..< 256)
      let results = await withTaskGroup(of: (Int, [Int]).self) { group in
        for worker in 0 ..< 8 {
          group.addTask { [original] in
            var copy = original
            for key in 0 ..< 128 {
              copy.remove(key)
              copy.insert(1000 + worker * 128 + key)
            }
            return (worker, Array(copy))
          }
        }
        var values: [(Int, [Int])] = []
        for await value in group { values.append(value) }
        return values
      }
      XCTAssertEqual(Array(original), Array(0 ..< 256))
      XCTAssertEqual(results.count, 8)
      for (worker, values) in results {
        XCTAssertEqual(
          values,
          Array(128 ..< 256)
            + Array((1000 + worker * 128) ..< (1128 + worker * 128))
        )
      }
    }
  }
#endif

extension RedBlackTreeSetValueSemanticsTests {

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
}
