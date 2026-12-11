<!-- Remove.ja.mdを正本とし、Remove.mdはその英訳とします。 -->

# 要素の削除

[English](Remove.md) | 日本語

範囲を指定した削除には、Viewの`erase()`や`erase(where:)`を利用できる。

View による削除では、削除中の走査位置管理を利用者側に露出させず、
範囲の指定と削除処理を分離できる。

また、範囲の指定にインデックス指定の他に位置指定 DSL も利用できる。

値指定

| 型 | 一致する要素を1つ削除 | 一致する要素をすべて削除 |
|---|---|---|
| Set | `remove(_:)` | 同左（重複なし） |
| Dictionary | `removeValue(forKey:)` | 同左（キーの重複なし） |
| MultiSet / MultiMap | `eraseUnique(_:)` | `eraseMulti(_:)` |

`eraseUnique(_:)`は削除したかを`Bool`で返し、`eraseMulti(_:)`は削除件数を返す。

インデックス指定または無指定

| 削除対象 | 無条件 | 条件付き |
|---|---|---|
| **単一** | `.remove(at:)`, `.erase(_:)` | - |
| **範囲** | `[Range].erase()` | `[Range].erase(where:)` |
| **全体** | `.removeAll(keepingCapacity:)` | `.erase(where:)` |

位置指定 DSL

| 削除対象 | 無条件 | 条件付き |
|---|---|---|
| **単一** | `.erase(_:)` | - |
| **範囲** | `[BoundsRange].erase()` | `[BoundsRange].erase(where:)` |
| **全体** | - | - |

ループ削除

```swift
var numbers = RedBlackTreeSet<Int>(0..<10)
var it = numbers.startIndex
let end = numbers.find(5)
while it != end {
  it = numbers.erase(it)
}
print(numbers) // -> [5,6,7,8,9]
```

インデックス指定

```swift
var numbers = RedBlackTreeSet<Int>(0..<10)
numbers[numbers.startIndex..<numbers.find(5)].erase()
print(numbers) // -> [5,6,7,8,9]
```

位置指定 DSL

```swift
var numbers = RedBlackTreeSet<Int>(0..<10)
numbers[.start ..< .find(5)].erase()
print(numbers) // -> [5,6,7,8,9]
```

