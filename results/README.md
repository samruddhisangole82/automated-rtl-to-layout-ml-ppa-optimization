# Measurement guide

Run `python tools/shortlist.py` to replay the two design choices from saved forecasts. Run `python tools/review.py` to recalculate the timing screens from measured reports.

| File | Rows | Scope |
| --- | ---: | --- |
| [genus.csv](genus.csv) | 3,184 | Selected fields from `genus_reconciled_training.csv` with one row per design and experiment ID |
| [innovus_benchmark.csv](innovus_benchmark.csv) | 532 | Original four-preset benchmark used for the ML evaluation |
| [selected_scores.csv](selected_scores.csv) | 6 | Selected model scores, including both post-route power methods |
| [genus_forecasts.csv](genus_forecasts.csv) | 6 | Reference-assisted synthesis slack and area forecasts |
| [innovus_forecasts.csv](innovus_forecasts.csv) | 6 | Three alternatives per counter, using baseline hold slack |
| [innovus.csv](innovus.csv) | 556 | Complete four-preset groups from the FIFO-repaired `innovus_train_complete_groups.csv` |
| [elaboration.csv](elaboration.csv) | 18 | Five Yosys parameter sweeps, including cell and logic-depth estimates |
| [counter_reference.csv](counter_reference.csv) | 2 | Measured 1.20 ns synthesis references, excluded from the candidate comparison |
| [counter_manifest.csv](counter_manifest.csv) | 8 | Two references and six synthesis candidates with experiment IDs and SHA-256 digests |
| [counter_genus.csv](counter_genus.csv) | 6 | Three candidate periods for each counter from the demo Genus actuals |
| [counter_route.csv](counter_route.csv) | 4 | Collected baseline and alternative reports plus worst setup path fields |
| [counter_layers.csv](counter_layers.csv) | 4 | Wirelength per metal layer and total via cuts from route summaries |
| [extraction.csv](extraction.csv) | 2 | Paired stage-three timing measurements from `pilot_timing_pairs.csv` |

## Benchmark and live demonstration

The original 532-row benchmark comes from `innovus_anchors_canonical.csv`. Its 133 experiment IDs match the [399 held-out alternatives](https://github.com/pratham8530/rtl-qor-ml-sideB/blob/main/examples/density.csv). All baseline and alternative densities agree with that export. Power in this table is in watts. The later [556-row review](innovus.csv) reports power in mW. Never concatenate the two snapshots.

The [scores](selected_scores.csv) use mean R² across held-out designs. The post-route power model with a measured baseline scored 0.970. Adding Genus features raised it to 0.972. For wirelength we report the method with Genus features. The synthesis slack score averages 31 reference-input folds. See the [Genus folds](https://github.com/pratham8530/rtl-qor-ml-sideB/blob/main/results/genus_research_folds.csv) and [Innovus methods](https://github.com/pratham8530/rtl-qor-ml-sideB/blob/main/results/innovus_methods.csv).

The [report excerpts](sample_reports/README.md) show how to read the clock group, mapped area, post-route timing, wirelength and DRC. The Genus forecast reference IDs identify the two 1.20 ns runs. The synthesis IDs on Innovus predictions and routed results refer to the selected 1.65 ns netlists. The replay checks both links before reporting a result.

The forecast files come from the [two saved demonstrations](https://github.com/pratham8530/rtl-qor-ml-sideB/tree/main/examples). The replay selects minimum predicted cell area with at least 0.100 ns slack. It then selects minimum predicted wirelength subject to nonnegative setup and hold, carrying forward measured baseline hold slack. Only after selection does it compare the archived measurements.

The unseen counter’s absolute percentage error is 100 × |2,563.647 − 2,565.955| / 2,565.955 = 0.09%. This is one prediction. The execution comparison counts one baseline plus one selected route per design versus four possible routes. It excludes Genus runs, model training and the earlier benchmark campaign.

## Counting the runs

The reconciled synthesis export covers 1,120 slow, 1,033 typical and 1,031 fast library runs. **1,910** met the timing screen. The archive records an exact RTL copy for 3,148 runs and a historical source path for 36. The RTL directory presents one current version per design. The CSV retains selected width and depth columns. Zero may indicate an unused parameter. Full per-run elaboration recipes are outside this export.

The larger routing campaign planned 800 rows, with 624 completed after recovery and FIFO constraint repairs. The comparison includes 556 rows from complete groups and omits 68 completed rows from partial groups. It uses 40 repaired FIFO-family results. The [ML study](https://github.com/pratham8530/rtl-qor-ml-sideB) used earlier 532- and 552-row snapshots. The experiments here describe the repaired physical implementation dataset. The counter demonstration and extraction pilot are separate comparisons. Avoid summing them into a unique campaign total.

| Preset | Core / aspect | Density limit | Effort | Setup clear | Hold clear | DRC = 0 | All three |
| --- | --- | ---: | --- | ---: | ---: | ---: | ---: |
| A_baseline | 60% / 1.0 | 0.70 | Medium | 111 | 135 | 132 | 104 |
| A_shape | 50% / 2.0 | 0.70 | Medium | 110 | 135 | 131 | 101 |
| A_tight | 70% / 1.0 | 0.80 | High | 110 | 134 | 132 | 101 |
| A_relaxed | 40% / 1.0 | 0.60 | Low | 106 | 134 | 124 | 90 |
| **All 556** | | | | **437** | **538** | **519** | **396** |

`innovus_status=PASS` indicates tool completion. Timing requires WNS ≥ 0, TNS = 0 and zero violating paths for each check. Four otherwise eligible rows have zero displayed WNS and nonzero path violations. For example, `counter32_EXP0033__A_tight` has one setup violation. The DRC column counts Innovus route checks only.

## Units and interpretation

- `wns_ns` in the Innovus table is the Genus input slack. `setup_wns_ns` and `hold_wns_ns` are routing outputs. WNS is the worst reported slack, including positive values. One ns equals 1,000 ps.
- `area_um2` denotes mapped cell area. `cell_area_um2` is Innovus cell area. `wirelength_um` is the reported route total. Individual layer lengths are rounded. Savings equal 100 × (baseline − shape) / baseline.
- Genus power is in watts. The Innovus collector interprets its report values as mW. Historical activity and default switching assumptions differ. Treat the numbers as tool estimates. The original counter stimulus left `en` unconnected, limiting the meaning of its VCD for power. The new lab stimulus drives it explicitly. No power improvement is claimed.
- Group routed rows by `experiment_id`. Match counters by `design` and `config_id`. Compare the two engines within each extraction row. Campaign IDs and library names are labels, with no dependency on the original directory tree.
- Generic Yosys counts precede technology mapping. Its depth estimates are structural and carry no timing units. Simulation completion and successful elaboration alone do not establish functional correctness.
