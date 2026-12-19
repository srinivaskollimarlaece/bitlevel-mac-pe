# bitlevel-mac-pe

Verilog sources, testbenches, reference and cost models, Vivado and Yosys scripts, raw results, result tables and figure scripts for the article

> K. Srinivasa Rao, K. Sana, "A LUT-Size-Aware Design Rule for Pipelined Bit-Level Multiply-Accumulate Units in FPGA Signal Processing", *Discover Electronics* (under revision), 2026.

The main device is an AMD Zynq UltraScale+ XCZU5EV (part `xczu5ev-sfvc784-1-e`) with Vivado 2023.2. The design rule is also checked with Yosys 0.33 on AMD 7-series, Intel Cyclone V, and Lattice ECP5.

## Main results (revised manuscript, controlled comparison)

All PEs: 16 eight-bit values per vector, one 2.5 ns constraint, three implementation strategies (mean shown), power at 150 MHz.

| PE | Latency | LUTs (routed) | Est. Fmax | Meets 400 MHz | Dyn. power, random / signal |
|---|---|---|---|---|---|
| Conventional, LUT multipliers (Conv-LUT) | 2 | 1,488 | 194 MHz | 0/3 | 57 / 35 mW |
| Conventional, LUT multipliers, pipelined (Conv-LUT-P) | 3 | 1,419 | 424 MHz | 3/3 | 55 / 34 mW |
| Pure digital, pipelined (Base-PD-P) | 3 | 1,781 | 423 MHz | 3/3 | 66 / 39 mW |
| Tables G = 3, unpipelined (G3) | 2 | 2,051 | 286 MHz | 0/3 | 85 / 46 mW |
| **Tables G = 3, pipelined (G3P, proposed)** | 3 | **1,847** | **430 MHz** | **3/3** | **68 / 38 mW** |

* The rule G = floor(k/2) gives the smallest table PE on every architecture tested (G = 3 on 6-input LUTs and Cyclone V ALMs, G = 2 on ECP5 4-input LUTs).
* Under Vivado, a conventional LUT PE of the same pipeline depth reaches the same clock with 23 % fewer LUTs; under Yosys the LUT-matched pipelined table PE is the smallest pipelined design on all three architectures. See the article for the full comparison and its limits.

## Contents (original release)

| Folder | What it holds |
|---|---|
| `rtl/` | Parameterised Verilog: MAC cores (`mac_conv`, `mac_pure`, `mac_lut`, `mac_swapall`, `mac_bram`), PE (`pe`), systolic array (`systolic_array`), timing wrappers (`pe_wrap`, `array_wrap`) |
| `tb/` | Self-checking testbenches (`tb_mac`, `tb_mac_signed`, `tb_array`, examples), activity testbenches for power (`tb_power_*`), waveform testbenches for Figs. 4–5 (`tb_wave_*`) |
| `model/` | Python reference model of the unsigned bit-level MAC variants (`mac_model.py`) |
| `scripts/` | Vivado non-project Tcl flow (`run_impl.tcl`) and the runs that produce the article's tables |
| `xdc/` | Clock constraint (the period is set by the scripts) |
| `results/paper_tables/` | Every table of the article as CSV (`table_01.csv` … `table_12.csv`) |
| `results/raw_run6/` | Raw Vivado results of the signed-PE and 8 × 8 array runs |
| `results/raw_vivado/` | Raw Vivado results of the other runs (see the README in that folder) |
| `figures/` | Figures 1–9 and the graphical abstract (PDF), with the scripts and data that draw them |
| `docs/RUN_GUIDE.txt` | Step-by-step guide for the scripts and the Vivado GUI |

## What was added for the revision

