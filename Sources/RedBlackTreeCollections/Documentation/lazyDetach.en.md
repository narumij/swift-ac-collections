# How lazyDetach publishes its reference

English | [日本語](lazyDetach.md)

On the normal path, `lazyDetach` publishes a reference that can be read without locking, using just one release fence. This is the same kind of publication scheme used by RCU in the Linux kernel. It works under the hardware ordering rules and the generated arm64 and x86-64 code we inspected. Its correctness, however, cannot be derived from Swift's language guarantees. This document explains why the fence is needed, what the scheme relies on, and what could break it.

## 1. Code

```swift
extension UnsafeMutablePointer where Pointee == UnsafeTreeV2BufferHeader {

  @inlinable
  var lazyDetach: _LazyTie {
    if pointee._lazyDetach == nil {      // Ordinary load without locking
      _createLazyDetachLocked()
    }
    return pointee._lazyDetach!
  }

  @usableFromInline
  @inline(never)
  func _createLazyDetachLocked() {
    _lazyDetachLock.withLock { _ in
      if pointee._lazyDetach == nil {    // Check again under the lock
        let t = _LazyTie.create()
        atomicMemoryFence(ordering: .releasing)
        pointee._lazyDetach = t          // Publish with an ordinary store
      }
    }
  }
}
```

Index creation (`UnsafeTreeV2.index`, `index_or_nil`, `RedBlackTreeSet.___index`, and others) calls this `lazyDetach` through a pointer to the header obtained from `_buffer.withUnsafeMutablePointerToHeader`.

The lock serves only to ensure that creation happens once. Readers of an already published reference do not acquire it. Read performance is why this scheme was chosen: a version that also used acquire on the reading side (c3b9c0684) reduced `find` performance to 0.36–0.43 times the original in CI and was reverted (63a287938).

### Why access goes through a pointer

Previously, reads went through the header's `mutating get` and `withMutableHeader`. This meant that multiple threads simultaneously held `inout` accesses to the entire shared header for the duration of Index creation. That violates Swift's exclusive access rules, and TSan reports it as a “Swift access race.” It also allows the compiler to optimize on the assumption that nobody else touches the entire header during that access.

The exclusive access rules apply to accesses through unsafe pointers as well; only the dynamic checks are absent ([SE-0176](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0176-enforce-exclusive-access-to-memory.md)). Therefore, switching to pointer access does not remove the race between non-atomic reads and writes of `_lazyDetach` itself. What changed is that **the scope of the conflicting accesses narrowed from a long access to the entire header to reads and writes of a single-word reference**.

In a test where eight threads created Index values simultaneously from a shared Set, the access race on the entire header reported on the old path disappeared, leaving only the data race between the publication store and load. This observation is consistent with the distinction above.

Comparing `startIndex`, `index(after:)`, and `lowerBound` for `RedBlackTreeSet<Int>` on arm64 with `-O -wmo`, the common path that reads an already published reference had the same instructions as before the switch to pointer access. Only the first-creation branch changed: a different register passed the header, and one fewer pair of registers was saved. The old header getter and its `mutating` `index` method were removed.

## 2. Removing the fence causes real crashes

The fence makes object initialization visible to other threads before publication of the reference.

We compared extracted code containing no tree, changing only whether the fence was present (arm64, `-O`, without TSan). Six persistent workers simultaneously attempted the first access to new storage in each round.

| Version | Runs | Abnormal terminations |
| --- | --- | --- |
| Without fence | 300,000 rounds × 40 runs | 12 (11 SIGSEGV, 1 SIGTRAP) |
| With fence | 300,000 rounds × 40 runs | 0 |

The only instruction difference between the two binaries was one `dmb ish`. In both, the compiler emitted initialization before publication. Thus, this one instruction distinguished the version that crashed from the version that did not.

We consider the most natural explanation to be that the CPU reordered the visibility of the stores, allowing another thread to access the object, including its reference count, before initialization became visible. However, we did not actually observe an uninitialized value or inspect the state at the crash. Whether the crash fixed in 34e442add (TEST-012 A1) had the same mechanism is likewise an inference.

Zero crashes with the fence is a finite observation, not a proof of safety.

## 3. What the scheme relies on

| | Writer | Reader |
| --- | --- | --- |
| RCU name | `rcu_assign_pointer` | `rcu_dereference` |
| Operation | Write barrier → pointer store | Pointer load → read through it |
| arm64 instructions | `strb` (initialization) → `dmb ish` → `str` | `ldr x8` → `ldrb [x8, #16]` |
| x86-64 instructions | No additional instructions (compiler barrier only) | No additional instructions |

