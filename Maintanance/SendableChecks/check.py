#!/usr/bin/env python3
"""Check that mapped values require Sendable keys as well as values."""

import argparse
from pathlib import Path
import subprocess


SOURCE = """import RedBlackTreeCollections
final class Key: Comparable {
  var value = 0
  static func == (lhs: Key, rhs: Key) -> Bool { lhs.value == rhs.value }
  static func < (lhs: Key, rhs: Key) -> Bool { lhs.value < rhs.value }
}
func requiresSendable<T: Sendable>(_ value: T) {}
func check() {
  let map = CONTAINER<Key, Int>()
  requiresSendable(map.values)
}
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--modules", required=True, type=Path,
                        help="Modules directory of the built package")
    parser.add_argument("--swiftc", default="swiftc")
    args = parser.parse_args()
    command = [args.swiftc, "-typecheck", "-swift-version", "6",
               "-strict-concurrency=complete", "-I", str(args.modules), "-"]

    for container in ("RedBlackTreeDictionary", "RedBlackTreeMultiMap"):
        source = SOURCE.replace("CONTAINER", container)
        cases = (
            ("without Sendable requirement", source.replace("T: Sendable", "T"), True),
            ("Sendable key", source.replace("final class Key: Comparable",
                                           "struct Key: Comparable, Sendable"), True),
            ("non-Sendable key", source, False),
        )
        for name, code, should_pass in cases:
            result = subprocess.run(command, input=code, text=True,
                                    capture_output=True, timeout=60)
            if should_pass:
                valid = result.returncode == 0
            else:
                # A missing module or an unrelated compiler error is not a pass.
                errors = [line for line in result.stderr.splitlines()
                          if ": error:" in line]
                valid = result.returncode == 1 and bool(errors) and all(
                    "Key" in line and "does not conform to the 'Sendable' protocol" in line
                    for line in errors)
            if not valid:
                raise SystemExit(f"FAIL: {container}: {name}\n{result.stderr}")
            print(f"PASS: {container}: {name}")


if __name__ == "__main__":
    main()
