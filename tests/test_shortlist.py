import unittest

from tools.review import PRESETS, grouped, load
from tools.shortlist import choose, replay


class ShortlistTests(unittest.TestCase):
    def test_benchmark_snapshot(self):
        data = load("innovus_benchmark")
        groups = grouped(data, "experiment_id")
        self.assertEqual((len(data), len(groups), len(grouped(data, "design"))), (532, 133, 20))
        for group in groups.values():
            self.assertCountEqual([r["config_id"] for r in group], PRESETS)

    def test_reference_methods(self):
        scores = {(r["target"], r["method"]): round(float(r["mean_lodo_r2"]), 3)
                  for r in load("selected_scores")}
        self.assertEqual(scores["power_total_raw", "anchor_model"], 0.970)
        self.assertEqual(scores["power_total_raw", "anchor_model_plus_genus"], 0.972)
        self.assertEqual(scores["wns_ns", "reference_input"], 0.858)
        self.assertEqual(scores["wirelength_um", "anchor_model_plus_genus"], 0.975)
        self.assertEqual(scores["setup_wns_ns", "anchor_model"], 0.994)
        self.assertEqual(scores["placement_density_pct", "anchor_model"], 0.941)

    def test_reject_unsafe_or_invalid_candidates(self):
        rows = [dict(area=1, slack=.099), dict(area=0, slack=.100),
                dict(area=2, slack=float("nan"))]
        self.assertIsNone(choose(rows, "area", {"slack": .100}))
        rows.append(dict(area=3, slack=.100))
        self.assertEqual(choose(rows, "area", {"slack": .100})["area"], 3)

    def test_counter_predictions(self):
        cases = {row["design"]: row for row in replay()}
        for name, reduction in [("counter32", 5.23), ("demo_mod_counter", 2.28)]:
            r = cases[name]
            self.assertEqual((r["period"], r["preset"]), ("1.65", "A_shape"))
            self.assertTrue(r["passes"])
            self.assertEqual((r["executed"], r["exhaustive"]), (2, 4))
            self.assertAlmostEqual(r["reduction"], reduction, places=2)
        self.assertAlmostEqual(cases["demo_mod_counter"]["error"], .09, places=2)
