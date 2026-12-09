import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
import numpy as np, csv

plt.rcParams.update({"font.family":["Liberation Sans","Arial","DejaVu Sans"],"font.size":8,
                     "axes.linewidth":0.6,"pdf.fonttype":42,"ps.fonttype":42})
COL=3.3  # inches, 84 mm column width

sizes=["32×24","64×48","128×96","320×240"]
W=np.array([32,64,128,320]); H=np.array([24,48,96,240])
inp=W*H
fr16=np.array([1059,4432,18090,114607]); fr2=np.array([1095,4502,18270,115001])
frNS=np.array([770,3074,12290,76802])
first_st=np.array([70,137,262,649]); first_ns=np.array([70,134,262,646])

# data table for the paper
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
RESULTS_DIR = BASE_DIR.parent / "results"
RESULTS_DIR.mkdir(parents=True, exist_ok=True)

with open(RESULTS_DIR / "results_table_generated.csv", "w", newline="") as f:
    w=csv.writer(f); w.writerow(["image","FIFO depth","sink","frame_cycles","cycles_per_input_pixel","first_output_cycles"])
    for i,s in enumerate(sizes):
        w.writerow([s,16,"no stall",frNS[i],round(frNS[i]/inp[i],3),first_ns[i]])
        w.writerow([s,16,"irregular stall",fr16[i],round(fr16[i]/inp[i],3),first_st[i]])
        w.writerow([s,2,"irregular stall",fr2[i],round(fr2[i]/inp[i],3),first_st[i]])


def save(fig, name):
    fig.savefig(BASE_DIR / f"{name}.pdf", bbox_inches="tight")
    fig.savefig(BASE_DIR / f"{name}.png", dpi=600, bbox_inches="tight")
    plt.close(fig)


# ---- Fig1 block diagram
fig,ax=plt.subplots(figsize=(7.0,2.3)); ax.set_xlim(0,100); ax.set_ylim(0,34); ax.axis("off")
ax.text(50,0.3,"v/d/l = valid, data, last (TLAST)",ha="center",fontsize=6.5)
def box(x,y,w,h,t,fs=8,lw=0.9,ls="-"):
    ax.add_patch(FancyBboxPatch((x,y),w,h,boxstyle="round,pad=0.2,rounding_size=0.8",fc="white",ec="black",lw=lw,ls=ls))
    ax.text(x+w/2,y+h/2,t,ha="center",va="center",fontsize=fs)
def arrow(x1,x2,y,label):
    ax.add_patch(FancyArrowPatch((x1,y),(x2,y),arrowstyle="-|>",mutation_scale=8,lw=0.8,color="black"))
    ax.text((x1+x2)/2,y+1.6,label,ha="center",va="bottom",fontsize=6.5)
box(1,10,13,14,"Input\nsource\n(external)",ls="--")
box(25,3,38,28,"")
ax.text(44,28.4,"sobel3x3  (W, H)",ha="center",fontsize=8,fontweight="bold")
box(27,16.5,12,8,"Line buffer 1\n(W×8 b)",fs=7); box(27,6,12,8,"Line buffer 2\n(W×8 b)",fs=7)
box(42,11,19,10,"3×3 window\n+ Gx, Gy, |Gx|+|Gy|,\nsaturate to 255",fs=6.8)
box(70,10,13,14,"axis_fifo\n(DEPTH)\n8-bit data\n+ TLAST",fs=7.5)
box(88,10,11,14,"Receiver\n(sink stall)",fs=7.5)
arrow(14.2,24.8,17,"v/d/l"); arrow(24.8,14.2,13,"ready")
arrow(63.2,69.8,17,"v/d/l"); arrow(69.8,63.2,13,"ready")
arrow(83.2,87.8,17,""); arrow(87.8,83.2,13,"")
ax.text(85.5,18.3,"v/d/l",ha="center",fontsize=6.5); ax.text(85.5,8.2,"ready",ha="center",fontsize=6.5)
ax.add_patch(FancyArrowPatch((39.2,20.5),(41.8,17.5),arrowstyle="-|>",mutation_scale=7,lw=0.7,color="black"))
ax.add_patch(FancyArrowPatch((39.2,10),(41.8,14.5),arrowstyle="-|>",mutation_scale=7,lw=0.7,color="black"))
save(fig,"Fig1_architecture")

# ---- Fig2 cell counts
fig,ax=plt.subplots(figsize=(COL,2.5))
lab=["E11","E12","E13"]; sob=[3138,3018,3018]; fifo=[1190,1190,869]; oth=[28,28,28]
x=np.arange(3)
ax.bar(x,sob,0.55,color="white",edgecolor="black",hatch="///",lw=0.6,label="Sobel stage")
ax.bar(x,fifo,0.55,bottom=sob,color="0.75",edgecolor="black",lw=0.6,label="FIFO")
ax.bar(x,oth,0.55,bottom=np.array(sob)+np.array(fifo),color="black",edgecolor="black",lw=0.6,label="Receiver + top")
for i,t in enumerate([4356,4236,3915]): ax.text(i,t+90,f"{t:,}",ha="center",fontsize=7)
ax.set_xticks(x); ax.set_xticklabels(["E11\nbaseline","E12\n+ counters","E13\n+ pointers"])
ax.set_ylabel("Generic mapped cells (Yosys)"); ax.set_ylim(0,5900); ax.legend(frameon=False,fontsize=6.5,loc="upper center",ncol=3,columnspacing=1.0,handlelength=1.2)
ax.spines[["top","right"]].set_visible(False)
save(fig,"Fig4_cell_counts")

# ---- Fig3 cycles per input pixel
fig,ax=plt.subplots(figsize=(COL,2.5))
x=np.arange(4); b=0.26
ax.bar(x-b,frNS/inp,b,color="white",edgecolor="black",hatch="..",lw=0.6,label="No stall, depth 16")
ax.bar(x,fr16/inp,b,color="0.75",edgecolor="black",lw=0.6,label="Irregular stall, depth 16")
ax.bar(x+b,fr2/inp,b,color="white",edgecolor="black",hatch="///",lw=0.6,label="Irregular stall, depth 2")
ax.set_xticks(x); ax.set_xticklabels(sizes); ax.set_xlabel("Image size (pixels)"); ax.set_ylabel("Frame cycles per input pixel")
ax.set_ylim(0,1.95); ax.legend(frameon=False,fontsize=6.5,loc="upper left"); ax.spines[["top","right"]].set_visible(False)
save(fig,"Fig3_frame_cycles")

# ---- Fig4 first output latency
fig,ax=plt.subplots(figsize=(COL,2.5))
ax.plot(W,first_ns,"o-",color="black",ms=4,lw=0.8,label="No stall")
ax.plot(W,first_st,"s--",color="0.35",ms=4,lw=0.8,mfc="white",label="Irregular stall")
ax.plot(W,2*W+6,":",color="black",lw=0.8,label="2W + 6")
ax.set_xlabel("Image width W (pixels)"); ax.set_ylabel("First-output latency (cycles)")
ax.legend(frameon=False,fontsize=6.5,loc="upper left"); ax.spines[["top","right"]].set_visible(False)
save(fig,"Fig2_first_output_latency")
print("ok")
