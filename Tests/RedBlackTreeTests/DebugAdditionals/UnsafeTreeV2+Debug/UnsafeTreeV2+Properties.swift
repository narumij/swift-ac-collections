#if DEBUG || _TREE_COPY_COUNTER
@testable import RedBlackTreeCollections
#endif

#if DEBUG
extension UnsafeTreeV2 {

  @inlinable
  public var underestimatedCount: Int { count }

  @inlinable
  var freeCapacity: Int {
    _buffer.withUnsafeMutablePointerToHeader { $0.pointee.freshPoolCapacity - $0.pointee.count }
  }
}
#endif

#if _TREE_COPY_COUNTER
extension UnsafeTreeV2 {

  func setCopyCount(_ value: UInt) {
    _buffer.withUnsafeMutablePointerToHeader {
      $0.pointee.copyCount = value
    }
  }
}
#endif
