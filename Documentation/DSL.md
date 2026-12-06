<!-- DSL.ja.md is the canonical source. DSL.md is its English translation. -->

# Position DSL

English | [日本語](DSL.ja.md)

Use position expressions to specify positions for subscripting, removal, and other operations.

A position expression is evaluated against the target tree when the API is used,
resolving it to an element position.

How the end position (`end`) and evaluation failure are handled depends on the API
that uses the expression.

Chained expressions are evaluated from left to right. Each relative position is
applied to the position obtained by the preceding expression.

### Basic Positions

| Expression | Meaning | If no matching position exists | Evaluation complexity |
|---|---|---|---|
| `.start` | First element | `end` | O(1) |
| `.last` | Last element | `end` | O(log `count`) |
| `.end` | End position | - | O(1) |
| `.lowerBound(k)` | First element greater than or equal to `k` | `end` | O(log `count`) |
| `.upperBound(k)` | First element greater than `k` | `end` | O(log `count`) |
| `.find(k)` | An element equal to `k` | `end` | O(log `count`) |
| `.first(k)` | First element equal to `k` in traversal order | `end` | O(log `count`) |

`.first(k)` selects the first element in a group of equivalent elements. `.find(k)` does not specifically select the first equivalent element.
The top-level function `first(k)` creates the same bound expression as `.first(k)`.

### Relative Positions

Relative positions can be chained onto a position expression.

| Expression | Meaning | Additional evaluation complexity |
|---|---|---|
| `.before` | Previous position | Worst-case O(log `count`), amortized O(1) |
| `.after` | Next position | Worst-case O(log `count`), amortized O(1) |
| `.advanced(by: n)` | Position reached by moving `n` elements | Amortized O(`n`) |
| `.advanced(by: n, limit: limit)` | Position reached by moving `n` elements with `limit` as a boundary | Amortized O(`n`) + the cost of evaluating `limit` |

`.before`, `.after`, and `.advanced(by:)` operate relative to the position
obtained by evaluating the preceding expression.

Attempting to move before the start or beyond the end causes evaluation to fail.

The `limit` in `advanced(by:limit:)` can be another position expression.
It is evaluated independently against the target tree.

If the movement operation reports that it has reached `limit`,
the expression evaluates to the position of `limit`.

The complexity of an entire position expression is the sum of the evaluation costs of its components.

### Examples

```swift
var numbers = RedBlackTreeSet<Int>(0..<10)
let number = numbers[.start.after]
// .start -> 0
// .after -> 1
print(number!) // -> 1
```

```swift
var numbers = RedBlackTreeSet<Int>(0..<10)
let number = numbers[.lowerBound(20).before.advanced(by: -1)]
// .lowerBound(20) → end
// .before         → 9
// .advanced(-1)   → 8
print(number!) // -> 8
```
