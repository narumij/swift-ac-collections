@testable import RedBlackTreeCollections

// 以下を参考にした便利メソッド群
// https://github.com/tatyam-prime/SortedSet
//
// 標準コンテナに寄せた結果、メソッドとして浮き始めてきたので、盆栽対象とすることにした

extension RedBlackTreeMultiSet {

  @inlinable
  public mutating func removeSubrange(_ range: Range<Element>) {
    _ = erase(lowerBound(range.lowerBound)._index ..< lowerBound(range.upperBound)._index)
  }

  @inlinable
  public mutating func removeSubrange(_ range: ClosedRange<Element>) {
    _ = erase(lowerBound(range.lowerBound)._index ..< upperBound(range.upperBound)._index)
  }
}
