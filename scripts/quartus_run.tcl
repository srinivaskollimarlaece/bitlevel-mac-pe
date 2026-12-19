# ==============================================================================
# quartus_run.tcl
# Intel (Altera) Cyclone V implementation of the PEs and FIR filters of the
# revised paper, with Quartus Prime Lite (free licence), placed and routed.
#
#   Part Q1  results_quartus/q_pe    the 12 PEs of Table 7 (16 values of 8 bits):
#            Conv-DSP, Conv-LUT, Base-PD, G2, G3, G4, each without and with the
#            pipeline register; three fitter seeds each.
#   Part Q2  results_quartus/q_fir   the four complete FIR filters of Table 13;
#            three fitter seeds each.
#   Part Q3  results_quartus/q_table one count table T_G for G = 2, 3, 4
#            (technology mapping in ALMs, synthesis and fit).
#
# For every compile: ALMs and ALUTs after synthesis and after fitting,
# registers, DSP blocks, RAM bits, worst setup slack, TNS, Fmax and restricted
# Fmax of the slow 1100 mV 85 C model, number of failing endpoints, and the
# ten worst paths in full detail (logic levels, cell and interconnect delay).
#
# HOW TO RUN (Windows): double-click  run_quartus.bat  in the package folder,
# or in a command window:
#     cd C:\work\bitlevel-mac-pe
#     "C:\altera_lite\25.1std\quartus\bin64\quartus_sh.exe" -t scripts\quartus_run.tcl
#
# It can be stopped (create an empty file STOP.txt in the package folder, or
# close the window) and continues where it stopped when started again.
# At the end, send the folder  results_quartus  as one zip file.
# ==============================================================================

# ------------------------------- settings -------------------------------------
set FAMILY     "Cyclone V"
set DEVICE     "5CSEMA5F31C6"    ;# Cyclone V SE, speed grade 6 (fastest), 32,070 ALMs
set N          16
set K          8
set TW         8
set PERIOD_NS  2.500             ;# same constraint as Vivado (tight on purpose: Fmax is estimated)
set SEEDS      {1 2 3}           ;# three independent placements (as the three Vivado strategies)
set RUN_PARTS  {Q3 Q1 Q2}        ;# remove entries to skip parts
set KEEP_PROJECTS 0              ;# 1 = keep the Quartus project folders (about 30-60 MB each)
set DETAIL_STA 0                 ;# 1 = extra timing run for failing endpoints (can be very slow; off)

# PE designs:  name  CORE  G  PIPE  use_dsp(1/0)
set PE_DESIGNS {
    {conv_dsp     0 4 0 1}
    {conv_dsp_p   0 4 1 1}
    {conv_lut     0 4 0 0}
    {conv_lut_p   0 4 1 0}
    {base_pure    1 4 0 0}
    {base_pure_p  1 4 1 0}
    {prop_g2      2 2 0 0}
    {prop_g2p     2 2 1 0}
    {prop_g3      2 3 0 0}
    {prop_g3p     2 3 1 0}
    {prop_g4      2 4 0 0}
    {prop_g4p     2 4 1 0}
}
# FIR filters:  name  CORE  G  PIPE  use_dsp
set FIR_DESIGNS {
    {fir_dsp      0 3 0 1}
    {fir_lut      0 3 0 0}
    {fir_lut_p    0 3 1 0}
    {fir_g3p      2 3 1 0}
}

# ------------------------------- set-up ---------------------------------------
load_package project
load_package flow
set ROOT [file normalize [file join [file dirname [info script]] ..]]
set OUT  [file join $ROOT results_quartus]
set WORK [file join $ROOT quartus_work]
set STOPFILE [file join $ROOT STOP.txt]
file mkdir $OUT
file mkdir $WORK
set RTL [lsort [glob -directory [file join $ROOT rtl] *.v]]
set CSV [file join $OUT results_quartus.csv]
set HDR "part,variant,seed,status,ALMs_synth,ALUTs_synth,regs_synth,ALMs_fit,ALUTs_fit,regs_fit,DSP_blocks,RAM_bits,WNS_ns,TNS_ns,failing_endpoints,Fmax_MHz,restricted_Fmax_MHz,est_Fmax_MHz,met,minutes"
if {![file exists $CSV]} { set fh [open $CSV w]; puts $fh $HDR; close $fh }

