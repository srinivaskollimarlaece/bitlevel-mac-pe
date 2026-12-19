#!/bin/bash
# All ECP5 runs of the paper (Table 14): loop- and tree-coded adders.
cd "$(dirname "$0")"
for c in loop tree; do
  for x in conv_lut:0:3:0 g2:2:2:0 g3:2:3:0 g4:2:4:0 g2p:2:2:1 g3p:2:3:1 g4p:2:4:1; do IFS=: read n C G P <<< "$x"; ./run_ecp5.sh $n $C $G $P $c; done
done
./run_ecp5.sh base_pd 1 4 0 loop
