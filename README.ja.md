<!-- このREADME.ja.mdを正本とします。README.mdは、この文書の英訳コピーです。 -->
# swift-ac-collections

[English](README.md) | 日本語

[![Platforms](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fnarumij%2Fswift-ac-collections%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/narumij/swift-ac-collections)
<br>
[![CI](https://github.com/narumij/swift-ac-collections/actions/workflows/ci.yml/badge.svg?event=pull_request)](https://github.com/narumij/swift-ac-collections/actions/workflows/ci.yml?query=event%3Apull_request)
[![Swift](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fnarumij%2Fswift-ac-collections%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/narumij/swift-ac-collections)
[![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)


swift-ac-collectionsは、赤黒木によるコンテナを主力とした、いくつかのデータ構造を提供します。

赤黒木では、多重集合や多重マップを含む、常時ソート済みコンテナをフルセットで提供しています。

赤黒木は頻繁な削除挿入とソート順に基づく頻繁な問い合わせの双方が必要な場合に有用です。同様のことを標準配列や標準集合で行う場合に比べて圧倒的短時間で行えます。

## 赤黒木コンテナ

| | 重複なし | 重複あり |
| --- | --- | --- |
| 値の集合 | [RedBlackTreeSet](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/redblacktreecollections/redblacktreeset) | [RedBlackTreeMultiSet](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/redblacktreecollections/redblacktreemultiset) |
| キーと値 | [RedBlackTreeDictionary](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/redblacktreecollections/redblacktreedictionary) | [RedBlackTreeMultiMap](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/redblacktreecollections/redblacktreemultimap) |

4型ともCopy-on-Writeによる値セマンティクスを備え、境界検索、Indexによる操作、hint付き挿入、範囲ビューに対応しています。C++の`set`・`multiset`・`map`・`multimap`に相当する選択肢をSwiftで使えます。

## 使用例

```swift
import AcCollections

var schedule = RedBlackTreeMultiMap<Int, String>()
schedule.insert(key: 900, value: "朝会")
schedule.insert(key: 1030, value: "レビュー")
schedule.insert(key: 1030, value: "面談")
schedule.insert(key: 1300, value: "昼食")

// 10:30の最初の予定を取り消す
schedule.remove(at: schedule.lowerBound(1030))

// 10:00以降の次の予定と、その前後
let next = schedule.lowerBound(1000)
print(schedule[next])                           // (key: 1030, value: "面談")
print(schedule[schedule.index(before: next)])   // (key: 900, value: "朝会")
print(schedule[schedule.index(after: next)])    // (key: 1300, value: "昼食")
```

## 性能

`RedBlackTreeSet<Int>`とC++の`std::set`を同じ環境で比較した結果です。

*検索ヒットするケース、1要素あたりの時間（1〜16M要素）。Apple Silicon・macOS、Swift 6.4 Release。`std::set`は同じ環境で計測。*

![std::set と RedBlackTreeSet の検索性能比較（成功する検索、16Mまで）](Benchmarks/versus%20STL%2016M/01%20successful%20lookups.png)


*ランダムな順に要素を削除するケース、1要素あたりの時間（1〜16M要素）。測定条件は上と同じ。*

![std::set と RedBlackTreeSet の削除性能比較（ランダム削除、16Mまで）](Benchmarks/versus%20STL%2016M/01%20random%20removals.png)


## 導入

Swift 6.2以降が必要です。

`Package.swift`のパッケージ依存に追加します。

```swift
.package(
  url: "https://github.com/narumij/swift-ac-collections",
  from: "0.9.4")
```

利用するターゲットの依存に追加します。

```swift
.product(name: "AcCollections", package: "swift-ac-collections")
```

ソースコードからインポートします。

```swift
import AcCollections
```

ノードのメモリ使用量を抑えたい場合は、`.package(...)`に`traits: ["USE_COMPACT_NODE_METADATA"]`を追加できます。単一の木で確保できるノード数の上限が小さくなる代わりに、ノードのメタデータを小さくします。

## ドキュメント

- 入門ガイド：[Set](Documentation/RedBlackTreeSet.ja.md)、[MultiSet](Documentation/RedBlackTreeMultiSet.ja.md)、[MultiMap](Documentation/RedBlackTreeMultiMap.ja.md)
- [よく使う操作](Sources/RedBlackTreeCollections/RedBlackTreeCollections.docc/CommonOperations.md)
- [APIドキュメント](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/redblacktreecollections)
- C++との対応：[`std::set`](Documentation/Compatibility/set.ja.md)、[`std::multiset`](Documentation/Compatibility/multiset.ja.md)、[`std::map`](Documentation/Compatibility/map.ja.md)、[`std::multimap`](Documentation/Compatibility/multimap.ja.md)
- [メモリ安全性の設計](Documentation/MemorySafety.ja.md)

## 同梱の機能

赤黒木の4型のほかに、[順列](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/nextpermutationmodule)と[バッファ](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/elementbuffermodule)を同梱しています。

次の機能は、traitを有効にしたときだけ使えます。実験的な機能のため、APIは変更される可能性があります。

- `ENABLE_OPTIONAL_ELEMENT_BUFFER`：[`OptionalElementBuffer`](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/optionalelementbuffermodule)
- `ENABLE_EXPERIMENTAL_LRU`：コピーできない`LRUCache<Key, Value>`

```swift
.package(
  url: "https://github.com/narumij/swift-ac-collections",
  from: "0.9.4",
  traits: ["ENABLE_OPTIONAL_ELEMENT_BUFFER"]),
```

## AtCoder

AtCoder 2025のジャッジと同じ版は`release/AtCoder/2025`、互換版は`compatible/AtCoder/2025`ブランチです。

```swift
.package(
  url: "https://github.com/narumij/swift-ac-collections",
  branch: "release/AtCoder/2025"),
```

## その他

名前が `_` で始まる宣言は内部実装用であり、`public` であっても公開APIとしての互換性は保証しません。

## ライセンス

このライブラリは [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0) に基づいて配布しています。

RedBlackTreeCollectionsの`__tree`は LLVM による実装をもとに改変したものであり、オリジナルのライセンスに関しては  
[LLVM libc++のライセンス](Licenses/LLVM-libcxx.txt) をご参照ください。

Swift Collections・Swift Algorithmsなどの第三者由来コードのライセンスは、[Licenses](Licenses/README.md)に収録しています。

---

不具合報告や機能追加の要望は、Issue または Pull Request でお気軽にお寄せください。  
