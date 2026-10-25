import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
import os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..")
plt.rcParams.update({"font.family":"DejaVu Sans","pdf.fonttype":42,"ps.fonttype":42})
fig=plt.figure(figsize=(13/2.54,13.2/2.54),facecolor="white")
ax=fig.add_axes([0,0,1,1]); ax.set_xlim(0,13); ax.set_ylim(0,13.2); ax.axis("off")
navy="#123B68"; blue="#1976D2"; blueL="#EAF3FC"; green="#17864B"; greenL="#EAF6EF"
orange="#D97706"; orangeL="#FFF4E3"; red="#C62828"; redL="#FDECEE"; purple="#673AB7"; purpleL="#F2EDFC"
ink="#17212B"; muted="#526171"; grid="#DCE4EC"
def rounded(x,y,w,h,fc,ec,lw=.8,r=.06):
    ax.add_patch(FancyBboxPatch((x,y),w,h,boxstyle=f"round,pad=.02,rounding_size={r}",fc=fc,ec=ec,lw=lw))
def panel(x,y,w,h,title,c):
    rounded(x,y,w,h,"white",c,.8)
    ax.text(x+w/2,y+h-.22,title,ha="center",va="center",fontsize=8.0,fontweight="bold",color=c)
def arrow(x1,y1,x2,y2,c=navy):
    ax.add_patch(FancyArrowPatch((x1,y1),(x2,y2),arrowstyle="-|>",mutation_scale=8,lw=1,color=c))

# Header
rounded(.15,12.42,12.7,.55,navy,navy)
ax.text(6.5,12.695,"LUT-matched, pipelined bit-level MAC PE for high-clock FPGA arrays",
        ha="center",va="center",fontsize=8.9,fontweight="bold",color="white")

# Method flow
panel(.15,7.15,12.7,4.95,"PROPOSED PE: BIT PLANES → 3-BIT GROUPS → PIPELINED PAIR COUNTS",purple)
# three columns, deliberately concise
rounded(.38,8.23,3.72,3.10,blueL,blue,.85)
ax.text(2.24,10.97,"1  BIT PLANES",ha="center",va="center",fontsize=7.8,fontweight="bold",color=blue)
ax.text(2.24,10.43,r"$A=[A_0,\ldots,A_{N-1}]$",ha="center",va="center",fontsize=7.8,color=ink)
ax.text(2.24,10.02,r"$B=[B_0,\ldots,B_{N-1}]$",ha="center",va="center",fontsize=7.8,color=ink)
ax.text(2.24,9.47,"N values → 8 bit planes",ha="center",va="center",fontsize=7.5,color=ink)
ax.text(2.24,9.05,"N bits per plane",ha="center",va="center",fontsize=7.5,color=ink)
ax.text(2.24,8.55,"Each plane → 3-bit groups",ha="center",va="center",fontsize=7.2,color=ink)
arrow(4.13,9.76,4.42,9.76)
rounded(4.45,8.23,4.05,3.10,greenL,green,.85)
ax.text(6.475,10.97,"2  LOOKUP + ADD",ha="center",va="center",fontsize=7.8,fontweight="bold",color=green)
ax.text(6.475,10.44,"3-bit group from plane aᵢ",ha="center",va="center",fontsize=7.3,color=ink)
ax.text(6.475,10.05,"+ 3-bit group from plane bⱼ",ha="center",va="center",fontsize=7.3,color=ink)
ax.text(6.475,9.60,"6 inputs → count 0–3",ha="center",va="center",fontsize=7.8,fontweight="bold",color=ink)
ax.text(6.475,9.13,"2 LUT6s per table (1 per bit)",ha="center",va="center",fontsize=7.0,color=ink)
ax.text(6.475,8.60,"Group adder → pair counts cᵢⱼ",ha="center",va="center",fontsize=7.3,color=ink)
arrow(8.53,9.76,8.82,9.76)
rounded(8.85,8.23,3.72,3.10,orangeL,orange,.85)
ax.text(10.71,10.97,"3  REGISTER + MERGE",ha="center",va="center",fontsize=7.8,fontweight="bold",color=orange)
ax.text(10.71,10.40,"Register holds pair counts cᵢⱼ",ha="center",va="center",fontsize=6.9,color=ink)
ax.text(10.71,9.90,"Merge by shift: 15 sums",ha="center",va="center",fontsize=7.0,color=ink)
ax.text(10.71,9.42,"Then shift and add",ha="center",va="center",fontsize=7.5,fontweight="bold",color=ink)
ax.text(10.71,8.73,r"$C=\sum_{m=0}^{N-1} A_mB_m$",ha="center",va="center",fontsize=9,color=navy)
ax.text(6.5,7.48,"8-bit signed/unsigned operands  •  N = 8 or 16 values per PE  •  One result/cycle after pipeline fill",
        ha="center",va="center",fontsize=7.0,color=muted)

