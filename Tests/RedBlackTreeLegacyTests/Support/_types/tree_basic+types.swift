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

/*
 プロトコルは、依存関係のもつれや循環を解消するために非常に細かく分解されている
 型に関して辿ると一意にここら辺に定まるようにする
 期待するところとして、コンパイル負荷軽減と、witnessテーブル削減あたり
 `_Value`という型名はこのコードベースでは中途半端で混乱の元なので使用しない方針とする

 ### protocolの分類

 型について語ってるだけのものはsuffixにTypeを使う
 型を利用してメソッドについて語ってるだけのものはSuffixにInterfaceを使う
 実装が混じってるものや未分類はsuffixにProtocolを使う
 移行の追加suffixは、配列ベースがstdかorg、ポインタベースはptr
 たまに気分でsuffixナシをつかう

 つまるところ、パスカルケースのプロトコル命名では、うそやまぎらわしいは許さないこと

 TypeやInterfaceは、キャメルケースにし、一意に定まるようにする
 元のソースを尊重した別名系のものはスネークケースにする

 */

// MARK: - Primitives

// ノードポインタ型の定義
public protocol _NodePtrType_legacy: ~Copyable {
  // ノードポインタ型
  //
  // _模式図_
  // ```
  // ...|Node|Payload|Node...
  //    ^_NodePtr
  // ```
  associatedtype _NodePtr: Equatable

  // ノード参照ポインタ型
  //
  // _模式図_
  // ```
  // ...|             Node             |
  //    |left|right|parent|is_black|etc|
  //    |    |     ^_NodeRef
  //    |    ^_NodeRef
  //    ^_NodeRef
  // ```
  associatedtype _NodeRef
}

// ノードの積載値型の定義
public protocol _PayloadValueType_legacy: ~Copyable {
  // ノードの積載値型
  //
  // _模式図_
  // ```
  // ...|Node|Payload|Node...
  //    |    ^--_PayloadValue
  //    ^_NodePtr
  // ```
  associatedtype _PayloadValue
}

// 比較値型の定義
public protocol _KeyType_legacy: ~Copyable {
  // 比較値型
  //
  // set, multiset
  // ```
  // ...|Node|Payload|Node...
  //    |    |Key    |
  //    |     ^--_Key
  //    ^_NodePtr
  // ```
  //
  // dictionary, multimap, etc
  // ```
  // ...|Node|     Payload      |Node...
  //    |    |(Key, MappedValue)|
  //    |      ^--_Key
  //    ^_NodePtr
  // ```
  associatedtype _Key
}

// MARK: - Aliases

// ノードポインタの別名の定義
//
// 移植用
public protocol _PointerType_legacy: ~Copyable, _NodePtrType_legacy
where _NodePtr == _Pointer {
  associatedtype _Pointer
}

// ノードポインタの別名の定義
@usableFromInline
package protocol _pointer_type_legacy: ~Copyable, _PointerType_legacy
where pointer == _Pointer {
  associatedtype pointer
}

// ノードポインタの別名の定義
//
// C++では左だけがあるノードをキャストして利用する都合や、余り事情は分からないが別名がいろいろある
@usableFromInline
package protocol _parent_pointer_type_legacy: ~Copyable, _PointerType_legacy
where __parent_pointer == _Pointer {
  associatedtype __parent_pointer
}

// 比較型の別名定義
@usableFromInline
protocol __node_value_type_legacy: ~Copyable, _KeyType_legacy
where __node_value_type == _Key {
  // 比較型の別名
  associatedtype __node_value_type
}

// 積載型の別名定義
@usableFromInline
protocol __value_type_legacy: ~Copyable, _PayloadValueType_legacy
where __value_type == _PayloadValue {
  // 保持型の別名
  associatedtype __value_type
}
