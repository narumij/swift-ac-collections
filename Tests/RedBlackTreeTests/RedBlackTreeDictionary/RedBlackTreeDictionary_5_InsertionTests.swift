import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionaryInsertionTests: RedBlackTreeTestCase {

  func test_keySubscript_insertsUpdatesAndRemovesValues() {
    var dictionary = RedBlackTreeDictionary<Int, String>()

    dictionary[2] = "two"
    XCTAssertEqual(dictionary[2], "two")

    dictionary[2] = "updated"
    XCTAssertEqual(dictionary[2], "updated")

    dictionary[2] = nil
    XCTAssertNil(dictionary[2])
    XCTAssertTrue(dictionary.isEmpty)
  }

  func test_keySubscript_assigningNilToMissingKeyIsANoOp() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [1: "one"]

    dictionary[999] = nil

    XCTAssertNil(dictionary[999])
    XCTAssertEqual(dictionary.count, 1)
    XCTAssertEqual(dictionary[1], "one")
  }

  /// 共有中のDictionaryで、存在しないキーにnilを代入しても、木をコピーしないこと（RBT-081）
  func test_keySubscript_assigningNilToMissingKeyInSharedDictionaryDoesNotCopy()
  {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    var shared = original

    shared[99] = nil

    XCTAssertEqual(shared.map(\.key), [1, 2, 3])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "存在しないキーへのnil代入で木がコピーされた"
    )
  }

  func test_defaultSubscript_doesNotInsertUntilMutated() {
    var dictionary = RedBlackTreeDictionary<Int, [String]>()

    XCTAssertEqual(dictionary[1, default: []], [])
    XCTAssertNil(dictionary[1])

    dictionary[1, default: []].append("one")
    dictionary[1, default: []].append("another")
    XCTAssertEqual(dictionary[1], ["one", "another"])
  }

  /// デフォルト値付きsubscriptによる加算結果が、挿入に伴う二重ローテーション後も
  /// 新しく挿入したキーの値に反映されることを確認する。
  ///
  /// キー3、1の順で作った木へキー2を挿入すると、挿入直後・回転前の形は次のようになる。
  ///
  /// ```
  ///     3
  ///    /
  ///   1
  ///    \
  ///     2  <- 挿入ノード
  /// ```
  ///
  /// キー2を探索した`__find_equal`が返す`__child`は、ノード1が所有する右子の
  /// ポインタを指している。挿入直後にはその`pointee`がノード2になるものの、
  /// 赤黒木を修復するためにノード1で左回転、続いてノード3で右回転が行われる。
  /// 修復後の木は次の形になる。
  ///
  /// ```
  ///     2
  ///    / \
  ///   1   3
  /// ```
  ///
  /// このとき、探索時に保存した`__child`自体は引き続き「ノード1の右子」を指すが、
  /// ローテーションによってそのスロットの`pointee`はnullへ書き換えられている。
  /// したがって挿入後に`__child.pointee`からmapped valueを取得すると、ノード2では
  /// ない場所を更新しようとしてしまい、`+= 1`が挿入済みの値へ反映されない。
  ///
  /// このテストは、回転後に古い子スロットを再参照して更新先を取り違える誤りを検出する。
  func test_defaultSubscript_returnsInsertedValueAfterDoubleRotation() {
    var dictionary: RedBlackTreeDictionary<Int, Int> = [3: 30, 1: 10]

    dictionary[2, default: 0] += 1

    XCTAssertEqual(dictionary[2], 1)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
  }

  /// 上の再現ケースを左右反転したケース。キー2の探索で得た`__child`はノード3の
  /// 左子スロットを指すが、ノード3での右回転とノード1での左回転によって、その
  /// スロットもnullへ書き換えられる。片側の回転だけを考慮した修正を検出する。
  func
    test_defaultSubscript_updatesInsertedValueAfterRightLeftDoubleRotation()
  {
    var dictionary: RedBlackTreeDictionary<Int, Int> = [1: 10, 3: 30]

    dictionary[2, default: 0] += 1

    XCTAssertEqual(dictionary[2], 1)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
  }

  /// 未登録キーを左外側へ挿入して右単回転が発生するケース。
  /// 回転後も、挿入したキーの値に加算結果が反映されることを確認する。
  func test_defaultSubscript_updatesInsertedValueAfterRightRotation()
  {
    var dictionary: RedBlackTreeDictionary<Int, Int> = [3: 30, 2: 20]

    dictionary[1, default: 0] += 1

    XCTAssertEqual(dictionary[1], 1)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
  }

  /// 右単回転の左右対称となる左単回転のケース。
  /// 回転後も、挿入したキーの値に加算結果が反映されることを確認する。
  func test_defaultSubscript_updatesInsertedValueAfterLeftRotation()
  {
    var dictionary: RedBlackTreeDictionary<Int, Int> = [1: 10, 2: 20]

    dictionary[3, default: 0] += 1

    XCTAssertEqual(dictionary[3], 1)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])
  }

  func test_insert_returnsInsertedFlagAndExistingMemberOnDuplicate() {
    var dictionary = RedBlackTreeDictionary<Int, Int>()

    let first = dictionary.insert((3, 10))
    XCTAssertTrue(first.inserted)
    XCTAssertEqual(first.memberAfterInsert.key, 3)
    XCTAssertEqual(first.memberAfterInsert.value, 10)
    XCTAssertEqual(dictionary[3], 10)

    let duplicate = dictionary.insert((3, 20))
    XCTAssertFalse(duplicate.inserted)
    XCTAssertEqual(duplicate.memberAfterInsert.value, 10)
    XCTAssertEqual(dictionary[3], 10)
  }

  /// 共有中の辞書に既存のキーをinsertしても、木をコピーしないこと（RBT-086）
  func test_insert_existingKeyIntoSharedDictionaryDoesNotCopy() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    var shared = original

    let result = shared.insert((2, "x"))

    XCTAssertFalse(result.inserted)
    XCTAssertEqual(result.memberAfterInsert.value, "b")
    XCTAssertEqual(shared.map(\.value), ["a", "b", "c"])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "既存キーのinsertで木がコピーされた"
    )
  }

  func test_insertKeyValue_returnsInsertedFlagAndExistingMemberOnDuplicate() {
    var dictionary = RedBlackTreeDictionary<Int, Int>()

    let first = dictionary.insert(key: 3, value: 10)
    XCTAssertTrue(first.inserted)
    XCTAssertEqual(first.memberAfterInsert.value, 10)

    let duplicate = dictionary.insert(key: 3, value: 20)
    XCTAssertFalse(duplicate.inserted)
    XCTAssertEqual(duplicate.memberAfterInsert.value, 10)
    XCTAssertEqual(dictionary[3], 10)
  }

  func
    test_insertWithHint_insertsRegardlessOfHintAccuracyAndRejectsDuplicateKey()
  {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "one", 3: "three",
    ]

    let goodHint = dictionary.firstIndex(of: 3)!
    let insertedWithGoodHint = dictionary.insert((2, "two"), hint: goodHint)
    XCTAssertTrue(insertedWithGoodHint.inserted)
    XCTAssertEqual(dictionary[insertedWithGoodHint.indexAfterInsert].key, 2)

    let insertedWithBadHint = dictionary.insert(
      (4, "four"),
      hint: dictionary.startIndex
    )
    XCTAssertTrue(insertedWithBadHint.inserted)
    XCTAssertEqual(dictionary[insertedWithBadHint.indexAfterInsert].key, 4)

    let duplicate = dictionary.insert(
      (2, "replacement"),
      hint: dictionary.endIndex
    )
    XCTAssertFalse(duplicate.inserted)
    XCTAssertEqual(dictionary[2], "two")
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3, 4])
  }

  /// ヒント付きupdateが新規キーではnilを返し、既存キーでは旧エントリを返して値を置き換えること
  func test_updateWithHint_returnsNilForNewKeyAndOldEntryForExistingKey() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "one", 3: "three",
    ]

    let insertedWithGoodHint = dictionary.update(
      (2, "two"),
      hint: dictionary.firstIndex(of: 3)!
    )
    XCTAssertNil(insertedWithGoodHint)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])

    let insertedWithBadHint = dictionary.update(
      (4, "four"),
      hint: dictionary.startIndex
    )
    XCTAssertNil(insertedWithBadHint)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3, 4])

    let replaced = dictionary.update(
      (2, "replacement"),
      hint: dictionary.endIndex
    )
    XCTAssertEqual(replaced?.key, 2)
    XCTAssertEqual(replaced?.value, "two")
    XCTAssertEqual(dictionary[2], "replacement")
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3, 4])
  }

  /// `insert(key:value:hint:)`が、`insert(_:hint:)`(タプル版)と同じ結果
  /// (新規キーでの挿入成功・重複キーでの拒否)になること
  func test_insertWithKeyValueHint_matchesTupleHintBehavior() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "one", 3: "three",
    ]

    let insertedWithGoodHint = dictionary.insert(
      key: 2,
      value: "two",
      hint: dictionary.firstIndex(of: 3)!
    )
    XCTAssertTrue(insertedWithGoodHint.inserted)
    XCTAssertEqual(dictionary[insertedWithGoodHint.indexAfterInsert].key, 2)

    let insertedWithBadHint = dictionary.insert(
      key: 4,
      value: "four",
      hint: dictionary.startIndex
    )
    XCTAssertTrue(insertedWithBadHint.inserted)
    XCTAssertEqual(dictionary[insertedWithBadHint.indexAfterInsert].key, 4)

    let duplicate = dictionary.insert(
      key: 2,
      value: "replacement",
      hint: dictionary.endIndex
    )
    XCTAssertFalse(duplicate.inserted)
    XCTAssertEqual(dictionary[2], "two")
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3, 4])
  }

  /// `updateValue(_:forKey:hint:)`が、新規キーでは`nil`を返し、既存キーでは
  /// 旧値を返して値を置き換えること
  func test_updateValueWithHint_returnsNilForNewKeyAndOldValueForExistingKey() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [
      1: "one", 3: "three",
    ]

    let insertedWithGoodHint = dictionary.updateValue(
      "two",
      forKey: 2,
      hint: dictionary.firstIndex(of: 3)!
    )
    XCTAssertNil(insertedWithGoodHint)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3])

    let insertedWithBadHint = dictionary.updateValue(
      "four",
      forKey: 4,
      hint: dictionary.startIndex
    )
    XCTAssertNil(insertedWithBadHint)
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3, 4])

    let replaced = dictionary.updateValue(
      "replacement",
      forKey: 2,
      hint: dictionary.endIndex
    )
    XCTAssertEqual(replaced, "two")
    XCTAssertEqual(dictionary[2], "replacement")
    XCTAssertEqual(dictionary.map(\.key), [1, 2, 3, 4])
  }

  /// hint付きでも、既存のキーなら共有中の辞書の木をコピーしないこと（RBT-086）
  func test_insertWithHint_existingKeyIntoSharedDictionaryDoesNotCopy() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    var shared = original

    let result = shared.insert((2, "x"), hint: shared.startIndex)

    XCTAssertFalse(result.inserted)
    XCTAssertEqual(shared[result.indexAfterInsert].value, "b")
    XCTAssertEqual(shared.map(\.value), ["a", "b", "c"])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "既存キーのhint付きinsertで木がコピーされた"
    )
  }

  func test_updateValue_returnsTheReplacedValue() {
    var dictionary: RedBlackTreeDictionary<Int, String> = [1: "old"]

    XCTAssertEqual(dictionary.updateValue("new", forKey: 1), "old")
    XCTAssertNil(dictionary.updateValue("two", forKey: 2))

    XCTAssertEqual(dictionary[1], "new")
    XCTAssertEqual(dictionary[2], "two")
  }

  func test_merge_combinesDuplicateKeysAndInsertsNewKeys() {
    var dictionary: RedBlackTreeDictionary<String, Int> = ["a": 1, "b": 2]

    dictionary.merge([("b", 10), ("c", 3)]) { old, new in old + new }

    XCTAssertEqual(dictionary["a"], 1)
    XCTAssertEqual(dictionary["b"], 12)
    XCTAssertEqual(dictionary["c"], 3)
  }

  func test_merge_fromAnotherDictionary_combinesDuplicateKeysAndInsertsNewKeys()
  {
    var dictionary: RedBlackTreeDictionary<String, Int> = ["a": 1, "b": 2]
    let other: RedBlackTreeDictionary<String, Int> = ["b": 10, "c": 3]

    dictionary.merge(other) { old, new in old + new }

    XCTAssertEqual(dictionary["a"], 1)
    XCTAssertEqual(dictionary["b"], 12)
    XCTAssertEqual(dictionary["c"], 3)
    XCTAssertEqual(other["b"], 10)
  }

  func test_merge_emptyDictionaryIntoSharedDictionaryDoesNotCopy() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    var shared = original

    shared.merge(RedBlackTreeDictionary<Int, String>()) { $1 }

    XCTAssertEqual(shared.map(\.key), [1, 2, 3])
    XCTAssertEqual(shared.map(\.value), ["a", "b", "c"])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "空のDictionaryのmergeで木がコピーされた"
    )
  }

  func test_merge_emptySequenceIntoSharedDictionaryDoesNotCopy() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    var shared = original

    shared.merge([(Int, String)]()) { $1 }

    XCTAssertEqual(shared.map(\.key), [1, 2, 3])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "空のSequenceのmergeで木がコピーされた"
    )
  }

  func test_merge_singlePassSequenceConsumesEveryElementOnce() {
    let original: RedBlackTreeDictionary<Int, String> = [1: "a", 3: "c"]

    var newFirst = original
    let newFirstSource = SinglePassSequence([(0, "x"), (3, "y"), (5, "z")])
    newFirst.merge(newFirstSource) { $0 + $1 }
    XCTAssertEqual(newFirst.map(\.key), [0, 1, 3, 5])
    XCTAssertEqual(newFirst.map(\.value), ["x", "a", "cy", "z"])
    XCTAssertEqual(newFirstSource.makeIteratorCount, 1)
    XCTAssertTrue(newFirstSource.isExhausted)

    var existingFirst = original
    let existingFirstSource = SinglePassSequence([(3, "y"), (0, "x")])
    existingFirst.merge(existingFirstSource) { $0 + $1 }
    XCTAssertEqual(existingFirst.map(\.key), [0, 1, 3])
    XCTAssertEqual(existingFirst.map(\.value), ["x", "a", "cy"])
    XCTAssertEqual(existingFirstSource.makeIteratorCount, 1)
    XCTAssertTrue(existingFirstSource.isExhausted)

    XCTAssertEqual(original.map(\.value), ["a", "c"])
  }

  /// default付きsubscriptのdefaultは必要なときだけ評価されること（RBT-044 D1）。
  /// 既存キーの読み出し・変更では評価せず、未登録キーの読み出しでは評価しても登録せず、
  /// 未登録キーの初回変更で一度だけ評価して登録すること。
  func test_defaultSubscript_evaluatesDefaultOnlyWhenNeeded() {
    var dictionary: RedBlackTreeDictionary<Int, Int> = [1: 10]
    var evaluations = 0
    func makeDefault() -> Int {
      evaluations += 1
      return 0
    }

    XCTAssertEqual(dictionary[1, default: makeDefault()], 10)
    dictionary[1, default: makeDefault()] += 1
    XCTAssertEqual(evaluations, 0, "既存キーではdefaultを評価しないこと")
    XCTAssertEqual(dictionary[1], 11)

    XCTAssertEqual(dictionary[2, default: makeDefault()], 0)
    XCTAssertEqual(evaluations, 1)
    XCTAssertNil(dictionary[2], "未登録キーの読み出しは登録しないこと")
    XCTAssertEqual(dictionary.count, 1)

    dictionary[2, default: makeDefault()] += 5
    XCTAssertEqual(evaluations, 2, "未登録キーの初回変更で一度だけ評価すること")
    XCTAssertEqual(dictionary[2], 5)
    dictionary[2, default: makeDefault()] += 1
    XCTAssertEqual(evaluations, 2, "登録後の変更では評価しないこと")
    XCTAssertEqual(dictionary[2], 6)
    XCTAssertEqual(dictionary.map(\.key), [1, 2])
  }

  /// 共有コピーを残したまま、default付きsubscriptで既存キーまたは未登録キーを変更しても、
  /// 共有元のkey/valueは変わらないこと（RBT-044 D1）
  func test_defaultSubscript_mutationLeavesSharedOriginalUnchanged() {
    let original: RedBlackTreeDictionary<Int, [String]> = [1: ["a"]]

    var existing = original
    existing[1, default: []].append("b")
    XCTAssertEqual(existing.map(\.key), [1])
    XCTAssertEqual(existing[1], ["a", "b"])

    var absent = original
    absent[2, default: []].append("c")
    XCTAssertEqual(absent.map(\.key), [1, 2])
    XCTAssertEqual(absent[1], ["a"])
    XCTAssertEqual(absent[2], ["c"])

    XCTAssertEqual(original.map(\.key), [1])
    XCTAssertEqual(original[1], ["a"])
    XCTAssertNil(original[2])
  }

  /// Valueが`Optional`のとき、未登録・登録済み`nil`・登録済みの値を区別すること（RBT-044 D3）。
  /// `.some(nil)`の代入は登録を保ち、外側の`nil`の代入は削除し、default付き読み出しは
  /// 登録済み`nil`を未登録と取り違えないこと。
  func test_optionalValue_distinguishesAbsentKeyStoredNilAndStoredValue() {
    enum Slot: Equatable {
      case absent
      case storedNil
      case stored(Int)
    }
    var dictionary = RedBlackTreeDictionary<Int, Int?>()
    func slot(_ key: Int) -> Slot {
      switch dictionary[key] {
      case .none: return .absent
      case .some(.none): return .storedNil
      case .some(.some(let value)): return .stored(value)
      }
    }

    dictionary[1] = Int??.some(nil)
    dictionary[2] = Int??.some(5)
    XCTAssertEqual(slot(1), .storedNil)
    XCTAssertEqual(slot(2), .stored(5))
    XCTAssertEqual(slot(3), .absent)
    XCTAssertEqual(dictionary.map(\.key), [1, 2])

    dictionary[2] = Int??.some(nil)
    XCTAssertEqual(slot(2), .storedNil, "`.some(nil)`の代入は登録を保つこと")
    XCTAssertEqual(dictionary.count, 2)

    XCTAssertEqual(
      dictionary[1, default: 7],
      Int?.none,
      "登録済み`nil`はdefaultに置き換わらないこと"
    )
    XCTAssertEqual(dictionary[3, default: 7], 7)
    XCTAssertEqual(slot(3), .absent)

    dictionary[2] = Int??.none
    XCTAssertEqual(slot(2), .absent, "外側の`nil`の代入は削除すること")
    XCTAssertEqual(dictionary.map(\.key), [1])
    XCTAssertEqual(slot(1), .storedNil)
  }

  /// merge(_:uniquingKeysWith:)は統合closureのエラーをそのまま投げ、投げた後は残りを処理しないこと。
  /// Sequence版・Dictionary版とも、共有していた元の辞書と相手の辞書は変わらず、
  /// 受け取った参照値もエラーの後に残らないこと。変更側の途中状態は検査しない（RBT-044 D2）
  func test_merge_rethrowsCombineErrorAndKeepsSharedOriginalAndOther() {
    final class Box {
      let id: Int;
      init(_ id: Int) { self.id = id }
    }
    struct StopError: Error, Equatable {}

    weak var weakIncoming: Box?
    do {
      let kept = Box(0)
      let original: RedBlackTreeDictionary<Int, Box> = [1: kept]
      let incoming = Box(1)
      weakIncoming = incoming
      var calls = 0

      var fromSequence = original
      XCTAssertThrowsError(
        try fromSequence.merge([(1, incoming), (1, Box(2)), (2, Box(3))]) {
          _,
          _ in
          calls += 1
          throw StopError()
        }
      ) { error in XCTAssertEqual(error as? StopError, StopError()) }
      XCTAssertEqual(calls, 1, "エラーの後に統合closureを呼ばないこと")

      let other: RedBlackTreeDictionary<Int, Box> = [1: incoming, 2: Box(4)]
      var fromDictionary = original
      calls = 0
      XCTAssertThrowsError(
        try fromDictionary.merge(other) { _, _ in
          calls += 1
          throw StopError()
        }
      ) { error in XCTAssertEqual(error as? StopError, StopError()) }
      XCTAssertEqual(calls, 1)

      XCTAssertEqual(original.map(\.key), [1])
      XCTAssertTrue(original[1] === kept)
      XCTAssertEqual(other.map(\.key), [1, 2])
      XCTAssertTrue(other[1] === incoming)
    }
    XCTAssertNil(weakIncoming, "エラーの後、受け取った参照値が残らないこと")
  }

  /// merging(_:uniquingKeysWith:)は統合closureのエラーをそのまま投げ、どちらの入力も変えないこと（RBT-044 D2）
  func test_merging_rethrowsCombineErrorAndKeepsBothInputs() {
    struct StopError: Error, Equatable {}
    let original: RedBlackTreeDictionary<String, Int> = ["a": 1, "b": 2]
    let other: RedBlackTreeDictionary<String, Int> = ["b": 10, "c": 3]

    XCTAssertThrowsError(
      try original.merging(other) { _, _ in throw StopError() }
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertThrowsError(
      try original.merging([("b", 20)]) { _, _ in throw StopError() }
    ) { error in XCTAssertEqual(error as? StopError, StopError()) }
    XCTAssertEqual(original.map(\.key), ["a", "b"])
    XCTAssertEqual(original.map(\.value), [1, 2])
    XCTAssertEqual(other.map(\.key), ["b", "c"])
    XCTAssertEqual(other.map(\.value), [10, 3])
  }

  func test_merging_returnsChangedCopyAndPreservesOriginal() {
    let original: RedBlackTreeDictionary<String, Int> = ["a": 1, "b": 2]

    let result = original.merging([("b", 10), ("c", 3)]) { _, new in new }

    XCTAssertEqual(original["b"], 2)
    XCTAssertNil(original["c"])
    XCTAssertEqual(result["b"], 10)
    XCTAssertEqual(result["c"], 3)
  }

  /// 新しいキーへの`index(inserting:)`は挿入し、`inserted`は`true`、`index`は
  /// 挿入した要素を指すこと。
  func test_indexInserting_insertsNewKey() {
    var dictionary: RedBlackTreeDictionary = ["a": 1]

    let result = dictionary.index(inserting: ("b", 2))

    XCTAssertTrue(result.inserted)
    XCTAssertEqual(dictionary[result.index].key, "b")
    XCTAssertEqual(dictionary[result.index].value, 2)
    XCTAssertEqual(dictionary.count, 2)
  }

  /// 既存キーへの`index(inserting:)`は既存の値を置き換えず、`inserted`は`false`、
  /// `index`は既存の要素を指すこと。
  func test_indexInserting_existingKeyKeepsValueAndReturnsExistingIndex() {
    var dictionary: RedBlackTreeDictionary = ["a": 1, "b": 2]
    let existing = dictionary.index(forKey: "b")!

    let result = dictionary.index(inserting: ("b", 20))

    XCTAssertFalse(result.inserted)
    XCTAssertEqual(result.index, existing)
    XCTAssertEqual(dictionary["b"], 2, "既存の値は置き換えないはず")
    XCTAssertEqual(dictionary.count, 2)
  }

  /// 共有中の辞書に既存のキーを`index(inserting:)`しても、木をコピーしないこと（RBT-086）
  func test_indexInserting_existingKeyIntoSharedDictionaryDoesNotCopy() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    var shared = original

    let result = shared.index(inserting: (2, "x"))

    XCTAssertFalse(result.inserted)
    XCTAssertEqual(shared[result.index].value, "b")
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "既存キーのindex(inserting:)で木がコピーされた"
    )
  }

  /// `erase(exactly:)`は、Indexが指す要素を削除し、後続のIndexを返すこと。
  func test_eraseExactly_removesIndexedElementAndReturnsSuccessor() {
    var dictionary: RedBlackTreeDictionary = ["a": 1, "b": 2, "c": 3]
    let index = dictionary.index(forKey: "b")!

    let successor = dictionary.erase(exactly: index)

    XCTAssertNotNil(successor)
    XCTAssertEqual(successor, dictionary.index(forKey: "c"))
    XCTAssertNil(dictionary["b"])
    XCTAssertEqual(dictionary.map(\.key), ["a", "c"])

    // 削除済みのIndexとendIndexでは何も削除しない。
    XCTAssertNil(dictionary.erase(exactly: index))
    XCTAssertNil(dictionary.erase(exactly: dictionary.endIndex))
    XCTAssertEqual(dictionary.map(\.key), ["a", "c"])
  }

  /// 空のDictionaryに対して`erase(exactly:)`を呼んでもトラップせず、`nil`を返すこと。
  /// コピー回数の計測を有効にした構成では、バッファをコピーしないことも確認する。
  func test_eraseExactly_onEmptyDictionaryReturnsNilWithoutCopy() {
    var dictionary = RedBlackTreeDictionary<String, Int>()

    #if _TREE_COPY_COUNTER
    XCTAssertEqual(dictionary._copyCount, 0)
    #endif
    XCTAssertNil(dictionary.erase(exactly: dictionary.startIndex))
    #if _TREE_COPY_COUNTER
    XCTAssertEqual(dictionary._copyCount, 0, "空の削除はnilを返すだけで、バッファのコピーを発生させないはず")
    #endif
    XCTAssertNil(dictionary.erase(exactly: dictionary.endIndex))
  }

  /// 共有中の空でない木に`endIndex`で`erase(exactly:)`しても、`nil`を返し木をコピーしないこと（RBT-081）。
  func test_eraseExactly_endIndexKeepsSharedStorage() {
    let original: RedBlackTreeDictionary<Int, String> = [
      1: "a", 2: "b", 3: "c",
    ]
    var shared = original

    XCTAssertNil(shared.erase(exactly: shared.endIndex))

    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "endIndexのerase(exactly:)で木がコピーされた"
    )
  }

  /// 共有中の空でない木に失効したIndexで`erase(exactly:)`しても、`nil`を返し木をコピーしないこと（RBT-081）。
  func test_eraseExactly_staleIndexKeepsSharedStorage() {
    var shared: RedBlackTreeDictionary<Int, String> = [1: "a", 2: "b", 3: "c"]
    let i = shared.startIndex
    XCTAssertNotNil(shared.erase(exactly: i))
    let original = shared

    XCTAssertNil(shared.erase(exactly: i))

    XCTAssertEqual(shared.map(\.value), ["b", "c"])
    XCTAssertTrue(
      shared.isTriviallyIdentical(to: original),
      "失効したIndexのerase(exactly:)で木がコピーされた"
    )
  }
}

