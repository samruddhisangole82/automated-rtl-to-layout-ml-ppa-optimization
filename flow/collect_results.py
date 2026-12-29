"""Read flat counter QoR and single-view Innovus summaries, with explicit units."""
import argparse
import gzip
import json
import re
from pathlib import Path

NUMBER = r"[+-]?(?:\d+(?:\.\d*)?|\.\d+)"


def one(text, pattern):
    matches = list(re.finditer(pattern, text, re.M | re.I))
    if len(matches) != 1:
        raise ValueError(f"Expected one match for {pattern}, found {len(matches)}")
    return matches[0].groups()


def synth(qor, area):
    design, = one(qor, r"^\s*Module:\s*(\w+)\s*$")
    period, = one(qor, rf"^\s*clk\s+({NUMBER})\s*$")
    wns, tns, paths = one(qor, rf"^\s*clk\s+({NUMBER})\s+({NUMBER})\s+(\d+)\s*$")
    cells, = one(qor, r"^\s*Leaf Instance Count\s+(\d+)\s*$")
    mapped, = one(area, r"^\s*LEF-mapped instances\s*:\s*(\d+)\s*$")
    missing, = one(area, r"^\s*Unmapped instances\s*:\s*(\d+)\s*$")
    total, = one(area, rf"^\s*TOTAL CELL AREA\s*:\s*({NUMBER})\s+um\^2\s*$")
    if int(missing) or int(mapped) != int(cells) or int(cells) <= 0 or float(total) <= 0:
        raise ValueError("Check flat netlist and LEF coverage against Genus")
    return dict(design=design, clock_period_ps=float(period), wns_ps=float(wns),
                tns_ps=float(tns), violating_paths=int(paths), total_instances=int(cells),
                area_um2=float(total), timing_clear=float(wns) >= 0 and float(tns) == 0
                and int(paths) == 0)


def timing(text, mode):
    # Only accept the aggregate column in the lab's single-view timeDesign table.
    one(text, rf"^\s*\|\s*{mode} mode\s*\|\s*all\s*\|")
    def field(name, pattern=NUMBER):
        value, = one(text, rf"^\s*\|\s*{name}:\s*\|\s*({pattern})\s*\|")
        return value

    wns = float(field(r"WNS \(ns\)"))
    tns = float(field(r"TNS \(ns\)"))
    count = int(field("Violating Paths", r"\d+"))
    if int(field("All Paths", r"\d+")) == 0:
        raise ValueError(f"No {mode} paths analyzed")
    return {f"{mode}_wns_ns": wns, f"{mode}_tns_ns": tns, f"{mode}_violating_paths": count,
            f"{mode}_clear": wns >= 0 and tns == 0 and count == 0}


def route(setup, hold, drc, wire):
    summary = timing(setup, "setup") | timing(hold, "hold")
    length, = one(wire, rf"^\s*\|\s*Total\s*\|\s*({NUMBER})\s+um\s*\|\s*$")
    if float(length) <= 0:
        raise ValueError("No positive routed wirelength")
    # Unknown DRC formats require manual review. Never infer zero from an empty file.
    if re.search(r"^\s*No DRC violations were found\s*$", drc, re.M):
        violations = 0
    else:
        count, = one(drc, r"^\s*Total (?:number of )?(?:DRC )?violations\s*[:=]\s*(\d+)\s*$")
        violations = int(count)
    return dict(summary, wirelength_um=float(length), drc_violations=violations,
                checks_clear=summary["setup_clear"] and summary["hold_clear"] and violations == 0)


def read_summary(folder):
    reports = [p for p in folder.glob("*.summary*") if p.name.endswith((".summary", ".summary.gz"))]
    if len(reports) != 1:
        raise ValueError(f"Expected one timing summary under {folder}")
    path = reports[0]
    with (gzip.open if path.suffix == ".gz" else open)(path, "rt", errors="replace") as f:
        return f.read()


def collect(folder, stage):
    def read(name):
        return (folder / name).read_text(errors="replace")

    if stage == "synth":
        return synth(read("qor_final.rpt"), read("lef_area.rpt"))
    return route(read_summary(folder / "rpt_setup"), read_summary(folder / "rpt_hold"),
                 read("drc.rpt"), read("route.rpt"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", choices=["synth", "route"])
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    print(json.dumps(collect(args.directory, args.stage), indent=2))
