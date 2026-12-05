<!-- The Japanese version is authoritative. This document is its English translation. -->

# Compatibility with `std::map`

`RedBlackTreeDictionary` supports many of the features commonly used with C++'s `std::map`.

The tables below show how typical `std::map` features correspond to operations in `RedBlackTreeDictionary`.

## Legend

| Symbol | Meaning |
| --- | --- |
| ✅ | A direct counterpart or a substantially equivalent operation is available |
| △ | Similar work is possible, but the API, representation, or semantics differ |
| ❌ | No direct counterpart is available |
| — | Not applicable in Swift |

## Overview

| C++ `std::map` | Swift / `RedBlackTreeDictionary` | Support | Notes |
| --- | --- | :---: | --- |
| Sorted unique keys | `RedBlackTreeDictionary` | ✅ | Maintained in key order |
| `std::map<Key, Value>` | `RedBlackTreeDictionary<Key, Value>` | ✅ | `Key` conforms to `Comparable` |
| `size()` | `count` | ✅ | O(1) |
| `empty()` | `isEmpty` | ✅ | O(1) |
| `begin()` | `startIndex` / iteration | ✅ | Represents the first key-value element |
| `end()` | `endIndex` | ✅ | Represents the position immediately after the last element |
| Forward traversal | `for-in`, `Sequence` | ✅ | Elements appear in ascending key order |
| Bidirectional traversal | Index navigation | ✅ | The API differs from C++ iterators |
| Reverse traversal | `reversed()` and related operations | △ | The API differs from `rbegin()` / `rend()` |

## Differences from Swift `Dictionary`

Swift's standard `Dictionary` and `RedBlackTreeDictionary` both associate unique keys with values. The main difference is that `RedBlackTreeDictionary` maintains key order at all times.

| Property | Swift `Dictionary` | `RedBlackTreeDictionary` |
| --- | --- | --- |
| Key constraint | `Hashable` | `Comparable` |
| Unique keys | ✅ | ✅ |
| Sorted key order | Not guaranteed | Always ascending |
| Key lookup | Average O(1) | O(log `count`) |
| Insertion | Average O(1) | O(log `count`) |
| Removal | Average O(1) | O(log `count`) |
| Lower bound | ❌ | ✅ |
| Upper bound | ❌ | ✅ |
| Ordered range lookup | ❌ | ✅ |
| Ascending traversal | Requires a separate sort | Available directly |
| Retaining indices across mutations | Cannot be assumed | Preserved when other elements change |

Insertion and removal costs in the table exclude CoW storage copies and capacity growth.

Swift's standard `Dictionary` is suitable when the main operation is simple key-value lookup and key order is unnecessary.

The ordered structure of `RedBlackTreeDictionary` is useful when you need to:

- Maintain sorted order while adding and removing keys.
- Find the smallest key greater than or equal to a given key.
- Find the smallest key strictly greater than a given key.
- Examine neighboring keys.
- Work efficiently with key ranges.
- Retain a particular element's position across mutations.

## Lookup

| C++ `std::map` | Swift / `RedBlackTreeDictionary` | Support | Notes |
| --- | --- | :---: | --- |
| `find(key)` | `find(_:)` | ✅ | O(log `count`) |
| `contains(key)` | `contains(key:)` | ✅ | O(log `count`) |
| `count(key)` | `count(forKey:)` | ✅ | A map contains at most one matching key |
| `lower_bound(key)` | `lowerBound(_:)` | ✅ | O(log `count`) |
| `upper_bound(key)` | `upperBound(_:)` | ✅ | O(log `count`) |
| `equal_range(key)` | `equalRange(_:)` | ✅ | A map's range contains at most one element |
| Ordered range lookup | Range using tree indices | ✅ | No linear scan from the beginning is needed |

### Differences from Swift `Dictionary`

Swift `Dictionary` can efficiently check for a key or retrieve its associated value. However, it does not directly support order-based queries such as:

```text
The smallest key greater than or equal to key
The smallest key strictly greater than key
The key immediately before key
```

The dictionary itself does not maintain sorted key order. `RedBlackTreeDictionary` supports these queries in O(log `count`) through lower-bound and upper-bound lookup.

When a C++ explanation contains code such as:

```cpp
auto it = map.lower_bound(key);
```

it is using `std::map` as an ordered dictionary, beyond simple key-value lookup.

### `equal_range`

Because keys are unique, the range returned by `std::map::equal_range(key)` contains at most one element.

`RedBlackTreeDictionary` provides `equalRange(_:)` to obtain a similar range. For ranges containing multiple elements with the same key, the corresponding operation is `RedBlackTreeMultiMap.equalRange(_:)`.

## Key Subscript

Key subscripts differ in semantics between `std::map` and Swift dictionary APIs.

