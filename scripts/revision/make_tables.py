"""Generate the LaTeX tables of the revision from the raw Run 7 / Yosys results (no number typed by hand)."""
import csv, statistics as st, re, os, sys
from collections import defaultdict
import pathlib
ROOT = pathlib.Path(__file__).resolve().parents[2]
RUN7 = ROOT / 'results' / 'raw_run7'
YS = ROOT / 'xarch' / 'yosys'
OUTDIR = ROOT / 'results' / 'revision_tables'
OUTDIR.mkdir(exist_ok=True)
D = str(RUN7)
WRAP_FF = 260            # input/output registers of pe_wrap (excluded, as in the original tables)
rows = list(csv.DictReader(open(f'{D}/results_run7.csv')))
by = defaultdict(list)
for r in rows:
    by[r['variant']].append(r)
def f(x): return float(x)
def num(x): return '{:,}'.format(int(round(x)))
PE = [('pe_conv_dsp', 'Conv-DSP', 2), ('pe_conv_dsp_p', 'Conv-DSP-P', 3),
      ('pe_conv_lut', 'Conv-LUT', 2), ('pe_conv_lut_p', 'Conv-LUT-P', 3),
      ('pe_base_pure', 'Base-PD', 2), ('pe_base_pure_p', 'Base-PD-P', 3),
      ('pe_prop_g2', 'G2', 2), ('pe_prop_g2p', 'G2P', 3),
      ('pe_prop_g3', 'G3', 2), ('pe_prop_g3p', 'G3P', 3),
      ('pe_prop_g4', 'G4 (Base-AC)', 2), ('pe_prop_g4p', 'G4P', 3)]
out = {}

def table(caption, label, cols, body, note, fontsize='\\footnotesize', sep='2.5pt', fit=False):
    env = 'sidewaystable' if fit else 'table'
    t = ['\\begin{%s}%s' % (env, '' if fit else '[!htbp]'), '\\caption{%s}\\label{%s}' % (caption, label),
         '%s\\setlength{\\tabcolsep}{%s}\\renewcommand{\\arraystretch}{1.12}' % (fontsize, sep),
         '\\begin{tabular}{@{}%s@{}}' % cols, '\\toprule'] + body + ['\\botrule', '\\end{tabular}',
         '\\footnotetext{Note: %s}' % note, '\\end{%s}' % env]
    return '\n'.join(t)

# ---------------- Table A: controlled comparison of the 12 PEs ----------------
body = ['PE & Lat. & \\multicolumn{2}{c}{LUTs} & CLBs & FFs & Est. Fmax (MHz) & Meets & \\multicolumn{2}{c}{Power (mW)} \\\\',
        '\\cmidrule(lr){3-4}\\cmidrule(lr){9-10}',
        ' & & synth. & routed, mean (range) & & & mean (range) & 400 MHz & random & signal \\\\', '\\midrule']
stats = {}
for v, name, lat in PE:
    rs = by[v]; s1 = rs[0]
    L = [int(r['LUTs']) for r in rs]; Fm = [f(r['est_Fmax_MHz']) for r in rs]; C = [int(r['CLBs']) for r in rs]
    met = sum(r['met'] == 'yes' for r in rs)
    pr = f(s1['p150_random_dyn_W']) * 1000; pa = f(s1['p150_app_dyn_W']) * 1000
    stats[v] = dict(L=st.mean(L), Lmin=min(L), Lmax=max(L), F=st.mean(Fm), Fmin=min(Fm), Fmax=max(Fm), C=st.mean(C),
                    FF=int(s1['FFs']) - WRAP_FF, synth=int(s1['synth_LUTs']), pr=pr, pa=pa, met=met, dsp=int(s1['DSPs']))
    s_ = stats[v]
    lut = '%s (%s--%s)' % (num(s_['L']), num(s_['Lmin']), num(s_['Lmax'])) if s_['Lmin'] != s_['Lmax'] else num(s_['L'])
    if s_['dsp']: lut += ' + %d DSP' % s_['dsp']
    body.append('%s & %d & %s & %s & %d & %s & %.0f (%.0f--%.0f) & %d/3 & %.0f & %.0f \\\\' % (
        name, lat, num(s_['synth']), lut, round(s_['C']), num(s_['FF']), s_['F'], s_['Fmin'], s_['Fmax'], met, pr, pa))
    if v.endswith('_p') and v != PE[-1][0]:
        body.append('\\addlinespace[2pt]')
