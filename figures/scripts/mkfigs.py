"""Regenerates Figures 1-9 of the paper into figures/ (vector PDF and 600 dpi PNG).
Waveform data (pe.txt, arr.txt) come from tb/tb_wave_pe.v and tb/tb_wave_array.v; chart values are from results/paper_tables."""
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch, Rectangle, Polygon
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data'))
import draw as W

FONT = 'Liberation Sans'
plt.rcParams.update({'font.family': [FONT, 'DejaVu Sans'], 'font.size': 8, 'pdf.fonttype': 42,
                     'svg.fonttype': 'none'})
INK = '#111111'; QUIET = '#444444'; EDGE = '#555555'; ACC = '#1f5fbf'; FILL = '#dde7f6'; GRAY = '#9a9a9a'
FULL = 7.48  # 190 mm


def save(fig, name):
    name = os.path.join('..', 'Figure_' + name[3:])
    fig.savefig(name + '.pdf', facecolor='white', bbox_inches='tight', pad_inches=0.03)
    fig.savefig(name + '.png', facecolor='white', dpi=600, bbox_inches='tight', pad_inches=0.03)
    plt.close(fig); print('saved', name)


def box(ax, x, y, w, h, title, lines=(), acc=False, dashed=False, fs=8, title_fs=8.5):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle='round,pad=0,rounding_size=0.6',
                                fc=FILL if acc else 'white', ec=ACC if acc else EDGE,
                                lw=1.4 if acc else 0.9, ls=(0, (3, 2)) if dashed else '-'))
    n = len(lines)
    if n == 0:
        ax.text(x + w / 2, y + h / 2, title, ha='center', va='center', fontsize=title_fs, color=INK, fontweight='bold')
        return
    ax.text(x + w / 2, y + h - 1.2, title, ha='center', va='top', fontsize=title_fs, color=INK, fontweight='bold')
    for i, l in enumerate(lines):
        ax.text(x + w / 2, y + h - 5.0 - 2.6 * i, l, ha='center', va='top', fontsize=fs, color=QUIET)


def arrow(ax, x1, y1, x2, y2, color=EDGE, lw=0.9, style='-|>'):
    ax.add_patch(FancyArrowPatch((x1, y1), (x2, y2), arrowstyle=style, mutation_scale=8, color=color, lw=lw))


def reg(ax, x, y, h, label=None, acc=False):
    ax.add_patch(Rectangle((x, y), 1.6, h, fc=ACC if acc else '#cfcfcf', ec=INK, lw=0.8))
    ax.add_patch(Polygon([(x, y + 0.6), (x + 0.8, y + 1.3), (x, y + 2.0)], closed=True, fill=False, ec=INK, lw=0.6))
    if label:
        ax.text(x + 0.8, y - 1.0, label, ha='center', va='top', fontsize=7, color=ACC if acc else QUIET,
                fontweight='bold' if acc else 'normal')


