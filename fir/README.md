# FIR filter data

Two data sets are kept apart:

| Folder | Used for |
|---|---|
| `fir/` (this folder) | Controlled comparison of the revision (`scripts/run7.tcl`): `gen_fir.py` writes `h.hex`, `x.hex`, `y.hex` (signed) and `xu.hex`, `hu.hex` (unsigned) for the complete FIR filter `rtl/fir_top.v` (Table 13), its bit-exact test `tb/tb_fir_top.v`, and the application-activity power runs (`tb/tb_power_app.v`, `tb/tb_power_fir.v`, Table 7). Same 16 low-pass coefficients as the case study; test signal with the same two tones (0.03 and 0.37 cycles/sample) and noise, without the run of -128. |
| `fir/case_study/` | FIR case study of Fig. 11: test signal with the run of -128, bit-exact test of the signed cores `tb_fir.v`, figure scripts. |

Test of the complete filter (from this folder):

    iverilog -g2012 -o tbft -s tb_fir_top ../rtl/*.v ../tb/tb_fir_top.v && vvp -n tbft     # expect: FIR PASS
