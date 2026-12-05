<!-- The Japanese version is authoritative. This document is its English translation. -->

# Compatibility with `std::multimap`

Like C++'s `std::multimap`, `RedBlackTreeMultiMap` keeps key-value elements sorted while allowing multiple elements with the same key.

The tables below show how typical `std::multimap` features correspond to operations in `RedBlackTreeMultiMap`.

## Legend

| Symbol | Meaning |
| --- | --- |
| ✅ | A direct counterpart or a substantially equivalent operation is available |
| △ | Similar work is possible, but the API, representation, or semantics differ |
| ❌ | No direct counterpart is available |
| — | Not applicable in Swift |

## Overview

| C++ `std::multimap` | Swift / `RedBlackTreeMultiMap` | Support | Notes |
| --- | --- | :---: | --- |
| Sorted key-value elements | `RedBlackTreeMultiMap` | ✅ | Elements are kept in ascending key order |
| Multiple occurrences of the same key | Multiple elements with the same key | ✅ | Each key-value element is stored independently |
| Preserving insertion order for ordinary insertion | Preserving insertion order for ordinary insertion | ✅ | Ordinary insertion retains insertion order within the same key |
| `std::multimap<Key, T>` | `RedBlackTreeMultiMap<Key, Value>` | ✅ | `Key` conforms to `Comparable` |
| `size()` | `count` | ✅ | O(1) |
| `empty()` | `isEmpty` | ✅ | O(1) |
| `begin()` | `startIndex` / iteration | ✅ | Represents the first element |
| `end()` | `endIndex` | ✅ | Represents the position immediately after the last element |
| Forward traversal | `for-in`, `Sequence` | ✅ | Elements appear in key order |
| Bidirectional traversal | Index navigation | ✅ | The API differs from C++ iterators |
| Reverse traversal | `reversed()` and related operations | △ | The API differs from `rbegin()` / `rend()` |

## Multiple Elements with the Same Key

`RedBlackTreeMultiMap` can store multiple elements whose keys are considered equivalent by their ordering comparison. Conceptually, it can contain:

```text
(1, "red")
(1, "green")
(1, "blue")
(2, "orange")
```

Keys determine the order in the red-black tree, and elements with the same key form a contiguous range in that order.

`Value` does not participate in tree ordering and does not need to conform to `Comparable`.

## Order Within a Key

Ordinary insertion in `RedBlackTreeMultiMap` preserves insertion order within the same key. Hinted insertion can place a new element within that group without changing the relative order of existing elements. For example, inserting in this order:

```swift
map.insert((1, "red"))
map.insert((1, "green"))
map.insert((1, "blue"))
```

causes the elements for key `1` to be traversed as:

```text
(1, "red")
(1, "green")
(1, "blue")
```

This is not sorting by `Value`:

```text
Order by Key
    ↓
1 → "red"
1 → "green"
1 → "blue"
2 → "orange"
```

Ordinary insertion appends to an equal-key range; hinted insertion can place an element within it. This is the same property as in C++'s `std::multimap`.

## Lookup

| C++ `std::multimap` | Swift / `RedBlackTreeMultiMap` | Support | Notes |
| --- | --- | :---: | --- |
| `find(key)` | `find(_:)` | ✅ | O(log `count`); which element of an equal-key group is returned is not part of the compatibility guarantee |
| `contains(key)` | `contains(key:)` | ✅ | O(log `count`) |
| `count(key)` | `count(forKey:)` | ✅ | O(log `count` + `m`), where `m` is the number of matching elements |
| `lower_bound(key)` | `lowerBound(_:)` | ✅ | O(log `count`) |
| `upper_bound(key)` | `upperBound(_:)` | ✅ | O(log `count`) |
| `equal_range(key)` | `equalRange(_:)` | ✅ | Returns a half-open range of elements with the same key |
| Key range lookup | Tree index / range | ✅ | No linear scan from the beginning is needed |

The C++ standard does not guarantee that `std::multimap::find` returns a particular mapped value or position within an equal-key group. Compatibility comparisons therefore check presence, the returned key, element counts, and complete contents, rather than comparing the particular element or its rank within the group.

