# ==============================================================================
# run7.tcl
# Run 7: the additional experiments asked for in the review (major revision).
#
#   Part A  results_run7/a_pe      PEs with 16 values of 8 bits at a 2.5 ns
#           constraint, three implementation strategies each:
#             - ablation: G = 2, 3, 4, each without and with the pipeline register
#             - equivalently pipelined baselines: conventional MAC with LUT
#               multipliers and with DSP blocks, pure digital PE, each without
#               and with one extra pipeline register (3-cycle latency like G3P)
#           For every run: post-synthesis and post-route resources (LUTs, FFs,
#           CARRY8, F7/F8 muxes, occupied CLBs), WNS, TNS, WHS, the critical
#           path (data-path, logic and routing delay, logic levels, start and
#           end point).  For strategy 1: power at a common 150 MHz clock from
#           simulated activity, with random data and with application data
#           (a sampled signal against fixed coefficients), and detailed
#           critical-path reports.
#   Part B  results_run7/b_fir     the complete 16-tap FIR filter (fir_top):
#           DSP, LUT multipliers, LUT multipliers pipelined, G3P.  Same reports;
#           power at 150 MHz from the real signal of the case study.
#   Part C  results_run7/c_map     technology mapping of ONE count table for
#           G = 2, 3, 4: cell list (LUT types, MUXF7/F8), LUT equations,
#           netlist and, when the GUI is open, a schematic (PDF).
#   Part D  results_run7/d_parts   cost of the building blocks (synthesis only):
#           one 8 x 8 LUT multiplier, the full multiplier array + adder tree,
#           one plane-pair count by adders (pure digital), one plane-pair count
#           by tables for G = 2, 3, 4.
#   Part E  results_run7/e_array   3 x 3 arrays of the pipelined baselines
#           (Conv-LUT-P, PD-P) at 4 ns, power at 150 MHz (random data).
#
# Run in the Vivado Tcl Console (Vivado 2023.2, the normal window, no project
# open):
#     cd C:/work/bitlevel-mac-pe
#     source scripts/run7.tcl
#
# Expected time: about 4 to 6 hours.  Keep the PC from going to sleep.
# It can be stopped (create an empty STOP.txt in the pack folder, or close
# Vivado) and continues where it stopped when started again.
#
# At the end, send the whole folder  results_run7  as one zip file.
# ==============================================================================

# ------------------------------- settings -------------------------------------
set PART        "xczu5ev-sfvc784-1-e"
set N           16
set K           8
set TW          8
set PERIOD_NS   2.500        ;# constraint for parts A and B (400 MHz)
set ARRAY_PERIOD_NS 4.000    ;# constraint for part E (as the arrays of the paper)
set POWER_NS    6.667        ;# common clock for power: 150 MHz, met by every design
set SAIF_CYCLES 2000
set THREADS     8
set RUN_PARTS   {A B C D E}  ;# remove letters to skip parts

# implementation strategies: name  opt  place  phys_opt  route
# (phys_opt "none" = not run).  Vivado is deterministic, so different directive
# sets are the usual way to obtain several independent placements and routes.
set STRATEGIES {
    {s1 Default  Default          none     Default}
    {s2 Explore  Explore          Explore  Explore}
    {s3 Default  ExtraTimingOpt   none     NoTimingRelaxation}
}

