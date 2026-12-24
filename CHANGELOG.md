# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-24

### Changed
- 赤黒木の内部実装用の関連型`Tree`を`_Tree`に改名。赤黒木の4型と各型の`SubSequence`、`RedBlackTreeDictionary`・`RedBlackTreeMultiMap`の`Values`を通じて`.Tree`を参照していたコードは修正が必要

## [0.9.9] - 2026-12-15

### Changed
- 赤黒木の内部型`UnsafeTreeV2`・`UnsafeTreeBindingV2`・`MultiplicityHelper`などのアクセスレベルを`public`から`package`へ変更。`SealError`も`_SealError`に改名し、パッケージ外からの参照を不可とした
- 赤黒木の4型の`Iterator.Tree`と、`RedBlackTreeDictionary`・`RedBlackTreeMultiMap`の`Keys.Tree`は、型別名`Tree`のアクセスレベルを`public`から`package`へ変更したため、パッケージ外から参照できなくなった
- `public`に残る内部型のうち、`UnsafeNode`・`UnsafeIterator`・`RedBlackTreePair`・`ValueComparer`などの名前に接頭辞`_`を追加。旧名を直接参照するコードは修正が必要
- `RedBlackTreeMultiMap.keys`の戻り値の型表記を`Keys`に統一

## [0.9.8] - 2026-12-14

### Added
- 赤黒木の具体的なIndex範囲、同値要素の順序・個体、集合演算、結合結果、範囲Viewとコピー元の保持を確認するテストを補強
- Dictionary・MultiMapの範囲ViewのSendable適合確認を追加
- Set・Dictionaryの結合時の容量（`Sequence`版を含む）と、MultiMapの`reserveCapacity(_:)`でストレージの共有状態によって異なる容量の扱いを確認するテストを追加
- 赤黒木4型で、複数回のCoWをまたぐIndexと範囲、変更前に取得した反復子、単一走査の入力、Codableの境界事例を確認するテストを追加
- 重複を含む順列の列挙順と同値な別個の参照の保持、BareArrayの4次元座標への書き込みを確認するテストを補強
- Debugのテストターゲット内に、実験用の `MultiSetAlgebra` と多重集合の代数法則を検証するテストを追加（公開APIへの追加なし）
- `RedBlackTreeSet`・`SortedSet`・`std::set`・`absl::btree_set`の挿入・削除・検索（成功・失敗）を最大1M要素で比較するベンチマークとグラフ生成スクリプト`Benchmarks/generate-btree-set.sh`を追加（実行にはAbseilが必要）

### Changed
- 赤黒木の単要素削除と範囲削除の内部実装を整理し、個数指定削除で内部のポインタ範囲を利用。Viewの空判定では取得済みの範囲を使い、CoW後の削除位置は引き直す。容量指定のコピー補助をテスト側へ移動し、ノードのbitmap補助名をpath_bitmapに統一
- 赤黒木の挿入・削除などでCoW直後にノードを引き直す際、コピー先のノードが単一バケットに収まることを利用し、タグから位置を直接計算するよう変更
- 赤黒木の挿入・更新・削除で、CoW後に単一ノードや範囲の位置を引き直す処理を共通化
- 赤黒木の公開列挙型`SealError`で、`.unknown`を`.missing`に変更し、`.other`を`.invalidRange`と`.inaccessible`に分けて診断メッセージを具体化。未使用の`.outOfBounds`と`.detached`を削除
- 赤黒木のテストで重複する検査を統合し、入力の準備や走査結果の照合を共通化
- 赤黒木内部の`_NodePtrSealing`・`_SealedPtr`・`UnsafeTreeV2.__construct_node(_:)`のアクセス範囲を`public`から`package`へ変更
- `UnsafeTreeV2`のノード構築・破棄を`mutating`に変更し、Set・Dictionaryの`merge`（`Sequence`版）でノード構築処理を共通化
- 赤黒木と順列の`EtcTests`に置いていたテストを、検査する型や機能ごとの仕様テストへ移動

### Fixed
- Set・Dictionaryの`update`とDictionaryの`updateValue`で、既存要素の置換時に容量を余分に増やさないよう修正（hint付きも対象）
- Set・Dictionaryの`merge`・`merging`で、重複要素や既存キーの処理による不要な容量増加を抑制。Setでは追加要素がない場合にストレージの共有を維持
- Dictionary同士の`merge`で、結合元の先頭のキーが既存のキーと重なり、`combine`がエラーを投げた場合にストレージの共有を維持するよう修正
- 赤黒木4型で、隣り合うIndexを逆順に指定した閉範囲を有効な空範囲と判定する問題を修正
- Set・MultiSetの`isEnd(_:)`の説明を、Indexを解決できない場合に`false`を返すと訂正（動作変更なし）
- 赤黒木4型の計算量説明にIndexやhintの解決費用を明記。別のCoW分岐に由来するIndexや、同じ木でも削除済み・再利用前のIndexでは、走査したバケット数に比例する時間がかかることを補足（動作変更なし）
- 破棄済みpayloadを読むテストと、具体的なIndex範囲・範囲式の検査対象の取り違えを修正。回転・範囲Viewのテスト説明を実際の検査範囲に合わせて訂正

## [0.9.7] - 2026-12-12

### Added
- TSanで保留している並行CoWテストの範囲・根拠・再確認条件と、修正済みの寿命不具合との違いを設計文書に追加
- 赤黒木4型の並行読み取り・別々のコピーへの並行変更と、元の木の全削除に並行するIndexの`dump`を確認する回帰テストを追加

### Changed
- コレクションズの仕様テストを整理し、名前・説明を検査内容に合わせて更新。重複や製品コードを検査していないテストを整理し、4型の操作・Index・範囲Viewの確認不足を補強
- Dictionary・MultiMapのKeyValue範囲Viewの`values`を、編集可能なViewから読み取り専用の遅延Sequenceへ変更。本体の`values`とMultiMapのキー添字は編集可能なViewを維持し、関連する日英文書・API表・Docコメントを更新
- 赤黒木4型の対応するメソッドの配置を揃え、Index範囲生成・ノード回収の内部処理を整理。UnsafeTreeV2のテスト用プロパティとコピー回数の設定処理をTests側へ移動
- 赤黒木のIndex内部を、遅延生成する共有参照から、ノードと終端のポインタ・タグ・世代を保持する方式へ変更。Index生成時の共有参照の初期化処理を廃止
- TSanの実験経路廃止に伴い、通常経路と重複する実験用CIジョブを削除。共有元解放後のコピーへの並行変更テスト16件は、CoWの所有権移行に関するTSan報告のため`THREAD_SANITIZER`指定時だけ保留し、通常テスト・ASanでは継続

### Fixed
- `AcCollections`の再公開テストで、赤黒木モジュールの直接importにより再公開の欠落を見逃す問題を修正。内部キー比較テストも、テスト側の同等な実装ではなく製品の既定実装を検査するよう修正
- メモリ配置の比較テストで、テスト用バッファの手動解放が呼ばれずメモリが残る問題を修正
- 赤黒木4型のIndex・Boundによる範囲添字、MultiMapのキー添字、Dictionary・MultiMap本体の`values`で、別Viewへの丸ごと差し替えを`precondition`で拒否。右辺の木全体が書き戻され、左辺の対象範囲外まで置き換わる問題に対処し、差し替え禁止のDocコメントとDeath Testを追加
- Indexの失効・CoW・メモリ安全性の文書を現行実装に合わせて更新。4型のDocコメントで失効検出の保証範囲を揃え、別のCoW分岐から取得したIndexの解決費用を計算量の前提に補足
- API表でDictionary・MultiMapの`elementsEqual(_:)`・`lexicographicallyPrecedes(_:)`を利用可能としていた記載を訂正し、`by:`付きの形式と区別
- CoW後に挿入・削除位置、Dictionaryのキー添字、Boundによる削除やView操作の対象ノードを引き直す間、複製元ストレージを保持するよう修正。共有元を手放したコピーを別々のスレッドで変更した際、解放済みの複製元ノードを参照し得る問題に対処
- Indexの`dump`が内部の文字列化を通じて共有状態を読み、元の木の変更と競合する問題を修正。内部の文字列化もIndexが保持する情報だけを使うよう変更

### Removed
- 旧Indexの遅延共有参照と、通常・実験用の初期化経路および切替用コンパイル条件を削除

## [0.9.6] - 2026-12-09

### Changed
- Dictionaryのデコードで重複キーを先勝ちで受理せず、`DecodingError.dataCorrupted`を返すよう変更。Dictionary・MultiMapでは、キーと値の後に余分な要素があるペアも同じエラーで拒否する。エンコード形式は維持
- 赤黒木4型のハッシュ方針と、件数を混ぜる理由・標準コンテナとの違いを設計文書に追加
- 未使用のテスト用fixture・旧実装の補助コードと、検証処理のないテンプレートテストを削除
- KeyOnly系・KeyValue系に分かれていた公開のIndex範囲型を、`RedBlackTreeIndexRange<Bound>`と`RedBlackTreeIndexRangeExpression<Bound>`へ統合。4型の`IndexRange`・`IndexRangeExpression`の型別名は維持し、参照先を変更
- CoWで分岐した後のIndexの等価比較と、対象コレクションでの妥当性判定の違いを文書化。終端判定に`isEnd(_:)`を使う旨を追記
- テスト専用のIndex比較を削除し、雑多なテストを各型の仕様ファイルへ整理。Sendable適合の確認と、元の木の解放に並行するIndexの文字列化・妥当性判定のテストを補強