## `equal_range`

`RedBlackTreeMultiMap` provides `equalRange(_:)`, a direct counterpart to C++'s `std::multimap::equal_range`:

```swift
let range = map.equalRange(key)
```

The range is the half-open interval from the lower bound to the upper bound of elements with keys equivalent to the given key:

```text
lower-bound
    ↓
[(key, A), (key, B), (key, C)]
                              ↑
                      upper-bound
```

You can therefore work directly with an equal-key range, as in C++ algorithms using:

```cpp
auto [first, last] = map.equal_range(key);
```

## Key Subscript

In addition, `RedBlackTreeMultiMap` offers a key subscript that returns a `RedBlackTreeMappedValuesView` representing all mapped values with that key, rather than a single value:

```swift
let elements = map[key]
```

For contents such as:

```text
(1, "red")
(1, "green")
(1, "blue")
(2, "orange")
```

this expression:

```swift
map[1]
```

returns a range view corresponding to:

```text
"red"
"green"
"blue"
```

Where `equalRange(_:)` gives an equal-key range as an index range, the key subscript expresses it as a view that can be operated on directly.

## Range View

The `RedBlackTreeMappedValuesView` returned by the key subscript represents a logical range of mapped values sharing the same key.

Rather than copying the elements into another array, it retains the underlying red-black tree and the range's start and end positions:

```swift
let elements = map[key]

for element in elements {
  // ...
}
```

Each element of this view is a `Value`. To work with key-value pairs, use `map[map.equalRange(key)]` to obtain a `RedBlackTreeKeyValueRangeView`. Its `keys` and `values` provide separate traversal:

```swift
let pairs = map[map.equalRange(key)]

for key in pairs.keys {
  // ...
}

for value in pairs.values {
  // ...
}
```

`keys` and `values` likewise return views traversing the corresponding range, without copying elements into arrays.

A range view is not read-only. Calling a mutating operation directly on the original multimap's subscript can remove elements from that multimap:

```swift
map[key].popFirst()
map[key].popLast()
```

If the range view is stored in a separate variable, as in `var elements = map[key]`, subsequent mutations apply to `elements` under value semantics and do not affect the original `map`.

You can also remove the entire range or elements matching a predicate. An equal-key lookup result can thus be operated on directly as a subcollection, rather than only as an iterator pair.

## Element Access

C++'s `std::map` has a subscript:

```cpp
map[key]
```

but `std::multimap` has no `operator[]` returning a single mapped value. A key can have multiple values, so there is no unique choice of mapped value to return.

Instead of returning a single `Value`, `RedBlackTreeMultiMap` returns all mapped values for that key as a view.

| Operation | `std::multimap` | `RedBlackTreeMultiMap` |
| --- | :---: | :---: |
| `map[key]` | ❌ | ✅ Range view |
| Retrieve a single mapped value | — | — |
| Equal-key range | `equal_range(key)` | `equalRange(_:)` |
| Obtain an equal-key range as a view | — | `map[key]` |

This is a significant feature of the `RedBlackTreeMultiMap` API.

## Insertion

| C++ `std::multimap` | Swift / `RedBlackTreeMultiMap` | Support | Notes |
| --- | --- | :---: | --- |
| `insert(value)` | `insert(_:)` / `insert(key:value:)` | ✅ | Adds a new element even for the same key |
| Duplicate key insertion | Insertion of the same key | ✅ | Duplicate keys are allowed |
| Insertion at the end of an equal-key range | Preserves insertion order | ✅ | Maintains relative order within the key |
| `emplace(...)` | Construct a value and insert it | △ | No API directly matches C++ in-place construction |
| `emplace_hint(...)` | `insert(_:hint:)` | △ | Hints are available, but C++ in-place construction semantics are not |
| `insert(hint, value)` | `insert(_:hint:)` | ✅ | Returns the new key-value element's index |
| Range insertion | `init(keysWithValues:)` / `insert(contentsOf:)` | △ | Swift uses `Sequence` rather than iterator pairs |
| `merge(source)` | `insert(contentsOf:)` | △ | Combines by copying elements. Nodes are not transferred, and the argument multimap is not modified |