| Operation | `std::map` | Swift `Dictionary` | `RedBlackTreeDictionary` |
| --- | --- | --- | --- |
| Read an existing key | Mapped value | `Value?` | `Value?` |
| Read a missing key | Inserts a default value | `nil` | `nil` |
| `dictionary[key] = value` | Update / insert | Update / insert | Update / insert |
| Mutation caused by a read alone | Possible | No | No |

In C++:

```cpp
map[key]
```

initializes the mapped value with no arguments and inserts it if the key is absent (zero for an integer).

In `RedBlackTreeDictionary`:

```swift
dictionary[key]
```

returns `Value?`. Reading a missing key does not change the dictionary. In this respect, `RedBlackTreeDictionary` follows semantics similar to Swift's standard `Dictionary`.

## Default Value Subscript

Swift dictionary APIs can express a default value for a missing key using:

```swift
dictionary[key, default: defaultValue]
```

For example:

```swift
counts[key, default: 0] += 1
```

serves a purpose similar to C++'s:

```cpp
counts[key]++;
```

`RedBlackTreeDictionary` provides this default subscript, so the same Swift syntax expresses this operation. Reading a missing key does not insert it; mutation inserts the default value before modifying it.

## Insertion and Updates

| C++ `std::map` | Swift / `RedBlackTreeDictionary` | Support | Notes |
| --- | --- | :---: | --- |
| `insert(value)` | `insert(_:)` / `insert(key:value:)` | ✅ | Inserts a new key |
| `insert_or_assign` | `updateValue(_:forKey:)` / subscript assignment | △ | `updateValue(_:forKey:)` returns the previous value. The hinted form is `updateValue(_:forKey:hint:)` |
| `try_emplace` | Construct a Value only when needed | △ | Expressed differently in Swift |
| `emplace(...)` | Construct a value and insert it | △ | Construction semantics differ from C++ |
| `emplace_hint(...)` | `insert(_:hint:)` | △ | Hints are available, but construction semantics differ from C++ |
| `insert(hint, value)` | `insert(_:hint:)` | ✅ | Returns `(inserted, indexAfterInsert)` |
| Range insertion | `Sequence`-based operations | △ | The API differs from iterator pairs |
| `merge(source)` | `merge(_:uniquingKeysWith:)` | △ | Combines by copying elements and leaves the argument dictionary unchanged. A closure resolves values for duplicate keys. C++ leaves elements with duplicate keys in the source |

### `insert` and value updates

`std::map::insert` does not replace the mapped value if the same key already exists.

By contrast:

```cpp
map.insert_or_assign(key, value);
```

updates the value when the key exists, or inserts a new element when it does not.

In Swift, an API such as:

```swift
dictionary[key] = value
```

plays a role closer to the latter.

When translating a C++ explanation, distinguish between:

```text
Only inserting new elements
Also updating existing values
```

### `try_emplace`

C++'s `try_emplace` constructs the mapped value only when the key is absent. The important part is therefore the semantics rather than the name `emplace`:

```text
Key present → do not construct Value
Key absent  → construct Value and insert it
```

In `RedBlackTreeDictionary`, the `default:` argument of the defaulted subscript is an `@autoclosure`, evaluated only when the key is absent.

```swift
counts[key, default: 0] += 1
```

This increments the existing value when the key is present, or inserts `0` and then increments it when absent. If `default:` contains a function call that creates a value, that function is likewise not called when the key is present.
This serves the same purpose as `try_emplace` in constructing a value only when absent, but unlike `try_emplace`, this example also modifies an existing value.
Reading the subscript alone returns the default value without inserting it.

### Hinted insertion

C++'s `std::map` supports insertion with an iterator hint near the intended position. A suitable hint can avoid searching from the root and may improve performance.

`RedBlackTreeDictionary` provides `insert(_:hint:)` and `insert(key:value:hint:)`. `endIndex` is also a valid hint.

## Removal

| C++ `std::map` | Swift / `RedBlackTreeDictionary` | Support | Notes |
| --- | --- | :---: | --- |
| `erase(key)` | `removeValue(forKey:)` | ✅ | O(log `count`). Returns the removed value (C++ returns the number removed) |
| `erase(iterator)` | `erase(_:)` / `remove(at:)` | ✅ | Removes an element at a known position. `erase(_:)` returns the next index; `remove(at:)` returns the removed element |
| `erase(first, last)` | `erase(_:)` (`IndexRange`) | ✅ | Takes a range instead of an iterator pair. Returns the index just past the removed range |
| `clear()` | `removeAll()` | ✅ | |
| `node_handle` | `Index` | △ | A position handle that tracks a corresponding node across CoW branches; it does not own the node |
| `extract()` | — | ❌ | No directly corresponding public API |

Swift dictionary APIs also allow removal through:

```swift
dictionary.removeValue(forKey: key)
```

or:

```swift
dictionary[key] = nil
```