### Fixed
- 赤黒木4型のハッシュ計算で、要素列の前に件数を混ぜるよう修正。入れ子のコンテナで要素の区切りや空コンテナの位置が失われ、異なる値が同じハッシュ入力になる問題を改善
- テスト用Graphviz出力で、左の辺が右の子を指す誤りとノードラベルが表示されない問題を修正。回収済みノードのpayloadを読まず、回収スタックを区別して表示し、ラベル内の特殊文字をエスケープ
- Set/MultiSetのIndex安定性に関する説明を訂正。`formUnion`・`formIntersection`・`formSymmetricDifference`・`formDifference`では、`endIndex`を含む既存Indexが失効することと、失効検出を保証しないことを明記（動作変更なし）
- Index範囲型の統合に合わせ、4型のDocCシンボルリンクを修正
- 赤黒木のイテレータが要素型によらず`Sendable`に適合していた問題を修正。Set/MultiSet系は`Element: Sendable`、Dictionary/MultiMap系とkeys・valuesは`Key: Sendable, Value: Sendable`を条件とする
- `RedBlackTreeMappedValuesView`の`Sendable`適合条件を、ValueだけでなくKeyとValueの両方が`Sendable`であることに修正

### Removed
- `GRAPHVIZ_DEBUG` traitと回収済みノードの表示用リンク消去処理を削除。Debug構成のGraphviz出力は引き続き利用可能
- `ENABLE_LEGACY_TREE_LOWER_UPPER_BOUND`のtrait登録を削除（旧検索実装とコンパイル条件は維持）
- 性能調査用の`BENCHMARK` traitと、Setのraw検索・Dictionaryの専用Index走査フック、および対応するベンチマーク3件を削除

## [0.9.5] - 2026-12-08

### Added
- `RedBlackTreeBoundExpression`と`RedBlackTreeBoundRangeExpression`に、`Key: Sendable`を条件とする`Sendable`適合を追加

### Changed
- 赤黒木4型とViewのIndex・IndexRange・IndexRangeExpressionを型付きの公開型へ変更。Set/MultiSet系は`Element: Sendable`、Dictionary/MultiMap系は`Key: Sendable, Value: Sendable`の条件で`@unchecked Sendable`に適合
- 型付きIndexとIndex範囲の文字列化は、保持する情報だけを表示し、元の木の解放状態やノードの現在の世代を読み取らないよう変更

### Removed
- Dictionary/MultiMapの`init(keysWithValues:)`・`init(sortedKeysWithValues:)`から、ラベル付きタプル列を受け取るオーバーロードを無効化。範囲演算子を含む式での曖昧エラーを避け、`(Key, Value)`を受け取る版を維持

### Fixed
- 型付きIndexと初期化子の変更に合わせてDocCのシンボルリンクを修正

## [0.9.4] - 2026-12-07

### Added
- 通常版・借用版の順列イテレータで、比較演算が整合しない入力でも探索がバッファ外へ出ないことを確認する回帰テストを追加

### Fixed
- 終端制限付きのIndex移動で、同じ移動処理を二重に実行せず、取得済みの結果を再利用するよう修正
- 通常版・借用版の順列イテレータで、交換相手の探索に下限を追加。比較演算が整合しない要素でも、探索がバッファの先頭を越えないよう修正
- メモリ計算による容量上限で、バケットのヘッダとアラインメント調整の余白を差し引くよう修正
- 赤黒木4型の`erase(_:)`で要素を指さないIndexを解決した場合、強制アンラップに頼らず`remove(at:)`と同じエラーで停止するよう修正
- `Package.swift`から、リポジトリに存在しない`Documentation`フォルダの除外指定を削除

### Changed
- 順列APIのDocコメントに、一貫した全順序を比較の前提として明記。NaNなど順序付けできない値や、整合しない比較演算では、列挙結果と終了性を保証しないことを追記
- Dictionaryの辞書リテラル・配列リテラルの重複キー検査を専用の`precondition`経路へ変更。`init(uniqueKeysWithValues:)`の常時検査は維持
- 容量ガードを既定で有効化し、無効化用の`DISABLE_OFFSET_OVERFLOW_GUARD` traitを追加。`USE_PATH_BITMAP_64`・`USE_COMPACT_NODE_METADATA`との併用時も無効化指定を優先。検査は`precondition`のため、`-Ounchecked`での停止は保証しない
- 赤黒木4型のDocC導入文・Topicsを整理。Indexの有効性に関する文書を統合し、実行時検査の設計文書とテストコメントを現行の契約・実装に合わせて更新
- DSL・削除操作のガイドをルートの`Documentation`へ移し、日本語版・英語版を用意

### Removed
- `_O_UNCHECKED` traitを削除。コンパイラの`-Ounchecked`を指定する場合は`-Xswiftc -Ounchecked`を使用
- 容量ガードの既定有効化に伴い、旧`ENABLE_OFFSET_OVERFLOW_GUARD` traitを削除
- 不要になったAtCoder 2025互換APIの比較文書を削除

## [0.9.3] - 2026-12-06

### Added
- 範囲View・Index・IndexRange・インデックス範囲式・境界式に`CustomStringConvertible`と`CustomDebugStringConvertible`適合を追加。Viewは要素の並び、Indexは状態、範囲と境界式は両端や操作の内容を表示
- 表示書式を固定せず、空・変更後のViewや削除・コンテナ破棄後のIndexなどを文字列化できることを確認するスモークテストを追加

### Fixed
- 順列のDocCからREADMEの導入節へのリンクを、現在の見出しに合わせて修正

## [0.9.2] - 2026-12-05

### Changed
- READMEの日英を再構成。赤黒木4型の一覧とMultiMapの使用例を中心に、性能・導入・文書への案内・同梱機能の説明を整理
- C++コンテナとの対応ガイドの日英で、検索・挿入・削除の対応を具体的なAPI名で記載。範囲削除の戻り値と、mergeの動作の違いを明記

## [0.9.1] - 2026-12-05

### Added
- 赤黒木4型と範囲Viewに、事前条件違反・削除済みIndex・空範囲・件数指定削除を確認する停止テストを追加
- hint挿入位置、同値キー内の検索・順序、辞書の初期化・値更新、SetのCodable、範囲Viewの削除結果・範囲外の保持・値セマンティクス・比較を確認する仕様テストを追加

### Changed
- C++コンテナとの対応ガイドの日英、API一覧、DocCのTopics、内部設計文書を現行実装に合わせて更新
- Set・MultiSet・MultiMapの入門文書を整理し、Indices節のCoW分岐の詳細説明を削除。型のDocコメントにある契約は維持

### Fixed
- 公開文書・Docコメントの計算量、hint挿入、同値要素の順序、Index・View・境界式、述語がエラーを投げた場合の説明を、実装と仕様テストに照らして訂正（動作変更なし）
- 境界式の移動の計算量を訂正し、式自体の評価費用が別途かかることを明記
- MultiMapの英語ガイドで欠けていた文と、ElementBufferのDocCにある処理系要件・多次元バッファの説明を修正

## [0.9.0] - 2026-12-02

### Added
- C++コンテナとの対応ガイド（Set・MultiSet・Dictionary・MultiMap）の英語版を追加

### Removed
- AtCoder 2025互換モード（`COMPATIBLE_ATCODER_2025`）の赤黒木・順列APIと専用実装・テストを削除し、現行実装へ統一。通常CI・リリース候補CIの互換ジョブも削除
- 旧モジュール名の`RedBlackTreeModule`・`PermutationModule`を削除。直接importする場合は、それぞれ`RedBlackTreeCollections`・`NextPermutationModule`を使用する。`AcCollections`経由の利用は継続可能
- `USE_C_MALLOC` traitと専用Cターゲット`_malloc_free`を削除。メモリの確保・解放はSwiftの通常経路へ統一
- `ALLOW_CROSS_TREE_INDEX`無効時の内部実装と切り替え分岐・定義を削除し、従来の有効時の経路へ統一
- 使用していないノード初期化用テンプレートを削除

### Changed
- イテレータの`next()`を、`Optional.map`による変換から明示的な分岐へ変更。キー・値・ペイロードは対応するポインタから取得
- 木内部の件数取得プロトコルをunique用・multi用に分離し、キーを`borrowing`で受け取る形に整理。等値範囲の探索は`__comp`を直接使用
- 終端ノードの取得をヘッダの計算プロパティへ揃え、根ノードの読み取りを`unsafeAddress`へ変更
- テスト用の`BalancedSequence`等を製品ソースからTestsへ移動。Legacyテストのプロトコル名に`_legacy`を付け、未使用の補助実装を削除。C++挙動比較用の`CppBehaviorReference`もTests配下へ移動
- 互換分岐の削除後に条件コンパイルとインデントを整理し、関連テストを整形。未使用の内部処理を削除
- `_FreshPool`・`_RecyclePool`のプロトコル実装をTestsへ移動し、製品側は直接実装へ統一。内部検証で使用するDebug用プロトコルはSourcesに分離して維持
- `Package.swift`の未使用の設定コメントを整理し、`USE_HEAD_BUCKET_PAIRING`の定義をビルド設定へ移動
- 辞書ベンチマークの結果・グラフと計測スクリプトを更新。旧モジュール名の削除に合わせ、ベンチマークのimportとREADME、文書ビルドCIの対象を更新

## [0.8.10] - 2026-11-27

