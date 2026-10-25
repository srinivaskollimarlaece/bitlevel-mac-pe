# ==============================================================================
# run_impl.tcl
# Out-of-context synthesis and implementation of every PE variant (and of a
# small systolic array) on the XCZU5EV, with one results table at the end.
#
# Run in the Vivado Tcl Console (no project open):
#     cd <path-to>/bitlevel-mac-pe
#     source scripts/run_impl.tcl
#
# The script builds a fixed list of designs, one after another, and then ends.
# Every design prints the same sequence of Vivado messages, so the console
# looks repetitive.  The line "DESIGN 3 of 11" shows where it is.
#
# It can be stopped and continued:
#   - Each finished design is written to results/results.csv at once.
#   - When started again, designs already in results.csv are skipped.
#   - To stop after the current design: create an empty file named STOP.txt in
#     the pack folder.  To stop at once: close Vivado.
#
# Output:
#     results/results.csv          one line per design
#     results/reports/<name>_*.rpt utilisation, timing and power reports
# For the reruns at other sizes and clock periods use scripts/run_sweep.tcl.
# ==============================================================================

# ------------------------------- settings -------------------------------------
set PART          "xczu5ev-sfvc784-1-e" ;# device, package, speed grade
set PERIOD_NS     4.000                 ;# clock period: 4 ns = 250 MHz (base paper)
set DO_IMPL       1                     ;# 1 = synthesis + place and route, 0 = synthesis only (fast)
set RUN_PE        1                     ;# 1 = run every PE variant
set RUN_ARRAY     1                     ;# 1 = also run the systolic array
set ARRAY_R       3                     ;# rows of the array
set ARRAY_C       3                     ;# columns of the array
set N             8                     ;# values per vector
set K             8                     ;# word length in bits
set TW            8                     ;# extra accumulator bits
set RESUME        1                     ;# 1 = skip designs already finished in results.csv
set IMPL_MAX_LUTS 60000                 ;# above this size a design is synthesised only:
                                        ;# place and route of a nearly full device takes hours
set THREADS       8                     ;# processor threads Vivado may use
set PE_SELECT     {}                    ;# names of the PE variants to run, {} = all of them
set DO_SAIF       0                     ;# 1 = after routing, simulate the routed netlist with
                                        ;#     random data and re-estimate power from that activity
set SAIF_CYCLES   2000                  ;# clock cycles simulated for the activity file
set WRITE_DCP     0                     ;# 1 = save the routed design (.dcp) and extra reports
                                        ;#     for thesis figures (scripts/make_figures.tcl)

set RESULT_DIR    results               ;# output folder inside the pack

# name          CORE  G  extra synth_design options   description   [PIPE] [SIGNED]
# PIPE (optional, default 0) = 1 adds the extra pipeline register in the table
# stage of the CORE 2 designs (see rtl/mac_lut.v).
# SIGNED (optional, default 0) = 1 gives two's complement operands (CORE 0, 2).
set VARIANTS {
    {conv_dsp      0   4  {}             "Conventional MAC - DSP blocks forced"}
    {conv_lut      0   4  {-max_dsp 0}   "Conventional MAC - LUT multipliers"}
    {base_pure     1   4  {}             "Base paper: pure digital"}
    {base_swapac   2   4  {}             "Base paper: Swap A&C (G = 4)"}
    {base_swapall  3   4  {}             "Base paper: Swap All (G = 4)"}
    {prop_g3       2   3  {}             "Proposed: G = 3"}
    {prop_g2       2   2  {}             "Proposed: G = 2"}
    {prop_bram     4   4  {}             "Proposed: block RAM tables (G = 4)"}
    {prop_g3p      2   3  {}             "Proposed: G = 3 with pipelined Stage 1" 1}
    {base_swapall_hier 3 4 {-flatten_hierarchy none} "Base paper: Swap All, hierarchy kept (no optimisation across ROMs)"}
    {conv_dsp_s    0   4  {}             "Conventional MAC - DSP blocks - signed" 0 1}
    {conv_lut_s    0   4  {-max_dsp 0}   "Conventional MAC - LUT multipliers - signed" 0 1}
    {prop_g3p_s    2   3  {}             "Proposed: G = 3, pipelined Stage 1 - signed" 1 1}
}
# PE variants that are also built as an ARRAY_R x ARRAY_C array, in this order
set ARRAY_VARIANTS {conv_lut prop_g3 base_swapall}

