//
//  BucketAllocatorTests.swift
//  swift-ac-collections
//
//  Created by narumij on 2026/01/21.
//

import XCTest

#if DEBUG
  @testable import RedBlackTreeCollections

  final class BucketAllocatorTests: RedBlackTreeTestCase {

    private let guardByteCount = 64
    private let guardByte: UInt8 = 0xA5

    override func setUpWithError() throws {
      // Put setup code here. This method is called before the invocation of each test method in the class.
    }

    override func tearDownWithError() throws {
      // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    /// 先頭バケツ(headバケツ)の確保サイズで、各種payload型(整数・SIMD・
    /// `_RedBlackTreePair`の組み合わせ)に対し、ヘッダ/begin_ptr/end_node/先頭ノード/
    /// 先頭payloadの全てが正しくアライメントされ、書き込んだバイトパターンが
    /// 重複・越境なく一致すること。
    func testHeadAllocationSize() throws {
      for n in [0] + (0..<12).map({ 1 << $0 }) {
        try checkHeadAllocationSize(Int8.self, capacity: n)
        try checkHeadAllocationSize(Int16.self, capacity: n)
        try checkHeadAllocationSize(Int32.self, capacity: n)
        try checkHeadAllocationSize(Int64.self, capacity: n)
        try checkHeadAllocationSize(Int128.self, capacity: n)
        try checkHeadAllocationSize(Int.self, capacity: n)
        try checkHeadAllocationSize(SIMD2<Int>.self, capacity: n)
        try checkHeadAllocationSize(SIMD3<Int>.self, capacity: n)
        try checkHeadAllocationSize(SIMD4<Int>.self, capacity: n)
        try checkHeadAllocationSize(SIMD8<Int>.self, capacity: n)
        try checkHeadAllocationSize(SIMD16<Int>.self, capacity: n)
        try checkHeadAllocationSize(SIMD32<Int>.self, capacity: n)
        try checkHeadAllocationSize(_RedBlackTreePair<Int32, Int32>.self, capacity: n)
        try checkHeadAllocationSize(_RedBlackTreePair<Int32, Int>.self, capacity: n)
        try checkHeadAllocationSize(_RedBlackTreePair<Int, Int32>.self, capacity: n)
        try checkHeadAllocationSize(_RedBlackTreePair<Int, Int>.self, capacity: n)
        try checkHeadAllocationSize(_RedBlackTreePair<Int32, SIMD4<Float>>.self, capacity: n)
        try checkHeadAllocationSize(_RedBlackTreePair<SIMD4<Float>, Int32>.self, capacity: n)
        try checkHeadAllocationSize(_RedBlackTreePair<Int, SIMD4<Int>>.self, capacity: n)
        try checkHeadAllocationSize(_RedBlackTreePair<SIMD4<Int>, Int>.self, capacity: n)
      }
    }

    func checkHeadAllocationSize<_PayloadValue>(_ t: _PayloadValue.Type, capacity: Int) throws {
      let allocator = _BucketAllocator(valueType: _PayloadValue.self) { _,_  in }
      let (byteSize, alignment) = (
        allocator._headAllocationSize(capacity: capacity), allocator.pairLayout.alignment
      )
      let storage = UnsafeMutableRawPointer.allocate(
        byteCount: byteSize + guardByteCount,
        alignment: alignment)
      //      let bytes = storage.bindMemory(to: UInt8.self, capacity: byteSize)
      storage.initializeMemory(as: UInt8.self, repeating: 0xE8, count: byteSize)
      storage.advanced(by: byteSize)
        .initializeMemory(as: UInt8.self, repeating: guardByte, count: guardByteCount)
      let header = storage.assumingMemoryBound(to: _Bucket.self)
      let start = header.start(
        storage: header.primaryStorage(), payloadOrPairAlignment: MemoryLayout<_PayloadValue>.alignment)
      XCTAssertNotEqual(start, storage)
      XCTAssertEqual(
        Int(bitPattern: header) % MemoryLayout<_Bucket>.alignment, 0,
        "\(_PayloadValue.self): primary bucket header is misaligned")
      XCTAssertEqual(
        Int(bitPattern: header.begin_ptr)
          % MemoryLayout<UnsafeMutablePointer<_UnsafeNode>>.alignment,
        0,
        "\(_PayloadValue.self): begin pointer is misaligned")
      XCTAssertEqual(
        Int(bitPattern: header.end_ptr) % MemoryLayout<_UnsafeNode>.alignment, 0,
        "\(_PayloadValue.self): end node is misaligned")
      if capacity != 0 {
        XCTAssertEqual(
          Int(bitPattern: start) % MemoryLayout<_UnsafeNode>.alignment, 0,
          "\(_PayloadValue.self): first node is misaligned")
        XCTAssertEqual(
          Int(bitPattern: start.__value_(as: _PayloadValue.self))
            % MemoryLayout<_PayloadValue>.alignment,
          0,
          "\(_PayloadValue.self): first payload is misaligned")
      }
      for i in 0..<MemoryLayout<_Bucket>.stride {
        UnsafeMutableRawPointer(header)
          .assumingMemoryBound(to: UInt8.self)
          .advanced(by: i)
          .pointee = 1
      }
      for i in 0..<MemoryLayout<UnsafeMutablePointer<_UnsafeNode>>.stride {
        UnsafeMutableRawPointer(header.begin_ptr)
          .assumingMemoryBound(to: UInt8.self)
          .advanced(by: i)
          .pointee = 4
      }
      for i in 0..<MemoryLayout<_UnsafeNode>.stride {
        UnsafeMutableRawPointer(header.end_ptr)
          .assumingMemoryBound(to: UInt8.self)
          .advanced(by: i)
          .pointee = 2
      }
      let accessor = _BucketAccessor(header: header, startNode: start, pairStride: allocator.pairLayout.stride)
      for i in 0..<capacity {
        XCTAssertNotEqual(UnsafeMutableRawPointer(accessor[0]), storage)
        for j in 0..<MemoryLayout<_UnsafeNode>.stride {
          UnsafeMutableRawPointer(accessor[i])
            .assumingMemoryBound(to: UInt8.self)
            .advanced(by: j)
            .pointee = 2
        }
        for k in 0..<MemoryLayout<_PayloadValue>.stride {
          UnsafeMutableRawPointer(accessor[i].__value_(as: _PayloadValue.self))
            .assumingMemoryBound(to: UInt8.self)
            .advanced(by: k)
            .pointee = 3
        }
      }
      var counts: [UInt8: Int] = [:]
      for i in 0..<byteSize {
        let byte = storage.assumingMemoryBound(to: UInt8.self).advanced(by: i).pointee
        counts[byte, default: 0] += 1
      }
      // 数が合わない場合、メモリ範囲が重なっている可能性がある
      XCTAssertEqual(counts[1], MemoryLayout<_Bucket>.stride)
      XCTAssertEqual(counts[4], MemoryLayout<UnsafeMutablePointer<_UnsafeNode>>.stride)
      XCTAssertEqual(counts[2], MemoryLayout<_UnsafeNode>.stride * (capacity + 1))
      XCTAssertEqual(counts[3] ?? 0, MemoryLayout<_PayloadValue>.stride * capacity)
      // 最後のpayloadの末尾が確保範囲を越えないこと
      if capacity != 0 {
        XCTAssertLessThanOrEqual(storage.distance(to: start), byteSize, "\(_PayloadValue.self)")
        let lastPayloadEnd = UnsafeMutableRawPointer(
          accessor[capacity - 1].__value_(as: _PayloadValue.self)
        ).advanced(by: MemoryLayout<_PayloadValue>.stride)
        XCTAssertLessThanOrEqual(
          storage.distance(to: lastPayloadEnd), byteSize, "\(_PayloadValue.self)")
      } else {
        // capacityが0の場合、確保サイズにアライメント調整分が含まれないため、startは範囲外を示す
        // capacity == 0の場合、ヘッダとbegin ptrとend nodeピッタリのサイズとなる
        XCTAssertLessThanOrEqual(
          byteSize,
          MemoryLayout<_Bucket>.stride
            + MemoryLayout<UnsafeMutablePointer<_UnsafeNode>>.stride
            + MemoryLayout<_UnsafeNode>.stride,
          "\(_PayloadValue.self)")
      }

      assertTrailingGuardIsIntact(storage: storage, allocationSize: byteSize)

      storage.deallocate()
    }

    /// 追加バケツ(otherバケツ)の確保サイズでも、headバケツと同様にアライメントと
    /// バイトパターンの整合性を確認すること。
    func testOtherAllocationSize() throws {
      for n in (0..<12).map({ 1 << $0 }) {
        try checkOtherAllocationSize(Int8.self, capacity: n)
        try checkOtherAllocationSize(Int16.self, capacity: n)
        try checkOtherAllocationSize(Int32.self, capacity: n)
        try checkOtherAllocationSize(Int64.self, capacity: n)
        try checkOtherAllocationSize(Int128.self, capacity: n)
        try checkOtherAllocationSize(Int.self, capacity: n)
        try checkOtherAllocationSize(SIMD2<Int>.self, capacity: n)
        try checkOtherAllocationSize(SIMD3<Int>.self, capacity: n)
        try checkOtherAllocationSize(SIMD4<Int>.self, capacity: n)
        try checkOtherAllocationSize(SIMD8<Int>.self, capacity: n)
        try checkOtherAllocationSize(SIMD16<Int>.self, capacity: n)
        try checkOtherAllocationSize(SIMD32<Int>.self, capacity: n)
        try checkOtherAllocationSize(_RedBlackTreePair<Int32, Int32>.self, capacity: n)
        try checkOtherAllocationSize(_RedBlackTreePair<Int32, Int>.self, capacity: n)
        try checkOtherAllocationSize(_RedBlackTreePair<Int, Int32>.self, capacity: n)
        try checkOtherAllocationSize(_RedBlackTreePair<Int, Int>.self, capacity: n)
        try checkOtherAllocationSize(_RedBlackTreePair<Int32, SIMD4<Float>>.self, capacity: n)
        try checkOtherAllocationSize(_RedBlackTreePair<SIMD4<Float>, Int32>.self, capacity: n)
        try checkOtherAllocationSize(_RedBlackTreePair<Int, SIMD4<Int>>.self, capacity: n)
        try checkOtherAllocationSize(_RedBlackTreePair<SIMD4<Int>, Int>.self, capacity: n)
      }
    }

    /// 複数要素(capacity=4)を確保した場合、各要素のpayloadが個別に
    /// アライメント要件を満たすこと。
    func testPayloadAlignmentIsPreservedAcrossElements() throws {
      typealias Payload = SIMD4<Float>

      let allocator = _BucketAllocator(valueType: Payload.self) { _,_ in }
      let capacity = 4
      let byteSize = allocator._allocationSizeNonzero(capacity: capacity)
      let storage = UnsafeMutableRawPointer.allocate(
        byteCount: byteSize,
        alignment: allocator.pairLayout.alignment)
      defer { storage.deallocate() }

      let header = storage.assumingMemoryBound(to: _Bucket.self)
      let start = header.start(
        storage: header.secondaryStorage(),
        payloadOrPairAlignment: MemoryLayout<Payload>.alignment)
      let accessor = _BucketAccessor(
        header: header,
        startNode: start,
        pairStride: allocator.pairLayout.stride)

      for index in 0..<capacity {
        let payload = UnsafeMutableRawPointer(accessor[index].__value_(as: Payload.self))
        XCTAssertEqual(
          Int(bitPattern: payload) % MemoryLayout<Payload>.alignment,
          0,
          "payload at index \(index) is misaligned")
      }
    }

    /// headバケツの確保サイズが、最後のpayloadの終端ぴったりで終わり、
    /// 余分な末尾バイトを持たないこと(無駄な確保がない)。
    func testHeadAllocationEndsAtLastPayload() throws {
      for capacity in [1, 2, 3, 16] {
        checkHeadAllocationEndsAtLastPayload(Int8.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(Int16.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(Int32.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(Int64.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(SIMD4<Float>.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(SIMD4<Int>.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(SIMD8<Int>.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int32, Int32>.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int32, Int>.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int, Int32>.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int, Int>.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int32, SIMD4<Float>>.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(
          _RedBlackTreePair<SIMD4<Float>, Int32>.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int, SIMD4<Int>>.self, capacity: capacity)
        checkHeadAllocationEndsAtLastPayload(
          _RedBlackTreePair<SIMD4<Int>, Int>.self, capacity: capacity)
      }
    }

    /// otherバケツでも同様に、確保サイズが最後のpayloadの終端ぴったりで終わること。
    func testOtherAllocationEndsAtLastPayload() throws {
      for capacity in [1, 2, 3, 16] {
        checkOtherAllocationEndsAtLastPayload(Int8.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(Int16.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(Int32.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(Int64.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(SIMD4<Float>.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(SIMD4<Int>.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(SIMD8<Int>.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int32, Int32>.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int32, Int>.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int, Int32>.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int, Int>.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int32, SIMD4<Float>>.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(
          _RedBlackTreePair<SIMD4<Float>, Int32>.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(
          _RedBlackTreePair<Int, SIMD4<Int>>.self, capacity: capacity)
        checkOtherAllocationEndsAtLastPayload(
          _RedBlackTreePair<SIMD4<Int>, Int>.self, capacity: capacity)
      }
    }

    private func checkHeadAllocationEndsAtLastPayload<Payload>(
      _ payloadType: Payload.Type,
      capacity: Int,
      file: StaticString = #filePath,
      line: UInt = #line
    ) {
      let allocator = _BucketAllocator(valueType: Payload.self) { _,_  in }
      let byteSize = allocator._headAllocationSize(capacity: capacity)
      let storage = UnsafeMutableRawPointer.allocate(
        byteCount: byteSize,
        alignment: allocator.pairLayout.alignment)
      defer { storage.deallocate() }

      let header = storage.assumingMemoryBound(to: _Bucket.self)
      let start = header.start(
        storage: header.primaryStorage(),
        payloadOrPairAlignment: MemoryLayout<Payload>.alignment)
      let lastNode = UnsafeMutableRawPointer(start)
        .advanced(by: allocator.pairLayout.stride * (capacity - 1))
        .assumingMemoryBound(to: _UnsafeNode.self)
      let lastPayloadEnd = UnsafeMutableRawPointer(lastNode.__value_(as: Payload.self))
        .advanced(by: MemoryLayout<Payload>.stride)
      let allocationEnd = storage.advanced(by: byteSize)

      XCTAssertEqual(
        lastPayloadEnd,
        allocationEnd,
        "primary bucket has trailing unused bytes for \(Payload.self), capacity \(capacity)",
        file: file,
        line: line)
    }

    private func checkOtherAllocationEndsAtLastPayload<Payload>(
      _ payloadType: Payload.Type,
      capacity: Int,
      file: StaticString = #filePath,
      line: UInt = #line
    ) {
      let allocator = _BucketAllocator(valueType: Payload.self) { _,_  in }
      let byteSize = allocator._allocationSizeNonzero(capacity: capacity)
      let storage = UnsafeMutableRawPointer.allocate(
        byteCount: byteSize,
        alignment: allocator.pairLayout.alignment)
      defer { storage.deallocate() }

      let header = storage.assumingMemoryBound(to: _Bucket.self)
      let start = header.start(
        storage: header.secondaryStorage(),
        payloadOrPairAlignment: MemoryLayout<Payload>.alignment)
      let lastNode = UnsafeMutableRawPointer(start)
        .advanced(by: allocator.pairLayout.stride * (capacity - 1))
        .assumingMemoryBound(to: _UnsafeNode.self)
      let lastPayloadEnd = UnsafeMutableRawPointer(lastNode.__value_(as: Payload.self))
        .advanced(by: MemoryLayout<Payload>.stride)
      let allocationEnd = storage.advanced(by: byteSize)

      XCTAssertEqual(
        lastPayloadEnd,
        allocationEnd,
        "secondary bucket has trailing unused bytes for \(Payload.self), capacity \(capacity)",
        file: file,
        line: line)
    }

    func checkOtherAllocationSize<_PayloadValue>(_ t: _PayloadValue.Type, capacity: Int) throws {
      let allocator = _BucketAllocator(valueType: _PayloadValue.self) { _,_  in }
      let (byteSize, alignment) = (
        allocator._allocationSize(capacity: capacity), allocator.pairLayout.alignment
      )
      let storage = UnsafeMutableRawPointer.allocate(
        byteCount: byteSize + guardByteCount,
        alignment: alignment)
      //      let bytes = storage.bindMemory(to: UInt8.self, capacity: byteSize)
      storage.initializeMemory(as: UInt8.self, repeating: 0xE8, count: byteSize)
      storage.advanced(by: byteSize)
        .initializeMemory(as: UInt8.self, repeating: guardByte, count: guardByteCount)
      let header = storage.assumingMemoryBound(to: _Bucket.self)
      let start =
        storage
        .assumingMemoryBound(to: _Bucket.self)
        .start(
          storage: header.secondaryStorage(), payloadOrPairAlignment: MemoryLayout<_PayloadValue>.alignment)
      XCTAssertNotEqual(start, storage)
      XCTAssertEqual(
        Int(bitPattern: header) % MemoryLayout<_Bucket>.alignment, 0,
        "\(_PayloadValue.self): secondary bucket header is misaligned")
      XCTAssertEqual(
        Int(bitPattern: start) % MemoryLayout<_UnsafeNode>.alignment, 0,
        "\(_PayloadValue.self): first node is misaligned")
      XCTAssertEqual(
        Int(bitPattern: start.__value_(as: _PayloadValue.self))
          % MemoryLayout<_PayloadValue>.alignment,
        0,
        "\(_PayloadValue.self): first payload is misaligned")
      for i in 0..<MemoryLayout<_Bucket>.stride {
        storage
          .assumingMemoryBound(to: UInt8.self)
          .advanced(by: i)
          .pointee = 1
      }
      let accessor = _BucketAccessor(header: header, startNode: start, pairStride: allocator.pairLayout.stride)
      for i in 0..<capacity {
        XCTAssertNotEqual(UnsafeMutableRawPointer(accessor[0]), storage)
        for j in 0..<MemoryLayout<_UnsafeNode>.stride {
          UnsafeMutableRawPointer(accessor[i])
            .assumingMemoryBound(to: UInt8.self)
            .advanced(by: j)
            .pointee = 2
        }
        for k in 0..<MemoryLayout<_PayloadValue>.stride {
          UnsafeMutableRawPointer(accessor[i].__value_(as: _PayloadValue.self))
            .assumingMemoryBound(to: UInt8.self)
            .advanced(by: k)
            .pointee = 3
        }
      }
      var counts: [UInt8: Int] = [:]
      for i in 0..<byteSize {
        let byte = storage.assumingMemoryBound(to: UInt8.self).advanced(by: i).pointee
        counts[byte, default: 0] += 1
      }
      // 数が合わない場合、メモリ範囲が重なっている可能性がある
      XCTAssertEqual(counts[1], MemoryLayout<_Bucket>.stride)
      XCTAssertEqual(counts[2], MemoryLayout<_UnsafeNode>.stride * capacity)
      XCTAssertEqual(counts[3], MemoryLayout<_PayloadValue>.stride * capacity)
      // 最後のpayloadの末尾が確保範囲を越えないこと
      let lastPayloadEnd = UnsafeMutableRawPointer(
        accessor[capacity - 1].__value_(as: _PayloadValue.self)
      ).advanced(by: MemoryLayout<_PayloadValue>.stride)
      XCTAssertLessThanOrEqual(storage.distance(to: lastPayloadEnd), byteSize)

      // 追加分に関して容量0は許容しない仕様なので、テストしていない

      assertTrailingGuardIsIntact(storage: storage, allocationSize: byteSize)

      storage.deallocate()
    }

    private func assertTrailingGuardIsIntact(
      storage: UnsafeMutableRawPointer,
      allocationSize: Int,
      file: StaticString = #filePath,
      line: UInt = #line
    ) {
      let guardStart = storage.advanced(by: allocationSize).assumingMemoryBound(to: UInt8.self)
      for offset in 0..<guardByteCount {
        XCTAssertEqual(
          guardStart.advanced(by: offset).pointee,
          guardByte,
          "write exceeded the logical allocation by \(offset + 1) byte(s)",
          file: file,
          line: line)
      }
    }

    /// 要素を持たない空の`_BucketAllocator`の`deinitialize`が、渡されたメモリに対して
    /// 何もしない(安全に無視される)こと。
    func testEmptyDeinitializerDoNothingSmoke() throws {
      let emptyAllocator = _BucketAllocator.create()
      let memory = UnsafeMutableRawPointer.allocate(
        byteCount: MemoryLayout<Int>.stride,
        alignment: MemoryLayout<Int>.alignment)
      let buf = memory.bindMemory(to: Int.self, capacity: 1)
      buf.initialize(to: .zero)
      emptyAllocator.deinitialize(memory,-1)
      XCTAssertEqual(buf.pointee, .zero)
      emptyAllocator.deinitialize(memory,-1)
      buf.deinitialize(count: 1)
      memory.deallocate()
    }

    #if !USE_COMPACT_NODE_METADATA
    /// RBT-119: 容量の上限ちょうどでも、ヘッダやすき間を含めた確保バイト数がInt.maxを超えないこと。
    /// 確保はせず、サイズ計算だけを確かめる。
    func testAllocationSizeAtMaximumCountDoesNotOverflow() {
      checkAllocationSizeAtMaximumCount(Int8.self)
      checkAllocationSizeAtMaximumCount(Int.self)
      checkAllocationSizeAtMaximumCount(Int128.self)
      checkAllocationSizeAtMaximumCount(SIMD4<Float>.self)
      checkAllocationSizeAtMaximumCount(SIMD16<Double>.self)
      checkAllocationSizeAtMaximumCount(_RedBlackTreePair<Int, Int>.self)
      checkAllocationSizeAtMaximumCount(_RedBlackTreePair<Int32, SIMD4<Float>>.self)
    }

    private func checkAllocationSizeAtMaximumCount<Payload>(
      _ payloadType: Payload.Type,
      file: StaticString = #filePath,
      line: UInt = #line
    ) {
      let allocator = _BucketAllocator(valueType: Payload.self) { _,_ in }
      let capacity = allocator.pairLayout.maximumCountByMemoryLimit
      XCTAssertGreaterThan(
        allocator._allocationSizeNonzero(capacity: capacity), 0,
        "\(Payload.self): secondary bucket size overflowed", file: file, line: line)
      XCTAssertGreaterThan(
        allocator._headAllocationSize(capacity: capacity), 0,
        "\(Payload.self): head bucket size overflowed", file: file, line: line)
      #if USE_HEAD_BUCKET_PAIRING
      XCTAssertGreaterThan(
        allocator._pairedHeadAllocationSize(capacity: capacity), 0,
        "\(Payload.self): paired head size overflowed", file: file, line: line)
      #endif
    }
    #endif
  }
#endif
