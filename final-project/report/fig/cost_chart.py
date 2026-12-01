import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
data = [  # name, full frames, stock s, selective s
 ("P4_3",2,40,13),("P6_13",5,3,2),("P6_1",16,6,9),("P6_18",16,4,14),("P6_17",19,13,18),
 ("P6_14",22,10,9),("ChaCha20",12,3,16),("tls1_cbc",28,1,2),("EC_163",32,3,5),("Poly1305",39,6,12),
 ("curve25519",298,39,65),("P6_27",495,6625,20),("P5_1",19258,None,188)]
GRAY="#8A847E"; BLUE="#2F5D8A"; INK="#2B2B2B"; MUTED="#626B70"
plt.rcParams.update({"font.family":"DejaVu Sans","font.size":9})
fig, ax = plt.subplots(figsize=(7.2,3.3))
ax.set_xscale("log"); ax.set_yscale("log")
for n,f,s,t in data:
    top = 21600 if s is None else s
    ax.plot([f,f],[top,t],color="#C9C4BF",lw=1.2,zorder=1)
    if s is None:
        ax.scatter([f],[top],s=28,facecolors="white",edgecolors=GRAY,linewidths=1.2,zorder=3)
    else:
        ax.scatter([f],[s],s=28,color=GRAY,zorder=3)
    ax.scatter([f],[t],s=28,color=BLUE,zorder=4)
ax.annotate("P6_27  6625 s → 20 s",(495,6625),xytext=(7,-3),textcoords="offset points",color=INK,fontsize=8)
ax.annotate("P5_1  no result in 6 h → 188 s",(19258,21600),xytext=(-150,-4),textcoords="offset points",color=INK,fontsize=8)
ax.annotate("curve25519",(298,65),xytext=(10,6),textcoords="offset points",color=MUTED,fontsize=8)
ax.annotate("small programs\n(Table 3 AES, DES, and new cases)",(14,40),xytext=(-4,28),textcoords="offset points",color=MUTED,fontsize=8,ha="center")
ax.set_xlabel("Inlined procedure bodies with full inlining (log scale)",color=MUTED)
ax.set_ylabel("Boogie time, steps 2+3 (s)",color=MUTED)
ax.set_ylim(0.6,60000); ax.set_xlim(1.4,60000)
for sp in ("top","right"): ax.spines[sp].set_visible(False)
for sp in ("left","bottom"): ax.spines[sp].set_color("#B8B2AC")
ax.tick_params(colors=MUTED)
ax.grid(True,which="major",axis="y",color="#ECE8E6",lw=1)
ax.scatter([],[],s=28,color=GRAY,label="Stock CT-Prover")
ax.scatter([],[],s=28,facecolors="white",edgecolors=GRAY,linewidths=1.2,label="Stock, no result (6 h cap)")
ax.scatter([],[],s=28,color=BLUE,label="Selective inlining")
ax.legend(loc="lower right",frameon=False,labelcolor=INK)
fig.tight_layout(); fig.savefig("cost.pdf",facecolor="white")
