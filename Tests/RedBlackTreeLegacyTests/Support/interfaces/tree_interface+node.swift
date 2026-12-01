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

// 配列インデックスベース用

// ルートノードの親相当の機能
@usableFromInline
package protocol TreeEndNodeAccessInterface_legacy: ~Copyable, NullPtrInterface_legacy, _pointer_type_legacy {
  // 左ノードを返す
  //
  // 木を遡るケースではこちらが必ず必要
  @inlinable func __left_(_: pointer) -> pointer
  // 左ノードを返す
  //
  // 根から末端に向かう処理は、こちらで足りる
  @inlinable func __left_unsafe(_ p: pointer) -> pointer
  // 左ノードを更新する
  @inlinable func __left_(_ lhs: pointer, _ rhs: pointer)
}

// 一般ノード相当の機能
@usableFromInline
package protocol TreeNodeAccessInterface_legacy: ~Copyable, TreeEndNodeAccessInterface_legacy, _parent_pointer_type_legacy, TreeAlgorithmBaseInterface_legacy {
  // 右ノードを返す
  @inlinable func __right_(_: pointer) -> pointer
  // 右ノードを更新する
  @inlinable func __right_(_ lhs: pointer, _ rhs: pointer)
  // 色を返す
  @inlinable func __is_black_(_: pointer) -> Bool
  // 色を更新する
  @inlinable func __is_black_(_ lhs: pointer, _ rhs: Bool)
  // 親ノードを返す
  @inlinable func __parent_(_: pointer) -> pointer
  // 親ノードを更新する
  @inlinable func __parent_(_ lhs: pointer, _ rhs: pointer)
  // 親ノードを返す
  //
  // This is only to align the naming with C++.
  // C++と名前を揃えているだけのもの
  @inlinable func __parent_unsafe(_: pointer) -> __parent_pointer
}

// 同名実装はない。TreeAlgorithmBaseProtocol_ptrあたりに実装が付随している
@usableFromInline
package protocol TreeNodeRefAccessInterface_legacy: ~Copyable, NullPtrInterface_legacy {
  // 左ノードへの参照を返す
  @inlinable func __left_ref(_: _NodePtr) -> _NodeRef
  // 右ノードへの参照を返す
  @inlinable func __right_ref(_: _NodePtr) -> _NodeRef
  // 参照先を返す
  @inlinable func __ptr_(_ rhs: _NodeRef) -> _NodePtr
  // 参照先を更新する
  @inlinable func __ptr_(_ lhs: _NodeRef, _ rhs: _NodePtr)
}
