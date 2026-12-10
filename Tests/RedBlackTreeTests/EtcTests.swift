// このファイル自体は整理整頓時に消さないこと
// 新しいテストを最初に書く下書き場所。整理整頓では中身を各型の仕様ファイルへ移してよいが、
// このファイルと、ひな形のメソッドは残すこと。
import XCTest

#if ENABLE_HEAVY_PERFORMANCE_TEST && ENABLE_UNSAFE_LAZY_DETACH
import Dispatch
import Synchronization
#endif

#if DEBUG
@testable import RedBlackTreeCollections
#else
import RedBlackTreeCollections
#endif

/// 棚卸し用の雑多な検証置き場。
final class EtcTests: RedBlackTreeTestCase, _UnsafeNodePtrType {

  override func setUpWithError() throws { try super.setUpWithError() }

  override func tearDownWithError() throws { try super.tearDownWithError() }

  func test_このメソッドはひな形なので整理整頓時に消さないこと() throws {
    let set: RedBlackTreeSet<Int> = [1, 2, 3]
    XCTAssertEqual(set.count, 3)
  }

  #if ENABLE_HEAVY_PERFORMANCE_TEST && ENABLE_UNSAFE_LAZY_DETACH
  // 従来版の初回公開は競合し得るため、TSan とは別に Release で実行する。
  // 初回公開で同じ参照と初期化済みの値を観測することを確認する。
  // 有限回の実行であり、公開順序が崩れていても必ず検出できるとは限らない。
  func test_concurrentFirstIndexReadsObserveSameInitializedReference() throws {
    for round in 0..<1_000 {
      // 容量を指定し、初期化済みの空シングルトンを避ける。ここではまだ Index を作らない。
      // Sendable に適合しない従来版を、この競合の観測に限って意図的に共有する。
      nonisolated(unsafe) let set = RedBlackTreeSet<Int>(minimumCapacity: 1)
      let observations = Mutex<[(ObjectIdentifier, Bool)]>([])
      DispatchQueue.concurrentPerform(iterations: 6) { _ in
        let tie = set.endIndex.lazyDetach
        // isDetached と同じ Bool を、結果記録用ロックを取る前に読む。
        let detached = tie.withUnsafeMutablePointerToHeader { $0.pointee }
        let id = ObjectIdentifier(tie)
        observations.withLock { $0.append((id, detached)) }
      }
      let published = set.endIndex.lazyDetach
      XCTAssertFalse(published === _emptyLazyDetach, "round \(round)")
      observations.withLock { results in
        for (id, detached) in results {
          XCTAssertEqual(id, ObjectIdentifier(published), "round \(round)")
          XCTAssertFalse(detached, "round \(round)")
        }
      }
    }
  }
  #endif

}