import RedBlackTreeCollections
import XCTest

final class RedBlackTreeDictionaryMergingTests: RedBlackTreeTestCase {

  /// `merging(_:uniquingKeysWith:)`は重複キーを`combine`でまとめた新しい辞書を返し、入力を変えないこと。
  func testMergingCombinesDuplicateKeys() {
    let a: RedBlackTreeDictionary = [1: "a", 2: "b"]
    let b: RedBlackTreeDictionary = [2: "x", 3: "c"]
    let merged = a.merging(b) { $0 + $1 }
    XCTAssertEqual(merged.map(\.key), [1, 2, 3])
    XCTAssertEqual(merged.map(\.value), ["a", "bx", "c"])
    XCTAssertEqual(a.map(\.value), ["a", "b"])
    XCTAssertEqual(b.map(\.value), ["x", "c"])
  }
}

extension RedBlackTreeDictionaryInsertionTests {
  // RBT-058: combineがthrowしても、countと実際に走査できる要素数は一致する。
  func test_mergeSequence_throwingCombine_keepsCountConsistent() {
    enum Stop: Error { case requested }
    var dictionary: RedBlackTreeDictionary<Int, Int> = [1: 10, 5: 50]

    XCTAssertThrowsError(
      try dictionary.merge([(1, 11), (3, 33)]) { _, _ in throw Stop.requested }
    ) { error in XCTAssertTrue(error is Stop) }

    XCTAssertEqual(
      dictionary.count,
      dictionary.reduce(0) { count, _ in count + 1 }
    )
    XCTAssertEqual(dictionary[1], 10)
    XCTAssertEqual(dictionary[5], 50)
  }

