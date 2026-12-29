# The Python driver sets absolute paths for the current process only.
set P(top) $::env(DESIGN)
set P(netlist) $::env(NETLIST)
set P(sdc) [file join [file dirname $P(netlist)] constraints.sdc]
set P(lef_files) [list $::env(TECH_LEF) $::env(MACRO_LEF)]
set P(lib_files) [list $::env(LIBERTY)]
set P(qrc) $::env(QRC_TECH)
set P(site) CoreSite
set P(pg) {VDD VSS}
set P(margin) 10
set P(save_db) 1
source [file join $::env(PROJECT_ROOT) flow innovus $::env(PRESET).tcl]