# PE designs of part A:  name  CORE  G  PIPE  synth-options  description
set PE_DESIGNS {
    {conv_dsp     0 4 0 {}            "Conventional, DSP blocks"}
    {conv_dsp_p   0 4 1 {}            "Conventional, DSP blocks, pipelined adder tree"}
    {conv_lut     0 4 0 {-max_dsp 0}  "Conventional, LUT multipliers"}
    {conv_lut_p   0 4 1 {-max_dsp 0}  "Conventional, LUT multipliers, pipelined adder tree"}
    {base_pure    1 4 0 {}            "Pure digital PE of Yang et al."}
    {base_pure_p  1 4 1 {}            "Pure digital PE, pipelined like G3P"}
    {prop_g2      2 2 0 {}            "Count tables G = 2"}
    {prop_g2p     2 2 1 {}            "Count tables G = 2, pipelined"}
    {prop_g3      2 3 0 {}            "Count tables G = 3"}
    {prop_g3p     2 3 1 {}            "Count tables G = 3, pipelined (proposed G3P)"}
    {prop_g4      2 4 0 {}            "Count tables G = 4 (Swap A&C of Yang et al.)"}
    {prop_g4p     2 4 1 {}            "Count tables G = 4, pipelined"}
}
# FIR filters of part B:  name  CORE  G  PIPE  synth-options  description
set FIR_DESIGNS {
    {fir_dsp      0 3 0 {}            "FIR, conventional MAC, DSP blocks"}
    {fir_lut      0 3 0 {-max_dsp 0}  "FIR, conventional MAC, LUT multipliers"}
    {fir_lut_p    0 3 1 {-max_dsp 0}  "FIR, conventional MAC, LUT multipliers, pipelined"}
    {fir_g3p      2 3 1 {}            "FIR, proposed G3P core"}
}
# arrays of part E:  name  CORE  G  PIPE  synth-options  description
set ARRAY_DESIGNS {
    {array3x3_conv_lut_p  0 4 1 {-max_dsp 0}  "3 x 3 array, Conv-LUT pipelined"}
    {array3x3_base_pure_p 1 4 1 {}            "3 x 3 array, pure digital pipelined"}
}

# ------------------------------- set-up ---------------------------------------
set ROOT [file normalize [file join [file dirname [info script]] ..]]
set OUT  [file join $ROOT results_run7]
set STOPFILE [file join $ROOT STOP.txt]
file mkdir $OUT
catch {close_sim -force}
catch {close_design}
catch {close_project}
catch {set_param general.maxThreads $THREADS}
if {[llength [get_parts -quiet $PART]] == 0} {
    puts "ERROR: part $PART is not installed (Zynq UltraScale+ MPSoC devices are needed)."
    error "part not found"
}

proc now {} { return [clock format [clock seconds] -format "%H:%M:%S"] }
proc say {msg} { puts "\[[now]\] $msg" }
proc save_text {path txt} { set fh [open $path w]; puts $fh $txt; close $fh }
proc util_get {txt name} {
    set re [format {^\|\s*%s\*?\s*\|\s*([0-9.]+)} $name]
    if {[regexp -line -- $re $txt -> v]} { return $v }
    return "NA"
}
proc power_get {txt name} {
    set name [string map {( \\( ) \\)} $name]
    set re [format {^\|\s*%s\s*\|\s*([0-9.]+)} $name]
    if {[regexp -line -- $re $txt -> v]} { return $v }
    return "NA"
}
proc prop {obj name} {
    if {[catch {get_property $name $obj} v]} { return "NA" }
    if {$v eq ""} { return "NA" }
    return $v
}
proc tool_exe {name} {
    set exe [file join $::env(XILINX_VIVADO) bin $name]
    if {$::tcl_platform(platform) eq "windows"} { append exe .bat }
    return $exe
}
proc write_xdc_file {path period} {
    set fh [open $path w]
    puts $fh "create_clock -name clk -period $period \[get_ports clk\]"
    close $fh
}

# ---- CSV with resume ----------------------------------------------------------
set COLS {part variant description strategy stage
          synth_LUTs synth_FFs synth_CARRY8 synth_F7 synth_F8 synth_WNS_ns
          LUTs LUT_logic LUT_memory FFs CARRY8 F7 F8 DSPs RAMB18 RAMB36 CLBs
          period_ns WNS_ns TNS_ns TNS_fail_endpoints WHS_ns est_Fmax_MHz met
          crit_datapath_ns crit_logic_ns crit_route_ns crit_levels crit_start crit_end
          vectorless_dyn_W_at_period
          p150_vectorless_dyn_W p150_random_dyn_W p150_random_total_W p150_random_matched
          p150_app_dyn_W p150_app_total_W p150_app_matched
          runtime_s status}
