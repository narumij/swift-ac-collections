#!/bin/sh
set -eu
cd "$(dirname "$0")"
prefix=${ABSEIL_PREFIX:-$(brew --prefix abseil)}
output=${1:-Results/1M/BTreeSet/$(date +%Y%m%d-%H%M%S)}
mkdir -p "$output"

swift build -c release --product benchmark \
  -Xcxx -DBENCHMARK_ABSL_BTREE -Xswiftc -DBENCHMARK_ABSL_BTREE \
  -Xcxx "-I$prefix/include" -Xlinker "-L$prefix/lib" \
  -Xlinker -labsl_raw_logging_internal -Xlinker -labsl_base -Xlinker -labsl_throw_delegate
binary="$(swift build -c release --show-bin-path)/benchmark"
"$binary" library run --library Libraries/BTreeSet.json "$output/results.json" \
  --max-size 1M --cycles 1 --mode replace-all
"$binary" library render --library Libraries/BTreeSet.json "$output/results.json" \
  --max-time 10us --min-time 1ns --percentile 90 --output "$output"