### Added
- `RedBlackTreeDictionary.update(_:)`を追加。キーと値のペアを挿入し、同値なキーが存在する場合は保存済みのキーごと置換して旧ペアを返す。新規挿入時は`nil`を返す
- `RedBlackTreeMappedValuesView`に、値型の制約に応じた`Equatable`・`Comparable`適合と、比較クロージャ不要の`elementsEqual(_:)`・`lexicographicallyPrecedes(_:)`を追加。キー自体ではなく、キー順に並んだ値の列を比較する（通常モード）
- 辞書の`update(_:)`について、同値キーの置換・CoW・Optional値・旧値の寿命を検証するテストを追加。値ビューの比較には、Equatableのみの値型・空範囲・共通接頭辞・同じストレージの異なる範囲・CoW後の変更・MultiMapの重複値を検証するテストを追加

### Changed
- 境界式の操作を3個まで直接保持し、4個目以降を`ContiguousArray`に格納するよう変更。評価処理を境界式側へ集約し、1〜3操作の評価を個別に処理するとともに、単独の`.first(_:)`も直接検索する経路へ追加
- 赤黒木4型の境界式サブスクリプトで、評価結果と終端ポインタの比較から値の有無を判定するよう整理。ノードのメタデータを読む判定を省き、要素をポインタ経由で取得
- 新規ノードの初期化を、テンプレートノードのコピーから直接初期化へ変更。従来の経路は`USE_TEMPLATE_INITIALIZE`指定時に限定
- Dictionary・MultiMap・値ビューの要素／値取得を共通のポインタ取得処理へ整理し、読み取り専用と変更可能なポインタ型を区別
- テスト専用のペイロードバッファ取得ヘルパーを製品ソースからFixtureへ移動し、API一覧に辞書の`update(_:)`と値ビューの比較機能を反映
- ベンチマーク結果・比較グラフを更新し、計測用スクリプトを追加。保存済みの古い計測結果を整理

### Fixed
- テンプレート初期化の無効化とポインタ取得メソッドの改名に伴う、内部テストの追従漏れを修正。停止条件のテストでは、テンプレートの代わりに子プロセス内で作成したノードを使用

## [0.8.9] - 2026-11-25

### Changed
- 赤黒木内部の挿入・削除と件数更新を`mutating`操作として整理し、`update`で操作用Handleを`inout`で渡す形へ変更
- `LRUCache`の利用順リストを専用の`_LinkList`へ分離し、木とリストの更新を一つの`update`内に集約
- `LRUCache.maxCount`のアクセス範囲を`public`から`package`へ変更
- ABC問題を使う5つのテストクラスで、`print`出力を`blackHole`へ渡すよう変更し、標準出力への書き込みを抑制

## [0.8.8] - 2026-11-24

### Added
- 赤黒木4型それぞれに、100万要素をランダム順に削除し、削除された値の出現回数を標準辞書の記録と照合するテストを追加。各削除後の件数・要素の不在と、全削除後の空状態も検証する（`ENABLE_PERFORMANCE_TESTING`有効時）

### Changed
- 赤黒木内部のノードからペイロード・キーを取得する処理を、ポインタを返す共通のプロトコル実装へ整理。Set系・Dictionary系それぞれにあったキー取得処理を共通経路へ統合
- 検索・削除の最大1600万要素の比較を含むベンチマーク結果とグラフを更新

### Fixed
- ポインタ経由のキー取得を検証するカバレッジテストが、Fixtureに残った仮実装の`fatalError`でクラッシュする問題を修正。実体のある値へのポインタを使い、標準実装によるノード→ペイロード→キーの接続と取得結果を検証するよう変更

## [0.8.7] - 2026-11-22

### Changed
- 赤黒木内部のキー取得をポインタを返す経路へ統一し、利用側で`.pointee`から値を読む形に整理
- バッファ破棄時の解放検知情報について、一意所有の確認をコールドパスへ分離（通常の非TSan構成）
- Legacy赤黒木テストに必要な実装をテスト側へコピーし、現行の`RedBlackTreeCollections`ターゲットに依存せず単独で成立する構成へ変更

### Fixed
- インデックス指定サブスクリプトの計算量を訂正。現在のストレージを直接参照できる場合はO(1)、タグによる再解決が必要な場合はO(b)（bは内部ストレージの分割数）と明記。値ビューには、変更時にCoWでストレージをコピーする場合の費用も追記（動作変更なし）

## [0.8.6] - 2026-11-21

### Changed
- 境界式の操作を2個まで直接保持し、3個目以降を`ContiguousArray`に格納するよう変更。追加操作の走査には`Span`を使用
- Swift 6.2.4・6.3.3のCIジョブを再開し、`latest`と合わせて検証する構成へ復旧

### Fixed
- 関連型への非コピー制約によりSwift 6.2／6.3でコンパイルできない問題を修正

## [0.8.5] - 2026-11-17

### Added
- `DISABLE_BULK_DEINITIALIZE` traitを追加。バッファ破棄時の一括処理を無効にし、要素単位の削除性能を優先する構成を選べるようにした

### Changed
- 赤黒木のバッファ破棄時、要素ごとに型消去クロージャを呼び出していた処理を、バケット単位の一括処理へ変更。型が分かるクロージャ内でノードと値を破棄し、間接呼び出しの回数を削減
- 互換モード用の内部型`_TiedRawBuffer`とそのデバッグ表示を、AtCoder 2025互換モード（`COMPATIBLE_ATCODER_2025`）でのみコンパイルするよう整理

### Fixed
- 内部設定`USE_RECYCLE_POOL_PROTOCOL`を有効にした際、破棄クロージャの引数と回収用関数名の追従漏れによりコンパイルできない問題を修正

## [0.8.4] - 2026-11-16

### Changed
- 通常モードのノード世代番号を、上限で止める方式から周回する方式へ統一。`_O_UNCHECKED`構成専用だった`USE_RECYCLE_COUNT_OVERWRAP`の分岐を削除

### Fixed
- AtCoder 2025互換モードと`USE_COMPACT_NODE_METADATA`を併用した際、内部タグを`Int`に固定していた互換テストがコンパイルできない問題を修正
- Indexの直接利用前に、木との対応に加えてノードに要素が存在することを確認するよう変更。世代番号が一周して古いIndexと一致しても、回収済みノードを通常の内部操作へ通さず、再解決時の検査で拒否する。再利用済みの生きたノードと世代番号が一致した場合の、過去の要素との同一性は保証しない

## [0.8.2] - 2026-11-14

### Added
- 通常モードで`ENABLE_EXPERIMENTAL_LRU` traitを有効にすると使える、コピーできない実験用`LRUCache<Key, Value>`を追加。件数上限と最近の利用順に基づく追い出しに対応し、`removeAll(keepingCapacity:)`は`maxCount`を保持する。AtCoder 2025互換モードでは公開しない

### Changed
- 赤黒木のキー比較に付けていた`@specialized`と、Set / MultiSetの特殊化専用探索経路を無効化し、共通の探索経路を使うよう変更。Dictionary / MultiMapのlookup経路も整理
- 既存の`___LRUMemoizeStorage`をAtCoder 2025互換モード（`COMPATIBLE_ATCODER_2025`）でのみ提供するよう変更。実験用LRUの利用には新しい`LRUCache`を使う
- `NextPermutations`・`BorrowedNextPermutations`の型宣言を`@safe`から`@unsafe`へ変更。不整合な比較演算を実装した要素型に対してメモリ安全性を保証しないことを、厳格メモリ安全モードへ伝える。順列生成のアルゴリズムは変更なし
- `_O_UNCHECKED` traitを有効にしたRelease構成で`USE_RECYCLE_COUNT_OVERWRAP`を有効化。ノードの世代番号を上限で止めず、周回する方式を使う。既定構成は従来どおり上限で止める

### Fixed
- `USE_C_MALLOC` traitを有効にした構成で、`malloc`の戻り値を検査し、メモリ確保に失敗した場合は`fatalError`で停止するよう変更
- opt-inの`OptionalElementBuffer`（1D〜4D）で、要素の置換・全消去・バッファ破棄時に、旧要素の破棄より先にスロットの値・設定状態を更新するよう修正。要素の`deinit`から再入した際に、破棄中の旧要素が設定済みとして見える問題に対処。既存の重複アクセス・並行アクセスの制約は維持
- 既存LRUの`removeAll(keepingCapacity: true)`で、順位リストの両端もリセットし、再利用後に誤った要素を追い出す問題を修正
- 既存LRUの初期化で`maxCount`が0以下の場合を事前条件違反として拒否するよう修正
- Viewを変数に保存して変更する場合と、コレクションの範囲添字を通して変更する場合の違い、および境界式と`find`・`firstIndex`等の関係をAPIドキュメントで明確化（動作変更なし）

## [0.8.1] - 2026-11-12

### Changed
- 赤黒木への挿入時の容量確認を、空きがある場合の短い処理と、容量を拡張する処理に分離。Copy-on-Write時にバッファのヘッダを余分にコピーしないようにし、ヘッダのメモリ配置とバケットの解放処理も整理
- MultiSet / MultiMapへ別の木の要素をまとめて挿入する経路で、必要量ぴったりではなく既存の成長方針に従って容量を拡張するよう変更。小さい木を繰り返し挿入したときの、細かいバケットの増加を抑える
- 順列ベンチマーク専用の実行ファイルについて、Linuxでのリンカー設定と計測コードを調整

### Removed
- 非既定のコンパイル設定`USE_LAZY_DETACH`と、その専用実装を削除。従来の既定方式へ一本化し、AtCoder 2025互換モードのメモリ保持方式は維持

## [0.8.0] - 2026-11-12

### Added
- 境界式に`.first(_:)`と、トップレベル関数の`first(_:)`を追加。指定した値と等しい要素のうち、走査順の先頭の要素を指す。MultiSet / MultiMapでは同値要素の群の先頭（同じキーでは最初に挿入された要素）になる。等しい要素が無い場合は、`.find(_:)`と同じく終端に置き換わる

