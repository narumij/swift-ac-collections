# ``RedBlackTreeMultiSet``

## Topics

### Creating a MultiSet

- ``RedBlackTreeMultiSet/init()``
- ``RedBlackTreeMultiSet/init(_:)-636ju``
- ``RedBlackTreeMultiSet/init(_:)-78skj``
- ``RedBlackTreeMultiSet/init(_:)-ht39``
- ``RedBlackTreeMultiSet/init(minimumCapacity:)``
- ``RedBlackTreeMultiSet/init(arrayLiteral:)``

### Inspecting a MultiSet

- ``RedBlackTreeMultiSet/isEmpty``
- ``RedBlackTreeMultiSet/count``
- ``RedBlackTreeMultiSet/capacity``
- ``RedBlackTreeMultiSet/count(of:)``
- ``RedBlackTreeMultiSet/first``
- ``RedBlackTreeMultiSet/last``
- ``RedBlackTreeMultiSet/min()``
- ``RedBlackTreeMultiSet/max()``
- ``RedBlackTreeMultiSet/description``
- ``RedBlackTreeMultiSet/debugDescription``
- ``RedBlackTreeMultiSet/customMirror``

### Testing for Membership

- ``RedBlackTreeMultiSet/contains(_:)``

### Finding Elements

- ``RedBlackTreeMultiSet/firstIndex(of:)``
- ``RedBlackTreeMultiSet/firstIndex(after:)``
- ``RedBlackTreeMultiSet/lastIndex(before:)``
- ``RedBlackTreeMultiSet/find(_:)``
- ``RedBlackTreeMultiSet/lowerBound(_:)``
- ``RedBlackTreeMultiSet/upperBound(_:)``
- ``RedBlackTreeMultiSet/equalRange(_:)``

### Working with Indices

- ``RedBlackTreeMultiSet/startIndex``
- ``RedBlackTreeMultiSet/endIndex``
- ``RedBlackTreeMultiSet/subscript(_:)-(RedBlackTreeMultiSet<Element>.Index)``
- ``RedBlackTreeMultiSet/isElement(at:)``
- ``RedBlackTreeMultiSet/isEnd(_:)``
- ``RedBlackTreeMultiSet/index(after:)``
- ``RedBlackTreeMultiSet/index(before:)``
- ``RedBlackTreeMultiSet/index(_:offsetBy:)``
- ``RedBlackTreeMultiSet/index(_:offsetBy:limitedBy:)``
- ``RedBlackTreeMultiSet/formIndex(after:)``
- ``RedBlackTreeMultiSet/formIndex(before:)``
- ``RedBlackTreeMultiSet/formIndex(_:offsetBy:)``
- ``RedBlackTreeMultiSet/formIndex(_:offsetBy:limitedBy:)``

### Working with Ranges and Bounds

- ``RedBlackTreeMultiSet/IndexRange``
- ``RedBlackTreeMultiSet/IndexRangeExpression``
- ``RedBlackTreeMultiSet/Bound``
- ``RedBlackTreeMultiSet/BoundRangeExpression``
- ``RedBlackTreeMultiSet/containsSubrange(_:)-(RedBlackTreeMultiSet<Element>.IndexRange)``
- ``RedBlackTreeMultiSet/containsSubrange(_:)-3zqnk``
- ``RedBlackTreeMultiSet/containsSubrange(_:)-(RedBlackTreeMultiSet<Element>.IndexRangeExpression)``
- ``RedBlackTreeMultiSet/distance(from:to:)-(RedBlackTreeMultiSet<Element>.Index,_)``
- ``RedBlackTreeMultiSet/distance(from:to:)-7t789``
- ``RedBlackTreeMultiSet/subscript(_:)-2vp1w``
- ``RedBlackTreeMultiSet/subscript(_:)-2ye3t``
- ``RedBlackTreeMultiSet/subscript(_:)-22jv6``
- ``RedBlackTreeMultiSet/subscript(_:)-(RedBlackTreeMultiSet<Element>.IndexRange)``
- ``RedBlackTreeMultiSet/subscript(_:)-(RedBlackTreeMultiSet<Element>.IndexRangeExpression)``

### Adding and Updating Elements

- ``RedBlackTreeMultiSet/insert(_:)``
- ``RedBlackTreeMultiSet/insert(_:hint:)``
- ``RedBlackTreeMultiSet/index(inserting:)``
- ``RedBlackTreeMultiSet/update(_:at:)``
- ``RedBlackTreeMultiSet/insert(contentsOf:)-39uhw``
- ``RedBlackTreeMultiSet/insert(contentsOf:)-9etyf``
- ``RedBlackTreeMultiSet/insert(contentsOf:)-dznc``
- ``RedBlackTreeMultiSet/inserting(contentsOf:)-3gb8l``
- ``RedBlackTreeMultiSet/inserting(contentsOf:)-5e16o``
- ``RedBlackTreeMultiSet/inserting(contentsOf:)-o3fo``