  // RBT-058: Dictionaryを渡すmergeでも同じ。
  func test_mergeDictionary_throwingCombine_keepsCountConsistent() {
    enum Stop: Error { case requested }
    var dictionary: RedBlackTreeDictionary<Int, Int> = [1: 10, 5: 50]
    let other: RedBlackTreeDictionary<Int, Int> = [1: 11, 3: 33]

    XCTAssertThrowsError(
      try dictionary.merge(other) { _, _ in throw Stop.requested }
    ) { error in XCTAssertTrue(error is Stop) }

    XCTAssertEqual(
      dictionary.count,
      dictionary.reduce(0) { count, _ in count + 1 }
    )
    XCTAssertEqual(dictionary[1], 10)
    XCTAssertEqual(dictionary[5], 50)
  }
}

extension RedBlackTreeDictionaryInsertionTests {
  // RBT-058: merge失敗後も、走査に存在しない要素が現れず、等値比較も崩れないこと。
  func test_mergeSequence_throwingCombine_leavesNoPhantomElement() {
    enum Stop: Error { case requested }
    var dictionary: RedBlackTreeDictionary<Int, Int> = [1: 1, 2: 2, 3: 3]
    XCTAssertThrowsError(
      try dictionary.merge([(1, 10), (0, 0)]) { _, _ in throw Stop.requested }
    )
    XCTAssertEqual(dictionary.sorted { $0.key < $1.key }.map(\.key), [1, 2, 3])
    XCTAssertEqual(dictionary, [1: 1, 2: 2, 3: 3])
  }
}

