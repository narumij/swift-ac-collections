import Foundation
import RedBlackTreeCollections
import XCTest

final class RedBlackTreeMultiMapCodableTests: RedBlackTreeTestCase {

  func test_codable_roundTripPreservesDuplicateKeysAndValues() throws {
    let pairs: [(Int, Int)] = (0 ..< 10)
      .flatMap { key in repeatElement((key, key * 3), count: 3) }
    let original = RedBlackTreeMultiMap<Int, Int>(keysWithValues: pairs)

    let data = try JSONEncoder().encode(original)
    let decoded = try JSONDecoder()
      .decode(RedBlackTreeMultiMap<Int, Int>.self, from: data)

    XCTAssertEqual(decoded, original)
    XCTAssertEqual(decoded.count(forKey: 4), 3)
  }

  /// 非ソート・重複キーを含む入力をdecodeしても、キー順に並びつつ全pairが保持されること
  /// (2026-10-03発見・修正済みの回帰防止テスト)
  func test_codable_decodeFromUnsortedJSON_preservesAllPairsInKeyOrder() throws
  {
    let json = "[[2,\"b\"],[1,\"a\"],[1,\"c\"]]".data(using: .utf8)!
    let decoded = try JSONDecoder()
      .decode(RedBlackTreeMultiMap<Int, String>.self, from: json)
    XCTAssertEqual(decoded.map(\.key), [1, 1, 2])
    XCTAssertEqual(decoded.map(\.value), ["a", "c", "b"])
    XCTAssertEqual(decoded.count, 3)
  }

  func test_codable_decodeEmptyArray_isEmpty() throws {
    let json = "[]".data(using: .utf8)!
    let decoded = try JSONDecoder()
      .decode(RedBlackTreeMultiMap<Int, String>.self, from: json)
    XCTAssertTrue(decoded.isEmpty)
  }

  /// key-valueの組に余分な要素がある入力はdecodeに失敗すること
  func test_codable_decodeFromPairWithExtraElementJSON_throwsDataCorrupted() throws {
    let json = "[[1,\"a\"],[1,\"b\",\"extra\"]]".data(using: .utf8)!
    XCTAssertThrowsError(
      try JSONDecoder().decode(RedBlackTreeMultiMap<Int, String>.self, from: json)
    ) { error in
      guard case DecodingError.dataCorrupted = error else {
        return XCTFail("unexpected error: \(error)")
      }
    }
  }
}
