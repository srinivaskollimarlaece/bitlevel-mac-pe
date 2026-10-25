# ==============================================================================
# run5.tcl
# Run 5: the checks asked for by the journal-suitability review.
# (Run 6, scripts/run6.tcl, adds the signed PEs and the 8 x 8 arrays.)
#
#   Part A  results_run5_a_fast     16 values, 2.5 ns clock (400 MHz): is the
#           pipelined 3-bit PE's speed limit of about 400 MHz confirmed?
#   Part B  results_run5_b_hier16   16 values, 4 ns: Swap All with the design
#           hierarchy kept (no optimisation across the ROMs), to test whether
#           the base paper's 11,493 LUTs come from un-optimised ROMs.
#   Part C  results_run5_c_hier8    the same with 8 values.
#   Part D  results_run5_d_dsp3x3   3 x 3 array with DSP multipliers, 16 values,
#           with power from activity (the DSP baseline at array level).
#   Part E  results_run5_e_4x4      4 x 4 arrays: DSP, LUT multipliers and the
#           pipelined 3-bit PE, 16 values, power from activity.
#   Part F  results_run5_f_6x6      6 x 6 arrays, the same three designs.  The
#           largest part: it may take several hours.
#
# Run in the Vivado Tcl Console (no project open):
#     cd <path-to>/bitlevel-mac-pe
#     source scripts/run5.tcl
#
# The parts run in order of importance.  It can be stopped (Cancel, or an empty
# STOP.txt in the pack folder) and continues where it stopped when started
# again.  At the end every result is collected in ONE file:
#     results_run5_all.csv          <- send this file
# Keep the PC from going to sleep.  Expected time: 5 to 8 hours (overnight).
# ==============================================================================

set RUN5_ROOT [file normalize [file join [file dirname [info script]] ..]]

set RUN5 {
    {A results_run5_a_fast   "16 values, 2.5 ns clock, speed check"
       {N 16 PERIOD_NS 2.500 DO_SAIF 0 RUN_PE 1 RUN_ARRAY 0
        PE_SELECT {prop_g3p prop_g3 base_pure conv_lut}}}
    {B results_run5_b_hier16 "16 values, Swap All with hierarchy kept"
       {N 16 PERIOD_NS 4.000 DO_SAIF 0 RUN_PE 1 RUN_ARRAY 0
        PE_SELECT {base_swapall_hier}}}
    {C results_run5_c_hier8  "8 values, Swap All with hierarchy kept"
       {N 8 PERIOD_NS 4.000 DO_SAIF 0 RUN_PE 1 RUN_ARRAY 0
        PE_SELECT {base_swapall_hier}}}
    {D results_run5_d_dsp3x3 "3 x 3 array with DSP multipliers, power from activity"
       {N 16 PERIOD_NS 4.000 DO_SAIF 1 RUN_PE 0 RUN_ARRAY 1 ARRAY_R 3 ARRAY_C 3
        ARRAY_VARIANTS {conv_dsp}}}
    {E results_run5_e_4x4    "4 x 4 arrays, power from activity"
       {N 16 PERIOD_NS 4.000 DO_SAIF 1 RUN_PE 0 RUN_ARRAY 1 ARRAY_R 4 ARRAY_C 4
        ARRAY_VARIANTS {conv_dsp conv_lut prop_g3p}}}
    {F results_run5_f_6x6    "6 x 6 arrays, power from activity"
       {N 16 PERIOD_NS 4.000 DO_SAIF 1 RUN_PE 0 RUN_ARRAY 1 ARRAY_R 6 ARRAY_C 6
        IMPL_MAX_LUTS 95000 ARRAY_VARIANTS {conv_dsp conv_lut prop_g3p}}}
}

set run5_stopped ""
foreach cfg $RUN5 {
    lassign $cfg tag dir descr ov
    puts "\n\n##############################################################"
    puts "# RUN 5, PART $tag of A-F : $descr"
    puts "##############################################################"
    set ::OVERRIDE [concat $ov [list RESULT_DIR $dir]]
    set aborted ""
    set rc [catch {source [file join $RUN5_ROOT scripts run_impl.tcl]} msg]
    unset -nocomplain ::OVERRIDE
    if {$rc} {
        puts "ERROR in part $tag: [lindex [split $msg \n] 0]"
        set run5_stopped "error in part $tag"
        break
    }
    if {$aborted ne ""} {
        set run5_stopped "$aborted (part $tag)"
        break
    }
}

# collect every part's results.csv into one file, with the part letter first
set all [file join $RUN5_ROOT results_run5_all.csv]
set fo [open $all w]
set header_done 0
foreach cfg $RUN5 {
    lassign $cfg tag dir descr ov
    set f [file join $RUN5_ROOT $dir results.csv]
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
if {$run5_stopped ne ""} {
    puts "# RUN 5 STOPPED EARLY: $run5_stopped"
    puts "# Run  source scripts/run5.tcl  again to continue."
    puts "# The parts finished so far are in results_run5_all.csv"
} else {
    puts "# RUN 5 FINISHED (parts A to F).  The script has ended."
}
puts "# Send: results_run5_all.csv"
puts "##############################################################"
