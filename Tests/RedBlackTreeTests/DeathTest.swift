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
  
}
#endif
