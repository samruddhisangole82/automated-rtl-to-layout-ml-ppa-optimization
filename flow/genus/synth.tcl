# Run in a fresh working directory via flow/run.py.
set top $::env(DESIGN)
set root $::env(PROJECT_ROOT)
set_db / .information_level 9
set_db library [list $::env(LIBERTY)]
read_hdl -language v2001 [file join $root rtl $top.v]
elaborate $top
source constraints.sdc

set_db syn_generic_effort high
set_db syn_map_effort medium
set_db syn_opt_effort high

syn_generic
report_timing > timing_generic.rpt
report_area > area_generic.rpt
syn_map
report_timing > timing_map.rpt
report_area > area_map.rpt
syn_opt
report_qor > qor_final.rpt
report_timing > timing_final.rpt
report_area > area_final.rpt
if {![file exists activity.vcd]} { error "Missing activity.vcd" }
read_vcd -static -vcd_scope activity_tb.dut activity.vcd
report_power > power_final.rpt
write_hdl > mapped.v
exit
