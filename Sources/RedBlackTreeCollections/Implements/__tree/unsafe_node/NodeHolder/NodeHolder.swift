@usableFromInline
protocol NodeHolderInterface: ~Copyable {
  consuming func release() -> UnsafeMutablePointer<_UnsafeNode>
}

@usableFromInline
protocol TreeNodeHolderInterface: ~Copyable, _NodePtrType {
  associatedtype _NodeHolder: NodeHolderInterface & ~Copyable
  mutating func nodeHolder(_: _NodePtr) -> _NodeHolder
}

@usableFromInline
protocol TreeNodeHolderProtocol_ptr: ~Copyable, TreeNodeHolderInterface & DellocationInterface & _UnsafeNodePtrType
where _NodeHolder == NodeHolder<Self> {
}

extension TreeNodeHolderProtocol_ptr where Self: ~Copyable {

  @usableFromInline
  mutating func nodeHolder(_ __p: _NodePtr) -> _NodeHolder {
    return withUnsafeMutablePointer(to: &self) { __owner in
      NodeHolder<Self>(__owner, __p)
    }
  }
}

@usableFromInline
@frozen
internal struct NodeHolder<Owner: DellocationInterface & ~Copyable>: ~Copyable, NodeHolderInterface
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
  func get() -> UnsafeMutablePointer<_UnsafeNode> {
    __node
  }

  @inlinable
  consuming func release() -> UnsafeMutablePointer<_UnsafeNode> {
    let __p = __node
    discard self
    return __p
  }
}
