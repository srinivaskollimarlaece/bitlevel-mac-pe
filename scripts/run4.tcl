# ==============================================================================
# run4.tcl
# Run 4: the pipelined 3-bit PE, and power from simulated activity.
#
#   Part A  results_run4_n16       16 values per vector, 8-bit words, 4 ns clock.
#           Six PEs and three 3 x 3 arrays.  After place and route, each design
#           is simulated with random data and its power is re-estimated from
#           that activity (SAIF file).  Columns saif_dynamic_W and
#           saif_nets_matched in results.csv.
#   Part B  results_run4_n16_3ns   the same PEs with a 3 ns clock (333 MHz),
#           to find the real speed limit of the pipelined PE.  No power step.
#
# Run in the Vivado Tcl Console (no project open):
#     cd <path-to>/bitlevel-mac-pe
#     source scripts/run4.tcl
#
# It uses scripts/run_impl.tcl for the work, so it shows "DESIGN n of m", can
# be stopped with Cancel or a STOP.txt file, and continues where it stopped
# when started again.  Keep the PC from going to sleep while it runs.
# Expected time: about 2 to 3 hours in total.
# ==============================================================================

set RUN4_ROOT [file normalize [file join [file dirname [info script]] ..]]

set RUN4 {
    {A "16 values per vector, 4 ns clock, with power from activity"
       {N 16 PERIOD_NS 4.000 RESULT_DIR results_run4_n16 DO_SAIF 1
        PE_SELECT {conv_dsp conv_lut base_pure base_swapall prop_g3 prop_g3p}
        RUN_ARRAY 1 ARRAY_VARIANTS {conv_lut prop_g3 prop_g3p}}}
    {B "16 values per vector, 3 ns clock"
       {N 16 PERIOD_NS 3.000 RESULT_DIR results_run4_n16_3ns DO_SAIF 0
        PE_SELECT {conv_lut base_pure base_swapall prop_g3 prop_g3p}
        RUN_ARRAY 0}}
}

set run4_n 0
set run4_stopped ""
foreach cfg $RUN4 {
    lassign $cfg tag descr ov
    incr run4_n
    puts "\n\n##############################################################"
    puts "# RUN 4, PART $tag of A-B : $descr"
    puts "##############################################################"
    set ::OVERRIDE $ov
    set aborted ""
    set rc [catch {source [file join $RUN4_ROOT scripts run_impl.tcl]} msg]
    unset -nocomplain ::OVERRIDE
    if {$rc} {
        puts "ERROR in part $tag: [lindex [split $msg \n] 0]"
        set run4_stopped "error in part $tag"
        break
    }
    if {$aborted ne ""} {
        set run4_stopped "$aborted (part $tag)"
        break
    }
}

puts "\n\n##############################################################"
if {$run4_stopped ne ""} {
    puts "# RUN 4 STOPPED EARLY: $run4_stopped"
    puts "# Run  source scripts/run4.tcl  again to continue."
} else {
    puts "# RUN 4 FINISHED (parts A and B).  The script has ended."
}
puts "# Send: results_run4_n16/results.csv and results_run4_n16_3ns/results.csv"
puts "##############################################################"
