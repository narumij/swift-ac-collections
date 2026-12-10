# Indexと範囲の妥当性判定

現行の公開APIは、要素の存在を`isElement(at:)`、終端を`isEnd(_:)`、範囲の包含を`containsSubrange(_:)`で判定する。公開APIに`isValid(_:)`はない。

## 現行の公開API

対象コレクション:

- `RedBlackTreeSet`
- `RedBlackTreeMultiSet`
- `RedBlackTreeDictionary`
- `RedBlackTreeMultiMap`

| 宣言 | 定義場所 | 判定内容 | `endIndex` / 空範囲 |
|---|---|---|---|
| `isElement(at: Index)` | 各型の `+Index.swift` | Indexを対象の木で解決でき、世代が一致し、実体のある要素へアクセスできること | `endIndex` は `false` |
| `isEnd(_ index: Index)` | 各型の `+Index.swift` | Indexを対象の木で解決でき、有効な終端を指すこと | `endIndex` は `true` |
| `containsSubrange(_ bounds: IndexRange)` | 各型の `+RangeExpression.swift` | 両端のIndexを安全な内部範囲へ変換でき、下端が上端以下であること | 正しい空範囲は `true` |
| `containsSubrange(_ bounds: IndexRangeExpression)` | 各型の `+RangeExpression.swift` | 相対範囲を解決でき、解決後の下端が上端以下であること | 正しい空範囲は `true` |
| `containsSubrange(_ bounds: UnboundedRange)` | 各型の `+RangeExpression.swift` | 木全体を表す内部範囲の順序が正しいこと | 通常は `true` |

### 単一位置の判定

| 状態 | `isElement(at:)` | `isEnd(_:)` |
|---|---:|---:|
| 現在アクセス可能な要素 | `true` | `false` |
| 対象の木の有効な`endIndex` | `false` | `true` |
| 解決不能なIndex、世代不一致、回収済みノード | `false` | `false` |

`endIndex`は範囲の境界として使用できるが、要素ではない。要素アクセスの前提確認には`isElement(at:)`を使う。

`Bound`の単数subscriptは解決不能時に`nil`、範囲subscriptは成立しない式に対して空Viewを返すため、別の事前判定APIは不要である。

### 範囲の判定

Index範囲に対する `containsSubrange` は、範囲内に要素が存在するかを判定しない。判定の中心は次の2点である。

1. 安全な端点を内部ノード範囲へ解決できること。
2. 下端と上端が同じか、木の順序で下端が上端より前にあること。

そのため、`lowerBound == upperBound` の空範囲は有効である。一方、下端が上端より後ろにある逆転したIndex範囲は無効である。

`BoundRangeExpression` は異なる意味論を持つ。逆転した式をView APIへ渡しても空範囲へサニタイズされ、クラッシュしない。したがって事前の妥当性判定は不要であり、結果を確認したい場合は `collection[bounds].isEmpty` を使用する。

## IndexとCoW

Indexはキーによる検索条件ではなく、ノードのポインタ・タグ・世代と、生成元のend nodeのポインタ・タグ・世代を保持する。
対象の木のend nodeと保存済みのend情報が一致し、保存したポインタが要素を持つ場合は、そのポインタの世代を検査する。それ以外はタグから対象の木のノードへ解決し、終端・値の有無・世代を確認する。

CoWで分岐した木では、対応するノードが残っていれば、コピー前のIndexを引き続き使用できる。別の分岐での変更だけを理由に無効とはしない。元のストレージが解放されても、そのポインタを読まず、対象の木から再解決する。

ただし、Index同士の`==`は対象の木での再解決を行わない。分岐前のIndexと分岐後に取得したIndexは、同じ位置に解決できても等しいとは限らない。分岐前のIndexを使って終端を判定する場合は、保存した`endIndex`との比較ではなく、対象コレクションの`isEnd(_:)`を使う。要素として利用できるかは`isElement(at:)`で判定する。

無関係なコレクションから取得したIndexの使用は事前条件違反であり、検出を保証しない。また、ノードの再利用後に世代が周回して一致した場合、過去の要素との同一性は保証しない。これらの判定は、任意のIndexの由来を証明するAPIではない。

### Index解決の状態表

| Indexの状態 | 同じ木 | CoWで分岐した木 |
|---|:---:|:---:|
| 健全 | o | o |
| 世代違い | x | x |
| 元ストレージ解放済み | - | o |
| 元ストレージ解放済み + 世代違い | - | x |

oは対象の木に対応ノードが存在し、解決できる場合、xは拒否、-は該当なしを表す。
回収済みで値を持たないノードは要素として使用できない。終端は有効な位置として解決できるが、要素ではない。

CoWで分岐した木は、Indexの解決では別の木として扱う。旧CROSS・LAZY構成の切り替えは削除済み。

## 集合演算によるIndexの失効

SetとMultiSetの`formUnion`・`formIntersection`・`formSymmetricDifference`・`formDifference`は木を再構築するため、`endIndex`を含む既存のIndexをすべて無効にする。結果に同じ要素が残っていても、Indexは取り直す必要がある。これは、対応ノードを保つCoWのコピーとは異なる。

失効したIndexの再利用は事前条件違反であり、`isElement(at:)`などによる検出は保証しない。古いIndexが別の要素に解決される場合もある。SetやDictionaryの`merge`を、この再構築による失効の対象には含めない。

## Viewの判定

Range ViewおよびMappedValues Viewの`isElement(at:)`は、解決した要素がViewの半開範囲内にあることも確認する。
`isEnd(_:)`は基底コンテナの終端ではなく、View自身の`endIndex`を判定する。その位置が基底コンテナ内の要素を指す場合もある。
Viewには公開の`containsSubrange(_:)`はない。

## 内部とテスト側の`isValid`

- `UnsafeTreeV2.isValid(range:)`は内部範囲の端点順序を検査する。
- 旧名の`isValid`ヘルパーと`BalancedSequence`はTests側にあり、製品の公開APIではない。
- AtCoder 2025の旧APIは本線から削除済み。互換実装は`compatible/AtCoder/2025`、搭載版は`release/AtCoder/2025`ブランチを参照する。