# ---------------------------------------------------------------- Fig. 1
def fig1():
    fig, ax = plt.subplots(figsize=(FULL, 2.55)); ax.set_xlim(0, 150); ax.set_ylim(0, 50); ax.axis('off')
    # (a) array
    ax.add_patch(FancyBboxPatch((1, 2), 44, 46, boxstyle='round,pad=0,rounding_size=0.8', fc='#f4f4f4', ec=EDGE, lw=0.8))
    ax.text(3, 45.5, '(a) R × C systolic array', fontsize=8.5, fontweight='bold', va='top')
    for r in range(3):
        for c in range(3):
            x = 9 + c * 11; y = 30 - r * 10
            box(ax, x, y, 7, 6, 'PE', title_fs=7.5)
            if c < 2: arrow(ax, x + 7, y + 3, x + 11, y + 3)
            if r < 2: arrow(ax, x + 3.5, y, x + 3.5, y - 4)
        arrow(ax, 4, 33 - r * 10, 9, 33 - r * 10)
    for c in range(3):
        arrow(ax, 12.5 + c * 11, 41, 12.5 + c * 11, 36)
    ax.text(3.5, 6.5, 'rows of A enter from the left,\ncolumns of B from the top', fontsize=7, color=QUIET, va='center')
    # (b) PE
    ax.add_patch(FancyBboxPatch((50, 2), 44, 46, boxstyle='round,pad=0,rounding_size=0.8', fc='#f4f4f4', ec=EDGE, lw=0.8))
    ax.text(52, 45.5, '(b) Processing element', fontsize=8.5, fontweight='bold', va='top')
    box(ax, 58, 22, 28, 11, 'MAC core', ['dot product of two', 'N-value vectors'])
    box(ax, 58, 8, 28, 9, 'Accumulator', ['W + TW bits'])
    arrow(ax, 72, 22, 72, 17)
    ax.text(53, 28, 'a', fontsize=8, style='italic'); arrow(ax, 54.5, 27.5, 58, 27.5)
    ax.text(71.2, 37.5, 'b', fontsize=8, style='italic'); arrow(ax, 72, 37, 72, 33)
    arrow(ax, 86, 27.5, 92.5, 27.5); ax.text(86.5, 29, 'a, b →', fontsize=7, color=QUIET)

    # (c) core
    ax.add_patch(FancyBboxPatch((99, 2), 50, 46, boxstyle='round,pad=0,rounding_size=0.8', fc='#f4f4f4', ec=EDGE, lw=0.8))
    ax.text(101, 45.5, '(c) MAC core (base design)', fontsize=8.5, fontweight='bold', va='top')
    box(ax, 104, 31, 40, 9, 'Stage 1: bit planes', ['a, b split into K planes of N bits'], fs=7)
    box(ax, 104, 16.5, 40, 12, 'Stage 2: pair counts c(i,j)', ['logic or 4-bit-group ROMs', 'modified in this work'], acc=True, fs=7)
    box(ax, 104, 3.5, 40, 10, 'Stage 3: merge, shift, add', ['C = Σ 2^(i+j) c(i,j)'], fs=7)
    arrow(ax, 124, 31, 124, 28.5); arrow(ax, 124, 16.5, 124, 13.5)
    save(fig, 'fig1')


# ---------------------------------------------------------------- Fig. 2
def lut6(ax, x, y, used, label=None):
    ax.add_patch(Rectangle((x, y), 6, 8, fc='white', ec=INK, lw=0.8))
    ax.text(x + 3, y + 4, 'LUT6', ha='center', va='center', fontsize=6.5)
    for k in range(6):
        yy = y + 1 + k * 1.2
        ax.plot([x - 1.6, x], [yy, yy], color=INK if k < used else '#bbbbbb', lw=0.8,
                ls='-' if k < used else (0, (1.5, 1.5)))
    ax.plot([x + 6, x + 7.5], [y + 4, y + 4], color=INK, lw=0.8)
    if label: ax.text(x + 3, y - 1.3, label, ha='center', va='top', fontsize=6.5, color=QUIET)


