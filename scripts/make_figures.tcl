# ==============================================================================
# make_figures.tcl
# Builds the two designs used for the thesis figures and keeps them open:
#     pe_prop_g3p          one pipelined 3-bit PE, 16 values, 4 ns
#     array3x3_prop_g3p    3 x 3 array of them, 16 values, 4 ns
# with power from activity, the routed designs saved as .dcp files and extra
# reports (hierarchical utilisation, 10 worst paths, logic-level
# distribution, congestion, route status, clock utilisation, DRC).
#
# Run in the Vivado Tcl Console (Vivado window, no project open):
#     cd <path-to>/bitlevel-mac-pe
#     source scripts/make_figures.tcl
# About 20 to 30 minutes.  At the end the 3 x 3 array opens in the GUI with
# its nine PEs in nine colours and the slowest path in red.
# Output: results_figures/  (results.csv, reports/, checkpoints/, saif/)
# ==============================================================================

set FIG_ROOT [file normalize [file join [file dirname [info script]] ..]]
set ::OVERRIDE {N 16 PERIOD_NS 4.000 DO_SAIF 1 WRITE_DCP 1 RESULT_DIR results_figures
                RUN_PE 1 PE_SELECT {prop_g3p}
                RUN_ARRAY 1 ARRAY_R 3 ARRAY_C 3 ARRAY_VARIANTS {prop_g3p}}
set aborted ""
set rc [catch {source [file join $FIG_ROOT scripts run_impl.tcl]} msg]
unset -nocomplain ::OVERRIDE
if {$rc} { puts "ERROR: [lindex [split $msg \n] 0]"; return }

set dcp [file join $FIG_ROOT results_figures checkpoints array3x3_prop_g3p_routed.dcp]
if {![file exists $dcp]} {
    puts "The routed array was not saved; see the messages above."
    return
}
catch {start_gui}
open_checkpoint $dcp
source [file join $FIG_ROOT scripts gui_highlight.tcl]
