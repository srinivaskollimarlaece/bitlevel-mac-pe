#!/bin/bash
# Functional check of the tree-coded cores (N = 16; G = 2, 3, 4; PIPE = 0, 1; conventional), unsigned and signed.
HERE=$(cd "$(dirname "$0")" && pwd); ROOT=$(cd "$HERE/.." && pwd); R=$HERE/rtl_tree
for sg in 0 1; do
  iverilog -g2012 -o /tmp/tb_tree_$sg -Ptb_tree.SG=$sg -Ptb_tree.NR=${NR:-1500} -s tb_tree $R/addtree.v $ROOT/rtl/count_rom.v $R/mac_lut.v $R/mac_conv.v $R/shift_add.v $HERE/tb_tree.v && vvp -n /tmp/tb_tree_$sg | tail -2
done
