// SPDX-License-Identifier: Apache-2.0

// NORMAL_RELEASE_TEST で実行する。既知の通常経路の競合を TSan ジョブに持ち込まない。
// 実行検査は、公開順序が崩れていても必ず落ちるとは限らない。
// fence を外した抽出コードでも、300,000 ラウンド × 40 回の実行で落ちたのは 12 回だった。
#if ENABLE_HEAVY_PERFORMANCE_TEST && !ENABLE_EXPERIMENTAL_TSAN_SAFE
import Dispatch
import RedBlackTreeCollections
import Synchronization
import Testing

struct LazyDetachPublicationTests {
  @Test
  func concurrentFirstIndexReads() throws {
    typealias Index = RedBlackTreeSet<Int>.Index
    try #require(MemoryLayout<_LazyTie?>.size == MemoryLayout<UnsafeRawPointer>.size)
    try #require(MemoryLayout<_LazyTie?>.alignment == MemoryLayout<UnsafeRawPointer>.alignment)

    for round in 0..<1_000 {
      // 容量を指定し、初期化済みの空シングルトンを避ける。ここではまだ Index を作らない。
      let set = RedBlackTreeSet<Int>(minimumCapacity: 1)
      let observations = Mutex<[(Index, Bool)]>([])
      DispatchQueue.concurrentPerform(iterations: 6) { _ in
        let index = set.endIndex
        // isDetached と同じ Bool を、結果記録用ロックを取る前に読む。
        let detached = index.lazyDetach.withUnsafeMutablePointerToHeader { $0.pointee }
        observations.withLock { $0.append((index, detached)) }
      }
      let published = set.endIndex.lazyDetach
      let valid = observations.withLock { results in
        results.allSatisfy { index, detached in
          !detached && index.lazyDetach === published
        }
      }
      try #require(valid && published !== _emptyLazyDetach, "round \(round)")
    }
  }
}
#endif