# Settings handed over by scripts/run_sweep.tcl replace the ones above.
if {[info exists ::OVERRIDE]} {
    dict for {ovk ovv} $::OVERRIDE { set $ovk $ovv }
}

# ------------------------------- set-up ---------------------------------------
set ROOT [file normalize [file join [file dirname [info script]] ..]]
set OUT  [file join $ROOT $RESULT_DIR]
set RPT  [file join $OUT reports]
set STOPFILE [file join $ROOT STOP.txt]
file mkdir $RPT

catch {close_sim}
catch {close_design}
catch {close_project}
catch {set_param general.maxThreads $THREADS}

if {[llength [get_parts -quiet $PART]] == 0} {
    puts "ERROR: part $PART is not available in this Vivado installation."
    puts "       XCZU5EV parts found: [get_parts -quiet xczu5ev*]"
    puts "       Edit the PART line at the top of this script, or install the"
    puts "       Zynq UltraScale+ MPSoC device family."
    error "part not found"
}

# clock constraint with the period chosen above
set XDC [file join $OUT clock.xdc]
set fh [open $XDC w]
puts $fh "create_clock -name clk -period $PERIOD_NS \[get_ports clk\]"
close $fh

set CSV [file join $OUT results.csv]
set COLS {variant description top stage CLB_LUTs LUT_as_logic LUT_as_memory FFs_design FFs_wrapper FFs_net CARRY8 F7_muxes F8_muxes DSPs RAMB18 RAMB36 period_ns WNS_ns Fmax_MHz logic_levels WHS_ns power_total_W power_dynamic_W power_static_W saif_dynamic_W saif_total_W saif_nets_matched saif_status runtime_s status}

# ------------------------------- helpers --------------------------------------
proc now {} { return [clock format [clock seconds] -format "%H:%M:%S"] }

proc say {msg} { puts "\[[now]\] $msg" }

# value of one row of the utilisation report, for example "CLB LUTs"
proc util_get {txt name} {
    set re [format {^\|\s*%s\*?\s*\|\s*([0-9.]+)} $name]
    if {[regexp -line -- $re $txt -> v]} { return $v }
    return "NA"
}

# value of one row of the power report, for example "Dynamic (W)"
proc power_get {txt name} {
    set name [string map {( \\( ) \\)} $name]
    set re [format {^\|\s*%s\s*\|\s*([0-9.]+)} $name]
    if {[regexp -line -- $re $txt -> v]} { return $v }
    return "NA"
}

proc save_text {path txt} {
    set fh [open $path w]
    puts $fh $txt
    close $fh
}

# split one CSV line, respecting "quoted, fields"
proc csv_split {line} {
    set out {}
    set cur ""
    set inq 0
    foreach ch [split $line ""] {
        if {$ch eq "\""} {
            set inq [expr {!$inq}]
        } elseif {$ch eq "," && !$inq} {
            lappend out $cur
            set cur ""
        } else {
            append cur $ch
        }
    }
    lappend out $cur
    return $out
}

proc csv_line {row} {
    global COLS
    set vals {}
    foreach c $COLS {
        set v [expr {[dict exists $row $c] ? [dict get $row $c] : ""}]
        lappend vals [string map {"," " -" "\"" "'" "\n" " "} $v]
    }
    return [join $vals ","]
}

proc csv_append {row} {
    global CSV
    set fh [open $CSV a]
    puts $fh [csv_line $row]
    close $fh
}

