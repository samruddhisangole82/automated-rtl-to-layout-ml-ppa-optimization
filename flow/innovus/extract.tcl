# Each invocation restores the same routed checkpoint in a fresh Innovus process.
if {[catch {
    source $::env(PDAI_STAGE3_CHECKPOINT)
    set effort $::env(PDAI_STAGE3_EFFORT)
    if {$effort ni {medium signoff}} { error "Unexpected extraction effort $effort" }

    if {$effort eq "medium"} {
        saveNetlist routed.v
        defOut -netlist -routing routed.def
    }

    setAnalysisMode -analysisType onChipVariation -cppr both
    reset_parasitics
    setExtractRCMode -engine postRoute -effortLevel $effort
    if {$effort eq "signoff"} {
        setExtractRCMode -qrcCmdType auto -lefTechFileMap $::env(PDAI_STAGE3_LAYER_MAP)
    }
    getExtractRCMode -effortLevel
    puts "PDAI_EXTRACT_BEGIN $effort"
    extractRC
    puts "PDAI_EXTRACT_END $effort"
    timeDesign -postRoute -prefix setup -outDir rpt_setup
    timeDesign -postRoute -hold -prefix hold -outDir rpt_hold
    rcOut -spef parasitics.spef -view VIEW
    redirect -file analysis_views.rpt {report_analysis_views -type active}
    redirect -file analysis_coverage.rpt {report_analysis_coverage -view VIEW}
    redirect -file annotated_parasitics.rpt {report_annotated_parasitics -view VIEW}
    redirect -file constraint_checks.rpt {check_timing -view VIEW}
} issue]} {
    puts stderr "PDAI_STAGE3_FAILED $issue"
    exit 1
}

set marker [open completed.txt w]
puts $marker $effort
close $marker
exit 0
