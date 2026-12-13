import RedBlackTreeCollections
import XCTest

// RedBlackTreeSet_N_* の連番テスト群は、現行の公開APIについての Test as Spec の正本。
// 公開APIの追加・変更時は、対応する番号のファイルへ利用者視点の仕様テストを追加する。
// 内部実装・性能・過去互換だけの検証はここへ混在させず、専用テストへ分離する。
final class RedBlackTreeSetInitializationTests: RedBlackTreeTestCase {

  // MARK: - 「空なものは空である」と「空でないものは空ではない」のトートロジー

  /// 空の初期化が成功し、プロパティが空を示していること
  func test_emptyInitialization() {
    // 事前条件: 空のマルチセットを初期化
    let set = RedBlackTreeSet<Int>()

    // 事後条件: 空であること
    XCTAssertTrue(set.isEmpty, "空であること")
    XCTAssertEqual(set.count, 0, "要素数0であること")
  }

  /// 最小容量指定初期化が成功し、プロパティが空を示していること
  func test_minimumCapacityInitialization() {
    // 事前条件: 最小容量10で初期化
    let set = RedBlackTreeSet<Int>(minimumCapacity: 10)

    // 事後条件: 空であること、容量が最低10以上
    XCTAssertTrue(set.isEmpty, "空であること")
    XCTAssertEqual(set.count, 0, "要素数0であること")
    XCTAssertGreaterThanOrEqual(set.capacity, 10, "指定したサイズ以上であること")
  }

  /// 重複を除いた要素数を返すこと
  func test_sequenceInitialization() {
    func check(_ set: RedBlackTreeSet<Int>, line: UInt = #line) {
      XCTAssertFalse(set.isEmpty, line: line)
      XCTAssertEqual(set.count, 3, line: line)
    }

    check(RedBlackTreeSet([1, 2, 3]))
    check(RedBlackTreeSet([3, 1, 2, 1, 3]))
    check(RedBlackTreeSet(1 ... 3))
    check(RedBlackTreeSet(stride(from: 3, through: 1, by: -1)))
  }

  // MARK: - キャパシティは別腹

  /// reserveCapacityにより容量が指定値以上に増加し、要素数を指すプロパティが変化しないこと
  func test_reserveCapacity_shouldIncreaseCapacity() {
    for count in [0, 3] {
      var set = count == 0 ? RedBlackTreeSet<Int>() : RedBlackTreeSet(1 ... 3)
      XCTAssertEqual(set.isEmpty, count == 0)
      XCTAssertEqual(set.count, count)

      set.reserveCapacity(20)

      XCTAssertGreaterThanOrEqual(set.capacity, 20)
      XCTAssertEqual(set.isEmpty, count == 0)
      XCTAssertEqual(set.count, count)
    }
  }
}

extension RedBlackTreeSetInitializationTests {
  /// RBT-069: 負の最小容量を渡しても、確保領域の外に書き込まずに使えること（ASanで検出）。
  func test_negativeMinimumCapacity_isUsable() {
    var negative = RedBlackTreeSet<Int>(minimumCapacity: -1)
    for value in 0 ..< 20 { negative.insert(value) }
    XCTAssertEqual(Array(negative), Array(0 ..< 20))
  }
}
