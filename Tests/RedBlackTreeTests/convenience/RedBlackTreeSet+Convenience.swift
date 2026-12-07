@testable import RedBlackTreeCollections

// 以下を参考にした便利メソッド群
// https://github.com/tatyam-prime/SortedSet
//
// 標準コンテナに寄せた結果、メソッドとして浮き始めてきたので、盆栽対象とすることにした

extension RedBlackTreeSet {

  @inlinable
  public mutating func erase(at position: Index) -> Index {
    defer { remove(at: position) }
    return index(after: position)
  }
}

extension RedBlackTreeSet {

  @inlinable
  public mutating func removeSubrange(_ range: Range<Element>) {
    erase(lowerBound(range.lowerBound)._index ..< lowerBound(range.upperBound)._index)
  }

  @inlinable
  public mutating func removeSubrange(_ range: ClosedRange<Element>) {
    erase(lowerBound(range.lowerBound)._index ..< upperBound(range.upperBound)._index)
  }
}