proc now {} { return [clock format [clock seconds] -format "%H:%M:%S"] }
proc say {msg} { puts "\[[now]\] $msg"; flush stdout }
proc readf {p} { if {![file exists $p]} {return ""}; set fh [open $p r]; set t [read $fh]; close $fh; return $t }
proc num {s} { return [string map {, ""} $s] }
proc done_already {key} {
    global CSV
    foreach line [split [readf $CSV] "\n"] {
        if {[string match "$key,ok*" $line]} { return 1 }
    }
    return 0
}
proc check_stop {} {
    global STOPFILE
    if {[file exists $STOPFILE]} { say "STOP.txt found: stopping. Delete STOP.txt and start again to continue."; exit 0 }
}
# first number after a label in a ';'-separated Quartus report table
proc rpt_get {txt label} {
    set l [string map [list ( {\(} ) {\)} \[ {\[} \] {\]} + {\+} = {\=}] $label]
    if {[regexp -line -- "^;\\s*${l}\\s*;\\s*(\[0-9,\\.\]+)" $txt -> v]} { return [num $v] }
    return "NA"
}
proc find_rpt {dir rev exts} {
    foreach e $exts {
        set p [file join $dir output_files "$rev.$e"]
        if {[file exists $p]} { return $p }
    }
    return ""
}

