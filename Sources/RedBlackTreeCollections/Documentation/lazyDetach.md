# lazyDetach の公開方式

## 0. 保証の外にあるもの

通常経路のうち、Swift の言語保証の外にあるのは次の範囲に限られる。

| | 内容 |
| --- | --- |
| 場所 | バッファヘッダーの `_lazyDetach`（参照 1 ワード） |
| 操作 | ロック外の通常ロード 1 つと、ロック内の公開ストア 1 つ |
| 頼っているもの | release fence、読む側のアドレス依存、整列した 1 ワードの読み書き、値が一度だけ変わること |
| 根拠 | 確認した arm64・x86-64 の生成コードと、CPU の順序規則 |
| 見張り | 生成コード検査と、初回取得を競合させる実行検査（6 節） |

この範囲の外にある Index 生成の経路は、ヘッダー全体を巻き込まない。以下では、この囲いの中身（1〜3 節）、言語仕様との関係（4 節）、囲いが壊れる条件（5 節）、見張り（6 節）を順に示す。

## 1. コード

```swift
extension UnsafeMutablePointer where Pointee == UnsafeTreeV2BufferHeader {

  @inlinable
  var lazyDetach: _LazyTie {
    if pointee._lazyDetach == nil {      // ロックなしの通常ロード
      _createLazyDetachLocked()
    }
    return pointee._lazyDetach!
  }

  @usableFromInline
  @inline(never)
  func _createLazyDetachLocked() {
    _lazyDetachLock.withLock { _ in
      if pointee._lazyDetach == nil {    // ロック内で再確認
        let t = _LazyTie.create()
        atomicMemoryFence(ordering: .releasing)
        pointee._lazyDetach = t          // 通常のストアで公開
      }
    }
  }
}
```

Index の生成（`UnsafeTreeV2.index`、`index_or_nil`、`RedBlackTreeSet.___index` など）は、`_buffer.withUnsafeMutablePointerToHeader` で得たヘッダーへのポインタから、この `lazyDetach` を呼ぶ。

ロックは、生成を一度に限るためだけにある。公開済みの参照を読む側はロックを通らない。読む側の速さがこの方式を選んだ理由で、読む側にも acquire を入れる案（c3b9c0684）は CI で `find` が 0.36〜0.43 倍に落ち、取り下げた（63a287938）。

### 囲いを 1 ワードに狭めた経緯

以前は、ヘッダーの `mutating get` と `withMutableHeader` を通して読んでいた。これだと、複数のスレッドが共有ヘッダー全体に、Index の生成のあいだ続く `inout` アクセスを同時に行う。これは Swift の排他アクセスの規則に反し、TSan は「Swift access race」として報告する。コンパイラにも、そのアクセスのあいだヘッダー全体を他の誰も触らないと仮定して最適化する余地を与える。

排他アクセスの規則は、Unsafe Pointer 越しのアクセスにも適用される。動的な検査が行われないだけである（[SE-0176](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0176-enforce-exclusive-access-to-memory.md)）。したがって、ポインタ経由にしても `_lazyDetach` そのものへの非 atomic な読み書きの競合は残る。変わったのは、**競合するアクセスの範囲が、ヘッダー全体への長いアクセスから、参照 1 ワードの読み書きに狭まった**ことである。

共有した Set から 8 スレッドで一斉に Index を作る試験でも、旧経路で出ていたヘッダー全体の access race が消え、公開のストアとロードの data race だけが残った。この観測は上の区別と整合する。

arm64・`-O -wmo` で `RedBlackTreeSet<Int>` の `startIndex`、`index(after:)`、`lowerBound` を比べると、公開済みの参照を読む普段の経路は、ポインタ経由にする前と同じ命令だった。違いは初回生成の分岐だけで、ヘッダーを渡すレジスタが変わり、退避するレジスタが一組減った。ヘッダー側の旧 getter と `mutating` の `index` は `#if false` で残している。

## 2. fence がないと実際に落ちる

fence の役割は、「オブジェクトの初期化」が「参照の公開」より先に他のスレッドへ見えるようにすることにある。

木を含まない抽出コードで、fence の有無だけを変えて比べた（arm64、`-O`、TSan なし）。6 本のワーカーを常駐させ、毎ラウンド新しいストレージに対して一斉に初回取得させる。

| 版 | 実行 | 異常終了 |
| --- | --- | --- |
| fence なし | 300,000 ラウンド × 40 回 | 12 回（SIGSEGV 11、SIGTRAP 1） |
| fence あり | 300,000 ラウンド × 40 回 | 0 回 |

