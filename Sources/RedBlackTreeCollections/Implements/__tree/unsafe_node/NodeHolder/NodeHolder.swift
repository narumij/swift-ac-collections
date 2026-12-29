@usableFromInline
package protocol NodeHolderInterface: ~Copyable, _NodePtrType {
  func get() -> _NodePtr
  consuming func release() -> _NodePtr
}

@usableFromInline
package protocol TreeNodeHolderInterface: ~Copyable, _NodePtrType {
  associatedtype _NodeHolder: NodeHolderInterface & ~Copyable
  mutating func nodeHolder(_: _NodePtr) -> _NodeHolder
}

@usableFromInline
package protocol TreeNodeHolderProtocol_ptr: ~Copyable, TreeNodeHolderInterface & DellocationInterface & _UnsafeNodePtrType
where _NodeHolder == NodeHolder<Self> {
}

extension TreeNodeHolderProtocol_ptr where Self: ~Copyable {

  @usableFromInline
  package mutating func nodeHolder(_ __p: _NodePtr) -> _NodeHolder {
    return withUnsafeMutablePointer(to: &self) { __owner in
      NodeHolder<Self>(__owner, __p)
    }
  }
}

@usableFromInline
@frozen
package struct NodeHolder<Owner: DellocationInterface & ~Copyable>: ~Copyable, NodeHolderInterface & _UnsafeNodePtrType
where Owner._NodePtr == UnsafeMutablePointer<_UnsafeNode> {
  @usableFromInline let __owner: UnsafeMutablePointer<Owner>
  @usableFromInline let __node: UnsafeMutablePointer<_UnsafeNode>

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

  @inlinable
  package consuming func release() -> UnsafeMutablePointer<_UnsafeNode> {
    let __p = __node
    discard self
    return __p
  }
}
