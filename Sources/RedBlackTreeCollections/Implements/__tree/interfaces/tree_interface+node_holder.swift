@usableFromInline
package protocol TreeNodeHolderInterface: ~Copyable, _NodePtrType {
  associatedtype __node_holder: NodeHolderInterface & ~Copyable
  mutating func __node_holder_(_: _NodePtr) -> __node_holder
}
