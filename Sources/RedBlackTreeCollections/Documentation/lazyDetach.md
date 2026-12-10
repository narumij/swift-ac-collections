# lazyDetach の公開方式（既定版）

> 旧 V2 の初回公開方式の実装・測定記録。現在の公開 Index は V3 を使う。

**初回の Index 生成が複数スレッドで重なっても、全員が同じ初期化済みの `_LazyTie` を取得できるようにする。** バッファごとのロックで生成を一度に限り、atomic な `ready` の release/acquire で初期化結果を公開する。

通常のビルドでこの方式を使う。旧実験名の TSAN_SAFE は 9 節の測定記録に残している。`ENABLE_UNSAFE_LAZY_DETACH` を指定する場合は、[単一スレッド向けの fence 版](unsafeLazyDetach.md) を参照。

## 1. 読み取り同士で初期化が重なる理由

たとえば `let a = RedBlackTreeSet([1, 2, 3])` を `let b = a` とコピーしても、両者はバッファを共有する。まだ Index を作っていない状態で、一方が `a.startIndex`、もう一方が `b.endIndex` を同時に求めると、どちらも同じバッファに最初の `_LazyTie` を用意しようとする。

Index はこの参照を強く保持して、元のバッファとの対応を調べる。Index が残っていても木のノードは解放できる。Index を作らずに使い終える木では、遅延生成により `_LazyTie` の確保を省ける。

Set / MultiSet は `Element: Sendable`、Dictionary / MultiMap は `Key: Sendable, Value: Sendable` の条件で `@unchecked Sendable` に適合する。同じ変数を一方が変更しながら他方が読む場合は、呼び出し側で同期する。詳しくは [メモリ安全性の設計](Design/Design-MemorySafety.md) を参照。

## 2. バッファごとの `_TieSlot`

[バッファ](../Implements/UnsafeTreeV2/Buffer/UnsafeTreeV2+Buffer.swift) の要素領域に `_TieSlot` を置き、ヘッダーからポインタで参照する。スロット専用のヒープ確保は増えない。Index の生成時もヘッダー全体への `inout` アクセスを避け、ポインタ経由で必要な欄にアクセスする。

| 欄 | 型 | 役割 |
| --- | --- | --- |
| `lock` | `Mutex<Void>` | 複数のスレッドが初回生成を試みても、一つだけが参照を作る |
| `ready` | `Atomic<Bool>` | 初期値は `false`。`true` を acquire で観測した読み手が `tie` を読める |
| `tie` | `_LazyTie?` | 初期値は `nil`。公開後、バッファを共有している間は変更しない通常の強参照 |

## 3. 初回公開の順序

[`getTie()` と `createTie()`](../Implements/UnsafeTreeV2/Buffer/UnsafeMutablePointer+BufferHeader.swift) は次の順に動く。

1. `ensureReady()` が `ready.load(ordering: .acquiring)` で `true` を読めば、そのまま `getTie()` が `tie!` を返す。公開済みならロックを取らない。
2. `false` なら `createTie()` がロックを取り、内側で `ready` を再確認する。先に別のスレッドが作っていれば何もしない。ここでは同じロックが生成者同士を同期するため、再確認には `.relaxed` を使える。
3. まだ `false` なら `tie == nil` を確認し、`tie = .create()` を済ませてから `ready.store(true, ordering: .releasing)` で公開する。
4. ロックを抜けたら、生成した側も待った側も `ensureReady(false)` で再度 acquire してから `tie!` を読む。ここで再び `false` なら前提違反として停止する。

**ロックを通らない読み手にも、`tie` への代入と参照先の初期化の両方が見える。** 書き手の release と、その `true` を読む acquire が順序を保証する。読み手が `false` を見た段階では `tie` に触れないので、通常の強参照の読み書きが初回公開時に競合しない。

## 4. Index の生成と照合

Index を作る `getTie()` は必要なら参照を生成する。一方、[ヘッダーの `_lazyDetach` getter](../Implements/UnsafeTreeV2/Buffer/UnsafeTreeV2+BufferHeader.swift) は `ready` を acquire で確認し、未公開なら生成せず `nil` を返す。

[`approves(_:)`](../Implements/UnsafeTreeV2/UnsafeTreeV2.swift) はこの getter で取得した参照と Index の参照を `===` で照合する。たとえば CoW でバッファが分かれると参照も異なるが、元の Index が指す要素はコピー先に残っている場合がある。その場合は保存済みの tag と seal を使って受け手の木で位置を調べ直す。`ready` は参照の公開状態だけを表す。Index の有効性は [IndexValidity.md](IndexValidity.md) を参照。

