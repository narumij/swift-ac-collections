import XCTest
import RedBlackTreeCollections

final class RedBlackTreeMultiSetSequenceTests: RedBlackTreeTestCase {

  // MARK: - 列挙と併せて、初期化内容のチェック

  /// 初期化後の列挙が重複を含む昇順になること
  func test_sequenceInitialization() {
    func check(_ set: RedBlackTreeMultiSet<Int>, _ expected: [Int], line: UInt = #line) {
      XCTAssertEqual(set + [], expected, line: line)
    }

    check(.init(), [])
    check(.init(minimumCapacity: 10), [])
    let input = [3, 1, 2, 1, 3]
    check(.init(input), [1, 1, 2, 3, 3])
    check(.init(AnySequence(input)), [1, 1, 2, 3, 3])
    check(.init(1 ... 3), [1, 2, 3])
    check(.init(stride(from: 3, through: 1, by: -1)), [1, 2, 3])
  }

  // MARK: - その他のSequence操作

  /// forでRedBlackTreeMultiSetの要素を正しく列挙できること
  func test_set_for() {
    for (set, expected) in [
      (RedBlackTreeMultiSet<Int>(), []),
      (RedBlackTreeMultiSet<Int>([1, 2, 2, 3, 4, 5, 5]), [1, 2, 2, 3, 4, 5, 5]),
    ] {
      var elements: [Int] = []
      for element in set { elements.append(element) }
      XCTAssertEqual(elements, expected)
    }
  }

  /// forEachでRedBlackTreeMultiSetの要素を正しく列挙できること
  func test_set_forEach() {
    for (set, expected) in [
      (RedBlackTreeMultiSet<Int>(), []),
      (RedBlackTreeMultiSet<Int>([1, 2, 2, 3, 4, 5, 5]), [1, 2, 2, 3, 4, 5, 5]),
    ] {
      var elements: [Int] = []
      set.forEach { elements.append($0) }
      XCTAssertEqual(elements, expected)
    }
  }

  /// filterでRedBlackTreeMultiSetの要素を正しく絞り込めること
  func test_set_filter() {
    for (set, expected) in [
      (RedBlackTreeMultiSet<Int>(), []),
      (RedBlackTreeMultiSet<Int>([1, 2, 2, 3, 4, 5, 5]), [2, 2, 4]),
    ] {
      let elements: [Int] = set.filter { $0 % 2 == 0 }
      XCTAssertEqual(elements, expected)
    }
  }

  /// reduceでRedBlackTreeMultiSetの要素を正しくたたみこめること
  func test_set_reduce() {
    for (set, expected) in [
      (RedBlackTreeMultiSet<Int>(), 0),
      (RedBlackTreeMultiSet<Int>([1, 2, 2, 3, 4, 5, 5]), 22),
    ] {
      let element = set.reduce(0, +)
      XCTAssertEqual(element, expected)
    }
  }
}