out['tab_abl'] = table(
    'Controlled comparison of PEs with 16 values of 8 bits on the XCZU5EV: every design implemented at the same 2.5 ns constraint with three implementation strategies',
    'tab:abl', 'lrrrrrrrrr', body,
    'G3P: proposed PE. Lat.: core latency in clock cycles. Synth.: LUTs after synthesis; routed: LUTs after placement and routing, mean and range over the three strategies of Table~\\ref{tab:4}. CLBs: occupied configurable logic blocks (8 LUTs and 16 flip-flops each), mean over the strategies. FFs: flip-flops of the PE after routing (strategy s1), the 260 wrapper registers excluded. Est. Fmax $=1/(2.5\\,\\mathrm{ns}-\\mathrm{WNS})$; Meets 400 MHz: number of the three runs whose routed design met the 2.5 ns constraint. Power: dynamic power of the routed design (strategy s1) re-timed to 150 MHz, which every design meets, with switching activity simulated for 2,000 cycles of uniformly random operands (random) and of a sampled two-tone signal against fixed filter coefficients (signal); all design nets matched. Suffix -P: one pipeline register added; G4 is the Swap A\\&C table design of Yang et al.~\\cite{yang}.',
    fontsize=r'\footnotesize', sep='2pt', fit=True)
open(OUTDIR / 'stats.txt', 'w').write(repr(stats))

# ---------------- Table B: timing detail (strategy s1) ----------------
desc = {'pe_conv_dsp': 'Adder tree after the DSP blocks',
        'pe_conv_dsp_p': 'Inside one DSP block (multiplier to post-adder)',
        'pe_conv_lut': 'Adder tree of the 16 products',
        'pe_conv_lut_p': 'LUT multiplier to product or group-sum register',
        'pe_base_pure': 'Counting and merge',
        'pe_base_pure_p': 'Reset net',
        'pe_prop_g2': 'Tables, group adder, and merge',
        'pe_prop_g2p': 'Reset net',
        'pe_prop_g3': 'Tables, group adder, and merge',
        'pe_prop_g3p': 'Reset net; data: merge, +0.226 ns, 7 levels',
        'pe_prop_g4': 'Tables, group adder, and merge',
        'pe_prop_g4p': 'Tables and group adder to pair-count register'}
body = ['PE & WNS & TNS & Fail. & Delay & Logic & Route & Logic & Worst path \\\\',
                ' & (ns) & (ns) & endp. & (ns) & (ns) & (ns) & levels & \\\\', '\\midrule']
for v, name, lat in PE:
    s = by[v][0]
    body.append('%s & %+.3f & %.1f & %s & %.2f & %.2f & %.2f & %s & %s \\\\' % (
        name, f(s['WNS_ns']), f(s['TNS_ns']), s['TNS_fail_endpoints'], f(s['crit_datapath_ns']), f(s['crit_logic_ns']),
        f(s['crit_route_ns']), s['crit_levels'], desc[v]))
out['tab_timing'] = table('Post-route timing of the PEs of Table~\\ref{tab:abl} at the 2.5 ns constraint (strategy s1)', 'tab:timing',
    'lrrrrrrr>{\\RaggedRight\\arraybackslash}p{95pt}', body,
    'WNS, TNS: worst and total negative slack; fail. endp.: number of endpoints with negative slack; delay: data-path delay of the worst path, split into cell (logic) and routing (route) delay. Worst path: stage of the worst path; reset net: the synchronous reset of the data registers, 0 logic levels; unpipelined bit-level paths run from an input register to the merged-sum register. A positive WNS means that the 2.5 ns (400 MHz) constraint is met. From the post-route timing reports of Vivado 2023.2.',
    fontsize=r'\scriptsize', sep='2pt')

# ---------------- Table C: complete FIR filters ----------------
FIR = [('fir_dsp', 'Conv-DSP'), ('fir_lut', 'Conv-LUT'), ('fir_lut_p', 'Conv-LUT-P'), ('fir_g3p', 'G3P (proposed)')]
body = ['MAC core & LUTs, mean & FFs & DSP & CLBs & \\multicolumn{2}{c}{Est. Fmax (MHz)} & Meets & Power & Energy \\\\',
        '\\cmidrule(lr){6-7}',
        ' & (range) & & & & mean & range & 400 MHz & (mW) & (nJ/sample) \\\\', '\\midrule']
