@usableFromInline
protocol AllocationNodeHolderInterface: ~Copyable, AllocationInterface & TreeNodeHolderInterface {
  // ノードを構築する
  @inlinable
  mutating func __construct_node(_ k: _PayloadValue) -> __node_holder
}

@usableFromInline
package protocol TreeNodeHolderProtocol_ptr: ~Copyable, TreeNodeHolderInterface & DellocationInterface
    & _UnsafeNodePtrType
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
protocol TreeNodeHolderAllocationProtocol_ptr: ~Copyable, AllocationNodeHolderInterface {}

extension TreeNodeHolderAllocationProtocol_ptr where Self: ~Copyable {

  @inlinable
  mutating func __construct_node(_ k: _PayloadValue) -> __node_holder {
    __node_holder_(__construct_node(k))
  }
}
