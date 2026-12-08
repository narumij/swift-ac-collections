<!-- The Japanese version is authoritative. This document is its English translation. -->

# Compatibility with `std::set`

`RedBlackTreeSet` supports many of the features commonly used with C++'s `std::set`.

The tables below show how typical `std::set` features correspond to operations in `RedBlackTreeSet`.

## Legend

| Symbol | Meaning |
| --- | --- |
| ✅ | A direct counterpart or a substantially equivalent operation is available |
| △ | Similar work is possible, but the API, representation, or semantics differ |
| ❌ | No direct counterpart is available |
| — | Not applicable in Swift |

## Overview

| C++ `std::set` | Swift / `RedBlackTreeSet` | Support | Notes |
| --- | --- | :---: | --- |
| Sorted unique elements | `RedBlackTreeSet` | ✅ | Elements are kept in ascending order without duplicates |
| `std::set<T>` | `RedBlackTreeSet<T>` | ✅ | `Element` conforms to `Comparable` |
| `size()` | `count` | ✅ | O(1) |
| `empty()` | `isEmpty` | ✅ | O(1) |
| `begin()` | `startIndex` / iteration | ✅ | Represents the first element |
| `end()` | `endIndex` | ✅ | Represents the position immediately after the last element |
| Forward traversal | `for-in`, `Sequence` | ✅ | Elements appear in sorted order |
| Bidirectional traversal | Index navigation | ✅ | The API differs from C++ iterators |
| Reverse traversal | `reversed()` and related operations | △ | The API differs from `rbegin()` / `rend()` |

## Differences from Swift `Set`

Swift's standard `Set` and `RedBlackTreeSet` both store unique elements. The main difference is that `RedBlackTreeSet` maintains their order at all times.

| Property | Swift `Set` | `RedBlackTreeSet` |
| --- | --- | --- |
| Element constraint | `Hashable` | `Comparable` |
| Duplicate elements | Not stored | Not stored |
| Sorted element order | Not guaranteed | Always ascending |
| Membership test | Average O(1) | O(log `count`) |
| Insertion | Average O(1) | O(log `count`) |
| Removal | Average O(1) | O(log `count`) |
| Lower bound | ❌ | ✅ |
| Upper bound | ❌ | ✅ |
| Order-based lookup | ❌ | ✅ |
| Ascending traversal | Requires a separate sort | Available directly |
| Retaining indices across mutations | Cannot be assumed | Preserved when other elements change |
| `SetAlgebra` | ✅ | ✅ |

Insertion and removal costs in the table exclude CoW storage copies and capacity growth.

Swift's standard `Set` is suitable when the main operation is a simple membership test and element order is unnecessary.

The ordered structure of `RedBlackTreeSet` is useful when you need to:

- Maintain sorted order while adding and removing elements.
- Find the smallest element greater than or equal to a given value.
- Find the smallest element strictly greater than a given value.
- Examine the elements before or after a particular element.
- Retain a particular element's position across mutations.

## Lookup

| C++ `std::set` | Swift / `RedBlackTreeSet` | Support | Notes |
| --- | --- | :---: | --- |
| `find(key)` | `find(_:)` | ✅ | O(log `count`) |
| `contains(key)` | `contains(_:)` | ✅ | O(log `count`) |
| `count(key)` | `count(of:)` | ✅ | A set contains at most one matching element |
| `lower_bound(key)` | `lowerBound(_:)` | ✅ | O(log `count`) |
| `upper_bound(key)` | `upperBound(_:)` | ✅ | O(log `count`) |
| `equal_range(key)` | `equalRange(_:)` | ✅ | The range contains at most one element |
| Ordered range lookup | Range using tree indices | ✅ | No linear scan from the beginning is needed |

### Differences from Swift `Set`

Swift `Set` can efficiently determine whether a value is present. However, it does not directly support order-based queries such as:

```text
The smallest element greater than or equal to x
The smallest element strictly greater than x
The element immediately before x
```

The set itself does not maintain sorted order. `RedBlackTreeSet` supports these queries in O(log `count`) through lower-bound and upper-bound lookup.

When a C++ explanation contains code such as:

```cpp
auto it = set.lower_bound(x);
```

it is using `std::set` as an ordered set, beyond a simple membership test.

### `equal_range`

`std::set::equal_range(key)` returns the range of elements equivalent to the given value. Since `std::set` does not retain duplicates, the result is either:

```text
Value present → one element
Value absent  → empty
```

`RedBlackTreeSet` provides `equalRange(_:)` to obtain the same range.

The operation corresponding to `equal_range` is particularly useful in `RedBlackTreeMultiSet` and `RedBlackTreeMultiMap`, which retain duplicates.

## Insertion

