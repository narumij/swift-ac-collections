// このファイル自体は整理整頓時に消さないこと
// 新しいテストを最初に書く下書き場所。整理整頓では中身を各型の仕様ファイルへ移してよいが、
// このファイルと、ひな形のメソッドは残すこと。

#if DEATH_TEST
import Foundation
import RedBlackTreeCollections
import Testing

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// 棚卸し用の雑多な検証置き場。
struct Test {
  @Test
  func `このメソッドはひな形なので整理整頓時に消さないこと`() async throws {
    await #expect(processExitsWith: .failure, ) { fatalError() }
  }
  
  // RBT-121: 範囲Viewを別途生成したViewで置き換えて、本体全体を書き戻す操作を拒否する。
  @Test
  func assigningUnrelatedViewToSetIndexRange_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var set: RedBlackTreeSet = [1, 2, 3]
      let other: RedBlackTreeSet = [7, 8, 9]
      let two = set.firstIndex(of: 2)!
      let eight = other.firstIndex(of: 8)!
      set[two ... two] = other[eight ... eight]
    }
  }

  @Test
  func assigningUnrelatedViewToSetBoundRange_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var set: RedBlackTreeSet = [1, 2, 3]
      let other: RedBlackTreeSet = [7, 8, 9]
      set[equalRange(2)] = other[equalRange(8)]
    }
  }

  @Test
  func assigningUnrelatedViewToMultiSetIndexRange_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeMultiSet = [1, 2, 3]
      let other: RedBlackTreeMultiSet = [7, 8, 9]
      let two = collection.firstIndex(of: 2)!
      let eight = other.firstIndex(of: 8)!
      collection[two ... two] = other[eight ... eight]
    }
  }

  @Test
  func assigningUnrelatedViewToMultiSetBoundRange_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeMultiSet = [1, 2, 3]
      let other: RedBlackTreeMultiSet = [7, 8, 9]
      collection[equalRange(2)] = other[equalRange(8)]
    }
  }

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
  func assigningUnrelatedViewToMultiMapIndexRange_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeMultiMap = [(1, "a"), (2, "b"), (3, "c")]
      let other: RedBlackTreeMultiMap = [(7, "x"), (8, "y"), (9, "z")]
      let two = collection.firstIndex(of: 2)!
      let eight = other.firstIndex(of: 8)!
      collection[two ... two] = other[eight ... eight]
    }
  }

  @Test
  func assigningUnrelatedViewToMultiMapBoundRange_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeMultiMap = [(1, "a"), (2, "b"), (3, "c")]
      let other: RedBlackTreeMultiMap = [(7, "x"), (8, "y"), (9, "z")]
      collection[equalRange(2)] = other[equalRange(8)]
    }
  }

  @Test
  func assigningUnrelatedViewToMultiMapKey_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeMultiMap = [(1, "a"), (2, "b"), (2, "c")]
      let other: RedBlackTreeMultiMap = [(7, "x"), (8, "y"), (8, "z")]
      collection[2] = other[8]
    }
  }

  @Test
  func assigningUnrelatedEmptyViewToMultiMapKey_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeMultiMap = [(1, "a"), (2, "b"), (2, "c")]
      let other: RedBlackTreeMultiMap = [(7, "x"), (8, "y"), (8, "z")]
      collection[2] = other[99]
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

  @Test
  func assigningUnrelatedValuesToMultiMap_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeMultiMap = [(1, "a"), (2, "b")]
      let other: RedBlackTreeMultiMap = [(7, "x"), (8, "y")]
      collection.values = other.values
    }
  }

  @Test
  func replacingThroughInoutUnrelatedValuesToMultiMap_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeMultiMap = [(1, "a"), (2, "b")]
      let other: RedBlackTreeMultiMap = [(7, "x"), (8, "y")]
      func replace(_ target: inout RedBlackTreeMultiMap<Int, String>.Values,
                   with replacement: RedBlackTreeMultiMap<Int, String>.Values) {
        target = replacement
      }
      replace(&collection.values, with: other.values)
    }
  }

  @Test
  func assigningKeyGroupToMultiMapValues_terminatesProcess() async {
    await #expect(processExitsWith: .signal(expectedSwiftTrapSignal)) {
      var collection: RedBlackTreeMultiMap = [(1, "a"), (2, "b")]
      let other: RedBlackTreeMultiMap = [(7, "x"), (8, "y"), (8, "z")]
      collection.values = other[8]
    }
  }

}
#endif
