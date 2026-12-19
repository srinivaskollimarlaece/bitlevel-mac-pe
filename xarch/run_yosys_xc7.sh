#!/bin/bash
# Yosys synthesis for AMD 7-series (6-input LUTs), LUT counts of Table 13.  Usage: ./run_yosys_xc7.sh <G> <PIPE> <CORE>
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd); G=$1; P=$2; C=$3
yosys -q -p "read_verilog -sv $ROOT/rtl/*.v; chparam -set N 16 -set K 8 -set G $G -set PIPE $P -set CORE $C pe_wrap; synth_xilinx -top pe_wrap -family xc7 -nodsp -flatten; tee -o $HERE/results/stat_xilinx_C${C}_G${G}_P${P}.txt stat"
