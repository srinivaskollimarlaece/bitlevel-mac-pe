# ==============================================================================
# run_sim.tcl
# Runs every testbench in the Vivado simulator (xsim) and writes one summary.
#
# Run from a terminal (Vivado Tcl Shell on Windows):
#     cd <folder of this pack>
#     vivado -mode batch -source scripts/run_sim.tcl
#
# Output:
#     results/sim_results.txt      PASS or FAIL for every run
#     results/sim_logs/*.log       full simulator output of every run
# ==============================================================================

set PART "xczu5ev-sfvc784-1-e"

set ROOT [file normalize [file join [file dirname [info script]] ..]]
set WORK [file join $ROOT work]
set OUT  [file join $ROOT results]
set LOGS [file join $OUT sim_logs]
file mkdir $LOGS

if {[llength [get_parts -quiet $PART]] == 0} {
    puts "ERROR: part $PART is not available in this Vivado installation."
    puts "       XCZU5EV parts found: [get_parts -quiet xczu5ev*]"
    puts "       Edit the PART line at the top of this script."
    error "part not found"
}

# close anything left open by an earlier run
catch {close_sim}
catch {close_project}

create_project -force sim_proj [file join $WORK sim_proj] -part $PART
# Manual compile order: Vivado then does not start its background hierarchy
# refresh each time the top module changes.  On Windows that refresh can fail
# with "Spawn failed" when the top is changed several times in a row.
set_property source_mgmt_mode None [current_project]
add_files -norecurse [lsort [glob -directory [file join $ROOT rtl] *.v]]
add_files -fileset sim_1 -norecurse [lsort [glob -directory [file join $ROOT tb] *.v]]
set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]
set_property -name {xsim.simulate.log_all_signals} -value {false} -objects [get_filesets sim_1]

# launch the simulator, trying again if Vivado fails to start a process
proc launch_with_retry {} {
    set msg ""
    for {set attempt 1} {$attempt <= 5} {incr attempt} {
        if {![catch {launch_simulation} msg]} { return "" }
        puts "launch_simulation attempt $attempt failed: [lindex [split $msg \n] 0]"
        catch {close_sim}
        after 3000
    }
    return $msg
}

set SIMDIR  [file join $WORK sim_proj sim_proj.sim sim_1 behav xsim]
set SIMLOG  [file join $SIMDIR simulate.log]
set VERDICT [file join $SIMDIR sim_verdict.txt]   ;# written by each testbench

# testbench            parameters      description
set RUNS {
    {tb_example        {}              "MAC units: worked example, every design must give 147"}
    {tb_mac            {}              "MAC units (8 designs): corner cases and 2,000 random vectors"}
    {tb_array_example  {}              "Array: 3 x 3 example of Fig. 3a"}
    {tb_array          {CORE=0 G=4}    "Array: conventional MAC"}
    {tb_array          {CORE=1 G=4}    "Array: base paper, pure digital"}
    {tb_array          {CORE=2 G=4}    "Array: base paper, Swap A&C"}
    {tb_array          {CORE=3 G=4}    "Array: base paper, Swap All"}
    {tb_array          {CORE=2 G=3}    "Array: proposed, G = 3"}
    {tb_array          {CORE=2 G=2}    "Array: proposed, G = 2"}
    {tb_array          {CORE=4 G=4}    "Array: block RAM tables"}
    {tb_array          {CORE=2 G=3 PIPE=1} "Array: proposed, G = 3, pipelined Stage 1"}
    {tb_mac_signed     {}              "MAC units, signed: corner cases and 2,000 random vectors"}
    {tb_array          {CORE=0 G=4 SIGNED=1} "Array: conventional MAC, signed"}
    {tb_array          {CORE=2 G=3 PIPE=1 SIGNED=1} "Array: proposed, G = 3, pipelined, signed"}
}

set SUMMARY {}
set idx 0
foreach run $RUNS {
    lassign $run top generics descr
    incr idx
    puts "\n=============================================================="
    puts " Simulation $idx : $top $generics : $descr"
    puts "=============================================================="
    set fs [get_filesets sim_1]
    set_property top $top $fs
    set_property top_lib xil_defaultlib $fs
    set_property generic $generics $fs
    catch {file delete -force $SIMLOG}      ;# never read the files of an earlier run
    catch {file delete -force $VERDICT}

    set verdict "FAIL (simulation did not run)"
    set keylines {}
    set msg [launch_with_retry]
    # Close the simulator first: Vivado finishes writing simulate.log only then.
    catch {close_sim}

    # 1. verdict file written by the testbench itself
    set vtxt ""
    if {[file exists $VERDICT]} {
        set fh [open $VERDICT r]
        set vtxt [string trim [read $fh]]
        close $fh
    }
    # 2. full simulator log, kept for reference
    set txt ""
    if {[file exists $SIMLOG]} {
        set fh [open $SIMLOG r]
        set txt [read $fh]
        close $fh
        catch {file copy -force $SIMLOG [file join $LOGS [format "%02d_%s.log" $idx $top]]}
    }

    if {$msg ne ""} {
        set verdict "FAIL (Vivado could not run it: [lindex [split $msg \n] 0])"
    } elseif {[string match "PASS*" $vtxt]} {
        set verdict "PASS"
        lappend keylines $vtxt
    } elseif {[string match "FAIL*" $vtxt]} {
        set verdict "FAIL"
        lappend keylines $vtxt
    } elseif {[regexp {FAIL|MISMATCH} $txt]} {
        set verdict "FAIL"
    } elseif {[regexp {PASS} $txt]} {
        set verdict "PASS"
    } else {
        set verdict "UNKNOWN (no verdict found: read the Tcl Console for this run)"
    }
    foreach line [split $txt \n] {
        if {[regexp {MISMATCH} $line]} { lappend keylines [string trim $line] }
    }
    lappend SUMMARY [list $idx $top $generics $descr $verdict $keylines]
}

catch {close_project}

set RES [file join $OUT sim_results.txt]
set fh [open $RES w]
set all_ok 1
puts "\n\n================================ SUMMARY ================================"
foreach s $SUMMARY {
    lassign $s idx top generics descr verdict keylines
    if {$verdict ne "PASS"} { set all_ok 0 }
    set line [format "%2d  %-18s %-13s %-55s %s" $idx $top $generics $descr $verdict]
    puts $line
    puts $fh $line
    foreach k $keylines { puts $fh "        $k" }
}
set final [expr {$all_ok ? "ALL SIMULATIONS PASS" : "NOT ALL SIMULATIONS PASSED: see the table above"}]
puts "\n$final"
puts $fh "\n$final"
close $fh
puts "Summary : $RES"
puts "Logs    : $LOGS"
