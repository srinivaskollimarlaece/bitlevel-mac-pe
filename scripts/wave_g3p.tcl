# ==============================================================================
# wave_g3p.tcl
# Vivado simulator waveform of the pipelined G = 3 core on the worked example
# (A = (5, 3, 10, 12), B = (6, 9, 3, 5), C = 147), for the paper's figure:
# input operands, outputs of count tables (the LUT outputs), plane-pair counts
# in the pipeline register, merged sums, and the MAC result.
#
# Run in the Vivado Tcl Console (normal Vivado window, no project open):
#     cd C:/work/bitlevel-mac-pe
#     source scripts/wave_g3p.tcl
# The waveform window opens with the signals in groups.  Click "Zoom Fit",
# then take a screenshot (Windows: Win + Shift + S) and save it as
# wave_g3p.png.  Close the simulation and the project afterwards.
# ==============================================================================
set ROOT [file normalize [file join [file dirname [info script]] ..]]
set PDIR [file join $ROOT wave_proj]
catch {close_sim -force}
catch {close_project}
create_project -force wave_proj $PDIR -part xczu5ev-sfvc784-1-e
add_files -norecurse [glob -directory [file join $ROOT rtl] *.v]
add_files -fileset sim_1 -norecurse [file join $ROOT tb tb_wave_g3p.v]
set_property top tb_wave_g3p [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {0ns} -objects [get_filesets sim_1]
update_compile_order -fileset sim_1
launch_simulation

create_wave_config g3p_worked_example
set T /tb_wave_g3p
add_wave_divider "Clock and control"
add_wave $T/clk
add_wave $T/valid_in
add_wave_divider "Input operands A, B"
foreach s {a0 a1 a2 a3 b0 b1 b2 b3} { add_wave -radix unsigned $T/$s }
add_wave_divider "Count tables (LUT outputs), plane pairs (0,0) and (3,3)"
foreach s {t00_q0 t00_q1 t33_q0 t33_q1} { add_wave -radix unsigned $T/$s }
add_wave_divider "Pipeline register: plane-pair counts"
foreach s {p00 p33} { add_wave -radix unsigned $T/$s }
add_wave_divider "Merged sums S0 to S6"
foreach s {s0 s1 s2 s3 s4 s5 s6} { add_wave -radix unsigned $T/$s }
add_wave_divider "MAC output"
add_wave $T/valid_out
add_wave -radix unsigned $T/c
restart
run 100 ns
puts "Waveform ready: click Zoom Fit, then take the screenshot (wave_g3p.png)."
