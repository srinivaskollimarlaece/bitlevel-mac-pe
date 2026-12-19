---
title: "Run guide for the revised paper: Vivado (AMD) and Quartus (Intel)"
subtitle: "bitlevel-mac-pe, revision for Discover Electronics"
---

# 0. What this package is

This folder contains everything used for the revised paper "A LUT-Size-Aware Design Rule for Pipelined Bit-Level Multiply-Accumulate Units in FPGA Signal Processing":

| Folder or file | Contents |
|---|---|
| `rtl/` | Verilog of all cores, PEs, arrays, and the complete FIR filter `fir_top.v` |
| `tb/` | Testbenches (self-checking) |
| `scripts/run7.tcl` | **Vivado** run of the revision (Tables 7, 8, 9, 13 and Figs. 8, 9 of the paper) |
| `scripts/wave_g3p.tcl` | **Vivado** waveform of Fig. 4 |
| `scripts/quartus_run.tcl`, `run_quartus.bat` | **Quartus** run on Intel Cyclone V (new, placed and routed) |
| `results/raw_run7/` | The Vivado results already used in the paper |
| `xarch/` | Yosys / nextpnr flows for 7-series, Cyclone V, ECP5 |
| `fir/` | FIR data; `fir/case_study/` is the FIR case study of Fig. 11 |

**Important:** the Vivado results of the paper already exist (`results/raw_run7/`). Running Vivado again is only needed if you want to reproduce them yourself. The **Quartus run is new**: its results will be added to the paper (Section 7, Intel placed and routed).

## 0.1 Where to put the folder

1. Extract the zip to a short path **without spaces**, for example `C:\work\bitlevel-mac-pe`.
   Check that you see the folders `rtl`, `tb`, `scripts` directly inside `C:\work\bitlevel-mac-pe` (not one level deeper).
2. Set the PC so that it does not sleep: *Settings → System → Power → Screen and sleep → When plugged in, put my device to sleep after: **Never***.
3. Run Vivado and Quartus **one after the other**, not at the same time (both use all processor cores and a lot of memory).

# 1. Quartus (Intel Cyclone V) - new run

## 1.1 Install Quartus Prime Lite (free)

1. Download *Quartus Prime Lite Edition* (version 23.1 or newer, Windows) from the Altera download centre. Use the "Quartus Prime Installer (Recommended)".
2. In the installer select only **Quartus Prime Lite Edition** and **Cyclone V device support**. Questa (simulator) is not needed.
3. Install to a folder without spaces, for example `C:\altera_lite\25.1std`.
4. Start Quartus once from the Start menu. If it asks about a licence, choose *"Run the Quartus Prime software"* (the Lite edition needs no licence). Close it again.

## 1.2 Start the run

1. Open the folder `C:\work\bitlevel-mac-pe`.
2. **Double-click `run_quartus.bat`.** A black window opens and shows lines like

        [10:15:02] Q3 table G = 2 ...
        [10:16:40] prop_g3p seed 1: compiling ...
        [10:19:55]   prop_g3p seed 1: ALMs 1352, ALUTs 2010, WNS -2.104 ns, Fmax 216.3 MHz (3.2 min)

3. Do not close the window. Expected time: **2 to 4 hours** (51 compilations of about 2 to 5 minutes each).
4. At the end it prints `ALL DONE`. Press a key to close the window.

If the window says *"Quartus was not found"*: open `run_quartus.bat` in Notepad and write the full path of `quartus_sh.exe` in the line `set "QSH="`, for example
`set "QSH=C:\altera_lite\25.1std\quartus\bin64\quartus_sh.exe"`, save, and double-click it again.

## 1.3 What the run does

| Part | Designs | Result folder |
|---|---|---|
| Q3 | one count table T_G for G = 2, 3, 4 (mapping into ALMs) | `results_quartus/q_table` |
| Q1 | the 12 PEs of Table 7 (Conv-DSP, Conv-LUT, Base-PD, G2, G3, G4, each without and with the pipeline register), 3 fitter seeds each | `results_quartus/q_pe` |
| Q2 | the 4 complete FIR filters of Table 13, 3 seeds each | `results_quartus/q_fir` |

