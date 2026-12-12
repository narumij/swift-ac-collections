# values の条件付き Sendable 検査

Dictionary と MultiMap の `values` は、値だけでなくキーも `Sendable` である必要がある。
非Sendableな可変クラスをキー、`Int`を値にした呼出しが、キーの不適合でコンパイルに失敗することを確認する。
制約を要求しない対照と、Sendableなキーを使った対照は成功する必要がある。

通常の成功前提のテストには含めず、ビルドした公開モジュールに対して実行する。

```sh
swift build
sendable_bin="$(swift build --show-bin-path)" || exit 1
sendable_modules="$sendable_bin"
if [ -e "$sendable_bin/Modules/RedBlackTreeCollections.swiftmodule" ]; then
  sendable_modules="$sendable_bin/Modules"
fi
python3 Maintanance/SendableChecks/check.py --modules "$sendable_modules"
```

ビルド時と同じ処理系・ビルド方式を使う。`--build-system native`を指定する場合は、上の両方の`swift build`に指定する。必要なら `--swiftc /path/to/swiftc` で指定できる。
実行時の並行安全性を検査するものではない。