# Frequency chart only, enlarged and inside panel
panel(.15,3.35,12.7,3.48,"ESTIMATED FMAX — SINGLE PE (N = 16)",red)
fax=fig.add_axes([.12,.31,.80,.172])
vals=[196,284,433,410]; labels=["Conventional\nLUT PE","Pure digital\nbit-level PE","Proposed 3-bit\n(unsigned)","Proposed 3-bit\n(signed)"]
colors=[blue,orange,green,purple]
bars=fax.bar(range(4),vals,color=colors,width=.52,zorder=3)
fax.axhline(400,color=red,ls=(0,(3,2)),lw=1.0,zorder=2)
fax.text(-.42,405,"400 MHz target",ha="left",va="bottom",fontsize=6.4,color=red)
fax.set_ylim(0,500); fax.set_ylabel("Estimated Fmax (MHz)",fontsize=7.1,labelpad=3)
fax.set_xticks(range(4)); fax.set_xticklabels(labels,fontsize=6.8)
fax.set_yticks([0,100,200,300,400,500]); fax.tick_params(axis="y",labelsize=6.5,length=2,pad=2); fax.tick_params(axis="x",length=0,pad=3)
fax.grid(axis="y",color=grid,lw=.55,zorder=0); fax.spines["top"].set_visible(False); fax.spines["right"].set_visible(False)
fax.spines["left"].set_color("#7B8794"); fax.spines["bottom"].set_color("#7B8794")
for b,v in zip(bars,vals):
    fax.text(b.get_x()+b.get_width()/2,v+8,str(v),ha="center",va="bottom",fontsize=7.1,fontweight="bold",color=ink)

# Three takeaways
panel(.15,.48,12.7,2.55,"KEY TAKEAWAYS",blue)
items=[
("1","LUT-matched lookup","Two LUT6s per count table."),
("2","400 MHz target met","Unsigned: 433 MHz\nSigned: 410 MHz."),
("3","Array throughput","6 × 6, N = 16: 154.7 GMAC/s,\n1.6 × the LUT array.")
]
xs=[.42,4.62,8.82]; ws=[3.95,3.95,3.95]; cs=[blue,green,purple]; fs=[blueL,greenL,purpleL]
for (n,h,d),x,w,c,f in zip(items,xs,ws,cs,fs):
    rounded(x,.91,w,1.62,f,c,.8)
    ax.text(x+.30,2.12,n,ha="center",va="center",fontsize=8.2,fontweight="bold",color="white",
            bbox=dict(boxstyle="circle,pad=.22",fc=c,ec=c))
    ax.text(x+.62,2.12,h,ha="left",va="center",fontsize=7.4,fontweight="bold",color=c)
    ax.text(x+.18,1.55,d,ha="left",va="center",fontsize=6.8,color=ink,linespacing=1.25,wrap=True)
ax.text(6.5,.20,"Chart values are plotted from manuscript results; Fmax values are estimates from the 2.5 ns run.",
        ha="center",va="center",fontsize=6.2,color=muted)

png=os.path.join(OUT,"graphical_abstract_readable.png")
fig.canvas.draw()
tif=os.path.join(OUT,"graphical_abstract_readable_600dpi.tif")
pdf=os.path.join(OUT,"graphical_abstract_readable.pdf")
fig.savefig(png,dpi=300,facecolor="white")
fig.savefig(tif,dpi=600,facecolor="white",pil_kwargs={"compression":"tiff_lzw"})
fig.savefig(pdf,facecolor="white")
plt.close(fig)
print("Saved PNG, TIFF, and PDF in",OUT)
