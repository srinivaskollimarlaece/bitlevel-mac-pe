"""Generate the FIR case-study data: 16-tap low-pass coefficients (h.hex), 2,000-sample signed 8-bit test signal (x.hex),
reference outputs (y.hex, 20-bit two's complement) and sig.npy for the figure script mkfir.py."""
import numpy as np
rng = np.random.default_rng(7)
N = 16; S = 2000; W = 20
n = np.arange(N) - (N - 1) / 2
h = np.sinc(2 * 0.2 * n) * np.hamming(N); h = h / np.sum(h)
hq = np.clip(np.round(h * 127 / np.max(np.abs(h))), -128, 127).astype(int)
t = np.arange(S)
x = 0.45 * np.sin(2 * np.pi * 0.03 * t) + 0.35 * np.sin(2 * np.pi * 0.37 * t) + 0.1 * rng.standard_normal(S)
xq = np.clip(np.round(x / np.max(np.abs(x)) * 127), -128, 127).astype(int)
xq[500:520] = -128                       # run of the most negative value
y = np.array([sum(hq[k] * (xq[i - k] if i - k >= 0 else 0) for k in range(N)) for i in range(S)])
open('h.hex', 'w').write('\n'.join('%02x' % (v & 0xff) for v in hq) + '\n')
open('x.hex', 'w').write('\n'.join('%02x' % (v & 0xff) for v in xq) + '\n')
open('y.hex', 'w').write('\n'.join('%05x' % (v & ((1 << W) - 1)) for v in y) + '\n')
np.save('sig.npy', np.vstack([xq, y]))
print('coefficients:', [int(v) for v in hq])
