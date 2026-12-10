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

// 木のノード識別子
//
// - Important: 生成元以外の木での使用は未定義。
@_documentation(visibility: internal)
@usableFromInline
package typealias UnsafeIndexV3 = _LazyTiedPtrV3

// 内部実装では CoW 由来の差異を救済することがある。
// その結果として異なる木でも使えてしまう可能性があるが、仕様上は未定義。
// 失敗は許容するが、確保外メモリへのアクセスは厳禁。
//
// ポインタの3層構造（用途の棲み分け）:
// - 生ポインタ   : 内部で即完結する処理専用（最速、寿命保証なし）。
// - Sealed     : 時間差で無効化し得る操作に対する安全柵。
// - Tied       : 外部に渡す識別子（メモリ寿命の紐付け）。
// - LazyTied   : 外部に渡す識別子（メモリ生存確認の紐付け）。

// ~EscapableなIndexにしたいと考えていたが、以下でIndexはCopyable & Escapableと縛られてしまったので、断念
// ただ、~Escapableが欲しかったのはバッファ寿命管理コストを下げたかったことが理由だが、
// 今はその点に関して気にならないコストとなっているので、Copyable & Escapableで問題が無い（わけでもない）
// https://github.com/apple/swift-collections/blob/main/Documentation/Container-design.md

// IndexのSendable未対応の問題を発見したが、見送ることにした
// 本来的にはElementやKeyやValueがSendableな場合に限定したいが、
// そうすると、..<演算子に型引き数がつき、結果、..<に曖昧エラーが発生してしまう。
// （以下のコードを有効にしただけで、テストに曖昧エラーが混じる）
#if false
struct Dummy<Element> { }

func ..< <Element>(_ l: Dummy<Element>,_ r: Dummy<Element>) -> Dummy<Element> {
  fatalError()
}
#endif
// 波及範囲が広いので、Rangeの範囲チェック迂回方法がみつかり実装方法が変わるか、
// この問題自体が解消するまで、難しい
// 無理に保証して縛られるより、のちのちの課題とするほうが健全そう
// 対応するときはメジャーアップデートになると思う

// Swiftランタイムと赤黒木とのミスマッチをかなり押さえ込めた方だと思っているが、
// この部分については泣くしかない

// その後の調査と結論（2026-12-08）:
// 曖昧エラーは、ジェネリックな..<演算子だけで必ず起こるわけではなく、
// keysWithValuesのラベル付き／ラベルなしタプルを受ける初期化子の併存との組み合わせで再現した。
// 判断の決め手は、こちらのIndexを型付きにしなくても、SortedDictionaryで同様の曖昧エラーが
// 再現したことだった。型付きIndex固有の問題ではなく、型消去版を維持しても避けられないため、
// この問題を理由に条件付きSendable対応を見送る必要はないと判断した。
// 両方の再現例をコンパイラの問題として報告した。
// こちらではDictionary／MultiMapのラベル付きタプル版を提供しないことで回避した。
// コンパイラ側の問題が解消したという意味ではない。
//
// 型消去版とのtrait切り替えも検討したが、型付きIndexへ一本化することにした。
// 公開IndexはKeyOnly／KeyValueの型付きラッパーとし、内部のUnsafeIndexV3は維持する。
// Element、またはKeyとValueがSendableの場合に限り、Indexを@unchecked Sendableに適合させる。
// IndexRange／IndexRangeExpressionも同じ条件でSendableに適合させる。
// 標準Rangeへの置き換えは行わず、範囲の解決・検査は引き続き受け取り側の木で行う。
// 以上により、上記のSendable対応見送りは撤回した。
