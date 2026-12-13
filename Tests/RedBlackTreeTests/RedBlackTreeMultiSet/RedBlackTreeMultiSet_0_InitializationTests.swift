import XCTest
import RedBlackTreeCollections

// The numbered RedBlackTreeMultiSet tests are the canonical Test as Spec suite.
// Keep public, current behavior here; implementation and stress tests may remain elsewhere.
final class RedBlackTreeMultiSetInitializationTests: RedBlackTreeTestCase {

  // MARK: - 「空なものは空である」と「空でないものは空ではない」のトートロジー

  /// 空の初期化が成功し、プロパティが空を示していること
  func test_emptyInitialization() {
    // 事前条件: 空のマルチセットを初期化
    let multiset = RedBlackTreeMultiSet<Int>()

    // 事後条件: 空であること
    XCTAssertTrue(multiset.isEmpty, "空であること")
    XCTAssertEqual(multiset.count, 0, "要素数0であること")
  }

  /// 最小容量指定初期化が成功し、プロパティが空を示していること
  func test_minimumCapacityInitialization() {
    // 事前条件: 最小容量10で初期化
    let multiset = RedBlackTreeMultiSet<Int>(minimumCapacity: 10)

    // 事後条件: 空であること、容量が最低10以上
    XCTAssertTrue(multiset.isEmpty, "空であること")
    XCTAssertEqual(multiset.count, 0, "要素数0であること")
    XCTAssertGreaterThanOrEqual(multiset.capacity, 10, "指定したサイズ以上であること")
  }

  /// 重複を含めた要素数を返すこと
  func test_sequenceInitialization() {
    func check(_ set: RedBlackTreeMultiSet<Int>, _ count: Int, line: UInt = #line) {
      XCTAssertFalse(set.isEmpty, line: line)
      XCTAssertEqual(set.count, count, line: line)
    }

    check(.init([3, 1, 2, 1, 3]), 5)
    check(.init(1 ... 3), 3)
    check(.init(stride(from: 3, through: 1, by: -1)), 3)
  }

  // MARK: - キャパシティは別腹

  /// reserveCapacityで指定した容量を確保しても、要素数は変化しないこと
  func test_reserveCapacity_shouldIncreaseCapacity() {
    for count in [0, 3] {
      var multiset = count == 0 ? RedBlackTreeMultiSet<Int>() : RedBlackTreeMultiSet(1 ... 3)
      XCTAssertEqual(multiset.isEmpty, count == 0)
      XCTAssertEqual(multiset.count, count)

      multiset.reserveCapacity(20)

      XCTAssertGreaterThanOrEqual(multiset.capacity, 20)
      XCTAssertEqual(multiset.isEmpty, count == 0)
      XCTAssertEqual(multiset.count, count)
    }
  }
}

extension RedBlackTreeMultiSetInitializationTests {
  /// RBT-069: 負の最小容量を渡しても、確保領域の外に書き込まずに使えること（ASanで検出）。
  func test_negativeMinimumCapacity_isUsable() {
    var negative = RedBlackTreeMultiSet<Int>(minimumCapacity: -1)
    for value in 0 ..< 20 { negative.insert(value) }
    XCTAssertEqual(Array(negative), Array(0 ..< 20))
  }
}
