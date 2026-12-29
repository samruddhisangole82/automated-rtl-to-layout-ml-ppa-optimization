# Running the project

[Overview](../README.md) · [Design catalog](designs.md) · [Measurement definitions](../results/README.md)

## Offline checks

Use Python 3.11 from the project root. The report review and unit tests need only the standard library. The RTL regression requires `iverilog` and `vvp` on PATH. The examples below use Icarus Verilog 12 with SystemVerilog enabled.

```bash
python tools/shortlist.py
python tools/review.py
python -m unittest discover -s tests -v
python verification/run.py --waves
```

The shortlist command uses saved forecasts and needs no trained model. It should select 1.65 ns and `A_shape` for each counter. The review command uses the later 556-row engineering snapshot. Expected results include 1,910 Genus timing passes, 396 Innovus rows clearing all three screens, and 16 passing simulation configurations from seven benches. The simulator saves `build/counters.vcd` and `build/fifo.vcd` (depth 5). See the [verification plan](../verification/verification_plan.md). For the counters, inspect `en`, `rst_n`, `binary` and `mixed`. After fourteen enabled cycles, both outputs read 0xE. A disabled cycle holds that value. The next enabled cycle gives 0xF and 0x10.

The PNG plots are checked in. To refresh the summary plots and both waveforms, first run the simulation with `--waves`, then install the optional plotting dependency.

```bash
python -m pip install -r tools/requirements.txt
python tools/figures.py
python tools/verification_figures.py
```

The routing illustration requires the original private `routed.def` pair. To redraw it locally, pass `--def-files` followed by the adder and ALU paths, in that order. The script reads the NETS section of these Innovus DEF exports. It draws Manhattan centerlines, omits vias and rectangle patches, and uses a separate scale for each block.

## Cadence lab flow

[The runner](../flow/run.py) covers both counters, the measured Baseline and Shape presets, and the optional Tight and Relaxed configurations from the archived preset definitions. Only Baseline and Shape were routed in this demonstration. It adapts the archived run scripts to relative project paths and local library variables. It does not regenerate the full historical campaign. Preview commands without a tool installation or writes.

```bash
python flow/sweep.py counter32
python flow/sweep.py demo_mod_counter --all-presets
python flow/run.py synth counter32 --period 1.20 --dry-run
python flow/run.py route demo_mod_counter --preset A_shape --dry-run
```

For licensed execution, initialize the lab environment on Linux. The historical versions were Xcelium 22.09, Genus 21.14 and Innovus 21.15. Use GPDK045 technology and standard-cell files matching the site, buffer names, timing units and metal stack in the Tcl. Set these variables to local absolute file paths before running.

| Variable | Required input |
| --- | --- |
| `LIBERTY` | Slow corner timing library with the original timing units |
| `TECH_LEF` | Technology LEF including database units |
| `MACRO_LEF` | Standard-cell LEF with dimensions and pin geometry |
| `QRC_TECH` | Compatible extraction technology file for Innovus |

Copy [the environment example](../flow/environment.example) outside the checkout, fill in your paths and source it in Bash. Confirm the CoreSite site name, M11 top layer and the CTS buffers in the preset files match your technology.

**Choose one execution path.** For the archived sequence, use `python flow/sweep.py counter32 --execute`. This runs four synthesis points followed by Baseline and Shape on the 1.65 ns netlist. The sequence is fixed to the historical choice and does not retrain or invoke prediction models. Adding `--all-presets` requests two additional licensed routes. Preview without `--execute` first. The batch stops at the first process error. To run individual points instead, use the commands below.

```bash
python flow/run.py synth counter32 --period 1.20
python flow/run.py synth counter32 --period 1.25
python flow/run.py synth counter32 --period 1.45
python flow/run.py synth counter32 --period 1.65
python flow/run.py route counter32 --preset A_baseline
python flow/run.py route counter32 --preset A_shape
```

Substitute `demo_mod_counter` for the other block. Routing defaults to 1.65 ns. Each command creates a fresh stage directory below `build/<design>/<period>/` and refuses to overwrite an earlier attempt. Use the same library files throughout a comparison.

1. Xcelium generates activity for 120 post-reset cycles with enable high on three cycles out of four. [The stimulus](../flow/genus/activity_tb.sv) checks the final count. This corrects an undriven enable in the historical activity bench, so power estimates can differ.
2. Genus synthesizes, maps, optimizes and reads the VCD. Review `qor_final.rpt`, `timing_final.rpt`, `power_final.rpt` and `lef_area.rpt`. Check that the mapped instance count matches the LEF coverage. The parser targets the flat mapped Verilog produced for these counters.
3. Innovus loads the same mapped netlist and rendered SDC for both presets. Check `applied.txt` for rejected commands, `rpt_setup/` and `rpt_hold/` for WNS, TNS and violating paths, and `drc.rpt` for geometry errors. Review `route.rpt` for metal usage and via counts. Run completion alone cannot establish closure.

## Collect local results

The [runner](../flow/run.py) writes a local `metrics.json` per stage with the selected settings, SHA-256 hashes of the mapped netlist and SDC, and the parsed metrics. It creates `complete` only after parsing. Archive the existing directory before repeating a point. Compare both hashes before attributing a routing difference to a preset.

To inspect already generated reports without launching Cadence, use the following commands.

```bash
python flow/collect_results.py synth build/counter32/1.20/synth
python flow/collect_results.py route build/counter32/1.65/A_shape
```

The reader expects the flat counters, the Genus clock group `clk` in ps, a matching LEF count, one setup and one hold summary (plain or gzip) with an all-path column in ns, the Innovus wire total in µm and an explicit DRC result. Unknown formats stop collection. A parsed timing violation yields a false check in the output and remains available for analysis. Review the raw reports before deciding to accept the layout. The reader leaves archived measurements unchanged.

[Annotated extracts](../results/sample_reports/README.md) · [Timing constraints](constraints.md)

## Paired RC extraction

The route script enables a local `final.enc` checkpoint. [The extraction Tcl](../flow/innovus/extract.tcl) restores it in two separate Innovus sessions. Point `PDAI_STAGE3_CHECKPOINT` at the absolute restore script and `PDAI_STAGE3_LAYER_MAP` at a lab-approved LEF-to-Quantus map. The original map related digital routing layers M1–M11 to the RC technology names Metal1–Metal11. Standalone Quantus must be available and licensed.

From the repository root in Bash, with those two variables exported, use fresh output directories for each checkpoint.

```bash
set -e
script="$PWD/flow/innovus/extract.tcl"
for mode in medium signoff; do
    target="build/extraction/$mode"
    mkdir -p build/extraction
    mkdir "$target"
    (cd "$target" && PDAI_STAGE3_EFFORT="$mode" innovus -no_gui -files "$script" -log run.log)
done
```

Check the log between `PDAI_EXTRACT_BEGIN` and `PDAI_EXTRACT_END` to verify the engine actually used. Compare analysis views, coverage, annotated parasitics and both timing summaries. The word `signoff` selects an extraction effort. The measurements still use Innovus STA.

Process data, licensed software, project-specific layer maps, original checkpoints, raw logs, mapped netlists and model weights are excluded. New lab results depend on local settings and tool versions.
