import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetUtilityTests: RedBlackTreeTestCase {

  /// isEmptyが空でないことを正しく示すこと
  func test_isEmpty_false_whenNotEmpty() {
    let set = RedBlackTreeSet([1, 2, 3])
    XCTAssertFalse(set.isEmpty)
  }

  func test_isElement_distinguishesFirstElementFromEnd() {
    let set = RedBlackTreeSet([1, 2, 3])
    XCTAssertTrue(set.isElement(at: set.startIndex))
    XCTAssertFalse(set.isElement(at: set.endIndex))
  }
}
