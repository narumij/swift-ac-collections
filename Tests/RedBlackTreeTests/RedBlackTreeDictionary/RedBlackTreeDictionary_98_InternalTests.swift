#if DEBUG && DEATH_TEST
@testable import RedBlackTreeCollections
import Testing

struct RedBlackTreeDictionaryInternalTests {

  @Test
  func boundExpressionIndexValidity() {
    let dictionary = RedBlackTreeDictionary<Int, Int>(
      uniqueKeysWithValues: (0 ..< 10).map { ($0, $0 + 3) }
    )

    #expect(dictionary.isValid(.index(dictionary.startIndex)))
    #expect(!dictionary.isValid(.index(dictionary.endIndex)))
    #expect(!dictionary.isValid(.index(.nullptr)))

    let middle = dictionary.index(dictionary.startIndex, offsetBy: 5)
    #expect(dictionary[.index(middle)]?.key == 5)
    #expect(dictionary[.index(middle)]?.value == 8)
    #expect(dictionary[.index(dictionary.endIndex).before]?.key == 9)
    #expect(dictionary[.index(dictionary.endIndex).before]?.value == 12)
    #expect(dictionary[.index(.nullptr).before] == nil)
  }
}
#endif
