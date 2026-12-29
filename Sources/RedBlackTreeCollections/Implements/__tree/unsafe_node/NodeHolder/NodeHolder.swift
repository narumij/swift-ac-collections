
// C++と似た書き味にするためだけに用意したものであって、extractを実現するためのものではない
// ~Escapableにはなってないが、木の外に渡してはならない。
@usableFromInline
package protocol NodeHolderInterface: ~Copyable, _NodePtrType {
  func get() -> _NodePtr
  consuming func release() -> _NodePtr
}

@usableFromInline
package protocol TreeNodeHolderInterface: ~Copyable, _NodePtrType {
  associatedtype __node_holder: NodeHolderInterface & ~Copyable
  mutating func __node_holder_(_: _NodePtr) -> __node_holder
}

@usableFromInline
protocol AllocationNodeHolderInterface: ~Copyable, AllocationInterface & TreeNodeHolderInterface {
  // ノードを構築する
  @inlinable mutating func __construct_node(_ k: _PayloadValue) -> __node_holder
}

@usableFromInline
package protocol TreeNodeHolderProtocol_ptr: ~Copyable, TreeNodeHolderInterface & DellocationInterface & _UnsafeNodePtrType
where __node_holder == NodeHolder<Self> {
}

extension TreeNodeHolderProtocol_ptr where Self: ~Copyable {

  @inlinable
  package mutating func __node_holder_(_ __p: _NodePtr) -> __node_holder {
    return withUnsafeMutablePointer(to: &self) { __owner in
      NodeHolder<Self>(__owner, __p)
    }
  }
}

@usableFromInline
protocol TreeNodeHolderAllocationProtocol_ptr: ~Copyable, AllocationNodeHolderInterface { }

extension TreeNodeHolderAllocationProtocol_ptr where Self: ~Copyable {
  
  @inlinable
  mutating func __construct_node(_ k: _PayloadValue) -> __node_holder {
      __node_holder_(__construct_node(k))
  }
}

// C++と似た書き味にするためだけに用意したものであって、extractを実現するためのものではない
// ~Escapableにはなってないが、木の外に渡してはならない。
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