### Removed
- 実験的に提供していた比較系の境界式（`.lessThan`・`.greaterThan`・`.lessThanOrEqual`・`.greaterThanOrEqual`）と、それを有効にする`ENABLE_EXPERIMENTAL_TREE_BOUND_COMPARISONS` traitを削除。同値要素の先頭を指す場合は`.first(_:)`を使う

### Changed
- Indexと境界式の`distance(from:to:)`で、どちらが前かをキーの比較ではなくノードの位置で決めるよう変更。`<`が全順序にならない要素で範囲が逆向きになる場合も、停止せずに位置どおりの符号付きの距離を返す
- ノードの位置比較に使うパス表現を、既定で128bit幅に変更（従来の既定は64bit幅）。既定の構成では、確保可能な要素数の上限は従来どおりメモリ量による上限となる
- `USE_INT128` traitを、64bit幅を選ぶ`USE_PATH_BITMAP_64` traitに置き換え。`USE_PATH_BITMAP_64`を有効にすると、パス表現は64bit幅になり、確保可能な要素数の上限は2^32 − 1個となる
- 赤黒木1つあたりのメモリ確保を、木の本体と先頭バケットの2回から1回にまとめた。先頭バケットを木の本体の末尾に置き、本体と一緒に解放する。AtCoder 2025互換モードと`USE_LAZY_DETACH`の構成では、従来どおり別々に確保する
- オフセット計算のオーバーフロー検査（0.7.2で既定有効化）を、既定では無効に変更。`USE_PATH_BITMAP_64`または`ENABLE_OFFSET_OVERFLOW_GUARD` traitを有効にした構成で有効になる

### Fixed
- APIドキュメントの境界式のコード例・逆順範囲・距離計算の説明、Dictionary / MultiMapの`keys`・`values`、Dictionaryのデコード時の重複キー処理、MultiSetの削除説明を現行実装に合わせて訂正（動作変更なし）
- `<`が全順序にならない要素で、下限が上限より後ろの位置になる範囲から作ったViewの`popFirst()`を続けて呼ぶと、終端ノードを要素として読み、木から外そうとする問題を修正（Release構成のAddress SanitizerでSEGV・heap-buffer-overflow）。開始が終端ノードに達したViewでは、`first`・`popFirst()`が`nil`を返す
- 同じ条件で、境界式の`distance(from:to:)`がRelease構成で返らなくなる問題を修正
- Viewの`erase(where:)`（KeyOnly・KeyValue・MappedValues）で、順序が壊れた範囲の削除が途中で止まった場合に、Debug構成だけ`assert`で停止していた問題を修正。Release構成と同じく停止せずに返る

## [0.7.4] - 2026-11-10

### Fixed
- NaNを含む浮動小数点など、`<`が全順序にならない要素で、下限が上限より後ろの位置になる範囲から作ったViewが、範囲外のメモリを読む問題に対策（Release構成のAddress Sanitizerでheap-buffer-overflow）。`last`・`popLast()`は`nil`を返し、`popLast()`は要素を削除しない。Viewの走査や、範囲の要素数・距離の計算で木の端を越える場合は、範囲外を読む前に事前条件違反として停止する

## [0.7.3] - 2026-11-10

### Changed
- `ALLOW_CROSS_TREE_INDEX`が有効な構成（既定）では、Indexから範囲式を作る`..<`・`...`で、両端が別の識別情報に属していても停止しないよう変更。容量を保った全削除の前後で取ったIndexを組み合わせても範囲式を作れ、範囲の有効性は受け取ったAPIが検査する

### Fixed
- `USE_LAZY_DETACH`が無効な構成（既定）で、`removeAll(keepingCapacity: true)`より前に取ったIndex・Index範囲を渡すと、添字・`distance(from:to:)`・`index(after:)`・`index(before:)`・ヒント付き`insert`/`update`・範囲を受け取るAPIやViewが破棄済みの要素を読む問題を修正（Address Sanitizerでheap-use-after-free）。全削除で識別情報を作り直し、各ノードの世代番号も進めるようにした。削除前のIndexでは`isElement(at:)`・`containsSubrange(_:)`が`false`を返し、その他のAPIは事前条件違反として停止する
- 同じノードを2^32回（`USE_COMPACT_NODE_METADATA`構成では2^16回）再利用して世代番号が一周すると、削除済みの要素を指すIndexが有効と判定され、破棄済みの要素を読む問題を修正。世代番号は上限で止め、上限に達したノードを指すIndexは番号による解決で検査する
- `RedBlackTreeSet.merge(_:)`、`RedBlackTreeMultiSet.insert(contentsOf:)`、`RedBlackTreeDictionary.merge(_:uniquingKeysWith:)`、`RedBlackTreeMultiMap.insert(contentsOf:)`で、空のSequenceを渡した場合にもCopy-on-Writeが発生する問題を修正

## [0.7.2] - 2026-11-10

### Added
- CIにAtCoder 2025互換モードのDebug・Releaseテストを追加（コンパイルフラグで有効化）
- `USE_COMPACT_NODE_METADATA`を有効にしたDebugテストをCIに追加

### Changed
- `RED_BLACK_TREE_TSAN_SAFE`の有効側を通常処理へ統合し、旧経路・同名コンパイルフラグ・Package Traitを撤去。既定構成の処理は維持
- 実験用LRUストレージと関連型を既定で無効化し、コンパイルフラグ`ENABLE_EXPERIMENTAL_LRU`を明示した場合のみ利用可能に変更。Package Traitは提供せず、既知の制約は継続して保留
- 赤黒木の全削除時、`USE_LAZY_DETACH`が無効な構成では古い識別情報に失効を記録し、新しい識別情報を生成するよう変更。全削除後のIndexの保証範囲は引き続き検討中
- `USE_COMPACT_NODE_METADATA`構成の確保可能な要素数の上限を、ノードタグの表現上限に合わせるよう変更
- 赤黒木を共有する複数スレッドから初めてIndexを取得する際、遅延分離用の識別情報の生成競合により二重解放・クラッシュが報告されたため、初回生成をMutexで直列化する対策を追加（試行実装。並行利用全般の安全性を保証するものではない）
- 比較系の境界式（`.lessThan`・`.greaterThan`・`.lessThanOrEqual`・`.greaterThanOrEqual`）を、`ENABLE_EXPERIMENTAL_TREE_BOUND_COMPARISONS` traitによるopt-inへ変更。MultiSet / MultiMapの同値要素に対する位置の意味が未確定のため、実験的提供として扱う（既存の利用にはtraitの有効化が必要）
- オフセット計算のオーバーフロー検査を既定で有効化
- `RedBlackTreeDictionary`のOptional subscript経由の変更で、値の不要なコピーを削減
- MappedValues Viewの位置添字（`values[i]`）経由のその場変更で、値をコピーしてから書き戻していた処理を、格納値を直接参照する形に変更し、値の不要なコピーを削減
- `RedBlackTreeDictionary`・`RedBlackTreeMultiMap`の位置添字`self[position]`を、要素をコピーして返す形から、格納された要素を直接参照する形に変更
- `RedBlackTreeMultiSet`の`union(_:)`・`formUnion(_:)`を、各要素の個数の和（a + b）から和集合（max(a, b)）へ変更。C++の`std::set_union`と同じく、同値要素は左の全要素と、右の末尾max(b − a, 0)個を残す。個数の和が必要な場合は`insert(contentsOf:)`・`inserting(contentsOf:)`を使う。AtCoder 2025互換モードでは従来の個数の和を維持

### Removed
- `RedBlackTreeMultiSet`・`RedBlackTreeMultiMap`の`meld(_:)`・`melding(_:)`を通常構成から削除。MultiSetの計測では`insert(contentsOf:)`のほうが速かった。結合には`insert(contentsOf:)`・`inserting(contentsOf:)`を使う。AtCoder 2025互換モードでは維持

