#if DEATH_TEST
import Foundation
import RedBlackTreeCollections
import Testing

struct RedBlackTreeDictionaryDeathTests {

  /// 空のDictionaryでも、他の木の要素を指すIndex範囲のeraseは検査で停止すること
  /// (空のときにCoWを省いても、範囲の検査は省かない)。
  @Test
  func erasingForeignRangeFromEmptyDictionary_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      let source = RedBlackTreeDictionary<Int, String>(
        uniqueKeysWithValues: (0 ..< 8).map { ($0, "\($0)") }
      )
      var target = RedBlackTreeDictionary<Int, String>()
      let lower = source.index(source.startIndex, offsetBy: 2)
      let upper = source.index(source.startIndex, offsetBy: 6)
      target.erase(lower ..< upper)
    }
  }

  @Test
  func duplicateKeysInDictionaryLiteral_terminateProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      let dictionary: RedBlackTreeDictionary<Int, Int> = [1: 1, 1: 2]
      _ = dictionary
    }
  }

  @Test
  func duplicateKeysInArrayLiteral_terminateProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      let dictionary: RedBlackTreeDictionary<Int, Int> = [(1, 1), (1, 2)]
      _ = dictionary
    }
  }

  @Test
  func duplicateKeysInUniqueKeysInitializer_terminateProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      _ = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [
        (1, 1), (1, 2),
      ])
    }
  }

  @Test
  func removingFirstFromEmptyDictionary_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var dictionary = RedBlackTreeDictionary<Int, Int>()
      dictionary.removeFirst()
    }
  }

  @Test
  func removingLastFromEmptyDictionary_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var dictionary = RedBlackTreeDictionary<Int, Int>()
      dictionary.removeLast()
    }
  }

  @Test
  func emptyStartIndexSubscript_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      let dictionary = RedBlackTreeDictionary<Int, Int>()
      _ = dictionary[dictionary.startIndex]
    }
  }

  @Test
  func removingEmptyStartIndex_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var dictionary = RedBlackTreeDictionary<Int, Int>()
      dictionary.remove(at: dictionary.startIndex)
    }
  }

  @Test
  func removingEndIndex_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var dictionary = RedBlackTreeDictionary<Int, Int>(
        uniqueKeysWithValues: (0 ..< 100).map { ($0, $0) }
      )
      dictionary.remove(at: dictionary.endIndex)
    }
  }

  @Test
  func reversedIndexRange_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c", 3: "d"]
      let lower = dictionary.index(dictionary.startIndex, offsetBy: 3)
      let upper = dictionary.index(dictionary.startIndex, offsetBy: 1)
      _ = dictionary[lower ..< upper]
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func removedIndexRange_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c"]
      let removed = dictionary.firstIndex(of: 1)!
      dictionary.remove(at: removed)
      _ = dictionary[removed...]
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func erasingReversedIndexRange_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c", 3: "d"]
      let lower = dictionary.index(dictionary.startIndex, offsetBy: 3)
      let upper = dictionary.index(dictionary.startIndex, offsetBy: 1)
      _ = dictionary.erase(lower ..< upper)
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func erasingThroughReversedRangeView_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c", 3: "d"]
      let lower = dictionary.index(dictionary.startIndex, offsetBy: 3)
      let upper = dictionary.index(dictionary.startIndex, offsetBy: 1)
      dictionary[lower ..< upper].erase(where: { _ in false })
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func conditionallyErasingReversedRange_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c", 3: "d"]
      let lower = dictionary.index(dictionary.startIndex, offsetBy: 3)
      let upper = dictionary.index(dictionary.startIndex, offsetBy: 1)
      dictionary.erase(lower ..< upper) { _ in false }
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func endIndexSubscript_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      let dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c"]
      _ = dictionary[dictionary.endIndex]
    }
  }

  @Test
  func closedRangeEndIndexThenStartIndex_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c"]
      _ = dictionary[dictionary.endIndex ... dictionary.startIndex]
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func closedRangeStartIndexThenEndIndex_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = [0: "a", 1: "b", 2: "c"]
      _ = dictionary[dictionary.startIndex ... dictionary.endIndex]
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func indexBeforeStartIndex_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = (0 ..< 10)
        .reduce(into: RedBlackTreeDictionary<Int, Int>()) { $0[$1] = $1 }
      var i = dictionary.startIndex
      i = dictionary.index(before: i)
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func indexAfterEndIndex_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = (0 ..< 10)
        .reduce(into: RedBlackTreeDictionary<Int, Int>()) { $0[$1] = $1 }
      var i = dictionary.endIndex
      i = dictionary.index(after: i)
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func indexOffsetByBeyondBounds_terminatesWithoutInvalidMemoryAccess() async {
    let result1 = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = (0 ..< 10)
        .reduce(into: RedBlackTreeDictionary<Int, Int>()) { $0[$1] = $1 }
      var i = dictionary.startIndex
      i = dictionary.index(i, offsetBy: -1)
    }
    expectNoInvalidMemoryAccess(result1)

    let result2 = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = (0 ..< 10)
        .reduce(into: RedBlackTreeDictionary<Int, Int>()) { $0[$1] = $1 }
      var i = dictionary.endIndex
      i = dictionary.index(i, offsetBy: 1)
    }
    expectNoInvalidMemoryAccess(result2)
  }

  @Test
  func indexOffsetByLimitedByBeyondBounds_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result1 = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = (0 ..< 10)
        .reduce(into: RedBlackTreeDictionary<Int, Int>()) { $0[$1] = $1 }
      let i = dictionary.startIndex
      _ = dictionary.index(i, offsetBy: -1, limitedBy: dictionary.endIndex)
    }
    expectNoInvalidMemoryAccess(result1)

    let result2 = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = (0 ..< 10)
        .reduce(into: RedBlackTreeDictionary<Int, Int>()) { $0[$1] = $1 }
      let i = dictionary.endIndex
      _ = dictionary.index(i, offsetBy: 1, limitedBy: dictionary.startIndex)
    }
    expectNoInvalidMemoryAccess(result2)
  }

  @Test
  func
    formIndexOffsetByLimitedByBeyondBounds_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result1 = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = (0 ..< 10)
        .reduce(into: RedBlackTreeDictionary<Int, Int>()) { $0[$1] = $1 }
      var i = dictionary.startIndex
      _ = dictionary.formIndex(&i, offsetBy: -1, limitedBy: dictionary.endIndex)
    }
    expectNoInvalidMemoryAccess(result1)

    let result2 = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = (0 ..< 10)
        .reduce(into: RedBlackTreeDictionary<Int, Int>()) { $0[$1] = $1 }
      var i = dictionary.endIndex
      _ = dictionary.formIndex(
        &i,
        offsetBy: 1,
        limitedBy: dictionary.startIndex
      )
    }
    expectNoInvalidMemoryAccess(result2)
  }

  @Test
  func indexOffsetByLimitedByStaleLimit_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dictionary: RedBlackTreeDictionary = [0: 0, 1: 1, 2: 2]
      let start = dictionary.startIndex
      let staleLimit = dictionary.index(after: start)
      dictionary.remove(at: staleLimit)
      _ = dictionary.index(start, offsetBy: 1, limitedBy: staleLimit)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func
    formIndexOffsetByLimitedByStaleLimit_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dictionary: RedBlackTreeDictionary = [0: 0, 1: 1, 2: 2]
      var start = dictionary.endIndex
      let staleLimit = dictionary.index(before: start)
      dictionary.remove(at: staleLimit)
      _ = dictionary.formIndex(&start, offsetBy: -1, limitedBy: staleLimit)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func
    mappedValuesSubscriptWithErasedIndex_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dictionary: RedBlackTreeDictionary = [0: "a", 1: "b"]
      let stale = dictionary.startIndex
      dictionary.remove(at: stale)
      _ = dictionary.values[stale]
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func
    mappedValuesAssignmentWithErasedIndex_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dictionary: RedBlackTreeDictionary = [0: "a", 1: "b"]
      let stale = dictionary.startIndex
      dictionary.remove(at: stale)
      dictionary.values[stale] = "stale"
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func mappedValuesSwapWithErasedIndex_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dictionary: RedBlackTreeDictionary = [0: "a", 1: "b"]
      let stale = dictionary.startIndex
      dictionary.remove(at: stale)
      dictionary.values.swapAt(stale, dictionary.startIndex)
    }

    expectNoInvalidMemoryAccess(result)
  }

  /// 同じ無効なIndexを2つ渡しても、同一位置として何もせずに返らず、事前条件違反で停止すること（RBT-099）。
  @Test
  func
    mappedValuesSwapWithSameErasedIndex_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dictionary: RedBlackTreeDictionary = [0: "a", 1: "b"]
      let stale = dictionary.startIndex
      dictionary.remove(at: stale)
      dictionary.values.swapAt(stale, stale)
    }

    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func mappedValuesSubscriptAtTreeEnd_terminatesWithoutInvalidMemoryAccess()
    async
  {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dictionary: RedBlackTreeDictionary = [0: "a", 1: "b"]
      _ = dictionary.values[dictionary.endIndex]
    }

    expectNoInvalidMemoryAccess(result)
  }

  private func expectNoInvalidMemoryAccess(_ result: ExitTest.Result?) {
    guard let result else { return }

    #if canImport(Darwin) || canImport(Glibc)
    #expect(result.exitStatus != .signal(SIGSEGV))
    #expect(result.exitStatus != .signal(SIGBUS))
    #endif

    let standardError = String(
      decoding: result.standardErrorContent,
      as: UTF8.self
    )
    #expect(!standardError.contains("AddressSanitizer"))
  }
}
#endif

