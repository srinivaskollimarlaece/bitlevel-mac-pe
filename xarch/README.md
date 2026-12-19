# Cross-architecture validation (revised paper Section 7, Tables 14–16, Fig. 12)

Tests the table rule G = floor(k/2) outside the AMD/Vivado flow with open-source tools
(Yosys 0.33, nextpnr-ecp5 0.6, Project Trellis; e.g. `apt install yosys nextpnr-ecp5 fpga-trellis iverilog`).

| File | Purpose |
|---|---|
| `ecp5_top.v` | Pin-limited wrapper: operands shifted in serially (flip-flops only), accumulator on pins; identical for all designs |
| `rtl_tree/` | Tree-coded versions of `mac_lut.v`, `mac_conv.v`, `shift_add.v` plus `addtree.v` (balanced adder trees; Yosys does not rebalance `sum = sum + x` loops as Vivado does) |
| `tb_tree.v`, `run_tb_tree.sh` | Self-checking test of the tree-coded cores against a behavioural model (corner cases plus NR random vectors, unsigned and signed; NR = 1,500 in the paper) |
| `run_ecp5.sh`, `run_all_ecp5.sh` | Yosys + nextpnr runs on LFE5U-85F-6, three placement seeds each |
| `run_yosys_xc7.sh` | Yosys synthesis for 7-series 6-input LUTs (LUT counts only) |
| `results/ecp5_results.csv` | LUT4, flip-flops, wide-mux cells, carry cells and Fmax per seed for every ECP5 run |
| `results/stat_xilinx_*.txt` | Yosys 7-series cell statistics |

| `yosys/` | Revision: Yosys synthesis of all PEs (conventional, pure digital, G2–G4, with and without the register) and of single plane pairs for 7-series, Cyclone V (`synth_intel_alm`) and ECP5 (Tables 3 and 16); `run.sh`, `blk.sh`, raw `stat` outputs in `out/` and `blk/`, `summ.py` to summarise |

The FIR case study (Fig. 11) is in `../fir/case_study/`.

Note: nextpnr prints `ERROR: Max frequency for clock ... (FAIL at 300.00 MHz)` for every design. This is expected:
the 300 MHz target is deliberately above the reach of all designs, and the frequency printed is the result reported
in the paper. The runs are deterministic: the same seed gives the same Fmax.