extension RedBlackTreeDictionaryInsertionTests {

  func test_dictionary_storedNilIsDistinctFromMissingKeyOnUpdateAndRemoval() {
    for useHint in [false, true] {
      var dictionary = RedBlackTreeDictionary<Int, Int?>()
      func update(_ value: Int?) -> Int?? {
        if useHint {
          return dictionary.updateValue(value, forKey: 1, hint: dictionary.endIndex)
        }
        return dictionary.updateValue(value, forKey: 1)
      }

      XCTAssertEqual(update(nil), .none)
      XCTAssertEqual(update(7), .some(.none))
      XCTAssertEqual(update(nil), .some(.some(7)))
      XCTAssertEqual(dictionary.removeValue(forKey: 1), .some(.none))
      XCTAssertEqual(dictionary.removeValue(forKey: 1), .none)
    }
  }

  func test_dictionary_updateValuePreservesStoredKeyForEquivalentKey() {
    struct Key: Comparable {
      let order: Int
      let label: String
      static func == (lhs: Self, rhs: Self) -> Bool { lhs.order == rhs.order }
      static func < (lhs: Self, rhs: Self) -> Bool { lhs.order < rhs.order }
    }
    let original: RedBlackTreeDictionary<Key, Int> = [Key(order: 1, label: "old"): 10]
    let key = Key(order: 1, label: "new")

    for useHint in [false, true] {
      var copy = original
      let previous = useHint
        ? copy.updateValue(99, forKey: key, hint: copy.endIndex)
        : copy.updateValue(99, forKey: key)

      XCTAssertEqual(previous, 10)
      XCTAssertEqual(copy.map(\.key.label), ["old"])
      XCTAssertEqual(copy[key], 99)
      XCTAssertEqual(original.map(\.key.label), ["old"])
      XCTAssertEqual(original[key], 10)
    }
  }

