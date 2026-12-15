#if DEBUG
@testable import RedBlackTreeCollections
import XCTest

final class MemoryLayoutTests: XCTestCase {

    /// `MemoryLayout<Payload>._pairLayout`(Node+Payloadの組のレイアウト)が、
    /// 各種payload型に対して正しいアライメント・歩幅(余分なpaddingなし)を持ち、
    /// 連続する2要素目のノード/payloadも正しい位置・アライメントになること。
    func testNodeAndPayloadMemoryLayout() {
        checkMemoryLayout(Int8.self)
        checkMemoryLayout(Int16.self)
        checkMemoryLayout(Int32.self)
        checkMemoryLayout(Int64.self)
        checkMemoryLayout(SIMD4<Float>.self)
        checkMemoryLayout(SIMD4<Int>.self)
        checkMemoryLayout(_RedBlackTreePair<Int32, Int32>.self)
        checkMemoryLayout(_RedBlackTreePair<Int32, Int>.self)
        checkMemoryLayout(_RedBlackTreePair<Int, Int32>.self)
        checkMemoryLayout(_RedBlackTreePair<Int, Int>.self)
        checkMemoryLayout(_RedBlackTreePair<Int32, SIMD4<Float>>.self)
        checkMemoryLayout(_RedBlackTreePair<SIMD4<Float>, Int32>.self)
        checkMemoryLayout(_RedBlackTreePair<Int, SIMD4<Int>>.self)
        checkMemoryLayout(_RedBlackTreePair<SIMD4<Int>, Int>.self)
    }

    private func checkMemoryLayout<Payload>(
        _ payloadType: Payload.Type,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let layout = MemoryLayout<Payload>._pairLayout
        let nodeStride = MemoryLayout<_UnsafeNode>.stride
        let pairSize = nodeStride + MemoryLayout<Payload>.stride

        let storage = UnsafeMutableRawPointer.allocate(
            byteCount: layout.stride * 2 + layout.alignment,
            alignment: layout.alignment
        )
        defer { storage.deallocate() }

        let firstPayload = storage
            .advanced(by: nodeStride)
            .alignedUp(toMultipleOf: MemoryLayout<Payload>.alignment)
        let firstNode = firstPayload
            .advanced(by: -nodeStride)
            .assumingMemoryBound(to: _UnsafeNode.self)
        let secondNode = UnsafeMutableRawPointer(firstNode)
            .advanced(by: layout.stride)
            .assumingMemoryBound(to: _UnsafeNode.self)

        XCTAssertEqual(
            layout.alignment,
            max(MemoryLayout<_UnsafeNode>.alignment, MemoryLayout<Payload>.alignment),
            "\(Payload.self): layout alignment is wrong",
            file: file,
            line: line
        )
        XCTAssertGreaterThanOrEqual(
            layout.alignment,
            MemoryLayout<_Bucket>.alignment,
            "\(Payload.self): layout alignment does not satisfy _Bucket alignment",
            file: file,
            line: line
        )
        XCTAssertGreaterThanOrEqual(
            layout.alignment,
            MemoryLayout<UnsafeMutablePointer<_UnsafeNode>>.alignment,
            "\(Payload.self): layout alignment does not satisfy begin pointer alignment",
            file: file,
            line: line
        )
        XCTAssertGreaterThanOrEqual(layout.stride, pairSize, file: file, line: line)
        XCTAssertLessThan(
            layout.stride - pairSize,
            layout.alignment,
            "\(Payload.self): layout stride contains excessive padding",
            file: file,
            line: line
        )
        XCTAssertEqual(
            layout.stride % layout.alignment,
            0,
            "\(Payload.self): layout stride is not aligned",
            file: file,
            line: line
        )
        XCTAssertEqual(
            Int(bitPattern: secondNode) % MemoryLayout<_UnsafeNode>.alignment,
            0,
            "\(Payload.self): second node is not aligned",
            file: file,
            line: line
        )
        XCTAssertEqual(
            Int(bitPattern: secondNode.__value_(as: Payload.self))
                % MemoryLayout<Payload>.alignment,
            0,
            "\(Payload.self): second payload is not aligned",
            file: file,
            line: line
        )
        XCTAssertEqual(
            UnsafeMutableRawPointer(secondNode.__value_(as: Payload.self)),
            UnsafeMutableRawPointer(secondNode).advanced(by: nodeStride),
            "\(Payload.self): payload offset is wrong",
            file: file,
            line: line
        )
    }
}
#endif
