<!-- The Japanese version is authoritative. This document is its English translation. -->

# Compatibility with `std::multiset`

Like C++'s `std::multiset`, `RedBlackTreeMultiSet` keeps all elements sorted while allowing duplicates.

The tables below show how typical `std::multiset` features correspond to operations in `RedBlackTreeMultiSet`.

## Legend

| Symbol | Meaning |
| --- | --- |
| ✅ | A direct counterpart or a substantially equivalent operation is available |
| △ | Similar work is possible, but the API, representation, or semantics differ |
| ❌ | No direct counterpart is available |
| — | Not applicable in Swift |

## Overview

| C++ `std::multiset` | Swift / `RedBlackTreeMultiSet` | Support | Notes |
| --- | --- | :---: | --- |
| Sorted elements | `RedBlackTreeMultiSet` | ✅ | Elements are kept in ascending order |
| Retaining duplicate elements | Multiple equivalent elements | ✅ | The same value can be stored multiple times |
| `std::multiset<T>` | `RedBlackTreeMultiSet<T>` | ✅ | `Element` conforms to `Comparable` |
| `size()` | `count` | ✅ | O(1) |
| `empty()` | `isEmpty` | ✅ | O(1) |
| `begin()` | `startIndex` / iteration | ✅ | Represents the first element |
| `end()` | `endIndex` | ✅ | Represents the position immediately after the last element |
| Forward traversal | `for-in`, `Sequence` | ✅ | Elements appear in sorted order |
| Bidirectional traversal | Index navigation | ✅ | The API differs from C++ iterators |
| Reverse traversal | `reversed()` and related operations | △ | The API differs from `rbegin()` / `rend()` |

## Duplicate Elements

`RedBlackTreeMultiSet` can store multiple elements considered equivalent by their ordering comparison:

```swift
let numbers: RedBlackTreeMultiSet = [3, 1, 2, 3, 2, 1]

print(numbers)
// [1, 1, 2, 2, 3, 3]
```

Inserting the same value multiple times retains each occurrence as a separate element. This is the main difference from `RedBlackTreeSet`, which stores only unique elements.

## Lookup

| C++ `std::multiset` | Swift / `RedBlackTreeMultiSet` | Support | Notes |
| --- | --- | :---: | --- |
| `find(key)` | `find(_:)` | ✅ | O(log `count`). Which equivalent element is returned is not guaranteed |
| `contains(key)` | `contains(_:)` | ✅ | O(log `count`) |
| `count(key)` | `count(of:)` | ✅ | O(log `count` + `m`), where `m` is the number of matching elements |
| `lower_bound(key)` | `lowerBound(_:)` | ✅ | O(log `count`) |
| `upper_bound(key)` | `upperBound(_:)` | ✅ | O(log `count`) |
| `equal_range(key)` | `equalRange(_:)` | ✅ | O(log `count`); returns a half-open range of equivalent elements |
| Ordered range lookup | Tree index / range | ✅ | No linear scan from the beginning is needed |

## `equal_range`

`RedBlackTreeMultiSet` provides `equalRange(_:)`, a direct counterpart to C++'s `std::multiset::equal_range`:

```swift
let range = set.equalRange(value)
```

The range is the half-open interval from the lower bound to the upper bound of elements equivalent to the given value:

```text
lower-bound
    ↓
[value, value, value]
                     ↑
             upper-bound
```

For example, with:

```text
1
2
2
2
3
4
```

calling `equalRange(_:)` for `2` produces:

```text
    ↓ lower-bound
1 [ 2  2  2 ] 3 4
             ↑ upper-bound
```

The complexity is O(log `count`).

## `count(of:)`

`RedBlackTreeMultiSet` provides `count(of:)`, which returns the number of elements equivalent to a given value:

```swift
let count = set.count(of: value)
```

This corresponds to C++'s `std::multiset::count`. For example, given:

```text
[1, 2, 2, 2, 3]
```

this call returns `3`:

```swift
set.count(of: 2)
```

The complexity is O(log `count` + `m`), where `m` is the number of matching elements.

## Insertion

| C++ `std::multiset` | Swift / `RedBlackTreeMultiSet` | Support | Notes |
| --- | --- | :---: | --- |
| `insert(value)` | `insert(_:)` | ✅ | Adds an element even if an equivalent element exists |
| Duplicate insertion | `insert(_:)` | ✅ | Duplicates are allowed |
| `emplace(...)` | Construct a value and call `insert(_:)` | △ | No API directly matches C++ in-place construction |
| `emplace_hint(...)` | `insert(_:hint:)` | △ | Hints are available, but C++ in-place construction semantics are not |
| `insert(hint, value)` | `insert(_:hint:)` | ✅ | Returns the new element's index |
| Range insertion | Initialization / insertion using a `Sequence` | △ | Swift uses `Sequence` rather than iterator pairs |
| `merge(source)` | `insert(contentsOf:)` | △ | Combines by copying elements. Nodes are not transferred, and the argument multiset is not modified |

