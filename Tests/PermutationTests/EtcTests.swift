// Do not delete this file during cleanup. It is a scratchpad for small compiler-backed API
// experiments; each added check must later be inventoried into its proper specification group.
import XCTest
import Testing

import NextPermutationModule

final class EtcTests: XCTestCase {

  // Iterating Span with for-in requires Swift 6.4.
  #if swift(>=6.4)
  @available(macOS 27.0, *)
  func testIterableSupportsForIn() {
    let source = [1, 2, 3]
    let span = source.span
    var result = 0

    for element in span {
      result += element
    }

    XCTAssertEqual(result, 6)
  }
  #endif

  func testPermutationsPreserveDistinctEquivalentReferences() {
    final class Member: Comparable {
      let key: Int
      init(_ key: Int) { self.key = key }
      static func == (lhs: Member, rhs: Member) -> Bool { lhs.key == rhs.key }
      static func < (lhs: Member, rhs: Member) -> Bool { lhs.key < rhs.key }
    }

    let source = [Member(1), Member(1), Member(2)]
    let ids = Set(source.map(ObjectIdentifier.init))
    let expected = [[1, 1, 2], [1, 2, 1], [2, 1, 1]]
    var checked = source.nextPermutations()
    var checkedOrders: [[Int]] = []
    while let order = checked.next() {
      XCTAssertEqual(order.count, source.count)
      XCTAssertEqual(Set(order.map(ObjectIdentifier.init)), ids)
      checkedOrders.append(order.map(\.key))
    }
    XCTAssertEqual(checkedOrders, expected)

    #if compiler(>=6.4)
    var borrowed = source.borrowedNextPermutations()
    var borrowedOrders: [[Int]] = []
    while let span = borrowed.next() {
      var order: [Member] = []
      for i in span.indices {
        order.append(span[i])
      }
      XCTAssertEqual(order.count, source.count)
      XCTAssertEqual(Set(order.map(ObjectIdentifier.init)), ids)
      borrowedOrders.append(order.map(\.key))
    }
    XCTAssertEqual(borrowedOrders, expected)
    #endif
  }
}