#if DEATH_TEST
import RedBlackTreeCollections
import Testing
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

struct RedBlackTreeDictionaryRangePredicatePropagationTests {
  // A subprocess keeps the pre-fix fatalError from terminating the test runner.
  @Test
  func predicateErrorPropagatesFromHalfOpenIndexRangeExpression() async {
    await #expect(processExitsWith: .exitCode(0)) {
      struct PredicateFailure: Error {}
      let original = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [
        (1, 10), (2, 20), (3, 30),
      ])
      var receiver = original
      let lo = receiver.startIndex
      let hi = receiver.endIndex
      var calls = 0
      do {
        try receiver.erase(
          lo ..< hi,
          where: { _ in
            calls += 1
            if calls == 2 { throw PredicateFailure() }
            return true
          }
        )
        exit(81)  // Returning normally would swallow the error.
      } catch is PredicateFailure {
        guard calls == 2, original.count == 3 else { exit(82) }
        exit(0)
      } catch {
        exit(83)  // The original error must not be replaced.
      }
    }
  }
  // A subprocess keeps the pre-fix fatalError from terminating the test runner.
  @Test
  func predicateErrorPropagatesFromPartialIndexRangeExpression() async {
    await #expect(processExitsWith: .exitCode(0)) {
      struct PredicateFailure: Error {}
      let original = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [
        (1, 10), (2, 20), (3, 30),
      ])
      var receiver = original
      let lo = receiver.startIndex
      var calls = 0
      do {
        try receiver.erase(
          lo...,
          where: { _ in
            calls += 1
            if calls == 2 { throw PredicateFailure() }
            return true
          }
        )
        exit(81)  // Returning normally would swallow the error.
      } catch is PredicateFailure {
        guard calls == 2, original.count == 3 else { exit(82) }
        exit(0)
      } catch {
        exit(83)  // The original error must not be replaced.
      }
    }
  }
}
#endif

