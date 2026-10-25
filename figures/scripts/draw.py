import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Polygon
import sys

INK='#1f2328'; QUIET='#6e7781'; LINE='#24292f'; ACC='#1f6feb'; HL='#dbe9ff'; GRID='#d8dee4'

def draw(title, cycles, signals, out, marks=(), note=None, first=0):
    """signals: list of dict(name, kind 'clk'|'bit'|'bus', vals list per cycle, edge 'pos'|'neg', hl set)"""
    n=len(cycles); rowh=1.0; W=0.9
    fig_h=0.62*len(signals)+1.3+(0.35 if note else 0)
    fig,ax=plt.subplots(figsize=(11.5,fig_h),dpi=200)
    x0=0; L=-3.2
    for i,s in enumerate(signals):
        y=-(i)*rowh
        ax.text(L,y+0.35,s['name'],ha='left',va='center',fontsize=8.5,color=INK,family='DejaVu Sans Mono')
        hi,lo=y+0.7,y+0.05
        if s['kind']=='clk':
            xs=[];ys=[]
            for k in range(n):
                xs+= [k,k,k+0.5,k+0.5]; ys+=[lo,hi,hi,lo]
            xs.append(n); ys.append(lo)
            ax.plot(xs,ys,color=LINE,lw=1)
            continue
        off=0.5 if s['edge']=='neg' else 0.0
        vals=s['vals']
        # segments: value v from t(k)=k-off... value at sample k holds from edge k (minus off) to edge k+1 (minus off)
        bounds=[]
        for k in range(n):
            start=k-off if k>0 else 0
            end=k+1-off if k<n-1 else n
            bounds.append((max(0,start),min(n,end),vals[k]))
        if s['kind']=='bit':
            xs=[];ys=[]
            for (a,b,v) in bounds:
                yv=hi if str(v)=='1' else lo
                xs+=[a,b]; ys+=[yv,yv]
            ax.plot(xs,ys,color=ACC if s.get('accent') else LINE,lw=1.4)
        else:
            # merge equal neighbours
            segs=[]
            for (a,b,v) in bounds:
                if segs and segs[-1][2]==v: segs[-1]=(segs[-1][0],b,v)
                else: segs.append((a,b,v))
            mid=(hi+lo)/2; d=0.12
            for (a,b,v) in segs:
                pts=[(a,mid),(a+d,hi),(b-d,hi),(b,mid),(b-d,lo),(a+d,lo)]
                isz = str(v) in ('0','0,0,0,0','0,0,0','x')
                fc = HL if (v in s.get('hl',set())) else 'white'
                ax.add_patch(Polygon(pts,closed=True,fc=fc,ec=LINE,lw=1))
                if not isz or s.get('showzero'):
                    lab=str(v) if len(str(v))>8 else str(v).replace(',',', '); ax.text((a+b)/2,mid,lab,ha='center',va='center',fontsize=6.6 if len(str(v))>8 else 7.8,color=INK)
    # cycle grid at rising edges
    top=0.95; bot=-(len(signals)-1)*rowh-0.15
    for k in range(n+1):
        ax.plot([k,k],[bot,top],color=GRID,lw=0.6,zorder=0)
    for k in range(n):
        ax.text(k,top+0.12,str(cycles[k]),ha='center',va='bottom',fontsize=8,color=QUIET)
    ax.text(L,top+0.17,'rising clock edge',ha='left',va='bottom',fontsize=8,color=QUIET)
    for (k,label) in marks:
        ax.annotate(label,xy=(k,bot),xytext=(k,bot-0.55),ha='center',fontsize=8.5,color=ACC,
                    arrowprops=dict(arrowstyle='-|>',color=ACC,lw=1))
    ax.set_xlim(L-0.1,n+0.1); ax.set_ylim(bot-(1.0 if marks else 0.3),top+0.75)
    ax.axis('off')
    ax.set_title(title,loc='left',fontsize=11.5,color=INK,fontweight='bold',pad=4)
    if note: fig.text(0.012,0.01,note,fontsize=8.3,color=QUIET,ha='left',va='bottom')
    fig.tight_layout()
    fig.savefig(out,facecolor='white'); print('saved',out)

