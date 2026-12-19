#!/bin/bash
# Place and route one PE variant on a Lattice ECP5 LFE5U-85F (speed 6) with Yosys + nextpnr-ecp5, three seeds.
# Usage: ./run_ecp5.sh <name> <CORE> <G> <PIPE> [loop|tree]
#   CORE 0 = conventional (LUT multipliers), 1 = Base-PD, 2 = table core;  coding: loop = ../rtl, tree = rtl_tree overrides
set -e
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd)
n=$1; C=$2; G=$3; P=$4; CODING=${5:-tree}
SRC="$ROOT/rtl/*.v"
if [ "$CODING" = tree ]; then
  # tree-coded adders: replace mac_lut, mac_conv, shift_add and add addtree
  SRC=$(ls $ROOT/rtl/*.v | grep -v -e mac_lut.v -e mac_conv.v -e shift_add.v | tr '\n' ' ')" $HERE/rtl_tree/*.v"
fi
OUT=$HERE/out_$CODING/$n; mkdir -p "$OUT"; cd "$OUT"
yosys -q -l synth.log -p "read_verilog -sv $SRC $HERE/ecp5_top.v; chparam -set N 16 -set K 8 -set G $G -set PIPE $P -set CORE $C ecp5_top; synth_ecp5 -top ecp5_top -nodsp -json d.json; tee -o stat.txt stat"
for s in 1 2 3; do
  nextpnr-ecp5 --85k --package CABGA381 --speed 6 --json d.json --freq 300 --seed $s --lpf-allow-unconstrained --report rep_$s.json > pnr_$s.log 2>&1 || true
  grep "Max frequency for clock" pnr_$s.log | tail -1
done
