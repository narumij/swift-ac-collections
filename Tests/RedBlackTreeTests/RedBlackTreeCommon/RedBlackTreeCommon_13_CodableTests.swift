import RedBlackTreeCollections
import XCTest

final class RedBlackTreeCommonCodableTests: RedBlackTreeTestCase {

  func test_collections_encodeInSortedOrder() throws {
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    let set = RedBlackTreeSet([2, 1])
    let multiset = RedBlackTreeMultiSet([2, 1, 1])
    let dictionary: RedBlackTreeDictionary<Int, Int> = [2: 20, 1: 10]
    let map: RedBlackTreeMultiMap<Int, Int> = [(2, 20), (1, 10), (1, 11)]

    XCTAssertEqual(try decoder.decode([Int].self, from: encoder.encode(set)), [1, 2])
    XCTAssertEqual(try decoder.decode([Int].self, from: encoder.encode(multiset)), [1, 1, 2])
    XCTAssertEqual(
      try decoder.decode([[Int]].self, from: encoder.encode(dictionary)),
      [[1, 10], [2, 20]]
    )
    XCTAssertEqual(
      try decoder.decode([[Int]].self, from: encoder.encode(map)),
      [[1, 10], [1, 11], [2, 20]]
    )
  }

  func test_decodingPairs_distinguishesNullValueFromMissingValue() throws {
    typealias DictionaryType = RedBlackTreeDictionary<Int, Int?>
    typealias MultiMap = RedBlackTreeMultiMap<Int, Int?>
    let decoder = JSONDecoder()
    let data = Data("[[1,10],[2,null],[3,30]]".utf8)
    let dictionary = try decoder.decode(DictionaryType.self, from: data)
    let map = try decoder.decode(MultiMap.self, from: data)

    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
    XCTAssertEqual(dictionary.map(\.value), [10, nil, 30])
    XCTAssertEqual(map.map(\.key), [1, 2, 3])
    XCTAssertEqual(map.map(\.value), [10, nil, 30])

    for pair in ["[2]", "[]"] {
      let incomplete = Data("[[1,10],\(pair),[3,30]]".utf8)
      XCTAssertThrowsError(try decoder.decode(DictionaryType.self, from: incomplete))
      XCTAssertThrowsError(try decoder.decode(MultiMap.self, from: incomplete))
    }
  }

  func test_dictionaryAndMultiMap_encodeNilAsSecondPairElement() throws {
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    let dictionary: RedBlackTreeDictionary<Int, Int?> = [2: 20, 1: nil]
    let map: RedBlackTreeMultiMap<Int, Int?> = [(2, 20), (1, nil), (1, 10)]

    XCTAssertEqual(
      try decoder.decode([[Int?]].self, from: encoder.encode(dictionary)),
      [[1, nil], [2, 20]]
    )
    XCTAssertEqual(
      try decoder.decode([[Int?]].self, from: encoder.encode(map)),
      [[1, nil], [1, 10], [2, 20]]
    )
  }

  func test_collections_encodeThrowsForInfinityWhenEncoderRejectsIt() {
    let encoder = JSONEncoder()
    encoder.nonConformingFloatEncodingStrategy = .throw
    let set: RedBlackTreeSet<Double> = [1, .infinity]
    let multiset: RedBlackTreeMultiSet<Double> = [1, 1, .infinity]
    let dictionary: RedBlackTreeDictionary<Int, Double> = [1: 10, 2: .infinity, 3: 30]
    let map: RedBlackTreeMultiMap<Int, Double> = [(1, 10), (1, .infinity), (2, 30)]

    XCTAssertThrowsError(try encoder.encode(set))
    XCTAssertThrowsError(try encoder.encode(multiset))
    XCTAssertThrowsError(try encoder.encode(dictionary))
    XCTAssertThrowsError(try encoder.encode(map))
  }

  func test_codable_emptyTreesEncodeAsEmptyArrays() throws {
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    XCTAssertEqual(try decoder.decode([Int].self, from: encoder.encode(RedBlackTreeSet<Int>())), [])
    XCTAssertEqual(try decoder.decode([Int].self, from: encoder.encode(RedBlackTreeMultiSet<Int>())), [])
    XCTAssertEqual(
      try decoder.decode([[Int]].self, from: encoder.encode(RedBlackTreeDictionary<Int, Int>())), [])
    XCTAssertEqual(
      try decoder.decode([[Int]].self, from: encoder.encode(RedBlackTreeMultiMap<Int, Int>())), [])
  }

