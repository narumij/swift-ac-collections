#if DEBUG && DEATH_TEST
@testable import RedBlackTreeCollections
import Testing

struct RedBlackTreeMultiSetInternalTests {

  @Test
  func boundExpressionIndexValidity() {
    let set = RedBlackTreeMultiSet<Int>(0 ..< 10)

    #expect(set.isValid(.index(set.startIndex._index)))
    #expect(!set.isValid(.index(set.endIndex._index)))
    #expect(!set.isValid(.index(.nullptr)))
  }
}
#endif