| Path | What it holds |
|---|---|
| `rtl/mac_conv.v`, `rtl/mac_pure.v`, `rtl/pe.v` | `PIPE` parameter for the conventional and pure digital cores (equal-depth baselines) |
| `rtl/fir_top.v` | Complete 16-tap FIR filter: input register, delay line, run-time coefficient registers, selectable MAC core |
| `tb/tb_pipe.v`, `tb/tb_fir_top.v` | Self-checking tests of the pipelined cores and of the FIR filter (bit-exact against `fir/y.hex`) |
| `tb/tb_power_app.v`, `tb/tb_power_fir.v` | Switching-activity testbenches with the filter signal (application activity) |
| `tb/tb_wave_g3p.v`, `scripts/wave_g3p.tcl` | Vivado waveform of the worked example (Fig. 4 of the revised article) |
| `fir/gen_fir.py` | Filter coefficients, test signal and reference output |
| `RUN_GUIDE.md` / `RUN_GUIDE.pdf` | Step-by-step guide to run the revision in Vivado and in Quartus |
| `scripts/quartus_run.tcl`, `scripts/quartus_sta_detail.tcl`, `run_quartus.bat` | Intel Cyclone V (Quartus Prime Lite) placement and routing of the 12 PEs and 4 FIR filters, 3 seeds each, and of single count tables |
| `scripts/run7.tcl`, `RUN7_INSTRUCTIONS.txt` | Controlled comparison: 12 PEs and 4 FIR filters, three strategies, timing, CLBs, power at 150 MHz, technology mapping, building blocks |
| `results/raw_run7/` | Raw Vivado results of that run: CSV, timing/critical-path/utilization/power reports, table netlists and schematics (`c_map/`), building blocks (`d_parts/`) |
| `xarch/yosys/` | Yosys scripts and raw `stat` results for 7-series, Cyclone V and ECP5 (complete PEs and single plane pairs) |
| `model/cost_model.py` | LUT cost model of the count stage (Eq. 5 of the article, Table 3) |
| `scripts/revision/make_tables.py` | Regenerates Tables 7, 8, 9, 13 and 16 from the raw results into `results/revision_tables/` |
| `figures/revision/` | Revised and new figures and the script that draws Figs. 2, 8 and 12 (files named Fig2, Fig7, Fig11 in the script) |

## Main parameters

| Parameter | Meaning |
|---|---|
| `N` | values per vector (8 or 16 in the article) |
| `K` | bits per value (8; also 4) |
| `CORE` | 0 conventional, 1 pure digital, 2 table-based (`mac_lut`), 3 Swap All, 4 block RAM |
| `G` | table group size (2, 3, 4) |
| `PIPE` | 1 adds the register between pair counts and merge (G3P) |
| `SIGNED` | 1 for two's complement operands (CORE 0 and 2) |
| `R`, `C` | array rows and columns |

## Reproducing the results

Requirements: AMD Vivado 2023.2, Python 3 with matplotlib (for figures), optionally Icarus Verilog 11+.

1. Reference model: `python3 model/mac_model.py`
2. All simulations, in the Vivado Tcl console with no project open:
   `cd <path-to>/bitlevel-mac-pe` then `source scripts/run_sim.tcl`. Every testbench prints PASS.
   With Icarus: `iverilog -g2012 -o t rtl/*.v tb/tb_mac.v && vvp t`
3. Implementation runs (each writes `results_*/results.csv` and the Vivado reports):

| Script | Article tables |
|---|---|
| `scripts/run_impl.tcl` | baseline run (8 values, 4 ns) |
| `scripts/run_sweep.tcl` | Table 4 (16 values at 4 ns, 8 values at 2.5 ns, 4-bit words) |
| `scripts/run4.tcl` | Tables 5–8 (pipelined PE, 3 ns run, 3 × 3 arrays, power from activity) |
| `scripts/run5.tcl` | Tables 5 and 7 (2.5 ns check, 4 × 4 and 6 × 6 arrays, DSP arrays), Section 8.2 ablation |
| `scripts/run6.tcl` | Tables 9 and 10 (signed PEs, 8 × 8 arrays) |

4. Figures: `python3 figures/scripts/mkfigs.py` and `python3 figures/scripts/graphical_abstract.py`.

Fmax is computed as 1 / (period − WNS) from a single run, so differences of a few percent are not
significant (article, Section 5.3). Power uses the SAIF flow of `run_impl.tcl` (`DO_SAIF 1`): post-route
functional simulation of 2,000 random cycles in xsim, with all design nets matched.

## How to cite

See `CITATION.cff`. Please cite the article and this repository (with its DOI once archived).

## Licence

MIT (see `LICENSE`).
