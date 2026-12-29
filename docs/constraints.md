# Reading the counter constraints

[SDC template](../flow/constraints/counter.sdc) · [Genus script](../flow/genus/synth.tcl) · [Measured path calculation](timing.md#following-the-worst-setup-path)

The runner writes a fresh constraint file for each period. Innovus reads the SDC beside the selected mapped netlist. Baseline and Shape therefore share the same timing budget. The lab flow uses a single slow library and analysis view. Confirm library time units before changing technologies.

| Constraint | Value in this flow | What it controls |
| --- | --- | --- |
| Clock period | 1.20 ns reference, then 1.25, 1.45 or 1.65 ns | Time between active clock edges |
| Clock uncertainty | 0.10 ns | Margin in the timing calculation |
| Input delay | 0.10 ns | External arrival budget for non-clock inputs, including synchronous reset and enable |
| Output delay | 0.30 ns | Time reserved for the downstream interface |
| Maximum transition | 0.08 ns | Slew bound supplied to synthesis |
| Maximum fanout | 8 | Fanout constraint supplied to synthesis |

## Reading a result

At 1.65 ns the binary counter has +240.7 ps of reported synthesis slack. The 100 ps uncertainty has already entered the analysis. The separate selection rule requires at least 100 ps remaining slack. At 1.25 ns the same design has +3.6 ps, enough to pass the basic timing check but below the shortlist threshold.

The archived Genus QoR summaries print periods and slack in ps. The Innovus timeDesign tables label slack in ns. The collector keeps the units in its output keys. To check setup and hold separately, read the all-path column and require WNS ≥ 0, TNS = 0 and zero violating paths. A displayed zero can hide a rounded violation.

## Area and routing

In the reference reports Genus printed a zero library area. We counted mapped instances and summed each matching LEF macro width × height in square micrometres. The [area extractor](../flow/genus/extract_area.py) expects flat Verilog. The [collector](../flow/collect_results.py) rejects missing macros or a count mismatch against the leaf count. Core utilization is a floorplan input, distinct from cell area and measured placement density.

A tool completion marker says the run produced its reports. Review timing, routing DRC and any rejected settings separately. For the limits of the single-view study see the [extraction comparison](timing.md#extraction-sensitivity).