Adding an element with the same key does not replace an existing mapped value. Given:

```text
1 → "red"
1 → "green"
```

adding:

```text
1 → "blue"
```

produces:

```text
1 → "red"
1 → "green"
1 → "blue"
```

## Hinted Insertion

C++'s `std::multimap::insert` has an overload accepting an iterator hint near the intended position. A suitable hint can avoid searching from the root and may speed up insertion.

`RedBlackTreeMultiMap` provides `insert(_:hint:)`. A usable hint serves as an insertion position, including positions within an equal-key group. `endIndex` is valid as well.

## Emplacement

C++'s `emplace` constructs a key-value object directly on a node inside the container, rather than completing it outside the container and then passing it in.

In Swift, the usual form is to construct a key-value element as a Swift value and then insert it.

There is less need to expose the cost model of C++ placement construction or move construction through the API, so identical `emplace` semantics are not provided.

Insertion serving the same purpose is possible, hence the △ rating.

## Removal

| C++ `std::multimap` | Swift / `RedBlackTreeMultiMap` | Support | Notes |
| --- | --- | :---: | --- |
| `erase(key)` | `eraseMulti(_:)` | ✅ | Removes the entire equal-key group and returns the number of removed elements |
| `erase(iterator)` | `erase(_:)` / `remove(at:)` | ✅ | Removes only the specified element. `erase(_:)` returns the next index; `remove(at:)` returns the removed element |
| `erase(first, last)` | `erase(_:)` (`IndexRange`) | ✅ | Takes a range instead of an iterator pair. Returns the index just past the removed range |
| `clear()` | `removeAll()` | ✅ | |
| `extract()` | — | ❌ | Closely tied to C++'s node ownership model |

Calling a mutating operation directly on the key subscript removes the corresponding group from the original multimap:

```swift
map[key].erase()
```

You can also remove only some elements in the group:

```swift
map[key].popFirst()
map[key].popLast()

map[key].erase { element in
  // ...
}
```

Removing some elements within an equal-key group preserves the relative iteration order that the remaining elements had before removal.

## `extract()`

C++'s `extract()` removes an element from the tree while transferring ownership of the node itself into a `node_handle`. This allows a node to move to another container without replacing its allocation.

`RedBlackTreeMultiMap` manages multiple nodes in shared storage rather than allocating each node separately. This does not fit well with C++'s model of safely extracting a single node as an independent unit of ownership.

`Index` can serve as a position handle tracking a corresponding node across CoW branches, but it neither owns the node nor transfers it to another container.

## Iterators and Indices

| C++ `std::multimap` | Swift / `RedBlackTreeMultiMap` | Support | Notes |
| --- | --- | :---: | --- |
| `iterator` | `Index` | △ | Similar roles, but different concepts |
| `const_iterator` | `Index` | △ | Uses Swift's index model |
| `++iterator` | `index(after:)` / iterator `next()` | ✅ | |
| `--iterator` | `index(before:)` | ✅ | |
| Iterator dereference | Subscript / iteration | ✅ | |
| `it->second = value` | `updateValue(_:at:)` | ✅ | Returns the previous mapped value. The key cannot be changed |
| `distance(first, last)` | `distance(from:to:)` | ✅ | C++ requires the end to be reachable by advancing forward; Swift also returns negative distances for reverse traversal |
| `std::next` | `index(_:offsetBy:)` | △ | Uses Swift's index navigation API |
| `std::prev` | Backward index navigation | △ | |
| Iterator pair `[first, last)` | `IndexRange` (`RedBlackTreeIndexRange`) / range view | △ | Swift can represent the range itself as a type |

The `RedBlackTreeMappedValuesView` returned by the key subscript uses the same index type as the original multimap. The original collection and the view can therefore represent the same element positions.

## Index Stability