#if DEATH_TEST && !DISABLE_OFFSET_OVERFLOW_GUARD
extension RedBlackTreeDictionaryDeathTests {
  // RBT-076: 確保サイズが桁あふれする容量は、確保前に停止すること。
  @Test
  func extremeMinimumCapacity_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      _ = RedBlackTreeDictionary<Int, Int>(minimumCapacity: Int.max)
    }
  }
}
#endif

#if DEATH_TEST
/// 消したときに文字列の領域が解放されるよう、毎回新しく作る要素。
private func freshElement(_ c: Character) -> String {
  String(repeating: c, count: 40)
}
#endif

#if DEATH_TEST
private func expectNoInvalidMemoryAccess(_ result: ExitTest.Result?) {
  guard let result else { return }

  #if canImport(Darwin) || canImport(Glibc)
  #expect(result.exitStatus != .signal(SIGSEGV))
  #expect(result.exitStatus != .signal(SIGBUS))
  #endif

  let standardError = String(
    decoding: result.standardErrorContent,
    as: UTF8.self
  )
  #expect(!standardError.contains("AddressSanitizer"))
}

/// 容量を保ったまま全削除したDictionaryと、削除前に取ったIndex・IndexRange。
private func dictionaryAfterRemoveAllKeepingCapacity() -> (
  tree: RedBlackTreeDictionary<String, String>,
  stale: RedBlackTreeDictionary<String, String>.Index,
  staleRange: RedBlackTreeDictionary<String, String>.IndexRange
) {
  var t = RedBlackTreeDictionary<String, String>()
  for c in "abc" { t[freshElement(c)] = freshElement(c) }
  let stale = t.index(after: t.startIndex)
  let staleRange = t.equalRange(freshElement("b"))
  t.removeAll(keepingCapacity: true)
  t[freshElement("x")] = freshElement("x")
  return (t, stale, staleRange)
}