| C++ `std::set` | Swift / `RedBlackTreeSet` | Support | Notes |
| --- | --- | :---: | --- |
| `insert(value)` | `insert(_:)` | ✅ | Preserves sorted order |
| Rejecting duplicate insertion | `insert(_:)` | ✅ | An equivalent element is not added again |
| `emplace(...)` | Construct a value and call `insert(_:)` | △ | No API directly matches C++ in-place construction |
| `emplace_hint(...)` | `insert(_:hint:)` | △ | Hints are available, but C++ in-place construction semantics are not |
| `insert(hint, value)` | `insert(_:hint:)` | ✅ | Returns `(inserted, indexAfterInsert)` |
| Range insertion | Initialization / insertion using a `Sequence` | △ | Swift uses `Sequence` rather than iterator pairs |
| `merge(source)` | `merge(_:)` | △ | Combines by copying elements and leaves the argument unchanged. C++ leaves elements that could not be inserted in the source |

Neither Swift's standard `Set` nor `RedBlackTreeSet` increases its element count when an equivalent element already exists. In `RedBlackTreeSet`, the tree maintains sorted order after insertion.

### Hinted insertion

C++'s `std::set::insert` has an overload that accepts an iterator near the intended insertion position. A suitable hint can avoid searching from the root and may speed up insertion.

`RedBlackTreeSet` provides `insert(_:hint:)`. `endIndex` is also a valid hint. The hint must be a valid index of this set. A valid but poorly positioned hint affects performance, not the result. The return type differs from C++.

### Emplacement

C++'s `emplace` constructs an element directly as an element of the container, rather than constructing it outside the container and then passing it in.

In Swift, the usual form is to construct a value and pass it directly:

```swift
set.insert(Foo(...))
```

There is less need to expose the same construction semantics as C++ placement construction or move construction, so an identical `emplace` API is not provided.

`insert(_:)` can serve the same functional purpose, but the construction semantics differ, hence the △ rating.

## Removal

| C++ `std::set` | Swift / `RedBlackTreeSet` | Support | Notes |
| --- | --- | :---: | --- |
| `erase(key)` | `remove(_:)` | ✅ | O(log `count`). Returns the removed element (C++ returns the number removed) |
| `erase(iterator)` | `erase(_:)` / `remove(at:)` | ✅ | Removes an element at a known position. `erase(_:)` returns the next index; `remove(at:)` returns the removed element |
| `erase(first, last)` | `erase(_:)` (`IndexRange`) | ✅ | Takes a range instead of an iterator pair. Returns the index just past the removed range |
| `clear()` | `removeAll()` | ✅ | |
| `node_handle` | `Index` | △ | A position handle that tracks a corresponding node across CoW branches; it does not own the node |
| `extract()` | — | ❌ | No directly corresponding public API |

### `node_handle` / `extract()`

C++'s `std::set` supports detaching elements from the container through `node_handle` and `extract()`:

```cpp
auto node = set.extract(value);
```

An extracted node can, for example, be reinserted into another container while retaining its value.

In `RedBlackTreeSet`, `Index` acts as a handle identifying a node's position. It can track that position across CoW branches as long as the corresponding node exists and its generation matches.

However, `Index` does not own the node. Its semantics differ from C++'s `node_handle`, which detaches and transfers a node to another container. There is also no public API directly corresponding to `std::set::extract()`.

The comparison for `node_handle` and `extract()` is based on the public APIs and their semantics.

## Iterators and Indices

| C++ `std::set` | Swift / `RedBlackTreeSet` | Support | Notes |
| --- | --- | :---: | --- |
| `iterator` | `Index` | △ | Similar roles, but Swift indices and C++ iterators are different concepts |
| `const_iterator` | `Index` | △ | Set elements are not directly mutated through an index |
| `++iterator` | `index(after:)` / iterator `next()` | ✅ | |
| `--iterator` | `index(before:)` | ✅ | |
| Iterator dereference | Subscript / iteration | ✅ | |
| `distance(first, last)` | `distance(from:to:)` | ✅ | C++ requires the end to be reachable by advancing forward; Swift also returns negative distances for reverse traversal |
| `std::next` | `index(_:offsetBy:)` | △ | Uses Swift's index navigation API |
| `std::prev` | Backward index navigation | △ | |
| Iterator pair `[first, last)` | `IndexRange` / range view | △ | Both represent a half-open interval |

Swift's `Index` and C++ iterators are different abstractions, but their roles overlap:

- Representing a position in a set.
- Accessing the element at that position.
- Moving to the previous or next position.
- Serving as a range boundary.

For example, this C++ code:

```cpp
auto it = set.lower_bound(x);

if (it != set.end()) {
    ++it;
}
```

can conceptually be read as:

```text
Obtain an Index using lower bound
        ↓
Check that it is not endIndex
        ↓
Move to the next position using index(after:)
```