An index in `RedBlackTreeMultiMap` remains valid when other elements are inserted or removed, as long as its element still exists. Removing the element it refers to invalidates that index.

| Operation | `std::multimap` iterator | `RedBlackTreeMultiMap` index |
| --- | --- | --- |
| Insert another element | Remains valid | ✅ Remains valid |
| Remove another element | Remains valid | ✅ Remains valid |
| Remove the referenced element | Invalid | Invalid |

This allows particular element positions to be retained across mutations.

An index can also identify a corresponding element across CoW branches while the element exists and its generation matches. Using an index from an unrelated collection violates a precondition; detection is not guaranteed.

Each element has its own index, including elements that share a key.

## Ordering

| C++ `std::multimap` | Swift / `RedBlackTreeMultiMap` | Support | Notes |
| --- | --- | :---: | --- |
| Traversal in key order | Default behavior | ✅ | Key-value elements are traversed in ascending key order |
| Insertion order for ordinary insertion | Preserves insertion order | ✅ | Maintains relative order among elements with the same key |
| `Compare` template parameter | `Key: Comparable` | △ | Order is specified differently |
| `std::less<Key>` | `Comparable`'s `<` | ✅ | |
| Custom comparator | Conformance to `Comparable` | △ | Custom orders are possible, but comparators are not replaceable per container |
| `key_comp()` | `Comparable`'s `<` | △ | No comparator object is stored or exposed |
| `value_comp()` | Element order by key | △ | Mapped values do not participate in tree ordering |

Custom key types can define their own order by conforming to `Comparable`:

```swift
struct Key: Comparable {
  let value: String

  static func < (lhs: Key, rhs: Key) -> Bool {
    lhs.value < rhs.value
  }
}
```

This is not C++'s model of selecting a different comparator object for each container:

```cpp
std::multimap<Key, Value, CompareA>
std::multimap<Key, Value, CompareB>
```

If multiple orders are needed, wrapper types can represent those orders at the type level.

## Key and Value Ordering

The order in `RedBlackTreeMultiMap`'s tree structure is determined by comparing `Key`. `Value` does not participate in the tree's sorting criteria.

Ordinary insertion retains insertion order within the same key. Hinted insertion can place a new element within the group. For example:

```text
insert (1, "red")
insert (1, "green")
insert (1, "blue")
```

produces:

```text
(1, "red")
(1, "green")
(1, "blue")
```

This is not a reordering based on `Value` comparisons such as:

```text
"blue" < "green" < "red"
```

The order is therefore:

```text
Sort by Key first
    ↓
Preserve insertion order within the same Key for ordinary insertion
```

This is the same property as in `std::multimap`.

## Comparison

Equality of entire `RedBlackTreeMultiMap` values requires `Value: Equatable`; lexicographical comparison requires `Value: Comparable`.

The `RedBlackTreeMappedValuesView` returned by the key subscript compares sequences of mapped values: equality requires `Value: Equatable`, and lexicographical comparison requires `Value: Comparable`.

| Operation | Support |
| --- | :---: |
| Range view `==` | ✅ |
| Range view lexicographical comparison | ✅ |

## Sequence

`RedBlackTreeMultiMap` can be traversed as a Swift `Sequence`:

```swift
for element in map {
  print(element)
}
```

Elements appear in ascending key order. Elements sharing a key are visited consecutively. Ordinary insertion appends to that group; a suitable hint can insert within it.

The range view returned by the key subscript can also be traversed as a `Sequence`:

```swift
for element in map[key] {
  // ...
}
```

## Lazy Sequence Operations

Swift's standard lazy sequence adapters are available:

```swift
let result = map.lazy
  .filter { element in
    // ...
  }
  .map { element in
    // ...
  }
```

With `lazy`, each stage evaluates elements on demand through an iterator without creating intermediate collections. Conceptually:

```text
RedBlackTreeMultiMap.Iterator
            ↓ next()
          filter
            ↓
           map
            ↓
         consumer
```

| Operation | Support |
| --- | :---: |
| `map.lazy` | ✅ |
| Lazy `map` | ✅ |
| Lazy `filter` | ✅ |
| Lazy pipeline | ✅ |
| Early termination with `prefix` and similar operations | ✅ |

