# lazyDetach の公開方式

**既定は TSAN_SAFE 版（9 節）**。初回の Index 生成時に木ごとのロック内で参照を初期化し、atomic な `ready` を通じて release/acquire で公開する。以前の実験用フラグは不要になった。

従来の fence 版を選ぶには `swift build -c release -Xswiftc -DENABLE_UNSAFE_LAZY_DETACH` を使う。**共有バッファから複数スレッドで初めて Index を取得すると、読み取りだけでも競合しうる。** 単一スレッドでの利用を想定し、この構成では木本体とその View、Iterator、Index、IndexRange、IndexRangeExpression は `Sendable` に適合しない。

1〜6 節と 8 節では、この fence 版を扱う。fence 版の `lazyDetach` は、ロックなしで読める参照を、release fence 1 本だけで公開している。これは Linux カーネルの RCU と同じ型の公開方式で、確認した arm64 と x86-64 の生成コードとハードウェアの順序規則の上では成り立つ。一方、この方式の成立を Swift の言語保証から導くことはできない。この文書では、なぜ fence が要るのか、何に頼っているのか、何が起きれば壊れるのかを順に示す。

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

## 3. 何に頼っているか

| | 書く側 | 読む側 |
| --- | --- | --- |
| RCU での名前 | `rcu_assign_pointer` | `rcu_dereference` |
| 中身 | 書込みバリア → ポインタのストア | ポインタのロード → その先を読む |
| arm64 の命令 | `strb`（初期化）→ `dmb ish` → `str` | `ldr x8` → `ldrb [x8, #16]` |
| x86-64 の命令 | 追加命令なし（コンパイラ障壁のみ） | 追加命令なし |

