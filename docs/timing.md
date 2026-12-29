# Timing and physical design review

[Overview](../README.md) · [Source tables](../results/README.md) · [Lab setup](reproduce.md)

## How the shortlist was validated

The online flow measured a [1.20 ns reference](../results/counter_reference.csv) for each counter before forecasting three synthesis candidates. The binary design had 230 mapped cells, 887.8662 µm² and +8.2 ps WNS. The mixed-radix design had 210 cells, 823.9122 µm² and +17.2 ps WNS. These runs supply the reference features and are excluded from the selection table. The [Genus predictions](../results/genus_forecasts.csv) led to 1.65 ns for both designs. The independent candidate measurements below confirm that choice. The model underestimated the mixed-radix slack at 1.45 ns, predicting 36.6 ps where Genus measured 217.7 ps. That candidate qualified in the lab, but its area was larger than the selected 1.65 ns result.

For the unseen mixed-radix counter, the [Innovus forecast](../results/innovus_forecasts.csv) put Shape only 0.459 µm ahead of Tight. The absolute prediction error for Shape was 2.308 µm. The measured improvement over baseline is real, but the closeness of those forecasts makes Tight a useful follow-up if another run is available.

## Synthesis constraints

For the counter sweep, Genus 21.14 used the GPDK045 slow library with high generic effort, medium mapping effort and high optimization effort. [The SDC template](../flow/constraints/counter.sdc) excludes the clock port from input delays. Synchronous reset and enable remain timed inputs.

| Parameter | Value |
| --- | ---: |
| Candidate periods | 1.25, 1.45, 1.65 ns |
| Clock uncertainty | 100 ps |
| Input / output delay | 100 / 300 ps |
| Maximum transition | 80 ps |
| Maximum fanout constraint | 8 |

The 100 ps selection threshold is extra margin on the **reported** synthesis slack. Clock uncertainty is already in the constraints. A post-route timing pass requires nonnegative slack, zero total negative slack (TNS) and zero reported violating paths for setup and hold. We do not reapply the synthesis margin after routing.

| RTL | Period (ns) | WNS (ps) | Mapped cells | Cell area (µm²) | Eligible |
| --- | ---: | ---: | ---: | ---: | --- |
| Binary | 1.25 | +3.6 | 223 | 908.8992 | No |
| Binary | 1.45 | +60.2 | 222 | 942.5862 | No |
| Binary | 1.65 | +240.7 | 212 | 922.7673 | Selected |
| Mixed-radix | 1.25 | +19.3 | 225 | 830.1366 | No |
| Mixed-radix | 1.45 | +217.7 | 223 | 885.3354 | Yes |
| Mixed-radix | 1.65 | +384.6 | 202 | 847.4076 | Selected |

The counter Genus QoR reports showed zero timing-library cell area. The [area script](../flow/genus/extract_area.py) counts instances in the mapped netlist, multiplies each count by macro LEF width × height, and sums the contributions. The two selected netlists matched 212/212 and 202/202 instances. Mapped cell area excludes placement whitespace. Innovus reports its own cell area after implementation.

## Physical implementation

Innovus 21.15 loads the mapped netlist, LEFs, Liberty, QRC technology and SDC. A single delay corner and functional constraint mode define one view for both setup and hold. The Tcl assigns pins, connects VDD/VSS globally, places cells and optimizes before CTS. Clocked designs use CCOpt, post-CTS optimization and hold repair. Routing is followed by post-route optimization, RC extraction, timing analysis, power reporting and route DRC.

| Setting | [Baseline](../flow/innovus/A_baseline.tcl) | [Shape](../flow/innovus/A_shape.tcl) |
| --- | --- | --- |
| Core utilization target | 60% | 50% |
| Aspect ratio | 1.0 | 2.0 |
| Global placement density limit | 0.70 | 0.70 |
| Target skew / transition | 50 / 100 ps | 150 / 100 ps |
| Clock buffer strengths | X2, X3, X6 | X6, X8, X12 |
| Timing-driven / SI-driven routing | On / off | On / on |
| Highest routing layer | M11 | M11 |

Core utilization is a floorplan input. Placement density is a measured output. The two presets change several controls, so this comparison cannot isolate the effect of aspect ratio. Only these two presets were routed in the focused counter study.

## Following the worst setup path

The binary counter saved 148.355 µm of wire. Its setup slack fell by 8 ps even though the layout used less wire overall. The worst launch register changed and the new path arrived 7 ps later. The required time also moved 1 ps earlier.

| Preset | Launch → capture | Required (ps) | Arrival (ps) | Reported slack (ps) |
| --- | --- | ---: | ---: | ---: |
| Binary baseline | Q[16] → D[31] | 1,433 | 1,408 | +25 |
| Binary shape | Q[0] → D[31] | 1,432 | 1,415 | +17 |
| Mixed-radix baseline | Q[4] → D[30] | 1,345 | 1,331 | +14 |
| Mixed-radix shape | Q[4] → D[31] | 1,441 | 1,421 | +19 |

For the binary shape route, required time is 1,650 + 1 − 119 − 100 = 1,432 ps, using the capture clock arrival, setup check and uncertainty. Subtracting the 1,415 ps data arrival leaves 17 ps. For the last row, printed required and arrival times differ by 20 ps while the tool reports 19 ps slack. Each field is rounded independently. The [table](../results/counter_route.csv) preserves the tool value.

## Extraction sensitivity

Each pair starts from one routed checkpoint. Fresh Innovus sessions clear parasitics and re-extract with TQuantus and standalone Quantus. Both sessions use Innovus STA with OCV and common path pessimism removal. The [pilot table](../results/extraction.csv) retains the checkpoint hash, engine confirmation, extracted net counts and path violations.

| Checkpoint | Corner / period | Nets per engine | Setup WNS (ps) | Hold WNS (ps) | Setup violations |
| --- | --- | ---: | ---: | ---: | ---: |
| 8-bit adder · Shape | Slow / 2 ns | 84 | +5 → −2 | +365 → +362 | 0 → 1 |
| 64-bit ALU · Relaxed | Typical / 3 ns | 2,463 | −4 → −7 | +448 → +451 | 1 → 1 |

Both blocks are combinational. Their timing checks use I/O constraints, with no physical clock tree. The adder changes classification with a 7 ps shift. The ALU misses setup in both runs. Matching net counts alone cannot establish equivalent parasitics. A follow-up would compare the failing path, net RC and annotation coverage before resizing cells or changing placement.

The pilot contains two completed pairs. It cannot establish an engine-wide bias. Full multi-corner closure, CDC verification, a power grid, IR/EM analysis, LVS and foundry DRC are outside the demonstrated flow.