The reader does not need acquire because it uses the loaded reference as the address for the next load: an address dependency. arm64 specifies that it preserves the ordering of address-dependent loads. x86-64 already preserves load-to-load ordering. [N2153 §5.2](https://www.open-std.org/jtc1/sc22/wg21/docs/papers/2007/n2153.pdf#page=7) describes this idea using RCU as an example.

The scheme also relies on two other properties.

- **The reference is one aligned word, read or written with a single instruction.** A reader cannot see only half of it.
- **While shared, the value changes from `nil` to non-`nil` exactly once and never changes back.** In addition, a reader that sees `nil` always goes through the lock and then reads again. The getter may read the reference twice, but a non-`nil` value is the only published reference, and a reader that sees `nil` obtains the published reference through the lock. These two conditions together produce the correct result. Replacement (`deinitialize()`) occurs only in a uniquely owned buffer. When shared, `removeAll(keepingCapacity:)` switches to a new buffer.

## 4. Relationship to the language specification

The correctness of this scheme cannot be derived from Swift's language guarantees. As described in section 1, pointer access narrowed the scope of the race from the entire header to a single-word reference, but two issues remain.

- **Racing ordinary accesses:** An ordinary load outside the lock races with an ordinary store inside it. [SE-0282](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0282-atomics.md#proposed-solution) generally treats races involving non-atomic accesses as undefined or illegal. Adding `atomicMemoryFence` does not turn the access itself into an atomic operation.
- **Dependency ordering on the reader:** Swift's `atomicMemoryFence` corresponds to C++'s `std::atomic_thread_fence` ([SE-0410](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0410-atomics.md)), and its specified ordering guarantees are expressed in terms of atomic operations. SE-0410 deferred `consume`, which would express the reader's address dependency, as a future consideration rather than adopting it. LLVM IR has no consume ordering either. C++'s `consume` has also been promoted to acquire in implementations because compilers could not precisely track the extent of dependencies.

Thus, the basis for the scheme working today is the inspected generated code and the hardware ordering rules, rather than a language guarantee. The implementation provides the following support.

- Writer: `atomicMemoryFence(ordering: .releasing)` is implemented by `Builtin.fence_release()`, which becomes LLVM's `fence release`. During the SE-0410 review, the implementer explained that reordering reads and writes across the fence is prevented at the compiler level as well.
- Reader: Hardware preserves dependency ordering, and this is widely used, as in Linux RCU, with practical reliance on compilers not breaking those dependencies. With pointer access, only reads and writes of a single-word reference race, making the scheme closer to RCU written with plain C pointers (without `READ_ONCE`).

TSan does not treat this publication scheme as synchronization. SE-0410 also notes that TSan does not support fences and may report false positives for data protected by them. Whether to classify the TSan warnings from the normal lazyDetach path as such false positives is a separate judgment, however; the evidence in this document alone does not settle it. As described above, this location contains a race under the language rules.

## 5. What could break it

### Compiler or CPU changes (considered unlikely)

1. The compiler moves the publication store before the fence. This would contradict the implementer's explanation and break a broad range of existing code that uses fences.
2. The compiler splits the 64-bit pointer store.
3. The compiler breaks the dependency on the loaded reference, for example by predicting its value and replacing it with the same value obtained through another path. The compiler has no way to know the address of a newly created object in advance.
4. The code runs on a CPU that does not preserve dependent-load ordering. Historically, Alpha is the only such architecture, and Swift does not target it.

Transformations such as reading twice or combining reads into one do not break the scheme as long as the two assumptions in section 3 hold: the value changes only once, and a reader that sees `nil` reads again through the lock. Those assumptions do not rule out a transformation that keeps using the `nil` from before initial publication without going through the lock. The current `lazyDetach` calls an `@inline(never)` locking function when it reads `nil`, then reads again.

For the runtime, we distinguish semantics from machine-code properties.

- **Semantics:** `swift_allocObject` initializes the object header, including type information and the reference count. This completes before it returns and is unlikely to change as a runtime contract. Stored properties such as `isDetached` are written by the caller after it returns (`strb wzr, [x0, #16]` on arm64). Both happen before the fence.
- **Machine-code properties:** `swift_retain` reads and writes the reference count only through addresses based on the reference passed to it, preserving the address dependency. This property was confirmed in `libswiftCore.dylib` on macOS 27.2.1; it is not an ABI guarantee. Paths involving hooks or overflow were not inspected.

Where the code is compiled, and by which compiler, matters. The reader's `lazyDetach` is `@inlinable` and may be expanded into a client's module. `_createLazyDetachLocked`, which contains the fence, is `@usableFromInline` and `@inline(never)` and is compiled in the library's module. In either case, when used as a SwiftPM source dependency, the entire library is compiled with the client's toolchain. That may not be a compiler covered by our CI.

### Conditions to preserve when changing the code

As the controlled experiment in section 2 shows, breaking publication ordering causes real crashes. Changes in this area must preserve the following structure.

- Complete all initialization of `_LazyTie` before the fence. When adding fields, do not initialize them after `_lazyDetach = t`.
- Keep the fence between initialization and publication.
- While shared, `_lazyDetach` must change from `nil` to non-`nil` only once. Any new path that replaces it must be limited to uniquely owned buffers.
- Create Index values through a pointer to the header. Going through `withMutableHeader` or a `mutating` header method would broaden the scope of conflicting accesses back to the entire header.

## 6. Assessing the likelihood of breakage

In its current form, we consider it quite unlikely that compiler or runtime changes will break the scheme. This is an assessment, not a proof.

**The CPU enforces the ordering.** The Linux Kernel Memory Model (LKMM) is a set of rules for writing kernel code; it provides no guarantees to userspace programs. The CPU is what actually enforces ordering, and Linux defines its coding rules on that basis. The same applies to macOS and iOS: Arm's address-dependent load ordering rules apply directly to Apple Silicon, and x86-64's rules apply to Intel Macs. The OS is not involved in this ordering. The controlled experiment in section 2 was also performed on Apple Silicon running macOS.

**Breaking the writer would require a change in fence handling.** Not moving ordinary stores across a fence is behavior described by the SE-0410 implementer during review. Changing it would break a broad range of existing code that combines fences with ordinary accesses.

**On the reader, transformations that lose dependencies are the concern.** Linux's [`rcu_dereference` documentation](https://www.kernel.org/doc/html/latest/RCU/rcu_dereference.html) explicitly states that current compilers do not account for address or data dependencies and describes ways to avoid transformations that lose them, such as value prediction and reloading. Linux prevents these with the `volatile` cast in `rcu_dereference()`. Swift has no `volatile`, so that protection is unavailable here. There is, however, a reason why replacement with a known value is unlikely in `lazyDetach`: the reference points to an object just created by another thread, whose address the compiler cannot know in advance. Reloading preserves correctness within the assumptions of section 3: the value changes only once, and a reader that sees `nil` reads again through the lock. This does not rule out every transformation that could lose a dependency. The same documentation says that comparisons against `NULL` are safe, as are comparisons between pointers that are not dereferenced afterward. `lazyDetach` compares only against `nil`, and Index validation (`UnsafeTreeV2.approves`) uses an identity comparison without dereferencing.

**The LLVM layer faces external pressure.** Swift's machine code is ultimately generated by LLVM. The Linux kernel officially supports builds with Clang (LLVM), so an LLVM optimization that broke dependency ordering would cause problems for the kernel. However, the kernel uses loads protected by `volatile`; its conditions are not identical to our plain loads.

**That pressure does not reach Swift's own layers.** Swift's frontend and its optimizations are outside the influence of the kernel's requirements. The generated-code checks in section 7 detect changes at this layer for the paths they cover. Routing Index creation through a pointer narrows the access assumptions this layer gives the compiler, from the entire header to a momentary access to a single-word reference.

**Summary: undefined at the language level, but supported on several fronts.** This publication scheme contains a race under Swift's rules; the language does not guarantee that it works. Even so, it has multiple layers of support.

- Ordering is enforced by the CPU and specified by the Arm and x86-64 architectural rules. It does not depend on the OS or language.
- Swift's implementer has explained that the writer's fence prevents reordering at the compiler level as well.
- The LLVM layer is shared with the Linux kernel, so changes that break dependency ordering face scrutiny beyond this library.
- The part outside the language guarantees is confined to a load and a store of a single-word reference.
- The generated-code checks in section 7 detect changes in Swift's own layers on arm64 for the reader and publication functions they inspect. They do not cover every path expanded into client code or ARC internals.
- If the normal path causes problems, `ENABLE_EXPERIMENTAL_TSAN_SAFE` provides an experimental path that uses Atomic.

There is little room for things to go wrong, and we have both a means of noticing when they do and a fallback path.

## 7. Monitoring

`LazyDetachPublicationCodegenTests` and `Tests/LazyDetachPublicationChecks` check publication ordering and the reader's address dependency in generated code. `EtcTests.test_concurrentFirstIndexReadsObserveSameInitializedReference` tests acquisition of the first Index in parallel at runtime. The scope and limits of detection are documented in each test's source.

If the normal path causes problems, enable `ENABLE_EXPERIMENTAL_TSAN_SAFE` to switch to the experimental path that obtains the reference using Atomic.