A correct, efficient `Sequence` and iterator allow the standard library's lazy adapters to work directly.

## Memory and Ownership

| C++ `std::multimap` | Swift / `RedBlackTreeMultiMap` | Support | Notes |
| --- | --- | :---: | --- |
| Node-based tree | Red-black tree nodes | ✅ | |
| Allocation per node | Shared node storage | △ | Multiple nodes are placed together in storage |
| Allocator template parameter | — | ❌ | No direct counterpart to C++ allocator customization |
| `node_handle` | `Index` | △ | Similar as a position handle, but does not own the node |
| Move construction | Swift ownership / value semantics | △ | The object model differs from C++ |
| Copy construction | Copy-on-write | △ | The entire tree storage is not necessarily duplicated immediately |
| `swap()` | Swift `swap` | ✅ | |
| RAII | Swift's automatic lifetime management | △ | Similar purpose, but a different ownership model |

Unlike typical STL allocation of individual nodes, `RedBlackTreeMultiMap` places multiple nodes together in storage.

The range view returned by the key subscript directly represents a range of elements in that storage, without copying them into another array.

When a range view is mutated while its storage is shared, copy-on-write provides unique storage. The view's start and end positions are carried over to the copied tree.

## Main Differences from `std::multimap`

`RedBlackTreeMultiMap` and `std::multimap` have similar underlying data structures and primary semantics.

| Feature | `std::multimap` | `RedBlackTreeMultiMap` |
| --- | --- | --- |
| Key order | Comparator object | `Comparable` |
| Duplicate keys | ✅ | ✅ |
| Insertion order within a key on ordinary insertion | ✅ | ✅ |
| Lower bound | ✅ | ✅ |
| Upper bound | ✅ | ✅ |
| Equal range | ✅ | ✅ `equalRange(_:)` |
| Key subscript | ❌ | ✅ Range view |
| Iterator / index stability | Strong | Strong |
| Lazy sequence | C++ ranges and similar facilities | Swift `Sequence.lazy` |
| Node allocation | Generally per node | Shared storage |
| `node_handle` | ✅ | △ `Index` (position handle) |
| `extract()` | ✅ | ❌ |
| Hinted insertion | ✅ | ✅ `insert(_:hint:)` |
| In-place `emplace` | ✅ | △ |

In particular:

```swift
map[key]
```

lets you work directly with an equal-key range as a `RedBlackTreeMappedValuesView`. This is a feature of `RedBlackTreeMultiMap` that `std::multimap` does not provide.

## Features Not Present in `std::multimap`

### Key subscript

```swift
map[key]
```

returns the mapped values associated with the key as a `RedBlackTreeMappedValuesView`.

### Range view `keys` / `values`

```swift
map[map.equalRange(key)].keys
map[map.equalRange(key)].values
```

allow direct traversal of just the keys or values in the range.

### Range view mutations

Operations on the range view, such as:

```swift
map[key].popFirst()
map[key].popLast()
map[key].removeFirst()
map[key].removeLast()
map[key].erase()
map[key].erase(where:)
```

modify the corresponding range directly in the original multimap.

In addition to the index range from `equalRange(_:)`, `RedBlackTreeMultiMap` therefore lets you treat an equal-key group as a mutable subcollection.

## Features Closely Tied to C++

The following are closely tied to C++'s object, allocator, and iterator models. `RedBlackTreeMultiMap` does not provide directly corresponding APIs:

- Allocator customization.
- `node_type`.
- `node_handle` for node ownership and transfer.
- `extract()`.
- `merge()` using node transfer.
- C++ construction semantics for `emplace()` / `emplace_hint()`.
- Comparator objects stored per container.

The absence of directly corresponding APIs does not necessarily mean that the same goals cannot be achieved in Swift.

Swift's value semantics, copy-on-write, `Comparable`, `Sequence`, `equalRange(_:)`, and range views allow equivalent work to be expressed in a form suited to Swift.
