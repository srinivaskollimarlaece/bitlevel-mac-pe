# bitlevel-mac-pe

Verilog sources, testbenches, reference model, Vivado scripts, result tables and figure scripts for the article

> K. Srinivasa Rao, K. Sana, S. Kannappan, "A LUT-matched, pipelined bit-level multiply-accumulate processing
> element for high-clock FPGA systolic arrays", submitted to *Microprocessors and Microsystems*, 2026.

The repository contains everything needed to regenerate every table and figure of the article on an
AMD Zynq UltraScale+ XCZU5EV (part `xczu5ev-sfvc784-1-e`) with Vivado 2023.2.

## Main result

| PE, 16 eight-bit values per vector | LUTs | Estimated Fmax (2.5 ns run) |
|---|---|---|
| Conventional, LUT multipliers | 1,463 | 196 MHz |
| Bit-level, pure digital (base design) | 2,115 | 284 MHz |
| **Proposed G3P (3-bit tables, pipelined)** | **1,842** | **433 MHz (400 MHz constraint met)** |
| Proposed G3P, signed | 1,829 | 410 MHz (400 MHz constraint met) |

With 16 values per PE, the G3P arrays from 3 × 3 to 6 × 6 are the only arrays tested that meet 250 MHz
(about 269 MHz); the 6 × 6 array delivers 154.7 GMAC/s. The conventional PE remains smaller and more
energy-efficient; see the article for the full comparison and its limits.

## Contents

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
