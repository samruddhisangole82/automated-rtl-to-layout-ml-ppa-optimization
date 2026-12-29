# Reading the archived report excerpts

These short extracts retain the numerical fields used by the [report reader](../../flow/collect_results.py). Machine names, local paths, timestamps, tool banners and unrelated rows are omitted. They cover two separate runs of the binary counter.

| Stage | Excerpts | Expected reading |
| --- | --- | --- |
| Genus reference, 1.20 ns | [QoR](qor_final.txt) and [LEF coverage](lef_area.txt) | +8.2 ps slack, 230 mapped cells, 887.8662 µm² |
| Innovus Shape, 1.65 ns | [Setup](setup.txt) and [hold](hold.txt) | +0.017 and +0.041 ns in the all-path column |
| Same Shape route | [Wirelength](route.txt) and [DRC](drc.txt) | 2,688.125 µm of routed wire, zero reported violations |

The 1.20 ns reference supplies predictors. The 1.65 ns synthesis result supplies the netlist for routing. The [run manifest](../counter_manifest.csv) holds SHA-256 digests of the original Genus reports and netlists, before excerpting. They will differ from hashes of these small text extracts.

Run `python -m unittest discover -s tests -p test_reports.py -v` from the repository root. The checks cover successful parsing, compressed summaries, missing paths, ambiguous reports, incomplete cell coverage, failing checks and a mismatched synthesis ID.
