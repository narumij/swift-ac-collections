# unsafeLazyDetach の公開方式（fence 版）

> 旧 V2 の fence 版の記録。以下のビルド指定と検証手順は切替を廃止する前のもの。

**単一スレッドでの利用を前提とする。** 同じバッファを共有する木から複数スレッドが初めて Index を取得すると、読み取りだけでも競合しうる。木本体、View、Iterator、Index、IndexRange、IndexRangeExpression はこの構成では `Sendable` に適合しない。

従来の fence 版は次の指定で有効になる。通常のビルドには [既定版の lazyDetach](lazyDetach.md) を使う。

```sh
swift build -c release -Xswiftc -DENABLE_UNSAFE_LAZY_DETACH
```

Index は木のバッファと同じ [`_LazyTie`](../Implements/RawBuffer/_LazyTie.swift) を保持する。これにより、ノードの寿命を延ばさずに元のバッファとの対応を調べられる。初回生成は共通のロックで直列化するが、公開済みの参照はロックを取らずに読む。

以下は [実装](../Implements/UnsafeTreeV2/Buffer/UnsafeMutablePointer+BufferHeader.swift) の成立条件を調べた記録である。並行試験は Swift の言語保証から外れる箇所を調べるために行った。実機で期待どおりに動いても、8 節の二つの問題が残る。

## 1. fence 版のコード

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

### ポインタ経由にした理由

以前は、ヘッダーの `mutating get` と `withMutableHeader` を通して読んでいた。これだと、複数のスレッドが共有ヘッダー全体に、Index の生成のあいだ続く `inout` アクセスを同時に行う。これは Swift の排他アクセスの規則に反し、TSan は「Swift access race」として報告する。コンパイラにも、そのアクセスのあいだヘッダー全体を他の誰も触らないと仮定して最適化する余地を与える。

排他アクセスの規則は、Unsafe Pointer 越しのアクセスにも適用される。動的な検査が行われないだけである（[SE-0176](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0176-enforce-exclusive-access-to-memory.md)）。したがって、ポインタ経由にしても `_lazyDetach` そのものへの非 atomic な読み書きの競合は残る。変わったのは、**競合するアクセスの範囲が、ヘッダー全体への長いアクセスから、参照 1 ワードの読み書きに狭まった**ことである。

共有した Set から 8 スレッドで一斉に Index を作る試験でも、旧経路で出ていたヘッダー全体の access race が消え、公開のストアとロードの data race だけが残った。この観測は上の区別と整合する。

arm64・`-O -wmo` で `RedBlackTreeSet<Int>` の `startIndex`、`index(after:)`、`lowerBound` を比べると、公開済みの参照を読む普段の経路は、ポインタ経由にする前と同じ命令だった。違いは初回生成の分岐だけで、ヘッダーを渡すレジスタが変わり、退避するレジスタが一組減った。ヘッダー側の旧 getter と `mutating` の `index` は削除した。

## 2. fence を外した対照実験

fence の役割は、「オブジェクトの初期化」が「参照の公開」より先に他のスレッドへ見えるようにすることにある。

木を含まない抽出コードで、fence の有無だけを変えて比べた（arm64、`-O`、TSan なし）。6 本のワーカーを常駐させ、毎ラウンド新しいストレージに対して一斉に初回取得させる。

| 版 | 実行 | 異常終了 |
| --- | --- | --- |
| fence なし | 300,000 ラウンド × 40 回 | 12 回（SIGSEGV 11、SIGTRAP 1） |
| fence あり | 300,000 ラウンド × 40 回 | 0 回 |

二つのバイナリの命令の差は `dmb ish` 1 行だけだった。コンパイラはどちらでも「初期化 → 公開」の順に命令を並べている。この試験では、異常終了はその命令を外した場合にだけ観測した。

落ちた仕組みについては、CPU がストアの見える順序を入れ替え、他のスレッドが初期化前のオブジェクト（参照カウントを含む）に触れた、という説明がもっとも自然だと考えている。ただし、初期化前の値を実際に観測したわけではなく、クラッシュ時の状態も調べていない。34e442add で直したクラッシュ（TEST-012 A1）が同じ形だったかも、同様に推定である。

fence ありの 0 回は、有限回の観測であり、安全性の証明ではない。

## 3. 何に頼っているか

| | 書く側 | 読む側 |
| --- | --- | --- |
| RCU で役割が近い操作 | `rcu_assign_pointer` | `rcu_dereference` |
| 中身 | 書込みバリア → ポインタのストア | ポインタのロード → その先を読む |
| arm64 の命令 | `strb`（初期化）→ `dmb ish` → `str` | `ldr x8` → `ldrb [x8, #16]` |
| x86-64 の命令 | 追加命令なし（コンパイラ障壁のみ） | 追加命令なし |