/// 全走査と範囲走査がキー比較を行わないこと。走査が要素ごとの探索(O(N log N))に
/// 落ちていないことを、利用者の`Comparable`から観測できる形で固定する。
final class RedBlackTreeMultiSetTraversalComparisonCountTests:
  RedBlackTreeTestCase
{

  private struct CountingKey: Comparable {
    nonisolated(unsafe) static var count = 0
    let value: Int
    static func < (lhs: Self, rhs: Self) -> Bool {
      count += 1
      return lhs.value < rhs.value
    }
  }

  func testFullAndRangeTraversalDoNotCompareKeys() {
    let c = RedBlackTreeMultiSet((0 ..< 64).map(CountingKey.init(value:)))
    let lower = c.index(c.startIndex, offsetBy: 8)
    let upper = c.index(c.startIndex, offsetBy: 56)
    CountingKey.count = 0

    var visited = 0
    for _ in c { visited += 1 }
    XCTAssertEqual(visited, 64)
    XCTAssertEqual(CountingKey.count, 0, "全走査はキー比較を行わないはず")

    var i = c.startIndex
    while i != c.endIndex { c.formIndex(after: &i) }
    while i != c.startIndex { c.formIndex(before: &i) }
    XCTAssertEqual(CountingKey.count, 0, "Indexによる前後の走査はキー比較を行わないはず")

    let view = c[lower ..< upper]
    let afterViewCreation = CountingKey.count
    XCTAssertLessThanOrEqual(afterViewCreation, 1, "範囲の作成は定数回の比較に収まるはず")

    visited = 0
    for _ in view { visited += 1 }
    XCTAssertEqual(visited, 48)
    XCTAssertEqual(CountingKey.count, afterViewCreation, "範囲走査はキー比較を行わないはず")
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiSetReversedTests: RedBlackTreeTestCase {

  /// `reversed()`は要素を降順に並べた配列を返し、元のコレクションを変えないこと。
  func testReversedReturnsDescendingArray() {
    let c = RedBlackTreeMultiSet<Int>([2, 1, 2, 3])
    let r: [Int] = c.reversed()
    XCTAssertEqual(r, [3, 2, 2, 1])
    XCTAssertEqual(Array(c), r.reversed())
    XCTAssertEqual(RedBlackTreeMultiSet<Int>().reversed() as [Int], [])
  }

  /// 同値の要素も列挙順の逆順で返し、元の個体順を変えないこと。
  func testReversedReversesEquivalentElementsAndKeepsOriginalOrder() {
    struct Member: Comparable {
      let key: Int
      let label: String
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.key < rhs.key }
    }
    let source = RedBlackTreeMultiSet([
      Member(key: 2, label: "2a"), Member(key: 1, label: "1"),
      Member(key: 2, label: "2b"), Member(key: 3, label: "3"),
    ])
    let reversed: [Member] = source.reversed()
    XCTAssertEqual(reversed.map(\.label), ["3", "2b", "2a", "1"])
    XCTAssertEqual(source.map(\.label), ["1", "2a", "2b", "3"])
  }

}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiSetFilterTests: RedBlackTreeTestCase {

  /// `filter(_:)`は条件を満たす出現だけを含む新しいmultisetを返し、元を変えないこと。
  func testFilterKeepsIncludedOccurrences() {
    let m = RedBlackTreeMultiSet<Int>([1, 2, 2, 3, 3, 3])
    let f: RedBlackTreeMultiSet<Int> = m.filter { $0 != 2 }
    XCTAssertEqual(Array(f), [1, 3, 3, 3])
    XCTAssertEqual(Array(m), [1, 2, 2, 3, 3, 3])
  }

  /// `filter(_:)`は述語のエラーをそのまま呼出元へ投げ、投げた後は述語を呼ばないこと。
  /// 等価な別個体を含む元のmultisetは変わらず、途中まで作られた結果が要素を保持し続けないこと（RBT-043 M4）
  func testFilterRethrowsPredicateErrorWithoutKeepingPartialResult() {
    final class Member: Comparable {
      let key: Int
      init(_ key: Int) { self.key = key }
      static func == (lhs: Member, rhs: Member) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Member, rhs: Member) -> Bool { lhs.key < rhs.key }
    }
    struct StopError: Error, Equatable {}
    final class WeakMember { weak var member: Member? }

    var observers: [WeakMember] = []
    do {
      let members = [Member(1), Member(2), Member(2), Member(3)]
      let m = RedBlackTreeMultiSet(members)
      observers = members.map { member in
        let observer = WeakMember()
        observer.member = member
        return observer
      }
      var visited: [Member] = []

      // 1と最初の2を結果に含めた後、2つ目の2でエラーを投げる
      XCTAssertThrowsError(
        try m.filter { member in
          visited.append(member)
          if member === members[2] { throw StopError() }
          return true
        }
      ) { error in XCTAssertEqual(error as? StopError, StopError()) }
      XCTAssertEqual(visited.count, 3, "エラーの後は述語を呼ばないこと")
      XCTAssertTrue(zip(visited, members).allSatisfy { $0 === $1 })
      let preserved = Array(m)
      XCTAssertEqual(preserved.count, 4)
      XCTAssertTrue(zip(preserved, members).allSatisfy { $0 === $1 })
    }
    XCTAssertTrue(
      observers.allSatisfy { $0.member == nil },
      "元のmultisetを破棄した後、途中まで作られた結果が要素を保持していないこと"
    )
  }
}

extension RedBlackTreeMultiSetSequenceTests {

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
}

extension RedBlackTreeMultiSetFilterTests {

  func test_multiSet_filter_selectsOnlyTheRequestedEquivalentMember() {
    let a = EquivalentMember(2), b = EquivalentMember(2), c = EquivalentMember(2)
    let source = RedBlackTreeMultiSet([a, b, c])
    let result: RedBlackTreeMultiSet<EquivalentMember> = source.filter { $0 === b }

    XCTAssertEqual(result.count, 1)
    XCTAssertTrue(result.first === b)
    XCTAssertEqual(source.map(ObjectIdentifier.init), [a, b, c].map(ObjectIdentifier.init))
  }
}
