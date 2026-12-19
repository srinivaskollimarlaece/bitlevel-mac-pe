---
title: "Bit-level MAC project: step-by-step guide"
subtitle: "From zero to running every experiment of the paper"
---

# Who this guide is for

This guide is for a new team member who has not seen the project before. It explains, from the beginning:

1. what the project is about, in plain words (Part A);
2. how to install the tools on a Windows PC (Part B);
3. how to run every experiment of the paper, one command at a time, and what each output means (Parts C to F);
4. how the Vivado runs that produced the main tables are done (Part G);
5. where every table and figure of the paper comes from (Part H).

Do the parts **in order**. Type each command exactly as shown. Lines that start with `#` in a command box are comments: they explain the command and do not need to be typed. After each step, compare your screen with the **"You should see"** box. If something differs, look at Part I (problems and fixes) before going on. In the PDF, a long command is wrapped onto two lines with a small arrow; it is still **one** command. Typing it is the best way to learn; to copy and paste, use the file `START_HERE.md` (open it in Notepad), where every command is on one line.

**The paper:** K. Srinivasa Rao, K. Sana, "A LUT-Size-Aware Design Rule for Pipelined Bit-Level Multiply-Accumulate Units in FPGA Signal Processing", *Discover Electronics* (under revision), 2026.

**Note:** this guide was written for the first version of the paper; its section, table and figure numbers refer to that version. The FIR case study is now in `fir/case_study/`. The experiments added in the revision are described in `README.md` and `RUN7_INSTRUCTIONS.txt`.