二つのバイナリの命令の差は `dmb ish` 1 行だけだった。コンパイラはどちらでも「初期化 → 公開」の順に命令を並べている。したがって、異常終了の有無を分けたのはこの 1 命令である。

落ちた仕組みについては、CPU がストアの見える順序を入れ替え、他のスレッドが初期化前のオブジェクト（参照カウントを含む）に触れた、という説明がもっとも自然だと考えている。ただし、初期化前の値を実際に観測したわけではなく、クラッシュ時の状態も調べていない。34e442add で直したクラッシュ（TEST-012 A1）が同じ形だったかも、同様に推定である。

fence ありの 0 回は、有限回の観測であり、安全性の証明ではない。

## 3. 囲いの中で頼っているもの

| | 書く側 | 読む側 |
| --- | --- | --- |
| RCU での名前 | `rcu_assign_pointer` | `rcu_dereference` |
| 中身 | 書込みバリア → ポインタのストア | ポインタのロード → その先を読む |
| arm64 の命令 | `strb`（初期化）→ `dmb ish` → `str` | `ldr x8` → `ldrb [x8, #16]` |
| x86-64 の命令 | 追加命令なし（コンパイラ障壁のみ） | 追加命令なし |

読む側に acquire がなくてもよい理由は、ロードした参照を次のロードのアドレスに使っているから（アドレス依存）である。arm64 はアドレス依存のあるロードの順序を守ると規定している。x86-64 はもともとロード同士の順序を入れ替えない。この考え方は [N2153 §5.2](https://www.open-std.org/jtc1/sc22/wg21/docs/papers/2007/n2153.pdf#page=7) に、RCU の例として書かれている。

ほかに、次の二つにも頼っている。

- **参照は整列した 1 ワードで、1 命令で読み書きされる。** 半分だけ読むことはない。
- **共有中、値は `nil` から非 `nil` へ一度だけ変わり、戻らない。** あわせて、`nil` を読んだ側は必ずロックを通り、その後で読み直す。`lazyDetach` は参照を 2 回読みうるが、非 `nil` を読めばそれが公開済みの唯一の参照であり、`nil` を読めばロック経由で公開済みの参照を得る。この二つがそろって正しい結果になる。置き換え（`deinitialize()`）は、一意に所有したバッファでしか起きない。共有中の `removeAll(keepingCapacity:)` は新しいバッファに切り替える。

## 4. 言語仕様との関係

囲いの中の読み書きは、Swift の言語保証からは正当化できない。理由は二つある。

- **普通のアクセスの競合：** ロック外の普通のロードと、ロック内の普通のストアが競合する。[SE-0282](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0282-atomics.md#proposed-solution) は、atomic でないアクセスの競合を原則として未定義・不正としている。`atomicMemoryFence` を加えても、このアクセス自体が atomic 操作になるわけではない。
- **読む側の依存順序：** Swift の `atomicMemoryFence` は C++ の `std::atomic_thread_fence` に対応し（[SE-0410](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0410-atomics.md)）、仕様の文面で順序を保証する相手は atomic 操作である。読む側のアドレス依存に当たる `consume` は、SE-0410 が「まだ採用しない」として将来の課題に回した。LLVM IR の順序指定にも consume はない。C++ の `consume` も、コンパイラが依存の範囲を正確に追えず acquire に格上げされてきた。

したがって、囲いの中が今動くことの根拠は、言語保証ではなく、確認した生成コードとハードウェアの順序規則にある。実装面の裏付けとしては次がある。

- 書く側：`atomicMemoryFence(ordering: .releasing)` の実体は `Builtin.fence_release()` で、LLVM の `fence release` になる。実装者は SE-0410 のレビューで、fence を越える読み書きの並べ替えはコンパイラのレベルでも止めると説明している。
- 読む側：ハードウェアは依存の順序を守り、Linux の RCU のように、コンパイラが依存を壊さないことへの実務上の信頼の上で広く使われている。競合するのは参照 1 ワードの読み書きだけなので、C の素のポインタで書いた RCU（`READ_ONCE` を除く）に近い形である。

TSan はこの公開方式を同期として扱わない。SE-0410 にも「TSan は fence をサポートせず、fence で守られたデータに誤検出を出すことがある」とある。ただし、通常経路の lazyDetach で出る TSan 警告をこの誤検出と分類するかは別の判断で、この文書の根拠だけでは決めない。上のとおり、言語の規則の上ではこの箇所は競合である。

## 5. 囲いが壊れる条件

### コンパイラ・CPU（可能性は低い）

1. コンパイラが、公開のストアを fence より前へ移す。実装者の説明と逆の挙動で、fence を使う既存コードが広く壊れる。
2. コンパイラが、64 ビットのポインタのストアを分割する。
3. コンパイラが、ロードした参照への依存を断ち切る（値を推測して、別の経路で求めた同じ値に置き換えるなど）。作成直後のオブジェクトのアドレスを、コンパイラが事前に知る方法はない。
4. 依存ロードの順序を守らない CPU で動く。歴史上は Alpha だけで、Swift は対象にしていない。

ロードを 2 回読む、1 回にまとめる、といった変換は、3 節の二つの前提（一度だけ変わる、`nil` ならロック経由で読み直す）が保たれる限り壊れない。初回公開前の `nil` を、ロックを通らずに使い続けるような変換までは、この前提では否定できない。今の `lazyDetach` は `nil` を読むと `@inline(never)` のロック関数を呼び、その後で読み直す形になっている。

ランタイムについては、意味論と機械語上の性質を分けて考える。

- **意味論：** `swift_allocObject` が初期化するのは、オブジェクトのヘッダー（型情報と参照カウント）である。これは戻る前に済み、ランタイムの約束として変わる可能性は低い。`isDetached` などの格納プロパティは、戻った後に呼び出し側のコードが書く（arm64 の `strb wzr, [x0, #16]`）。どちらも fence より前に起きる。
- **機械語上の性質：** `swift_retain` が、渡された参照を基点にしたアドレスだけで参照カウントを読み書きし、アドレス依存を保つこと。これは macOS 27.2.1 の `libswiftCore.dylib` で確認した性質で、ABI が約束しているわけではない。フックやオーバーフロー時の経路は確認していない。

注意点は、`lazyDetach` が `@inlinable`、`atomicMemoryFence` が `@_alwaysEmitIntoClient` であること。どちらも利用者のコンパイラでコンパイルされ、利用者のバイナリに入る。うちの CI が見ているコンパイラとは限らない。

### 人の変更（現実の危険）

2 節の対照実験のとおり、公開順序が崩れると実際に落ちる。次の変更は、囲いの中を壊すか、囲いを広げる。

- 公開の後に初期化を足す（`_LazyTie` に欄を増やし、`_lazyDetach = t` の後で設定するなど）。
- リファクタリングで fence の位置がずれる、または消える。
- 共有中に `_lazyDetach` を書き換える経路を増やし、「一度だけ変わり、戻らない」前提を崩す。
- Index の生成を、再び `withMutableHeader` やヘッダーの `mutating` メソッド経由に戻す。競合の範囲がヘッダー全体に戻る。

## 6. 見張り

- `LazyDetachPublicationCodegenTests`：生成コードで、初期化 → 書込みバリア → 公開の順序と、読む側のアドレス依存を検査する。
- `LazyDetachPublicationTests`：実物の Set で初回の Index 取得を並列に行い、同じ参照と初期値を得ることを検査する。
- `Tests/LazyDetachPublicationChecks`：抽出コードの生成コード検査と、競合させた初回取得の実行検査。

検出できる範囲には限りがある。

- arm64 の命令検査は、`dmb ish` の位置ずれ・消失と、読む側のアドレス依存の崩れを拾える。
- x86-64 では fence のあり・なしで実行命令が同じなので、命令検査では fence の消失を拾えない。
- 実行検査は、崩れがあっても必ず検出できるわけではない（2 節の対照実験でも、fence なしで落ちたのは 40 回中 12 回）。
- 抽出コードを使う検査は、本体を変えたときに抽出を合わせて更新しないと見逃す。`_createLazyDetachLocked` と `lazyDetach` を変えるときは、検査側も見直す。

**現状の注意：** `LazyDetachPublicationCodegenTests` と `Tests/LazyDetachPublicationChecks` は、ポインタ経由にする前のヘッダーの `mutating get` を前提にしている。前者は、無効化した旧 getter を呼び、公開先のレジスタを `x20` と決め打ちしているので、ポインタ経由の今の本体に合わせて更新が必要である。後者の抽出コードも旧来の `mutating get` の形のままである。

通常経路で不都合がある場合は、`ENABLE_EXPERIMENTAL_TSAN_SAFE` を有効にすると、Atomic で取得する実験経路に切り替わる。