  func test_dictionary_duplicateHintInsertionKeepsOriginalKeyAndValue() {
    var dictionary: RedBlackTreeDictionary<LabeledKey, Int> = [
      LabeledKey(order: 1, label: "1a"): 10,
      LabeledKey(order: 2, label: "2a"): 20,
    ]

    let result = dictionary.insert(
      key: LabeledKey(order: 1, label: "1b"),
      value: 99,
      hint: dictionary.endIndex
    )

    XCTAssertFalse(result.inserted)
    XCTAssertEqual(dictionary[result.indexAfterInsert].key.label, "1a")
    XCTAssertEqual(dictionary[result.indexAfterInsert].value, 10)
    XCTAssertEqual(dictionary.map(\.key.label), ["1a", "2a"])
  }

  func test_dictionary_subscriptWritesBackInsertionAndRemovalOnThrow() {
    struct Stop: Error {}
    func assignThenThrow(_ value: inout Int?, _ replacement: Int?) throws {
      value = replacement
      throw Stop()
    }

    let original: RedBlackTreeDictionary = [1: 10, 3: 30]
    var inserted = original
    XCTAssertThrowsError(try assignThenThrow(&inserted[2], 20)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(inserted, [1: 10, 2: 20, 3: 30])

    var removed = original
    XCTAssertThrowsError(try assignThenThrow(&removed[1], nil)) { XCTAssertTrue($0 is Stop) }
    XCTAssertEqual(removed, [3: 30])
    XCTAssertEqual(original, [1: 10, 3: 30])
  }
}

extension RedBlackTreeDictionaryMergingTests {

