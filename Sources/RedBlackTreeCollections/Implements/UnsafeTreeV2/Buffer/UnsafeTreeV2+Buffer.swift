//===----------------------------------------------------------------------===//
//
// This source file is part of the swift-ac-collections project.
//
// Copyright (c) 2024-2026 narumij.
// Licensed under the Apache License v2.0.
//
// SPDX-License-Identifier: Apache-2.0
//
// This implementation includes code derived from LLVM libc++'s red-black tree
// implementation, originally distributed under the Apache License v2.0 with
// LLVM Exceptions.
//
// Copyright © 2003-2026 The LLVM Project.
// Licensed under the Apache License v2.0 with LLVM Exceptions.
// The original license can be found at https://llvm.org/LICENSE.txt
//
// This Swift implementation includes modifications and adaptations made by
// narumij.
//
//===----------------------------------------------------------------------===//

#if USE_HEAD_BUCKET_PAIRING || !ENABLE_UNSAFE_LAZY_DETACH
  @usableFromInline package typealias UnsafeTreeV2BufferElement = UInt8
#else
  @usableFromInline package typealias UnsafeTreeV2BufferElement = Void
#endif

@usableFromInline
package final class UnsafeTreeV2Buffer:
  ManagedBuffer<UnsafeTreeV2BufferHeader, UnsafeTreeV2BufferElement>
{
  // MARK: - 解放処理
  deinit {

    withUnsafeMutablePointers { header, _ in

      #if false
      if !header.pointee.isLazyDetachUniquelyOwned() {
        header.pointee._lazyDetach?.isDetached = true
      }
      #endif

      header.pointee.___deallocFreshPool()

      #if !ENABLE_UNSAFE_LAZY_DETACH
      header.pointee.tieSlot?.deinitialize(count: 1)
      #endif
    }
  }
}

// MARK: - 生成

extension UnsafeTreeV2Buffer {

  //  @specialized(where _PayloadValue == Int) // 6.3以降になった際につける
  @nonobjc
  @inlinable
  internal static func create<_PayloadValue>(
    _ t: _PayloadValue.Type,
    minimumCapacity nodeCapacity: Int,
    nullptr: UnsafeMutablePointer<UnsafeNode>
  ) -> UnsafeTreeV2Buffer {
    return create(
      allocator: .init(valueType: _PayloadValue.self),
      minimumCapacity: nodeCapacity,
      nullptr: nullptr)
  }

  @nonobjc
  @inlinable
  internal static func create(
    allocator: _BucketAllocator,
    minimumCapacity nodeCapacity: Int,
    nullptr: UnsafeMutablePointer<UnsafeNode>
  ) -> UnsafeTreeV2Buffer {

    #if !DISABLE_OFFSET_OVERFLOW_GUARD
    allocator.pairLayout._preconditionOffsetDoesNotOverflow(forCount: nodeCapacity)
    #endif

    #if USE_HEAD_BUCKET_PAIRING
    let headBytes = allocator._pairedHeadAllocationSize(capacity: nodeCapacity)
    let headAlignment = allocator.pairLayout.alignment
    #else
    let headBytes = 0
    let headAlignment = 1
    #endif
    let storage = UnsafeTreeV2Buffer.create(
      minimumCapacity: headBytes + tieSlotBytes(headAlignment: headAlignment)
    ) { managedBuffer in
      #if !ENABLE_UNSAFE_LAZY_DETACH
      let slot = managedBuffer.withUnsafeMutablePointerToElements {
        initializeTieSlot(in: UnsafeMutableRawPointer($0))
      }
      var header: UnsafeTreeV2BufferHeader
      #else
      let header: UnsafeTreeV2BufferHeader
      #endif

      #if USE_HEAD_BUCKET_PAIRING
      #if !ENABLE_UNSAFE_LAZY_DETACH
      let headStorage = UnsafeMutableRawPointer(slot.advanced(by: 1))
      #else
      let headStorage = managedBuffer.withUnsafeMutablePointerToElements {
        UnsafeMutableRawPointer($0)
      }
      #endif
      header = .init(
        allocator: allocator, nullptr: nullptr, capacity: nodeCapacity,
        headStorage: headStorage)
      #else
      header = .init(allocator: allocator, nullptr: nullptr, capacity: nodeCapacity)
      #endif

      #if !ENABLE_UNSAFE_LAZY_DETACH
      header.tieSlot = slot
      #endif
      return header
    }
    assert(nodeCapacity <= storage.header.freshPoolCapacity, "必要最低容量を満たしていること")
    return unsafeDowncast(storage, to: UnsafeTreeV2Buffer.self)
  }
}

extension UnsafeTreeV2Buffer {

  @inlinable
  static func tieSlotBytes(headAlignment: Int = 1) -> Int {
    #if !ENABLE_UNSAFE_LAZY_DETACH
    _TieSlot.extraBytes(headAlignment: headAlignment)
    #else
    0
    #endif
  }

  #if !ENABLE_UNSAFE_LAZY_DETACH
  @inlinable
  static func initializeTieSlot(in storage: UnsafeMutableRawPointer) -> UnsafeMutablePointer<_TieSlot> {
    let slot = storage.alignedUp(toMultipleOf: MemoryLayout<_TieSlot>.alignment)
      .bindMemory(to: _TieSlot.self, capacity: 1)
    slot.initialize(to: _TieSlot())
    return slot
  }
  #endif

  @nonobjc
  @inlinable
  internal static func empty() -> UnsafeTreeV2Buffer {
    let storage = UnsafeTreeV2Buffer.create(minimumCapacity: tieSlotBytes()) { managedBuffer in
      var header = UnsafeTreeV2BufferHeader(allocator: .create(), nullptr: .nullptr, capacity: 0)
      #if !ENABLE_UNSAFE_LAZY_DETACH
      header.tieSlot = managedBuffer.withUnsafeMutablePointerToElements {
        initializeTieSlot(in: UnsafeMutableRawPointer($0))
      }
      #endif
      header._lazyDetach = _emptyLazyDetach

      return header
    }
    assert(storage.header.freshPoolCapacity == 0)
    return unsafeDowncast(storage, to: UnsafeTreeV2Buffer.self)
  }
}

extension UnsafeTreeV2Buffer: CustomStringConvertible {
  public var description: String {
    unsafe withUnsafeMutablePointerToHeader {
      "UnsafeTreeV2Buffer \(unsafe $0.pointee)"
    }
  }
}

/// The type-punned empty singleton storage instance.
@exclusivity(unchecked)
@usableFromInline
nonisolated(unsafe) package let _emptyTreeStorage = UnsafeTreeV2Buffer.empty()
