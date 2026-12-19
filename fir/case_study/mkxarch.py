"""Cross-architecture figure: (a) LUTs vs group size G, normalised to the best G, for three FPGA families (unpipelined);
(b) same for pipelined PEs; (c) ECP5 Fmax (mean of 3 seeds, range as error bar), unpipelined vs pipelined (tree-coded RTL)."""
import numpy as np, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family': ['Liberation Sans', 'DejaVu Sans'], 'font.size': 8, 'pdf.fonttype': 42})
ACC = '#1f5fbf'; GRAY = '#7a7a7a'; LG = '#b9b9b9'
G = [2, 3, 4]
unp = {'UltraScale+ (6-LUT), Vivado, routed': [2817, 1981, 2835],
       '7-series (6-LUT), Yosys, synthesis': [2862, 2123, 3461],
       'ECP5 (4-LUT), Yosys + nextpnr, routed': [3926, 5033, 6192]}
pip = {'7-series (6-LUT), Yosys, synthesis': [2743, 1783, 2935],
       'ECP5 (4-LUT), Yosys + nextpnr, routed': [2552, 3832, 4572]}
sty = {'UltraScale+ (6-LUT), Vivado, routed': dict(color=GRAY, marker='s', ls='-'),
       '7-series (6-LUT), Yosys, synthesis': dict(color=LG, marker='^', ls='--'),
       'ECP5 (4-LUT), Yosys + nextpnr, routed': dict(color=ACC, marker='o', ls='-', lw=1.6)}
fig, ax = plt.subplots(1, 3, figsize=(7.48, 2.35), gridspec_kw=dict(width_ratios=[1, 1, 1.05]))
for k, (a, d, t) in enumerate([(ax[0], unp, '(a) Unpipelined PEs'), (ax[1], pip, '(b) Pipelined PEs')]):
    for name, v in d.items():
        v = np.array(v, float); a.plot(G, v / v.min(), label=name, ms=4, **{**dict(lw=1.1), **sty[name]})
    a.set_xticks(G); a.set_xlabel('Group size G (bits)'); a.set_title(t, fontsize=8, loc='left')
    a.set_ylim(0.9, 1.9)
ax[0].set_ylabel('LUTs relative to best G')
h, l = ax[0].get_legend_handles_labels()
fig.legend(h, l, loc='lower center', ncol=3, frameon=False, fontsize=6.8, bbox_to_anchor=(0.5, -0.06))
f_unp = {2: [76.60, 73.98, 77.21], 3: [87.05, 87.80, 86.68], 4: [83.02, 84.19, 82.07]}
f_pip = {2: [101.32, 102.69, 102.70], 3: [104.52, 105.10, 99.20], 4: [101.98, 99.18, 101.79]}
conv = [93.19, 92.10, 93.72]
x = np.arange(3); w = 0.36
for off, d, c, lab in [(-w/2, f_unp, LG, 'Unpipelined'), (w/2, f_pip, ACC, 'Pipelined')]:
    m = [np.mean(d[g]) for g in G]; lo = [np.mean(d[g]) - min(d[g]) for g in G]; hi = [max(d[g]) - np.mean(d[g]) for g in G]
    ax[2].bar(x + off, m, w, color=c, label=lab, yerr=[lo, hi], capsize=2, error_kw=dict(lw=0.6))
ax[2].axhline(np.mean(conv), color=GRAY, ls='--', lw=0.8); ax[2].text(-0.55, np.mean(conv) - 8, 'Conv-LUT', ha='left', fontsize=6.5, color=GRAY)
ax[2].set_xticks(x); ax[2].set_xticklabels(['G = 2', 'G = 3', 'G = 4']); ax[2].set_ylabel('ECP5 Fmax (MHz)')
ax[2].set_ylim(0, 135); ax[2].set_title('(c) ECP5 Fmax, 3 seeds', fontsize=8, loc='left'); ax[2].legend(frameon=False, fontsize=6.8, loc='upper right', ncol=2)
for a in ax:
    a.spines[['top', 'right']].set_visible(False); a.tick_params(labelsize=7)
fig.tight_layout(rect=(0, 0.06, 1, 1))
fig.savefig('fig_xarch.pdf', bbox_inches='tight', pad_inches=0.03); fig.savefig('fig_xarch.png', dpi=600, bbox_inches='tight', pad_inches=0.03)
print('ok')
