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

// 配列インデックス方針と生メモリポインタ方針とが共存を経験してたため、
// ふるまいの基底として抽出が必要だった
// それがtree_interface群
// 整理やチェックに都合がいいのでインライン化せずにこのままにする

// nullへのインスタンスアクセス
//
// nullptrへはグローバルアクセスもあるが、性能観点でインスタンスアクセスを利用している
@usableFromInline
package protocol NullPtrInterface_legacy: ~Copyable, _PointerType_legacy {
  @inlinable var nullptr: _Pointer { get }
}

// endへのインスタンスアクセス
//
// end->leftが木の根
@usableFromInline
package protocol _end_interface_legacy: ~Copyable, _NodePtrType_legacy {
  @inlinable var end: _NodePtr { get }
}

@usableFromInline
protocol BeginNodeInterface_legacy: ~Copyable, _NodePtrType_legacy {
  // 木の左端のノードを返す
  @inlinable var __begin_node_: _NodePtr { get nonmutating set }
}

@usableFromInline
protocol EndNodeInterface_legacy: ~Copyable, _NodePtrType_legacy {
  // 終端ノード（木の右端の次の仮想ノード）を返す
  @inlinable var __end_node: _NodePtr { get }
}

@usableFromInline
protocol EndInterface_legacy: ~Copyable, _end_interface_legacy {}

@usableFromInline
protocol RootInterface_legacy: ~Copyable, _NodePtrType_legacy {
  // 木の根ノードを返す
  @inlinable var __root: _NodePtr { get }
}

@usableFromInline
protocol RootPtrInterface_legacy: ~Copyable, _NodePtrType_legacy {
  // 木の根ノードへの参照を返す
  @inlinable func __root_ptr() -> _NodeRef
}

// MARK: -

#if true
  // 非常に重要なポイントなので元ソース尊重よりもわかりやすさを優先しつつ、
  // エクスキューズ的に#ifで元の名前をリスペクトする感じ？
  @usableFromInline
  protocol _TreeNode_KeyInterface_legacy: ~Copyable, _NodePtrType_legacy & _KeyType_legacy {
    // ノードから比較用の値を取り出す。
    // SetやMultisetではElementに該当する
    // DictionaryやMultiMapではKeyに該当する
    @inlinable func __get_value(_: _NodePtr) -> _Key
    
  }
#else
  // 型の名前にねじれがあるので注意
  @usableFromInline
  protocol _TreeNode_KeyInterface_legacy: ~Copyable, _NodePtrType_legacy & _KeyType_legacy & __node_value_type_legacy {
    // ノードから比較用の値を取り出す。
    // SetやMultisetではElementに該当する
    // DictionaryやMultiMapではKeyに該当する
    @inlinable func __get_value(_: _NodePtr) -> __node_value_type
  }
#endif

// 型の名前にねじれがあるので注意
@usableFromInline
protocol _TreeNode_PayloadValueInterface_legacy: ~Copyable, NullPtrInterface_legacy & _PayloadValueType_legacy & __value_type_legacy {
  // ノードの値要素を取得する
  @inlinable func __value_(_ p: _NodePtr) -> __value_type
}

@usableFromInline
protocol _TreePayloadValue_KeyInterface_legacy: ~Copyable, _KeyType_legacy, _PayloadValueType_legacy {
  // 要素から比較用のキー値を取り出す。
  @inlinable func __key(_ e: _PayloadValue) -> _Key
}

@usableFromInline
protocol _TreeRawValue_MappedValueInteface_legacy: ~Copyable, _KeyValueBaseType_legacy {

  @inlinable func __mapped_value(_ element: _PayloadValue) -> _MappedValue
}

// 型の名前にねじれがあるので注意
@usableFromInline
protocol _TreeKey_CompInterface_legacy: ~Copyable, __node_value_type_legacy {
  // キー同士を比較する。通常`<`と同じ
  @inlinable func value_comp(_: __node_value_type, _: __node_value_type) -> Bool
}

// MARK: -

@usableFromInline
protocol SizeInterface_legacy: ~Copyable {
  // 木のノードの数を返す
  //
  // 終端ノードは含まないはず
  @inlinable var __size_: Int { get nonmutating set }
}

// MARK: -

// 型の名前にねじれがあるので注意
@usableFromInline
protocol ValueInterface_legacy: ~Copyable,
  TreeNodeAccessInterface_legacy
    & _TreeNode_KeyInterface_legacy
    & _TreeKey_CompInterface_legacy
    & _end_interface_legacy
{}

@usableFromInline package protocol _Tree_IsMultiTraitInterface_legacy:  ~Copyable {
  @inlinable var isMulti: Bool { get }
}
