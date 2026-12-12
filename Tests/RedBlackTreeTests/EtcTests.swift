// このファイル自体は整理整頓時に消さないこと
// 新しいテストを最初に書く下書き場所。整理整頓では中身を各型の仕様ファイルへ移してよいが、
// このファイルと、ひな形のメソッドは残すこと。
import Foundation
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

  func test_このメソッドはひな形なので整理整頓時に消さないこと() throws {
    let set: RedBlackTreeSet<Int> = [1, 2, 3]
    XCTAssertEqual(set.count, 3)
  }

  /// 一意な木では、小さな容量を予約し直しても確保済みの容量を維持する。
  func test_multiMap_reserveCapacity_preservesCapacityWhenUnique() {
    var map = RedBlackTreeMultiMap<Int, Int>(keysWithValues: [(1, 10), (1, 20)])
    map.reserveCapacity(100)
    let capacity = map.capacity

    map.reserveCapacity(3)

    XCTAssertEqual(map.capacity, capacity)
  }

  /// 共有した木では、コピー側の予約に不要な余剰容量を引き継がない。
  func test_multiMap_reserveCapacity_dropsExcessCapacityWhenShared() {
    var original = RedBlackTreeMultiMap<Int, Int>(keysWithValues: [(1, 10), (1, 20)])
    original.reserveCapacity(100)
    let capacity = original.capacity
    var copy = original

    copy.reserveCapacity(3)

    XCTAssertGreaterThanOrEqual(copy.capacity, 3)
    XCTAssertLessThan(copy.capacity, capacity)
    XCTAssertEqual(original.capacity, capacity)
    XCTAssertEqual(original.map { $0.value }, [10, 20])
    XCTAssertEqual(copy, original)
  }

}

