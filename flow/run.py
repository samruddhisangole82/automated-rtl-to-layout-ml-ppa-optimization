"""Run one synthesis point or route an existing counter netlist in a Cadence lab."""
import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

if __package__:
    from .collect_results import collect
else:
    from collect_results import collect

FLOW = Path(__file__).resolve().parent
ROOT = FLOW.parent


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", choices=["synth", "route"])
    parser.add_argument("design", choices=["counter32", "demo_mod_counter"])
    parser.add_argument("--period", choices=["1.20", "1.25", "1.45", "1.65"], default="1.65")
    parser.add_argument("--preset", choices=["A_baseline", "A_shape", "A_tight", "A_relaxed"])
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    route = args.stage == "route"
    if route != bool(args.preset):
        parser.error("Use --preset only for route, where it is required.")
    base = ROOT / "build" / args.design / args.period
    synth = base / "synth"
    work = base / args.preset if route else synth
    env = dict(os.environ, DESIGN=args.design, PROJECT_ROOT=str(ROOT),
               PRESET=args.preset or "", NETLIST=str(synth / "mapped.v"))
    inputs = ["LIBERTY", "TECH_LEF", "MACRO_LEF"]
    if route:
        inputs.append("QRC_TECH")
        commands = [["innovus", "-no_gui", "-files", FLOW / "innovus/route.tcl",
                     "-log", "run.log"]]
        outputs = ["status.txt", "route.rpt", "timing.rpt", "drc.rpt", "power.rpt"]
    else:
        expected = 90 if args.design == "counter32" else 96
        commands = [
            ["xrun", "-64bit", "-sv", "-top", "activity_tb", "+define+DUT=" + args.design,
             "+define+PERIOD_NS=" + args.period, f"+define+EXPECTED={expected}",
             ROOT / "rtl" / (args.design + ".v"), FLOW / "genus/activity_tb.sv"],
            ["genus", "-no_gui", "-files", FLOW / "genus/synth.tcl"],
            [sys.executable, FLOW / "genus/extract_area.py", "mapped.v",
             env.get("TECH_LEF", "$TECH_LEF"), env.get("MACRO_LEF", "$MACRO_LEF")],
        ]
        outputs = ["mapped.v", "qor_final.rpt", "power_final.rpt", "activity.vcd", "lef_area.rpt", "timing_final.rpt"]

    print(work)
    if args.dry_run:
        for cmd in commands:
            print(" ".join(map(str, cmd)))
        return

    for key in inputs:
        if not env.get(key) or not Path(env[key]).is_absolute() or not Path(env[key]).is_file():
            parser.error(f"Set {key} to an absolute file path.")
    for command in commands:
        if not shutil.which(command[0]):
            parser.error(f"Missing executable {command[0]}")
    if route and not all((synth / f).is_file() for f in ["mapped.v", "constraints.sdc", "complete"]):
        parser.error("Run synthesis for this design and period first.")
    if work.exists():
        parser.error(f"Refusing to reuse {work}. Archive the previous directory first.")
    work.mkdir(parents=True)
    if route:
        shutil.copyfile(FLOW / "innovus/params.tcl", work / "params.tcl")
    else:
        sdc = (FLOW / "constraints/counter.sdc").read_text()
        (work / "constraints.sdc").write_text(sdc.replace("$period_ns", args.period))
    for cmd in commands:
        if cmd[0] == sys.executable:
            with (work / "lef_area.rpt").open("w") as report:
                subprocess.run(cmd, cwd=work, env=env, stdout=report, check=True)
        else:
            subprocess.run(cmd, cwd=work, env=env, check=True)
    for name in outputs:
        if not (work / name).is_file() or not (work / name).stat().st_size:
            raise SystemExit(f"Missing or empty output {name}")
    if route:
        if (work / "status.txt").read_text().strip() != "PASS":
            raise SystemExit("Inspect status.txt and run.log")
        for folder in ["rpt_setup", "rpt_hold"]:
            if not any((work / folder).glob("*")):
                raise SystemExit(f"Missing timing reports in {folder}")
        flags = (work / "applied.txt").read_text()
        if "NOT_APPLIED" in flags or "FAILED" in flags:
            raise SystemExit("Review applied.txt for unsupported settings or failed optimization")
    metrics = collect(work, args.stage)
    if not route and (metrics["design"] != args.design or
                      metrics["clock_period_ps"] != round(float(args.period) * 1000)):
        raise SystemExit("Unexpected Genus top or period. Check the SDC and report units.")
    metadata = dict(design=args.design, period_ns=float(args.period), preset=args.preset,
                    stage=args.stage, metrics=metrics)
    for file in ("mapped.v", "constraints.sdc"):
        metadata[file + "_sha256"] = hashlib.sha256((synth / file).read_bytes()).hexdigest()
    (work / "metrics.json").write_text(json.dumps(metadata, indent=2) + "\n")
    (work / "complete").touch()
    print(json.dumps(metrics, indent=2))
    print("Reports ready for engineering review.")


if __name__ == "__main__":
    main()
