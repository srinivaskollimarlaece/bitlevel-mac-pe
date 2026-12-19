#!/bin/bash
# usage: run.sh arch name core G PIPE N
arch=$1; name=$2; core=$3; g=$4; pipe=$5; n=${6:-16}
R=$(cd "$(dirname "$0")/../../rtl" && pwd)
case $arch in
  xc7)   S="synth_xilinx -family xc7 -nodsp -nobram -nolutram -flatten -top pe_wrap" ;;
  ecp5)  S="synth_ecp5 -nodsp -nobram -nolutram -top pe_wrap" ;;
  alm)   S="synth_intel_alm -family cyclonev -nodsp -nobram -nolutram -top pe_wrap" ;;
esac
yosys -q -p "read_verilog -sv $R/pe_wrap.v $R/pe.v $R/mac_conv.v $R/mac_pure.v $R/mac_lut.v $R/count_rom.v $R/shift_add.v $R/mac_swapall.v $R/mac_bram.v $R/shift_rom.v $R/count_rom_sync.v; chparam -set N $n -set K 8 -set G $g -set PIPE $pipe -set CORE $core pe_wrap; $S; tee -o out/${arch}_${name}_N$n.txt stat" >/dev/null 2>out/${arch}_${name}_N$n.err
echo "done $arch $name N$n"
