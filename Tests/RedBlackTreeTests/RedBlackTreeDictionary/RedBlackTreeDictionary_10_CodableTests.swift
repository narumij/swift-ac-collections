import Foundation
import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionaryCodableTests: RedBlackTreeTestCase {

  func test_codable_roundTripPreservesKeysAndValues() throws {
    let original = RedBlackTreeDictionary<Int, String>(
      uniqueKeysWithValues: (0 ..< 10).map { ($0, "value=\($0 * 3)") }
    )

    let data = try JSONEncoder().encode(original)
    let decoded = try JSONDecoder()
      .decode(RedBlackTreeDictionary<Int, String>.self, from: data)

    XCTAssertEqual(decoded, original)
    XCTAssertEqual(decoded.map(\.key), Array(0 ..< 10))
  }

  /// 非ソートな入力をdecodeしても、キーは昇順に並ぶこと(2026-10-03発見・修正済みの回帰防止テスト)
  func test_codable_decodeFromUnsortedJSON_producesKeySortedDictionary() throws
  {
    let json = "[[2,\"b\"],[1,\"a\"]]".data(using: .utf8)!
    let decoded = try JSONDecoder()
      .decode(RedBlackTreeDictionary<Int, String>.self, from: json)
    XCTAssertEqual(decoded.map(\.key), [1, 2])
    XCTAssertEqual(decoded.map(\.value), ["a", "b"])
  }

  /// 重複キーを含む入力はdecodeに失敗すること(2026-12-09、先勝ちから変更)
  func test_codable_decodeFromDuplicateKeyJSON_throwsDataCorrupted() throws {
    let json = "[[1,\"a\"],[1,\"b\"]]".data(using: .utf8)!
    XCTAssertThrowsError(
      try JSONDecoder().decode(RedBlackTreeDictionary<Int, String>.self, from: json)
    ) { error in
      guard case DecodingError.dataCorrupted = error else {
        return XCTFail("unexpected error: \(error)")
      }
    }
  }

  /// 値が同じでも、重複キーはdecodeに失敗すること
  func test_codable_decodeFromDuplicateKeyWithSameValueJSON_throwsDataCorrupted() throws {
    let json = "[[1,\"a\"],[2,\"b\"],[1,\"a\"]]".data(using: .utf8)!
    XCTAssertThrowsError(
      try JSONDecoder().decode(RedBlackTreeDictionary<Int, String>.self, from: json)
    ) { error in
      guard case DecodingError.dataCorrupted = error else {
        return XCTFail("unexpected error: \(error)")
      }
    }
  }

  /// key-valueの組に余分な要素がある入力はdecodeに失敗すること
  func test_codable_decodeFromPairWithExtraElementJSON_throwsDataCorrupted() throws {
    let json = "[[1,\"a\",\"extra\"]]".data(using: .utf8)!
    XCTAssertThrowsError(
      try JSONDecoder().decode(RedBlackTreeDictionary<Int, String>.self, from: json)
    ) { error in
      guard case DecodingError.dataCorrupted = error else {
        return XCTFail("unexpected error: \(error)")
      }
    }
  }

  func test_codable_decodeEmptyArray_isEmpty() throws {
    let json = "[]".data(using: .utf8)!
    let decoded = try JSONDecoder()
      .decode(RedBlackTreeDictionary<Int, String>.self, from: json)
    XCTAssertTrue(decoded.isEmpty)
  }
}