// RBT-104: 範囲を受け取るAPIに、容量保持の全削除より前に取ったIndex・IndexRangeを渡しても、破棄済みの中身を読む前に停止すること。
struct RedBlackTreeDictionaryRemoveAllKeepingCapacityDeathTests {

  @Test
  func containsSubrangeIndexRange_returnsFalse() {
    let (t, _, staleRange) = dictionaryAfterRemoveAllKeepingCapacity()
    #expect(!t.containsSubrange(staleRange))
  }

  @Test
  func containsSubrangeExpression_returnsFalse() {
    let (t, stale, _) = dictionaryAfterRemoveAllKeepingCapacity()
    #expect(!t.containsSubrange(stale ..< t.endIndex))
  }

  @Test
  func subscriptIndexRangeFirst_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let (t, _, staleRange) = dictionaryAfterRemoveAllKeepingCapacity()
      _ = t[staleRange].first
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func subscriptExpressionFirst_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let (t, stale, _) = dictionaryAfterRemoveAllKeepingCapacity()
      _ = t[stale ..< t.endIndex].first
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func eraseIndexRange_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var (t, _, staleRange) = dictionaryAfterRemoveAllKeepingCapacity()
      _ = t.erase(staleRange)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func eraseExpression_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var (t, stale, _) = dictionaryAfterRemoveAllKeepingCapacity()
      _ = t.erase(stale ..< t.endIndex)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func eraseIndexRangeWhere_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var (t, _, staleRange) = dictionaryAfterRemoveAllKeepingCapacity()
      t.erase(staleRange, where: { _ in true })
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func eraseExpressionWhere_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var (t, stale, _) = dictionaryAfterRemoveAllKeepingCapacity()
      t.erase(stale ..< t.endIndex, where: { _ in true })
    }
    expectNoInvalidMemoryAccess(result)
  }
}
#endif

#if DEATH_TEST
// RBT-117: 文書精査で、事前条件の違反を確かめるデステストが無いと分かったもの。
// 止まり方（強制アンラップか fatalError か）は固定せず、不正メモリアクセスなしで停止することだけを確かめる。
// erase(_:) -> Index は RBT-119 で、他の Index API と同じ fatalError(.invalidIndex) に揃えた。
// precondition による検査は、`-Ounchecked` では停止を保証しない（Design-RuntimeChecks.md）。
// 後段にも境界検査があるため、停止せずに終わることを意味しない。
struct RedBlackTreeDictionaryPreconditionDeathTests {