# full path of a Vivado simulator program (xvlog, xelab, xsim)
proc tool_exe {name} {
    set exe [file join $::env(XILINX_VIVADO) bin $name]
    if {$::tcl_platform(platform) eq "windows"} { append exe .bat }
    return $exe
}

# Power from simulated activity.  The routed design is written out as a
# simulation netlist, simulated with random data in xsim (tb/tb_power_*.v),
# and the recorded activity (SAIF file) is read back into the routed design.
# Returns a dict with the saif_* columns.
proc run_saif {name top generics} {
    global ROOT RPT OUT PERIOD_NS SAIF_CYCLES
    set res [dict create saif_dynamic_W NA saif_total_W NA saif_nets_matched NA saif_status ""]
    set dir [file join $OUT saif $name]
    catch {file delete -force $dir}
    file mkdir $dir

    if {$top eq "pe_wrap"} {
        set tb tb_power_pe;    set keep {N K TW}
    } else {
        set tb tb_power_array; set keep {R C N K TW}
    }
    # a one-line top module sets the testbench parameters (this avoids passing
    # "name=value" arguments through the Windows batch files of the simulator)
    set plist {}
    foreach g $generics {
        lassign [split $g =] k v
        if {[lsearch -exact $keep $k] >= 0} { lappend plist ".$k\($v\)" }
    }
    lappend plist ".PERIOD_PS\([expr {round($PERIOD_NS * 1000)}]\)"
    set fh [open [file join $dir tb_top.v] w]
    puts $fh "`timescale 1ns/1ps"
    puts $fh "module tb_top; $tb #([join $plist {, }]) u (); endmodule"
    close $fh
    set glbl [file join $::env(XILINX_VIVADO) data verilog src glbl.v]
    set tbv  [file join $ROOT tb $tb.v]

    say "$name : power step 1 of 3, writing the simulation netlist"
    write_verilog -mode funcsim -force [file join $dir netlist.v]

    # simulator script: skip the reset, then record SAIF_CYCLES clock cycles
    set fh [open [file join $dir saif.tcl] w]
    puts $fh "run [expr {40 * $PERIOD_NS}] ns"
    puts $fh "open_saif activity.saif"
    puts $fh "log_saif \[get_objects -r /tb_top/u/dut/*\]"
    puts $fh "run [expr {$SAIF_CYCLES * $PERIOD_NS}] ns"
    puts $fh "close_saif"
    puts $fh "quit"
    close $fh

    say "$name : power step 2 of 3, simulating $SAIF_CYCLES cycles of random data (xsim)"
    set here [pwd]
    cd $dir
    set rc [catch {
        # every step reads "quit" as its input, so a simulator that stops at an
        # error ends at once instead of waiting for someone to type at its prompt
        exec -ignorestderr [tool_exe xvlog] -work work netlist.v $glbl $tbv tb_top.v << "quit\n" >& xvlog.log
        exec -ignorestderr [tool_exe xelab] -debug typical -L unisims_ver -L secureip -timescale 1ns/1ps \
            -s snap work.tb_top work.glbl << "quit\n" >& xelab.log
        exec -ignorestderr [tool_exe xsim] snap -onerror quit -tclbatch saif.tcl << "quit\n" >& xsim.log
    } msg]
    cd $here
    set saif [file join $dir activity.saif]
    if {$rc || ![file exists $saif]} {
        set first [lindex [split $msg \n] 0]
        say "$name : power from activity FAILED ($first).  See the logs in $dir"
        dict set res saif_status "failed: $first"
        return $res
    }

    say "$name : power step 3 of 3, reading the activity into Vivado"
    read_saif -strip_path tb_top/u/dut $saif
    set pwr [report_power -return_string]
    save_text [file join $RPT ${name}_power_saif.rpt] $pwr
    dict set res saif_dynamic_W [power_get $pwr "Dynamic (W)"]
    dict set res saif_total_W   [power_get $pwr "Total On-Chip Power (W)"]
    if {[regexp -line {Design Nets Matched\s*\|\s*([^|]*?)\s*\|} $pwr -> m]} {
        dict set res saif_nets_matched $m
    }
    dict set res saif_status "ok"
    # the netlist is large and no longer needed
    catch {file delete [file join $dir netlist.v]}
    catch {file delete -force [file join $dir xsim.dir]}
    return $res
}

