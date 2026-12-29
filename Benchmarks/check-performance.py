import csv
import math
import sys

failed = False
with open(sys.argv[1], newline="", encoding="utf-8") as source:
    rows = csv.DictReader(source, strict=True)
    if not {"task", "overall_speedup"}.issubset(rows.fieldnames or []):
        sys.exit("Missing task or overall_speedup in benchmark CSV")
    for row in rows:
        speedup = float(row["overall_speedup"])
        if not math.isfinite(speedup) or speedup <= 0:
            sys.exit(f"Invalid overall_speedup for {row['task']}")
        if speedup <= 1 / 1.30:
            print(f"Performance regression >= 30%: {1 / speedup:.3f}× slower  {row['task']}")
            failed = True

sys.exit(failed)