読む側に acquire がなくてもよい理由は、ロードした参照を次のロードのアドレスに使っているから（アドレス依存）である。arm64 はアドレス依存のあるロードの順序を守ると規定している。x86-64 はもともとロード同士の順序を入れ替えない。この考え方は [N2153 §5.2](https://www.open-std.org/jtc1/sc22/wg21/docs/papers/2007/n2153.pdf#page=7) に、RCU の例として書かれている。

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

### コンパイラ・CPU（可能性は低い）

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

今の形のままなら、コンパイラやランタイムの変化で壊れる可能性はかなり低いと考える。ただし、これは見積りであり証明ではない。

**順序を守っているのは CPU である。** Linux カーネルのメモリモデル（LKMM）は、カーネルのコードを書くための約束事で、ユーザー空間のプログラムに何かを保証するものではない。実際に順序を守っているのは CPU で、Linux はその規則の上に書き方を決めている。macOS と iOS も同じで、Apple Silicon には Arm の「アドレス依存のあるロードの順序を守る」規則が、Intel Mac には x86-64 の規則がそのまま当てはまる。OS はこの順序に関わらない。2 節の対照実験も macOS の Apple Silicon 上で行った。

**書く側が壊れるには、fence の扱いが変わる必要がある。** fence を越えて普通のストアを動かさないことは、SE-0410 の実装者がレビューで説明している挙動である。これを変えると、fence と普通のアクセスを組み合わせた既存コードが広く壊れる。

**読む側では、依存を失う変換が問題になる。** Linux の [`rcu_dereference` の文書](https://www.kernel.org/doc/html/latest/RCU/rcu_dereference.html) は、「今のコンパイラはアドレス依存もデータ依存も考慮しない」と明記し、値の推測や再ロードなど、依存を失わせる変換を避ける書き方を挙げている。Linux では `rcu_dereference()` の `volatile` キャストでこれを防いでいる。Swift には `volatile` がないので、この防ぎ方は使えない。そのうち、既知の値への置き換えについては、`lazyDetach` では起こりにくい理由がある。参照は他のスレッドが作った直後のオブジェクトで、コンパイラが事前に値を知る方法がない。再ロードについては、3 節の前提（一度だけ変わる、`nil` ならロック経由で読み直す）の範囲で正しさが保たれる。これで依存を失う変換をすべて否定できたわけではない。同じ文書は、`NULL` との比較は安全で、比べたあと参照外ししないポインタ同士の比較も安全だとしている。`lazyDetach` の比較は `nil` との比較だけで、Index の照合（`UnsafeTreeV2.approves`）は参照外しをしない同一性の比較である。

**LLVM の層には、外からの圧力がかかっている。** Swift の生成コードは最終的に LLVM が作る。Linux カーネルは Clang（LLVM）でのビルドも正式に扱っているので、LLVM が依存の順序を壊す最適化を入れれば、カーネル側で問題になる。ただし、カーネルは `volatile` に守られたロードを使っており、うちの素のロードと完全に同じ条件ではない。

**Swift 独自の層には、その圧力が届かない。** Swift のフロントエンドとその最適化は、カーネルの圧力の外にある。Index の生成をポインタ経由にしたことで、この層がコンパイラに与える仮定は、ヘッダー全体から参照 1 ワードの一瞬のアクセスに縮んでいる。

**fence 版は Swift の規則の上では競合を含む。** 確認した環境での動作は、次の条件に依存している。

- 順序を守るのは CPU で、Arm と x86-64 のアーキテクチャ規則として定められている。OS や言語には左右されない。
- 書く側の fence は、Swift の実装者がコンパイラのレベルでも並べ替えを止めると説明している。
- LLVM の層は Linux カーネルと共有しており、依存順序を壊す変更には外の目がある。
- 言語の外に出ている範囲は、参照 1 ワードのロード 1 つとストア 1 つに絞ってある。

## 7. 実行時の検査

既定では、4 型の `*_98_ConcurrencyTests.swift` で共有した木の並行走査と、コピーを変更しても共有元が保たれることを確かめる。CI では Thread Sanitizer を併用する。検索ループの ARC が省かれるかどうかは、別途、最適化後の呼び出し側で確認する。

```sh
swift test --sanitize thread --build-system native --filter ConcurrencyTests
```

fence 版では、`EtcTests.test_concurrentFirstIndexReadsObserveSameInitializedReference` で複数スレッドが同時に最初の Index を取得したとき、全員が同じ参照と初期化済みの値を観測することを確認する。有限回の実行では競合を見逃しうる。生成コードの公開順序とアドレス依存は自動検査していない。

```sh
swift test -c release --traits NORMAL_RELEASE_TEST -Xswiftc -DENABLE_UNSAFE_LAZY_DETACH --filter EtcTests
```

## 8. fence 版に残る課題

確認した arm64 の生成コードでは、`ldr` で取得した参照を使って、その参照先を読み取っている。期待どおりの命令列が得られているが、fence 版には Swift の言語仕様上、次の二点が残る。

- 参照 1 ワードの読み書きが非 atomic で、ロック外の読み取りとロック内の書き込みが競合する。
- 読み側のアドレス依存が最適化後も保たれ、参照先の初期化結果が読み手に見えることを Swift は保証していない。

## 9. TSAN_SAFE 版を既定にした経緯

1 節で触れた性能低下から、読み側に acquire を入れる方式は一度取り下げた。その後、当時の実験経路（TSAN_SAFE）の検索ループを調べると、一時的な Index のための `retain` と `release` が残っていた。**acquire を維持したまま、この ARC の処理を省ける**ことが分かり、1.0.0 の既定方式として再検討する理由ができた。

TSAN_SAFE 版では、木ごとのロック内で強参照を初期化し、`ready` を release で公開する。読み側の `ensureReady()` は acquire で確認し、未公開ならロック内で再確認する。これにより、8 節の二点をアドレス依存に頼らず扱える。

atomic なのは `ready` だけで、`tie` は通常の強参照である。公開後はバッファを共有している間、`tie` を書き換えない。世代交代で参照を差し替えるにはバッファの単独所有が必要になる。ロック、`ready`、強参照をまとめた `_TieSlot` はバッファの要素領域に置くため、セル専用のヒープ確保は増えない。`_LazyTie` 自体は空の共有バッファを除き、初めて必要になったときに生成する。

初回公開では既存の参照を解放しない。そこで `ensureReady()` に `@inline(never)` と `@_effects(releasenone)` を付けたところ、最適化後の検索ループから `retain` と `release` が消えた。macOS arm64、Apple Swift 6.4.2 の `-O` で、256 要素の `set.find(i) != set.endIndex` は 1 検索あたり 9.94 ns から 7.48 ns に短縮した（同じ入力と検索順で 9 回測定した中央値）。

参照自体を atomic にした別の試作とも比較した。`endIndex` をループ外で取得すると両方式はほぼ互角で、毎回取得すると測定した 5 サイズすべてで TSAN_SAFE が速かった。TSAN_SAFE はセルが 16 バイトと試作の 8 バイトより大きい一方、Swift の強参照で寿命を管理できる。試作は取り下げた。

`@_effects(releasenone)` は非公開属性であり、呼び出し先を含めて既存の参照を解放しないという前提を保つ必要がある。世代交代や破棄はこの属性の対象に含めない。

### 9.1. 属性だけを外した場合とfence 版との比較

`ensureReady()` の戻り値は `Void` である。呼び出し元の `getTie()` がその後で強参照を読み出す。`@inline(never)` を保って `@_effects(releasenone)` だけを外すと、`set.find(i) != set.endIndex` のループ内に `swift_retain` の呼び出しが 1 か所戻った。さらに `getTie()` で `Unmanaged.passUnretained(pointee.tie!).takeUnretainedValue()` を返すと 2 か所になった。属性ありでは 0 か所だった。今回の生成コードでは、既存の参照を解放しないという情報が、呼び出しをまたぐ ARC の省略に効いている。

fence 版と TSAN_SAFE も同じ入力で測り直した。両経路とも検索ループ内の `retain` と `release` は消えたが、TSAN_SAFE では `endIndex` を毎回取得すると `ensureReady()` の呼び出しが 2 回残った。256 要素での再計測結果を示す（macOS arm64、Apple Swift 6.4.2、別モジュールの利用側を `-O` で最適化、9 回の中央値、単位は ns/検索）。

| `endIndex` の取得 | fence 版 | TSAN_SAFE |
| --- | ---: | ---: |
| 検索ごと | 6.49 | 8.22 |
| ループ直前に 1 回 | 5.69 | 6.72 |

9 節の 9.94 → 7.48 ns は TSAN_SAFE 自体の改善前後を測った別の実験である。ここでは既定方式を切り替えた場合の差を比較した。

### 9.2. acquire の確認をインライン化すると ARC が戻る理由

9.1 節と同じ環境で、`set.find(i) != set.endIndex` の検索ループを最適化の各段階で比較した。9.1 節の `@inline(never)` 版では、Swift の中間表現（SIL）で `ARCSequenceOpts` が 2 か所の `retain_value` を両方とも消した。対して、`getTie()` に acquire ロードを展開し、`createTie()` だけに `@_effects(releasenone)` を付けた試作では、最初の Index の参照を保持する 1 か所が残った。

この `retain` は SIL と生成直後の LLVM IR では 2 回目の atomic ロードより前にある。その後、LLVM の `SwiftARCOptPass` がロードの後へ移した。最終的な arm64 の命令順は `ldaprb` → `swift_retain` だが、ARC の消去に差が生じたのは順序が変わる前である。

生成コードだけを比較する対照実験では、ロードを `.relaxed` に弱めても、別の試作で初回生成の分岐を除いて acquire ロードの結果を捨てても、`retain` が残った。一方、acquire ロードだけを `@inline(never)` と `@_effects(releasenone)` を付けた関数に移し、分岐を呼び出し側に残すと消えた。今回の検索ループでは、SIL の ARC 最適化が済むまで atomic ロードを呼び出し側に展開しないことが ARC の省略に効いている。

### 9.3. SIL で ARC を省いた後に LLVM で acquire を展開する

TSAN_SAFE 版では、`getTie()` の中に `@_effects(releasenone)` 付きのローカル関数 `ensureReady(_:)` を置いた。`@inline(never)` は初回公開を担う `createTie()` にだけ残した。

最初の acquire で `ready` が偽のときだけ、`createTie()` を呼び、`ensureReady(false)` で再確認する。ロック内で自分が公開した場合も、先に公開した別のスレッドの結果を確認した場合も、共有中は `ready` が真のまま保たれる。再確認で偽なら `precondition(canCreate)` が失敗する。再帰は 1 回までで、末尾再帰の最適化には依存しない。

Apple Swift 6.4.2 では、この再帰により SIL の ARC 最適化時には関数呼び出しが残り、LLVM の `InlinerPass` で展開された。`set.find(i) != set.endIndex` の公開済み経路では、検索ごとに acquire（arm64 の `ldaprb`）を 2 回実行する。`ensureReady` の呼び出しも、一時 Index の `retain` と `release` も残らない。この最適化順序は言語仕様の保証ではない。

同一入力での再計測（macOS arm64、別モジュールの利用側を `-O` で最適化、9 回の中央値、ns/検索）。矢印は TSAN_SAFE の 9.1 節の実装からローカル関数版への変化を示す。

| 要素数 | `endIndex` を検索ごとに取得 | ループ直前に 1 回取得 |
| ---: | ---: | ---: |
| 8 | 4.33 → 3.68 | 3.69 → 3.50 |
| 128 | 6.71 → 6.12 | 6.17 → 5.70 |
| 256 | 7.51 → 6.77 | 6.75 → 6.40 |
| 1,024 | 27.49 → 24.35 | 23.60 → 26.11 |
| 4,096 | 50.05 → 51.01 | 49.49 → 50.91 |

256 要素までは両方で短縮した。1,024 要素では取得位置によって結果が逆転し、4,096 要素では両方で遅くなった。この計測時点の既定は fence 版だった。

### 9.4. 以前の `@inline(never)` 版に戻す方法

コンパイラ更新後に検索ループに ARC が戻ったり、実測で性能が低下したりした場合は、`UnsafeMutablePointer+BufferHeader.swift` の `_TieSlot` 向け拡張で、`getTie()` 直前の `#if false` を `#if true` に変更する。`ENABLE_UNSAFE_LAZY_DETACH` は指定しない。両版とも acquire/release による公開と `@_effects(releasenone)` を維持する。

### 9.5. 木本体の `endIndex` を専用化した試作（採用見送り）

木本体の終端ノードは再利用されないため、4 型で `trackingTag = .end` と `seal = 0` を直接使った。終端のアドレスは `begin_ptr` の直後、`_TieSlot` のアドレスはバッファの要素領域の先頭を整列して求めた。`getTie()` の acquire は維持した。実要素が終端になり得る View は対象外とした。

macOS arm64、Apple Swift 6.4.2、別モジュールの利用側を `-O` で最適化し、同じ入力で 9 回測定した中央値を比較した。1 要素ずつ持つ 64 個の `RedBlackTreeSet<Int>` を巡回し、各 `endIndex` を事前取得した値と比較すると、1 回あたり 1.634 ns から 1.282 ns に短縮した（約 22%）。

検索ごとに `set.find(i) != set.endIndex` を評価すると、成功検索は次のようになった。リポジトリのベンチマークは `endIndex` をループ外で取得するため、測定条件が異なる。

| 要素数 | 既定版（ns/検索） | 試作版（ns/検索） |
| ---: | ---: | ---: |
| 8 | 3.712 | 3.918 |
| 128 | 6.075 | 6.073 |
| 256 | 6.828 | 7.034 |
| 1,024 | 27.362 | 29.376 |
| 4,096 | 49.744 | 52.245 |

成功検索は 5 サイズ中 4 サイズで遅くなり、1,024 要素では約 7.4% 増えた。原因は未特定。検索全体で安定した改善が得られなかったため、専用化を取り下げ、4 型とも `___index(_end)` に戻した。