def fig2():
    fig, ax = plt.subplots(figsize=(FULL, 3.0)); ax.set_xlim(0, 150); ax.set_ylim(0, 60); ax.axis('off')
    hdr = [(2, 'Group size'), (33, 'One table T_G'), (72, 'Mapping to 6-input LUTs (per table)'), (128, 'Tables per pair, N = 16')]
    for x, t in hdr: ax.text(x, 58, t, fontsize=8, fontweight='bold', va='top')
    rows = [(2, 4, 2, 'G = 2', '4 address bits → 2 output bits',
             'one LUT per output bit, 4 of 6 inputs used', '8 tables + adder', False),
            (3, 6, 2, 'G = 3 (proposed)', '6 address bits → 2 output bits',
             'one LUT per output bit, all 6 inputs used', '6 tables + adder', True),
            (4, 8, 3, 'G = 4 (base design)', '8 address bits → 3 output bits',
             '8 inputs > 6: several LUTs and wide muxes per output', '4 tables + adder', False)]
    for i, (g, ins, outs, name, desc, mapd, ntab, acc) in enumerate(rows):
        y = 40 - i * 17
        if acc:
            ax.add_patch(FancyBboxPatch((0.5, y - 3.5), 149, 15, boxstyle='round,pad=0,rounding_size=0.8', fc=FILL, ec=ACC, lw=1.2))
        ax.text(2, y + 4, name, fontsize=8.5, fontweight='bold' if acc else 'normal', va='center')
        ax.text(33, y + 4, desc, fontsize=7.5, va='center')
        ax.text(33, y + 0.5, f'{2 ** ins} entries, count 0..{g}', fontsize=7, color=QUIET, va='center')
        if g == 4:
            for k in range(3):
                ax.add_patch(Rectangle((74 + k * 8, y), 6, 8, fc='white', ec=INK, lw=0.8))
                ax.text(77 + k * 8, y + 4, 'LUT6', ha='center', va='center', fontsize=6.5)
            ax.add_patch(Polygon([(99, y), (102, y + 1.5), (102, y + 6.5), (99, y + 8)], closed=True, fc='white', ec=INK, lw=0.8))
            ax.text(100.5, y + 4, 'F7/\nF8', ha='center', va='center', fontsize=5.5)
            ax.text(105, y + 4, '× 3 outputs', fontsize=7, va='center', color=QUIET)
        else:
            for k in range(outs):
                lut6(ax, 76 + k * 12, y, ins)
        ax.text(72, y - 2.2, mapd, fontsize=7, color=ACC if acc else QUIET, va='center')
        ax.text(128, y + 4, ntab, fontsize=7.5, va='center')
    save(fig, 'fig2')


# ---------------------------------------------------------------- Fig. 3
def fig3():
    fig, ax = plt.subplots(figsize=(FULL, 2.6)); ax.set_xlim(0, 150); ax.set_ylim(0, 52); ax.axis('off')
    yb, h = 18, 18
    reg(ax, 2, yb, h, 'input\nregister')
    arrow(ax, 3.6, yb + h / 2, 7, yb + h / 2)
    box(ax, 7, yb, 34, h, 'Count tables T_3', ['K² = 64 plane pairs', '⌈N/3⌉ tables per pair', '+ group adder → c(i,j)'], acc=True, fs=7, title_fs=8)
    arrow(ax, 41, yb + h / 2, 45, yb + h / 2)
    reg(ax, 45, yb, h, 'p register\n(proposed)', acc=True)
    arrow(ax, 46.6, yb + h / 2, 51, yb + h / 2)
    box(ax, 51, yb, 34, h, 'Merge by shift s = i + j', ['S+(s): pairs with σiσj = +1', 'S−(s): pairs with σiσj = −1', '(S− empty if unsigned)'], fs=7, title_fs=8)
    arrow(ax, 85, yb + h / 2, 89, yb + h / 2)
    reg(ax, 89, yb, h, 'S register')
    arrow(ax, 90.6, yb + h / 2, 95, yb + h / 2)
    box(ax, 95, yb, 34, h, 'Shift and add', ['C = Σ 2^s S+(s) − Σ 2^s S−(s)'], fs=7, title_fs=8)
    arrow(ax, 129, yb + h / 2, 133, yb + h / 2)
    reg(ax, 133, yb, h, 'C register')
    arrow(ax, 134.6, yb + h / 2, 140, yb + h / 2)
    ax.text(141, yb + h / 2, 'to PE\naccumulator', fontsize=7, va='center', color=QUIET)
    for x0, x1, t in ((3.6, 46, 'cycle 1'), (46.6, 89.8, 'cycle 2'), (90.6, 133.8, 'cycle 3')):
        ax.annotate('', xy=(x1, 44), xytext=(x0, 44), arrowprops=dict(arrowstyle='<->', color=QUIET, lw=0.7))
        ax.text((x0 + x1) / 2, 45.5, t, ha='center', fontsize=7.5, color=QUIET)
    ax.text(24, 5, '12 logic levels without the p register;\n5–6 levels to the p register with it', ha='center', fontsize=7, color=ACC)
    ax.text(68, 5, 'as in the base design except\nthe signed split; latency 2 + PIPE cycles', ha='center', fontsize=7, color=QUIET)
    save(fig, 'fig3')