### Removing Elements

- ``RedBlackTreeMultiSet/popFirst()``
- ``RedBlackTreeMultiSet/popLast()``
- ``RedBlackTreeMultiSet/removeFirst()``
- ``RedBlackTreeMultiSet/removeFirst(_:)``
- ``RedBlackTreeMultiSet/removeLast()``
- ``RedBlackTreeMultiSet/removeLast(_:)``
- ``RedBlackTreeMultiSet/remove(at:)``
- ``RedBlackTreeMultiSet/removeAll(keepingCapacity:)``
- ``RedBlackTreeMultiSet/removeAll(where:)``
- ``RedBlackTreeMultiSet/removeSubrange(_:)-(RedBlackTreeMultiSet<Element>.IndexRange)``
- ``RedBlackTreeMultiSet/removeSubrange(_:)-(RedBlackTreeMultiSet<Element>.IndexRangeExpression)``
- ``RedBlackTreeMultiSet/removeSubrange(_:)-(UnboundedRange)``
- ``RedBlackTreeMultiSet/erase(where:)``
- ``RedBlackTreeMultiSet/erase(_:)-(RedBlackTreeMultiSet<Element>.IndexRange)``
- ``RedBlackTreeMultiSet/erase(exactly:)``
- ``RedBlackTreeMultiSet/eraseUnique(_:)``
- ``RedBlackTreeMultiSet/eraseMulti(_:)``
- ``RedBlackTreeMultiSet/erase(_:)-(UnboundedRange)``
- ``RedBlackTreeMultiSet/erase(_:)-2t2ok``
- ``RedBlackTreeMultiSet/erase(_:)-(RedBlackTreeMultiSet<Element>.IndexRangeExpression)``
- ``RedBlackTreeMultiSet/erase(_:)-6lojn``
- ``RedBlackTreeMultiSet/erase(_:)-(RedBlackTreeMultiSet<Element>.Index)``
- ``RedBlackTreeMultiSet/erase(_:where:)-(RedBlackTreeMultiSet<Element>.IndexRange,_)``
- ``RedBlackTreeMultiSet/erase(_:where:)-4g5kr``
- ``RedBlackTreeMultiSet/erase(_:where:)-(RedBlackTreeMultiSet<Element>.IndexRangeExpression,_)``

### Traversing a MultiSet

- ``RedBlackTreeMultiSet/makeIterator()``

### Transforming a MultiSet

- ``RedBlackTreeMultiSet/filter(_:)``
- ``RedBlackTreeMultiSet/sorted()``
- ``RedBlackTreeMultiSet/reversed()``

### Comparing MultiSets

- ``RedBlackTreeMultiSet/elementsEqual(_:)``
- ``RedBlackTreeMultiSet/lexicographicallyPrecedes(_:)``
- ``RedBlackTreeMultiSet/isTriviallyIdentical(to:)``
- ``RedBlackTreeMultiSet/==(_:_:)``
- ``RedBlackTreeMultiSet/<(_:_:)``
- ``RedBlackTreeMultiSet/hash(into:)``

### Combining MultiSets

- ``RedBlackTreeMultiSet/union(_:)``
- ``RedBlackTreeMultiSet/intersection(_:)``
- ``RedBlackTreeMultiSet/difference(_:)``
- ``RedBlackTreeMultiSet/symmetricDifference(_:)``
- ``RedBlackTreeMultiSet/formUnion(_:)``
- ``RedBlackTreeMultiSet/formIntersection(_:)``
- ``RedBlackTreeMultiSet/formDifference(_:)``
- ``RedBlackTreeMultiSet/formSymmetricDifference(_:)``

### Reserving Storage

- ``RedBlackTreeMultiSet/reserveCapacity(_:)``

### Encoding and Decoding

- ``RedBlackTreeMultiSet/init(from:)``
- ``RedBlackTreeMultiSet/encode(to:)``

### Supporting Types

- ``RedBlackTreeMultiSet/Element``
- ``RedBlackTreeMultiSet/Index``
- ``RedBlackTreeMultiSet/View``
- ``RedBlackTreeMultiSet/SubSequence``


### Selecting Value Ranges

- ``RedBlackTreeMultiSet/subscript(_:)-(Range<Element>)``
- ``RedBlackTreeMultiSet/subscript(_:)-(ClosedRange<Element>)``
- ``RedBlackTreeMultiSet/subscript(_:)-(PartialRangeFrom<Element>)``
- ``RedBlackTreeMultiSet/subscript(_:)-(PartialRangeUpTo<Element>)``
- ``RedBlackTreeMultiSet/subscript(_:)-(PartialRangeThrough<Element>)``

### Related Guides

- <doc:CommonOperations>
