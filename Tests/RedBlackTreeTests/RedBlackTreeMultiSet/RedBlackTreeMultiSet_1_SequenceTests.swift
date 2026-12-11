import XCTest
import RedBlackTreeCollections

final class RedBlackTreeMultiSetSequenceTests: RedBlackTreeTestCase {

  // MARK: - 列挙と併せて、初期化内容のチェック

  /// 空の初期化が成功し、列挙結果が空であること
  func test_emptyInitialization() {
    // 事前条件: 空のマルチセットを初期化
    let multiset = RedBlackTreeMultiSet<Int>()

    // 実行: 配列への連結で全要素取得
    let mappedElements = multiset + []

    // 事後条件: 空であること
    XCTAssertEqual(mappedElements, [], "要素が無いこと")
  }

  /// 最小容量指定初期化が成功し、空であること
  func test_minimumCapacityInitialization() {
    // 事前条件: 最小容量10で初期化
    let multiset = RedBlackTreeMultiSet<Int>(minimumCapacity: 10)

    // 実行: 配列への連結で全要素取得
    let mappedElements = multiset + []

    // 事後条件: 空であること
    XCTAssertEqual(mappedElements, [], "要素が無いこと")
  }

  /// Sequenceからの初期化が重複を含め順序通りの要素を正しく保持すること
  func test_sequenceInitialization() {
    // 事前条件: Sequence [3, 1, 2, 1, 3]
    let multiset = RedBlackTreeMultiSet<Int>([3, 1, 2, 1, 3])

    // 実行: 配列への連結で全要素取得
    let mappedElements = multiset + []

    // 事後条件: 重複含めソート済み [1, 1, 2, 3, 3]
    let expected = [1, 1, 2, 3, 3]
    XCTAssertEqual(mappedElements, expected, "要素がソート済みであること")
  }

  /// AnySequenceからの初期化が重複を含め順序通りの要素を正しく保持すること
  func test_anySequenceInitialization() {
    // 事前条件: Sequence [3, 1, 2, 1, 3]
    let multiset = RedBlackTreeMultiSet<Int>(AnySequence([3, 1, 2, 1, 3]))

    // 実行: 配列への連結で全要素取得
    let mappedElements = multiset + []

    // 事後条件: 重複含めソート済み [1, 1, 2, 3, 3]
    let expected = [1, 1, 2, 3, 3]
    XCTAssertEqual(mappedElements, expected, "要素がソート済みであること")
  }

  /// Rangeからの初期化が範囲通りの要素を正しく保持すること
  func test_rangeInitialization() {
    // 事前条件: Range [1...3]
    let multiset = RedBlackTreeMultiSet<Int>(1 ... 3)

    // 実行: 配列への連結で全要素取得
    let mappedElements = multiset + []

    // 事後条件: ソート済み [1, 2, 3]
    let expected = [1, 2, 3]
    XCTAssertEqual(mappedElements, expected, "要素がソート済みであること")
  }

  /// 降順のSequenceから初期化しても、昇順に列挙されること
  func test_reverseRangeInitialization() {
    // 事前条件: 3から1まで降順に列挙するSequence
    let multiset = RedBlackTreeMultiSet<Int>(
      stride(from: 3, through: 1, by: -1)
    )

    // 実行: 配列への連結で全要素取得
    let mappedElements = multiset + []

    // 事後条件: ソート済み [1, 2, 3]
    let expected = [1, 2, 3]
    XCTAssertEqual(mappedElements, expected, "要素がソート済みであること")
  }

  // MARK: - その他のSequence操作

  /// forでRedBlackTreeMultiSetの要素を正しく列挙できること
  func test_empty_set_for() {
    // 事前条件: 集合に[]を用意すること
    let set = RedBlackTreeMultiSet<Int>()

    // 実行: forで要素を列挙する
    var elements: [Int] = []
    for element in set { elements.append(element) }

    // 事後条件:
    XCTAssertEqual(elements, [], "空配列であること")
  }

  /// forでRedBlackTreeMultiSetの要素を正しく列挙できること
  func test_set_for() {
    // 事前条件: 集合に[1, 2, 2, 3, 4, 5, 5]を用意すること
    let set = RedBlackTreeMultiSet<Int>([1, 2, 2, 3, 4, 5, 5])

    // 実行: forで要素を列挙する
    var elements: [Int] = []
    for element in set { elements.append(element) }

    // 事後条件:
    XCTAssertEqual(elements, [1, 2, 2, 3, 4, 5, 5], "初期値通りであること")
  }

  /// forEachでRedBlackTreeMultiSetの要素を正しく列挙できること
  func test_empty_set_forEach() {
    // 事前条件: 集合に[]を用意すること
    let set = RedBlackTreeMultiSet<Int>()

    // 実行: forEachで要素を列挙すること
    var elements: [Int] = []
    set.forEach { elements.append($0) }

    // 事後条件:
    XCTAssertEqual(elements, [], "空配列であること")
  }

  /// forEachでRedBlackTreeMultiSetの要素を正しく列挙できること
  func test_set_forEach() {
    // 事前条件: 集合に[1, 2, 2, 3, 4, 5, 5]を用意すること
    let set = RedBlackTreeMultiSet<Int>([1, 2, 2, 3, 4, 5, 5])

    // 実行: forEachで要素を列挙すること
    var elements: [Int] = []
    set.forEach { elements.append($0) }

    // 事後条件:
    XCTAssertEqual(elements, [1, 2, 2, 3, 4, 5, 5], "初期値通りであること")
  }

  /// filterでRedBlackTreeMultiSetの要素を正しく絞り込めること
  func test_empty_set_filter() {
    // 事前条件: 集合に[]を用意すること
    let set = RedBlackTreeMultiSet<Int>()

    // 実行: filterで要素を偶数に絞り込む
    let elements: [Int] = set.filter { $0 % 2 == 0 }

    // 事後条件:
    XCTAssertEqual(elements, [], "空配列であること")
  }

  /// filterでRedBlackTreeMultiSetの要素を正しく絞り込めること
  func test_set_filter() {
    // 事前条件: 集合に[1, 2, 2, 3, 4, 5, 5]を用意すること
    let set = RedBlackTreeMultiSet<Int>([1, 2, 2, 3, 4, 5, 5])

    // 実行: filterで要素を偶数に絞り込む
    let elements: [Int] = set.filter { $0 % 2 == 0 }

    // 事後条件:
    XCTAssertEqual(elements, [2, 2, 4], "偶数のみであること")
  }

  /// reduceでRedBlackTreeMultiSetの要素を正しくたたみこめること
  func test_empty_set_reduce() {
    // 事前条件: 集合に[]を用意すること
    let set = RedBlackTreeMultiSet<Int>()

    // 実行: reduceで要素を合算すると
    let element = set.reduce(0, +)

    // 事後条件:
    XCTAssertEqual(element, 0, "初期値であること")
  }

  /// reduceでRedBlackTreeMultiSetの要素を正しくたたみこめること
  func test_set_reduce() {
    // 事前条件: 集合に[1, 2, 2, 3, 4, 5, 5]を用意すること
    let set = RedBlackTreeMultiSet<Int>([1, 2, 2, 3, 4, 5, 5])

    // 実行: reduceで要素を合算すると
    let element = set.reduce(0, +)

    // 事後条件:
    XCTAssertEqual(element, 22, "合計値であること")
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
