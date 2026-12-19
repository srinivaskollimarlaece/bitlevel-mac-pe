import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt, numpy as np, ast, sys
from matplotlib.patches import FancyBboxPatch, Rectangle, Polygon
plt.rcParams.update({'font.family':['Liberation Sans','DejaVu Sans'],'font.size':8,'pdf.fonttype':42})
INK='#111111';QUIET='#444444';ACC='#1f5fbf';FILL='#dde7f6';GRAY='#9a9a9a';LG='#cfcfcf';FULL=7.48
def save(fig,n):
    fig.savefig(n+'.pdf',facecolor='white',bbox_inches='tight',pad_inches=0.03)
    fig.savefig(n+'_check.png',facecolor='white',dpi=130,bbox_inches='tight'); plt.close(fig)
S=ast.literal_eval(open(__import__('pathlib').Path(__file__).resolve().parents[2]/'results'/'revision_tables'/'stats.txt').read())
# ---------- Fig 7
order=[('pe_conv_dsp','Conv-DSP'),('pe_conv_dsp_p','Conv-DSP-P'),('pe_conv_lut','Conv-LUT'),('pe_conv_lut_p','Conv-LUT-P'),
 ('pe_base_pure','Base-PD'),('pe_base_pure_p','Base-PD-P'),('pe_prop_g2','G2'),('pe_prop_g2p','G2P'),
 ('pe_prop_g3','G3'),('pe_prop_g3p','G3P'),('pe_prop_g4','G4 (Base-AC)'),('pe_prop_g4p','G4P')]