These serve purposes similar to `std::map::erase(key)`, but return values and API semantics differ.

## `node_handle` / `extract()`

C++'s `std::map` supports detaching elements from the container through `node_handle` and `extract()`:

```cpp
auto node = map.extract(key);
```

In `RedBlackTreeDictionary`, `Index` acts as a handle identifying a node's position. It can track that position across CoW branches as long as the corresponding node exists and its generation matches.

However, `Index` does not own the node. Its semantics differ from C++'s `node_handle`, which detaches and transfers a node to another container. There is also no public API directly corresponding to `std::map::extract()`.

This comparison is based on public APIs and their semantics. Support is not inferred from internal node storage or allocation strategies.

## Iterators and Indices

| C++ `std::map` | Swift / `RedBlackTreeDictionary` | Support | Notes |
| --- | --- | :---: | --- |
| `iterator` | `Index` | △ | Similar roles, but different concepts |
| `const_iterator` | `Index` | △ | Uses Swift's index model |
| `++iterator` | `index(after:)` / iterator `next()` | ✅ | |
| `--iterator` | `index(before:)` | ✅ | |
| Iterator dereference | Subscript / iteration | ✅ | Retrieves a key-value element |
| `distance(first, last)` | `distance(from:to:)` | ✅ | C++ requires the end to be reachable by advancing forward; Swift also returns negative distances for reverse traversal |
| `std::next` | `index(_:offsetBy:)` | △ | Uses Swift's index navigation API |
| `std::prev` | Backward index navigation | △ | |
| Iterator pair `[first, last)` | `IndexRange` (`RedBlackTreeIndexRange`) / range view | △ | Both represent a half-open interval |

Swift's `Index` and C++ iterators are different abstractions, but their roles overlap:

- Representing a position in a dictionary.
- Accessing the element at that position.
- Moving backward or forward.
- Serving as a range boundary.

## Index Stability

Indices in `RedBlackTreeDictionary` have a high degree of stability, like `std::map` iterators. Inserting or removing other elements leaves an index valid as long as its element still exists.

| Operation | `std::map` iterator | Swift `Dictionary` index | `RedBlackTreeDictionary` index |
| --- | --- | --- | --- |
| Insert another element | Remains valid | Not guaranteed | Remains valid |
| Remove another element | Remains valid | Not guaranteed | Remains valid |
| Remove the referenced element | Invalid | May become invalid | Invalid |

This property is useful when translating C++ algorithms that retain `std::map` iterators while modifying a dictionary.

An index can also identify a corresponding element across CoW branches while the element exists and its generation matches. Using an index from an unrelated collection violates a precondition; detection is not guaranteed.

## Keys and Values

The `Key` determines an element's position in the red-black tree:

```text
Key   → determines the position in the tree
Value → does not affect the position in the tree
```

A stored key therefore cannot be changed arbitrarily, but the `Value` can be updated while retaining the key. This is the same property as in `std::map`.

## `keys` / `values`

`RedBlackTreeDictionary.keys` is traversed in ascending key order:

```swift
for key in dictionary.keys {
  // ascending order
}
```

`values` traverses the associated values in that same key order:

```text
1 → "C"
2 → "A"
3 → "B"

values
↓
"C", "A", "B"
```

The values themselves are not sorted.

| Property | Swift `Dictionary` | `RedBlackTreeDictionary` |
| --- | --- | --- |
| `keys` | ✅ | ✅ |
| `values` | ✅ | ✅ |
| Ascending order of `keys` guaranteed | ❌ | ✅ |
| Order of `values` | Dictionary traversal order | Corresponds to ascending key order |

## Sequence

`RedBlackTreeDictionary` can be traversed as a Swift `Sequence`:

```swift
for element in dictionary {
  // ...
}
```

Each element is a key-value pair, appearing in ascending key order:

```text
(key: 1, value: "A")
(key: 2, value: "B")
(key: 3, value: "C")
```

Swift's standard `Dictionary` also conforms to `Sequence`, but sorted key order is not guaranteed. In `RedBlackTreeDictionary`, an ordinary `for-in` loop traverses keys in the same order as `std::map`.

## Lazy Sequence

Conformance to `Sequence` makes Swift's standard lazy sequence adapters available:

```swift
let result = dictionary.lazy
  .filter { predicate($0) }
  .map { transform($0) }
  .prefix(10)
```

Each stage evaluates only as far as needed through the iterator, without creating intermediate collections:

```text
RedBlackTreeDictionary.Iterator
              ↓ next()
            filter
              ↓
             map
              ↓
           consumer
```

No dedicated lazy implementation is needed: the standard lazy adapters work through `Sequence` and its iterator.

## Ordering

