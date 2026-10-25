# 4 ns clock (250 MHz), the clock used for the systolic array in the base paper.
# This file is for use from the Vivado GUI.  The batch script writes its own
# copy with the period set at the top of scripts/run_impl.tcl.
create_clock -name clk -period 4.000 [get_ports clk]
