# Raw Vivado result files

Place here the `results.csv` file and the `reports/` folder of every run, exactly as written by the scripts:

| Folder to copy (from the run directory) | Script | Paper tables |
|---|---|---|
| `results/` | `run_impl.tcl` | baseline (8 values, 4 ns) |
| `results_n16/`, `results_fast/`, `results_k4/` | `run_sweep.tcl` | Table 4 |
| `results_run4_n16/`, `results_run4_n16_3ns/` | `run4.tcl` | Tables 5–8 |
| `results_run5_*` and `results_run5_all.csv` | `run5.tcl` | Tables 5, 7; Section 8.2 |
| `results_run6_*` and `results_run6_all.csv` | `run6.tcl` | Tables 9, 10 |

Column meanings: `CLB_LUTs`, `FFs_net` (flip-flops without the timing wrapper), `DSPs`, `RAMB18`, `period_ns`,
`WNS_ns`, `Fmax_MHz` = 1/(period − WNS), `logic_levels`, `power_dynamic_W` (vectorless),
`saif_dynamic_W` (from post-route switching activity), `saif_nets_matched`.
