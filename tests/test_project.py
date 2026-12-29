"""Offline regression checks for measured QoR and the counter flow."""
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from tools.review import ROOT, PRESETS, clear, counts, grouped, load, pair, savings, timing


class ProjectTests(unittest.TestCase):
    def test_genus(self):
        data = load("genus")
        self.assertEqual(len(data), 3184)
        self.assertEqual(len({(r["design"], r["experiment_id"]) for r in data}), 3184)
        self.assertEqual(sum(map(timing, data)), 1910)
        self.assertTrue(all(r["genus_status"] == "success" for r in data))
        self.assertEqual(len(grouped(data, "design")), 31)

    def test_catalog(self):
        rtl = {p.stem for p in (ROOT / "rtl").glob("*.v")}
        self.assertEqual(rtl, set(grouped(load("genus"), "design")) | {"demo_mod_counter"})
        self.assertTrue(set(grouped(load("innovus"), "design")) <= rtl)
        for name in rtl:
            self.assertRegex((ROOT / "rtl" / (name + ".v")).read_text(encoding="utf-8"),
                             rf"\bmodule\s+{name}\b")

    def test_groups(self):
        data = load("innovus")
        groups = grouped(data, "experiment_id")
        self.assertEqual(len(groups), 139)
        self.assertEqual(len(grouped(data, "design")), 20)
        for rows in groups.values():
            self.assertCountEqual([r["config_id"] for r in rows], PRESETS)
            for key in ("design", "library", "target_clock_ns", "wns_ns"):
                self.assertEqual(len({r[key] for r in rows}), 1)

    def test_screens(self):
        rows = load("innovus")
        self.assertEqual(counts(rows), (556, 437, 538, 519, 396))
        by_preset = grouped(rows, "config_id")
        self.assertEqual([counts(by_preset[p])[-1] for p in PRESETS], [104, 101, 101, 90])
        rounded = next(r for r in rows if r["run_id"] == "counter32_EXP0033__A_tight")
        self.assertEqual(float(rounded["setup_wns_ns"]), 0)
        self.assertFalse(clear(rounded))

    def test_synthesis_choice(self):
        data = load("counter_genus")
        self.assertEqual(len(data), 6)
        for rows in grouped(data, "design").values():
            ok = [r for r in rows if timing(r) and float(r["wns_ps"]) >= 100]
            chosen = min(ok, key=lambda r: float(r["area_um2"]))
            self.assertEqual(float(chosen["clock_period_ps"]), 1650)

    def test_routes(self):
        routes = grouped(load("counter_route"), "design")
        layers = grouped(load("counter_layers"), "design")
        for design, reduction in (("counter32", 5.23), ("demo_mod_counter", 2.28)):
            self.assertAlmostEqual(savings(*pair(routes[design])), reduction, places=2)
            for row, layer in zip(pair(routes[design]), pair(layers[design])):
                self.assertTrue(clear(row))
                slack = float(row["required_ns"]) - float(row["arrival_ns"])
                self.assertAlmostEqual(slack, float(row["setup_wns_ns"]), delta=.0011)
                wire = sum(float(layer[f"M{m}_um"]) for m in range(1, 12))
                self.assertAlmostEqual(wire, float(row["wirelength_um"]), delta=.056)

    def test_extraction(self):
        pairs = load("extraction")
        self.assertEqual(len(pairs), 2)
        for row in pairs:
            self.assertEqual(row["engine_confirmed"], "True")
            self.assertEqual(row["tquantus_extracted_net_count"], row["quantus_extracted_net_count"])
            for metric in ("setup_wns_ns", "hold_wns_ns"):
                self.assertAlmostEqual(float(row["quantus_" + metric]) - float(row["tquantus_" + metric]),
                                       float(row["delta_" + metric]))

    def test_lef_area(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "tech.lef").write_text("DATABASE MICRONS 2000 ;\n")
            (root / "macro.lef").write_text("MACRO INV\n SIZE 1.5 BY 2 ;\nEND INV\n")
            cmd = [sys.executable, ROOT / "flow/genus/extract_area.py", "cell.v", "tech.lef", "macro.lef"]
            net = root / "cell.v"
            net.write_text("module top(a,b);\n INV a1 (.A(a),.Y(b));\nendmodule\n")
            out = subprocess.check_output(cmd, cwd=temp, text=True)
            self.assertRegex(out, r"TOTAL CELL AREA\s+:\s+3\.0000 um")
            net.write_text(net.read_text().replace("INV", "UNKNOWN"))
            self.assertNotEqual(subprocess.run(cmd, cwd=temp, capture_output=True).returncode, 0)

    def test_lab_preview(self):
        for args in (["synth", "counter32"], ["route", "demo_mod_counter", "--preset", "A_shape"]):
            subprocess.run([sys.executable, ROOT / "flow/run.py", *args, "--dry-run"],
                           check=True, capture_output=True)

    def test_local_links(self):
        for page in ROOT.rglob("*.md"):
            for dest in re.findall(r"\]\(([^)]+)\)", page.read_text(encoding="utf-8")):
                if "://" not in dest:
                    self.assertTrue((page.parent / dest.split("#")[0]).exists(), dest)


if __name__ == "__main__":
    unittest.main()
