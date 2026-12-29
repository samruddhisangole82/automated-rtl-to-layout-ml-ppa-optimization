"""Replay demo choices from saved forecasts, then check the measured outcomes."""
from math import isfinite

if __package__:
    from .review import clear, grouped, load, savings, timing
else:
    from review import clear, grouped, load, savings, timing


def choose(rows, objective, thresholds):
    eligible = []
    for row in rows:
        cost = float(row[objective])
        if cost <= 0 or not isfinite(cost):
            continue
        if all(isfinite(float(row[k])) and float(row[k]) >= bound
               for k, bound in thresholds.items()):
            eligible.append(row)
    return min(eligible, key=lambda r: float(r[objective]), default=None)


def replay():
    genus = grouped(load("genus_forecasts"), "design")
    routes = grouped(load("innovus_forecasts"), "design")
    manifest = {(r["design"], r["setting"]): r for r in load("counter_manifest")}
    references = {r["design"]: r for r in load("counter_reference")}
    for design, candidates in genus.items():
        ref = references[design]["experiment_id"]
        if (ref != manifest[design, "g_reference"]["experiment_id"]
                or any(r["reference_id"] != ref for r in candidates)):
            raise ValueError(f"{design} reference mismatch")
        selected = choose(candidates, "predicted_area_um2", {"predicted_wns_ns": 0.100})
        route = choose(routes[design], "predicted_wirelength_um",
                       {"predicted_setup_ns": 0, "baseline_hold_ns": 0})
        if selected is None or route is None:
            raise ValueError(f"{design} has no feasible forecast")

        synthesis_id = manifest[design, selected["setting"]]["experiment_id"]
        if any(r["synthesis_id"] != synthesis_id for r in routes[design]):
            raise ValueError(f"{design} route forecasts belong to a different netlist")

        # Candidate measurements enter only after the two selections.
        points = [r for r in load("counter_genus") if r["design"] == design]
        best = choose([r for r in points if timing(r)], "area_um2", {"wns_ps": 100})
        if not best or best["setting"] != selected["setting"]:
            raise ValueError(f"{design} missed the measured minimum under the margin")
        actual = {r["config_id"]: r for r in load("counter_route") if r["design"] == design}
        baseline, chosen = actual["A_baseline"], actual[route["config_id"]]
        if any(r["synthesis_id"] != synthesis_id or
               float(r["target_clock_ns"]) != float(selected["period_ns"])
               for r in (baseline, chosen)):
            raise ValueError("Selected synthesis and implementation periods differ")
        estimate = float(route["predicted_wirelength_um"])
        measured = float(chosen["wirelength_um"])
        alternatives = {r["config_id"] for r in routes[design]}
        yield dict(design=design, period=selected["period_ns"], preset=route["config_id"],
                   error=100 * abs(estimate - measured) / measured, forecast=estimate,
                   wire=measured, reduction=savings(baseline, chosen),
                   passes=clear(baseline) and clear(chosen), executed=len(actual),
                   exhaustive=len(alternatives | {"A_baseline"}))


if __name__ == "__main__":
    for r in replay():
        print(f"{r['design']}   {r['period']} ns   {r['preset']}")
        print(f"  Forecast {r['forecast']:.3f} um   measured {r['wire']:.3f} um"
              f"   absolute percentage error {r['error']:.2f}%")
        print(f"  {r['reduction']:.2f}% less wire   timing and route DRC clear = {r['passes']}")
        print(f"  Innovus runs {r['executed']} of {r['exhaustive']}"
              f"   {100 * (1 - r['executed'] / r['exhaustive']):.0f}% fewer than a full sweep")