# synthesise (and implement) one design and return its results
proc run_one {name descr top generics synth_extra wrap_ffs} {
    global PART PERIOD_NS DO_IMPL ROOT RPT XDC IMPL_MAX_LUTS DO_SAIF WRITE_DCP OUT
    set t0 [clock seconds]

    catch {close_design}
    catch {close_project}
    read_verilog [lsort [glob -directory [file join $ROOT rtl] *.v]]
    read_xdc $XDC

    say "$name : step 1 of 4, synthesis"
    set cmd [list synth_design -top $top -part $PART -mode out_of_context]
    foreach g $generics { lappend cmd -generic $g }
    foreach x $synth_extra { lappend cmd $x }
    {*}$cmd
    set stage "synth"
    set status "ok"

    set luts_synth [util_get [report_utilization -return_string] "CLB LUTs"]
    say "$name : synthesis done, $luts_synth LUTs"

    if {$DO_IMPL} {
        if {[string is integer -strict $luts_synth] && $luts_synth > $IMPL_MAX_LUTS} {
            say "$name : more than $IMPL_MAX_LUTS LUTs, place and route skipped (see IMPL_MAX_LUTS)"
            set stage "synth_only_large"
        } else {
            say "$name : step 2 of 4, opt_design"
            opt_design
            say "$name : step 3 of 4, place_design"
            place_design
            say "$name : step 4 of 4, route_design"
            route_design
            set stage "impl"
        }
    }

    # reports
    set util [report_utilization -return_string]
    save_text [file join $RPT ${name}_utilization.rpt] $util
    set pwr [report_power -return_string]
    save_text [file join $RPT ${name}_power.rpt] $pwr
    catch {report_timing_summary -max_paths 5 -file [file join $RPT ${name}_timing.rpt]}

    # routed design and extra reports for the thesis figures
    if {$WRITE_DCP && $stage eq "impl"} {
        set dcpdir [file join $OUT checkpoints]
        file mkdir $dcpdir
        say "$name : saving the routed design for figures"
        catch {write_checkpoint -force [file join $dcpdir ${name}_routed.dcp]}
        catch {report_utilization -hierarchical -hierarchical_depth 4 -file [file join $RPT ${name}_utilization_hier.rpt]}
        catch {report_timing -max_paths 10 -nworst 1 -input_pins -file [file join $RPT ${name}_timing_paths.rpt]}
        catch {report_design_analysis -logic_level_distribution -file [file join $RPT ${name}_logic_levels.rpt]}
        catch {report_design_analysis -congestion -file [file join $RPT ${name}_congestion.rpt]}
        catch {report_route_status -file [file join $RPT ${name}_route_status.rpt]}
        catch {report_clock_utilization -file [file join $RPT ${name}_clock_utilization.rpt]}
        catch {report_drc -file [file join $RPT ${name}_drc.rpt]}
    }

    # timing: worst setup and hold slack
    set wns "NA"; set levels "NA"; set whs "NA"; set fmax "NA"
    set p [get_timing_paths -quiet -setup -max_paths 1 -nworst 1]
    if {[llength $p] > 0} {
        set wns    [get_property SLACK $p]
        set levels [get_property LOGIC_LEVELS $p]
        if {[string is double -strict $wns] && ($PERIOD_NS - $wns) > 0} {
            set fmax [format %.1f [expr {1000.0 / ($PERIOD_NS - $wns)}]]
        }
    }
    set h [get_timing_paths -quiet -hold -max_paths 1 -nworst 1]
    if {[llength $h] > 0} { set whs [get_property SLACK $h] }

    # power from simulated activity (routed designs only)
    set saif [dict create saif_dynamic_W NA saif_total_W NA saif_nets_matched NA saif_status "not run"]
    if {$DO_SAIF && $stage eq "impl"} {
        if {[catch {run_saif $name $top $generics} sres]} {
            set first [lindex [split $sres \n] 0]
            if {[regexp -nocase {cancel|interrupt} $sres]} { error $sres }
            say "$name : power from activity FAILED ($first)"
            dict set saif saif_status "failed: $first"
        } else {
            set saif $sres
        }
    }

    set ffs [util_get $util "CLB Registers"]
    set ffs_net "NA"
    if {[string is integer -strict $ffs]} { set ffs_net [expr {$ffs - $wrap_ffs}] }

    return [dict create \
        variant $name description $descr top $top stage $stage \
        CLB_LUTs       [util_get $util "CLB LUTs"] \
        LUT_as_logic   [util_get $util "LUT as Logic"] \
        LUT_as_memory  [util_get $util "LUT as Memory"] \
        FFs_design     $ffs \
        FFs_wrapper    $wrap_ffs \
        FFs_net        $ffs_net \
        CARRY8         [util_get $util "CARRY8"] \
        F7_muxes       [util_get $util "F7 Muxes"] \
        F8_muxes       [util_get $util "F8 Muxes"] \
        DSPs           [util_get $util "DSPs"] \
        RAMB18         [util_get $util "RAMB18"] \
        RAMB36         [util_get $util "RAMB36/FIFO"] \
        period_ns      $PERIOD_NS \
        WNS_ns         $wns \
        Fmax_MHz       $fmax \
        logic_levels   $levels \
        WHS_ns         $whs \
        power_total_W   [power_get $pwr "Total On-Chip Power (W)"] \
        power_dynamic_W [power_get $pwr "Dynamic (W)"] \
        power_static_W  [power_get $pwr "Device Static (W)"] \
        saif_dynamic_W    [dict get $saif saif_dynamic_W] \
        saif_total_W      [dict get $saif saif_total_W] \
        saif_nets_matched [dict get $saif saif_nets_matched] \
        saif_status       [dict get $saif saif_status] \
        runtime_s      [expr {[clock seconds] - $t0}] \
        status         $status]
}

