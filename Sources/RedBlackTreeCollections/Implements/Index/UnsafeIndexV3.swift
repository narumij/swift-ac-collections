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
package typealias UnsafeIndexV3 = _TieWrap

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

// さらにその後の経緯（2026-12-11）:
// 条件付きSendable対応後、Indexの文字列化・dumpと、元の木の変更・解放との競合を調べた。
// 文字列化は現在のノードや共有状態を読まず、Index自身が保持する情報だけで行うようにした。
// 公開の型付きIndexだけでなく、内部の識別子がdumpで表示される経路も対象にした。
//
// 遅延生成する_LazyTieの公開については、fenceとアドレス依存に頼る経路、
// Atomicを使うTSan向け実験経路、生成コード・実行テストによる確認を重ねた。
// しかし、最終的にはその公開方式を調整し続けるのではなく、共有参照自体を不要にした。
// 現在の_TieWrapは、ノードのポインタ・タグ・世代と、生成元endのアドレス・世代を保持する。
// _LazyTie、isDetached、遅延初期化の同期処理、通常／実験経路の切り替えは撤去した。
// 上のTied／LazyTiedや寿命管理コストの説明は、それ以前の方式の記録である。
//
// 保存したendは寿命を保持する参照ではなく、照合だけに使う識別情報になった。
// 受け手の木のend情報と一致する場合にのみ、保存したノードを読む経路へ進む。
// 一致しなければ、保存したタグ・世代を使って受け手の木から解決する。
// 保存済みendの参照先は読まない。この制約を表すため、_TieWrap.Endに分け、
// endのアドレスはポインタではなくUIntとして保持するようにした。
// これは任意の古いIndexの失効を完全に判定する仕組みではない。
// 容量保持の全削除後に再挿入すると旧Indexが一致し得る挙動も、実装上許容している。
//
// 一方、内部の生ポインタをCoW後に引き直す処理は、元ノードからタグを読む。
// こちらには複製元の寿命保持が必要であり、KeepingPrevious系とwithExtendedLifetimeで、
// 引き直しが完了するまで元ストレージを保持するよう修正した。Indexの共有参照とは別の問題。
// 残るCoWの所有権移行に関するTSan報告も、撤去した遅延初期化とは別件として扱っている。
//
// 公開Indexの条件付きSendableは維持している。
// IndexRange／IndexRangeExpressionはBoundを型引数とする共通実装へ統合し、
// BoundがSendableの場合に適合させている。標準Rangeへの置き換えは行っていない。
