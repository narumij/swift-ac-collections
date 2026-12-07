# ``RedBlackTreeMultiMap``

## Topics

### Creating a MultiMap

- ``RedBlackTreeMultiMap/init()``
- ``RedBlackTreeMultiMap/init(keysWithValues:)-7p6fq``
- ``RedBlackTreeMultiMap/init(keysWithValues:)-59806``
- ``RedBlackTreeMultiMap/init(sortedKeysWithValues:)-7qbur``
- ``RedBlackTreeMultiMap/init(sortedKeysWithValues:)-5ga8j``
- ``RedBlackTreeMultiMap/init(grouping:by:)``
- ``RedBlackTreeMultiMap/init(minimumCapacity:)``
- ``RedBlackTreeMultiMap/init(arrayLiteral:)``
- ``RedBlackTreeMultiMap/init(dictionaryLiteral:)``

### Inspecting a MultiMap

- ``RedBlackTreeMultiMap/isEmpty``
- ``RedBlackTreeMultiMap/count``
- ``RedBlackTreeMultiMap/capacity``
- ``RedBlackTreeMultiMap/count(forKey:)``
- ``RedBlackTreeMultiMap/first``
- ``RedBlackTreeMultiMap/last``
- ``RedBlackTreeMultiMap/min()``
- ``RedBlackTreeMultiMap/max()``
- ``RedBlackTreeMultiMap/description``
- ``RedBlackTreeMultiMap/debugDescription``
- ``RedBlackTreeMultiMap/customMirror``

### Accessing Keys and Values

- ``RedBlackTreeMultiMap/keys``
- ``RedBlackTreeMultiMap/values``
- ``RedBlackTreeMultiMap/subscript(_:)-4080a``
- ``RedBlackTreeMultiMap/subscript(_:)-(RedBlackTreeMultiMap<Key,Value>.Index)``

### Finding Keys

- ``RedBlackTreeMultiMap/contains(key:)``
- ``RedBlackTreeMultiMap/firstIndex(of:)``
- ``RedBlackTreeMultiMap/firstIndex(after:)``
- ``RedBlackTreeMultiMap/lastIndex(before:)``
- ``RedBlackTreeMultiMap/find(_:)``
- ``RedBlackTreeMultiMap/lowerBound(_:)``
- ``RedBlackTreeMultiMap/upperBound(_:)``
- ``RedBlackTreeMultiMap/equalRange(_:)``

### Working with Indices

- ``RedBlackTreeMultiMap/startIndex``
- ``RedBlackTreeMultiMap/endIndex``
- ``RedBlackTreeMultiMap/isElement(at:)``
- ``RedBlackTreeMultiMap/isEnd(_:)``
- ``RedBlackTreeMultiMap/index(after:)``
- ``RedBlackTreeMultiMap/index(before:)``
- ``RedBlackTreeMultiMap/index(_:offsetBy:)``
- ``RedBlackTreeMultiMap/index(_:offsetBy:limitedBy:)``
- ``RedBlackTreeMultiMap/formIndex(after:)``
- ``RedBlackTreeMultiMap/formIndex(before:)``
- ``RedBlackTreeMultiMap/formIndex(_:offsetBy:)``
- ``RedBlackTreeMultiMap/formIndex(_:offsetBy:limitedBy:)``

### Working with Ranges and Bounds

- ``RedBlackTreeMultiMap/IndexRange``
- ``RedBlackTreeMultiMap/IndexRangeExpression``
- ``RedBlackTreeMultiMap/Bound``
- ``RedBlackTreeMultiMap/BoundRangeExpression``
- ``RedBlackTreeMultiMap/containsSubrange(_:)-279lo``
- ``RedBlackTreeMultiMap/containsSubrange(_:)-(RedBlackTreeMultiMap<Key,Value>.IndexRange)``
- ``RedBlackTreeMultiMap/containsSubrange(_:)-(RedBlackTreeMultiMap<Key,Value>.IndexRangeExpression)``
- ``RedBlackTreeMultiMap/distance(from:to:)-20v5u``
- ``RedBlackTreeMultiMap/distance(from:to:)-(RedBlackTreeMultiMap<Key,Value>.Index,_)``
- ``RedBlackTreeMultiMap/subscript(_:)-4lurb``
- ``RedBlackTreeMultiMap/subscript(_:)-7d1jh``
- ``RedBlackTreeMultiMap/subscript(_:)-1d5vr``
- ``RedBlackTreeMultiMap/subscript(_:)-(RedBlackTreeMultiMap<Key,Value>.IndexRange)``
- ``RedBlackTreeMultiMap/subscript(_:)-(RedBlackTreeMultiMap<Key,Value>.IndexRangeExpression)``

### Adding and Updating Keys and Values

