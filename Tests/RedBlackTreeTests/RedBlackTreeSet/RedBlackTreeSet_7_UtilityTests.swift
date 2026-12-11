import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetUtilityTests: RedBlackTreeTestCase {

  /// isEmptyが空であることを正しく示すこと
  func test_isEmpty_true_whenEmpty() {
    let set = RedBlackTreeSet<Int>()
    XCTAssertTrue(set.isEmpty)
  }

  /// isEmptyが空でないことを正しく示すこと
  func test_isEmpty_false_whenNotEmpty() {
    let set = RedBlackTreeSet([1, 2, 3])
    XCTAssertFalse(set.isEmpty)
  }

  /// capacityが初期容量以上を返すこと
  func test_capacity() {
    let set = RedBlackTreeSet<Int>(minimumCapacity: 10)
    XCTAssertGreaterThanOrEqual(set.capacity, 10)
  }

  /// isElement(at:) が要素を指すIndexにtrueを返すこと
  func test_isElement_true_forElementIndex() {
    let set = RedBlackTreeSet([1, 2, 3])
    let index = set.startIndex
    XCTAssertTrue(set.isElement(at: index))
  }

  /// endIndexは有効な終端だが要素を指さないため、isElement(at:)がfalseを返すこと
  func test_isElement_false_forEndIndex() {
    let set = RedBlackTreeSet([1, 2, 3])
    let end = set.endIndex
    XCTAssertFalse(set.isElement(at: end))
  }
}
