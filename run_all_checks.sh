#!/bin/bash
# =============================================================================
# run_all_checks.sh  -  runs every check that needs only FREE tools
#   (Python 3, Icarus Verilog, Yosys, nextpnr-ecp5).  Vivado is NOT needed.
#
# Usage (from the bitlevel-mac-pe folder, in Ubuntu or WSL):
#     bash run_all_checks.sh          quick version, about 20-25 minutes
#     bash run_all_checks.sh full     full version as in the paper, about 1-2 hours
#
# Every step prints PASS or FAIL.  A summary is printed at the end and written
# to build/summary.txt.  All output files go to the folder build/.
# =============================================================================
MODE=${1:-quick}
ROOT=$(cd "$(dirname "$0")" && pwd)
B=$ROOT/build; mkdir -p "$B"; cd "$ROOT"
SUM=$B/summary.txt; : > "$SUM"
pass=0; fail=0

result() {   # result <step name> <expected text> <log file>
  if grep -q "$2" "$3"; then echo "  PASS  $1" | tee -a "$SUM"; pass=$((pass+1))
  else echo "  FAIL  $1   (see $3)" | tee -a "$SUM"; fail=$((fail+1)); fi
}

echo "== Checking that the tools are installed"
for t in python3 iverilog vvp yosys nextpnr-ecp5; do
  if ! command -v $t >/dev/null; then
    echo "  MISSING: $t   ->  run:  sudo apt install -y iverilog yosys nextpnr-ecp5 python3-matplotlib python3-numpy"
    exit 1
  fi
done
echo "  all tools found"

# ---------------------------------------------------------------------------
echo; echo "== Step 1. Python reference model (the arithmetic idea, no hardware; about 2 minutes)"
python3 model/mac_model.py > $B/1_model.log 2>&1
cat $B/1_model.log | tail -5
result "1  reference model" "147" $B/1_model.log