set CSV [file join $OUT results_run7.csv]
array set DONE {}
if {[file exists $CSV]} {
    set fh [open $CSV r]; set lines [split [read $fh] \n]; close $fh
    foreach l [lrange $lines 1 end] {
        set f [split $l ,]
        if {[llength $f] < 5} { continue }
        if {[lindex $f end] eq "ok"} { set DONE([lindex $f 1]/[lindex $f 3]) 1 }
    }
} else {
    set fh [open $CSV w]; puts $fh [join $COLS ,]; close $fh
}
proc csv_append {row} {
    global CSV COLS
    set vals {}
    foreach c $COLS {
        set v [expr {[dict exists $row $c] ? [dict get $row $c] : ""}]
        lappend vals [string map {"," ";" "\"" "'" "\n" " "} $v]
    }
    set fh [open $CSV a]; puts $fh [join $vals ,]; close $fh
}
proc check_stop {} {
    if {[file exists $::STOPFILE]} { error "STOP.txt found: stopped by the user" }
}

# ---- reports of the current design --------------------------------------------
proc collect_util {prefix} {
    set u [report_utilization -return_string]
    return [dict create \
        ${prefix}LUTs [util_get $u "CLB LUTs"] ${prefix}FFs [util_get $u "CLB Registers"] \
        ${prefix}CARRY8 [util_get $u "CARRY8"] ${prefix}F7 [util_get $u "F7 Muxes"] \
        ${prefix}F8 [util_get $u "F8 Muxes"] ${prefix}_util $u]
}
proc collect_timing {period} {
    set r [dict create WNS_ns NA TNS_ns NA TNS_fail_endpoints NA WHS_ns NA est_Fmax_MHz NA met NA \
           crit_datapath_ns NA crit_logic_ns NA crit_route_ns NA crit_levels NA crit_start NA crit_end NA]
    set ts [report_timing_summary -no_header -no_detailed_paths -return_string]
    if {[regexp {WNS\(ns\)\s+TNS\(ns\)[^\n]*\n[^\n]*\n\s*(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)} $ts -> wns tns tfe tte whs]} {
        dict set r WNS_ns $wns; dict set r TNS_ns $tns; dict set r TNS_fail_endpoints $tfe; dict set r WHS_ns $whs
    }
    set p [get_timing_paths -quiet -setup -max_paths 1 -nworst 1]
    if {[llength $p] > 0} {
        set s [prop $p SLACK]
        dict set r WNS_ns $s
        if {[string is double -strict $s]} {
            dict set r est_Fmax_MHz [format %.1f [expr {1000.0 / ($period - $s)}]]
            dict set r met [expr {$s >= 0 ? "yes" : "no"}]
        }
        dict set r crit_datapath_ns [prop $p DATAPATH_DELAY]
        dict set r crit_logic_ns    [prop $p DATAPATH_LOGIC_DELAY]
        dict set r crit_route_ns    [prop $p DATAPATH_NET_DELAY]
        dict set r crit_levels      [prop $p LOGIC_LEVELS]
        dict set r crit_start       [prop $p STARTPOINT_PIN]
        dict set r crit_end         [prop $p ENDPOINT_PIN]
    }
    return $r
}