Unlike `RedBlackTreeSet`, an insertion adds a new element even when an equivalent element already exists:

```swift
var numbers: RedBlackTreeMultiSet = [1, 2, 2, 3]

numbers.insert(2)

// [1, 2, 2, 2, 3]
```

Ordinary insertion places the new element at the end of its group of equivalent elements, as `std::multiset` does.
For elements that are equivalent but distinguishable, such as a type with a property not used for comparison, this order is observable in traversal.
Hinted insertion can also place the element inside the group.

## Hinted Insertion

C++'s `std::multiset::insert` has an overload accepting an iterator hint near the intended position. A suitable hint can avoid searching from the root and may speed up insertion.

`RedBlackTreeMultiSet` provides `insert(_:hint:)`. `endIndex` is valid, and a usable hint serves as an insertion position, including positions within a group of equivalent elements.

## Emplacement

C++'s `emplace` constructs an element directly on a node, rather than completing it outside the container and then passing it in.

In Swift, the usual form is to construct a value and pass it directly:

```swift
set.insert(Foo(...))
```

There is less need to expose the cost model of C++ placement construction or move construction through the API, so identical `emplace` semantics are not provided.

Insertion serving the same purpose is possible, hence the △ rating.

## Removal

| C++ `std::multiset` | Swift / `RedBlackTreeMultiSet` | Support | Notes |
| --- | --- | :---: | --- |
| `erase(key)` | `eraseMulti(_:)` | ✅ | Removes all elements equivalent to the given value |
| `erase(iterator)` | `erase(_:)` / `remove(at:)` | ✅ | Removes only the specified element. `erase(_:)` returns the next index; `remove(at:)` returns the removed element |
| `erase(first, last)` | `erase(_:)` (`IndexRange`) | ✅ | Takes a range instead of an iterator pair. Returns the index just past the removed range |
| `clear()` | `removeAll()` | ✅ | |
| `extract()` | — | ❌ | Closely tied to C++'s node ownership model |

`RedBlackTreeMultiSet.eraseMulti(_:)` removes all equivalent elements together. For example, removing `2` from:

```text
[1, 2, 2, 2, 3]
```

produces:

```text
[1, 3]
```

Use `eraseUnique(_:)` to remove any one equivalent element. To remove a particular element, obtain its index and remove by that index:

```text
[1, 2, 2, 2, 3]
       ↑
     index
```

Only the element at that index is removed. Because a multiset can retain multiple copies of a value, keep this distinction in mind:

- `eraseMulti(_:)` removes all equivalent elements.
- `eraseUnique(_:)` removes any one equivalent element.
- Removal by index removes one particular element.

## `extract()`

C++'s `extract()` removes an element from the tree while transferring ownership of the node itself into a `node_handle`. This allows a node to move to another container without replacing its allocation.

`RedBlackTreeMultiSet` manages multiple nodes in shared storage rather than allocating each node separately. This does not fit well with C++'s model of extracting a single node as an independent unit of ownership.

`Index` can serve as a position handle tracking a corresponding node across CoW branches, but it neither owns the node nor transfers it to another container.

## Iterators and Indices

| C++ `std::multiset` | Swift / `RedBlackTreeMultiSet` | Support | Notes |
| --- | --- | :---: | --- |
| `iterator` | `Index` | △ | Similar roles, but different concepts |
| `const_iterator` | `Index` | △ | Set elements are not directly mutated through an index |
| `++iterator` | `index(after:)` / iterator `next()` | ✅ | |
| `--iterator` | `index(before:)` | ✅ | |
| Iterator dereference | Subscript / iteration | ✅ | |
| `distance(first, last)` | `distance(from:to:)` | ✅ | C++ requires the end to be reachable by advancing forward; Swift also returns negative distances for reverse traversal |
| `std::next` | `index(_:offsetBy:)` | △ | Uses Swift's index navigation API |
| `std::prev` | Backward index navigation | △ | |
| Iterator pair `[first, last)` | `IndexRange` / range | △ | Both represent a half-open interval |

Even when multiple elements have the same value, each has a distinct index:

```text
[2, 2, 2]
 ↑  ↑  ↑
 i1 i2 i3
```

Equivalent elements can therefore be treated as independent positions.

