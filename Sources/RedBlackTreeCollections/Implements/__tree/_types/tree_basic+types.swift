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
public protocol _NodePtrType: ~Copyable {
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
public protocol _PayloadValueType: ~Copyable {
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
public protocol _KeyType: ~Copyable {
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

// 比較値ポインタ型の定義
public protocol _KeyPtrType: ~Copyable {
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
  associatedtype _MutableKeyPtr
}

// キーバリュー積載時の対応値型の定義
public protocol _MappedValueType: ~Copyable {
  // キーバリュー積載時の対応値型
  //
  // _模式図_
  // ```
  // ...|Node|     Payload      |Node...
  //    |    |(Key, MappedValue)|
  //    |           ^--_MappedValue
  //    ^_NodePtr
  // ```
  associatedtype _MappedValue
}

// MARK: - __node_holder

// C++と似た書き味にするためだけに用意したものであって、extractを実現するためのものではない
// ~Escapableにはなってないが、木の外に渡してはならない。
@usableFromInline
package protocol _NodeHolder: ~Copyable, _NodePtrType {
  func get() -> _NodePtr
  // C++のunique_ptrの模倣であり、Objc的なreleaseとは挙動が異なる
  consuming func release() -> _NodePtr
}

@usableFromInline
package protocol _NodeHolderType: ~Copyable {
  associatedtype __node_holder: _NodeHolder & ~Copyable
}

// MARK: - Conditions

// 基本型
//
// 必ず積載型と比較型を持つ
//
// 型名に`Base`をもつのは、クラスレベルでの制約や定義をもつことを表す。
//
// インスタンスレベルは`Tree`となる
//
// 制約や定義が木のインスタンスに適用されるかどうかは木の実装次第
//
public protocol _BaseType: ~Copyable, _PayloadValueType & _KeyType {}

// SetやMultiSetは積載型と比較型が同じ
public protocol _ScalarBaseType: ~Copyable, _BaseType
where _PayloadValue == _Key {}

// DictionaryやMultiMapは積載型と比較型は互いに異なり、対応値型がある
public protocol _KeyValueBaseType: ~Copyable, _BaseType & _MappedValueType {}

// DictionaryやMultiMapは積載型に_RedBlackTreePairを用いる
public protocol _PairBaseType: ~Copyable, _KeyValueBaseType
where _PayloadValue == _RedBlackTreePair<_Key, _MappedValue> {}

// MARK: -

// 各コレクションの要素はここまでの型と関連があるが、必ずしも一致するとは限らない
public protocol _ElementType: ~Copyable {
  // コレクションの要素型
  associatedtype Element
}

// SetやMultiSetはコレクション要素型がキーと一致していること
public protocol _ScalarElementType: ~Copyable, _ScalarBaseType, _ElementType
where Element == _Key {}

// DictionaryやMultiMapのコレクション要素型はキーバリューのタプルになってること
public protocol _KeyValueElementType: ~Copyable, _KeyValueBaseType, _ElementType
where Element == (key: _Key, value: _MappedValue) {}

// MARK: -

// 積載型からコレクション要素型への変換方法を示すこと
public protocol _BasePaylodValue_ElementInterface: ~Copyable, _PayloadValueType, _ElementType {
  @inlinable
  static func __element_(_ __value: _PayloadValue) -> Element
}

// DictionaryやMultiMapは、コレクション要素型から積載型への変換方法も必要になる
public protocol _KeyValueBasePaylodValue_ElementInterface: ~Copyable,
  _BasePaylodValue_ElementInterface
{
  @inlinable
  static func __payload_(_ __e: Element) -> _PayloadValue
}

// SetやMultiSetの、積載型からコレクション要素型への変換方法
public protocol _ScalarBase_ElementProtocol: ~Copyable,
  _BasePaylodValue_ElementInterface
    & _ScalarElementType
{}

extension _ScalarBase_ElementProtocol where Self: ~Copyable {
  // KeyValueのケースと対になるよう用意してあるが、
  // 実際にはオーバーヘッド削減のため使われていない
  @inlinable
  public static func __element_(_ __value: _PayloadValue) -> Element { __value }
}

// DictionaryやMultiMap、積載型からコレクション要素型への変換方法
public protocol _PairBase_ElementProtocol: ~Copyable,
  _KeyValueBasePaylodValue_ElementInterface
    & _PairBaseType
    & _KeyValueElementType
{}

extension _PairBase_ElementProtocol where Self: ~Copyable {

  @inlinable
  public static func __element_(_ __value: _PayloadValue) -> Element {
    __value.tuple
  }

  @inlinable
  public static func __payload_(_ __e: Element) -> _PayloadValue {
    _RedBlackTreePair(tuple: __e)
  }
}

// MARK: - Aliases

// ノードポインタの別名の定義
//
// 移植用
public protocol _PointerType: ~Copyable, _NodePtrType
where _NodePtr == _Pointer {
  associatedtype _Pointer
}

// ノードポインタの別名の定義
@usableFromInline
package protocol _pointer_type: ~Copyable, _PointerType
where pointer == _Pointer {
  associatedtype pointer
}

// ノードポインタの別名の定義
//
// C++では左だけがあるノードをキャストして利用する都合や、余り事情は分からないが別名がいろいろある
@usableFromInline
package protocol _parent_pointer_type: ~Copyable, _PointerType
where __parent_pointer == _Pointer {
  associatedtype __parent_pointer
}

// 比較型の別名定義
@usableFromInline
package protocol __node_value_type: ~Copyable, _KeyType
where __node_value_type == _Key {
  // 比較型の別名
  associatedtype __node_value_type
}

// 積載型の別名定義
@usableFromInline
package protocol __value_type: ~Copyable, _PayloadValueType
where __value_type == _PayloadValue {
  // 保持型の別名
  associatedtype __value_type
}