# ---------------------------------------------------------------- Fig. 4 and 5 (waveforms)
def waves():
    W.INK = INK; W.LINE = INK; W.ACC = ACC; W.HL = FILL
    plt.rcParams.update({'font.family': [FONT, 'DejaVu Sans']})
    orig = W.draw

    def draw(title, cycles, signals, out, marks=(), note=None, first=0):
        old = plt.Figure.savefig
        def sv(self, path, **kw):
            self.set_size_inches(FULL, self.get_size_inches()[1] * FULL / 11.5)
            old(self, out + '.pdf', facecolor='white', bbox_inches='tight', pad_inches=0.03)
            old(self, out + '.png', facecolor='white', dpi=600, bbox_inches='tight', pad_inches=0.03)
        plt.Figure.savefig = sv
        try:
            orig('', cycles, signals, out, marks, None, first)
        finally:
            plt.Figure.savefig = old
        print('saved', out)
    pe = W.load('pe.txt')[2:10]
    cyc = [int(r[0]) for r in pe]
    sig = [dict(name='clk', kind='clk'),
           dict(name='valid_in', kind='bit', edge='neg', vals=[r[1] for r in pe]),
           dict(name='a (4 values)', kind='bus', edge='neg', vals=[r[2] for r in pe]),
           dict(name='b (4 values)', kind='bus', edge='neg', vals=[r[3] for r in pe]),
           dict(name='Conv: valid_out', kind='bit', edge='pos', vals=[r[4] for r in pe]),
           dict(name='Conv: c', kind='bus', edge='pos', vals=[r[5] for r in pe], hl={'147'}),
           dict(name='G3: valid_out', kind='bit', edge='pos', vals=[r[6] for r in pe]),
           dict(name='G3: c', kind='bus', edge='pos', vals=[r[7] for r in pe], hl={'147'}),
           dict(name='G3P: valid_out', kind='bit', edge='pos', vals=[r[8] for r in pe], accent=True),
           dict(name='G3P: c', kind='bus', edge='pos', vals=[r[9] for r in pe], hl={'147'})]
    draw('', cyc, sig, '../Figure_4')
    ar = W.load('arr.txt')[3:15]
    cyc = [int(r[0]) for r in ar]
    sig = [dict(name='clk', kind='clk'),
           dict(name='in_valid', kind='bit', edge='neg', vals=[r[1] for r in ar]),
           dict(name='in_last', kind='bit', edge='neg', vals=[r[2] for r in ar]),
           dict(name='a_rows (r1, r2, r3)', kind='bus', edge='neg', vals=[r[3] for r in ar]),
           dict(name='b_cols (c1, c2, c3)', kind='bus', edge='neg', vals=[r[4] for r in ar]),
           dict(name='acc PE(1,1)', kind='bus', edge='pos', vals=[r[5] for r in ar], hl={'30'}),
           dict(name='acc PE(1,3)', kind='bus', edge='pos', vals=[r[7] for r in ar], hl={'42'}),
           dict(name='acc PE(2,2)', kind='bus', edge='pos', vals=[r[9] for r in ar], hl={'81'}),
           dict(name='acc PE(3,1)', kind='bus', edge='pos', vals=[r[11] for r in ar], hl={'102'}),
           dict(name='acc PE(3,3)', kind='bus', edge='pos', vals=[r[13] for r in ar], hl={'150'}),
           dict(name='done', kind='bit', edge='pos', vals=[r[14] for r in ar], accent=True)]
    draw('', cyc, sig, '../Figure_5')