### Fixed
- 既定構成のDebugビルドで、同じ発行元のIndexを大小比較する際、ノード参照前に失効情報を検査し、失効済みなら事前条件違反として停止するよう修正
- MultiMapの`index(inserting:)`は同値キーがあっても挿入し、`inserted`が常に`true`になることを説明に反映
- MultiSetの`update(_:at:)`とMultiMapの`updateValue(_:at:)`の概要およびAPI Matrixを、無効Index等では`nil`を返すのではなく事前条件違反となる説明に訂正
- MultiSet / MultiMapの`find`は現行実装で同値要素の先頭を保証しないことを明記し、先頭が必要な場合は`firstIndex(of:)`を案内
- 世代番号の周回に関するコメントに、通常構成のUInt32とcompact構成のUInt16の違い、およびそれぞれ2^32回・2^16回の更新で周回する制約を明記
- `RedBlackTreeSet`・`RedBlackTreeMultiSet`・`RedBlackTreeDictionary`・`RedBlackTreeMultiMap`の`erase(Index)`で、ストレージを共有するコピー元の要素まで削除される問題を修正
- Dictionaryのマージで重複キーの結合処理がthrowした際、一時ノードが回収されず、要素数と走査結果が不整合になる問題を修正
- Range Viewの条件付き削除で先頭を削除した後も残りの要素を保持し、途中でthrowした場合も削除済みの範囲を反映するよう修正
- Range ViewおよびMappedValues Viewの`erase()`や最後の1要素に対する`popLast()`で、空になったViewの`startIndex`と`endIndex`が一致しない問題を修正
- Range Viewの`values`経由の変更で、不要なCopy-on-Writeが繰り返し発生する問題を修正
- `RedBlackTreeSet.remove(_:)`および`RedBlackTreeMultiSet.eraseUnique(_:)`・`eraseMulti(_:)`で、該当する要素がない場合にもCopy-on-Writeが発生する問題を修正
- `RedBlackTreeDictionary.removeValue(forKey:)`および`RedBlackTreeMultiMap.eraseUnique(_:)`・`eraseMulti(_:)`で、該当するキーがない場合にもCopy-on-Writeが発生する問題を修正（AtCoder 2025互換モードでは従来の処理を維持）
- `RedBlackTreeSet`の`insert(_:)`・`insert(_:hint:)`・`index(inserting:)`で、既存の要素を挿入する場合にもCopy-on-Writeが発生する問題を修正
- `RedBlackTreeDictionary`の`insert(_:)`・`insert(_:hint:)`・`index(inserting:)`で、既存のキーを挿入する場合にもCopy-on-Writeが発生する問題を修正
- `RedBlackTreeDictionary`の添字`self[key]`で、存在しないキーに`nil`を代入する場合にもCopy-on-Writeが発生する問題を修正
- 4種の赤黒木の`erase(_:)`（境界式1つ）で、削除対象がない場合にもCopy-on-Writeが発生する問題を修正
- 4種の赤黒木の`erase(_:)`（Index範囲・境界式範囲）で、空でない木から空の範囲を削除する場合にもCopy-on-Writeが発生する問題を修正
- 4種の赤黒木の`erase(exactly:)`で、`endIndex`や無効なIndexを渡した場合にもCopy-on-Writeが発生する問題を修正
- 4種の赤黒木の`erase(where:)`で、条件に一致する要素がない場合にもCopy-on-Writeが発生する問題を修正
- 4種の赤黒木の`erase(_:where:)`（Index範囲・境界式範囲）で、範囲内に条件に一致する要素がない場合にもCopy-on-Writeが発生する問題を修正
- Range Viewおよびその`values`の`erase(where:)`で、条件に一致する要素がない場合にもCopy-on-Writeが発生する問題を修正
- 4種の赤黒木の`removeAll(keepingCapacity: true)`で、共有中の木を全要素コピーしてから削除していた問題を修正
- MappedValues Viewの`swapAt(_:_:)`で、同じ位置を渡した場合にもCopy-on-Writeが発生する問題を修正
- `RedBlackTreeSet.merge(_:)`、`RedBlackTreeMultiSet.insert(contentsOf:)`、`RedBlackTreeDictionary.merge(_:uniquingKeysWith:)`、`RedBlackTreeMultiMap.insert(contentsOf:)`で、空の赤黒木を渡した場合にもCopy-on-Writeが発生する問題を修正（赤黒木を渡す場合のみ。Sequenceを渡す場合は従来どおり）
- 空の赤黒木で境界式`.last`を評価すると停止する問題を修正し、`endIndex`へ解決するよう変更
- 赤黒木の初期化に負の`minimumCapacity`を渡した場合の容量計算を修正
- 大きな移動量でIndexや境界式を進めると、走査に失敗した後もループを続ける問題を修正。終端を越える前進は事前条件違反として停止するよう修正
- 既定構成で、解放済みの木に属するIndexを文字列化する際にノードのメモリを参照する問題を修正
- 子ノード・キー・値への参照取得を`inout`を伴わないアドレス計算へ変更し、読み取り専用の探索でも書き込みアクセスとして扱われる問題を修正

## [0.7.1] - 2026-11-07

### Changed
- 赤黒木のテスト用カウンターと内部アサートを個別のTraitで有効にする構成へ変更し、利用者のDebugビルドでは既定で無効化。通常のアサートや公開APIの事前条件検査は維持
- 通常の開発用Debugテストでは`NORMAL_DEBUG_TEST`で割当・コピーカウンター、内部アサート、テスト用の不変条件検査を有効化。個別の検査は対応する`ENABLE_TREE_*`・`ENABLE_UNSAFE_TREE_ASSERT_INTERNAL` Traitで選択可能

## [0.7.0] - 2026-11-05

### Changed
- 赤黒木の内部Index表現を非ジェネリック型に整理し、添字の検証とバッファ操作をリファクタリング。公開の`RedBlackTreeIndex`と`UnsafeIndexV3`の型エイリアスは維持
- 性能CIでは比較する各リビジョン自身のベンチマーク定義を使用し、両方で計測された共通項目だけを回帰判定の対象に変更

### Fixed
- DocCの添字オーバーロードへのリンクをシグネチャによる指定に変更し、参照先を明確化
- ベンチマーク名の変更後に、過去版の計測が`unknown tasks`で停止する問題を修正

## [0.6.6] - 2026-11-03

### Changed
- `RedBlackTreeMultiSet.update(_:at:)`と`RedBlackTreeMultiMap.updateValue(_:at:)`は、有効でない添字や`endIndex`を事前条件違反として停止するよう変更。戻り値はOptionalでなくなった（source-breaking）
- 添字範囲によるViewの取得で、無効または逆順の範囲を空のViewにせず、実行時エラーとするよう変更
- `RedBlackTreeDictionary`をキーと値の組の列から作るとき、同じキーが重複した場合は値だけでなくキーも最後の組のものを残すよう統一
- `RedBlackTreeSet.remove(_:)`が、引数ではなく集合に格納されていた要素を返すよう変更
- READMEの冒頭に`std::set`との性能比較グラフを掲載し、構成を整理。コンテナ4型のAPIドキュメントへのリンクを追加
- APIドキュメントの参照先と、他実装との比較に関する記述を明確化
- CIで、手動で指定したコミットの全項目実行と、成功時のベンチマーク成果物の保存に対応

### Fixed
- 移動量0で上限付きの添字移動を行ったとき、上限に一致する位置で失敗扱いになる問題を修正

## [0.6.5] - 2026-11-01

### Changed
- パッケージの最低Swiftバージョンを6.2へ引き下げ、Swift 6.2・6.3に対応。リリース互換性のテストを追加

## [0.6.4] - 2026-11-01

### Changed
- READMEのドキュメント案内を、Swift Package Indexで公開しているAPIドキュメントへのリンクに変更
- 上限・下限探索APIのベンチマークを追加

## [0.6.3] - 2026-11-01

### Added
- 赤黒木4型に、swift-collectionsのソート済みコレクションに倣ったAPIを追加。値の範囲によるsubscript、`removeFirst(_:)`・`removeLast(_:)`、`firstIndex(after:)`・`lastIndex(before:)`、`removeSubrange(_:)`、`removeAll(where:)`など
- 赤黒木のViewに、Swift標準に倣った削除APIを追加
- 赤黒木のCoWコピー元を読み取り専用で扱う`RED_BLACK_TREE_TSAN_SAFE` traitを追加し、既定で有効化（評価中。全操作で競合がないことを保証するものではない）
- CIにThread Sanitizerのdebug・release実行と、Address Sanitizerのrelease実行を追加
- GitHub Sponsorsへのリンクを追加

### Changed
- 対応プラットフォームとして、iOS 18・tvOS 18・watchOS 11・visionOS 2以降を明示

## [0.6.2] - 2026-10-29

### Added
- swift-collections・swift-algorithms・LLVM libc++のライセンス全文を`Licenses/`に同梱し、改変コードの出典表示を明確化

### Removed
- リポジトリ内の開発用ユーティリティを整理。AtCoder 2025向けPermutation提出用ファイルの生成utilityなどを削除

## [0.6.1] - 2026-10-27

### Changed
- API Matrixと設計文書に、人向けの概要を追加

## [0.6.0] - 2026-10-18

<!-- 0.5.4から0.6.0までの利用者向け変更は、下記0.5.5に記載したAddress Sanitizer jobの追加のみ。0.5.5のタグは存在しない -->

## [0.5.5] - 2026-10-17

### Changed
- 候補CIに、Linux上でAddress Sanitizerを有効にしてdeath testを実行するjobを追加

<!-- ユーザー手作業の為反映もれあり -->
<!-- TODO: 事後的に不足を埋めること -->

## [0.5.4] - 2026-10-17

### Added
- RedBlackTreeCollectionsの4型と、NextPermutationModule・ElementBufferModule・OptionalElementBufferModuleの利用者向け文書初版を整備
- `borrowedNextPermutations()`による、`Span`を借用して結果を読む列挙APIを追加

### Changed
- パッケージの最低Swiftバージョンを6.4へ変更
- Permutationの通常APIを、実行時に寿命を検査する一時ビューを返す`NextPermutations`へ変更。結果を保持する場合は次の列挙へ進む前にコピーする（source-breaking）
- 主モジュールを`NextPermutationModule`へ変更。旧`PermutationModule`は互換の再公開入口として維持
- BareArray／OptionalArray系をElementBuffer／OptionalElementBuffer系へ改名し、モジュール名も変更。旧arrayモジュール入口と旧Viewアクセスを削除（source-breaking）
- ElementBuffer系に直接値アクセスと`MutableRef`による借用更新を整備。ElementBufferの`reference(at:)`はSwift 6.4以降で提供
- OptionalElementBufferの共通入口からの利用を`ENABLE_OPTIONAL_ELEMENT_BUFFER` traitによるopt-inとし、実験的提供の制約を文書化
- `Maintanance/`の権利表示をライブラリ本体のApache License 2.0と区別。既存許諾・第三者部分等の扱いは同フォルダのLICENSE.mdを参照