  /// 満杯の辞書で既存キーの値を結合しても、容量を増やさない。
  func test_dictionary_merge_existingKeyDoesNotGrowCapacity() {
    var dictionary = RedBlackTreeDictionary<Int, Int>(minimumCapacity: 8)
    let capacity = dictionary.capacity
    for i in 0..<capacity { dictionary[i] = i }
    let other: RedBlackTreeDictionary<Int, Int> = [1: 10]

    dictionary.merge(other, uniquingKeysWith: +)

    XCTAssertEqual(dictionary[1], 11)
    XCTAssertEqual(dictionary.capacity, capacity)
  }

  /// 満杯の辞書で最初の結合が失敗しても、容量を増やさない。
  func test_dictionary_merge_throwingCombineDoesNotGrowCapacity() {
    enum Failure: Error { case stop }
    var dictionary = RedBlackTreeDictionary<Int, Int>(minimumCapacity: 8)
    let capacity = dictionary.capacity
    for i in 0..<capacity { dictionary[i] = i }
    let other: RedBlackTreeDictionary<Int, Int> = [1: 10]

    XCTAssertThrowsError(try dictionary.merge(other) { _, _ in throw Failure.stop })
    XCTAssertEqual(dictionary.capacity, capacity)
  }

  func test_dictionary_mergeSequence_existingKeysDoNotGrowCapacity() {
    var dictionary = RedBlackTreeDictionary<Int, Int>(minimumCapacity: 8)
    let capacity = dictionary.capacity
    for i in 0..<capacity { dictionary[i] = i }

    dictionary.merge([(1, 2), (0, 4), (1, 3)]) { $0 * 10 + $1 }

    XCTAssertEqual(dictionary[1], 123)
    XCTAssertEqual(dictionary[0], 4)
    XCTAssertEqual(dictionary.capacity, capacity)
  }

  func test_dictionary_merge_throwingOnFirstPairKeepsSharedStorage() {
    enum Failure: Error { case stop }
    let original: RedBlackTreeDictionary<Int, Int> = [1: 10, 3: 30]
    let other: RedBlackTreeDictionary<Int, Int> = [1: 2, 2: 4]
    var copy = original

    XCTAssertThrowsError(try copy.merge(other) { _, _ in throw Failure.stop })

    XCTAssertTrue(copy.isTriviallyIdentical(to: original))
  }

  func test_dictionary_merge_sharedFirstCollisionCombinesOnceAndContinues() {
    let original: RedBlackTreeDictionary<Int, Int> = [1: 10, 3: 30]
    let other: RedBlackTreeDictionary<Int, Int> = [1: 2, 2: 4, 3: 6]
    var copy = original

    copy.merge(other, uniquingKeysWith: -)

    XCTAssertEqual(copy, [1: 8, 2: 4, 3: 24])
    XCTAssertEqual(original, [1: 10, 3: 30])
  }