fst = {}
for v, name in FIR:
    rs = by[v]; s1 = rs[0]
    L = [int(r['LUTs']) for r in rs]; Fm = [f(r['est_Fmax_MHz']) for r in rs]; C = [int(r['CLBs']) for r in rs]
    pa = f(s1['p150_app_dyn_W']) * 1000
    fst[v] = dict(L=st.mean(L), F=st.mean(Fm), pa=pa)
    body.append('%s & %s (%s--%s) & %s & %s & %d & %.0f & %.0f--%.0f & %d/3 & %.0f & %.3f \\\\' % (
        name, num(st.mean(L)), num(min(L)), num(max(L)), num(int(s1['FFs'])), s1['DSPs'] if int(s1['DSPs']) else '--',
        round(st.mean(C)), st.mean(Fm), min(Fm), max(Fm), sum(r['met'] == 'yes' for r in rs), pa, pa / 150))
out['tab_fir'] = table('Complete 16-tap FIR filters (signed 8-bit samples and run-time programmable coefficients) implemented on the XCZU5EV at a 2.5 ns constraint',
    'tab:fir', 'lrrrrrrrrr', body,
    'Each filter (fir\\_top in the repository \\cite{repo}) contains the input registers, the 16-sample delay line, 16 coefficient registers with a write port, and the MAC core, and delivers one output sample per clock cycle. Values as in Table~\\ref{tab:abl}: three implementation strategies; FFs include the delay line and the coefficient registers. Power: dynamic power at 150 MHz with the switching activity of the filter signal of Section~\\ref{sec:o5.4} (same tones and noise as in Fig.~\\ref{fig:10}) and the low-pass coefficients loaded through the write port; energy per output sample at 150 million samples per second.')
open(OUTDIR / 'fstats.txt', 'w').write(repr(fst))

# ---------------- Table D: building blocks (Vivado synthesis) ----------------
P = {r['block']: r for r in csv.DictReader(open(f'{D}/d_parts/parts.csv'))}
body = ['Block (N = 16, K = 8 unless stated) & LUTs & CARRY8 & LUTs per retired bit \\\\', '\\midrule',
        'One 8 $\\times$ 8 LUT multiplier (64 partial products to 16 bits) & %s & %s & %.2f \\\\' % (P['mult_8x8_one']['LUTs'], P['mult_8x8_one']['CARRY8'], int(P['mult_8x8_one']['LUTs']) / 48),
        'One plane-pair count, AND gates and adders (pure digital) & %s & %s & %.2f \\\\' % (P['pure_pair_count']['LUTs'], P['pure_pair_count']['CARRY8'], int(P['pure_pair_count']['LUTs']) / 11),
        'One plane-pair count, tables G = 2 & %s & %s & %.2f \\\\' % (P['table_pair_G2']['LUTs'], P['table_pair_G2']['CARRY8'], int(P['table_pair_G2']['LUTs']) / 11),
        'One plane-pair count, tables G = 3 & %s & %s & %.2f \\\\' % (P['table_pair_G3']['LUTs'], P['table_pair_G3']['CARRY8'], int(P['table_pair_G3']['LUTs']) / 11),
        'One plane-pair count, tables G = 4 & %s & %s & %.2f \\\\' % (P['table_pair_G4']['LUTs'], P['table_pair_G4']['CARRY8'], int(P['table_pair_G4']['LUTs']) / 11),
        '\\addlinespace[2pt]',
        'Conventional core: 16 multipliers and adder tree & %s & %s & %.2f \\\\' % (num(int(P['conv_core_N16']['LUTs'])), P['conv_core_N16']['CARRY8'], int(P['conv_core_N16']['LUTs']) / 1004),
        'Bit-level core, pure digital & %s & %s & %.2f \\\\' % (num(int(P['pure_core_N16']['LUTs'])), P['pure_core_N16']['CARRY8'], int(P['pure_core_N16']['LUTs']) / 1004),
        'Bit-level core, tables G = 2 & %s & %s & %.2f \\\\' % (num(int(P['table_core_G2']['LUTs'])), P['table_core_G2']['CARRY8'], int(P['table_core_G2']['LUTs']) / 1004),
        'Bit-level core, tables G = 3 & %s & %s & %.2f \\\\' % (num(int(P['table_core_G3']['LUTs'])), P['table_core_G3']['CARRY8'], int(P['table_core_G3']['LUTs']) / 1004),
        'Bit-level core, tables G = 4 & %s & %s & %.2f \\\\' % (num(int(P['table_core_G4']['LUTs'])), P['table_core_G4']['CARRY8'], int(P['table_core_G4']['LUTs']) / 1004)]