  private struct UnknownCountDecoder: Decoder {
    let base: Decoder
    var codingPath: [CodingKey] { base.codingPath }
    var userInfo: [CodingUserInfoKey: Any] { base.userInfo }

    func container<Key: CodingKey>(keyedBy type: Key.Type) throws -> KeyedDecodingContainer<Key> {
      try base.container(keyedBy: type)
    }

    func singleValueContainer() throws -> SingleValueDecodingContainer {
      try base.singleValueContainer()
    }

    func unkeyedContainer() throws -> UnkeyedDecodingContainer {
      Container(base: try base.unkeyedContainer())
    }

    private struct Container: UnkeyedDecodingContainer {
      var base: UnkeyedDecodingContainer
      var count: Int? { nil }
      var codingPath: [CodingKey] { base.codingPath }
      var isAtEnd: Bool { base.isAtEnd }
      var currentIndex: Int { base.currentIndex }

      mutating func decodeNil() throws -> Bool { try base.decodeNil() }
      mutating func decode<T: Decodable>(_ type: T.Type) throws -> T { try base.decode(type) }
      mutating func superDecoder() throws -> Decoder { try base.superDecoder() }

      mutating func nestedUnkeyedContainer() throws -> UnkeyedDecodingContainer {
        try base.nestedUnkeyedContainer()
      }

      mutating func nestedContainer<Key: CodingKey>(
        keyedBy type: Key.Type
      ) throws -> KeyedDecodingContainer<Key> {
        try base.nestedContainer(keyedBy: type)
      }
    }
  }

  private struct UnknownCount<T: Decodable>: Decodable {
    let value: T

    init(from decoder: Decoder) throws {
      value = try T(from: UnknownCountDecoder(base: decoder))
    }
  }

  func test_codable_unknownCountReadsThroughEndOfInput() throws {
    let decoder = JSONDecoder()
    let elements = Data("[3,1,2]".utf8)
    let pairs = Data("[[3,30],[1,10],[2,20]]".utf8)
    let set = try decoder.decode(UnknownCount<RedBlackTreeSet<Int>>.self, from: elements)
    let multi = try decoder.decode(UnknownCount<RedBlackTreeMultiSet<Int>>.self, from: elements)
    let dict = try decoder.decode(UnknownCount<RedBlackTreeDictionary<Int, Int>>.self, from: pairs)
    let map = try decoder.decode(UnknownCount<RedBlackTreeMultiMap<Int, Int>>.self, from: pairs)

    XCTAssertEqual(Array(set.value), [1, 2, 3])
    XCTAssertEqual(Array(multi.value), [1, 2, 3])
    XCTAssertEqual(dict.value, [1: 10, 2: 20, 3: 30])
    XCTAssertEqual(map.value, [(1, 10), (2, 20), (3, 30)])
  }

  func test_codable_rejectsNonArraysAndInvalidElementsAfterValidPrefix() {
    let decoder = JSONDecoder()
    for json in ["null", "{}", "[1,null,2]", #"[1,"bad",2]"#, "[1,2,false]"] {
      let data = Data(json.utf8)
      XCTAssertThrowsError(try decoder.decode(RedBlackTreeSet<Int>.self, from: data), json)
      XCTAssertThrowsError(try decoder.decode(RedBlackTreeMultiSet<Int>.self, from: data), json)
    }
    for json in [
      "null", "{}", "[[1,10],null,[2,20]]", #"[[1,10],[2,"bad"],[3,30]]"#, "[[1,10],[2,20],false]",
    ] {
      let data = Data(json.utf8)
      XCTAssertThrowsError(try decoder.decode(RedBlackTreeDictionary<Int, Int?>.self, from: data), json)
      XCTAssertThrowsError(try decoder.decode(RedBlackTreeMultiMap<Int, Int?>.self, from: data), json)
    }
  }

  func test_codable_rejectsThirdPairItemEvenWhenNull() {
    let data = Data("[[1,10],[2,20,null]]".utf8)
    func check<T: Decodable>(_ type: T.Type) {
      XCTAssertThrowsError(try JSONDecoder().decode(type, from: data)) { error in
        guard case DecodingError.dataCorrupted = error else {
          return XCTFail("Expected dataCorrupted, got \(error)")
        }
      }
    }
    check(RedBlackTreeDictionary<Int, Int?>.self)
    check(RedBlackTreeMultiMap<Int, Int?>.self)
  }

