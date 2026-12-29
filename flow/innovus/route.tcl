# ============================================================
# Innovus 21.15 physical-design flow  (GPDK045)
# Run one counter preset in a fresh directory.
# ============================================================
source [file join [pwd] params.tcl]

set init_lef_file  $P(lef_files)
set init_verilog   $P(netlist)
set init_top_cell  $P(top)
set init_mmmc_file [file join [pwd] mmmc.tcl]
set init_pwr_net   VDD
set init_gnd_net   VSS

# ---- MMMC (one corner, same library as the Genus netlist) ----
set f [open $init_mmmc_file w]
puts $f "create_library_set -name LIBSET -timing {$P(lib_files)}"
puts $f "create_rc_corner -name RC -qx_tech_file {$P(qrc)}"
puts $f "create_delay_corner -name DELAY -library_set LIBSET -rc_corner RC"
puts $f "create_constraint_mode -name FUNC -sdc_files {$P(sdc)}"
puts $f "create_analysis_view -name VIEW -constraint_mode FUNC -delay_corner DELAY"
puts $f "set_analysis_view -setup {VIEW} -hold {VIEW}"
close $f

# ---- helpers ----
set STAGE init
proc stage {name} {
    global STAGE
    set STAGE $name
    puts "### STAGE $name"
    set f [open stage.txt w]; puts $f $name; close $f
}
proc note {msg} { set f [open applied.txt a]; puts $f $msg; close $f }
# apply one tuning command; if Innovus 21.15 rejects it, RECORD it (never silently ignore)
proc try_set {label cmd} {
    if {[catch {uplevel #0 $cmd} e]} {
        note "NOT_APPLIED $label : [string map [list "\n" " "] $e]"
    } else {
        note "OK $label"
    }
}
if {[file exists applied.txt]} { error "Use a fresh run directory" }

# ---- flow ----
set run_error ""
set run_code [catch {

stage init
setGenerateViaMode -auto true
init_design
try_set process "setDesignMode -process 45"

stage floorplan
floorPlan -site $P(site) -r $P(aspect) $P(util) \
    $P(margin) $P(margin) $P(margin) $P(margin)
assignIoPins -align
foreach net $P(pg) {
    globalNetConnect $net -type pgpin -pin $net -inst * -override
}

stage place
try_set place_density "setPlaceMode -place_global_max_density $P(density)"
if {$P(opt_effort) ne "medium"} {
    try_set opt_effort "setOptMode -effort $P(opt_effort)"
} else {
    note "OK opt_effort (default = medium)"
}
try_set buffer_opt "setOptMode -fixFanoutLoad $P(buffer_opt)"
placeDesign
optDesign -preCTS

stage cts
if {$P(has_clock)} {
    try_set cts_buffers "set_ccopt_property buffer_cells {$P(cts_bufs)}"
    try_set cts_skew    "set_ccopt_property target_skew $P(cts_skew)"
    try_set cts_trans   "set_ccopt_property target_max_trans $P(cts_trans)"
    create_ccopt_clock_tree_spec
    ccopt_design
    optDesign -postCTS
    if {[catch {optDesign -postCTS -hold} e]} { note "POSTCTS_HOLD_FAILED [string map [list "\n" " "] $e]" }
} else {
    note "SKIPPED cts (combinational design)"
}

stage routing
try_set route_top "setNanoRouteMode -routeTopRoutingLayer $P(route_top)"
try_set route_td  "setNanoRouteMode -routeWithTimingDriven $P(route_td)"
try_set route_si  "setNanoRouteMode -routeWithSiDriven $P(route_si)"
setNanoRouteMode -routeUseAutoVia true
routeDesign

stage postroute_opt
try_set ocv_mode "setAnalysisMode -analysisType onChipVariation -cppr both"
if {[catch {optDesign -postRoute} e]} { note "POSTROUTE_OPT_FAILED [string map [list "\n" " "] $e]" }
if {$P(has_clock)} {
    if {[catch {optDesign -postRoute -hold} e]} { note "POSTROUTE_HOLD_FAILED [string map [list "\n" " "] $e]" }
}

stage extract
setExtractRCMode -engine postRoute
extractRC

stage reports
file mkdir rpt_setup rpt_hold
timeDesign -postRoute -prefix setup -outDir rpt_setup
timeDesign -postRoute -hold -prefix hold -outDir rpt_hold
redirect -file timing.rpt { report_timing -late -max_paths 10 }
redirect -file area.rpt   { report_area }
report_power -outfile power.rpt
catch {summaryReport -noHtml -outfile summary.rpt}
verify_drc -report drc.rpt
redirect -file route.rpt { report_route -summary }
if {$P(save_db)} { saveDesign final.enc }

} run_error run_opts]

if {$run_code != 0} {
    set f [open status.txt w]
    puts $f "FAIL $STAGE TCL: [string map [list "\n" " "] $run_error]"
    close $f
    catch {set f [open error_info.txt w]; puts $f [dict get $run_opts -errorinfo]; close $f}
    puts stderr "INNOVUS_FLOW_FAILED at $STAGE: $run_error"
    exit 1
}

set missing_outputs {}
foreach output {timing.rpt area.rpt route.rpt power.rpt drc.rpt} {
    if {![file exists $output]} { lappend missing_outputs $output }
}
if {[llength $missing_outputs] > 0} {
    set f [open status.txt w]
    puts $f "FAIL OUTPUTS_MISSING $STAGE: $missing_outputs"
    close $f
    exit 1
}

set f [open status.txt w]
puts $f "PASS"
close $f
puts "INNOVUS_FLOW_COMPLETED"
exit 0
