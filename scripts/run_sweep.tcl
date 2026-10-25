# ==============================================================================
# run_sweep.tcl
# Three reruns of the PE comparison, each into its own results folder:
#     results_n16   16 values per vector   (the paper's Table 3 is headed "16 MACs")
#     results_fast  tighter clock, 2.5 ns  (shows the real speed limit of each PE)
#     results_k4    4-bit words            (low-precision case)
#
# Run in the Vivado Tcl Console (no project open):
#     cd <path-to>/bitlevel-mac-pe
#     source scripts/run_sweep.tcl
#
# It uses scripts/run_impl.tcl for the work, so it shows "DESIGN n of m", can
# be stopped with Cancel or a STOP.txt file, and continues where it stopped
# when started again.  Keep the PC from going to sleep while it runs.
# ==============================================================================

set SWEEP_ROOT [file normalize [file join [file dirname [info script]] ..]]

# tag     description                                   settings that differ from run_impl.tcl
set SWEEP {
    {n16  "16 values per vector, 8-bit words, 4 ns clock"
          {N 16 RESULT_DIR results_n16 RUN_ARRAY 1 ARRAY_VARIANTS {conv_lut prop_g3 base_swapall}}}
    {fast "8 values per vector, 8-bit words, 2.5 ns clock"
          {PERIOD_NS 2.500 RESULT_DIR results_fast RUN_ARRAY 0}}
    {k4   "8 values per vector, 4-bit words, 4 ns clock"
          {K 4 RESULT_DIR results_k4 RUN_ARRAY 0}}
}

set sweep_n 0
set sweep_stopped ""
foreach cfg $SWEEP {
    lassign $cfg tag descr ov
    incr sweep_n
    puts "\n\n##############################################################"
    puts "# RERUN $sweep_n of [llength $SWEEP] : $tag : $descr"
    puts "##############################################################"
    set ::OVERRIDE $ov
    set aborted ""
    set rc [catch {source [file join $SWEEP_ROOT scripts run_impl.tcl]} msg]
    unset -nocomplain ::OVERRIDE
    if {$rc} {
        puts "ERROR in rerun $tag: [lindex [split $msg \n] 0]"
        set sweep_stopped "error in rerun $tag"
        break
    }
    if {$aborted ne ""} {
        set sweep_stopped "$aborted (rerun $tag)"
        break
    }
}

puts "\n\n##############################################################"
if {$sweep_stopped ne ""} {
    puts "# RERUNS STOPPED EARLY: $sweep_stopped"
    puts "# Run  source scripts/run_sweep.tcl  again to continue."
} else {
    puts "# ALL [llength $SWEEP] RERUNS FINISHED.  The script has ended."
}
puts "# Results: results_n16/results.csv, results_fast/results.csv, results_k4/results.csv"
puts "##############################################################"