  private struct CodableMember: Comparable, Codable {
    let raw: Int
    private struct Stop: Error {}

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.raw / 10 == rhs.raw / 10 }
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.raw / 10 < rhs.raw / 10 }

    init(_ raw: Int) { self.raw = raw }

    init(from decoder: Decoder) throws {
      raw = try decoder.singleValueContainer().decode(Int.self)
      if raw == 99 { throw Stop() }
    }

    func encode(to encoder: Encoder) throws {
      if raw == 99 { throw Stop() }
      var container = encoder.singleValueContainer()
      try container.encode(raw)
    }
  }

  func test_codable_equivalentMembersRetainRepresentationsAndPairedValues() throws {
    let elements = [21, 10, 23, 30, 22]
    let pairs = [[21, 1], [10, 2], [23, 3], [30, 4], [22, 5]]
    let expected = [[10, 2], [21, 1], [22, 5], [23, 3], [30, 4]]
    let encoder = JSONEncoder()
    let decoder = JSONDecoder()
    let multi = try decoder.decode(
      RedBlackTreeMultiSet<CodableMember>.self, from: encoder.encode(elements))
    let map = try decoder.decode(
      RedBlackTreeMultiMap<CodableMember, Int>.self, from: encoder.encode(pairs))
    XCTAssertEqual(multi.map(\.raw).sorted(), elements.sorted())
    XCTAssertEqual(map.map { [$0.key.raw, $0.value] }.sorted { $0[0] < $1[0] }, expected)

    var source = RedBlackTreeMultiSet<CodableMember>()
    var sourceMap = RedBlackTreeMultiMap<CodableMember, Int>()
    for pair in pairs {
      let member = CodableMember(pair[0])
      source.insert(member)
      sourceMap.insert((member, pair[1]))
    }
    let encoded = try decoder.decode([Int].self, from: encoder.encode(source))
    let encodedPairs = try decoder.decode([[Int]].self, from: encoder.encode(sourceMap))
    XCTAssertEqual(encoded.sorted(), elements.sorted())
    XCTAssertEqual(encodedPairs.sorted { $0.lexicographicallyPrecedes($1) }, expected)
  }

  func test_codable_propagatesMemberAndKeyDecodingErrors() {
    let decoder = JSONDecoder()
    let elements = Data("[10,99,20]".utf8)
    let pairs = Data("[[10,1],[99,2],[20,3]]".utf8)
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeSet<CodableMember>.self, from: elements))
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeMultiSet<CodableMember>.self, from: elements))
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeDictionary<CodableMember, Int>.self, from: pairs))
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeMultiMap<CodableMember, Int>.self, from: pairs))
  }

  func test_codable_propagatesMemberAndKeyEncodingErrors() {
    let encoder = JSONEncoder()
    let members = [10, 99, 100].map(CodableMember.init)
    let pairs = members.map { ($0, $0.raw) }
    XCTAssertThrowsError(try encoder.encode(RedBlackTreeSet(members)))
    XCTAssertThrowsError(try encoder.encode(RedBlackTreeMultiSet(members)))
    XCTAssertThrowsError(try encoder.encode(RedBlackTreeDictionary(uniqueKeysWithValues: pairs)))
    XCTAssertThrowsError(try encoder.encode(RedBlackTreeMultiMap(keysWithValues: pairs)))
  }

  func test_codable_missingRequiredFieldDoesNotEndInput() throws {
    struct Member: Decodable, Comparable {
      let k: Int
      let values: [Int]
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.k == rhs.k }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.k < rhs.k }
    }
    let decoder = JSONDecoder()
    let valid = Data(#"[{"k":1,"values":[]}]"#.utf8)
    let invalid = Data(#"[{"k":1,"values":[]},{"k":2}]"#.utf8)
    XCTAssertEqual(try decoder.decode(RedBlackTreeSet<Member>.self, from: valid).first?.values, [])
    XCTAssertEqual(try decoder.decode(RedBlackTreeMultiSet<Member>.self, from: valid).first?.values, [])
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeSet<Member>.self, from: invalid))
    XCTAssertThrowsError(try decoder.decode(RedBlackTreeMultiSet<Member>.self, from: invalid))
  }
}