## Index Stability

An index in `RedBlackTreeMultiSet` remains valid when other elements are inserted or removed, as long as its element still exists. Removing the element it refers to invalidates that index.

However, `formUnion`, `formIntersection`, `formSymmetricDifference`, and `formDifference` rebuild the tree and invalidate all existing indices, including `endIndex`. Obtain new indices after these operations, even for elements retained in the result. Methods such as `isElement(at:)` are not guaranteed to detect these invalidated indices.

| Operation | `std::multiset` iterator | `RedBlackTreeMultiSet` index |
| --- | --- | --- |
| Insert another element | Remains valid | ✅ Remains valid |
| Remove another element | Remains valid | ✅ Remains valid |
| Remove the referenced element | Invalid | Invalid |

This allows particular element positions to be retained across mutations.

An index can also identify a corresponding element across CoW branches while the element exists and its generation matches. Using an index from an unrelated collection violates a precondition; detection is not guaranteed.

Each index identifies an individual element position, including among duplicates.

## Ordering

| C++ `std::multiset` | Swift / `RedBlackTreeMultiSet` | Support | Notes |
| --- | --- | :---: | --- |
| Sorted traversal | Default behavior | ✅ | Elements are always traversed in ascending order |
| `Compare` template parameter | `Element: Comparable` | △ | Order is specified differently |
| `std::less<T>` | `Comparable`'s `<` | ✅ | |
| Custom comparator | Conformance to `Comparable` | △ | Custom orders are possible, but comparators are not replaceable per container |
| `key_comp()` | `Comparable`'s `<` | △ | No comparator object is stored or exposed |
| `value_comp()` | `Comparable`'s `<` | △ | A multiset's key and value are the same element |

Custom types can define their own order by conforming to `Comparable`:

```swift
struct Foo: Comparable {
  let name: String
  let priority: Int

  static func == (lhs: Foo, rhs: Foo) -> Bool {
    lhs.priority == rhs.priority
  }

  static func < (lhs: Foo, rhs: Foo) -> Bool {
    lhs.priority < rhs.priority
  }
}
```

Custom ordering is therefore available. However, this is not C++'s model of selecting a different comparator object for each container using the same element type:

```cpp
std::multiset<Foo, ByName>
std::multiset<Foo, ByPriority>
```

If multiple orders are needed, wrapper types can represent those orders at the type level.

## Equivalence and Duplicates

Duplicates in `RedBlackTreeMultiSet` are determined by element ordering. Elements belonging to the same position in that ordering are equivalent and occupy a contiguous range:

```text
lower-bound
    ↓
[A, A, A, A]
            ↑
       upper-bound
```

A group of equivalent elements can therefore be treated as one contiguous range.

Such a range contains at most one element in `RedBlackTreeSet`, but can contain any number of equivalent elements in `RedBlackTreeMultiSet`.

## Comparison

| C++ | Swift / `RedBlackTreeMultiSet` | Support | Notes |
| --- | --- | :---: | --- |
| Equality comparison | `==`, `!=` | ✅ | Compares sequences of elements |
| Lexicographical comparison | `<`, `<=`, `>`, `>=` | ✅ | Compares sorted element sequences lexicographically |

Duplicates participate in comparisons. For example:

```text
[1, 2, 2, 3]
```

and:

```text
[1, 2, 3]
```

are different multisets.

## Set Operations

`RedBlackTreeMultiSet` provides set operations corresponding to C++'s sorted-range algorithms.

| C++ | `RedBlackTreeMultiSet` | Support | Notes |
| --- | --- | :---: | --- |
| `std::set_union` | `union(_:)` / `formUnion(_:)` | ✅ | Keeps the greater multiplicity of each element |
| `std::set_intersection` | `intersection(_:)` / `formIntersection(_:)` | ✅ | Keeps the lesser multiplicity of each element |
| `std::set_difference` | `difference(_:)` / `formDifference(_:)` | ✅ | Subtracts multiplicities without going below zero |
| `std::set_symmetric_difference` | `symmetricDifference(_:)` / `formSymmetricDifference(_:)` | ✅ | Keeps the absolute difference of the multiplicities |

These operations consider how many times each element occurs, not just whether it is present. For example:

```text
A = [1, 1, 1, 2]
B = [1, 1, 3]
```

have the intersection:

```text
[1, 1]
```

Union, difference, and symmetric difference also account for multiset multiplicities.

### `SetAlgebra`

`RedBlackTreeMultiSet` does not conform to Swift's standard `SetAlgebra` protocol.

