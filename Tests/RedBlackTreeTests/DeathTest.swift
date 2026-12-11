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
}
#endif