- ``RedBlackTreeMultiMap/insert(_:)``
- ``RedBlackTreeMultiMap/insert(_:hint:)``
- ``RedBlackTreeMultiMap/insert(key:value:)``
- ``RedBlackTreeMultiMap/index(inserting:)``
- ``RedBlackTreeMultiMap/updateValue(_:at:)``
- ``RedBlackTreeMultiMap/insert(contentsOf:)-5hni4``
- ``RedBlackTreeMultiMap/insert(contentsOf:)-7iqxa``
- ``RedBlackTreeMultiMap/inserting(contentsOf:)-5exqs``
- ``RedBlackTreeMultiMap/inserting(contentsOf:)-66b3t``

### Removing Key-Value Pairs

- ``RedBlackTreeMultiMap/popFirst()``
- ``RedBlackTreeMultiMap/popLast()``
- ``RedBlackTreeMultiMap/removeFirst()``
- ``RedBlackTreeMultiMap/removeFirst(_:)``
- ``RedBlackTreeMultiMap/removeLast()``
- ``RedBlackTreeMultiMap/removeLast(_:)``
- ``RedBlackTreeMultiMap/remove(at:)``
- ``RedBlackTreeMultiMap/removeAll(keepingCapacity:)``
- ``RedBlackTreeMultiMap/removeAll(where:)``
- ``RedBlackTreeMultiMap/removeSubrange(_:)-(RedBlackTreeMultiMap<Key,Value>.IndexRange)``
- ``RedBlackTreeMultiMap/removeSubrange(_:)-(RedBlackTreeMultiMap<Key,Value>.IndexRangeExpression)``
- ``RedBlackTreeMultiMap/removeSubrange(_:)-(UnboundedRange)``
- ``RedBlackTreeMultiMap/erase(where:)``
- ``RedBlackTreeMultiMap/erase(_:)-(RedBlackTreeMultiMap<Key,Value>.IndexRangeExpression)``
- ``RedBlackTreeMultiMap/eraseUnique(_:)``
- ``RedBlackTreeMultiMap/eraseMulti(_:)``
- ``RedBlackTreeMultiMap/erase(exactly:)``
- ``RedBlackTreeMultiMap/erase(_:)-(UnboundedRange)``
- ``RedBlackTreeMultiMap/erase(_:)-1at5``
- ``RedBlackTreeMultiMap/erase(_:)-4mzti``
- ``RedBlackTreeMultiMap/erase(_:)-(RedBlackTreeMultiMap<Key,Value>.IndexRange)``
- ``RedBlackTreeMultiMap/erase(_:)-(RedBlackTreeMultiMap<Key,Value>.Index)``
- ``RedBlackTreeMultiMap/erase(_:where:)-(RedBlackTreeMultiMap<Key,Value>.IndexRange,_)``
- ``RedBlackTreeMultiMap/erase(_:where:)-(RedBlackTreeMultiMap<Key,Value>.IndexRangeExpression,_)``
- ``RedBlackTreeMultiMap/erase(_:where:)-87l6w``

### Traversing a MultiMap

- ``RedBlackTreeMultiMap/makeIterator()``

### Transforming a MultiMap

- ``RedBlackTreeMultiMap/filter(_:)``
- ``RedBlackTreeMultiMap/mapValues(_:)``
- ``RedBlackTreeMultiMap/compactMapValues(_:)``
- ``RedBlackTreeMultiMap/sorted()``
- ``RedBlackTreeMultiMap/reversed()``

### Comparing MultiMaps

- ``RedBlackTreeMultiMap/isTriviallyIdentical(to:)``
- ``RedBlackTreeMultiMap/==(_:_:)``
- ``RedBlackTreeMultiMap/<(_:_:)``
- ``RedBlackTreeMultiMap/hash(into:)``

### Reserving Storage

- ``RedBlackTreeMultiMap/reserveCapacity(_:)``

### Encoding and Decoding

- ``RedBlackTreeMultiMap/init(from:)``
- ``RedBlackTreeMultiMap/encode(to:)``

### Supporting Types

- ``RedBlackTreeMultiMap/Element``
- ``RedBlackTreeMultiMap/Index``
- ``RedBlackTreeMultiMap/View``
- ``RedBlackTreeMultiMap/Keys-swift.typealias``
- ``RedBlackTreeMultiMap/Values-swift.typealias``
- ``RedBlackTreeMultiMap/SubSequence``


### Selecting Key Ranges

- ``RedBlackTreeMultiMap/subscript(_:)-(Range<Key>)``
- ``RedBlackTreeMultiMap/subscript(_:)-(ClosedRange<Key>)``
- ``RedBlackTreeMultiMap/subscript(_:)-(PartialRangeFrom<Key>)``
- ``RedBlackTreeMultiMap/subscript(_:)-(PartialRangeUpTo<Key>)``
- ``RedBlackTreeMultiMap/subscript(_:)-(PartialRangeThrough<Key>)``

### Related Guides

- <doc:CommonOperations>
