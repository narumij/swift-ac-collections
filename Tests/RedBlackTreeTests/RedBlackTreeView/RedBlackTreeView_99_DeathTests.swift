#if DEATH_TEST
import Foundation
@testable import RedBlackTreeCollections
import Testing

/// 共有Viewの空での`removeFirst()` / `removeLast()`が、通常構成で停止することを確かめる。
///
/// 契約検査(`preconditionFailure`)なので、`-Ounchecked`では停止を保証しない
/// (`Design-RuntimeChecks.md`)。停止せずに終わることを意味しない。
struct RedBlackTreeViewDeathTests {

  // MARK: - KeyOnly Range View

  @Test
  func removingFirstFromEmptyKeyOnlyRangeView_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var set = RedBlackTreeSet<Int>()
      set[...].removeFirst()
    }
  }

  @Test
  func removingLastFromEmptyKeyOnlyRangeView_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var set = RedBlackTreeSet<Int>()
      set[...].removeLast()
    }
  }

  @Test
  func removingFirstFromEmptyKeyOnlyRangeViewOfNonEmptySet_terminatesProcess()
    async
  {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var set: RedBlackTreeSet = [1, 2, 3]
      let start = set.startIndex
      set[start._index ..< start._index].removeFirst()
    }
  }

  // MARK: - KeyValue Range View

  @Test
  func removingFirstFromEmptyKeyValueRangeView_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var dictionary = RedBlackTreeDictionary<Int, Int>()
      dictionary[...].removeFirst()
    }
  }

  @Test
  func removingLastFromEmptyKeyValueRangeView_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var dictionary = RedBlackTreeDictionary<Int, Int>()
      dictionary[...].removeLast()
    }
  }

  @Test
  func
    removingLastFromEmptyKeyValueRangeViewOfNonEmptyDictionary_terminatesProcess()
    async
  {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var dictionary: RedBlackTreeDictionary = [1: 1, 2: 2, 3: 3]
      let start = dictionary.startIndex
      dictionary[start ..< start].removeLast()
    }
  }

  // MARK: - Mapped Values View

  @Test
  func removingFirstFromEmptyMappedValuesView_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var dictionary = RedBlackTreeDictionary<Int, Int>()
      dictionary.values.removeFirst()
    }
  }

  @Test
  func removingLastFromEmptyMappedValuesView_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var dictionary = RedBlackTreeDictionary<Int, Int>()
      dictionary.values.removeLast()
    }
  }
}
#endif

#if DEATH_TEST
private func expectNoInvalidMemoryAccess(_ result: ExitTest.Result?) {
  guard let result else { return }
  #if canImport(Darwin) || canImport(Glibc)
  #expect(result.exitStatus != .signal(SIGSEGV), "SIGSEGV による停止は不正メモリアクセスの可能性がある")
  #expect(result.exitStatus != .signal(SIGBUS), "SIGBUS による停止は不正メモリアクセスの可能性がある")
  #endif
  let stderr = String(decoding: result.standardErrorContent, as: UTF8.self)
  #expect(!stderr.contains("AddressSanitizer"), "Address Sanitizer が不正メモリアクセスを検出した")
}

// RBT-117: 文書精査（第4回）で、事前条件の違反を確かめるデステストが無いと分かったもの。
// 止まり方は固定せず、不正メモリアクセスなしで停止することだけを確かめる。
// View の removeFirst(_:) / removeLast(_:) は先に k >= 0 だけを検査し、k > count のときは
// View 内を消したあと内側の removeFirst() / removeLast() で止まる。どちらも事前条件違反として扱う。
// precondition による検査は、`-Ounchecked` では停止を保証しない（Design-RuntimeChecks.md）。
// 後段にも境界検査があるため、停止せずに終わることを意味しない。
struct RedBlackTreeViewPreconditionDeathTests {

