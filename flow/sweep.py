"""Preview a counter sweep. Licensed execution requires an explicit --execute."""
import argparse
import subprocess
import sys
from pathlib import Path

RUN = Path(__file__).with_name("run.py")


def points(design, exhaustive=False):
    for period in ("1.20", "1.25", "1.45", "1.65"):
        yield ["synth", design, "--period", period]
    presets = ["A_baseline", "A_shape"]
    if exhaustive:
        presets.extend(["A_tight", "A_relaxed"])
    for preset in presets:
        yield ["route", design, "--period", "1.65", "--preset", preset]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("design", choices=["counter32", "demo_mod_counter"])
    parser.add_argument("--all-presets", action="store_true", help="also route Tight and Relaxed")
    parser.add_argument("--execute", action="store_true", help="launch licensed tools")
    args = parser.parse_args()
    for point in points(args.design, args.all_presets):
        cmd = [sys.executable, str(RUN), *point]
        if not args.execute:
            cmd.append("--dry-run")
        subprocess.run(cmd, check=True)


if __name__ == "__main__":
    main()
