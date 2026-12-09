# lazyDetach の遅延初期化と参照の公開

**Apple Swift 6.4.2・`-O` で確認した抽出コードでは、arm64 と x86-64 のどちらでも、公開された参照を通じて初期化済みの値を読める。** ここでいう「公開」とは、初期化を終えた `_LazyTie` の参照を、別スレッドから読めるようにバッファヘッダーへ格納することを指す。

| 確認項目 | arm64 | Intel x86-64 |
| --- | --- | --- |
| 初期化の書込み → 参照の公開 | `dmb ish` で順序づける | CPU が通常のストア同士の順序を保つ |
| 参照の取得 → 初期値の読取り | 取得した参照を次のロードのアドレスに使う | CPU が通常のロード同士の順序を保つ |
| release fence による追加命令 | 初回生成時に 1 命令 | 0 命令 |
| 公開済みの参照を読む通常経路 | ロック・明示的な acquire 命令なし | ロック・明示的なフェンス命令なし |

この結論は、確認した命令列と、読取り中に参照を置換・回収しないという寿命条件に基づく。以下では、ライブラリ本体で確認した所有権の扱いと、抽出コードで確認した命令列を分けて示す。

## 1. 採用している方式

通常経路の `lazyDetach` は、Index の生成に必要な `_LazyTie` を初回だけ生成する。複数のスレッドが同時に `nil` を読んでも、ロックを取得した後にもう一度確認するため、同じバッファに対して初期化するのは最初の一つだけになる。

```swift
@inlinable
var lazyDetach: _LazyTie {
  mutating get {
    if _lazyDetach == nil {
      _createLazyDetachLocked()
    }
    return _lazyDetach!
  }
}

@usableFromInline
@inline(never)
mutating func _createLazyDetachLocked() {
  _lazyDetachLock.withLock { _ in
    if _lazyDetach == nil {
      let t = _LazyTie.create()
      atomicMemoryFence(ordering: .releasing)
      _lazyDetach = t
    }
  }
}
```

ロックは生成を一度に限る役割を持つ。公開済みの参照を取得した読取り側はロックを通らないため、初期化の結果が見えることは別に説明する必要がある。