n=len(order); y=np.arange(n)[::-1].astype(float)
for i in range(n): y[i]-= 0.35*(i//2)
fig,axs=plt.subplots(1,3,figsize=(FULL,3.6),sharey=True)
def col(v): return ACC if v=='pe_prop_g3p' else (GRAY if v.endswith('_p') or v.endswith('p') and 'prop' in v else LG)
cols=[ACC if v=='pe_prop_g3p' else ('#6f6f6f' if (v.endswith('_p') or v.endswith('g2p') or v.endswith('g4p')) else '#bdbdbd') for v,_ in order]
F=[S[v]['F'] for v,_ in order]; lo=[S[v]['F']-S[v]['Fmin'] for v,_ in order]; hi=[S[v]['Fmax']-S[v]['F'] for v,_ in order]
ax=axs[0]; ax.barh(y,F,color=cols,height=0.7,xerr=[lo,hi],error_kw=dict(lw=0.7,capsize=1.5,ecolor=INK))
for yi,v in zip(y,F): ax.text(v+12,yi,f'{v:.0f}',va='center',fontsize=6.5)
ax.axvline(400,color=INK,lw=0.7,ls=(0,(3,2))); ax.text(404,y[-1]-0.95,'400 MHz',fontsize=6.3)
ax.set_title('(a) Est. Fmax, mean and range (MHz)',loc='left',fontsize=7.8); ax.set_xlim(0,560)
L=[S[v]['L'] for v,_ in order]; ax=axs[1]; ax.barh(y,L,color=cols,height=0.7)
for yi,(v,_),l in zip(y,order,L): ax.text(l+30,yi,f'{l:,.0f}'+(f' + {S[v]["dsp"]} DSP' if S[v]['dsp'] else ''),va='center',fontsize=6.5)
ax.set_title('(b) LUTs after routing (mean)',loc='left',fontsize=7.8); ax.set_xlim(0,4300)
ax=axs[2]; pr=[S[v]['pr'] for v,_ in order]; pa=[S[v]['pa'] for v,_ in order]
ax.barh(y+0.18,pr,color=cols,height=0.34); ax.barh(y-0.18,pa,color=cols,height=0.34,alpha=0.55,hatch='////',edgecolor='white',lw=0)
for yi,a,b in zip(y,pr,pa): ax.text(a+1.5,yi+0.18,f'{a:.0f}',va='center',fontsize=5.8); ax.text(b+1.5,yi-0.18,f'{b:.0f}',va='center',fontsize=5.8,color=QUIET)
ax.set_title('(c) Dynamic power at 150 MHz (mW)',loc='left',fontsize=7.8); ax.set_xlim(0,125)
ax.text(70,y[0]+0.2,'solid: random operands\nhatched: signal and\nfixed coefficients',fontsize=5.8,va='top',color=QUIET)
for ax in axs:
    ax.xaxis.grid(True,color='#e3e3e3',lw=0.6); ax.set_axisbelow(True)
    for s in ('top','right','left'): ax.spines[s].set_visible(False)
    ax.tick_params(axis='x',labelsize=6.5); ax.tick_params(axis='y',length=0,labelsize=7.2)
axs[0].set_yticks(y); axs[0].set_yticklabels([nm for _,nm in order])
for t,(v,_) in zip(axs[0].get_yticklabels(),order):
    if v=='pe_prop_g3p': t.set_fontweight('bold')
fig.tight_layout(w_pad=0.6); save(fig,'Fig7')
# ---------- Fig 11
fam=[('UltraScale+ (6-LUT, Vivado, routed)','#555555','o','-',[2938,2051,3050],[2301,1847,2196]),
     ('7-series (6-LUT, Yosys, synthesis)','#999999','^','--',[2862,2123,3461],[2743,1783,2935]),
     ('Cyclone V ALM (Yosys, ALUTs)','#b07a2a','s',':',[2588,1959,2772],[2770,1943,2706]),
     ('ECP5 (4-LUT, Yosys + nextpnr, routed)',ACC,'D','-',[3926,5033,6192],[2552,3832,4572])]
fig,axs=plt.subplots(1,3,figsize=(FULL,2.5))
for k,(ax,t) in enumerate(zip(axs[:2],['(a) Unpipelined table PEs','(b) Pipelined table PEs'])):
    for nm,c,m,ls,u,p in fam:
        v=np.array(u if k==0 else p,float); ax.plot([2,3,4],v/v.min(),color=c,marker=m,ls=ls,lw=1.3,ms=4,mec='white',mew=0.6,label=nm)
    ax.set_xticks([2,3,4]); ax.set_xlabel('Group size G (bits)',fontsize=7.2); ax.set_title(t,loc='left',fontsize=7.8)
    ax.set_ylim(0.95,1.85); ax.yaxis.grid(True,color='#e3e3e3',lw=0.6)
    for s in ('top','right'): ax.spines[s].set_visible(False)
    ax.tick_params(labelsize=6.5)
axs[0].set_ylabel('LUTs relative to the best G',fontsize=7.2)
ax=axs[2]; x=np.arange(3)
um=[75.9,87.2,83.1]; ur=[(74.0,77.2),(86.7,87.8),(82.1,84.2)]; pm=[102.2,102.9,101.0]; prr=[(101.3,102.7),(99.2,105.1),(99.2,102.0)]
ax.bar(x-0.18,um,0.34,color='#bdbdbd',yerr=[[m-r[0] for m,r in zip(um,ur)],[r[1]-m for m,r in zip(um,ur)]],error_kw=dict(lw=0.7,capsize=1.5),label='Unpipelined')
ax.bar(x+0.18,pm,0.34,color=ACC,yerr=[[m-r[0] for m,r in zip(pm,prr)],[r[1]-m for m,r in zip(pm,prr)]],error_kw=dict(lw=0.7,capsize=1.5),label='Pipelined')
ax.axhline(93.0,color=INK,lw=0.7,ls=(0,(3,2))); ax.text(-0.45,95,'Conv-LUT 91–93 MHz',fontsize=6)
ax.set_xticks(x); ax.set_xticklabels(['G = 2','G = 3','G = 4']); ax.set_ylim(0,125); ax.set_title('(c) ECP5 Fmax, 3 seeds (MHz)',loc='left',fontsize=7.8)
for s in ('top','right'): ax.spines[s].set_visible(False)
ax.tick_params(labelsize=6.5); ax.legend(frameon=False,fontsize=6.3,loc='lower right')
h,l=axs[0].get_legend_handles_labels(); fig.legend(h,l,loc='lower center',ncol=2,frameon=False,fontsize=6.6,bbox_to_anchor=(0.36,-0.12))
fig.tight_layout(w_pad=1.0); save(fig,'Fig11')
# ---------- Fig 2
def lut(ax,x,y,k,used,label):
    ax.add_patch(Rectangle((x,y),6,8,fc='white',ec=INK,lw=0.8)); ax.text(x+3,y+4,label,ha='center',va='center',fontsize=6)
    for j in range(used):
        yy=y+1+j*(6/max(used-1,1)) if used>1 else y+4; ax.plot([x-1.5,x],[yy,yy],color=INK,lw=0.7)
    ax.plot([x+6,x+7.2],[y+4,y+4],color=INK,lw=0.7)
fig,ax=plt.subplots(figsize=(FULL,3.0)); ax.set_xlim(0,150); ax.set_ylim(0,60); ax.axis('off')
for x,t in [(2,'Group size'),(30,'One table T_G'),(66,'Vivado mapping of one table (Fig. 12)'),(127,'Tables per pair, N = 16')]: ax.text(x,58,t,fontsize=8,fontweight='bold',va='top')
rows=[(2,'G = 2','4 address bits → 2 output bits','16 entries, count 0..2','2 LUTs (LUT4), one level; 4 of 6 inputs used','8 tables + adder',False),
      (3,'G = 3 (proposed)','6 address bits → 2 output bits','64 entries, count 0..3','2 LUTs (LUT6), one level; all 6 inputs used','6 tables + adder',True),
      (4,'G = 4 (base design)','8 address bits → 3 output bits','256 entries, count 0..4','6 LUTs in two levels (8 inputs > 6); no F7/F8 muxes','4 tables + adder',False)]
for i,(g,nm,d1,d2,mp,nt,acc) in enumerate(rows):
    y=40-i*17
    if acc: ax.add_patch(FancyBboxPatch((0.5,y-3.8),149,15.3,boxstyle='round,pad=0,rounding_size=0.8',fc=FILL,ec=ACC,lw=1.2))
    ax.text(2,y+4,nm,fontsize=8.5,fontweight='bold' if acc else 'normal',va='center')
    ax.text(30,y+4,d1,fontsize=7.5,va='center'); ax.text(30,y+0.5,d2,fontsize=7,color=QUIET,va='center')
    if g==2: lut(ax,70,y,4,4,'LUT4'); lut(ax,80,y,4,4,'LUT4')
    elif g==3: lut(ax,70,y,6,6,'LUT6'); lut(ax,80,y,6,6,'LUT6')
    else:
        for k,(lb,u) in enumerate([('LUT6',6),('LUT6',6),('LUT5',5)]): lut(ax,84+k*9,y+0.5,6,u,lb)
        ax.add_patch(Rectangle((70,y+0.5),6,3.6,fc='white',ec=INK,lw=0.8)); ax.text(73,y+2.3,'LUT2',ha='center',va='center',fontsize=5.5)
        ax.add_patch(Rectangle((70,y+4.9),6,3.6,fc='white',ec=INK,lw=0.8)); ax.text(73,y+6.7,'LUT2',ha='center',va='center',fontsize=5.5)
        ax.add_patch(Rectangle((111,y+0.5),6,8,fc='white',ec=INK,lw=0.8)); ax.text(114,y+4.5,'LUT4',ha='center',va='center',fontsize=6)
        ax.annotate('',xy=(82.5,y+4.5),xytext=(77,y+4.5),arrowprops=dict(arrowstyle='-|>',lw=0.6,color=QUIET))
    ax.text(66,y-2.4,mp,fontsize=6.8,color=ACC if acc else QUIET,va='center')
    ax.text(127,y+4,nt,fontsize=7.5,va='center')
save(fig,'Fig2')
