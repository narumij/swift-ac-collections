import RedBlackTreeCollections
import XCTest

final class RedBlackTreeSetUtilityTests: RedBlackTreeTestCase {

  func test_isElement_distinguishesFirstElementFromEnd() {
    let set = RedBlackTreeSet([1, 2, 3])
    XCTAssertTrue(set.isElement(at: set.startIndex))
    XCTAssertFalse(set.isElement(at: set.endIndex))
  }
}