# ------------------------------- job list -------------------------------------
# each job: name descr top generics synth_extra wrap_ffs
set JOBS {}
if {$RUN_PE} {
    set wrap_ffs [expr {2*$N*$K + 4}]
    foreach v $VARIANTS {
        lassign $v name core g extra descr pipe sgn
        if {$pipe eq ""} { set pipe 0 }
        if {$sgn eq ""}  { set sgn 0 }
        if {[llength $PE_SELECT] > 0 && [lsearch -exact $PE_SELECT $name] < 0} { continue }
        lappend JOBS [list "pe_$name" "PE - $descr" pe_wrap \
                          [list N=$N K=$K TW=$TW CORE=$core G=$g PIPE=$pipe SIGNED=$sgn] $extra $wrap_ffs]
    }
}
if {$RUN_ARRAY} {
    set wrap_ffs [expr {($ARRAY_R + $ARRAY_C)*$N*$K + 4}]
    foreach want $ARRAY_VARIANTS {
        foreach v $VARIANTS {
            lassign $v name core g extra descr pipe sgn
            if {$pipe eq ""} { set pipe 0 }
            if {$sgn eq ""}  { set sgn 0 }
            if {$name ne $want} { continue }
            lappend JOBS [list "array${ARRAY_R}x${ARRAY_C}_$name" "${ARRAY_R} x ${ARRAY_C} array - $descr" array_wrap \
                              [list N=$N K=$K TW=$TW CORE=$core G=$g PIPE=$pipe SIGNED=$sgn R=$ARRAY_R C=$ARRAY_C] $extra $wrap_ffs]
        }
    }
}