def load(path):
    rows=[l.split()[1:] for l in open(path) if l.startswith('W')]
    return rows

if __name__=='__main__':
    d=sys.argv[1]
    pe=load(d+'/pe.txt')[2:10]
    cyc=[int(r[0]) for r in pe]
    sig=[dict(name='clk',kind='clk'),
         dict(name='valid_in',kind='bit',edge='neg',vals=[r[1] for r in pe]),
         dict(name='a (4 values)',kind='bus',edge='neg',vals=[r[2] for r in pe]),
         dict(name='b (4 values)',kind='bus',edge='neg',vals=[r[3] for r in pe]),
         dict(name='conv: valid_out',kind='bit',edge='pos',vals=[r[4] for r in pe]),
         dict(name='conv: c',kind='bus',edge='pos',vals=[r[5] for r in pe],hl={'147'}),
         dict(name='G=3: valid_out',kind='bit',edge='pos',vals=[r[6] for r in pe]),
         dict(name='G=3: c',kind='bus',edge='pos',vals=[r[7] for r in pe],hl={'147'}),
         dict(name='G=3 piped: valid_out',kind='bit',edge='pos',vals=[r[8] for r in pe],accent=True),
         dict(name='G=3 piped: c',kind='bus',edge='pos',vals=[r[9] for r in pe],hl={'147'})]
    draw('MAC cores: same inputs, the pipelined 3-bit core answers one cycle later',
         cyc,sig,d+'/wave_pe.png',
         note='Simulation of tb/tb_wave_pe.v (Icarus Verilog; the same file runs in the Vivado simulator). Inputs change on the falling edge and are captured on the next rising edge.\n'
              'Vector 1 is the worked example: 5x6 + 3x9 + 10x3 + 12x5 = 147. Conventional and G = 3 cores: latency 2 cycles; pipelined G = 3: latency 3 cycles, still one result per cycle.')
    ar=load(d+'/arr.txt')[3:15]
    cyc=[int(r[0]) for r in ar]
    sig=[dict(name='clk',kind='clk'),
         dict(name='in_valid',kind='bit',edge='neg',vals=[r[1] for r in ar]),
         dict(name='in_last',kind='bit',edge='neg',vals=[r[2] for r in ar]),
         dict(name='a_rows (r1,r2,r3)',kind='bus',edge='neg',vals=[r[3] for r in ar]),
         dict(name='b_cols (c1,c2,c3)',kind='bus',edge='neg',vals=[r[4] for r in ar]),
         dict(name='acc PE(1,1)',kind='bus',edge='pos',vals=[r[5] for r in ar],hl={'30'}),
         dict(name='acc PE(1,3)',kind='bus',edge='pos',vals=[r[7] for r in ar],hl={'42'}),
         dict(name='acc PE(2,2)',kind='bus',edge='pos',vals=[r[9] for r in ar],hl={'81'}),
         dict(name='acc PE(3,1)',kind='bus',edge='pos',vals=[r[11] for r in ar],hl={'102'}),
         dict(name='acc PE(3,3)',kind='bus',edge='pos',vals=[r[13] for r in ar],hl={'150'}),
         dict(name='done',kind='bit',edge='pos',vals=[r[14] for r in ar],accent=True)]
    draw('3 x 3 array of pipelined 3-bit PEs: results form along the diagonals, done after 10 cycles',
         cyc,sig,d+'/wave_array.png',
         note='Simulation of tb/tb_wave_array.v: the Fig. 3a example of [1], A = B = [1 2 3; 4 5 6; 7 8 9], one value per step (N = 1), T = 3 steps.\n'
              'Final results 30 36 42 / 66 81 96 / 102 126 150 are correct. Latency from the first step to done = T + R + C + 1 = 3 + 3 + 3 + 1 = 10 cycles.')