# ---- power from simulated activity -------------------------------------------
# tb: tb_power_pe (random), tb_power_app (signal x fixed coefficients),
#     tb_power_fir (FIR filter), tb_power_array (random, arrays)
proc saif_power {name tb params} {
    global ROOT OUT POWER_NS SAIF_CYCLES
    set res [dict create dyn NA tot NA matched NA]
    set dir [file join $OUT saif ${name}_$tb]
    catch {file delete -force $dir}
    file mkdir $dir
    foreach f {x.hex h.hex xu.hex hu.hex} { catch {file copy -force [file join $ROOT fir $f] $dir} }
    set plist {}
    dict for {k v} $params { lappend plist ".$k\($v\)" }
    lappend plist ".PERIOD_PS\([expr {round($POWER_NS * 1000)}]\)"
    set fh [open [file join $dir tb_top.v] w]
    puts $fh "`timescale 1ns/1ps"
    puts $fh "module tb_top; $tb #([join $plist {, }]) u (); endmodule"
    close $fh
    write_verilog -mode funcsim -force [file join $dir netlist.v]
    set fh [open [file join $dir saif.tcl] w]
    puts $fh "run [expr {60 * $POWER_NS}] ns"
    puts $fh "open_saif activity.saif"
    puts $fh "log_saif \[get_objects -r /tb_top/u/dut/*\]"
    puts $fh "run [expr {$SAIF_CYCLES * $POWER_NS}] ns"
    puts $fh "close_saif"
    puts $fh "quit"
    close $fh
    set glbl [file join $::env(XILINX_VIVADO) data verilog src glbl.v]
    set tbv  [file join $ROOT tb $tb.v]
    set here [pwd]
    cd $dir
    set rc [catch {
        exec -ignorestderr [tool_exe xvlog] -work work netlist.v $glbl $tbv tb_top.v << "quit\n" >& xvlog.log
        exec -ignorestderr [tool_exe xelab] -debug typical -L unisims_ver -L secureip -timescale 1ns/1ps \
            -s snap work.tb_top work.glbl << "quit\n" >& xelab.log
        exec -ignorestderr [tool_exe xsim] snap -onerror quit -tclbatch saif.tcl << "quit\n" >& xsim.log
    } msg]
    cd $here
    set saif [file join $dir activity.saif]
    if {$rc || ![file exists $saif]} {
        say "$name : activity simulation $tb FAILED, see $dir"
        return $res
    }
    catch {reset_switching_activity -all}
    read_saif -strip_path tb_top/u/dut $saif
    set pwr [report_power -return_string]
    save_text [file join $OUT reports ${name}_power150_$tb.rpt] $pwr
    dict set res dyn [power_get $pwr "Dynamic (W)"]
    dict set res tot [power_get $pwr "Total On-Chip Power (W)"]
    if {[regexp -line {Design Nets Matched\s*\|\s*([^|]*?)\s*\|} $pwr -> m]} { dict set res matched $m }
    catch {file delete [file join $dir netlist.v]}
    catch {file delete -force [file join $dir xsim.dir]}
    return $res
}