# ---------------------------------------------------------------------------
echo; echo "== Step 2. Simulation of the MAC cores (Verilog, Icarus)"
iverilog -g2012 -o $B/tb_example -s tb_example rtl/*.v tb/tb_example.v && (cd $B && vvp -n tb_example) > $B/2a_example.log
result "2a worked example, every core gives 147" "EXAMPLE PASS" $B/2a_example.log

iverilog -g2012 -o $B/tb_mac -s tb_mac rtl/*.v tb/tb_mac.v && (cd $B && vvp -n tb_mac) > $B/2b_mac.log
result "2b all unsigned cores, corner cases + 2,000 random vectors" "ALL DESIGNS PASS" $B/2b_mac.log

iverilog -g2012 -o $B/tb_mac_signed -s tb_mac_signed rtl/*.v tb/tb_mac_signed.v && (cd $B && vvp -n tb_mac_signed) > $B/2c_signed.log
result "2c signed cores" "ALL SIGNED DESIGNS PASS" $B/2c_signed.log

iverilog -g2012 -o $B/tb_mac16 -s tb_mac -Ptb_mac.N=16 rtl/*.v tb/tb_mac.v && (cd $B && vvp -n tb_mac16) > $B/2d_mac16.log
result "2d all unsigned cores with N = 16 values" "ALL DESIGNS PASS" $B/2d_mac16.log

# ---------------------------------------------------------------------------
echo; echo "== Step 3. Simulation of the systolic array"
iverilog -g2012 -o $B/tb_arrex -s tb_array_example rtl/*.v tb/tb_array_example.v && (cd $B && vvp -n tb_arrex) > $B/3a_array_example.log
result "3a 3x3 array, worked example" "ARRAY EXAMPLE PASS" $B/3a_array_example.log

for cfg in "conv:0:4:0:0" "g3:2:3:0:0" "g3p:2:3:1:0" "g2p:2:2:1:0" "g3p_signed:2:3:1:1" "conv_signed:0:4:0:1"; do
  IFS=: read n C G P S <<< "$cfg"
  iverilog -g2012 -o $B/tb_arr_$n -s tb_array -Ptb_array.CORE=$C -Ptb_array.G=$G -Ptb_array.PIPE=$P -Ptb_array.SIGNED=$S rtl/*.v tb/tb_array.v \
    && (cd $B && vvp -n tb_arr_$n) > $B/3b_array_$n.log
  result "3b 3x3 array, random matrices, core $n" "PASS" $B/3b_array_$n.log
done

# ---------------------------------------------------------------------------
echo; echo "== Step 4. Waveforms (open the .vcd files with GTKWave to see the signals)"
( cd $B && iverilog -g2012 -o tb_wave_pe -s tb_wave_pe $ROOT/rtl/*.v $ROOT/tb/tb_wave_pe.v && vvp -n tb_wave_pe > 4_wave_pe.log )
( cd $B && iverilog -g2012 -o tb_wave_array -s tb_wave_array $ROOT/rtl/*.v $ROOT/tb/tb_wave_array.v && vvp -n tb_wave_array > 4_wave_array.log )
if [ -s $B/wave_pe.vcd ] && [ -s $B/wave_array.vcd ]; then echo "  PASS  4  waveform files build/wave_pe.vcd and build/wave_array.vcd" | tee -a "$SUM"; pass=$((pass+1))
else echo "  FAIL  4  waveform files" | tee -a "$SUM"; fail=$((fail+1)); fi

# ---------------------------------------------------------------------------
echo; echo "== Step 5. FIR filter case study (paper Section 6.6)"
( cd fir/case_study && iverilog -g2012 -o $B/tb_fir -s tb_fir $ROOT/rtl/*.v tb_fir.v && vvp -n $B/tb_fir > $B/5_fir.log )
result "5  16-tap FIR filter, 2,000 samples, bit-exact" "FIR PASS" $B/5_fir.log

# ---------------------------------------------------------------------------
echo; echo "== Step 6. Tree-coded cores used for the ECP5 runs (paper Section 7.1)"
if [ "$MODE" = full ]; then NR=1500; else NR=100; fi
echo "  $NR random vectors per design (paper: 1,500; use 'full' for that)"
R=xarch/rtl_tree
for sg in 0 1; do
  iverilog -g2012 -o $B/tb_tree_$sg -Ptb_tree.SG=$sg -Ptb_tree.NR=$NR -s tb_tree $R/addtree.v rtl/count_rom.v $R/mac_lut.v $R/mac_conv.v $R/shift_add.v xarch/tb_tree.v \
    && (cd $B && vvp -n tb_tree_$sg) > $B/6_tree_signed$sg.log
  result "6  tree-coded cores, SIGNED=$sg" "PASS" $B/6_tree_signed$sg.log
done

# ---------------------------------------------------------------------------
echo; echo "== Step 7. Synthesis for AMD 7-series with Yosys (LUT counts, paper Table 13)"
for cfg in "2:1:2" "3:1:2" "4:1:2"; do
  IFS=: read G P C <<< "$cfg"
  yosys -q -p "read_verilog -sv rtl/*.v; chparam -set N 16 -set K 8 -set G $G -set PIPE $P -set CORE $C pe_wrap; synth_xilinx -top pe_wrap -family xc7 -nodsp -flatten; tee -o $B/7_xc7_G${G}_P${P}.txt stat" > /dev/null 2>&1
  L=$(grep -E "^\s+LUT[1-6]\s" $B/7_xc7_G${G}_P${P}.txt | awk '{s+=$2} END {print s}')
  echo "  pipelined, G = $G :  $L LUTs" | tee -a "$SUM"
done
echo "  (paper Table 13, 7-series column: G=2 pipelined 2,743, G=3 pipelined 1,783, G=4 pipelined 2,935)"
echo "  -> G = 3 must be the smallest on 6-input LUTs" | tee -a "$SUM"

# ---------------------------------------------------------------------------
echo; echo "== Step 8. Lattice ECP5 place and route (paper Table 14)"
if [ "$MODE" = full ]; then LIST="conv_lut:0:3:0 g2:2:2:0 g3:2:3:0 g4:2:4:0 g2p:2:2:1 g3p:2:3:1 g4p:2:4:1"
else LIST="g2p:2:2:1 g3p:2:3:1"; fi
for x in $LIST; do
  IFS=: read n C G P <<< "$x"
  echo "  design $n (3 placement seeds, a few minutes each) ..."
  bash xarch/run_ecp5.sh $n $C $G $P tree > $B/8_ecp5_$n.log 2>&1
  L=$(grep -E "^\s+LUT4\s" xarch/out_tree/$n/stat.txt | awk '{print $2}')
  F=$(grep -o "[0-9.]* MHz (FAIL" $B/8_ecp5_$n.log | awk '{print $1}' | tr '\n' ' ')
  echo "  $n :  $L LUT4,  Fmax per seed: $F MHz" | tee -a "$SUM"
done
echo "  (paper Table 14: G = 2 pipelined 2,552 LUT4 at 101-103 MHz; G = 3 pipelined 3,832 LUT4)"
echo "  -> G = 2 must be the smallest on 4-input LUTs" | tee -a "$SUM"

# ---------------------------------------------------------------------------
echo; echo "== Step 9. Figures of the FIR study and the cross-architecture study"
( cd fir/case_study && python3 gen_fir.py > $B/9_fig.log 2>&1 && python3 mkfir.py >> $B/9_fig.log 2>&1 && python3 mkxarch.py >> $B/9_fig.log 2>&1 )
ls fir/case_study/*.pdf >/dev/null 2>&1 && { echo "  PASS  9  figures written in fir/case_study/" | tee -a "$SUM"; pass=$((pass+1)); } \
                            || { echo "  FAIL  9  figures (see $B/9_fig.log)" | tee -a "$SUM"; fail=$((fail+1)); }

echo; echo "=============================================================="
echo " SUMMARY: $pass checks passed, $fail failed" | tee -a "$SUM"
[ $fail -eq 0 ] && echo " ALL CHECKS PASS" | tee -a "$SUM"
echo "=============================================================="