# ---------------------------------------------------------------- Fig. 6 (flow)
def fig6():
    fig, ax = plt.subplots(figsize=(FULL, 3.2)); ax.set_xlim(0, 150); ax.set_ylim(0, 64); ax.axis('off')
    w, h = 44, 13
    B = [(2, 47, 'Reference model', ['Python model of every variant', '20,000 random vectors'], False),
         (2, 26, 'Parameterised Verilog RTL', ['Conv-LUT/DSP, Base-PD/AC/All', 'G2, G3, BRAM, G3P; signed', 'PE and R × C array'], True),
         (2, 5, 'Self-checking simulation', ['Icarus Verilog and Vivado simulator', '2,008 results per core;', 'arrays 3 × 3 and 2 × 4'], False),
         (104, 5, 'Out-of-context implementation', ['Vivado 2023.2, XCZU5EV', 'registered wrappers', 'synthesis, place, route'], False),
         (104, 26, 'Post-route simulation', ['functional netlist, 2,000 cycles', 'random operands → SAIF'], False),
         (104, 47, 'Reports', ['LUT, FF, DSP, RAMB18', 'WNS → Fmax, logic levels', 'power with SAIF (100% nets)'], True)]
    for x, y, t, l, a in B: box(ax, x, y, w, h, t, l, acc=a, fs=7, title_fs=8)
    arrow(ax, 24, 47, 24, 39); arrow(ax, 24, 26, 24, 18)
    ax.add_patch(Polygon([(64, 11.5), (75, 18), (86, 11.5), (75, 5)], closed=True, fc='white', ec=EDGE, lw=0.9))
    ax.text(75, 11.5, 'all pass?', ha='center', va='center', fontsize=7.5, fontweight='bold')
    arrow(ax, 46, 11.5, 64, 11.5); arrow(ax, 86, 11.5, 104, 11.5); ax.text(93, 13, 'yes', fontsize=7, color=QUIET)
    arrow(ax, 126, 18, 126, 26); arrow(ax, 126, 39, 126, 47)
    # critical path feedback
    ax.add_patch(FancyArrowPatch((104, 53.5), (52, 53.5), arrowstyle='-', color=EDGE, lw=0.9, ls=(0, (3, 2))))
    ax.add_patch(FancyArrowPatch((52, 53.5), (52, 32.5), arrowstyle='-', color=EDGE, lw=0.9, ls=(0, (3, 2))))
    arrow(ax, 52, 32.5, 46, 32.5)
    ax.text(78, 55, 'critical path → pipeline position', ha='center', fontsize=7, color=QUIET)
    ax.add_patch(FancyArrowPatch((75, 5), (75, 1.5), arrowstyle='-', color=EDGE, lw=0.9))
    ax.add_patch(FancyArrowPatch((75, 1.5), (49, 1.5), arrowstyle='-', color=EDGE, lw=0.9))
    ax.add_patch(FancyArrowPatch((49, 1.5), (49, 29), arrowstyle='-', color=EDGE, lw=0.9))
    arrow(ax, 49, 29, 46, 29); ax.text(55, 2.6, 'no: fix RTL', fontsize=7, color=QUIET)
    save(fig, 'fig6')