# ---- one design: synthesis once, then every strategy ------------------------
# kind: pe | fir | array
proc run_design {partname kind name core g pipe extra descr period strategies} {
    global PART N K TW ROOT OUT POWER_NS DONE
    set rpt [file join $OUT reports]; file mkdir $rpt
    set dcp [file join $OUT dcp]; file mkdir $dcp
    set todo {}
    foreach s $strategies { if {![info exists DONE($name/[lindex $s 0])]} { lappend todo $s } }
    if {[llength $todo] == 0} { say "$name : already finished, skipped"; return }
    check_stop

    set xdc [file join $OUT clock_[string map {. p} $period].xdc]
    write_xdc_file $xdc $period
    switch $kind {
        pe    { set top pe_wrap;    set gen [list N=$N K=$K TW=$TW CORE=$core G=$g PIPE=$pipe SIGNED=0] }
        fir   { set top fir_top;    set gen [list N=$N K=$K CORE=$core G=$g PIPE=$pipe] }
        array { set top array_wrap; set gen [list R=3 C=3 N=$N K=$K TW=$TW CORE=$core G=$g PIPE=$pipe SIGNED=0] }
    }
    set t0 [clock seconds]
    say "$name : synthesis ($top, [join $gen { }])"
    catch {close_design}
    read_verilog [lsort [glob -directory [file join $ROOT rtl] *.v]]
    read_xdc $xdc
    set cmd [list synth_design -top $top -part $PART -mode out_of_context]
    foreach x $gen { lappend cmd -generic $x }
    foreach x $extra { lappend cmd $x }
    {*}$cmd
    set su [collect_util synth_]
    save_text [file join $rpt ${name}_synth_utilization.rpt] [dict get $su synth__util]
    catch {report_utilization -hierarchical -hierarchical_depth 8 -file [file join $rpt ${name}_synth_utilization_hier.rpt]}
    catch {report_timing_summary -max_paths 10 -file [file join $rpt ${name}_synth_timing.rpt]}
    set sp [get_timing_paths -quiet -setup -max_paths 1]
    set synth_wns [expr {[llength $sp] ? [prop $sp SLACK] : "NA"}]
    write_checkpoint -force [file join $dcp ${name}_synth.dcp]
    set tsyn [expr {[clock seconds] - $t0}]

    foreach s $todo {
        lassign $s sname od pd pod rd
        check_stop
        set t1 [clock seconds]
        say "$name : implementation, strategy $sname (opt $od, place $pd, phys_opt $pod, route $rd)"
        set row [dict create part $partname variant $name description $descr strategy $sname stage impl \
                 synth_LUTs [dict get $su synth_LUTs] synth_FFs [dict get $su synth_FFs] \
                 synth_CARRY8 [dict get $su synth_CARRY8] synth_F7 [dict get $su synth_F7] \
                 synth_F8 [dict get $su synth_F8] synth_WNS_ns $synth_wns period_ns $period status ok]
        if {[catch {
            catch {close_design}
            open_checkpoint [file join $dcp ${name}_synth.dcp]
            opt_design -directive $od
            place_design -directive $pd
            if {$pod ne "none"} { phys_opt_design -directive $pod }
            route_design -directive $rd
            set u [report_utilization -return_string]
            save_text [file join $rpt ${name}_${sname}_utilization.rpt] $u
            dict set row LUTs [util_get $u "CLB LUTs"]
            dict set row LUT_logic [util_get $u "LUT as Logic"]
            dict set row LUT_memory [util_get $u "LUT as Memory"]
            dict set row FFs [util_get $u "CLB Registers"]
            dict set row CARRY8 [util_get $u "CARRY8"]
            dict set row F7 [util_get $u "F7 Muxes"]
            dict set row F8 [util_get $u "F8 Muxes"]
            dict set row DSPs [util_get $u "DSPs"]
            dict set row RAMB18 [util_get $u "RAMB18"]
            dict set row RAMB36 [util_get $u "RAMB36/FIFO"]
            dict set row CLBs [util_get $u "CLB"]
            set row [dict merge $row [collect_timing $period]]
            catch {report_timing_summary -max_paths 10 -file [file join $rpt ${name}_${sname}_timing.rpt]}
            set pw [report_power -return_string]
            dict set row vectorless_dyn_W_at_period [power_get $pw "Dynamic (W)"]
            if {$sname eq "s1"} {
                catch {report_timing -max_paths 20 -nworst 1 -input_pins -file [file join $rpt ${name}_s1_critical_paths.rpt]}
                catch {report_design_analysis -logic_level_distribution -file [file join $rpt ${name}_s1_logic_levels.rpt]}
                catch {report_utilization -hierarchical -hierarchical_depth 8 -file [file join $rpt ${name}_s1_utilization_hier.rpt]}
                catch {write_checkpoint -force [file join $dcp ${name}_s1_routed.dcp]}
                # power at the common 150 MHz clock (met by every design)
                create_clock -name clk -period $POWER_NS [get_ports clk]
                set pv [report_power -return_string]
                dict set row p150_vectorless_dyn_W [power_get $pv "Dynamic (W)"]
                switch $kind {
                    pe {
                        say "$name : power at 150 MHz, random data"
                        set r1 [saif_power $name tb_power_pe [dict create N $N K $K TW $TW]]
                        say "$name : power at 150 MHz, application data"
                        set r2 [saif_power $name tb_power_app [dict create N $N K $K TW $TW SIGNED 0]]
                    }
                    fir {
                        say "$name : power at 150 MHz, FIR signal"
                        set r1 [dict create dyn NA tot NA matched NA]
                        set r2 [saif_power $name tb_power_fir [dict create]]
                    }
                    array {
                        say "$name : power at 150 MHz, random data"
                        set r1 [saif_power $name tb_power_array [dict create R 3 C 3 N $N K $K TW $TW]]
                        set r2 [dict create dyn NA tot NA matched NA]
                    }
                }
                dict set row p150_random_dyn_W [dict get $r1 dyn]
                dict set row p150_random_total_W [dict get $r1 tot]
                dict set row p150_random_matched [dict get $r1 matched]
                dict set row p150_app_dyn_W [dict get $r2 dyn]
                dict set row p150_app_total_W [dict get $r2 tot]
                dict set row p150_app_matched [dict get $r2 matched]
            }
        } msg]} {
            if {[regexp -nocase {cancel|interrupt|STOP.txt} $msg]} { error $msg }
            say "$name / $sname FAILED: [lindex [split $msg \n] 0]"
            dict set row status "FAILED: [lindex [split $msg \n] 0]"
        }
        dict set row runtime_s [expr {[clock seconds] - $t1 + ($sname eq [lindex [lindex $todo 0] 0] ? $tsyn : 0)}]
        csv_append $row
        say "$name / $sname : LUTs [expr {[dict exists $row LUTs] ? [dict get $row LUTs] : {-}}],\
             WNS [expr {[dict exists $row WNS_ns] ? [dict get $row WNS_ns] : {-}}] ns,\
             est. Fmax [expr {[dict exists $row est_Fmax_MHz] ? [dict get $row est_Fmax_MHz] : {-}}] MHz"
    }
    catch {close_design}
}