out['tab_parts'] = table('LUT cost of the building blocks of the conventional and the bit-level cores on the XCZU5EV (Vivado synthesis, unpipelined, unsigned)',
    'tab:parts', '>{\\RaggedRight\\arraybackslash}p{205pt}rrr', body,
    'Retired bits: input bits minus output bits of the block. One multiplier reduces 64 partial-product bits to 16 (48 retired); one plane pair reduces 16 product bits to a 5-bit count (11 retired); a complete core reduces N$\\cdot$K$^2$ = 1,024 partial-product bits to a 20-bit result (1,004 retired). The cores exclude the accumulator and the operand registers of the PE. Synthesis optimizes across block boundaries, so the costs of the blocks do not add up exactly to those of the cores.')

# ---------------- Table E: Yosys, three LUT architectures, all cores ----------------
sys.path.insert(0, str(YS))
from summ import summ
Y = [('conv_lut', 'Conv-LUT'), ('conv_lut_p', 'Conv-LUT-P'), ('pure', 'Base-PD'), ('pure_p', 'Base-PD-P'),
     ('g2', 'G2'), ('g2p', 'G2P'), ('g3', 'G3'), ('g3p', 'G3P'), ('g4', 'G4'), ('g4p', 'G4P')]
vals = {}
for k, _ in Y:
    for a in ('xc7', 'alm', 'ecp5'):
        aa, L, ram, ex = summ(f'{YS}/out/{a}_{k}_N16.txt')
        assert ram == 0, (a, k)
        vals[(k, a)] = (L, ex)
def best(keys, a, idx=None):
    return min((vals[(k, a)][0] if idx is None else vals[(k, a)][1]['estALM']) for k in keys)
body = ['PE & AMD 7-series & \\multicolumn{2}{c}{Intel Cyclone V} & Lattice ECP5 \\\\',
        '\\cmidrule(lr){3-4}',
        ' & LUT6 & ALUTs & ALMs (est.) & LUT4 \\\\', '\\midrule']
groups = [[k for k, _ in Y if not k.endswith('_p') and k != 'g2p' and not k.endswith('p')],
          [k for k, _ in Y if k.endswith('p')]]
for k, name in Y:
    grp = [g for g in groups if k in g][0]
    cells = []
    for a in ('xc7', 'alm'):
        L = vals[(k, a)][0]
        cells.append(('\\textbf{%s}' if L == best(grp, a) else '%s') % num(L))
        if a == 'alm':
            e = vals[(k, a)][1]['estALM']
            cells.append(('\\textbf{%s}' if e == best(grp, a, 1) else '%s') % num(e))
    L = vals[(k, 'ecp5')][0]
    cells.append(('\\textbf{%s}' if L == best(grp, 'ecp5') else '%s') % num(L))
    body.append('%s & %s \\\\' % (name, ' & '.join(cells)))
    if k == 'g4':
        body.append('\\addlinespace[2pt]')
# reorder: unpipelined first then pipelined
hdr, rest = body[:4], body[4:]
rest = [r for r in rest if not r.startswith('\\addlinespace')]
unp = [r for r in rest if not re.match(r'(Conv-LUT-P|Base-PD-P|G2P|G3P|G4P) ', r)]
pip = [r for r in rest if re.match(r'(Conv-LUT-P|Base-PD-P|G2P|G3P|G4P) ', r)]
body = hdr + unp + ['\\addlinespace[3pt]'] + pip
out['tab_yosys'] = table('LUT cost of the PEs with 16 values of 8 bits synthesized with Yosys 0.33 for three LUT architectures',
    'tab:yosys', 'lrrrr', body,
    'Synthesis only (synth\\_xilinx -family xc7, synth\\_intel\\_alm -family cyclonev, synth\\_ecp5), DSP, block-RAM, and LUT-RAM inference disabled, loop-coded RTL. Intel ALUTs are the LUT cells of all sizes; ALMs are estimated as one per 6-input ALUT, one per two smaller ALUTs, and one per two arithmetic cells, an upper bound for the pairing rules of the ALM. Carry cells (CARRY4, CCU2C) are not included. Bold: smallest design of each column among the unpipelined and among the pipelined PEs.')

for k, v in out.items():
    open(OUTDIR / f'{k}.tex', 'w').write(v + '\n')
print('written', list(out))
for v, name, lat in PE:
    s = stats[v]; print(f"{name:16s} L {s['L']:.0f} F {s['F']:.1f} C {s['C']:.0f} FF {s['FF']} pr {s['pr']:.0f} pa {s['pa']:.0f}")
print(fst)