## Index Stability

Indices in `RedBlackTreeSet` have a high degree of stability, like `std::set` iterators. Inserting or removing other elements leaves an index valid as long as its element still exists. Removing the element it refers to invalidates that index.

However, `formUnion`, `formIntersection`, `formSymmetricDifference`, and `formDifference` rebuild the tree and invalidate all existing indices, including `endIndex`. Obtain new indices after these operations, even for elements retained in the result. Methods such as `isElement(at:)` are not guaranteed to detect these invalidated indices.

| Operation | `std::set` iterator | Swift `Set` index | `RedBlackTreeSet` index |
| --- | --- | --- | --- |
| Insert another element | Remains valid | Not guaranteed | Remains valid |
| Remove another element | Remains valid | Not guaranteed | Remains valid |
| Remove the referenced element | Invalid | May become invalid | Invalid |

This allows algorithms to retain particular element positions across mutations.

An index can also identify a corresponding element across CoW branches while the element exists and its generation matches. Using an index from an unrelated collection violates a precondition; detection is not guaranteed.

This property is useful when translating C++ algorithms that retain `std::set` iterators while modifying the set.

## Ordering

| C++ `std::set` | Swift / `RedBlackTreeSet` | Support | Notes |
| --- | --- | :---: | --- |
| Sorted traversal | Default behavior | ✅ | Elements are always traversed in ascending order |
| `Compare` template parameter | `Element: Comparable` | △ | Order is specified differently |
| `std::less<T>` | `Comparable`'s `<` | ✅ | |
| Custom comparator | Conformance to `Comparable` | △ | Custom orders are possible, but comparators are not replaceable per container |
| `key_comp()` | `Comparable`'s `<` | △ | No comparator object is stored or exposed |
| `value_comp()` | `Comparable`'s `<` | △ | A set's key and value are the same element |

Custom types can define their own order by conforming to `Comparable`:

```swift
struct Foo: Comparable {
  let name: String
  let age: Int

  static func == (lhs: Foo, rhs: Foo) -> Bool {
    lhs.name == rhs.name
  }

  static func < (lhs: Foo, rhs: Foo) -> Bool {
    lhs.name < rhs.name
  }
}
```

Custom ordering is therefore available. However, this is not C++'s model of selecting a comparator object for each container over the same type:

```cpp
std::set<Foo, ByName>
std::set<Foo, ByAge>
```

If multiple orders are needed, different wrapper types can represent those orders at the type level.

### Differences from Swift `Set`

Swift `Set` requires `Hashable` elements. `RedBlackTreeSet` requires `Comparable` because it builds its tree using the order between elements.

```text
Swift Set
    ↓
hash / equality

RedBlackTreeSet
    ↓
ordering
```

This distinction affects both membership tests and the availability of operations such as lower bound, upper bound, and ascending traversal.

## Comparison

| C++ | Swift / `RedBlackTreeSet` | Support | Notes |
| --- | --- | :---: | --- |
| Equality comparison | `==`, `!=` | ✅ | Compares sequences of elements |
| Lexicographical comparison | `<`, `<=`, `>`, `>=` | ✅ | Compares sorted element sequences lexicographically |

`RedBlackTreeSet` supports equality and ordering comparisons of entire sets based on their elements' comparison capabilities.

## Set Operations

`RedBlackTreeSet` conforms to Swift's `SetAlgebra` and supports the standard set operations.

| C++ | Swift / `RedBlackTreeSet` | Support | Notes |
| --- | --- | :---: | --- |
| `std::set_union` | `union(_:)` / `formUnion(_:)` | ✅ | Union |
| `std::set_intersection` | `intersection(_:)` / `formIntersection(_:)` | ✅ | Intersection |
| `std::set_difference` | `subtracting(_:)` / `subtract(_:)` | ✅ | Difference |
| `std::set_symmetric_difference` | `symmetricDifference(_:)` / `formSymmetricDifference(_:)` | ✅ | Symmetric difference |

C++ provides these as iterator-pair algorithms in `<algorithm>`. `RedBlackTreeSet` exposes them through Swift's `SetAlgebra` API.

For example:

```cpp
std::set_union(
    a.begin(), a.end(),
    b.begin(), b.end(),
    std::back_inserter(result)
);
```

corresponds to:

```swift
let result = a.union(b)
```

`SetAlgebra` also supplies relationship tests:

- `isSubset(of:)`
- `isSuperset(of:)`
- `isStrictSubset(of:)`
- `isStrictSuperset(of:)`
- `isDisjoint(with:)`

### Similarities to Swift `Set`

Swift's standard `Set` and `RedBlackTreeSet` both conform to `SetAlgebra`, so they share the same set-operation APIs:

```swift
a.union(b)
a.intersection(b)
a.subtracting(b)
a.symmetricDifference(b)
```

`RedBlackTreeSet` also keeps the results sorted, so ordered-set operations such as lower bound and upper bound remain available.

## Sequence

`RedBlackTreeSet` can be traversed as a Swift `Sequence`:

```swift
for element in set {
  print(element)
}
```

`makeIterator()` provides sequential traversal of the red-black tree in ascending order. Conformance to `Sequence` also makes the standard library's sequence algorithms available.

### Differences from Swift `Set`

Swift `Set` also conforms to `Sequence`, but its traversal order does not imply sorted element order. In `RedBlackTreeSet`, an ordinary `for-in` loop already traverses elements in ascending order:

```swift
for element in set {
  // ascending order
}
```

This is used in the same way as C++'s:

```cpp
for (const auto& value : set) {
    // ascending order
}
```

## Lazy Sequence Operations

Swift's standard lazy sequence adapters work directly:

```swift
let result = set.lazy
  .filter { $0.isMultiple(of: 2) }
  .map { $0 * 10 }
```

With `lazy`, `filter` and `map` evaluate elements on demand through an iterator without creating intermediate collections at each stage. Conceptually:

```text
RedBlackTreeSet.Iterator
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

For example:

```swift
let result = set.lazy
  .filter { predicate($0) }
  .map { transform($0) }
  .prefix(10)
```

processes only as far as needed to obtain the requested results, rather than filtering every element and then mapping every element.

No dedicated lazy implementation is needed for `RedBlackTreeSet`. A correct, efficient `Sequence` and iterator allow it to use the standard library's public lazy adapters.

## Memory and Ownership

Both `std::set` and `RedBlackTreeSet` can be copied as values and modified independently afterward.

| C++ `std::set` | Swift / `RedBlackTreeSet` | Support | Notes |
| --- | --- | :---: | --- |
| Copyable as a value | Value semantics | ✅ | Copies behave as independent values |
| Copy construction | Copy-on-write | △ | The copying mechanism differs |
| Move construction | Swift ownership semantics | △ | The object model differs |
| Allocator customization | — | ❌ | No direct counterpart to the C++ allocator API |
| `node_handle` | `Index` | △ | Similar as a position handle, but does not own the node |
| `swap()` | Swift `swap` | ✅ | |
| RAII | Swift's automatic lifetime management | △ | Lifetime / ownership models differ |

`RedBlackTreeSet` has value semantics. Copies can be modified independently:

```swift
var a = set
var b = a

b.insert(value)
```

Changing `b` does not change the value of `a`. `RedBlackTreeSet` uses copy-on-write to implement these value semantics efficiently.

### Implementation Details

`RedBlackTreeSet` manages its elements as a red-black tree. Instead of allocating each node separately, it places multiple nodes together in storage. This reduces allocation overhead while retaining the node-based structure required by the tree.

These are implementation details of `RedBlackTreeSet` itself. This document does not compare the standard library `Set`'s internal storage, layout, or allocation strategy.

## Main Correspondences with `std::set`

Typical operations correspond as follows:

| C++ | `RedBlackTreeSet` |
| --- | --- |
| `std::set<T>` | `RedBlackTreeSet<T>` |
| `set.size()` | `set.count` |
| `set.empty()` | `set.isEmpty` |
| `set.find(x)` | `find(_:)` |
| `set.contains(x)` | `contains(_:)` |
| `set.lower_bound(x)` | `lowerBound(_:)` |
| `set.upper_bound(x)` | `upperBound(_:)` |
| `set.insert(x)` | `insert(_:)` |
| `set.erase(x)` | `remove(_:)` |
| `set.erase(it)` | `erase(_:)` |
| `set.begin()` | `startIndex` |
| `set.end()` | `endIndex` |
| `++it` | `index(after:)` |
| `--it` | `index(before:)` |
| Range-based `for` | `for-in` |

Although API names and types differ, typical algorithms using these `std::set` capabilities can be mapped to Swift:

```text
Sorted sets
Lookup
Insertion
Removal
Lower bound / upper bound
Moving backward and forward
Ascending traversal
```

## Features Closely Tied to C++

The following are closely tied to C++'s object, allocator, and iterator models. `RedBlackTreeSet` does not adopt identical API forms:

- Allocator customization.
- Detaching nodes with `extract()`.
- `merge()` using node transfer.
- C++ construction semantics for `emplace()` / `emplace_hint()`.
- Comparator objects stored per container.

`Index` can serve as a position handle tracking a corresponding node across CoW branches, but it is not equivalent to C++'s `node_handle`, which owns and transfers nodes.

Even without a directly matching C++ API, Swift's other APIs and semantics can sometimes express the intended operation.