  @Test
  func keyOnlyRemoveFirstNegative_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var set: RedBlackTreeSet = [1, 2, 3, 4, 5]
      let lower = set.firstIndex(of: 2)!, upper = set.firstIndex(of: 5)!
      set[lower._index ..< upper._index].removeFirst(-1)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyOnlyRemoveLastNegative_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var set: RedBlackTreeSet = [1, 2, 3, 4, 5]
      let lower = set.firstIndex(of: 2)!, upper = set.firstIndex(of: 5)!
      set[lower._index ..< upper._index].removeLast(-1)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyValueRemoveFirstNegative_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c", 4: "d", 5: "e"]
      let lower = dict.index(forKey: 2)!, upper = dict.index(forKey: 5)!
      dict[lower ..< upper].removeFirst(-1)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyValueRemoveLastNegative_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c", 4: "d", 5: "e"]
      let lower = dict.index(forKey: 2)!, upper = dict.index(forKey: 5)!
      dict[lower ..< upper].removeLast(-1)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func mappedValuesRemoveFirstNegative_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c", 4: "d", 5: "e"]
      let lower = dict.index(forKey: 2)!, upper = dict.index(forKey: 5)!
      dict[lower ..< upper].values.removeFirst(-1)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func mappedValuesRemoveLastNegative_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c", 4: "d", 5: "e"]
      let lower = dict.index(forKey: 2)!, upper = dict.index(forKey: 5)!
      dict[lower ..< upper].values.removeLast(-1)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyOnlyRemoveFirstMoreThanCount_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var set: RedBlackTreeSet = [1, 2, 3, 4, 5]
      let lower = set.firstIndex(of: 2)!, upper = set.firstIndex(of: 5)!
      set[lower._index ..< upper._index].removeFirst(4)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyOnlyRemoveLastMoreThanCount_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var set: RedBlackTreeSet = [1, 2, 3, 4, 5]
      let lower = set.firstIndex(of: 2)!, upper = set.firstIndex(of: 5)!
      set[lower._index ..< upper._index].removeLast(4)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyValueRemoveFirstMoreThanCount_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c", 4: "d", 5: "e"]
      let lower = dict.index(forKey: 2)!, upper = dict.index(forKey: 5)!
      dict[lower ..< upper].removeFirst(4)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyValueRemoveLastMoreThanCount_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c", 4: "d", 5: "e"]
      let lower = dict.index(forKey: 2)!, upper = dict.index(forKey: 5)!
      dict[lower ..< upper].removeLast(4)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func mappedValuesRemoveFirstMoreThanCount_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c", 4: "d", 5: "e"]
      let lower = dict.index(forKey: 2)!, upper = dict.index(forKey: 5)!
      dict[lower ..< upper].values.removeFirst(4)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func mappedValuesRemoveLastMoreThanCount_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c", 4: "d", 5: "e"]
      let lower = dict.index(forKey: 2)!, upper = dict.index(forKey: 5)!
      dict[lower ..< upper].values.removeLast(4)
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyOnlyRemoveLastFromEmptyViewOfNonEmptySet_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var set: RedBlackTreeSet = [1, 2, 3]
      let start = set.startIndex
      set[start._index ..< start._index].removeLast()
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyValueRemoveFirstFromEmptyViewOfNonEmptyDictionary_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var dict: RedBlackTreeDictionary = [1: "a", 2: "b", 3: "c"]
      let start = dict.startIndex
      dict[start ..< start].removeFirst()
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyOnlyRemoveFirstFromEmptyViewOfMultiSet_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var set: RedBlackTreeMultiSet = [1, 2, 2, 3]
      let start = set.startIndex
      set[start._index ..< start._index].removeFirst()
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyOnlyRemoveLastFromEmptyViewOfMultiSet_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var set: RedBlackTreeMultiSet = [1, 2, 2, 3]
      let start = set.startIndex
      set[start._index ..< start._index].removeLast()
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyValueRemoveFirstFromEmptyViewOfMultiMap_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c")]
      let start = map.startIndex
      map[start ..< start].removeFirst()
    }
    expectNoInvalidMemoryAccess(result)
  }

  @Test
  func keyValueRemoveLastFromEmptyViewOfMultiMap_terminatesWithoutInvalidMemoryAccess() async {
    let result = await #expect(
      processExitsWith: .failure,
      observing: [\.standardErrorContent]
    ) {
      var map: RedBlackTreeMultiMap<Int, String> = [(1, "a"), (2, "b"), (2, "c")]
      let start = map.startIndex
      map[start ..< start].removeLast()
    }
    expectNoInvalidMemoryAccess(result)
  }
}
#endif
