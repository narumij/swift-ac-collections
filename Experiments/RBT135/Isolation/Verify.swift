// From the repository root, compile without the buffer or collection implementations.
// mkdir -p .build/rbt135
// swiftc -O -swift-version 6 -enable-experimental-feature Lifetimes -parse-as-library \
//   -package-name TreeOnly -module-name TreeOnly \
//   $(find Sources/RedBlackTreeCollections/Implements/__tree -name '*.swift') \
//   Sources/RedBlackTreeCollections/Implements/Misc/Message.swift \
//   Experiments/RBT135/Isolation/Verify.swift -o .build/rbt135/check-tree-only
//
// Adding -D ESCAPE_HOLDER or -D RELEASE_TWICE must fail at compile time.

private struct Owner: ~Copyable, DellocationInterface {
  typealias _NodePtr = UnsafeMutablePointer<Int>
  typealias _NodeRef = UnsafeMutablePointer<_NodePtr>
  var calls = 0

  mutating func destroy(_ node: _NodePtr) {
    precondition(node.pointee == 135)
    calls += 1
    node.deinitialize(count: 1)
    node.deallocate()
  }
}

@main
private enum Verify {
  static func main() {
    var owner = Owner()
    for transfer in [false, true] {
      let node = Owner._NodePtr.allocate(capacity: 1)
      node.initialize(to: 135)
      let taken: Owner._NodePtr? = withUnsafeMutablePointer(to: &owner) { ptr in
        let holder = NodeHolder(ptr, node)
        #if RELEASE_TWICE
          _ = holder.release()
        #endif
        if transfer { return holder.release() }
        return nil
      }
      precondition(owner.calls == 1)
      if transfer {
        precondition(taken == node)
        owner.destroy(node)
      } else {
        precondition(taken == nil)
      }
    }
    precondition(owner.calls == 2)
    print("PASS NodeHolder<Owner, Int> without a tree buffer")
  }
}

#if ESCAPE_HOLDER
  private func escape<T: RemoveProtocol_ptr & DellocationInterface & ~Copyable>(
    _ tree: inout T, _ node: T._NodePtr
  ) {
    let escaped: NodeHolder<T, _UnsafeNode> = tree.__with_removed_node(node) {
      (holder: consuming NodeHolder<T, _UnsafeNode>) in consume holder
    }
    _ = escaped.release()
  }
#endif
