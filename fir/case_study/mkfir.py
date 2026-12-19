"""FIR case-study figure: (a) input and filtered output (time), (b) magnitude spectra. Data: sig.npy (bit-exact RTL outputs)."""
import numpy as np, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family': ['Liberation Sans', 'DejaVu Sans'], 'font.size': 8, 'pdf.fonttype': 42})
INK = '#111111'; ACC = '#1f5fbf'; GRAY = '#9a9a9a'
xq, y = np.load('sig.npy')
fig, ax = plt.subplots(1, 2, figsize=(7.48, 2.3))
n = np.arange(200, 320)
ax[0].plot(n, xq[n] / 128, color=GRAY, lw=0.9, label='Input x[n] (8-bit)')
ax[0].plot(n, y[n] / np.abs(y).max(), color=ACC, lw=1.4, label='Output y[n] (G3P-S)')
ax[0].set_xlabel('Sample index n'); ax[0].set_ylabel('Normalized amplitude'); ax[0].set_title('(a) Time domain', fontsize=8, loc='left')
ax[0].legend(frameon=False, fontsize=7, loc='lower left')
def spec(v):
    v = v[100:1900] - np.mean(v[100:1900]); w = np.hanning(len(v)); F = np.abs(np.fft.rfft(v * w))
    return np.fft.rfftfreq(len(v)), 20 * np.log10(F / F.max() + 1e-9)
f, X = spec(xq.astype(float)); f2, Y = spec(y.astype(float))
ax[1].plot(f, X, color=GRAY, lw=0.8, label='Input'); ax[1].plot(f2, Y, color=ACC, lw=1.2, ls='-', label='Output')
ax[1].set_xlim(0, 0.5); ax[1].set_ylim(-80, 5)
ax[1].set_xlabel('Normalized frequency (cycles/sample)'); ax[1].set_ylabel('Magnitude (dB)')
ax[1].set_title('(b) Spectrum', fontsize=8, loc='left'); ax[1].legend(frameon=False, fontsize=7, loc='upper right')
for a in ax:
    a.spines[['top', 'right']].set_visible(False); a.tick_params(labelsize=7)
fig.tight_layout()
fig.savefig('fig_fir.pdf', bbox_inches='tight', pad_inches=0.03); fig.savefig('fig_fir.png', dpi=600, bbox_inches='tight', pad_inches=0.03)
# attenuation of the 0.37 component
def amp(v, f0):
    v = v[100:1900].astype(float); k = np.arange(len(v)); return abs(np.sum(v * np.exp(-2j * np.pi * f0 * k)))
a_in = amp(xq, 0.37) / amp(xq, 0.03); a_out = amp(y, 0.37) / amp(y, 0.03)
print('stopband tone relative to passband tone: input %.1f dB, output %.1f dB, suppression %.1f dB' % (20*np.log10(a_in), 20*np.log10(a_out), 20*np.log10(a_in/a_out)))