### Fixed
- 赤黒木4型の範囲`erase(_:where:)`で、predicateが投げたエラーを呼出元へ伝播するよう修正
- OptionalElementBuffer系の更新APIを修正し、仕様テストを補完

## [0.5.3] - 2026-10-10

### Changed
- リリース専用Task Registry、判断gate、訓練テンプレート、完了時cleanupを含むリリースプロセスを整備

## [0.5.2] - 2026-10-09

### Changed
- BareArrayとOptionalArrayの公開APIコメントに、所有権、非所有Viewの寿命と変更共有、軸順、境界条件、破棄、計算量を明記
- Permutation通常モードの公開APIコメントに、列挙規則、入力copy、iteratorの独立性、終端、zero-based index、値semantics、計算量を明記

## [0.5.1] - 2026-10-09

### Changed
- Permutation、OptionalArray、BareArrayのテストを、公開契約へ対応する番号付きTest as Specificationとして整理

### Fixed
- BareArrayの全公開initializerで、負の次元と`Int`で表現できない次元積を事前条件違反として停止し、zero次元は空配列として許可
- BareArrayの多次元subscriptで、連鎖書き込み時の同一View writebackだけを許可し、別storageまたは範囲外位置のView代入を停止

## [0.5.0] - 2026-10-09

### Added
- 後続の互換branchで使用するAtCoder 2025時点のPermutation sourceと、提出用単一file生成utilityを追加（0.5.0の既定APIは通常版）
- PermutationModuleの`NextPermutationsSequence.Permutation`を`Equatable`、`Hashable`(要素が`Hashable`のとき)、`CustomStringConvertible`(`[1, 3, 2]`形式)へ適合。いずれも要素の並びだけで決まる
- RedBlackTreeCollectionsのSwift-DocCカタログを追加し、4つのコレクション型、3つのRange/MappedValues View、共通操作ガイドを公開APIドキュメントとして整備
- Release構成でDocCを警告込みで検証し、artifact保存と`main`からGitHub Pagesへの自動公開を行うCIを追加
- RedBlackTreeSet / MultiSet / MultiMapの利用者向け日英ドキュメントと、4型のAtCoder 2025互換APIドキュメントを追加
- 現行API、View API、C++標準ライブラリとの対応、位置指定DSL、削除API、Index validity、品質方針、テストfixtureに関する開発者向けドキュメントを追加
- `RedBlackTreeMappedValuesView`を追加し、Dictionary / MultiMap本体およびKeyValue Range Viewのmapped valueを参照・更新・交換できるようにした
- 4型すべてに`isEnd(_:)`、`isElement(at:)`、`containsSubrange(_:)`を追加
- 4型すべてに`insert(_:hint:)`等のヒント付き挿入APIを横展開し、Set / Dictionaryに`update(_:hint:)`を追加
- RedBlackTreeMultiMapに`index(inserting:)` / `erase(exactly:)`を追加(Setと同様の横展開、`ALLOW_CROSS_TREE_INDEX && !USE_LAZY_DETACH`限定)
- Bound / BoundRangeExpressionのtop-level構築APIと、4型共通の位置・範囲評価、subscript、距離、条件付き削除APIを追加
- 1,600万要素での検索・削除ベンチマーク、実行設定、Swift / C++比較結果を追加
- 4型のTest as Specificationを初期化、走査、Index、検索、挿入、削除、Range View、プロトコル適合、Codable、値セマンティクス、遅延Sequence、整数幅境界へ拡充
- 4型のCopy-on-Write、固定seed fuzz、Index validity、性能、削除stress、death testを追加・横展開
- MappedValues / KeyValue Range / KeyOnly Range View専用の仕様テストを追加
- raw range expression、node sealing、pointer比較、木の基本操作、赤黒木fixture、raw memory / allocationを直接検証する内部テストを追加

### Changed
- PermutationModuleの`nextPermutations()`の`Index == Int`制約を外し、`String`など任意の`Collection`で使えるようにした (要素はbufferへコピーしてから並べ替えるため、入力の添字型に依存しない)
- PermutationModuleの公開型を改名 (source-breaking): `Permutations<C>.Nexts` → `NextPermutationsSequence<Base>`、`IteratorN` → `NextPermutationsSequence.Iterator`、`SubSequenceN` → `NextPermutationsSequence.Permutation`。名前空間`Permutations`は廃止。`nextPermutations()`の挙動は変更なし
- staleな赤黒木Indexのsubscript・移動を`-Ounchecked`でも検査し、確保外メモリアクセス前に具体的な`SealError`診断で停止するよう変更
- 赤黒木内部の三方比較機構 (`ThreeWayCompareResult`、`Int.__less()` / `__greater()`、関連alias / eager wrapper) をpublic APIからpackage内部境界へ縮小
- KeyOnly / KeyValue Range ViewとMappedValues Viewの内部同一性hook `_isIdentical(to:)` をpublic APIから`@inlinable internal`へ縮小 (source-breaking。View同士の`==` / `<`の結果と計算量、4型の`isTriviallyIdentical(to:)`は変更なし)
- Debug構成限定のtest fixture `RedBlackTreeBoundExpression.index(_:)` / `.debug(_:)` をpublic APIから`package`へ縮小 (Debug buildのみsource-breaking。Release構成には元々存在しない)
- 旧世代のiterator `UnsafeIterator._Obverse1`〜`_Obverse3` / `_Reverse1`〜`_Reverse3` を`COMPATIBLE_ATCODER_2025`専用へ隔離 (通常構成ではsource-breaking。互換構成の挙動は変更なし)
- 通常構成で適合型のない旧iterator protocol層 (`ObverseIterator`、`ReverseIterator`、`UnsafeIteratorProtocol`と、各wrapperの条件付き適合・`reversed()`) を`COMPATIBLE_ATCODER_2025`専用へ隔離 (通常構成ではsource-breaking。互換構成の挙動は変更なし)
- 適合型もpublic signatureからの参照もない原木の参照用protocol (`_BaseKey_EquivInterface`、`_BaseNode_PtrUniqueCompInterface`、`_Base_MultiplicityHelperProtocol`、`_pointer_type`、`_BaseNode_KeyProtocol`と既定の`__get_value(_:)`) をpublic APIから`package`へ縮小 (source-breaking。宣言は移植用資料として保持し、挙動の変更なし)
- 内部の関連型を橋渡しするprotocol (`_KeyBride`、`_PayloadValueBride`、`_MappedValueBride`、`_ElementBride`、`_Tree_IsMultiTraitInterface`) をpublic APIから`@usableFromInline package`へ縮小 (source-breaking。公開コンテナ／Viewの関連型と挙動は変更なし)
- 要素の重複可否を内部型へ注入するprotocol (`UniqueMultiplicity`、`MultiMultiplicity`) をpublic APIから`package`へ縮小 (source-breaking。`isMulti` witness、関連型、4コンテナの挙動は変更なし)
- node pointerの比較witnessを供給するprotocol (`_BaseNode_NodeCompareProtocol`) をpublic APIから`package`へ縮小 (source-breaking。`___ptr_comp` / `___ptr_range_comp` witnessと4コンテナの挙動は変更なし)
- Debug限定の`SortedSequence`とsorted range union実験実装をproduction targetからテストコードへ移動
- DocCの公開メンバーをSwift標準`Set`/`Dictionary`に近い利用目的別Topicsへ分類し、独自のIndex・Range・Bound APIと全オーバーロードへ具象型ページから辿れるように変更
- Swift-DocCおよび`UInt128`を使用する通常構成に合わせ、パッケージのmacOS最小バージョンを15へ変更
- BoundsExpression / RangeExpressionを現行のBound / Index Rangeモデルへ整理し、4型の範囲subscriptと範囲削除実装を共通化
- Indexの所属、node世代、slot再利用、Copy-on-Write後の解決規則を整理し、有効性検査を強化
- node path bitmap / sealing、pointer比較、find / insert / erase、raw range、bucket確保・再利用、Copy-on-Write周辺の内部実装を整理
- KeyOnly / KeyValue Range Viewを`RedBlackTreeView`配下へ整理し、mutable Viewとしての削除・走査・比較APIを拡充
- 通常APIと`COMPATIBLE_ATCODER_2025`互換APIのテスト配置と条件コンパイルを整理
- テスト群を4型別の連番Test as Specification、共有View、内部実装、Legacy、TestSupportへ再編
- RedBlackTreeMultiMapの利用者向け日英ドキュメントに、mapped valuesの`swapAt(_:_:)`とキー順を維持した値交換の説明を追加
- README、設計文書、APIマトリクス、ベンチマーク結果を現行実装へ更新
- `isValid(_ index:)`を`isElement(at:)`へ改名し、要素へアクセス可能かの判定に意味を明確化(4型共通)
- `isValid(_ bounds: UnboundedRange/IndexRange/IndexRangeExpression)`を`containsSubrange(_:)`へ改名(4型共通)
- Set / MultiMapの`removeSafe(at:)`を`erase(exactly:)`へ改名し、戻り値を`Bool`から削除後の`Index?`へ変更

