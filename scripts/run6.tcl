# ==============================================================================
# run6.tcl
# Run 6: signed (two's complement) PEs and 8 x 8 arrays.
#
#   Part A  results_run6_a_signed      signed PEs, 16 values, 4 ns, power from
#           activity: conventional with DSP, conventional with LUTs, and the
#           pipelined 3-bit PE.  Compare with the unsigned PEs of Run 4.
#   Part B  results_run6_b_signed_fast the signed LUT designs at 2.5 ns.
#   Part C  results_run6_c_8x8         8 x 8 arrays, 8 values per PE, 4 ns,
#           power from activity: DSP, LUT multipliers, pipelined 3-bit PE.
#   Part D  results_run6_d_8x8_fast    the two LUT-based 8 x 8 arrays at 2.5 ns.
#
# 8 x 8 arrays use 8 values per PE: with 16 values the pipelined array would
# need about 113,000 of the 117,120 LUTs and could not be routed.
#
# Run in the Vivado Tcl Console (no project open):
#     cd <path-to>/bitlevel-mac-pe
#     source scripts/run6.tcl
# Stop / continue as in Run 5.  At the end all results are in ONE file:
#     results_run6_all.csv          <- send this file
# Expected time: 4 to 7 hours.  Keep the PC from going to sleep.
# ==============================================================================

set RUN6_ROOT [file normalize [file join [file dirname [info script]] ..]]

set RUN6 {
    {A results_run6_a_signed      "signed PEs, 16 values, 4 ns, power from activity"
       {N 16 PERIOD_NS 4.000 DO_SAIF 1 RUN_PE 1 RUN_ARRAY 0
        PE_SELECT {conv_dsp_s conv_lut_s prop_g3p_s}}}
    {B results_run6_b_signed_fast "signed LUT-based PEs, 16 values, 2.5 ns"
       {N 16 PERIOD_NS 2.500 DO_SAIF 0 RUN_PE 1 RUN_ARRAY 0
        PE_SELECT {conv_lut_s prop_g3p_s}}}
    {C results_run6_c_8x8         "8 x 8 arrays, 8 values, 4 ns, power from activity"
       {N 8 PERIOD_NS 4.000 DO_SAIF 1 RUN_PE 0 RUN_ARRAY 1 ARRAY_R 8 ARRAY_C 8
        IMPL_MAX_LUTS 100000 ARRAY_VARIANTS {conv_dsp conv_lut prop_g3p}}}
    {D results_run6_d_8x8_fast    "8 x 8 arrays, 8 values, 2.5 ns"
       {N 8 PERIOD_NS 2.500 DO_SAIF 0 RUN_PE 0 RUN_ARRAY 1 ARRAY_R 8 ARRAY_C 8
        IMPL_MAX_LUTS 100000 ARRAY_VARIANTS {conv_lut prop_g3p}}}
}

set run6_stopped ""
foreach cfg $RUN6 {
    lassign $cfg tag dir descr ov
    puts "\n\n##############################################################"
    puts "# RUN 6, PART $tag of A-D : $descr"
    puts "##############################################################"
    set ::OVERRIDE [concat $ov [list RESULT_DIR $dir]]
    set aborted ""
    set rc [catch {source [file join $RUN6_ROOT scripts run_impl.tcl]} msg]
    unset -nocomplain ::OVERRIDE
    if {$rc} {
        puts "ERROR in part $tag: [lindex [split $msg \n] 0]"
        set run6_stopped "error in part $tag"
        break
    }
    if {$aborted ne ""} {
        set run6_stopped "$aborted (part $tag)"
        break
    }
}

# collect every part's results.csv into one file, with the part letter first
set all [file join $RUN6_ROOT results_run6_all.csv]
set fo [open $all w]
set header_done 0
foreach cfg $RUN6 {
    lassign $cfg tag dir descr ov
    set f [file join $RUN6_ROOT $dir results.csv]
    if {![file exists $f]} { continue }
    set fi [open $f r]
    set lines [split [string trim [read $fi]] \n]
    close $fi
    if {!$header_done} { puts $fo "part,[lindex $lines 0]"; set header_done 1 }
    foreach l [lrange $lines 1 end] {
        if {[string trim $l] ne ""} { puts $fo "$tag,$l" }
    }
}
close $fo

puts "\n\n##############################################################"
if {$run6_stopped ne ""} {
    puts "# RUN 6 STOPPED EARLY: $run6_stopped"
    puts "# Run  source scripts/run6.tcl  again to continue."
    puts "# The parts finished so far are in results_run6_all.csv"
} else {
    puts "# RUN 6 FINISHED (parts A to D).  The script has ended."
}
puts "# Send: results_run6_all.csv"
puts "##############################################################"
