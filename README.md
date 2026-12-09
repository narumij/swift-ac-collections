<!-- README.ja.md is the canonical source. README.md is its English translation. -->
# swift-ac-collections

English | [日本語](README.ja.md)

[![Platforms](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fnarumij%2Fswift-ac-collections%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/narumij/swift-ac-collections)
<br>
[![CI](https://github.com/narumij/swift-ac-collections/actions/workflows/ci.yml/badge.svg?event=pull_request)](https://github.com/narumij/swift-ac-collections/actions/workflows/ci.yml?query=event%3Apull_request)
[![Swift](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fnarumij%2Fswift-ac-collections%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/narumij/swift-ac-collections)
[![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)


swift-ac-collections provides several data structures, with red-black tree containers as its centerpiece.

Its red-black trees come as a full set of always-sorted containers, including a multiset and a multimap.

Red-black trees are useful when you need both frequent insertions and removals and frequent queries based on sorted order. They handle such workloads in a fraction of the time it takes with standard arrays or sets.

## Red-Black Tree Containers

| | Unique | Duplicates allowed |
| --- | --- | --- |
| Values | [RedBlackTreeSet](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/redblacktreecollections/redblacktreeset) | [RedBlackTreeMultiSet](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/redblacktreecollections/redblacktreemultiset) |
| Keys and values | [RedBlackTreeDictionary](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/redblacktreecollections/redblacktreedictionary) | [RedBlackTreeMultiMap](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/redblacktreecollections/redblacktreemultimap) |

All four types have copy-on-write value semantics and support bound searches, index-based operations, hinted insertion, and range views. They give Swift the counterparts of C++'s `set`, `multiset`, `map`, and `multimap`.

## Example

```swift
import AcCollections

var schedule = RedBlackTreeMultiMap<Int, String>()
schedule.insert(key: 900, value: "Standup")
schedule.insert(key: 1030, value: "Review")
schedule.insert(key: 1030, value: "Interview")
schedule.insert(key: 1300, value: "Lunch")

// Cancel the first event at 10:30
schedule.remove(at: schedule.lowerBound(1030))

// The next event at or after 10:00, and the events around it
let next = schedule.lowerBound(1000)
print(schedule[next])                           // (key: 1030, value: "Interview")
print(schedule[schedule.index(before: next)])   // (key: 900, value: "Standup")
print(schedule[schedule.index(after: next)])    // (key: 1300, value: "Lunch")
```

## Performance

These results compare `RedBlackTreeSet<Int>` with C++'s `std::set` in the same environment.

*Successful lookups: time per element (1 to 16M elements). Apple Silicon, macOS, Swift 6.4 Release. `std::set` was measured in the same environment.*

![Lookup performance of std::set and RedBlackTreeSet (successful lookups, up to 16M)](Benchmarks/versus%20STL%2016M/01%20successful%20lookups.png)


*Removing elements in random order: time per element (1 to 16M elements). Same measurement conditions as above.*

![Removal performance of std::set and RedBlackTreeSet (random removals, up to 16M)](Benchmarks/versus%20STL%2016M/01%20random%20removals.png)


## Installation

Requires Swift 6.2 or later.

Add the package to the dependencies in your `Package.swift`:

```swift
.package(
  url: "https://github.com/narumij/swift-ac-collections",
  from: "0.9.4")
```

Add the product to your target's dependencies:

```swift
.product(name: "AcCollections", package: "swift-ac-collections")
```

Import it in your source code:

```swift
import AcCollections
```

To reduce node memory usage, add `traits: ["USE_COMPACT_NODE_METADATA"]` to `.package(...)`. This reduces the size of node metadata at the cost of a lower limit on the number of nodes a single tree can allocate.

## Documentation

- Introductory guides: [Set](Documentation/RedBlackTreeSet.md), [MultiSet](Documentation/RedBlackTreeMultiSet.md), [MultiMap](Documentation/RedBlackTreeMultiMap.md)
- [Common operations](Sources/RedBlackTreeCollections/RedBlackTreeCollections.docc/CommonOperations.md)
- [API documentation](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/redblacktreecollections)
- C++ correspondence: [`std::set`](Documentation/Compatibility/set.md), [`std::multiset`](Documentation/Compatibility/multiset.md), [`std::map`](Documentation/Compatibility/map.md), [`std::multimap`](Documentation/Compatibility/multimap.md)
- [Memory Safety Design](Documentation/MemorySafety.md)

## Bundled Features

Besides the four red-black tree types, the package includes [permutations](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/nextpermutationmodule) and [buffers](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/elementbuffermodule).

The following features are available only when their traits are enabled. They are experimental, and their APIs may change.

- `ENABLE_OPTIONAL_ELEMENT_BUFFER`: [`OptionalElementBuffer`](https://swiftpackageindex.com/narumij/swift-ac-collections/documentation/optionalelementbuffermodule)
- `ENABLE_EXPERIMENTAL_LRU`: the noncopyable `LRUCache<Key, Value>`

```swift
.package(
  url: "https://github.com/narumij/swift-ac-collections",
  from: "0.9.4",
  traits: ["ENABLE_OPTIONAL_ELEMENT_BUFFER"]),
```

## AtCoder

The version used by the AtCoder 2025 judge is on the `release/AtCoder/2025` branch, and the compatible version is on the `compatible/AtCoder/2025` branch.

```swift
.package(
  url: "https://github.com/narumij/swift-ac-collections",
  branch: "release/AtCoder/2025"),
```

## Other Notes

Declarations whose names begin with `_` are implementation details and carry no public API compatibility guarantee, even when declared `public`.

## License

This library is distributed under the [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0).

RedBlackTreeCollections' `__tree` is adapted from the LLVM implementation. For the original license, see  
[LLVM libc++ license](Licenses/LLVM-libcxx.txt).

Licenses for third-party code, including Swift Collections and Swift Algorithms, are included in [Licenses](Licenses/README.md).

---

Bug reports and feature requests are welcome via Issues or Pull Requests.