  @Test
  func eraseEndIndex_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      _ = dict.erase(dict.endIndex)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func eraseRemovedIndex_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      let removed = dict.index(forKey: 2)!
      dict.remove(at: removed)
      _ = dict.erase(removed)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func removeAtRemovedIndex_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      let removed = dict.index(forKey: 2)!
      dict.remove(at: removed)
      _ = dict.remove(at: removed)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func insertWithRemovedHint_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      let removed = dict.index(forKey: 2)!
      dict.remove(at: removed)
      _ = dict.insert((key: 2, value: "x"), hint: removed)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func updateWithRemovedHint_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      let removed = dict.index(forKey: 2)!
      dict.remove(at: removed)
      _ = dict.update((key: 2, value: "x"), hint: removed)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func updateValueForKeyWithRemovedHint_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      let removed = dict.index(forKey: 2)!
      dict.remove(at: removed)
      _ = dict.updateValue("x", forKey: 2, hint: removed)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func removeFirstNegative_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      dict.removeFirst(-1)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func removeFirstMoreThanCount_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      dict.removeFirst(5)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func removeLastNegative_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      dict.removeLast(-1)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func removeLastMoreThanCount_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      dict.removeLast(5)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func initSortedKeysWithDuplicateKeys_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      _ = RedBlackTreeDictionary<Int, String>(sortedKeysWithValues: [(1, "a"), (1, "b")])
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func initSortedKeysWithDecreasingKeys_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      _ = RedBlackTreeDictionary<Int, String>(sortedKeysWithValues: [(2, "a"), (1, "b")])
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func boundDistanceEvaluationFailure_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let dict: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c", 4: "d"]
      _ = dict.distance(from: .start, to: .end.advanced(by: 1))
    }
    expectNoInvalidMemoryAccess(result)
  }
}
#endif

#if DEATH_TEST
extension RedBlackTreeDictionaryPreconditionDeathTests {

  @Test
  func formIndexOffsetByBeforeStart_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let tree = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [(1, 1), (2, 2), (3, 3)])
      var index = tree.startIndex
      tree.formIndex(&index, offsetBy: -1)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func formIndexOffsetByAfterEnd_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      let tree = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [(1, 1), (2, 2), (3, 3)])
      var index = tree.endIndex
      tree.formIndex(&index, offsetBy: 1)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func indexAfterRemovedIndex_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var tree = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [(1, 1), (2, 2), (3, 3)])
      let removed = tree.index(forKey: 2)!
      tree.remove(at: removed)
      _ = tree.index(after: removed)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func indexBeforeRemovedIndex_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var tree = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [(1, 1), (2, 2), (3, 3)])
      let removed = tree.index(forKey: 2)!
      tree.remove(at: removed)
      _ = tree.index(before: removed)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func distanceFromRemovedIndex_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var tree = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [(1, 1), (2, 2), (3, 3)])
      let removed = tree.index(forKey: 2)!
      tree.remove(at: removed)
      _ = tree.distance(from: removed, to: tree.endIndex)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func distanceToRemovedIndex_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var tree = RedBlackTreeDictionary<Int, Int>(uniqueKeysWithValues: [(1, 1), (2, 2), (3, 3)])
      let removed = tree.index(forKey: 2)!
      tree.remove(at: removed)
      _ = tree.distance(from: tree.startIndex, to: removed)
    }
    expectNoInvalidMemoryAccess(result)
  }
}
#endif

#if DEATH_TEST
extension RedBlackTreeDictionaryDeathTests {

  // 範囲Viewを別途生成したViewで置き換えて、本体全体を書き戻す操作を拒否する。
  @Test
  func assigningUnrelatedViewToDictionaryIndexRange_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
      let other: RedBlackTreeDictionary = [7: "x", 8: "y", 9: "z"]
      let two = collection.firstIndex(of: 2)!
      let eight = other.firstIndex(of: 8)!
      collection[two ... two] = other[eight ... eight]
    }
  }

  @Test
  func assigningUnrelatedViewToDictionaryBoundRange_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
      let other: RedBlackTreeDictionary = [7: "x", 8: "y", 9: "z"]
      collection[equalRange(2)] = other[equalRange(8)]
    }
  }

  @Test
  func assigningUnrelatedValuesToDictionary_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeDictionary = [1: "a", 2: "b"]
      let other: RedBlackTreeDictionary = [7: "x", 8: "y"]
      collection.values = other.values
    }
  }

  @Test
  func replacingThroughInoutUnrelatedValuesToDictionary_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeDictionary = [1: "a", 2: "b"]
      let other: RedBlackTreeDictionary = [7: "x", 8: "y"]
      func replace(_ target: inout RedBlackTreeDictionary<Int, String>.Values,
                   with replacement: RedBlackTreeDictionary<Int, String>.Values) {
        target = replacement
      }
      replace(&collection.values, with: other.values)
    }
  }
}
#endif