| C++ `std::map` | Swift / `RedBlackTreeDictionary` | Support | Notes |
| --- | --- | :---: | --- |
| `Compare` template parameter | `Key: Comparable` | △ | Order is specified differently |
| `std::less<Key>` | `Comparable`'s `<` | ✅ | |
| Custom comparator | Conformance to `Comparable` | △ | Comparators are not replaceable per container |
| `key_comp()` | `Comparable`'s `<` | △ | No comparator object is stored or exposed |
| `value_comp()` | Key-value ordering by Key | △ | `Value` does not participate in ordering |

Custom key types can define their own order by conforming to `Comparable`:

```swift
struct Key: Comparable {
  let id: Int

  static func < (lhs: Key, rhs: Key) -> Bool {
    lhs.id < rhs.id
  }
}
```

However, this is not C++'s model of selecting a different comparator for each container using the same `Key` type:

```cpp
std::map<Key, Value, CompareA>
std::map<Key, Value, CompareB>
```

## Comparison

| C++ | Swift / `RedBlackTreeDictionary` | Support | Notes |
| --- | --- | :---: | --- |
| Equality comparison | `==`, `!=` | ✅ | Compares sequences of key-value elements |
| Lexicographical comparison | `<`, `<=`, `>`, `>=` | ✅ | Compares element sequences in key order lexicographically |

`RedBlackTreeDictionary` can compare entire dictionaries as sequences of key-value elements ordered by key. Equality requires `Value: Equatable`; lexicographical comparison requires `Value: Comparable`.

## Memory and Ownership

Both `std::map` and `RedBlackTreeDictionary` can be copied as values and modified independently afterward.

| C++ `std::map` | Swift / `RedBlackTreeDictionary` | Support | Notes |
| --- | --- | :---: | --- |
| Copyable as a value | Value semantics | ✅ | Copies behave as independent values |
| Copy construction | Copy-on-write | △ | The copying mechanism differs |
| Move construction | Swift ownership semantics | △ | The object model differs |
| Allocator customization | — | ❌ | No direct counterpart to the C++ allocator API |
| `node_handle` | `Index` | △ | Similar as a position handle, but does not own the node |
| `swap()` | Swift `swap` | ✅ | |
| RAII | Swift's automatic lifetime management | △ | Lifetime / ownership models differ |

`RedBlackTreeDictionary` has value semantics; copies behave as independent dictionaries:

```swift
var a = dictionary
var b = a

b[key] = value
```

Changing `b` does not change the value of `a`. `RedBlackTreeDictionary` uses copy-on-write to implement these value semantics efficiently.

### Implementation Details

`RedBlackTreeDictionary` manages key-value elements as a red-black tree. Lookup, insertion, and removal within the tree take O(log `count`). Mutations that trigger a CoW storage copy or capacity growth incur additional costs.

Rather than allocating each node separately, it places multiple nodes together in storage. This reduces allocation overhead while retaining a node-based tree structure. Node metadata and key-value data are also placed close together.

These are implementation details of `RedBlackTreeDictionary` itself. This document does not compare the standard library `Dictionary`'s internal storage, layout, or allocation strategy.

## Main Correspondences with `std::map`

Typical operations correspond as follows:

| C++ | `RedBlackTreeDictionary` |
| --- | --- |
| `std::map<Key, Value>` | `RedBlackTreeDictionary<Key, Value>` |
| `map.size()` | `dictionary.count` |
| `map.empty()` | `dictionary.isEmpty` |
| `map.find(key)` | `find(_:)` |
| `map.contains(key)` | `contains(key:)` |
| `map.lower_bound(key)` | `lowerBound(_:)` |
| `map.upper_bound(key)` | `upperBound(_:)` |
| `map[key]` | Key subscript; semantics differ for missing keys |
| `map.insert(...)` | `insert(_:)` |
| `map.erase(key)` | `removeValue(forKey:)` |
| `map.erase(it)` | `erase(_:)` |
| `map.begin()` | `startIndex` |
| `map.end()` | `endIndex` |
| `++it` | `index(after:)` |
| `--it` | `index(before:)` |
| Range-based `for` | `for-in` |

Although API names and types differ, typical algorithms using these `std::map` capabilities can be mapped to Swift:

```text
Sorted dictionaries
Lookup
Insertion and updates
Removal
Lower bound / upper bound
Moving backward and forward
Traversal in key order
```

## Features Closely Tied to C++

The following are closely tied to C++'s object, allocator, and iterator models. `RedBlackTreeDictionary` does not adopt identical API forms:

- Allocator customization.
- Detaching nodes with `extract()`.
- `merge()` using node transfer.
- C++ construction semantics for `emplace()` / `emplace_hint()`.
- Comparator objects stored per container.

`Index` can serve as a position handle tracking a corresponding node across CoW branches, but it is not equivalent to C++'s `node_handle`, which owns and transfers nodes.

Even without a directly matching C++ API, Swift's other APIs and semantics can sometimes express the intended operation.