Device: Cyclone V 5CSEMA5F31C6 (fastest speed grade, 32,070 ALMs). Same RTL, same 2.5 ns constraint as Vivado; block-RAM and ROM inference switched off so that the tables stay in logic (as in Vivado); DSP blocks only for the two Conv-DSP designs. All ports except the clock are virtual pins, which is the Quartus equivalent of the out-of-context runs in Vivado. For every compilation the script records ALMs and ALUTs after synthesis and after fitting, registers, DSP blocks, worst slack (WNS), total negative slack (TNS), failing endpoints, Fmax, and the ten worst paths in detail.

## 1.4 Stopping and continuing

- To stop: create an empty file `STOP.txt` in `C:\work\bitlevel-mac-pe` (right-click → New → Text Document → name it STOP.txt). The run stops after the current design. Or simply close the window.
- To continue: delete `STOP.txt` and double-click `run_quartus.bat` again. Finished designs are skipped.

## 1.5 Send the results

Right-click the folder `results_quartus` → *Send to → Compressed (zipped) folder*, and upload `results_quartus.zip` in the chat.

# 2. Vivado (AMD UltraScale+) - optional, reproduces Tables 7 to 9 and 13

Only needed if you want to reproduce the Vivado results yourself; they are already in `results/raw_run7/`.

1. Start **Vivado 2023.2** (the normal window, no project open).
2. At the bottom, click the **Tcl Console** tab and type, line by line (press Enter after each line; use forward slashes `/`):

        cd C:/work/bitlevel-mac-pe
        source scripts/run7.tcl

3. Expected time: **4 to 6 hours**. Parts C (technology mapping) and D (building blocks) come first, then A (12 PEs × 3 strategies), B (4 FIR filters × 3 strategies) and E (arrays, optional).
4. To stop: create `STOP.txt` in the folder as above, or close Vivado. To continue: delete `STOP.txt`, open Vivado and type the same two lines again.
5. Results: folder `results_run7`. Zip and send it as above.

Part E (3 × 3 arrays with power) is the longest and is optional. To skip it, open `scripts/run7.tcl` in Notepad and change the line
`set RUN_PARTS   {A B C D E}` to `set RUN_PARTS   {A B C D}`.

## 2.1 The waveform of Fig. 4

In the Vivado Tcl Console:

        cd C:/work/bitlevel-mac-pe
        source scripts/wave_g3p.tcl

Then click **Zoom Fit** in the waveform window. The output `c` shows 147, 30, 900.

# 3. Checks without vendor tools (optional)

In Ubuntu or WSL with `iverilog`, `yosys`, `nextpnr-ecp5`, `python3`:

        cd bitlevel-mac-pe
        bash run_all_checks.sh

Every step prints PASS or FAIL. Quick tests of the revision cores:

        iverilog -g2012 -o tbp -s tb_pipe rtl/*.v tb/tb_pipe.v && vvp -n tbp            # 10 pipelined cores: PASS
        cd fir && iverilog -g2012 -o tbft -s tb_fir_top ../rtl/*.v ../tb/tb_fir_top.v && vvp -n tbft   # FIR PASS

# 4. Common problems

| Problem | What to do |
|---|---|
| Vivado: `invalid command name "C:/..."` | You typed the path without `cd`. Type `cd C:/work/bitlevel-mac-pe` first. |
| Vivado: `couldn't read file "scripts/run7.tcl"` | The folder is one level too deep. Use the folder that directly contains `scripts`. |
| Vivado: `part xczu5ev... is not installed` | Install Zynq UltraScale+ MPSoC device support (Vivado → Help → Add Design Tools or Devices). |
| Vivado closed by itself | Open it again and run the same two lines; it continues. |
| Quartus: device not found / Cyclone V missing | Re-run the Quartus installer and add Cyclone V device support. |
| Disk full | Each Quartus design needs about 0.5 GB while it compiles; the folder is deleted afterwards. Keep 10 GB free. |