この設計は [N2153 §5.2「Hash Tables With Lockless Readers」](https://www.open-std.org/jtc1/sc22/wg21/docs/papers/2007/n2153.pdf#page=7) にある `rcu_assign_pointer` と `rcu_dereference` の公開・読取りの構成に対応する。RCU のうち参照の公開に関する考え方を用い、寿命はバッファの所有関係で管理する。

## 2. なぜ初期値を読めるか

抽出コードの参照格納先は 8 バイト境界に整列した 1 ワードである。対象 CPU でこの参照を不可分に読み書きし、共有中の変化を `nil` から公開済みの参照への一度に限ると、読取り側はそのどちらかを取得する。

- **`nil` を読んだ場合**はロック内で再確認する。別のスレッドがすでに公開していれば、その参照を使う。
- **非 `nil` を読んだ場合**は、その参照からオブジェクトにアクセスする。このとき、書く側で「初期化 → 公開」、読む側で「参照の取得 → 参照先の読取り」の順序が保たれていれば、公開前の古いメモリ内容を初期値として読むことはない。

参照の不可分性は、ポインタの一部だけを読み取ることを防ぐ。参照先の初期化まで観測できる根拠は、次に示す両側のメモリアクセスの順序にある。

## 3. arm64 の生成コード

### 書込み側

`LazyDetachProbe-O-arm64.s` 143–146 行では、ロック内の再確認を通過した後、次の順に実行する。

```asm
bl    _swift_allocObject
strb  wzr, [x0, #16]    ; isDetached を false に初期化
dmb   ish               ; 初期化を公開より前に順序づける
str   x0, [x20]         ; 参照を公開
```

fence を除いた対照版とアセンブリ全文を比較すると、差分はこの `dmb ish` の 1 命令だけだった。

### 読取り側で実際に実行される経路

`DispatchQueue.concurrentPerform` に渡されるクロージャでは、最適化によって getter がインライン化され、`swift_retain` を経由せずに `isDetached` を読む。同ファイル 1852–1860 行の命令列を、呼出し先の表記を短縮して示す。

```asm
ldr   x8, [x20, #16]!   ; 参照を取得
cbnz  x8, LBB49_2
bl    createLocked      ; nil の場合だけロック内で再確認
ldr   x8, [x20]         ; ロック経由後に参照を取得
cbz   x8, LBB49_5
LBB49_2:
ldrb  w8, [x8, #16]     ; 取得した参照を基点に isDetached を読む
tbnz  w8, #0, LBB49_4
```

**どちらの経路でも、`ldr` で取得した `x8` が `ldrb` のアドレス計算にそのまま使われる。** 非 nil 判定は制御依存であり、ここで順序を保証するのは `[x8, #16]` のアドレス依存である。[Armv8-A Memory Model Guide「Address dependencies」](https://developer.arm.com/-/media/Arm%20Developer%20Community/PDF/Learn%20the%20Architecture/Armv8-A%20memory%20model%20guide.pdf#page=15) に従い、CPU はこの順序を保つ。

なお、プローブのソースには `get()` が 2 回と `first === second` の検査がある。最適化後の通常経路では参照のロードは 1 回で、同一性を比較する命令もない。このバイナリで直接検査しているのは、取得した参照から読んだ `isDetached` が `false` であることだ。

### 単独の getter と参照カウント

単独で出力された getter（108–122 行）は、参照を `x0` にロードし、そのまま `_swift_retain` へ末尾分岐する。macOS 27.2.1 の `libswiftCore.dylib` で確認した通常経路の主要命令は次のとおり。

```asm
and   x16, x0, #0xffffffffffffff8
add   x8, x16, #8
ldr   x2, [x16, #8]
cas   x1, x3, [x8]
```

参照カウントのロードと更新のアドレスはいずれも `x0` に依存し、通常の成功経路では `x0` を維持して戻る。フックやオーバーフロー時の経路は未確認である。上記の並列クロージャでは、このランタイム呼出し自体が省略されている。

## 4. Intel x86-64 の生成コード

同じ抽出コードを `x86_64-apple-macosx15.0` 向けにクロスコンパイルした。通常の書戻しキャッシュ対象メモリでは、Intel 64 はストア同士とロード同士の順序をそれぞれ保つ。この公開方式で必要な二つの順序は、通常のロードとストアで満たせる。[Intel SDM, Vol. 3A §11.2.3.2](https://cdrdv2-public.intel.com/874240/325462-090-sdm-vol-1-2abcd-3abcd-4.pdf#page=3453)

```asm
; 書込み側
movb  $0, 16(%rax)      ; isDetached を false に初期化
##MEMBARRIER
movq  %rax, (%r13)      ; 参照を公開

; 読取り側の通常経路
movq  16(%r13), %rax    ; 参照を取得
testq %rax, %rax
jne   LBB49_2
; nil の場合の処理を省略
LBB49_2:
cmpb  $0, 16(%rax)      ; isDetached を読み、false と比較
```

`##MEMBARRIER` はコンパイラバリアを示すコメントで、CPU が実行する命令は生成されない。fence あり・なしのアセンブリ全文の差分はこのコメントだけで、アセンブル後のオブジェクトファイルはバイト単位で一致した。

したがって、**このビルドでは release fence をソースに残しても、x86-64 の実行命令は増えない。** 他の最適化条件でも fence を削除できることまでは示していない。Intel 実機での並列試験は行っていない。

## 5. 共有中の参照と寿命

本体の `UnsafeTreeV2BufferHeader.deinitialize()` は、既存の `_lazyDetach` があれば `release()` を呼び、新しい参照に置き換える。このため、共有中のバッファに対してこの処理が走るかどうかが重要になる。

Set・MultiSet・Dictionary・MultiMap の 4 型で、`removeAll(keepingCapacity:)` は次の共通分岐を持つ。

| 容量を保持 | バッファの状態 | 処理 |
| --- | --- | --- |
| する | 空 | 何もしない |
| する | 非空・一意 | 既存バッファを `deinitialize()` し、生成済みの参照を置換する |
| する | 非空・共有 | 元と同じ容量を要求して、新しい空バッファに切り替える |
| しない | 任意 | 空バッファに切り替える |

`isUnique()` は `_buffer.isUniqueReference()` でバッファ自体の一意性を判定する。**共有時は旧バッファの内容を複製する必要もなく、旧ヘッダーの参照を置換しない。** 読取り側が旧バッファを保持している間、そのバッファが公開済みの参照を保持する。これが、参照の取得から retain や内容の読取りまでの寿命を支える。

確認対象は `swift-ac-collections` のリビジョン `b6960276a`。以下の行番号は `Sources/RedBlackTreeCollections/` を基準とする。

| 確認箇所 | ファイルと行 |
| --- | --- |
| 初回公開・置換 | `Implements/UnsafeTreeV2/Buffer/UnsafeTreeV2+BufferHeader.swift` 191–222 |
| バッファの一意性 | `Implements/UnsafeTreeV2/UnsafeTreeV2+CopyOnWrite.swift` 26–28 |
| 4 型の `removeAll` | `RedBlackTreeSet.swift` 469、`RedBlackTreeMultiSet.swift` 466、`RedBlackTreeDictionary.swift` 581、`RedBlackTreeMultiMap.swift` 504 |

空バッファのシングルトンは生成中に `_emptyLazyDetach` を設定する。別経路の LRU と `ENABLE_EXPERIMENTAL_TSAN_SAFE` を有効にした実験実装は、今回の通常経路の対象外とする。

## 6. 対照実験と証拠の範囲

Claude から、本体の Release 生成コードでも同じ公開順序を確認したとの報告がある。あわせて報告された抽出プローブの対照実験は次のとおり。

| 条件 | 1 回あたりのラウンド数 | 実行回数 | 異常終了した実行回数 |
| --- | ---: | ---: | ---: |
| fence なし | 300,000 | 40 | 12 |
| fence あり | 300,000 | 40 | 0 |

この結果は書込みバリアの効果と整合する。異常終了の内訳、実験時のバイナリ、同期・寿命管理、実行ログの独立検収は完了していない。表の数字は報告値であり、12 回の原因の特定や、異常終了が 0 回だったことによる安全性の証明には使っていない。

## 7. 保証範囲と再確認の条件

保証の対象は、**公開された参照を通じて初期化時の書込みを観測できること**である。成立には次の条件が必要になる。

1. 参照を整列した 1 ワードとして不可分に読み書きする。
2. 初期化の書込みが参照の公開より先に観測される。
3. 参照の取得と参照先の読取りの順序を CPU が保つ。arm64 でアドレス依存に頼る経路では、実際のアクセスまで依存が続く。
4. 読取り側がバッファを保持し、共有中に公開済みの参照を置換・回収しない。

Swift の通常の参照アクセスに `atomicMemoryFence` を加えても、そのアクセス自体が Swift の atomic 操作になるわけではない。[SE-0410](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0410-atomics.md) は fence を提供するが `consume` を採用しておらず、[SE-0282](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0282-atomics.md) もこのアドレス依存を言語上の同期として規定していない。Swift のソースだけから、競合する通常アクセスや重複する `mutating` アクセスの正当性を導くことはできない。

コンパイラ、最適化設定、対象 CPU、ランタイムが変わった場合は、該当する条件を再確認する。このうち公開順序と読取りのアドレス依存には、次の自動検査を追加した。

- `LazyDetachPublicationCodegenTests`：製品ソースに読取り関数を追加して `-O -wmo` で再コンパイルし、初期化から参照公開までの命令順序と、取得した参照から Bool を読むまでのアドレス依存を検査する。arm64 では書込みバリアも確認する。
- `LazyDetachPublicationTests`：実物の Set で初回の Index 取得を並列に行い、同じ参照と初期値を取得できることを検査する。

既存 CI の `NORMAL_RELEASE_TEST` で有効になり、Linux x86_64 も検査対象になる。追加時点では CI の実行結果は未確認である。未知の命令列は再確認を求めるために失敗とし、それだけで成立条件の破綻とは断定しない。

命令検査は追加した読取り関数の生成結果を対象とする。SwiftPM が生成する製品バイナリの全呼出し経路や、ランタイム内の ARC 経路まで自動検査するものではない。実行検査の成功も、有限回の観測結果として扱う。

公開後の同期されていない書換え、読取り中の参照の置換・回収、コンテナ全体の任意の並行操作は対象外である。TSan の警告はソース上の競合を調べる手掛かりとして扱う。警告だけで対象 CPU 上の公開順序が崩れるとは判断せず、fence があることだけで誤検出とも判断しない。

通常経路の利用で不都合や問題がある場合は、`ENABLE_EXPERIMENTAL_TSAN_SAFE` を有効にして実験経路を使用してください。
