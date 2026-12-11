# Thread Sanitizerで保留しているテスト

この文書は、共有元を手放した後の並行CoWについて、TSanでの保留範囲と根拠、再確認の条件を記録するメンテナ向け文書である。2026-12-11時点の実装・テストと、RBT-121 #1602・#1604・#1605の調査記録に基づく。

## 保留の範囲

共有元を手放してから、別々のコピーを並行に変更する`AfterSourceReleased`系16本を、`#if !THREAD_SANITIZER`で囲んでいる。同一変数を複数スレッドから変更するテストではない。

| テストファイル | 本数 | 対象操作 |
| --- | ---: | --- |
| [Set](../../../Tests/RedBlackTreeTests/RedBlackTreeSet/RedBlackTreeSet_98_ConcurrencyTests.swift) | 6 | 挿入、削除、erase(exactly:)、条件付き削除、Boundによる削除、Range ViewのpopFirst |
| [MultiSet](../../../Tests/RedBlackTreeTests/RedBlackTreeMultiSet/RedBlackTreeMultiSet_98_ConcurrencyTests.swift) | 3 | eraseUnique、eraseMulti、Boundによる削除 |
| [Dictionary](../../../Tests/RedBlackTreeTests/RedBlackTreeDictionary/RedBlackTreeDictionary_98_ConcurrencyTests.swift) | 6 | subscriptの更新・挿入・削除、Boundによる削除、Range ViewのpopFirst、MappedValues ViewのswapAt |
| [MultiMap](../../../Tests/RedBlackTreeTests/RedBlackTreeMultiMap/RedBlackTreeMultiMap_98_ConcurrencyTests.swift) | 1 | Boundによる削除 |

[ci.yml](../../../.github/workflows/ci.yml)のTSanジョブは、`--sanitize thread`とともに`-Xswiftc -DTHREAD_SANITIZER`を渡す。この定義がある場合だけ16本をビルド対象から外す。通常テストとASanでは定義せず、引き続き実行対象にする。他の並行利用テストはTSanでも残している。

`THREAD_SANITIZER`はテストを選別するコンパイル条件であり、製品の実装を切り替えるtraitではない。TSanで保留テストを再確認するときは、この定義を付けずにビルドする。

## 報告される読み書き

他の所有者が共有ストレージを読んで複製し、その参照を手放した後、残った所有者が一意と判定して元ストレージへ書き込む。この所有権の移行をTSanが同期として認識せず、前の読み取りと後の書き込みを競合として報告する、というのが調査に基づく判断である。

赤黒木・ManagedBuffer・生ポインタを含まない、通常のクラスと`isKnownUniquelyReferenced`だけのCoWでも、次の結果を得た。

| 環境 | 共有元を更新前に解放（Plain） | 共有元を更新終了まで保持（Held） |
| --- | --- | --- |
| macOS / Swift 6.4.2 | 5回中5回でTSan報告 | 5回とも報告なし |
| Ubuntu 24.04 / Swift 6.4.3 / x86_64 | 5回中5回でTSan報告 | 5回とも報告なし |

当時の本体9テストもmacOSのDebug + TSanで個別に1回ずつ実行し、値の検査はすべて成功した。7本で報告があり、erase(exactly:)とDictionaryの既存値更新では、その1回には報告がなかった。Removeの報告を追ったところ、共有元の探索・コピー中の読み取りと、一意になった所有者による更新の組であり、小再現と対応していた。

手元のランタイムでは、一意性判定のfast pathにTSanのacquire通知がないことも確認している。Linux配布ランタイムの命令列は未確認である。また、この個別実行の記録は当時の9本についてのもので、現行16本すべての報告を個別に再現・分類した結果ではない。

この根拠から、残る報告を赤黒木固有の同期不足として扱って製品にロックやTSan向け注釈を追加する対応は採らず、TSan時だけ保留している。別の読み書きの組による報告まで、この理由で一括して除外しない。

## 修正済みの寿命不具合との区別

同じテスト群は、CoWで`self`をコピー先へ切り替えた後、解放済みの複製元ノードを読んでしまう不具合も検出していた。これはTSanの報告上の問題とは別の、実際の寿命不具合である。

現在は`ensureUniqueKeepingPrevious()`・`ensureUniqueAndCapacityKeepingPrevious()`とView側の保持処理により、ポインタの対応付けが完了するまで`withExtendedLifetime(previous)`でコピー元を保持する。詳細は[Copy on Writeの設計](Design/Design-CopyOnWrite.md)を参照。

回帰テストは通常のDebug・ASanの実行対象に残す。特に、Set・DictionaryのRange Viewを変数に取り出して`popFirst`する2本は、修正前でもDebugでは通り、ASanで寿命不具合を検出したため、ASanでの実行を回帰検出に必要とする。共有元を保持するテストへ置き換えると、この不具合を検出する条件まで失うため、TSanの警告を消す目的でテスト条件を変更しない。

## 再確認と保留解除

再確認の契機は、CIで使用するSwiftのバージョン更新、または一意性判定時のTSan同期通知を含むランタイムの提供とする。調査時点のSwift公開ソースmainには関連する通知があったが、使用中の配布ランタイムに含まれるかは別に確認する。

1. 対象の環境で小再現のPlain・Heldを各5回実行する。
2. Plainでも報告が出なくなったら、`THREAD_SANITIZER`を定義せず、本体の保留テストをTSanで個別に複数回実行する。
3. 値の検査とTSanの両方を確認し、各テストの保留解除を判断する。

1回報告が出ないだけでは解除の根拠にしない。確認したSwift・OS・構成と結果を記録する。再確認のためのCI追加・変更や、上流への報告は別の作業として扱う。
