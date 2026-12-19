"""Data of the FIR case study and of the application-activity power runs.

Writes, in this folder:
  h.hex   16 signed 8-bit coefficients (low-pass, Hamming window, cutoff 0.2)
  x.hex   2,000 signed 8-bit samples: two tones (0.03 and 0.37 cycles/sample) + noise
  y.hex   2,000 reference outputs, y[n] = sum h[m] x[n-m] (20-bit two's complement)
  xu.hex, hu.hex  the same signal as unsigned (offset-binary) samples, and
                  unsigned taps (magnitudes), for the activity of unsigned PEs
"""
import numpy as np, os
here = os.path.dirname(os.path.abspath(__file__))
N, K, NS = 16, 8, 2000
W = 2 * K + 4

m = np.arange(N)
hid = 2 * 0.2 * np.sinc(2 * 0.2 * (m - (N - 1) / 2)) * np.hamming(N)
h = np.round(hid / np.abs(hid).max() * 127).astype(int)

rng = np.random.default_rng(1)
n = np.arange(NS)
s = 0.6 * np.sin(2 * np.pi * 0.03 * n) + 0.3 * np.sin(2 * np.pi * 0.37 * n) + 0.03 * rng.standard_normal(NS)
x = np.clip(np.round(s * 127), -128, 127).astype(int)
y = np.array([sum(h[k] * x[i - k] for k in range(N) if i - k >= 0) for i in range(NS)])

def wr(name, vals, bits):
    with open(os.path.join(here, name), 'w') as f:
        for v in vals:
            f.write('%0*x\n' % ((bits + 3) // 4, int(v) & ((1 << bits) - 1)))
wr('h.hex', h, K); wr('x.hex', x, K); wr('y.hex', y, W)
wr('xu.hex', x + 128, K); wr('hu.hex', np.abs(h), K)
print('coefficients:', [int(v) for v in h])
print('max |y| =', int(np.abs(y).max()), ' (fits %d bits signed)' % W)
