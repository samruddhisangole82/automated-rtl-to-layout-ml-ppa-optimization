"""Exercise the lab report reader without Cadence or PDK data."""
import gzip
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from flow.collect_results import collect, route, synth, timing
from flow.sweep import points
from tools.review import ROOT, load
from tools.shortlist import replay


def sample(name):
    return (ROOT / "results/sample_reports" / (name + ".txt")).read_text()


class ReportTests(unittest.TestCase):
    def test_reference(self):
        row = synth(sample("qor_final"), sample("lef_area"))
        self.assertEqual(row["design"], "counter32")
        ref = next(r for r in load("counter_reference") if r["design"] == row["design"])
        for key in ("clock_period_ps", "wns_ps", "area_um2", "total_instances"):
            self.assertEqual(row[key], float(ref[key]))
        with self.assertRaises(ValueError):
            synth(sample("qor_final"), sample("lef_area").replace("230", "229"))

    def test_shape_route(self):
        with tempfile.TemporaryDirectory() as temp:
            folder = Path(temp)
            for mode in ("setup", "hold"):
                reports = folder / ("rpt_" + mode)
                reports.mkdir()
                with gzip.open(reports / "timing.summary.gz", "wt") as out:
                    out.write(sample(mode))
            for report in ("route", "drc"):
                (folder / (report + ".rpt")).write_text(sample(report))
            result = collect(folder, "route")
        self.assertTrue(result["checks_clear"])
        self.assertEqual(result["wirelength_um"], 2688.125)
        self.assertEqual(result["hold_wns_ns"], .041)
        self.assertEqual(result["setup_wns_ns"], .017)

    def test_missing_or_ambiguous_summary(self):
        for text in ("", sample("setup") * 2, sample("hold"), sample("setup").replace("95", "0")):
            with self.subTest(text=text), self.assertRaises(ValueError):
                timing(text, "setup")
        with self.assertRaises(ValueError):
            route(sample("setup"), sample("hold"), "", sample("route"))

    def test_nonzero_drc_or_rounded_slack(self):
        result = route(sample("setup"), sample("hold"), "Total violations: 1", sample("route"))
        self.assertFalse(result["checks_clear"])
        text = sample("setup").replace("0.017", "0.000").replace("Paths:|    0", "Paths:|    1")
        self.assertFalse(timing(text, "setup")["setup_clear"])

    def test_campaign_identity(self):
        manifest = load("counter_manifest")
        self.assertEqual(len({r["experiment_id"] for r in manifest}), 8)
        self.assertEqual(len(load("counter_reference")), 2)
        for design in ("counter32", "demo_mod_counter"):
            rows = [r for r in manifest if r["design"] == design]
            self.assertEqual(sorted(float(r["period_ps"]) for r in rows), [1200, 1250, 1450, 1650])
            self.assertEqual(len(list(points(design))), 6)
            self.assertEqual(len(list(points(design, True))), 8)

    def test_reject_wrong_netlist(self):
        def switched(name):
            rows = load(name)
            if name == "innovus_forecasts":
                rows[0]["synthesis_id"] = "unrelated"
            return rows
        with patch("tools.shortlist.load", switched), self.assertRaisesRegex(ValueError, "netlist"):
            list(replay())
