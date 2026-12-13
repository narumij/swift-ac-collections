import RedBlackTreeCollections
import XCTest

final class RedBlackTreeCommonSetAlgebraTests: RedBlackTreeTestCase {

  func test_selfDifferenceAndSymmetricDifferenceEmptyTheCopy() {
    let set: RedBlackTreeSet = [1, 2]
    var difference = set
    var symmetric = set
    difference.formDifference(difference)
    symmetric.formSymmetricDifference(symmetric)
    XCTAssertTrue(difference.isEmpty)
    XCTAssertTrue(symmetric.isEmpty)
    XCTAssertEqual(Array(set), [1, 2])

    let multiset: RedBlackTreeMultiSet = [1, 1, 2]
    var multiDifference = multiset
    var multiSymmetric = multiset
    multiDifference.formDifference(multiDifference)
    multiSymmetric.formSymmetricDifference(multiSymmetric)
    XCTAssertTrue(multiDifference.isEmpty)
    XCTAssertTrue(multiSymmetric.isEmpty)
    XCTAssertEqual(Array(multiset), [1, 1, 2])
  }

  func test_differenceWithSelfIsEmptyAndPreservesInput() {
    let set: RedBlackTreeSet = [1, 3]
    let multi: RedBlackTreeMultiSet = [1, 2, 2, 3]
    XCTAssertTrue(set.difference(set).isEmpty)
    XCTAssertTrue(multi.difference(multi).isEmpty)
    XCTAssertTrue(multi.symmetricDifference(multi).isEmpty)
    XCTAssertEqual(Array(set), [1, 3])
    XCTAssertEqual(Array(multi), [1, 2, 2, 3])
  }
}