# ------------------------------- resume ---------------------------------------
# rows of an earlier run: keep the finished ones
array unset DONE          ;# forget the table of any earlier run in this Vivado session
array set DONE {}
set kept {}
if {$RESUME && [file exists $CSV]} {
    set fh [open $CSV r]
    set lines [split [read $fh] \n]
    close $fh
    foreach line [lrange $lines 1 end] {
        if {[string trim $line] eq ""} { continue }
        set f [csv_split $line]
        set row [dict create]
        set i 0
        foreach c $COLS {
            dict set row $c [lindex $f $i]
            incr i
        }
        set st  [dict get $row status]
        set stg [dict get $row stage]
        set finished [expr {$st eq "ok" && ($stg eq "impl" || $stg eq "synth_only_large" || !$DO_IMPL)}]
        if {$finished} {
            set DONE([dict get $row variant]) $row
            lappend kept $row
        }
    }
}
set fh [open $CSV w]
puts $fh [join $COLS ","]
foreach row $kept { puts $fh [csv_line $row] }
close $fh

# ------------------------------- runs -----------------------------------------
set ALL {}
set total [llength $JOBS]
set idx 0
set aborted ""
catch {file delete -force $STOPFILE}

foreach job $JOBS {
    lassign $job name descr top generics extra wrap_ffs
    incr idx
    puts "\n=============================================================="
    puts " DESIGN $idx of $total : $name"
    puts " $descr   (top = $top, N = $N, K = $K, clock $PERIOD_NS ns)"
    puts "=============================================================="

    if {[info exists DONE($name)]} {
        say "$name : already finished in results.csv, skipped"
        lappend ALL $DONE($name)
        continue
    }
    if {[file exists $STOPFILE]} {
        set aborted "STOP.txt found"
        break
    }

    if {[catch {run_one $name $descr $top $generics $extra $wrap_ffs} res]} {
        set first [lindex [split $res \n] 0]
        puts "ERROR in $name: $first"
        if {[regexp -nocase {cancel|interrupt} $res]} {
            set aborted "cancelled by the user during $name"
            break
        }
        set res [dict create variant $name description $descr top $top status "FAILED: $first"]
    } else {
        say "$name : finished in [dict get $res runtime_s] s"
    }
    csv_append $res
    lappend ALL $res
}

catch {close_design}
catch {close_project}

# ------------------------------- summary --------------------------------------
puts "\n\n================================ SUMMARY ================================"
puts [format "%-26s %8s %8s %6s %7s %8s %9s %9s %9s  %s" design LUTs FFs DSPs RAMB18 WNS_ns Fmax_MHz dyn_W saif_dyn_W status]
foreach r $ALL {
    set g {}
    foreach c {variant CLB_LUTs FFs_net DSPs RAMB18 WNS_ns Fmax_MHz power_dynamic_W saif_dynamic_W} {
        set v [expr {[dict exists $r $c] ? [dict get $r $c] : "-"}]
        if {$v eq ""} { set v "-" }
        lappend g $v
    }
    set st [expr {[dict exists $r status] ? [dict get $r status] : "-"}]
    if {$st eq "ok" && [dict exists $r stage] && [dict get $r stage] ne "impl"} { set st "ok ([dict get $r stage])" }
    lappend g $st
    puts [format "%-26s %8s %8s %6s %7s %8s %9s %9s %9s  %s" {*}$g]
}
puts "\nFFs = flip-flops of the design without the input registers of the timing wrapper."
puts "dyn_W = Vivado's estimate without activity; saif_dyn_W = from simulated activity (DO_SAIF = 1)."
puts "Results table : $CSV"
puts "Reports       : $RPT"
if {$aborted ne ""} {
    puts "\nSTOPPED EARLY ($aborted): [llength $ALL] of $total designs are in the table."
    puts "Run the script again to continue with the remaining designs."
} else {
    puts "\nALL $total DESIGNS PROCESSED.  The script has ended."
}