## 5. 参照の寿命と世代交代

| 場面 | `_LazyTie` の扱い |
| --- | --- |
| 空の共有シングルトン | `_emptyLazyDetach` をあらかじめ公開しておく |
| 通常のバッファの生成、CoW による複製 | 新しいスロットは未公開で始まる。複製元の参照は引き継がない |
| 非空の木で `removeAll(keepingCapacity: true)` を実行 | 単独所有なら `deinitialize()` が公開済みの参照に `release()` を呼び、新しい参照に差し替える。未公開なら生成しない。共有中なら別バッファに切り替える |
| バッファの破棄 | 外部に参照が残る場合はノードの解放前に `isDetached` を立てる。最後にスロットを破棄する |

[`_LazyTie.release()`](../Implements/RawBuffer/_LazyTie.swift) は、空の共有参照を除いて `isDetached` を `true` にするメソッドである。ここでいう `release()`、atomic の release 順序、9 節で測定した ARC の `swift_release` はそれぞれ別の操作である。

## 6. 変更時に保つ条件

- 共有中に許す書き込みは初回公開だけに限る。公開済みの `tie` を差し替えるにはバッファの単独所有が必要になる。`ready` が既に `true` のままでは、読み手は差し替えを検出できない。
- ロック外では `ready` の acquire が成功してから `tie` を読む。ロック内の再確認に使う `.relaxed` を外側に広げない。
- `@_effects(releasenone)` を付けた関数とその呼び出し先で、既存の参照を解放しない。世代交代や破棄はこの経路から分離する。この属性は ARC 最適化のために使う。スレッド間の同期は 3 節の手順が担う。

## 7. 実行時の検査

[`testConcurrentFirstIndexCreationAgrees`](../../../Tests/RedBlackTreeTests/RedBlackTreeSet/RedBlackTreeSet_3_IndexSequenceTests.swift) は、同じ木から並行して作った最初の Index が同じ位置で一致することを確かめる。4 型の `*_98_ConcurrencyTests.swift` は共有した木の並行走査と、コピーを変更しても共有元が保たれることを検査する。

```sh
swift test --sanitize thread --build-system native --filter 'ConcurrencyTests|testConcurrentFirstIndexCreationAgrees'
```

## 8. 性能を再確認するとき

`set.find(i) != set.endIndex` を測るときは、`endIndex` をループ外で一度だけ取得する場合と、毎回取得する場合を分ける。後者では 1 検索につき二つの Index を作るため、一時的な参照の保持と解放が残る影響を受けやすい。

最適化した利用側の検索ループで `swift_retain` と `swift_release` の有無を確認する。生成コードの自動検査は行っていない。現行の最適化は 9.3 節、以前の実装への戻し方は 9.4 節に記録した。

## 9. TSAN_SAFE 版を既定にした経緯

読み側に acquire を入れた最初の案（c3b9c0684）は CI で `find` が 0.36〜0.43 倍に落ち、取り下げた（63a287938）。その後、当時の実験経路（TSAN_SAFE）の検索ループを調べると、一時的な Index のための `retain` と `release` が残っていた。**acquire を維持したまま、この ARC の処理を省ける**ことが分かり、1.0.0 の既定方式として再検討する理由ができた。

初回公開では既存の参照を解放しない。そこで `ensureReady()` に `@inline(never)` と `@_effects(releasenone)` を付けたところ、最適化後の検索ループから `retain` と `release` が消えた。macOS arm64、Apple Swift 6.4.2 の `-O` で、256 要素の `set.find(i) != set.endIndex` は 1 検索あたり 9.94 ns から 7.48 ns に短縮した（同じ入力と検索順で 9 回測定した中央値）。

参照自体を atomic にした別の試作とも比較した。`endIndex` をループ外で取得すると両方式はほぼ互角で、毎回取得すると測定した 5 サイズすべてで TSAN_SAFE が速かった。TSAN_SAFE はセルが 16 バイトと試作の 8 バイトより大きい一方、Swift の強参照で寿命を管理できる。試作は取り下げた。

`@_effects(releasenone)` は非公開属性であり、呼び出し先を含めて既存の参照を解放しないという前提を保つ必要がある。世代交代や破棄はこの属性の対象に含めない。

### 9.1. 属性だけを外した場合と fence 版との比較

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

この結果を踏まえ、[fence 版](unsafeLazyDetach.md) の参照の競合と初期化の可視性の問題を解消しつつ検索ループの ARC を省ける TSAN_SAFE 版を既定にした（d5be4e8f3）。その後、単一スレッド向けに残した fence 版では木と関連型の `Sendable` 適合を外した（db8762942）。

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
