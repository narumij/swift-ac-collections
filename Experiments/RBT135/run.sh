#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
out=../../.build/rbt135
mkdir -p "$out"
swiftc --version
files=(NodeHolder.swift main.swift)
flags=(-swift-version 6 -module-name RBT135)
opt=(-O -whole-module-optimization)
swiftc "${flags[@]}" -Onone "${files[@]}" -o "$out/check"
"$out/check"
for test in INVALID_USE INVALID_DISCARD; do
  if swiftc "${flags[@]}" -O -D "$test" -parse-as-library -emit-sil NodeHolder.swift \
      > /dev/null 2> "$out/$test.log"; then
    echo "Expected a compile error for $test" >&2
    exit 1
  fi
done
grep -m1 'error: .*consumed more than once' "$out/INVALID_USE.log"
grep -m1 'error: .*trivially-destroyed' "$out/INVALID_DISCARD.log"
swiftc "${flags[@]}" "${opt[@]}" "${files[@]}" -o "$out/bench"
"$out/bench"
swiftc "${flags[@]}" "${opt[@]}" -emit-assembly "${files[@]}" -o "$out/all.s"
xcrun swift-demangle < "$out/all.s" > "$out/demangled.s"
swiftc "${flags[@]}" "${opt[@]}" -emit-sil "${files[@]}" -o "$out/all.sil"
"$out/bench" "${1:-2000000}" "${2:-24}" > "$out/results.csv"
python3 - "$out/results.csv" <<'PY'
import csv, statistics, sys
with open(sys.argv[1]) as f:
    rows = list(csv.DictReader(f))
data = {}
for row in rows:
    key = row["mode"], row["operation"]
    data.setdefault(key, {})[int(row["round"])] = int(row["nanoseconds"]) / int(row["count"])
print("mode operation ns/op(median) paired-delta(median) delta-Q1 delta-Q3")
for mode, op in sorted(data):
    values = data[mode, op]
    reference = data[mode, "directAcrossCall" if op.endswith("AcrossCall") else "direct"]
    deltas = [v - reference[i] for i, v in values.items()]
    q1, med, q3 = statistics.quantiles(deltas, method="inclusive")
    print(f"{mode:9} {op:17} {statistics.median(values.values()):7.3f} {med:+7.3f} {q1:+7.3f} {q3:+7.3f}")
PY