  func test_dictionary_merge_stopsAtSecondCollisionAndRemainsUsable() {
    final class Box {}
    struct Stop: Error {}
    let left = [0, 2, 4].map { ($0, Box()) }
    let right = (0...5).map { ($0, Box()) }
    let original = RedBlackTreeDictionary(uniqueKeysWithValues: left)
    let other = RedBlackTreeDictionary(uniqueKeysWithValues: right)

    for useSequence in [false, true] {
      var copy = original
      var calls = 0
      func combine(_ old: Box, _ new: Box) throws -> Box {
        calls += 1
        if calls == 2 { throw Stop() }
        return Box()
      }

      if useSequence {
        XCTAssertThrowsError(try copy.merge(right, uniquingKeysWith: combine)) {
          XCTAssertTrue($0 is Stop)
        }
      } else {
        XCTAssertThrowsError(try copy.merge(other, uniquingKeysWith: combine)) {
          XCTAssertTrue($0 is Stop)
        }
      }

      XCTAssertEqual(calls, 2)
      let keys = copy.map(\.key)
      XCTAssertEqual(copy.count, keys.count)
      let added = Box()
      copy[6] = added
      XCTAssertTrue(copy.removeValue(forKey: 6) === added)
      XCTAssertEqual(copy.map(\.key), keys)
      XCTAssertEqual(copy.count, keys.count)
      XCTAssertTrue(original.elementsEqual(left) { $0.key == $1.0 && $0.value === $1.1 })
      XCTAssertTrue(other.elementsEqual(right) { $0.key == $1.0 && $0.value === $1.1 })
    }
  }

  func test_dictionary_merging_releasesIntermediateValueOnSecondCollision() {
    final class Box {}
    struct Stop: Error {}
    let left = [0, 2, 4].map { ($0, Box()) }
    let right = (0...5).map { ($0, Box()) }
    let original = RedBlackTreeDictionary(uniqueKeysWithValues: left)
    let other = RedBlackTreeDictionary(uniqueKeysWithValues: right)

    for useSequence in [false, true] {
      weak var intermediate: Box?
      var calls = 0
      func combine(_ old: Box, _ new: Box) throws -> Box {
        calls += 1
        if calls == 2 { throw Stop() }
        let value = Box()
        intermediate = value
        return value
      }

      if useSequence {
        XCTAssertThrowsError(try original.merging(right, uniquingKeysWith: combine)) {
          XCTAssertTrue($0 is Stop)
        }
      } else {
        XCTAssertThrowsError(try original.merging(other, uniquingKeysWith: combine)) {
          XCTAssertTrue($0 is Stop)
        }
      }

      XCTAssertEqual(calls, 2)
      XCTAssertNil(intermediate)
      XCTAssertTrue(original.elementsEqual(left) { $0.key == $1.0 && $0.value === $1.1 })
      XCTAssertTrue(other.elementsEqual(right) { $0.key == $1.0 && $0.value === $1.1 })
    }
  }

  func test_dictionary_selfMergeCombinesEachKeyOnce() {
    let original: RedBlackTreeDictionary = [1: 2, 2: 3]

    for useMutatingMerge in [true, false] {
      var calls: [[Int]] = []
      func combine(_ old: Int, _ new: Int) -> Int {
        calls.append([old, new])
        return old + new
      }

      var result = original
      if useMutatingMerge {
        result.merge(result, uniquingKeysWith: combine)
      } else {
        result = original.merging(original, uniquingKeysWith: combine)
      }

      XCTAssertEqual(calls.sorted { $0[0] < $1[0] }, [[2, 2], [3, 3]])
      XCTAssertEqual(result, [1: 4, 2: 6])
      XCTAssertEqual(original, [1: 2, 2: 3])
    }
  }

  func test_dictionary_nilCombineResultBecomesExistingValueForNextCollision() {
    let original: RedBlackTreeDictionary<Int, Int?> = [1: 10]

    for useMutatingMerge in [true, false] {
      let input = SinglePassSequence<(Int, Int?)>([(1, 1), (2, nil), (1, 2)])
      var oldValues: [Int?] = []
      var newValues: [Int?] = []
      func combine(_ old: Int?, _ new: Int?) -> Int? {
        oldValues.append(old)
        newValues.append(new)
        return nil
      }

      var result = original
      if useMutatingMerge {
        result.merge(input, uniquingKeysWith: combine)
      } else {
        result = original.merging(input, uniquingKeysWith: combine)
      }

      XCTAssertEqual(oldValues, [10, nil])
      XCTAssertEqual(newValues, [1, 2])
      XCTAssertEqual(result.map(\.key), [1, 2])
      XCTAssertEqual(result.map(\.value), [nil, nil])
      XCTAssertEqual(original, [1: 10])
    }
  }

  func test_dictionary_singlePassMergeCombinesNilValuesAndRepeatedKeys() {
    func check(
      _ original: RedBlackTreeDictionary<Int, Int?>,
      _ pairs: [(Int, Int?)],
      calls expectedCalls: [[Int?]: Int],
      result expected: RedBlackTreeDictionary<Int, Int?>,
      line: UInt = #line
    ) {
      let keys = original.map(\.key)
      let values = original.map(\.value)
      for useMutatingMerge in [true, false] {
        let input = SinglePassSequence(pairs)
        var calls: [[Int?]: Int] = [:]
        func combine(_ old: Int?, _ new: Int?) -> Int? {
          calls[[old, new], default: 0] += 1
          return (old ?? 10) * 10 + (new ?? 9)
        }

        var result = original
        if useMutatingMerge {
          result.merge(input, uniquingKeysWith: combine)
        } else {
          result = original.merging(input, uniquingKeysWith: combine)
        }

        XCTAssertTrue(input.isExhausted, line: line)
        XCTAssertEqual(calls, expectedCalls, line: line)
        XCTAssertEqual(result, expected, line: line)
        XCTAssertEqual(original.map(\.key), keys, line: line)
        XCTAssertEqual(original.map(\.value), values, line: line)
      }
    }

    check(
      [1: nil, 2: 7], [(1, 2), (2, nil), (1, 3)],
      calls: [[nil, 2]: 1, [7, nil]: 1, [102, 3]: 1],
      result: [1: 1023, 2: 79])
    check(
      [:], [(2, 4), (1, nil), (2, 3), (1, 6)],
      calls: [[4, 3]: 1, [nil, 6]: 1],
      result: [1: 106, 2: 43])
    check(
      [0: 8], [(3, nil), (5, 4), (3, 6), (5, 2)],
      calls: [[nil, 6]: 1, [4, 2]: 1],
      result: [0: 8, 3: 106, 5: 42])
  }