**The code:** the folder `bitlevel-mac-pe` (in the zip file that came with this guide; also on GitHub at https://github.com/srinivaskollimarlaece/bitlevel-mac-pe).

**Time needed:** about one day for Parts A to F. Part G (Vivado) takes several hours of computer time, which can run overnight.


# Part A. What the project is about

## A.1 The problem in one paragraph

A **multiply-accumulate (MAC)** operation computes

  C = A1·B1 + A2·B2 + … + AN·BN

that is, it multiplies N pairs of numbers and adds the products. MAC is the core of FIR filters, convolution, and matrix multiplication, and therefore of signal processing and neural networks. An **FPGA** is a chip whose logic is configured by the user. It has two kinds of resources for arithmetic:

- **DSP blocks**: hard multipliers. Fast, but a chip has only a limited number of them, and they are often used by other parts of the system.
- **LUTs (look-up tables)**: small memories that can implement any logic function of a few inputs. A chip has many thousands of them. Multipliers built from LUTs are large and slow.

So the question is: **how do we build fast, small MAC units from LUTs only?**

## A.2 The bit-level idea (base design of Yang et al., 2025)

Instead of multiplying numbers, a **bit-level** MAC works on bits. Take the small example used everywhere in this project (four 4-bit numbers):

  A = (5, 3, 10, 12),  B = (6, 9, 3, 5)
  Conventional result: 5·6 + 3·9 + 10·3 + 12·5 = **147**

1. Write every number in binary and collect bit i of all numbers of A into a **bit plane** a_i. Do the same for B. With 4-bit numbers there are four planes a0…a3 and four planes b0…b3, each N = 4 bits wide.
2. For every pair of planes (a_i, b_j), AND the two planes and **count the ones**. This count says how many of the N products have a 1 in that bit position.
3. Each count is worth 2^(i+j). Add count·2^(i+j) over all pairs. The sum is exactly C = 147.

No multiplier is needed: only AND, counting, shifting, and adding. Part C.1 runs this example on your computer and prints every intermediate value.

## A.3 Our contribution: the LUT-size-aware design rule

Counting the ones of a long plane is itself expensive, so the planes are cut into **groups of G bits**. The count of one group is read from a small **count table** (a ROM). The address of this table is the G bits of a_i plus the G bits of b_j, that is **2G address bits**.

An FPGA LUT has k inputs (k = 6 on AMD UltraScale+ and 7-series; k = 4 on Lattice ECP5). A table with 2G address bits fits in **one LUT per output bit** only when 2G ≤ k. So the best group size is

  **G = ⌊k / 2⌋**  →  G = 3 for 6-input LUTs, G = 2 for 4-input LUTs.

The base design used G = 4 (8 address bits), which does not fit a LUT and wastes logic. This is the "design rule" in the title of the paper.

## A.4 The other parts of the contribution

- **Pipeline register (design "G3P").** Vivado's timing report showed where the slowest path is: between the table outputs and the merge of the counts. One extra register there lets the design run much faster (400 MHz on the AMD chip) with one more clock cycle of latency and no loss of throughput. The P in G3P means "pipelined".
- **Signed numbers.** A small change lets the same tables handle negative (two's complement) numbers.
- **FIR filter case study.** A 16-tap filter built from one G3P unit gives exactly the same output as a software model.
- **Cross-architecture check.** The rule was tested on a second FPGA family (Lattice ECP5, 4-input LUTs) with free open-source tools. There the rule predicts G = 2, and G = 2 was indeed the smallest. This is what makes it a *rule* and not a one-off result.

## A.5 The main results (what the paper claims)

| Claim | Where in the paper |
|---|---|
| On the AMD XCZU5EV, G3P meets a 400 MHz clock for 16 eight-bit values: 2.2 times the clock of a LUT-multiplier MAC | Table 6, Fig. 7 |
| Pipelining cuts LUTs by 11% and power by 18% compared with the unpipelined G = 3 design | Table 6 |
| Arrays of G3P units (3 × 3 to 6 × 6) run at 269–286 MHz | Table 8, Figs. 8–9 |
| On Lattice ECP5 the rule predicts G = 2 correctly; G2P is the smallest design there, at about 102 MHz | Tables 13–14, Fig. 11 |
| The FIR filter is bit-exact and delivers 400 million samples per second | Table 12, Fig. 10 |

The paper is also honest about the limits: on the AMD chip the conventional MAC with LUT multipliers is still **smaller** and uses **less energy** per operation. G3P wins on clock speed and throughput, not on area. Keep this in mind when you talk about the work.

## A.6 Words you will meet

| Word | Meaning |
|---|---|
| RTL / Verilog | The hardware description language of the designs (`.v` files) |
| Testbench (`tb_….v`) | Verilog code that feeds inputs to a design and checks its outputs; prints PASS or FAIL |
| Simulation | Running a testbench on the computer (no FPGA board needed) |
| Synthesis | Turning Verilog into LUTs and flip-flops |
| Place and route (implementation) | Placing those LUTs on the chip and connecting them; gives the real speed |
| Fmax | Highest clock frequency the design can run at |
| WNS (worst negative slack) | Timing margin. Positive = the clock constraint is met |
| PE (processing element) | One MAC unit plus its accumulator |
| Systolic array | A grid of PEs (for example 3 × 3) that multiplies matrices |
| Out-of-context | Implementation of a block without assigning chip pins |
| SAIF | A file of switching activity from simulation, used for accurate power estimates |
| N, K, G | Values per vector, bits per value, group size |

## A.7 Map of the folder

```
bitlevel-mac-pe/
├── START_HERE.md        this guide
├── run_all_checks.sh    runs every free-tool check with one command (Part F)
├── rtl/                 the hardware designs (Verilog)
│   ├── mac_conv.v         conventional MAC (multipliers)        CORE = 0
│   ├── mac_pure.v         base design, pure digital             CORE = 1
│   ├── mac_lut.v          count tables, group size G, PIPE      CORE = 2  ← our design
│   ├── mac_swapall.v      base design, Swap All                 CORE = 3
│   ├── mac_bram.v         count tables in block RAM             CORE = 4
│   ├── count_rom.v        one count table
│   ├── shift_add.v        shift and accumulate
│   ├── pe.v               processing element (CORE selects the MAC)
│   ├── systolic_array.v   R × C grid of PEs
│   └── pe_wrap.v, array_wrap.v   top modules for implementation
├── tb/                  testbenches for the designs above
├── model/mac_model.py   Python reference model (the idea of Part A.2 in software)
├── fir/                 FIR data; case study in fir/case_study/
├── xarch/               cross-architecture study: ECP5 and 7-series (Section 7)
├── scripts/             Vivado Tcl scripts (Part G)
├── xdc/                 clock constraint for Vivado
├── results/             all raw results and the paper tables as CSV files
├── figures/             figures 1–9 and the scripts that draw them
└── docs/RUN_GUIDE.txt   older, detailed notes on the Vivado scripts
```

**Parameters** used everywhere: `N` values per vector, `K` bits per value, `CORE` which MAC (table above), `G` group size, `PIPE` 1 = with the pipeline register, `SIGNED` 1 = negative numbers allowed, `R` and `C` array size.


# Part B. Install the tools (once)

All free tools run in **Ubuntu Linux inside Windows (WSL)**. Vivado runs in Windows itself (Part G).

## B.1 Install Ubuntu (WSL)

1. Click **Start**, type `PowerShell`, right-click **Windows PowerShell**, choose **Run as administrator**.
2. Type:

```
wsl --install -d Ubuntu-24.04
```

3. Restart the computer when asked.
4. After the restart an Ubuntu window opens (if not: Start → **Ubuntu 24.04**). It asks for a new **user name** and **password**. Choose simple ones and remember the password; it is needed for `sudo` commands. While you type the password, nothing appears on the screen: this is normal.

> You should see a prompt like `sana@PC:~$`. This is the Linux terminal. All commands of Parts B.2 to F are typed here.

## B.2 Install the open-source tools

In the Ubuntu window type (one line; it asks for your password):

```
sudo apt update && sudo apt install -y iverilog gtkwave yosys nextpnr-ecp5 fpga-trellis python3-numpy python3-matplotlib unzip
```

This takes 5–10 minutes. Then check the versions:

```
iverilog -V | head -1
yosys -V
nextpnr-ecp5 --version
python3 --version
```

> You should see: Icarus Verilog version 12.0, Yosys 0.33, nextpnr-ecp5 0.6, Python 3.12. These are the exact versions used in the paper.

| Tool | What it does |
|---|---|
| Icarus Verilog (`iverilog`, `vvp`) | Simulates Verilog |
| GTKWave | Shows waveforms (signals over time) |
| Yosys | Synthesizes Verilog into LUTs (open-source) |
| nextpnr-ecp5 | Places and routes for Lattice ECP5 chips; reports Fmax |
| Python with numpy and matplotlib | Reference model, FIR data, figures |

## B.3 Put the project folder into Ubuntu

1. Save the zip file `bitlevel-mac-pe_final.zip` in your Windows **Downloads** folder.
2. In the Ubuntu window type (replace `YourWindowsName` with your Windows user name, as shown in `C:\Users\…`):

```
cp /mnt/c/Users/YourWindowsName/Downloads/bitlevel-mac-pe_final.zip ~/
cd ~
unzip bitlevel-mac-pe_final.zip
cd bitlevel-mac-pe
ls
```

> You should see the folders `rtl tb model fir xarch scripts results figures …` and the files `START_HERE.md` and `run_all_checks.sh`.

**Useful tip:** `explorer.exe .` (with the dot) opens the current Ubuntu folder in Windows Explorer, so you can open files with Windows programs. **Every time you open a new Ubuntu window, first type `cd ~/bitlevel-mac-pe`.**

## B.4 Five Linux commands you need

| Command | Meaning |
|---|---|
| `cd folder` | go into a folder (`cd ..` goes up one level) |
| `ls` | list the files of the current folder |
| `cat file` | print a text file |
| `less file` | read a long file page by page (`q` to quit) |
| `pwd` | show which folder you are in |

Press the **Up arrow** to repeat an earlier command. Press **Ctrl + C** to stop a running command.


# Part C. Understand the arithmetic with the Python model

## C.1 Run the reference model

```
cd ~/bitlevel-mac-pe
python3 model/mac_model.py
```

It takes about 2 minutes (it tests 20,000 random vectors at the end).

> You should see, at the top:
>
> `A = [5, 3, 10, 12]   B = [6, 9, 3, 5]`
>
> `Conventional: 5x6 + 3x9 + 10x3 + 12x5 = 147`
>
> then the bit planes, the counts, the merged sums, `Accumulator: 147`, and every variant giving 147.
>
> In the middle: `PASS` for every variant on 20,005 vectors.
>
> At the end: a table of the sizing parameters for g = 4, 3, 2.

**What to learn here:**

- Follow the printed bit planes and counts with paper and pencil once. This is the whole idea of the bit-level MAC (Part A.2).
- In the last table, look at the row "Entries per table E = 2^(2g)": 256 entries for g = 4, 64 for g = 3, 16 for g = 2. 64 = 2^6 is exactly one 6-input LUT per output bit. This is the design rule (Part A.3).

Open `model/mac_model.py` in a text editor (for example Notepad++ or VS Code on Windows, via `explorer.exe .`) and read the functions `mac_pure` and `mac_lut`. They are short and commented.


# Part D. Simulate the hardware (Verilog)

Each command below has two parts joined by `&&`: `iverilog` compiles the Verilog files into a program, and `vvp` runs it. `-s` names the testbench, `-P` changes a parameter, and `-o` names the program file.

First make a folder for the simulation files:

```
cd ~/bitlevel-mac-pe
mkdir -p build
```

## D.1 The worked example on the real hardware designs

```
iverilog -g2012 -o build/tb_example -s tb_example rtl/*.v tb/tb_example.v && vvp -n build/tb_example
```

> You should see the result 147 from six designs (conventional, pure digital, Swap A&C, Swap All, G = 2, block RAM) and `EXAMPLE PASS`.

## D.2 All MAC designs, corner cases and 2,000 random vectors

```
iverilog -g2012 -o build/tb_mac -s tb_mac rtl/*.v tb/tb_mac.v && vvp -n build/tb_mac
```

> You should see one `PASS` line per design (8 designs, including G3P) and `ALL DESIGNS PASS`.

Repeat with 16 values per vector (the size used in most tables of the paper):

```
iverilog -g2012 -o build/tb_mac16 -s tb_mac -Ptb_mac.N=16 rtl/*.v tb/tb_mac.v && vvp -n build/tb_mac16
```

## D.3 Signed (negative) numbers

```
iverilog -g2012 -o build/tb_signed -s tb_mac_signed rtl/*.v tb/tb_mac_signed.v && vvp -n build/tb_signed
```

> You should see `ALL SIGNED DESIGNS PASS`.

## D.4 The systolic array

The worked 3 × 3 matrix example (Fig. 5 of the paper):

```
iverilog -g2012 -o build/tb_arrex -s tb_array_example rtl/*.v tb/tb_array_example.v && vvp -n build/tb_arrex
```

> You should see the result matrix `30 36 42 / 66 81 96 / 102 126 150` and `ARRAY EXAMPLE PASS`.

Random matrices on an array of G3P units (CORE = 2, G = 3, PIPE = 1):

```
iverilog -g2012 -o build/tb_arr -s tb_array -Ptb_array.CORE=2 -Ptb_array.G=3 -Ptb_array.PIPE=1 rtl/*.v tb/tb_array.v && vvp -n build/tb_arr
```

> You should see a line ending in `20 trials, 180 elements checked, 0 mismatches, latency 11 cycles -> PASS`.

**Exercise:** change the parameters (for example `CORE=0`, or `G=2`, or add `-Ptb_array.SIGNED=1`) and run again. Every combination should PASS. This shows that one parameterized code base serves all designs.

## D.5 Look at the waveforms

```
cd build
iverilog -g2012 -o tb_wave_pe -s tb_wave_pe ../rtl/*.v ../tb/tb_wave_pe.v && vvp -n tb_wave_pe
gtkwave wave_pe.vcd &
cd ..
```

GTKWave opens a window (on Windows 11 it opens directly; on Windows 10, install GTKWave for Windows and open `build\wave_pe.vcd` from Explorer). In the left panel click on the module, select signals such as `clk`, `valid_in`, `a`, `b`, `c`, click **Append**, then **Zoom Fit**. You see the three cores (conventional, G3, G3P) compute 147, 20, and 900, and G3P delivering each result **one cycle later** but at the same rate. This is Fig. 4 of the paper. `tb_wave_array.v` does the same for the 3 × 3 array (Fig. 5).


# Part E. The cross-architecture and FIR experiments

## E.1 FIR filter case study (paper Section 6.6, Table 12, Fig. 10)

The filter computes y[n] = h0·x[n] + h1·x[n−1] + … + h15·x[n−15]. That is a MAC of 16 values, so one PE with N = 16 computes one output per clock cycle.

```
cd ~/bitlevel-mac-pe/fir/case_study
python3 gen_fir.py
iverilog -g2012 -o tb_fir -s tb_fir ../../rtl/*.v tb_fir.v && vvp -n tb_fir
python3 mkfir.py
cd ../..
```

| Command | What it does |
|---|---|
| `gen_fir.py` | Designs the 16 coefficients (low-pass, Hamming window), makes a 2,000-sample test signal, computes the correct outputs in Python. Files: `h.hex`, `x.hex`, `y.hex` |
| `tb_fir.v` | Feeds the signal through a signed G3P PE and a signed conventional PE and compares all 2,000 outputs with `y.hex` |
| `mkfir.py` | Draws Fig. 10 (`fig_fir.pdf`) |

> You should see the coefficients `[0, 2, 3, -6, -17, 0, 63, 127, 127, 63, 0, -17, -6, 3, 2, 0]`, then `FIR PASS`, then `suppression 58.3 dB` (the unwanted high tone is reduced by 58 dB).

## E.2 Cross-architecture validation (paper Section 7, Tables 13–14, Fig. 11)

This tests the design rule on a different FPGA family with free tools. Each design is synthesized with Yosys and placed and routed with nextpnr for a Lattice ECP5 LFE5U-85F, three times with different random placement **seeds**.

**Why "tree-coded" adders:** Yosys, unlike Vivado, does not reorganize long chains of additions. The folder `xarch/rtl_tree/` contains versions of three files whose adders are written as balanced trees. They compute exactly the same result; first prove it:

```
cd ~/bitlevel-mac-pe
NR=100 bash xarch/run_tb_tree.sh
```

> You should see two lines ending in `-> PASS` (unsigned and signed). The paper used 1,500 random vectors (`NR=1500`, about 30–60 minutes).

Now place and route the G = 2 pipelined design (the one the rule predicts for 4-input LUTs) and the G = 3 pipelined design:

```
bash xarch/run_ecp5.sh g2p 2 2 1 tree
bash xarch/run_ecp5.sh g3p 2 3 1 tree
```

The arguments are: name, CORE, G, PIPE, coding. Each takes a few minutes.

> You should see, for each design, three lines like
>
> `ERROR: Max frequency for clock '…': 101.32 MHz (FAIL at 300.00 MHz)`.
>
> **This "ERROR" is expected.** The target of 300 MHz is deliberately too high for every design; the number before "MHz (FAIL" is the result (Fmax).

Read the LUT counts:

```
grep LUT4 xarch/out_tree/g2p/stat.txt xarch/out_tree/g3p/stat.txt
```

> G2P: 2,552 LUT4 at about 101–103 MHz. G3P: 3,832 LUT4. So on 4-input LUTs G = 2 is the smallest, as the rule predicts (Table 13).

Synthesis for AMD 7-series (6-input LUTs) with Yosys, LUT counts only (G, PIPE, CORE):

```
bash xarch/run_yosys_xc7.sh 3 1 2
grep -E "LUT[1-6] " xarch/results/stat_xilinx_C2_G3_P1.txt
```

Add the numbers of LUT1 to LUT6: the total is 1,783 for G = 3 pipelined. Try `2 1 2` and `4 1 2`: both give more LUTs (2,743 and 2,935). On 6-input LUTs G = 3 is the smallest, again as the rule predicts.

To repeat **all** ECP5 runs of Table 14 (about 1–2 hours): `bash xarch/run_all_ecp5.sh`. The results of the paper are in `xarch/results/ecp5_results.csv`.

Draw Fig. 11:

```
cd fir/case_study && python3 mkxarch.py && cd ../..
```


# Part F. Run everything with one command

After you have understood Parts C to E step by step, one script runs all of them again and gives a summary:

```
cd ~/bitlevel-mac-pe
bash run_all_checks.sh
```

It takes about 20–25 minutes. `bash run_all_checks.sh full` runs the full versions of the paper (1,500 vectors, all ECP5 designs); this takes 1–2 hours.

> You should see at the end:
>
> `SUMMARY: 17 checks passed, 0 failed`
>
> `ALL CHECKS PASS`
>
> together with the 7-series LUT counts (G = 3 smallest) and the ECP5 results (G = 2 smallest).

All output files are in `build/`; the summary is in `build/summary.txt`. If a check fails, the line names the log file to look at.


# Part G. Vivado runs (main results on the AMD XCZU5EV)

The main tables of the paper (Tables 5–11) come from **AMD Vivado 2023.2** on the Zynq UltraScale+ **XCZU5EV** (part `xczu5ev-sfvc784-1-e`). This device is supported by the free Vivado edition. Vivado runs on Windows; no FPGA board is needed.

## G.1 Prepare

1. Unzip `bitlevel-mac-pe_final.zip` also in Windows, into a folder **without spaces**, for example `C:\work\bitlevel-mac-pe`.
2. Start **Vivado 2023.2** (the normal window). At the bottom there is the **Tcl Console**. All commands of this part are typed there. Note: Tcl uses forward slashes `/` in paths, even on Windows.

## G.2 Simulation in Vivado (about 15 minutes)

In the Tcl Console, with no project open:

```
cd C:/work/bitlevel-mac-pe
source scripts/run_sim.tcl
```

> At the end, `results/sim_results.txt` lists 14 simulations and ends with `ALL SIMULATIONS PASS`. These are the same testbenches as Part D, now in the Vivado simulator.

## G.3 Implementation runs (several hours each)

Each script synthesizes and implements a list of designs, writes `results.csv`, and keeps all Vivado reports. Before starting: **set Windows never to sleep** (Settings → System → Power → Sleep: Never), because a sleeping PC stops the run.

| Command (Tcl Console) | What it produces | Time |
|---|---|---|
| `source scripts/run_impl.tcl` | First comparison: 8 PE designs and three 3 × 3 arrays, 8 values, 4 ns | 1–2 h |
| `source scripts/run_sweep.tcl` | 16 values; 2.5 ns clock; 4-bit words | 2–3 h |
| `source scripts/run4.tcl` | Pipelined G3P, 3 ns run, 3 × 3 arrays, power from simulation activity (Tables 5–8) | 2–3 h |
| `source scripts/run5.tcl` | 2.5 ns check, 4 × 4 and 6 × 6 arrays, DSP arrays (Tables 6–8) | 5–8 h |
| `source scripts/run6.tcl` | Signed PEs and 8 × 8 arrays (Tables 10–11) | 4–7 h |

Each script shows "DESIGN n of m" in the console. It can be stopped by creating an empty file `STOP.txt` in the project folder, and it continues where it stopped when you start it again.

**For learning, do one design by hand first** (about 10 minutes). In the Tcl Console:

```
cd C:/work/bitlevel-mac-pe
read_verilog [glob rtl/*.v]
synth_design -top pe_wrap -part xczu5ev-sfvc784-1-e -mode out_of_context -generic N=16 -generic K=8 -generic CORE=2 -generic G=3 -generic PIPE=1
create_clock -period 2.5 -name clk [get_ports clk]
opt_design
place_design
route_design
report_utilization
report_timing_summary
```

Read "CLB LUTs" in the utilization report (about 1,800 for G3P with 16 values) and **WNS** in the timing summary. Fmax = 1000 / (2.5 − WNS) MHz. A positive WNS at 2.5 ns means the design meets 400 MHz. Then type `start_gui` to see the placed design on the chip. Section 13 of `docs/RUN_GUIDE.txt` explains how to make the placement, timing, and power screenshots.

## G.4 Reading `results.csv`

Open the CSV file in Excel. One line per design. The important columns:

| Column | Meaning |
|---|---|
| `CLB_LUTs` | LUTs used (smaller is better) |
| `FFs_net` | flip-flops of the design |
| `DSPs` | DSP blocks (only the conventional DSP design uses them) |
| `WNS_ns` | timing margin; positive = clock met |
| `Fmax_MHz` | 1000 / (period − WNS) |
| `saif_dynamic_W` | dynamic power from simulated activity (the power figure used in the paper) |
| `saif_nets_matched` | should be close to 100% |

The results of the paper are already saved in `results/` (raw CSVs) and `results/paper_tables/` (one CSV per table). Compare your numbers with them. Differences of a few percent in Fmax are normal (Section 5.3 of the paper).


# Part H. Where each table and figure comes from

| Paper item | Source in the folder | How to regenerate |
|---|---|---|
| Table 1 (related work), Table 3 (designs), Table 4 (conditions) | `results/paper_tables/table_01.csv`, `table_02.csv`, `table_03.csv` | text tables |
| Table 2 (count-table parameters) | `model/mac_model.py`, last printed table | Part C |
| Table 5 (unpipelined PEs) | `table_04.csv` | `run_sweep.tcl`, `run4.tcl` |
| Tables 6, 7 (PEs with 16 values, derived metrics) | `table_05.csv`, `table_06.csv` | `run4.tcl`, `run5.tcl` |
| Table 8 (arrays) | `table_07.csv` | `run4.tcl`, `run5.tcl` |
| Table 9 (critical paths) | `table_08.csv` | timing reports of `run4.tcl` |
| Tables 10, 11 (signed PEs, 8 × 8 arrays) | `table_09.csv`, `table_10.csv`, `results/raw_run6/` | `run6.tcl` |
| Table 12 (FIR) | `fir/case_study/` | Part E.1 and Table 10 numbers |
| Tables 13, 14 (cross-architecture) | `xarch/results/` | Part E.2 |
| Tables 15, 16 (comparison with published work) | `table_11.csv`, `table_12.csv` | from the cited papers |
| Figs. 1–9 (diagrams, waveforms, result charts) | `figures/Figure_1.pdf` … `Figure_9.pdf`, data in `figures/data/` | `python3 figures/scripts/mkfigs.py` (the waveforms of Figs. 4–5 come from `tb/tb_wave_pe.v` and `tb/tb_wave_array.v`, Part D.5) |
| Fig. 10 (FIR) | `fir/case_study/mkfir.py` | Part E.1 |
| Fig. 11 (cross-architecture) | `fir/case_study/mkxarch.py` | Part E.2 |

The CSV file names keep the numbering of an earlier draft; `results/paper_tables/TABLE_NUMBERING.md` gives the mapping to the table numbers of the submitted paper.


# Part I. Problems and fixes

| Problem | Fix |
|---|---|
| `command not found: iverilog` (or yosys, nextpnr-ecp5) | Repeat the install command of Part B.2 |
| `No such file or directory` | You are in the wrong folder. Type `cd ~/bitlevel-mac-pe` and try again. `pwd` shows where you are |
| `cp: cannot stat '/mnt/c/Users/…'` | The Windows user name or file name is wrong. Type `ls /mnt/c/Users/` to see the names |
| `Permission denied` when running a `.sh` file | Start it with `bash`, as in this guide: `bash run_all_checks.sh` |
| nextpnr prints `ERROR: Max frequency … FAIL at 300.00 MHz` | Expected; the number before "MHz (FAIL" is the result (Part E.2) |
| GTKWave does not open | On Windows 10, install GTKWave for Windows and open the `.vcd` file from Explorer |
| Vivado: `part xczu5ev-sfvc784-1-e is not available` | Re-run the Vivado installer and add the Zynq UltraScale+ MPSoC devices |
| Vivado run very slow or stopped | The PC went to sleep; set sleep to Never and restart the script (it continues) |
| A simulation prints FAIL | Do not change the files. Send the log file (in `build/`) to K. Srinivasa Rao |


# Part J. Suggested learning plan

| Day | What to do | Goal |
|---|---|---|
| 1 | Read Part A and the paper's Sections 1–4. Install the tools (Part B). Run Part C and follow the worked example by hand | Understand bit planes, counts, and the rule G = ⌊k/2⌋ |
| 2 | Part D. Open `rtl/mac_lut.v` and find the count tables, the `PIPE` register, and the `SIGNED` part. Look at the waveforms | Connect the idea to the Verilog |
| 3 | Part E and Part F. Read the paper's Sections 6.6 and 7 | Reproduce the new results of the paper yourself |
| 4 | Part G.3 by hand for one design; start `run4.tcl` overnight | See where the main tables come from |
| 5 | Compare your Vivado numbers with `results/paper_tables/`. Read Sections 8–9 of the paper (comparison, limitations) | Be able to explain and defend every number |

**Before the paper is submitted**, the journal's declaration says the authors reviewed the scripts, logs, and results. Completing Parts C to F (and checking that every step passes) is that review.