# ---------------------------------------------------------------- Fig. 7 and 8 (bars)
def panels(names, cols, out, hl, ref=None, h=None):
    fig, axs = plt.subplots(1, len(cols), figsize=(FULL, h or (0.28 * len(names) + 0.9)), sharey=True)
    for ax, (lab, vals, fmt) in zip(axs, cols):
        y = list(range(len(names)))[::-1]
        ax.barh(y, vals, color=[ACC if i == hl else GRAY for i in range(len(names))], height=0.62)
        for yi, v, i in zip(y, vals, range(len(names))):
            ax.text(v, yi, ' ' + fmt.format(v), va='center', ha='left', fontsize=7,
                    fontweight='bold' if i == hl else 'normal')
        ax.set_title(lab, loc='left', fontsize=8)
        ax.set_xlim(0, max(vals) * 1.38)
        ax.xaxis.grid(True, color='#e3e3e3', lw=0.6); ax.set_axisbelow(True)
        for s in ('top', 'right', 'left'): ax.spines[s].set_visible(False)
        ax.tick_params(axis='x', labelsize=6.5); ax.tick_params(axis='y', length=0, labelsize=7.5)
        if ref and lab.startswith(ref[0]):
            ax.axvline(ref[1], color=INK, lw=0.8, ls=(0, (3, 2)))
            ax.text(ref[1] + 4, -0.62, ref[2], fontsize=6.5, ha='left')
    axs[0].set_yticks(list(range(len(names)))[::-1]); axs[0].set_yticklabels(names)
    fig.tight_layout(w_pad=0.6); save(fig, out)


def fig7():
    panels(['Conv-LUT', 'Base-PD', 'Base-All', 'G3', 'G3P'],
           [('(a) Fmax (MHz), 3 ns run', [193.0, 284.1, 255.7, 285.3, 400.5], '{:.0f}'),
            ('(b) LUTs', [1376, 2011, 1921, 1981, 1766], '{:,.0f}'),
            ('(c) Dynamic power (W)', [0.095, 0.132, 0.131, 0.131, 0.107], '{:.3f}')], 'fig7', 4)


def fig8():
    panels(['Conv-LUT', 'G3', 'G3P'],
           [('(a) Fmax (MHz)', [177.5, 243.7, 285.6], '{:.0f}'),
            ('(b) LUTs', [12539, 18165, 15869], '{:,.0f}'),
            ('(c) Power (W)', [0.821, 1.138, 0.961], '{:.3f}'),
            ('(d) GMAC/s', [25.6, 35.1, 41.1], '{:.1f}')], 'fig8', 2, ref=('(a)', 250, '250 MHz'), h=1.55)


# ---------------------------------------------------------------- Fig. 9 (scaling)
def fig9():
    sizes = ['3 × 3', '4 × 4', '6 × 6']; x = [9, 16, 36]
    ser = [('Conv-DSP', '#7a7a7a', [183.6, 174.2, 159.2], [26.4, 44.6, 91.7], 's', '--'),
           ('Conv-LUT', '#7a7a7a', [177.5, 161.0, 167.7], [25.6, 41.2, 96.6], 'o', '-'),
           ('G3P', ACC, [285.6, 268.7, 268.6], [41.1, 68.8, 154.7], 'D', '-')]
    fig, axs = plt.subplots(1, 2, figsize=(FULL, 2.4))
    for ax, idx, title in ((axs[0], 2, '(a) Fmax (MHz)'), (axs[1], 3, '(b) Throughput at Fmax (GMAC/s)')):
        for name, c, f, t, m, ls in ser:
            v = f if idx == 2 else t
            ax.plot(x, v, color=c, lw=1.4, ls=ls, marker=m, ms=4.5, mec='white', mew=0.8, label=name)
        ax.set_xticks(x); ax.set_xticklabels(sizes); ax.set_xlim(6, 39)
        ax.set_title(title, loc='left', fontsize=8)
        ax.yaxis.grid(True, color='#e3e3e3', lw=0.6); ax.set_axisbelow(True)
        for s in ('top', 'right'): ax.spines[s].set_visible(False)
        ax.tick_params(labelsize=7); ax.set_xlabel('array size', fontsize=7.5)
    axs[0].set_ylim(0, 330); axs[0].axhline(250, color=INK, lw=0.7, ls=(0, (3, 2)))
    axs[0].text(7, 256, '250 MHz', fontsize=6.5)
    axs[1].set_ylim(0, 175); axs[1].legend(frameon=False, fontsize=7, loc='upper left')
    fig.tight_layout(); save(fig, 'fig9')


if __name__ == '__main__':
    fig1(); fig2(); fig3(); waves(); fig6(); fig7(); fig8(); fig9()