# ---- part C: technology mapping of one count table ---------------------------
proc run_map {} {
    global PART ROOT OUT
    set dir [file join $OUT c_map]; file mkdir $dir
    foreach g {2 3 4} {
        set cw [expr {$g == 4 ? 3 : 2}]
        if {[file exists [file join $dir table_G${g}_cells.txt]]} { continue }
        check_stop
        say "count table G = $g : synthesis"
        catch {close_design}
        read_verilog [file join $ROOT rtl count_rom.v]
        synth_design -top count_rom -part $PART -mode out_of_context -generic G=$g -generic CW=$cw
        set fh [open [file join $dir table_G${g}_cells.txt] w]
        puts $fh "Count table G = $g: [expr {2*$g}] address bits, $cw output bits"
        puts $fh "cell  type  INIT  inputs -> output"
        foreach c [lsort [get_cells -hierarchical -filter {IS_PRIMITIVE}]] {
            set ins {}
            foreach p [get_pins -quiet -of $c -filter {DIRECTION == IN}] {
                lappend ins "[get_property REF_PIN_NAME $p]=[get_nets -quiet -of $p]"
            }
            set outs {}
            foreach p [get_pins -quiet -of $c -filter {DIRECTION == OUT}] {
                lappend outs "[get_property REF_PIN_NAME $p]=[get_nets -quiet -of $p]"
            }
            puts $fh "$c  [get_property REF_NAME $c]  [prop $c INIT]  [join $ins { }] -> [join $outs { }]"
        }
        close $fh
        report_utilization -file [file join $dir table_G${g}_utilization.rpt]
        write_verilog -force -mode funcsim [file join $dir table_G${g}_netlist.v]
        # schematic as PDF: works only when Vivado runs with its window (GUI)
        if {[catch {
            show_schematic [get_cells -hierarchical -filter {IS_PRIMITIVE}]
            write_schematic -force -format pdf -orientation landscape [file join $dir table_G${g}_schematic.pdf]
        } m]} {
            puts "  (schematic not written: $m)"
        }
        catch {close_design}
    }
}

