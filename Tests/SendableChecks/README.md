# values の条件付き Sendable 検査

Dictionary と MultiMap の `values` は、値だけでなくキーも `Sendable` である必要がある。
非Sendableな可変クラスをキー、`Int`を値にした呼出しが、キーの不適合でコンパイルに失敗することを確認する。
制約を要求しない対照と、Sendableなキーを使った対照は成功する必要がある。

通常の成功前提のテストには含めず、ビルドした公開モジュールに対して実行する。

```sh
swift build
python3 Tests/SendableChecks/check.py --modules "$(swift build --show-bin-path)/Modules"
```

ビルド時と同じ処理系を使う。必要なら `--swiftc /path/to/swiftc` で指定できる。
実行時の並行安全性を検査するものではない。
