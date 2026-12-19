# FIR filter case study (revised paper Section 6.7, Fig. 11; Fig. 12 drawn by mkxarch.py)

16-tap FIR filter y[n] = sum_k h[k] x[n-k] computed by one PE (N = 16, K = 8, signed).
`gen_fir.py` generates the coefficients (`h.hex`), the 2,000-sample test signal (`x.hex`) and the reference outputs (`y.hex`); `mkfir.py` draws Fig. 11 and `mkxarch.py` draws the cross-architecture figure of the first version;
`tb_fir.v` feeds a tapped delay line into the signed G3P core and the signed conventional core and compares every output.

    iverilog -g2012 -o tbf -s tb_fir ../../rtl/*.v tb_fir.v && vvp -n tbf     # expect: FIR PASS