### Fixed
- `OptionalArray3DView`のsubscriptが`depth`ではなく`height`を上限に使い、非立方形の4次元配列で有効位置を拒否または範囲外位置を許していた問題を修正
- RedBlackTreeの4コンテナで、`Decodable`が未整列入力を木の順序へ正しく再構築するよう修正し、Set / Dictionaryの一意性とMultiSet / MultiMapの重複保持を回帰テストで確認
- `OptionalArray1D` / `OptionalArray1DView`で、subscriptを通じて参照型要素を`nil`へ変更した際、`move()`済みのstorageを再度deinitializeして二重解放する問題を修正
- 異なるツリー、削除済みnode、世代の異なる再利用slotに属するIndexを誤って有効と扱う問題を修正
- Copy-on-Writeで分岐した木におけるIndex解決、node世代の継承、stale Index判定を修正
- Bounds / Index Rangeの解決、距離、比較、条件付き削除、逆順・空範囲の処理を修正
- RedBlackTreeMultiMapの`index(inserting:)`が重複キーを一意挿入として扱っていた問題を修正
- 空の4型コンテナおよびMappedValues / KeyValue / KeyOnly Viewに対する削除系APIが、要素を削除しない場合にも不要なCopy-on-Writeを発生させる問題を修正
- UnsafeTreeV2のテスト用fixture setterが`.nullptr` / `.end` sentinelを通常nodeとして解決しクラッシュする問題を修正
- bucket終端、fresh / recycle pool、payload layout、pointer advance / distance / comparison周辺の不整合を修正

### Removed
- RedBlackTreeBoundExpression V2の旧実装を削除
- 旧Array-based treeの重複実装をLegacyへ隔離し、復旧不能または現行テストと重複するテスト・補助実装を削除
- 型別Test as Specificationへ移管済みの旧dictionary / multiset / multimap / fatalError / root直下テストを削除
- `Bound`/`BoundRangeExpression`を引数に取る`isValid(_:)`を削除(評価が常に安全なため事前判定が不要。空判定は`collection[bounds].isEmpty`で代替)
- PermutationModuleの全順列列挙系(`unsafePermutations()`、`Permutations.All`、`IteratorA`、`SubSequenceA`)および`unsafe`系の公開初期化経路(`unsafeNextPermutations()`、`Permutations.Nexts.init(safe:)`/`init(unsafe:)`)を削除し、`nextPermutations()`のみを公開APIとして残した(ソース破壊的変更)
- Range Viewの`unranged()`と、それ専用のプロトコル(`ScalarBaseInit`/`KeyValueBaseInit`)および`_create(_:)`要件を削除(ソース破壊的変更)

## [0.4.4] - 2026-09-24

### Added
- バケットキューと走査処理のテストを追加
- ベンチマーク結果と実行設定を追加

### Changed
- BoundsExpression、インデックス比較、バケット管理周辺の内部実装を整理
- CIのdebug / releaseテスト構成を整理
- READMEとベンチマーク結果を更新

### Fixed
- オフセット計算時のオーバーフロー検査を追加
- 内部実装のリファクタリングに伴う不整合を修正

## [0.4.3] - 2026-09-23

### Added
- メモリレイアウトと品質方針に関するドキュメントを追加
- Int32 / Int128を使用するSet / Dictionaryのテストを追加
- GitHub ActionsにAddress Sanitizerによる検証を追加

### Changed
- CIログから不要なverbose出力を削減
- パフォーマンステストの出力をblack holeへ変更
- Package.swiftでDocumentationをビルド対象から除外

### Fixed
- バケット終端、capacity、メモリアラインメント周辺のテストと実装を修正

## [0.4.2] - 2026-09-22

### Added
- BareArrayModuleを追加
- OptionalArrayModuleを追加
- `ENABLE_LEGACY_TREE_LOWER_UPPER_BOUND` traitを追加
- `USE_INT128` traitを追加
- AtCoder 2025とのAPI互換性を確認するテストを追加
- RedBlackTreeCollectionsの内部設計、メモリ安全性、Copy-on-Write、Rangeに関するドキュメントを追加
- バケットとノードのメモリレイアウトに関するテストを追加
- ベンチマーク設定と結果を追加

### Changed
- Swift tools versionを6.2へ更新
- RedBlackTreeCollectionsのlower/upper bound探索でレガシー実装を切り替え可能にし、デフォルトを新実装へ変更
- 単一のbounds expression評価とRedBlackTreeDictionaryのdefault subscriptを最適化
- READMEとベンチマーク結果・差分レポートを更新

### Fixed
- BareArray / OptionalArrayのテストを追加し、既存テストを修正
- RedBlackTreeCollectionsの比較・bounds・find周りの実装を修正
- Swift 6.2でのComparable / Equatable適合に関するコンパイル互換性を修正
- deprecatedなSet / MultiSetの`remove(at:)`でendIndexを不正なインデックスとして扱うよう修正

### Removed
- Rigid系の実験コードを削除

## [0.4.1] - 2026-06-04
### Added
- Benchmarksパッケージを追加し、RedBlackTreeDictionary / RedBlackTreeSetのベンチマーク結果を整理
- Death test / fatal error系のテストを整理・追加
- RigidArray系の実験コードを追加

### Changed
- RedBlackTreeModuleからRedBlackTreeCollectionsへの移行後の互換性・deprecated APIを調整
- テスト・ベンチマーク用ターゲット構成を整理
- README / LICENSE / Package.swiftを更新

### Fixed
- 互換性維持のためのdeprecated APIを修正
- コンパイルエラーとテストを修正

### Removed
- 旧Tests/Benchmarks・Tests/Executables系の実験ターゲットを整理・削除

## [0.4.0] - 2026-06-01
### Changed
- RedBlackTreeModuleをRedBlackTreeCollectionsへリネーム
- Package.swiftのターゲット構成をRedBlackTreeCollections向けに更新

## [0.3.4] - 2026-06-01
### Added
- CollectionBenchmarks / Benchmark7を追加
- RedBlackTreeSetのreserveCapacityテストを追加
- `LazyDetach` / `_KeyOnly_FindEqual`など内部実装を追加
- Benchmark.Chartsを追加

### Changed
- RedBlackTreeSet / MultiSet / MultiMap / DictionaryのIndex・Sequence・RangeExpression・SetAlgebra周りを更新
- bounds / find / iterator / copy-on-write周りの内部実装を大きく整理
- benchmarkとREADMEを更新

### Fixed
- set algebra、ensureCapacity、find、index、iterator周りの不具合を修正
- コンパイル警告とテストを修正

### Removed
- 一部の実験用executable / benchmarkターゲットを削除
- 不要なコメントアウト・dead codeを削除

## [0.3.3] - 2026-05-13
### Added
- SetAlgebra関連の実装とテストを追加・拡充
- `pop` / `removeFirst` / `removeLast` / min-max / count周りの操作を追加・調整
- ベンチマークを追加・更新

### Changed
- UnsafeIndexV3 / RawRange / iterator / tied buffer proxy周りを更新
- `@inlinable` / `@usableFromInline` / `@inline(__always)`周りの指定を整理
- 互換性維持用APIとdeprecated APIを整理

### Fixed
- 互換性、テスト、ベンチマークを修正

## [0.3.2] - 2026-05-10
### Added
- LRU / Memoizeのhandle実装を追加
- UnsafeTreeV2 / RawBuffer / RawRangeのdeprecated互換APIを追加
- coverage・テストを追加

### Changed
- UnsafeIteratorのKey / KeyValue / MappedValue / Payload周りを更新
- RawBuffer、Bucket、FreshPool、TiedRawBuffer周りの内部実装を整理
- three-way compareとポインタ比較周りを整理

### Fixed
- 互換性とテストを修正
- コンパイル警告を削減

## [0.3.1] - 2026-05-06
### Added
- RedBlackTreeDictionary / Set / MultiSet / MultiMapを機能別ファイルへ分割
- Codable / Equatable / Hashable / Comparable / CustomReflectable / Literal / Sendable / Sequence / Subscript / ReserveCapacity系の実装ファイルを追加
- UnsafeIteratorのTiedIndexingとRawRange関連を追加

### Changed
- RedBlackTreeModule配下の実装を`Implements`以下へ大きく再配置
- BoundsExpression / RangeExpression / UnsafeIndexV3 / UnsafeTreeV2 / RawBuffer / __tree周りのファイル構成を整理
- Package.swiftとGitHub Actionsを更新
- バッファ確保・capacity growth・deallocation周りを調整

### Fixed
- tied raw bufferのdeallocation、初期化チェック、iterator周りの不具合を修正
- 互換性とテストを修正

### Removed
- 旧配置のファイルと一部deprecatedコードを削除

## [0.3.0] - 2026-02-23
### Added
- README.ja.mdを追加
- BoundsExpressionの新API（RedBlackTreeBoundExpression / RedBlackTreeBoundRangeExpression）を追加
- UnsafeIndexV3とRawRangeExpression系を追加
- UnsafeIteratorにObverse/Reverse系のバリエーションを追加

### Changed
- BoundsExpression関連の配置と実装を更新（BoundExpression→BoundsExpression）
- UnsafeIndexV2をDeprecatedに移動
- README/Package.swiftの更新・整理

### Fixed
- release buildの修正
- テストの修正
- protocol conformanceの修正

### Removed
- death testをスキップ（テスト設定の変更）

## [0.2.28] - 2026-01-25
### Changed
- UnsafeTreeV2の内部実装を整理
- Memoizeの内部実装を整理
### Fixed
- テストの修正

## [0.2.17] - 2026-01-25
### Changed
- BoundsExpression / RangeExpressionの実装を調整
- allocation / erase周りの実装を調整
### Fixed
- ensureCapacity関連の修正
- テストの修正

## [0.2.16] - 2026-01-25
### Added
- BoundsExpressionを追加（Dictionary / Set / MultiSet / MultiMap）
- RangeExpressionを追加（Dictionary / Set / MultiSet / MultiMap / Slice）
- UnsafeIndexV2を追加
- UnsafeTreeV2のDebug/Testing（Graphviz等）を追加
### Changed
- イテレーターの実装を更新（RedBlackTreeIteratorV2など）
- Deprecated APIを整理

