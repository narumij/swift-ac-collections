import Dispatch

enum Exit: CaseIterable { case normal, early, failure, transfer }
enum Stop: Error { case now }

@inline(never)
func leave(_ pool: Pool, _ ptr: NodePtr, _ path: Exit) throws -> NodePtr? {
  let holder = makeScoped(pool, ptr)
  if path == .early { return nil }
  if path == .failure { throw Stop.now }
  if path == .transfer { return holder.release() }
  precondition(holder.node == ptr)
  return nil
}

func checkScoped() {
  let audit = Audit()
  let pool = Pool()
  for (i, path) in Exit.allCases.enumerated() {
    let ptr = pool.prepare(Payload(audit))
    precondition(ptr == pool.slot && ptr.pointee.generation == UInt(i))
    precondition(pool.header.pointee.count == 1 && pool.header.pointee.head == nil)
    do {
      let taken = try leave(pool, ptr, path)
      precondition(path != .failure)
      if path == .transfer {
        precondition(taken == ptr && audit.destroyed == i)
        precondition(ptr.pointee.payload != nil && ptr.pointee.generation == UInt(i))
        precondition(pool.header.pointee.count == 1 && pool.header.pointee.head == nil)
        receive(pool.header, taken!)
      } else {
        precondition(taken == nil)
      }
    } catch Stop.now {
      precondition(path == .failure)
    } catch { preconditionFailure() }
    precondition(audit.destroyed == i + 1 && ptr.pointee.payload == nil)
    precondition(pool.header.pointee.count == 0 && pool.header.pointee.head == ptr)
    precondition(ptr.pointee.generation == UInt(i + 1) && ptr.pointee.next == nil)
  }
}

func checkPinned(_ transfer: Bool) {
  let audit = Audit()
  var owner: Pool? = Pool()
  weak var weakPool: Pool?
  weakPool = owner
  precondition(isKnownUniquelyReferenced(&owner))
  let node = owner!.prepare(Payload(audit))
  let holder = makePinned(owner!, node)
  precondition(!isKnownUniquelyReferenced(&owner))
  owner = nil
  precondition(weakPool != nil && audit.destroyed == 0)
  if transfer {
    let taken = holder.release()
    precondition(weakPool != nil && audit.destroyed == 0)
    precondition(taken.node == node && taken.pool.header.pointee.count == 1)
    receive(consume taken)
  } else {
    _ = consume holder
  }
  precondition(weakPool == nil && audit.destroyed == 1)
}

typealias Operation = (Pool, NodePtr, Bool) -> Void
let operations: [(String, Operation)] = [
  ("direct", direct), ("scoped", scoped), ("pinned", pinned),
  ("directAcrossCall", directAcrossCall), ("scopedAcrossCall", scopedAcrossCall),
  ("pinnedAcrossCall", pinnedAcrossCall),
]

@MainActor func checkOperations() {
  let pool = Pool()
  let audit = Audit()
  var n = 0
  for (_, action) in operations {
    for transfer in [false, true] {
      let node = pool.prepare(Payload(audit))
      action(pool, node, transfer)
      n += 1
      precondition(pool.header.pointee.count == 0 && pool.header.pointee.head == node)
      precondition(node.pointee.next == nil && node.pointee.generation == UInt(n))
      precondition(audit.destroyed == n && node.pointee.payload == nil)
    }
  }
  eraseDirect(pool, pool.prepare(Payload(audit)))
  eraseScoped(pool, pool.prepare(Payload(audit)))
  for take in [extractDirect, extractScoped] {
    let node = take(pool, pool.prepare(Payload(audit)))
    precondition(node == pool.slot && node.pointee.payload != nil)
    receive(pool.header, node)
  }
  precondition(audit.destroyed == n + 4 && pool.slot.pointee.generation == UInt(n + 4))
}

@inline(never)
func sample(_ count: Int, _ mode: Int, _ action: Operation) -> UInt64 {
  let pool = Pool()
  let audit = Audit()
  let value = Payload(audit)
  // Keep one reference outside the timed loop. No allocation per iteration.
  return withExtendedLifetime((pool, value)) {
    let begin = DispatchTime.now().uptimeNanoseconds
    for i in 0..<count {
      action(pool, pool.prepare(value), mode == 1 || (mode == 2 && !i.isMultiple(of: 2)))
    }
    let elapsed = DispatchTime.now().uptimeNanoseconds - begin
    precondition(pool.header.pointee.head == pool.slot && pool.header.pointee.count == 0)
    precondition(pool.slot.pointee.generation == UInt(count) && pool.slot.pointee.payload == nil)
    return elapsed
  }
}

checkScoped()
checkPinned(false)
checkPinned(true)
checkOperations()

let args = CommandLine.arguments
if args.count == 3, let count = Int(args[1]), let rounds = Int(args[2]) {
  precondition(count > 0 && rounds > 0)
  let modes = ["destroy", "transfer", "alternate"]
  print("round,mode,operation,count,nanoseconds")
  for round in -1..<rounds {
    for m in modes.indices {
      let mode = (m + round + 1) % modes.count
      for j in operations.indices {
        // Rotate the first variant, reversing the order every full cycle.
        let index = (round + 1 + (round / operations.count % 2 == 0 ? j : operations.count - j)) % operations.count
        let (name, action) = operations[index]
        let elapsed = sample(count, mode, action)
        if round >= 0 {
          print("\(round),\(modes[mode]),\(name),\(count),\(elapsed)")
        }
      }
    }
  }
} else {
  print("PASS normal, early, throw, release, reuse, retained owner, uniqueness, operations")
  print("stride scoped=\(MemoryLayout<NodeHolder>.stride) pinned=\(MemoryLayout<PinnedHolder>.stride)")
}