`SetAlgebra` primarily models set semantics in terms of whether each element is present or absent. In `RedBlackTreeMultiSet`, however:

```text
[1]
[1, 1]
[1, 1, 1]
```

are distinct states. Multiplicity—the number of occurrences of the same value—is part of the collection's meaning. These semantics differ from the ordinary sets represented by `SetAlgebra`.

The collection therefore offers set operations for C++-style multisets without conforming to Swift's `SetAlgebra` protocol.

## Sequence

`RedBlackTreeMultiSet` can be traversed as a Swift `Sequence`:

```swift
for element in set {
  print(element)
}
```

Elements appear in ascending order, and each duplicate is visited separately:

```text
1
2
2
2
3
```

`makeIterator()` provides sequential traversal of the red-black tree.

## Lazy Sequence Operations

Swift's standard lazy sequence adapters work directly:

```swift
let result = set.lazy
  .filter { $0.isMultiple(of: 2) }
  .map { $0 * 10 }
```

With `lazy`, `filter` and `map` evaluate elements on demand through an iterator without creating intermediate collections at each stage. Conceptually:

```text
RedBlackTreeMultiSet.Iterator
            ↓ next()
          filter
            ↓
           map
            ↓
         consumer
```

| Operation | Support |
| --- | :---: |
| `set.lazy` | ✅ |
| Lazy `map` | ✅ |
| Lazy `filter` | ✅ |
| Lazy pipeline | ✅ |
| Early termination with `prefix` and similar operations | ✅ |

Duplicates pass through a lazy pipeline as ordinary sequence elements.

No dedicated lazy implementation is needed for `RedBlackTreeMultiSet`. A correct, efficient `Sequence` and iterator allow it to use the standard library's lazy adapters.

## Memory and Ownership

| C++ `std::multiset` | Swift / `RedBlackTreeMultiSet` | Support | Notes |
| --- | --- | :---: | --- |
| Node-based tree | Red-black tree nodes | ✅ | |
| Allocation per node | Shared node storage | △ | Multiple nodes are placed together in storage |
| Allocator template parameter | — | ❌ | No direct counterpart to C++ allocator customization |
| `node_handle` | `Index` | △ | Similar as a position handle, but does not own the node |
| Move construction | Swift ownership / value semantics | △ | The object model differs from C++ |
| Copy construction | Copy-on-write | △ | The entire tree storage is not necessarily duplicated immediately |
| `swap()` | Swift `swap` | ✅ | |
| RAII | Swift's automatic lifetime management | △ | Similar purpose, but a different ownership model |

Unlike typical STL allocation of individual nodes, `RedBlackTreeMultiSet` places multiple nodes together in storage. Elements with the same value are still managed as separate nodes.

This reduces allocation overhead while retaining the node-based structure required by a red-black tree.

## Main Differences from `std::multiset`

`RedBlackTreeMultiSet` and `std::multiset` have similar underlying data structures and primary uses. Their main differences lie in the API, ownership model, and Swift's protocol model.

| Feature | `std::multiset` | `RedBlackTreeMultiSet` |
| --- | --- | --- |
| Ordering | Comparator object | `Comparable` |
| Duplicate elements | ✅ | ✅ |
| `count` | ✅ | ✅ `count(of:)` |
| Lower bound | ✅ | ✅ |
| Upper bound | ✅ | ✅ |
| Equal range | ✅ | ✅ `equalRange(_:)` |
| Iterator / index stability | Strong | Strong |
| Multiset set operations | ✅ | ✅ |
| Swift `SetAlgebra` | — | ❌ |
| Lazy sequence | C++ ranges and similar facilities | Swift `Sequence.lazy` |
| Node allocation | Generally per node | Shared storage |
| `node_handle` | ✅ | △ `Index` (position handle) |
| `extract()` | ✅ | ❌ |
| Hinted insertion | ✅ | ✅ `insert(_:hint:)` |
| In-place `emplace` | ✅ | △ |

## Features Closely Tied to C++

The following are closely tied to C++'s object, allocator, and iterator models. `RedBlackTreeMultiSet` does not provide directly corresponding APIs:

- Allocator customization.
- `node_type`.
- `node_handle` for node ownership and transfer.
- `extract()`.
- `merge()` using node transfer.
- C++ construction semantics for `emplace()` / `emplace_hint()`.
- Comparator objects stored per container.

The absence of directly corresponding APIs does not necessarily mean that the same goals cannot be achieved in Swift.

Swift's value semantics, copy-on-write, `Comparable`, `Sequence`, `equalRange(_:)`, `count(of:)`, and set operations with multiset semantics allow equivalent work to be expressed in a form suited to Swift.
