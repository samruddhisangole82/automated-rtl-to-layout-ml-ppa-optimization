"""Elaborate every block and execute the self-checking SystemVerilog benches."""
import argparse
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def cases():
    yield "counters", ["counter32", "demo_mod_counter"], {}
    yield "datapath", ["adder", "alu"], {}
    for n, w in ((4, 2), (8, 3)):
        yield "arbitration", ["arbiter", "priority_encoder"], {"N": n, "W": w}
    for depth in (5, 16):
        yield "fifo", ["fifo"], {"DEPTH": depth}
    for block in ("booth_multiplier", "wallace_multiplier", "hamming_encoder"):
        key = "DATA_WIDTH" if block == "hamming_encoder" else "WIDTH"
        for width in ([4, 8, 16, 32] if key == "DATA_WIDTH" else [8, 16, 32]):
            yield block + "_param", [block], {key: width}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--waves", action="store_true", help="save counters.vcd and fifo.vcd under build/")
    args = parser.parse_args()
    if not all(shutil.which(tool) for tool in ("iverilog", "vvp")):
        raise SystemExit("Add iverilog and vvp to PATH.")
    rtl = ROOT / "rtl"
    files = sorted(rtl.glob("*.v"))
    subprocess.run(["iverilog", "-g2012", "-tnull", *files], check=True)
    print(f"Elaborated {len(files)} RTL files", flush=True)
    with tempfile.TemporaryDirectory() as work:
        for name, blocks, params in cases():
            top = "tb_" + name
            cmd = ["iverilog", "-g2012", "-s", top, "-o", "sim.vvp"]
            cmd += [f"-P{top}.{key}={value}" for key, value in params.items()]
            cmd += [rtl / (block + ".v") for block in blocks]
            cmd.append(ROOT / "verification" / (top + ".sv"))
            subprocess.run(cmd, cwd=work, check=True, timeout=60)
            capture = name == "counters" or (name == "fifo" and params["DEPTH"] == 5)
            waves = ["+waves"] if args.waves and capture else []
            run = subprocess.run(["vvp", "sim.vvp", *waves], cwd=work,
                                 capture_output=True, text=True, timeout=60)
            if run.returncode:
                raise SystemExit(f"{top} {params}\n{run.stdout}{run.stderr}")
            print("\n".join(line for line in run.stdout.splitlines() if line.startswith("PASS ")))
            if "PASS " not in run.stdout:
                raise SystemExit(f"No PASS marker from {top}")
            if waves:
                (ROOT / "build").mkdir(exist_ok=True)
                shutil.copyfile(Path(work) / f"{name}.vcd", ROOT / "build" / f"{name}.vcd")


if __name__ == "__main__":
    main()