  func test_dictionary_singlePassMergePropagatesErrorWithAccumulatedValueAndIncomingNil() {
    struct Stop: Error, Equatable {
      let call: Int
      let old: Int?
      let new: Int?
    }
    let original: RedBlackTreeDictionary<Int, Int?> = [1: 4]
    for useMutatingMerge in [true, false] {
      let input = SinglePassSequence<(Int, Int?)>([(1, 2), (1, nil), (1, 9), (1, 10)])
      var calls: [[Int?]] = []
      func combine(_ old: Int?, _ new: Int?) throws -> Int? {
        calls.append([old, new])
        if calls.count == 2 { throw Stop(call: calls.count, old: old, new: new) }
        return (old ?? 10) * 10 + (new ?? 9)
      }

      let expected = Stop(call: 2, old: 42, new: nil)
      if useMutatingMerge {
        var copy = original
        XCTAssertThrowsError(try copy.merge(input, uniquingKeysWith: combine)) {
          XCTAssertEqual($0 as? Stop, expected)
        }
        let keys = copy.map(\.key)
        XCTAssertEqual(copy.count, keys.count)
        copy[2] = 20
        XCTAssertEqual(copy.removeValue(forKey: 2), .some(.some(20)))
        XCTAssertEqual(copy.map(\.key), keys)
        XCTAssertEqual(copy.count, keys.count)
      } else {
        XCTAssertThrowsError(try original.merging(input, uniquingKeysWith: combine)) {
          XCTAssertEqual($0 as? Stop, expected)
        }
      }
      XCTAssertEqual(calls, [[4, 2], [42, nil]])
      XCTAssertEqual(original, [1: 4])
    }
  }

  func test_dictionary_mergePreservesSavedPositionsAndRangeAcrossInsertionAndUpdate() {
    let original: RedBlackTreeDictionary<Int, Int?> = [2: 20, 4: 40]
    let two = original.startIndex
    let four = original.index(after: two)
    let range = two ..< four
    let end = original.endIndex
    func combine(_ old: Int?, _ new: Int?) -> Int? { (old ?? 10) * 10 + (new ?? 9) }

    for useSequence in [true, false] {
      var copy = original
      if useSequence {
        let input = SinglePassSequence<(Int, Int?)>([(1, 10), (2, 3), (3, 30)])
        copy.merge(input, uniquingKeysWith: combine)
        XCTAssertTrue(input.isExhausted)
      } else {
        let other: RedBlackTreeDictionary<Int, Int?> = [1: 10, 2: 3, 3: 30]
        copy.merge(other, uniquingKeysWith: combine)
        XCTAssertEqual(other, [1: 10, 2: 3, 3: 30])
      }

      XCTAssertEqual(copy, [1: 10, 2: 203, 3: 30, 4: 40])
      guard copy.isElement(at: two), copy.isElement(at: four) else {
        return XCTFail("Expected both saved positions to remain valid")
      }
      XCTAssertEqual(copy[two].key, 2)
      XCTAssertEqual(copy[two].value, 203)
      XCTAssertEqual(copy[four].key, 4)
      XCTAssertEqual(copy[four].value, 40)
      guard copy.containsSubrange(range) else { return XCTFail("Lost saved range") }
      XCTAssertEqual(copy[range].map(\.key), [2, 3])
      XCTAssertEqual(copy[range].map(\.value), [203, 30])
      XCTAssertTrue(copy.isEnd(end))
      XCTAssertEqual(original, [2: 20, 4: 40])
    }
  }

  func test_dictionary_mergeCombinesCollisionsBeyondUnderestimatedCount() {
    let original: RedBlackTreeDictionary<Int, Int?> = [0: 7]
    for useMutatingMerge in [true, false] {
      let input = SinglePassWithLowerBound<(Int, Int?)>([(1, 2), (0, 3), (1, 4)])
      var calls: [[Int?]: Int] = [:]
      func combine(_ old: Int?, _ new: Int?) -> Int? {
        calls[[old, new], default: 0] += 1
        return (old ?? 10) * 10 + (new ?? 9)
      }

      var result = original
      if useMutatingMerge {
        result.merge(input, uniquingKeysWith: combine)
      } else {
        result = original.merging(input, uniquingKeysWith: combine)
      }
      XCTAssertTrue(input.input.isExhausted)
      XCTAssertEqual(calls, [[7, 3]: 1, [2, 4]: 1])
      XCTAssertEqual(result, [0: 73, 1: 24])
      XCTAssertEqual(original, [0: 7])
    }
  }

  func test_dictionary_mergeWithDictionaryCombinesNilOnEitherSide() {
    let original: RedBlackTreeDictionary<Int, Int?> = [1: nil, 2: 7]
    let other: RedBlackTreeDictionary<Int, Int?> = [1: 2, 2: nil]
    for useMutatingMerge in [true, false] {
      var calls: [[Int?]: Int] = [:]
      func combine(_ old: Int?, _ new: Int?) -> Int? {
        calls[[old, new], default: 0] += 1
        return (old ?? 10) * 10 + (new ?? 9)
      }

      var result = original
      if useMutatingMerge {
        result.merge(other, uniquingKeysWith: combine)
      } else {
        result = original.merging(other, uniquingKeysWith: combine)
      }
      XCTAssertEqual(calls, [[nil, 2]: 1, [7, nil]: 1])
      XCTAssertEqual(result, [1: 102, 2: 79])
      XCTAssertEqual(original, [1: nil, 2: 7])
      XCTAssertEqual(other, [1: 2, 2: nil])
    }
  }
}
