//
//  NextPermutations_99_InconsistentOrderDeathTests.swift
//  swift-ac-collections
//

// 比較が一貫しない要素でも、後続を探す走査が並びの外を読まないことの確認（f59fee8c6）。
// 一貫しない比較では列挙結果と終了は保証しない（Precondition）。ここで確かめるのは、
// `next()`を数回呼んでも範囲外の要素を比較に使わず、プロセスが正常終了することだけ。
//
// `InconsistentOrder`は`<`を常にtrue、`<=`を最初の8回だけtrue、`>=`を常にfalseにする。後続を探すループは
// `<=`がtrueの間だけ下がるので、下限がなければ先頭を越えて並びの外を読む。
// 範囲外の要素を比較に使ったことは、`tag`が並びの値でないことで検出してtrapする。
// `<=`は呼び出し回数に上限を付け、修正前でも無限ループにならないようにしてある。

#if DEATH_TEST
  import Testing
  import NextPermutationModule

  private nonisolated(unsafe) var lessOrEqualCallCount = 0

  private struct InconsistentOrder: Comparable {
    let tag: Int

    static func checked(_ value: InconsistentOrder) {
      if !(0..<3).contains(value.tag) {
        fatalError("compared an element outside the permutation: tag \(value.tag)")
      }
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
      checked(lhs)
      checked(rhs)
      return false
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
      checked(lhs)
      checked(rhs)
      return true
    }

    static func <= (lhs: Self, rhs: Self) -> Bool {
      checked(lhs)
      checked(rhs)
      lessOrEqualCallCount += 1
      return lessOrEqualCallCount <= 8
    }

    static func >= (lhs: Self, rhs: Self) -> Bool {
      checked(lhs)
      checked(rhs)
      return false
    }
  }

  struct NextPermutations_99_InconsistentOrderDeathTests {

    @Test func inconsistentOrder_doesNotReadOutsideThePermutation() async throws {
      await #expect(processExitsWith: .success) {
        let source = (0..<3).map(InconsistentOrder.init(tag:))
        var permutations = source.nextPermutations()
        for _ in 0..<4 {
          guard permutations.next() != nil else { break }
        }
      }
    }

    #if compiler(>=6.4)
    @Test func inconsistentOrder_borrowed_doesNotReadOutsideThePermutation() async throws {
      await #expect(processExitsWith: .success) {
        let source = (0..<3).map(InconsistentOrder.init(tag:))
        var permutations = source.borrowedNextPermutations()
        for _ in 0..<4 {
          guard permutations.next() != nil else { break }
        }
      }
    }
    #endif
  }
#endif
