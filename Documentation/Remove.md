<!-- Remove.ja.md is the canonical source. Remove.md is its English translation. -->

# Removing Elements

English | [日本語](Remove.ja.md)

Use a view's `erase()` or `erase(where:)` to remove elements within a range.

Removal through a view separates range selection from removal,
without exposing traversal position management during removal to the caller.

Ranges can be specified using indices or position expressions.

By value

| Type | Remove one matching element | Remove all matching elements |
|---|---|---|
| Set | `remove(_:)` | Same (no duplicates) |
| Dictionary | `removeValue(forKey:)` | Same (no duplicate keys) |
| MultiSet / MultiMap | `eraseUnique(_:)` | `eraseMulti(_:)` |

`eraseUnique(_:)` returns a `Bool` indicating whether an element was removed. `eraseMulti(_:)` returns the number of elements removed.

By index, or without a position

| Removal target | Unconditional | Conditional |
|---|---|---|
| **Single element** | `.remove(at:)`, `.erase(_:)` | - |
| **Range** | `[Range].erase()` | `[Range].erase(where:)` |
| **Entire collection** | `.removeAll(keepingCapacity:)` | `.erase(where:)` |

Position DSL

| Removal target | Unconditional | Conditional |
|---|---|---|
| **Single element** | `.erase(_:)` | - |
| **Range** | `[BoundsRange].erase()` | `[BoundsRange].erase(where:)` |
| **Entire collection** | - | - |

Removal in a loop

```swift
var numbers = RedBlackTreeSet<Int>(0..<10)
var it = numbers.startIndex
let end = numbers.find(5)
while it != end {
  it = numbers.erase(it)
}
print(numbers) // -> [5,6,7,8,9]
```

By index

```swift
var numbers = RedBlackTreeSet<Int>(0..<10)
numbers[numbers.startIndex..<numbers.find(5)].erase()
print(numbers) // -> [5,6,7,8,9]
```

Position DSL

```swift
var numbers = RedBlackTreeSet<Int>(0..<10)
numbers[.start ..< .find(5)].erase()
print(numbers) // -> [5,6,7,8,9]
```
