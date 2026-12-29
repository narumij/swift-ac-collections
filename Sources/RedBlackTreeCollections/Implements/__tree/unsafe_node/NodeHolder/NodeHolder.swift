

// C++と似た書き味にするためだけに用意したものであって、extractを実現するためのものではない
// ~Escapableにはなってないが、木の外に渡してはならない。
@usableFromInline
@frozen
package struct NodeHolder<Owner: DellocationInterface & ~Copyable>: ~Copyable, NodeHolderInterface & _UnsafeNodePtrType
where Owner._NodePtr == UnsafeMutablePointer<_UnsafeNode> {
  @usableFromInline
  let __owner: UnsafeMutablePointer<Owner>
  @usableFromInline
  let __node: UnsafeMutablePointer<_UnsafeNode>

  @inlinable
  init(_ __owner: borrowing UnsafeMutablePointer<Owner>, _ __node: UnsafeMutablePointer<_UnsafeNode>) {
    self.__owner = copy __owner
    self.__node = __node
  }

  @inlinable
  deinit {
    __owner.pointee.destroy(__node)
  }

  @inlinable
  package func get() -> UnsafeMutablePointer<_UnsafeNode> {
    __node
  }

  // C++のunique_ptrの模倣であり、Objc的なreleaseとは挙動が異なる
  @inlinable
  package consuming func release() -> UnsafeMutablePointer<_UnsafeNode> {
    let __p = __node
    discard self
    return __p
  }
}