# ---- part D: building blocks, synthesis only ---------------------------------
proc run_parts {} {
    global PART ROOT OUT N K
    set dir [file join $OUT d_parts]; file mkdir $dir
    set csv [file join $dir parts.csv]
    if {![file exists $csv]} { set fh [open $csv w]; puts $fh "block,top,generics,options,LUTs,FFs,CARRY8,F7,F8,DSPs"; close $fh }
    set fh [open $csv r]; set have [read $fh]; close $fh
    set BLOCKS [list \
        [list mult_8x8_one      mac_conv [list N=1 K=$K PIPE=0 SIGNED=0]      {-max_dsp 0}] \
        [list conv_core_N16     mac_conv [list N=$N K=$K PIPE=0 SIGNED=0]     {-max_dsp 0}] \
        [list pure_pair_count   mac_pure [list N=$N K=1 PIPE=0]               {}] \
        [list table_pair_G2     mac_lut  [list N=$N K=1 G=2 PIPE=0 SIGNED=0]  {}] \
        [list table_pair_G3     mac_lut  [list N=$N K=1 G=3 PIPE=0 SIGNED=0]  {}] \
        [list table_pair_G4     mac_lut  [list N=$N K=1 G=4 PIPE=0 SIGNED=0]  {}] \
        [list pure_core_N16     mac_pure [list N=$N K=$K PIPE=0]              {}] \
        [list table_core_G2     mac_lut  [list N=$N K=$K G=2 PIPE=0 SIGNED=0] {}] \
        [list table_core_G3     mac_lut  [list N=$N K=$K G=3 PIPE=0 SIGNED=0] {}] \
        [list table_core_G4     mac_lut  [list N=$N K=$K G=4 PIPE=0 SIGNED=0] {}] ]
    foreach b $BLOCKS {
        lassign $b bname top gen opt
        if {[string first "$bname," $have] >= 0} { continue }
        check_stop
        say "building block $bname : synthesis"
        catch {close_design}
        read_verilog [lsort [glob -directory [file join $ROOT rtl] *.v]]
        set cmd [list synth_design -top $top -part $PART -mode out_of_context]
        foreach x $gen { lappend cmd -generic $x }
        foreach x $opt { lappend cmd $x }
        {*}$cmd
        set u [report_utilization -return_string]
        save_text [file join $dir ${bname}_utilization.rpt] $u
        catch {report_utilization -hierarchical -file [file join $dir ${bname}_utilization_hier.rpt]}
        set fh [open $csv a]
        puts $fh "$bname,$top,[join $gen { }],[join $opt { }],[util_get $u {CLB LUTs}],[util_get $u {CLB Registers}],[util_get $u CARRY8],[util_get $u {F7 Muxes}],[util_get $u {F8 Muxes}],[util_get $u DSPs]"
        close $fh
        catch {close_design}
    }
}

# ------------------------------- runs -----------------------------------------
catch {file delete -force $STOPFILE}
set stopped ""
set t_start [clock seconds]
if {[catch {
    if {[lsearch $RUN_PARTS C] >= 0} {
        puts "\n######## RUN 7, PART C : technology mapping of one count table ########"
        run_map
    }
    if {[lsearch $RUN_PARTS D] >= 0} {
        puts "\n######## RUN 7, PART D : building blocks (synthesis only) ########"
        run_parts
    }
    if {[lsearch $RUN_PARTS A] >= 0} {
        set i 0
        foreach d $PE_DESIGNS {
            incr i
            lassign $d name core g pipe extra descr
            puts "\n######## RUN 7, PART A, DESIGN $i of [llength $PE_DESIGNS] : $name ($descr) ########"
            run_design A pe pe_$name $core $g $pipe $extra $descr $PERIOD_NS $STRATEGIES
        }
    }
    if {[lsearch $RUN_PARTS B] >= 0} {
        set i 0
        foreach d $FIR_DESIGNS {
            incr i
            lassign $d name core g pipe extra descr
            puts "\n######## RUN 7, PART B, DESIGN $i of [llength $FIR_DESIGNS] : $name ($descr) ########"
            run_design B fir $name $core $g $pipe $extra $descr $PERIOD_NS $STRATEGIES
        }
    }
    if {[lsearch $RUN_PARTS E] >= 0} {
        set i 0
        foreach d $ARRAY_DESIGNS {
            incr i
            lassign $d name core g pipe extra descr
            puts "\n######## RUN 7, PART E, DESIGN $i of [llength $ARRAY_DESIGNS] : $name ($descr) ########"
            run_design E array $name $core $g $pipe $extra $descr $ARRAY_PERIOD_NS [list [lindex $STRATEGIES 0]]
        }
    }
} msg]} {
    set stopped [lindex [split $msg \n] 0]
}
catch {close_design}

puts "\n\n##############################################################"
if {$stopped ne ""} {
    puts "# RUN 7 STOPPED: $stopped"
    puts "# Run  source scripts/run7.tcl  again to continue."
} else {
    puts "# RUN 7 FINISHED in [expr {([clock seconds] - $t_start) / 60}] minutes."
}
puts "# Results: $OUT"
puts "# Send the folder results_run7 as one zip file (the dcp folder may be left out)."
puts "##############################################################"
