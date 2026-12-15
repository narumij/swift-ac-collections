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

@usableFromInline
package enum _SealError: Error {

  // nullptrが生じた
  //
  // 把握済みのケースは他のエラーとなるはずなので、これが生じるのは基本的にバグ
  case null

  // 回収された
  //
  // ただし、unsealedにも含まれる。こちらは封印前に失敗した場合のみとなる
  case garbaged

  // 指定された限界を越えて操作した
  //
  // `index(_:by:limit:)` で指定された `limit` を越える移動を試みた
  case limit

  // 未許可
  //
  // 半分わすれたが、多分大本の木が解放済み
  //
  // これが発生するのは基本的にバグ
  case notAllowed

  // 封印が剥がされた
  //
  // 封印を剥がして転生しちゃったみたい
  case unsealed

  // nullptrに到達した
  //
  // 平衡木の下限を超えた操作を行ったことを表す
  case lowerOutOfBounds

  // endを越えようとした
  //
  // 平衡木の上限を超えた操作を行ったことを表す
  case upperOutOfBounds

  // くぼたとしのぶ
  //
  case missing

  // 範囲検査にしっぱいした
  case invalidRange

  // さわれないところをさわろうとした
  case inaccessible
}

extension _SealError: Equatable {}
extension _SealError: Comparable {}
extension _SealError: Hashable {}


extension Result where Failure == _SealError {

  @usableFromInline
  package var error: _SealError? {
    switch self {
    case .success:
      return nil
    case .failure(let failure):
      return failure
    }
  }
}

@usableFromInline
package func errorMessage<E: Error>(_ e: E) -> String {
  switch e as? _SealError {
  case .null:
    "Unexpected null pointer"
  case .garbaged:
    "Unexpected pointer to deallocated memory"
  case .missing:
    "No node matches the tracking tag in this tree"
  case .limit:
    "Reached the specified limit"
  case .notAllowed:
    "The pointer is no longer valid"
  case .unsealed:
    "The pointer is being used as a different node"
  case .lowerOutOfBounds:
    "Operation exceeded the lower bound of the balanced tree"
  case .upperOutOfBounds:
    "Operation exceeded the upper bound of the balanced tree"
  case .invalidRange:
    "The lower bound of the range follows its upper bound"
  case .inaccessible:
    "Cannot access the element at this position"
  default:
    "\(e)"
  }
}

extension Result where Failure == _SealError {

  @inlinable
  func unsafeGet() -> Success {
    switch self {
    case .success(let success): return success
    case .failure(let error): fatalError(errorMessage(error))
    }
  }
}
