# Automated RTL-to-Layout Flow and ML-Assisted PPA Optimization

[![RTL and report checks](https://github.com/pratham8530/rtl-qor-ml-sideA/actions/workflows/checks.yml/badge.svg)](https://github.com/pratham8530/rtl-qor-ml-sideA/actions/workflows/checks.yml)

[EDA flow](#from-rtl-to-routing) · [Model scores](#forecasts-on-held-out-designs) · [Counter measurements](#two-measured-layout-comparisons) · [Run the project](#run-the-project) · [Project brief](docs/project-brief.pdf)

**Can we reduce the number of ASIC implementation runs while meeting timing?** For our final-year project at Vishwakarma Institute of Technology, Pune, we automated the GPDK045 (45 nm) flow with Python and Tcl. We used Cadence Xcelium, Genus and Innovus to measure power, performance and area (PPA) and trained models to shortlist settings for verification.

In the [two-counter demo](#how-the-recommendations-were-tested), we ran one baseline and one ML-selected preset per design. That took **4 Innovus runs instead of 8** for a full sweep. The selected layouts used **5.23% and 2.28% less wire** than their baselines. Both met setup and hold timing with zero reported routing DRC violations. On the unseen mixed-radix counter, the wirelength forecast was **0.09%** below the measured value.

[3,184 Genus runs on 31 designs](results/genus.csv) · [532 Innovus runs on 20 designs](results/innovus_benchmark.csv) · [28 reported outputs](https://github.com/pratham8530/rtl-qor-ml-sideB/blob/main/docs/scorecards.md)

[Explore the machine learning in Side B](https://github.com/pratham8530/rtl-qor-ml-sideB) for the training code, model comparisons and how we rank tool settings.

## Counter routing and prediction results

<table>
<tr>
  <td width="33%" align="center" valign="top">
    <a href="docs/media/counter-verification.mp4"><img src="docs/media/counter-verification.gif" width="320" alt="Two floorplans for the same counter from placement through routing"></a><br>
    <a href="docs/media/counter-verification.mp4"><strong>32-bit counter</strong></a><br>
    17 s · MP4
  </td>
  <td width="33%" align="center" valign="top">
    <a href="docs/media/wirelength.mp4"><img src="docs/media/wirelength.gif" width="320" alt="Share of wirelength forecasts within each error limit"></a><br>
    <a href="docs/media/wirelength.mp4"><strong>Wirelength forecasts</strong></a><br>
    11 s · MP4
  </td>
  <td width="33%" align="center" valign="top">
    <a href="docs/media/density.mp4"><img src="docs/media/density.gif" width="320" alt="Measured density versus the copied baseline and the ML forecast"></a><br>
    <a href="docs/media/density.mp4"><strong>Placement density</strong></a><br>
    10 s · MP4
  </td>
</tr>
</table>

**Counter video.** We carried the selected utilization and aspect ratio into a separate OpenROAD run on Nangate45. Both layouts met timing at 1.65 ns. The taller floorplan used **4.14% less wire** and **18.5% more die area**. [See the original GPDK045 measurements](#two-measured-layout-comparisons).

**Prediction videos.** The [ML models](https://github.com/pratham8530/rtl-qor-ml-sideB) forecast 399 alternative settings across 20 designs. Learning from one measured run reduced placement density error from 8.85 to 1.88 percentage points compared with copying that run.

![Signal traces from Innovus DEF data for an adder and ALU](docs/figures/routing.png)

*Signal centerlines from an 8-bit adder and a 64-bit ALU in the [RC extraction study](docs/timing.md#extraction-sensitivity). Each block has its own scale.*

## RTL and functional verification

The [RTL library](rtl) contains 31 synthesis workloads and one additional mixed-radix counter. Icarus Verilog elaborates all 32 tops. Seven self-checking SystemVerilog benches exercise **10 tops in 16 configurations**.

| Hardware | What the regression checks |
| --- | --- |
| [Adder and ALU](verification/tb_datapath.sv) | All 131,072 combinations of two 8-bit inputs and carry-in, plus ten 64-bit ALU cases |
| [Arbiter and priority encoder](verification/tb_arbitration.sv) | 10,240 cases covering request masks, grants, enable and priority ties |
| [Synchronous FIFO](verification/tb_fifo.sv) | Depths 5 and 16, simultaneous operations, pointer wrap, overflow and underflow against a queue model |
| [Binary and mixed-radix counters](verification/tb_counters.sv) | Reset priority, stalled cycles and carry propagation |
| [Booth](verification/tb_booth_multiplier_param.sv) and [Wallace](verification/tb_wallace_multiplier_param.sv) multipliers | Directed and seeded random products at 8, 16 and 32 bits |
| [Hamming encoder](verification/tb_hamming_encoder_param.sv) | Single-bit error injection at every codeword position for four data widths |

The portfolio also includes UART, SPI, I²C, AXI-Lite, a MAC, crossbars and memory controllers. The [catalog](docs/designs.md) distinguishes synthesis workloads from functionally tested designs. The historical asynchronous FIFO uses unsynchronized pointers and is suitable only as a benchmark.

### A boundary case in the FIFO

![Depth-five FIFO waveform with a blocked write followed by a read and simultaneous transfer](docs/figures/fifo_waveform.png)

At 75 ns the queue is full and rejects word 5. At 85 ns both enables are high. Only the read succeeds because the queue was full at the start of the cycle. At 95 ns the FIFO accepts word 42 and returns word 1. Occupancy stays at four. The [scoreboard and counter traces](verification/verification_plan.md) show how the benches check the results.

## From RTL to routing

We varied clock constraints and synthesis effort in Genus, then compared core utilization, aspect ratio, placement density, clock tree and routing settings in Innovus. The counter study first minimized mapped area under a slack constraint, then minimized predicted wirelength while screening for timing.

```mermaid
flowchart LR
    RTL[Verilog RTL] --> SIM[Xcelium simulation]
    RTL --> G[Genus mapping]
    SIM -->|VCD activity| G
    C[SDC and cell library] --> G
    G -->|Mapped netlist and SDC| P[Innovus floorplan and placement]
    P --> CTS[Clock tree synthesis]
    CTS --> R[Route and optimize]
    R --> STA[RC extraction and timing]
    R --> DRC[Route DRC and wirelength]
```

### EDA automation

| Stage | Implementation and evidence |
| --- | --- |
| RTL and simulation | [Parameterized Verilog designs](docs/designs.md) and [SystemVerilog checks](verification/verification_plan.md). The [Python runner](flow/run.py) launches Xcelium to capture switching activity in a VCD file. |
| Synthesis and power | [Genus Tcl](flow/genus/synth.tcl) applies [SDC constraints](flow/constraints/counter.sdc), maps the design and reads switching activity for power estimation. |
| Physical design | [Innovus Tcl](flow/innovus/route.tcl) runs floorplanning, placement, clock tree synthesis (CTS), routing and optimization. [Static timing analysis](docs/timing.md) checks setup and hold after extraction. |
| Data validation | The [report parser](flow/collect_results.py) checks fields and units. The [review script](tools/review.py) checks timing and route violations against the [measurement records](results/README.md). |

### Genus synthesis

The [synthesis campaign](results/genus.csv) covered **3,184 runs on 31 designs**. Of these, **1,910** met the timing criteria. The focused counter experiment used a 1.20 ns [reference measurement](results/counter_reference.csv) for each design. We then tested three candidate periods under the same slow library corner.

The objective was minimum mapped cell area with **at least 100 ps of reported slack**. At 1.25 ns both counters had positive slack but only 3.6 ps and 19.3 ps of margin. At **1.65 ns** their margins were 240.7 ps and 384.6 ps. This period gave the smallest qualifying area for both counters.

![Candidate slack and mapped cell area, with the selected point for each counter](docs/figures/synthesis.png)

<details>
<summary>Synthesis benchmark across 31 designs · timing and cell area</summary>

These 2,998 forecasts use a zero-slack pass threshold for timing. The counter experiment above required an extra 100 ps of margin.

[![Absolute slack errors and false passes. Predicting the change in slack cuts false passes from 50 to 35 relative to a direct forecast without reference slack.](docs/media/timing-threshold.png)](docs/media/timing-threshold.png)

[![Measured versus predicted mapped cell area for 2,998 cases. The lowest design R² was −0.653 for cascaded_priority.](docs/media/cell-area-errors.png)](docs/media/cell-area-errors.png)

</details>

[SDC and area calculation](docs/constraints.md) · [Genus Tcl](flow/genus/synth.tcl) · [Candidate measurements](results/counter_genus.csv) · [Report excerpts](results/sample_reports/README.md)

### Innovus implementation

The [ML benchmark](results/innovus_benchmark.csv) covers **532 implementations** across 20 designs. Each of the 133 experiments used four presets on a fixed netlist. We measured one baseline and scored forecasts for the other three, giving **399 held-out alternatives**.

The chart below uses a separate [engineering review](results/innovus.csv) of 139 complete groups. Of those 556 implementations, 396 passed setup and hold with zero reported routing DRC violations. Each timing check required nonnegative worst slack, zero total negative slack and zero violating paths.

![Counts passing setup, hold, route DRC and all three checks](docs/figures/implementation_checks.png)

### Two measured layout comparisons

For each counter we kept the mapped netlist and 1.65 ns clock fixed. We routed [Baseline](flow/innovus/A_baseline.tcl) and then [Shape](flow/innovus/A_shape.tcl), the preset recommended from the measured baseline.

| Setting | Baseline | Shape |
| --- | ---: | ---: |
| Core utilization | 60% | 50% |
| Aspect ratio | 1.0 | 2.0 |
| Placement density limit | 70% | 70% |
| CTS target skew | 50 ps | 150 ps |
| SI-driven routing | Off | On |

The clock buffer list changed too. The measurements capture the combined effect of the preset.

[![Measured counter core outlines. Shape increases the number of cell rows from 22 to 35 on the binary counter and from 21 to 34 on the mixed-radix counter.](docs/media/core-outlines.png)](docs/media/core-outlines.png)

| Counter | Baseline wire | Shape wire | Reduction | Shape setup / hold | Route DRC |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Binary](rtl/counter32.v) | 2,836.480 µm | 2,688.125 µm | **5.23%** | +17 / +41 ps | 0 |
| [Mixed-radix](rtl/demo_mod_counter.v) | 2,625.825 µm | 2,565.955 µm | **2.28%** | +19 / +26 ps | 0 |

![Change in wirelength by metal layer for both layouts](docs/figures/layers.png)

The binary route saved 148.355 µm of wire but added 43 via cuts. Its worst setup path moved from launch bit 16 to bit 0, and slack fell from 25 to 17 ps. The mixed-radix design gained 5 ps. [Trace the critical paths](docs/timing.md#following-the-worst-setup-path) · [Route measurements](results/counter_route.csv) · [Layer totals](results/counter_layers.csv)

## How the recommendations were tested

The binary design appeared in training. The structurally similar mixed-radix counter was unseen. A measured Genus reference informed the slack and area forecasts. After synthesis, one Innovus baseline informed the ranking of three alternative presets. The screen used predicted setup slack and carried forward baseline hold slack. We checked both again on the selected route.

| Design | Predicted Shape wire | Measured Shape wire | Absolute error |
| --- | ---: | ---: | ---: |
| Binary | 2,759.687 µm | 2,688.125 µm | 2.66% |
| Mixed-radix | 2,563.647 µm | 2,565.955 µm | 0.09% |

The [saved forecasts](results/innovus_forecasts.csv) ranked Shape first for both counters. Running Baseline and Shape used **50% fewer Innovus executions** than testing all four presets. We measured the improvement over Baseline. Tight and Relaxed remain untested on these two netlists.

[Replay the selections](tools/shortlist.py) · [Synthesis predictions](results/genus_forecasts.csv) · [Route measurements](results/counter_route.csv) · [Timing and DRC excerpts](results/sample_reports/README.md)

**Power measurement caveat.** The original counter activity bench left enable undriven, so we make no power savings claim for the demo. The [lab bench](flow/genus/activity_tb.sv) drives enable explicitly.

### Forecasts on held-out designs

For leave-one-design-out (LODO) validation, we withheld an entire RTL design from training in each fold. A reference measurement was available at prediction time. The table averages R² equally across held-out designs. WNS means worst negative slack.

| Target | Model | Measurement used | Mean LODO R² |
| --- | --- | --- | ---: |
| Post-route setup WNS | ExtraTrees | Innovus baseline | **0.994** |
| Routed wirelength | ExtraTrees | Innovus baseline and Genus features | **0.975** |
| Total power | ExtraTrees | Innovus baseline | **0.970** |
| Placement density | ExtraTrees | Innovus baseline | **0.941** |
| Synthesis WNS | CatBoost | Genus reference | **0.858** |

[Score records](results/selected_scores.csv) · [Genus folds](https://github.com/pratham8530/rtl-qor-ml-sideB/blob/main/results/genus_research_folds.csv) · [Innovus methods](https://github.com/pratham8530/rtl-qor-ml-sideB/blob/main/results/innovus_methods.csv) · [All 13 synthesis and 15 implementation outputs](https://github.com/pratham8530/rtl-qor-ml-sideB/blob/main/docs/scorecards.md)

[![Measured versus predicted setup slack, routed wirelength and power for 399 alternative settings. Mean held-out R² is 0.994, 0.975 and 0.970 respectively.](docs/media/layout-predictions.png)](docs/media/layout-predictions.png)

<details>
<summary>Compare baseline methods and model variants</summary>

[![Mean held-out R² for six outcomes across four methods, from no physical measurement to learning from one baseline.](docs/media/baseline-methods.png)](docs/media/baseline-methods.png)

Adding Genus features to the power model raised mean R² from 0.970 to 0.972. The synthesis WNS benchmark used 2,998 scored cases across 31 designs. The deployed model predicts the change from reference slack and scored 0.856 with the inputs available in the live flow. [Evaluation protocol](https://github.com/pratham8530/rtl-qor-ml-sideB/blob/main/docs/evaluation.md)

</details>

## Run the project

From the repository root, use Python 3.11. Functional simulation needs Icarus Verilog and `vvp` on PATH. The remaining commands below use only Python's standard library.

```bash
python verification/run.py --waves
python tools/review.py
python tools/shortlist.py
python -m unittest discover -s tests -v
python flow/sweep.py counter32
```

The last command previews the counter sweep. [Licensed execution](docs/reproduce.md) requires an explicit `--execute` flag on that command, Cadence tools and local process files. The runner covers the two counters. The shortlist script replays [saved forecasts](results/README.md), and the [companion ML repository](https://github.com/pratham8530/rtl-qor-ml-sideB) contains training and inference code.

| Directory | Contents |
| --- | --- |
| [rtl](rtl) and [verification](verification) | Verilog sources, benches and simulation runner |
| [flow](flow) | Constraints, Xcelium stimulus, Genus and Innovus Tcl, sweep and report collection |
| [results](results/README.md) | Measurement tables, reference IDs, forecasts and report excerpts |
| [tools](tools) and [tests](tests) | Offline checks, selection replay, plots and regression tests |
| [docs](docs) | Design catalog, setup guide, timing case studies and figures |

## Project team

**Samruddhi Sangole** worked on the automated RTL-to-layout flow, ran the EDA experiments and collected synthesis and post-route reports. **Prathamesh Murkute and Vallabh Sangvikar** processed the measurements and developed the prediction and evaluation workflows. **Prof. Abhay Chopde** guided the project at Vishwakarma Institute of Technology, Pune.

[Team roles and scope](docs/contributions.md) · [Lab guide](docs/reproduce.md) · [Design catalog](docs/designs.md)

The physical checks cover one timing view and Innovus routing DRC. Foundry signoff is outside the project.
