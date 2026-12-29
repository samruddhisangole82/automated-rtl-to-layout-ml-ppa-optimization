"""Recompute the timing screens, route comparisons and extraction deltas."""
import csv
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PRESETS = ("A_baseline", "A_shape", "A_tight", "A_relaxed")


def load(name):
    with (ROOT / "results" / (name + ".csv")).open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def timing(row, prefix=""):
    return (float(row[prefix + "wns_ns"]) >= 0
            and float(row[prefix + "tns_ns"]) == 0
            and float(row[prefix + "violating_paths"]) == 0)


def clear(row):
    return (timing(row, "setup_") and timing(row, "hold_")
            and int(row["drc_violations"]) == 0)


def counts(rows):
    return (len(rows), sum(timing(r, "setup_") for r in rows),
            sum(timing(r, "hold_") for r in rows),
            sum(int(r["drc_violations"]) == 0 for r in rows),
            sum(map(clear, rows)))


def grouped(rows, key):
    groups = defaultdict(list)
    for row in rows:
        groups[row[key]].append(row)
    return groups


def pair(rows):
    by_id = {r["config_id"]: r for r in rows}
    return by_id["A_baseline"], by_id["A_shape"]


def savings(before, after):
    return 100 * (1 - float(after["wirelength_um"]) / float(before["wirelength_um"]))


def main():
    genus = load("genus")
    print(f"Genus   {len(genus)} runs   {len(grouped(genus, 'design'))} designs"
          f"   {sum(map(timing, genus))} meet timing")
    routes = load("innovus")
    print(f"Innovus   {len(grouped(routes, 'experiment_id'))} experiments"
          f"   {len(grouped(routes, 'design'))} designs")
    print(f"{'Preset':14}  Runs Setup  Hold DRC=0   All")
    groups = grouped(routes, "config_id")
    for name in (*PRESETS, "Total"):
        print(f"{name:14}" + "".join(f"{n:6d}" for n in counts(
            routes if name == "Total" else groups[name])))
    print("\nCounter study   100 ps synthesis margin")
    for design, points in grouped(load("counter_genus"), "design").items():
        eligible = [r for r in points if timing(r) and float(r["wns_ps"]) >= 100]
        chosen = min(eligible, key=lambda r: float(r["area_um2"]))
        before, after = pair(grouped(load("counter_route"), "design")[design])
        print(f"{design:18} {chosen['clock_period_ps']} ps   "
              f"{savings(before, after):.2f}% less wire   "
              f"both clear = {clear(before) and clear(after)}")
    print("\nExtraction   setup WNS in ps")
    for row in load("extraction"):
        before, after = [1000 * float(row[x + "_setup_wns_ns"])
                         for x in ("tquantus", "quantus")]
        print(f"{row['run_id']:28} {before:+.0f} -> {after:+.0f}   delta {after-before:+.0f}")


if __name__ == "__main__":
    main()