確認した機械語では、読み側がロードした参照を次のロードのアドレスに使っている（アドレス依存）。arm64 はアドレス依存のあるロードの順序を守ると規定している。x86-64 はもともとロード同士の順序を入れ替えない。この考え方は [N2153 §5.2](https://www.open-std.org/jtc1/sc22/wg21/docs/papers/2007/n2153.pdf#page=7) に、RCU の例として書かれている。

ほかに、次の二つにも頼っている。

- **参照は整列した 1 ワードで、1 命令で読み書きされる。** 半分だけ読むことはない。
- **共有中、値は `nil` から非 `nil` へ一度だけ変わり、戻らない。** あわせて、`nil` を読んだ側は必ずロックを通り、その後で読み直す。getter は参照を 2 回読みうるが、非 `nil` を読めばそれが公開済みの唯一の参照であり、`nil` を読めばロック経由で公開済みの参照を得る。この二つがそろって正しい結果になる。置き換え（`deinitialize()`）は、一意に所有したバッファでしか起きない。共有中の `removeAll(keepingCapacity:)` は新しいバッファに切り替える。

## 4. 言語仕様との関係

この方式の成立は、Swift の言語保証からは導けない。1 節のとおり、ポインタ経由にして競合の範囲をヘッダー全体から参照 1 ワードに狭めたが、次の二つが残る。

- **普通のアクセスの競合：** ここでは、ロック外の普通のロードと、ロック内の普通のストアが競合する。[SE-0282](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0282-atomics.md#proposed-solution) は、atomic でないアクセスの競合を原則として未定義・不正としている。`atomicMemoryFence` を加えても、このアクセス自体が atomic 操作になるわけではない。
- **読む側の依存順序：** Swift の `atomicMemoryFence` は C++ の `std::atomic_thread_fence` に対応し（[SE-0410](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0410-atomics.md)）、仕様の文面で順序を保証する相手は atomic 操作である。読む側のアドレス依存に当たる `consume` は、SE-0410 が「まだ採用しない」として将来の課題に回した。LLVM IR の順序指定にも consume はない。C++ の `consume` も、コンパイラが依存の範囲を正確に追えず acquire に格上げされてきた。

したがって、この方式が今動くことの根拠は、言語保証ではなく、確認した生成コードとハードウェアの順序規則にある。実装面の裏付けとしては次がある。

- 書く側：`atomicMemoryFence(ordering: .releasing)` の実体は `Builtin.fence_release()` で、LLVM の `fence release` になる。実装者は SE-0410 のレビューで、fence を越える読み書きの並べ替えはコンパイラのレベルでも止めると説明している。
- 読む側：ハードウェアは依存の順序を守り、Linux の RCU のように、コンパイラが依存を壊さないことへの実務上の信頼の上で広く使われている。ポインタ経由にしたことで、競合するのは参照 1 ワードの読み書きだけになり、C の素のポインタで書いた RCU（`READ_ONCE` を除く）に近い形になった。

TSan はこの公開方式を同期として扱わない。SE-0410 にも「TSan は fence をサポートせず、fence で守られたデータに誤検出を出すことがある」とある。ただし、fence 版の `lazyDetach` で出る TSan 警告をこの誤検出と分類するかは別の判断で、この文書の根拠だけでは決めない。上のとおり、言語の規則の上ではこの箇所は競合である。

## 5. 何が起きれば壊れるか

### コンパイラと CPU に関する仮定

1. コンパイラが、公開のストアを fence より前へ移す。実装者の説明と逆の挙動で、fence を使う既存コードが広く壊れる。
2. コンパイラが、64 ビットのポインタのストアを分割する。
3. コンパイラが、ロードした参照への依存を断ち切る（値を推測して、別の経路で求めた同じ値に置き換えるなど）。作成直後のオブジェクトのアドレスを、コンパイラが事前に知る方法はない。
4. 依存ロードの順序を守らない CPU で動く。歴史上は Alpha だけで、Swift は対象にしていない。

ロードを 2 回読む、1 回にまとめる、といった変換は、3 節の二つの前提（一度だけ変わる、`nil` ならロック経由で読み直す）が保たれる限り壊れない。初回公開前の `nil` を、ロックを通らずに使い続けるような変換までは、この前提では否定できない。今の `lazyDetach` は `nil` を読むと `@inline(never)` のロック関数を呼び、その後で読み直す形になっている。

ランタイムについては、意味論と機械語上の性質を分けて考える。

- **意味論：** `swift_allocObject` が初期化するのは、オブジェクトのヘッダー（型情報と参照カウント）である。これは戻る前に済み、ランタイムの約束として変わる可能性は低い。`isDetached` などの格納プロパティは、戻った後に呼び出し側のコードが書く（arm64 の `strb wzr, [x0, #16]`）。どちらも fence より前に起きる。
- **機械語上の性質：** `swift_retain` が、渡された参照を基点にしたアドレスだけで参照カウントを読み書きし、アドレス依存を保つこと。これは macOS 27.2.1 の `libswiftCore.dylib` で確認した性質で、ABI が約束しているわけではない。フックやオーバーフロー時の経路は確認していない。

注意点は、コンパイルする場所とコンパイラである。読む側の `lazyDetach` は `@inlinable` で、利用者のモジュールに展開されうる。fence を含む `_createLazyDetachLocked` は `@usableFromInline`・`@inline(never)` で、ライブラリのモジュール側でコンパイルされる。どちらにしても、SwiftPM のソース依存として使われる場合は、ライブラリ全体が利用者のツールチェーンでコンパイルされる。うちの CI が見ているコンパイラとは限らない。

### 変更するときに保つ条件

2 節の対照実験のとおり、公開順序が崩れると実際に落ちる。この周辺を変えるときは、次の形を保つ。

- `_LazyTie` の初期化は、すべて fence より前に済ませる。欄を増やしたときも、`_lazyDetach = t` の後で設定しない。
- fence は、初期化と公開のあいだに置く。
- 共有中の `_lazyDetach` は、`nil` から非 `nil` へ一度だけ変わる形を保つ。書き換える経路を足すときは、一意に所有したバッファに限る。
- Index の生成は、ヘッダーへのポインタ経由で行う。`withMutableHeader` やヘッダーの `mutating` メソッド経由にすると、競合の範囲がヘッダー全体に戻る。

## 6. 壊れる可能性についての考察

以下は、調査時の生成コードが今後も維持されるかについての考察である。並行利用の可否は 4 節の言語仕様に基づいて判断する。

**順序を守っているのは CPU である。** Linux カーネルのメモリモデル（LKMM）は、カーネルのコードを書くための約束事で、ユーザー空間のプログラムに何かを保証するものではない。実際に順序を守っているのは CPU で、Linux はその規則の上に書き方を決めている。macOS と iOS も同じで、Apple Silicon には Arm の「アドレス依存のあるロードの順序を守る」規則が、Intel Mac には x86-64 の規則がそのまま当てはまる。OS はこの順序に関わらない。2 節の対照実験も macOS の Apple Silicon 上で行った。

**書く側が壊れるには、fence の扱いが変わる必要がある。** fence を越えて普通のストアを動かさないことは、SE-0410 の実装者がレビューで説明している挙動である。これを変えると、fence と普通のアクセスを組み合わせた既存コードが広く壊れる。

**読む側では、依存を失う変換が問題になる。** Linux の [`rcu_dereference` の文書](https://www.kernel.org/doc/html/latest/RCU/rcu_dereference.html) は、「今のコンパイラはアドレス依存もデータ依存も考慮しない」と明記し、値の推測や再ロードなど、依存を失わせる変換を避ける書き方を挙げている。Linux では `rcu_dereference()` の `volatile` キャストでこれを防いでいる。Swift には `volatile` がないので、この防ぎ方は使えない。そのうち、既知の値への置き換えについては、`lazyDetach` では起こりにくい理由がある。参照は他のスレッドが作った直後のオブジェクトで、コンパイラが事前に値を知る方法がない。再ロードについては、3 節の前提（一度だけ変わる、`nil` ならロック経由で読み直す）の範囲で正しさが保たれる。これで依存を失う変換をすべて否定できたわけではない。同じ文書は、`NULL` との比較は安全で、比べたあと参照外ししないポインタ同士の比較も安全だとしている。`lazyDetach` の比較は `nil` との比較だけで、Index の照合（`UnsafeTreeV2.approves`）は参照外しをしない同一性の比較である。

**Linux との比較には限界がある。** Clang と Swift はともに LLVM を使うが、Linux の保護されたロードと Swift の通常のロードでは、最適化に与える条件が違う。Swift 独自の最適化もある。ポインタ経由にして共有ヘッダー全体への排他アクセスを避けても、参照 1 ワードの競合は残る。

## 7. 実行時の検査

fence 版では、`EtcTests.test_concurrentFirstIndexReadsObserveSameInitializedReference` で複数スレッドが同時に最初の Index を取得したとき、全員が同じ参照と初期化済みの値を観測することを確認する。有限回の実行では競合を見逃しうる。生成コードの公開順序とアドレス依存は自動検査していない。

```sh
swift test -c release --traits NORMAL_RELEASE_TEST -Xswiftc -DENABLE_UNSAFE_LAZY_DETACH --filter EtcTests
```

## 8. fence 版に残る課題

確認した arm64 の生成コードでは、`ldr` で取得した参照を使って、その参照先を読み取っている。期待どおりの命令列が得られているが、fence 版には Swift の言語仕様上、次の二点が残る。

- 参照 1 ワードの読み書きが非 atomic で、ロック外の読み取りとロック内の書き込みが競合する。
- 読み側のアドレス依存が最適化後も保たれ、参照先の初期化結果が読み手に見えることを Swift は保証していない。

<!-- これを仕上げたかったが、あと一歩が遠く、保証には至らなかった -->
