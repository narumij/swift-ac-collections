// RBT-135. One detached slot, no tree or package dependency.
public typealias NodePtr = UnsafeMutablePointer<Node>
typealias HeaderPtr = UnsafeMutablePointer<Header>

final class Audit {
  var destroyed = 0
}

final class Payload {
  let audit: Audit
  init(_ audit: Audit) { self.audit = audit }
  deinit { audit.destroyed += 1 }
}

public struct Node {
  var payload: Payload?
  var generation: UInt = 0
  var next: NodePtr?
}

struct Header {
  var count = 0
  var head: NodePtr?
}

func recycle(_ header: HeaderPtr, _ node: NodePtr) {
  assert(header.pointee.count == 1 && node.pointee.payload != nil)
  node.pointee.payload = nil
  header.pointee.count &-= 1
  node.pointee.generation &+= 1
  node.pointee.next = header.pointee.head
  header.pointee.head = node
}

public final class Pool {
  let header = HeaderPtr.allocate(capacity: 1)
  let slot = NodePtr.allocate(capacity: 1)

  public init() {
    slot.initialize(to: Node())
    header.initialize(to: Header(head: slot))
  }

  func prepare(_ value: Payload) -> NodePtr {
    let node = header.pointee.head!
    header.pointee.head = node.pointee.next
    header.pointee.count &+= 1
    node.pointee.payload = value
    return node
  }

  deinit {
    precondition(header.pointee.count == 0 && header.pointee.head == slot)
    precondition(slot.pointee.payload == nil && slot.pointee.next == nil)
    slot.deinitialize(count: 1)
    slot.deallocate()
    header.deinitialize(count: 1)
    header.deallocate()
  }
}

// Both pointers must remain valid until recycling, including after release().
struct NodeHolder: ~Copyable {
  let header: HeaderPtr
  let node: NodePtr

  deinit { recycle(header, node) }

  consuming func release() -> NodePtr {
    let result = node
    discard self
    return result
  }
}

// A receiver outside the original scope must keep the pool alive as well.
struct Receiver: ~Copyable {
  let pool: Pool
  let node: NodePtr
  deinit { recycle(pool.header, node) }
}

public struct PinnedHolder: ~Copyable {
  let pool: Pool
  var node: NodePtr?

  deinit {
    if let node { recycle(pool.header, node) }
  }

  #if INVALID_DISCARD
  consuming func invalidDiscard() {
    discard self
  }
  #endif

  consuming func release() -> Receiver {
    let result = Receiver(pool: pool, node: node!)
    node = nil
    return result
  }
}

// Compare a non-inlined return of two pointers, with and without deinit.
@inline(never)
func rawPair(_ pool: Pool, _ node: NodePtr) -> (HeaderPtr, NodePtr) {
  (pool.header, node)
}

@inline(never)
func makeScoped(_ pool: Pool, _ node: NodePtr) -> NodeHolder {
  NodeHolder(header: pool.header, node: node)
}

@inline(never)
public func directAcrossCall(_ pool: Pool, _ node: NodePtr, _ transfer: Bool) {
  let (header, ptr) = rawPair(pool, node)
  if transfer { receive(header, ptr) }
  else { recycle(header, ptr) }
}

@inline(never)
public func scopedAcrossCall(_ pool: Pool, _ node: NodePtr, _ transfer: Bool) {
  let holder = makeScoped(pool, node)
  let header = holder.header
  if transfer { receive(header, holder.release()) }
}

// Identical signatures for inspecting the two fixed paths.
@inline(never)
public func eraseDirect(_ pool: Pool, _ node: NodePtr) {
  recycle(pool.header, node)
}

@inline(never)
public func eraseScoped(_ pool: Pool, _ node: NodePtr) {
  _ = NodeHolder(header: pool.header, node: node)
}

@inline(never)
public func extractDirect(_ pool: Pool, _ node: NodePtr) -> NodePtr {
  node
}

@inline(never)
public func extractScoped(_ pool: Pool, _ node: NodePtr) -> NodePtr {
  NodeHolder(header: pool.header, node: node).release()
}

// Dynamic choice. The receiver recycles immediately on transfer.
@inline(never)
func receive(_ header: HeaderPtr, _ node: NodePtr) {
  recycle(header, node)
}

@inline(never)
public func direct(_ pool: Pool, _ node: NodePtr, _ transfer: Bool) {
  if transfer { receive(pool.header, node) }
  else { recycle(pool.header, node) }
}

@inline(never)
public func scoped(_ pool: Pool, _ node: NodePtr, _ transfer: Bool) {
  let holder = NodeHolder(header: pool.header, node: node)
  if transfer { receive(pool.header, holder.release()) }
}

@inline(never)
func receive(_ taken: consuming Receiver) {
  // Destruction belongs to the receiver.
  _ = consume taken
}

@inline(never)
public func pinned(_ pool: Pool, _ node: NodePtr, _ transfer: Bool) {
  let holder = PinnedHolder(pool: pool, node: node)
  if transfer { receive(holder.release()) }
}

@inline(never)
public func makePinned(_ pool: Pool, _ node: NodePtr) -> PinnedHolder {
  PinnedHolder(pool: pool, node: node)
}

@inline(never)
public func pinnedAcrossCall(_ pool: Pool, _ node: NodePtr, _ transfer: Bool) {
  let holder = makePinned(pool, node)
  if transfer { receive(holder.release()) }
}

#if INVALID_USE
func invalidUse(_ pool: Pool, _ node: NodePtr) {
  let holder = NodeHolder(header: pool.header, node: node)
  _ = holder.release()
  _ = holder.release()
}
#endif