# -------------------------- one compile ---------------------------------------
proc run_one {part name top gens use_dsp seed} {
    global FAMILY DEVICE PERIOD_NS RTL WORK OUT CSV KEEP_PROJECTS ROOT DETAIL_STA
    set key "$part,$name,$seed"
    if {[done_already $key]} { say "$name seed $seed: already done, skipped"; return }
    check_stop
    set t0 [clock seconds]
    set rev "${name}_s${seed}"
    set pdir [file join $WORK $rev]
    catch {file delete -force $pdir}
    file mkdir $pdir
    set sdc [file join $pdir clk.sdc]
    set fh [open $sdc w]
    puts $fh "create_clock -name clk -period $PERIOD_NS \[get_ports clk\]"
    puts $fh "derive_clock_uncertainty"
    close $fh
    say "$name seed $seed: compiling ..."
    set cwd [pwd]
    cd $pdir
    project_new $rev -overwrite
    set_global_assignment -name FAMILY $FAMILY
    set_global_assignment -name DEVICE $DEVICE
    set_global_assignment -name TOP_LEVEL_ENTITY $top
    set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
    set_global_assignment -name VERILOG_INPUT_VERSION SYSTEMVERILOG_2005
    foreach f $RTL { set_global_assignment -name VERILOG_FILE $f }
    set_global_assignment -name SDC_FILE clk.sdc
    foreach g $gens { lassign [split $g =] p v; set_parameter -name $p $v }
    # no memories: the count tables must stay in logic, as in Vivado (-nobram)
    set_global_assignment -name AUTO_ROM_RECOGNITION OFF
    set_global_assignment -name AUTO_RAM_RECOGNITION OFF
    set_global_assignment -name AUTO_SHIFT_REGISTER_RECOGNITION OFF
    if {!$use_dsp} { set_global_assignment -name DSP_BLOCK_BALANCING "LOGIC ELEMENTS" }
    set_global_assignment -name SEED $seed
    set_global_assignment -name FLOW_DISABLE_ASSEMBLER ON
    set_global_assignment -name NUM_PARALLEL_PROCESSORS ALL
    # ten worst setup paths in full detail inside the normal timing report
    catch {set_global_assignment -name TIMING_ANALYZER_REPORT_WORST_CASE_TIMING_PATHS ON}
    catch {set_global_assignment -name TIMING_ANALYZER_NUMBER_OF_PATHS_TO_REPORT 10}
    catch {set_global_assignment -name TIMEQUEST_REPORT_WORST_CASE_TIMING_PATHS ON}
    catch {set_global_assignment -name TIMEQUEST_NUMBER_OF_PATHS_TO_REPORT 10}
    # all ports except the clock become virtual pins (like out-of-context in Vivado)
    if {$top eq "pe_wrap"} {
        set ports {rst clear a_valid_in a_in[*] b_valid_in b_in[*] a_valid_out a_out[*] b_valid_out b_out[*] acc[*]}
    } else {
        set ports {rst x_valid x_in[*] h_we h_addr[*] h_data[*] y_valid y[*]}
    }
    foreach p $ports { set_instance_assignment -name VIRTUAL_PIN ON -to $p }
    export_assignments
    set status ok
    if {[catch {execute_flow -compile} err]} { set status "failed"; say "  compile error: $err" }
    project_close
    cd $cwd

    # --------- collect the reports ---------
    set rdir [file join $OUT [expr {$part eq "Q1" ? "q_pe" : "q_fir"}] $rev]
    file mkdir $rdir
    foreach e {map.rpt syn.rpt map.summary syn.summary fit.rpt fit.summary sta.rpt sta.summary flow.rpt} {
        set p [file join $pdir output_files "$rev.$e"]
        if {[file exists $p]} { file copy -force $p $rdir }
    }
    set syn  [readf [find_rpt $pdir $rev {map.rpt syn.rpt}]]
    set fit  [readf [find_rpt $pdir $rev {fit.rpt}]]
    set fsum [readf [find_rpt $pdir $rev {fit.summary}]]
    set ssum [readf [find_rpt $pdir $rev {sta.summary}]]
    set srpt [readf [find_rpt $pdir $rev {sta.rpt}]]
    set alm_s [rpt_get $syn "Estimate of Logic utilization (ALMs needed)"]
    set alut_s [rpt_get $syn "Combinational ALUT usage for logic"]
    set reg_s [rpt_get $syn "Dedicated logic registers"]
    set alm_f "NA"
    regexp -line {Logic utilization \(in ALMs\)\s*:\s*([0-9,]+)} $fsum -> alm_f
    set alm_f [num $alm_f]
    set alut_f [rpt_get $fit "Combinational ALUT usage for logic"]
    set reg_f "NA"
    regexp -line {Total registers\s*:\s*([0-9,]+)} $fsum -> reg_f
    set reg_f [num $reg_f]
    set dsp "NA"; regexp -line {Total DSP Blocks\s*:\s*([0-9,]+)} $fsum -> dsp
    set ram "NA"; regexp -line {Total block memory bits\s*:\s*([0-9,]+)} $fsum -> ram
    set ram [num $ram]
    # slow 1100 mV 85 C model, setup
    set wns "NA"; set tns "NA"
    regexp {Slow 1100mV 85C Model Setup 'clk'\s*\nSlack\s*:\s*([-0-9.]+)\s*\nTNS\s*:\s*([-0-9.]+)} $ssum -> wns tns
    set fmax "NA"; set rfmax "NA"
    set i [string first "Slow 1100mV 85C Model Fmax Summary" $srpt]
    if {$i >= 0} { regexp {;\s*([0-9.]+) MHz\s*;\s*([0-9.]+) MHz} [string range $srpt $i end] -> fmax rfmax }
    set est "NA"; set met "NA"
    if {$wns ne "NA"} {
        set est [format %.1f [expr {1000.0 / ($PERIOD_NS - $wns)}]]
        set met [expr {$wns >= 0 ? "yes" : "no"}]
    }
    # failing endpoints and the ten worst paths (separate timing run)
    set fail "NA"
    if {$status eq "ok" && $DETAIL_STA} {
        set det [file join $rdir "${rev}_worst_paths.rpt"]
        set cnt [file join $rdir "${rev}_failing.txt"]
        set sta_tcl [file join $ROOT scripts quartus_sta_detail.tcl]
        set qsta quartus_sta
        catch {set qsta [file join $::quartus(binpath) quartus_sta]}
        if {[catch {exec $qsta -t $sta_tcl $pdir $rev $det $cnt} serr]} {
            set fh [open [file join $rdir "${rev}_sta_detail.log"] w]; puts $fh $serr; close $fh
        }
        set c [string trim [readf $cnt]]
        if {[string is integer -strict $c]} { set fail $c }
    }
    set mins [format %.1f [expr {([clock seconds] - $t0) / 60.0}]]
    set fh [open $CSV a]
    puts $fh [join [list $part $name $seed $status $alm_s $alut_s $reg_s $alm_f $alut_f $reg_f $dsp $ram $wns $tns $fail $fmax $rfmax $est $met $mins] ,]
    close $fh
    say "  $name seed $seed: ALMs $alm_f, ALUTs $alut_f, WNS $wns ns, Fmax $fmax MHz ($mins min)"
    if {!$KEEP_PROJECTS} { catch {file delete -force $pdir} }
}

