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

// 平衡木のキーの最低限の性質に関する定義
//
//  llvmのソース由来の名前となっている
//
@_documentation(visibility: internal)
public protocol _ValueComparer: ~Copyable,
  _BaseKey_LessThanInterface
    & _BaseNode_PayloadValueInterface
    & _BasePayloadValue_KeyInterface
    & _BaseNode_KeyInterface
{}

// MARK: -

// キーのComparable制限と比較の標準実装
//
// 比較実装を実際に使うかは、各実行形態側で決まり、ここで決めるわけではない
//
@_documentation(visibility: internal)
public protocol _ComparableKeyTrait: ~Copyable,
  _ValueComparer
    & _BaseNode_PayloadValueProtocol
    & _BaseComparableKey_LessThanProtocol
where
  _Key: Comparable
{}

// 要素とキーが一致する場合のひな形
@_documentation(visibility: internal)
public protocol _ScalarValueTrait: ~Copyable,
  _ComparableKeyTrait
    & _ScalarBaseType
    & _ScalarBasePayloadValue_KeyProtocol
    & _ScalarBase_ElementProtocol
{}

// 要素がキーバリューの場合のひな形
@_documentation(visibility: internal)
public protocol _KeyValueTrait: ~Copyable,
  _ComparableKeyTrait
    & _KeyValueBaseType
    & _BasePayloadValue_KeyInterface
    & _BasePayloadValue_MappedValueInterface
{}

// 要素がキーバリューでペイロードがペアの場合のひな形
@_documentation(visibility: internal)
public protocol _PairValueTrait: ~Copyable,
  _KeyValueTrait
    & _PairBasePayloadValue_KeyProtocol
    & _PairBasePayloadValue_MappedValueProtocol
    & _PairBase_ElementProtocol
{}

// 分岐を減らしたい気持ちはあるが、ホットパスというわけでもないので、無理にはやらない

@_documentation(visibility: internal)
@usableFromInline
package protocol UniqueMultiplicity: ~Copyable, _Base_MultiplicityHelperInterface
where _MultiplicityHelper == __UniqueHelper<Self> {}
extension UniqueMultiplicity {

  @inlinable
  public static var isMulti: Bool { false }
}

@_documentation(visibility: internal)
@usableFromInline
package protocol MultiMultiplicity: ~Copyable, _Base_MultiplicityHelperInterface
where _MultiplicityHelper == __MultiHelper<Self> {}
extension MultiMultiplicity {

  @inlinable
  public static var isMulti: Bool { true }
}
