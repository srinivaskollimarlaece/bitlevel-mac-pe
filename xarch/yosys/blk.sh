#!/bin/bash
# usage: blk.sh arch name top "chparams"
arch=$1; name=$2; top=$3; params=$4
R=$(cd "$(dirname "$0")/../../rtl" && pwd)
case $arch in
  xc7)   S="synth_xilinx -family xc7 -nodsp -nobram -nolutram -flatten -top $top" ;;
  ecp5)  S="synth_ecp5 -nodsp -nobram -nolutram -top $top" ;;
  alm)   S="synth_intel_alm -family cyclonev -nodsp -nobram -nolutram -top $top" ;;
esac
yosys -q -p "read_verilog -sv $R/mac_conv.v $R/mac_pure.v $R/mac_lut.v $R/count_rom.v $R/shift_add.v; chparam $params $top; $S; tee -o blk/${arch}_${name}.txt stat" >/dev/null 2>blk/${arch}_${name}.err
echo "done $arch $name"