## [0.2.15] - 2026-01-05
### Added
- UnsafeTreeV2を追加
- Benchmarksを追加/更新
### Removed
- RedBlackTreeSlice（旧実装）を削除

## [0.2.14] - 2025-12-27
### Changed
- Deprecated APIの調整
- テストの整理

## [0.2.13] - 2025-12-27
### Changed
- READMEの更新
- 逆順イテレーター周りの調整

## [0.2.12] - 2025-12-26
### Added
- 互換性維持のためのDeprecated APIを追加

## [0.2.11] - 2025-12-25
### Changed
- Base/Protocol構成の整理（内部実装のリファクタリング）

## [0.2.10] - 2025-12-24
### Fixed
- Memoizeの修正

## [0.2.9] - 2025-12-24
### Changed
- Memoizeの調整

## [0.2.8] - 2025-12-24
### Added
- KeyValueIterator等の追加
### Removed
- RedBlackTreeMap（型/実装/テスト）を削除

## [0.2.7] - 2025-12-09
### Changed
- Key iterator周りの調整
### Fixed
- テストの修正

## [0.2.6] - 2025-12-05
### Changed
- `__tree`の内部実装を更新

## [0.2.5] - 2025-12-03
### Changed
- three way comparator周りの実装を更新
- テストの修正

## [0.2.4] - 2025-11-03
### Fixed
- Index周りの軽微な修正

## [0.2.3] - 2025-11-03
### Fixed
- Index周りの軽微な修正

## [0.2.2] - 2025-10-26
### Changed
- llvm(`__tree`)由来のlower/upper bound実装更新を反映（unique側の探索実装を調整）
- リファクタリング・リネーム
### Fixed
- テストの修正

## [0.2.1] - 2025-10-20
### Added
- サブシーケンスのサブスクリプトにRangeExpression対応を追加
### Fixed
- DictionaryとMapのinsertのバグを修正

## [0.2.0] - 2025-10-12
### Added
- RedBlackTreeMapを追加
- RedBlackTreeIndexを追加
- RedBlackTreeSliceを追加
- RangeExpression対応を追加
### Changed
- RedBlackTreeMultiMapのKeyValueをタプルから構造体に変更
- IndexをRedBlackTreeIndexに変更
- SubSequenceをRedBlackTreeSliceに変更
- 内部Indexの比較アルゴリズムを変更
- プロトコル構成の変更
- `_unsafe`サブスクリプトを`unchecked`に変更
### Fixed
- Xcodeでコード補完が効きにくい不具合の修正

## [0.1.44] - 2025-9-3
(AtCoder 2025搭載版です)

## [0.1.43] - 2025-9-3

## [0.1.42] - 2025-8-22

## [0.1.41] - 2025-8-10

## [0.1.40] - 2025-8-3

## [0.1.39] - 2025-7-30

## [0.1.38] - 2025-7-21
### Changed
- tree+base.swiftファイルの更新（PR #38）
- tree.swiftファイルの更新
- tree+insert.swiftファイルの更新
- left unsafe実装の継続改善
- テストの重量化対応
### Fixed
- Copilotによるコードレビュー対応

## [0.1.37] - 2025-7-21
### Changed
- left unsafe実装の改善（PR #36）
- root ptr関連の修正
- tree.swiftファイルの更新
- find、equal関連のアルゴリズム修正
### Fixed
- CHANGELOGに記載されていなかったバージョン0.1.32-0.1.36を追加
- バージョン0.1.31の日付を修正
- Copilotによるコードレビュー対応

## [0.1.36] - 2025-7-21
### Changed
- left unsafe関連の実装修正

## [0.1.35] - 2025-7-17
### Changed
- テストの修正
- メモ機能の削除
- 0.1.30-0.1.32のチューニングをリバート

## [0.1.34] - 2025-7-14
### Removed
- Copy-on-Write機能を削除
### Changed
- テストの修正
- リファクタリング

## [0.1.33] - 2025-7-13
### Added
- memoize cache機能を追加

## [0.1.32] - 2025-7-11
### Changed
- un-inline化
- テストの修正
- 成長係数の調整
- コメントの追加

## [0.1.31] - 2025-7-9
### Added
- MemoizePack及びMemoizeCacheを追加
### Changed
- 対応プラットフォームバージョンを変更

## [0.1.30] - 2025-6-30
### Added
- init(naive:)を追加
### Changed
- 初期化コードの修正

## [0.1.29] - 2025-6-28
### Changed
- 内部実装の改善

## [0.1.28] - 2025-6-14
### Added
- MultiSetにmeld及びmeldingメソッドを追加
- MultiMapにmeld及びmeldingメソッドを追加

## [0.1.27] - 2025-6-14
### Fixed
- タグミス修正

## [0.1.26] - 2025-6-9
### Changed
- 各種シーケンスをequatable適用

## [0.1.25] - 2025-6-8
### Added
- 各種シーケンスにシーケンス生成メソッドを追加
### Changed
- RawIndexを用いるforEachを非公開扱いに降格
- rawIndicesを非公開扱いに降格
- 辞書やmultimapのkeys及びvaluesをプロパティからメソッドに変更

## [0.1.24] - 2025-6-7
### Changed
- ビルド時の警告を抑制

## [0.1.23] - 2025-6-7
### Added
- RangeExpression用のisValidメソッドを追加
### Changed
- isValidメソッドの判定条件をsubscriptやremoveで利用可能な範囲に限定する変更

## [0.1.22] - 2025-6-5
### Changed
- チューニング

## [0.1.21] - 2025-6-3
### Added
- forEachを追加
### Removed
- RawIndexedItetator及びRawIndexedSequenceと関連プロパティの削除
### Changed
- 内部APIの整理改変

## [0.1.20] - 2025-5-31
### Fixed
- タグミス修正

## [0.1.19] - 2025-6-2
### Fixed
- タグミス修正

## [0.1.18] - 2025-5-31
### Added
- `Range<Index>`相当のシーケンスを追加
### Removed
- Pointer(Index)のStrideable対応を削除
- over,underを削除

## [0.1.17] - 2025-5-27
### Added
- over及びunderを追加
- Pointerにover及びunderの判定を追加
### Changed
- Pointer(Index)をStrideableに対応
- BidirectionalCollection適合のIndexがIntからPointerに変更
- enumerated()を`___enumerated`()にリネームし、非公開扱いに変更

## [0.1.16] - 2025-5-27
### Added
- RedBlackTreeMultiMapを追加
- equalRangeメソッドを追加
- RedBlackTreeDictionaryにcontains(forKey:)、min()、max()を追加
### Changed
- RedBlackTreeMultisetをRedBlackTreeMultiSetに名称変更
- `___equal_range`メソッドをinternalに変更

## [0.1.15] - 2025-5-24
### Added
- popFirstメソッドを追加
- elements(in:)メソッドを追加
- 辞書にmergeとmergingメソッドを追加
- 辞書にmapValuesとcompactMapValuesメソッドを追加
- 辞書にfilterメソッドを追加
- 辞書にExpressibleByArrayLiteral適用を追加
### Changed
- setやmultisetの添え字による要素範囲取得をdeprecatedに変更

## [0.1.14] - 2025-5-10
### Changed
- nextPermutations()をunsafeNextPermutations()に名前変更
### Added
- イテレーター使用時にコピー動作をするnextPermutations()を追加

## [0.1.13] - 2025-2-1
### Fixed
- Indexの内部メンバーを削除

## [0.1.12] - 2025-1-27
### Added
- Indexにメンバーを追加

## [0.1.11] - 2025-1-26
### Fixed
- Tagの打ち直し

## [0.1.10] - 2025-1-26
### Added
- IndexSequenceを追加

## [0.1.9] - 2025-1-24
### Fixed
- コードカバレッジの改善

## [0.1.8] - 2025-1-24
### Changed
- Index比較アルゴリズムを修正

## [0.1.7] - 2025-1-19
### Added
- ClosedRangeを利用するメソッドの追加
- SubsequenceにisValid(index:)を追加
### Changed
- Rangeの範囲間違いを修正

## [0.1.6] - 2025-1-17
### Added
- `_MemoizeCacheCoW`を追加
### Changed
- Nodeのレイアウトを変更

## [0.1.5] - 2025-1-13
### Added
- `_MemoizeCacheLRU`を追加
- `_MemoizeCacheStandard`を追加
- `_MemoizeCacheBase`にinfoを追加
- バッファの成長サイズ計算式を変更

## [0.1.4] - 2025-1-8
### Added
- `_MemoizeCacheBase`にキャパシティ上限機能を追加
- `_MemoizeCacheBase`のinitにキャパシティ上限値パラメータを追加
### Changed
- ManagedBufferの期待確保サイズではなく、実確保サイズをキャパシティ値として用いるよう変更
- バッファの成長サイズ計算式と係数を変更
- `___RedBlackTreeMapBase`を`_MemoizeCacheBase`に名称変更

### Fixed
- `___RedBlackTreeMapBase`の`_tree`メンバーをinternalに変更

## [0.1.3] - 2025-1-8
### Removed
- Ouncheckedフラグの再追加と再削除

## [0.1.2] - 2025-1-7
### Fixed
- リリースミスの解消

## [0.1.1] - 2025-1-7
### Added
- remove(contesntsOf:)を追加
- insert(contesntsOf:)を追加
- RedBlackTreeSetにSetAlgebraを追加
### Changed
- contains(:)を変更
- 初期化方式の変更
- count(_:)をcount(of:)に変更

## [0.1.0] - 2025-1-2
### Added
- ジャッジ用の初期バージョン