# ---------------------- Q3: one count table -----------------------------------
proc run_table {} {
    global FAMILY DEVICE RTL WORK OUT ROOT
    set tdir [file join $OUT q_table]
    file mkdir $tdir
    set tcsv [file join $tdir tables.csv]
    if {[file exists $tcsv]} { say "Q3 already done, skipped"; return }
    set fh [open $tcsv w]; puts $fh "G,address_bits,output_bits,ALUTs_synth,ALMs_synth,ALUTs_fit,ALMs_fit"; close $fh
    foreach g {2 3 4} {
        set cw [expr {int(ceil(log($g + 1) / log(2)))}]
        set rev "table_G$g"
        set pdir [file join $WORK $rev]
        catch {file delete -force $pdir}; file mkdir $pdir
        set cwd [pwd]; cd $pdir
        project_new $rev -overwrite
        set_global_assignment -name FAMILY $FAMILY
        set_global_assignment -name DEVICE $DEVICE
        set_global_assignment -name TOP_LEVEL_ENTITY count_rom
        set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
        set_global_assignment -name VERILOG_FILE [file join $ROOT rtl count_rom.v]
        set_parameter -name G $g
        set_parameter -name CW $cw
        set_global_assignment -name AUTO_ROM_RECOGNITION OFF
        set_global_assignment -name AUTO_RAM_RECOGNITION OFF
        set_global_assignment -name FLOW_DISABLE_ASSEMBLER ON
        set_instance_assignment -name VIRTUAL_PIN ON -to *
        export_assignments
        say "Q3 table G = $g ..."
        catch {execute_flow -compile} err
        project_close; cd $cwd
        foreach e {map.rpt syn.rpt fit.rpt fit.summary} {
            set p [file join $pdir output_files "$rev.$e"]
            if {[file exists $p]} { file copy -force $p $tdir }
        }
        set syn [readf [find_rpt $pdir $rev {map.rpt syn.rpt}]]
        set fit [readf [find_rpt $pdir $rev {fit.rpt}]]
        set fsum [readf [find_rpt $pdir $rev {fit.summary}]]
        set a_s [rpt_get $syn "Combinational ALUT usage for logic"]
        set m_s [rpt_get $syn "Estimate of Logic utilization (ALMs needed)"]
        set a_f [rpt_get $fit "Combinational ALUT usage for logic"]
        set m_f "NA"; regexp -line {Logic utilization \(in ALMs\)\s*:\s*([0-9,]+)} $fsum -> m_f
        set fh [open $tcsv a]; puts $fh "$g,[expr {2*$g}],$cw,$a_s,$m_s,$a_f,[num $m_f]"; close $fh
        say "  G = $g: ALUTs $a_s (synthesis), ALMs $m_f (fit)"
        catch {file delete -force $pdir}
    }
}

# ------------------------------- main -----------------------------------------
say "Quartus run: device $DEVICE, constraint $PERIOD_NS ns, seeds $SEEDS"
say "Results go to $OUT"
if {[lsearch $RUN_PARTS Q3] >= 0} { run_table }
if {[lsearch $RUN_PARTS Q1] >= 0} {
    foreach seed $SEEDS {
        foreach d $PE_DESIGNS {
            lassign $d name core g pipe use_dsp
            run_one Q1 $name pe_wrap [list N=$N K=$K TW=$TW CORE=$core G=$g PIPE=$pipe SIGNED=0] $use_dsp $seed
        }
    }
}
if {[lsearch $RUN_PARTS Q2] >= 0} {
    foreach seed $SEEDS {
        foreach d $FIR_DESIGNS {
            lassign $d name core g pipe use_dsp
            run_one Q2 $name fir_top [list N=$N K=$K CORE=$core G=$g PIPE=$pipe] $use_dsp $seed
        }
    }
}
say "ALL DONE. Send the folder results_quartus as one zip file."
