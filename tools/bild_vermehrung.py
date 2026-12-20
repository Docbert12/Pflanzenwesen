#!/usr/bin/env python3
"""Alpha 1.5 AP5: Bild „Vermehrung“ – Draufsicht: Samenbank je Rasterzelle und Pflanzen nach Stufe.
python3 tools/bild_vermehrung.py /tmp/oeko_ap5.json /tmp/oeko_ap5.csv docs/bilder/alpha15_vermehrung.png"""
import csv, json, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap

d = json.load(open(sys.argv[1], encoding="utf-8"))
rows = list(csv.DictReader(open(sys.argv[2], encoding="utf-8"), delimiter=";"))
dst = sys.argv[3]
gw, gh, gm = d["gw"], d["gh"], d["grid_m"]
TXT, TXT2 = "#191919", "#666666"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "axes.edgecolor": "#bbbbbb", "axes.labelcolor": TXT2,
                     "xtick.color": TXT2, "ytick.color": TXT2})
fig = plt.figure(figsize=(14, 8.6))
ax1 = fig.add_axes([0.05, 0.16, 0.40, 0.64])
ax2 = fig.add_axes([0.55, 0.16, 0.40, 0.64])
# Samenbank (g je Rasterzelle, nur Strauchsamen) – einfarbig hell → dunkel
grid = [[0.0] * gw for _ in range(gh)]
spores = [[0.0] * gw for _ in range(gh)]
for c, sid, kg in d["samen"]:
    (grid if sid == "P007" else spores)[c // gw][c % gw] += kg * 1000.0
cmap = LinearSegmentedColormap.from_list("blau", ["#f4f8fd", "#257de0", "#0b3a75"])
im = ax1.imshow(grid, origin="lower", extent=[0, gw * gm, 0, gh * gm], cmap=cmap, vmin=0)
cb = fig.colorbar(im, ax=ax1, fraction=0.046, pad=0.03)
cb.set_label("Samen des Beerenstrauchs je Rasterzelle [g]")
for p in d["pflanzen"]:
    if p["art"] == "P007" and p["stufe"] == "reif":
        ax1.plot(p["x"], p["z"], "o", ms=7, mfc="none", mec="#191919", mew=1.4)
ax1.set_title("Samenbank: Samen fallen unter die Sträucher\nund in die Nachbarzellen (Kreise = reife Sträucher)", loc="left", fontsize=12, color=TXT)
ax1.set_xlabel("x [m]"); ax1.set_ylabel("z [m]")
# Pflanzen nach Stufe
land = d["land"]
lg = [[land[z * gw + x] for x in range(gw)] for z in range(gh)]
ax2.imshow(lg, origin="lower", extent=[0, gw * gm, 0, gh * gm], cmap=LinearSegmentedColormap.from_list("land", ["#cfe3f5", "#f6f3ea"]), vmin=0, vmax=1)
style = {("P007", "reif"): ("o", 9, "#008a17", "Strauch reif"), ("P007", "jung"): ("o", 7, "#00b894", "Strauch jung"),
         ("P007", "keimling"): ("o", 5, "#f2a600", "Keimling (aus Samen)"), ("pilz", "reif"): ("s", 7, "#f47230", "Pilz (Myzel)"),
         ("pilz", "keimling"): ("D", 7, "#6a4ce2", "Pilz aus Sporen")}
seen = set()
for p in d["pflanzen"]:
    key = ("P007" if p["art"] == "P007" else "pilz", p["stufe"] if p["stufe"] in ("reif", "jung", "keimling") else "reif")
    if key not in style:
        continue
    m, ms, col, lab = style[key]
    ax2.plot(p["x"], p["z"], m, ms=ms, color=col, mec="white", mew=0.8, label=lab if key not in seen else None)
    seen.add(key)
ax2.set_xlim(0, gw * gm); ax2.set_ylim(0, gh * gm)
ax2.legend(loc="upper center", bbox_to_anchor=(0.5, -0.09), frameon=False, fontsize=10, ncol=3)
ax2.set_title("Pflanzen und Pilze nach Stufe (blau = Wasser)", loc="left", fontsize=12, color=TXT)
ax2.set_xlabel("x [m]")
last = rows[-1]
fig.suptitle("Alpha 1.5 – Vermehrung: Samen, Keimlinge, Sporen („Lichtung im Jahreslauf“, Tag %.0f, ohne Wesen)" % float(d["tag"]), x=0.05, ha="left", fontsize=15, color=TXT, y=0.975)
died = ", ".join("%s: %d" % (k, v) for k, v in d["gestorben"].items()) or "keine"
fig.text(0.05, 0.915, "Gekeimt bisher: %d · gestorben: %s · Samen in der Bank: %.0f g · Samen und Sporen sind gebuchte Masse (Bilanz geschlossen)." % (
    int(d["gekeimt"]), died, 1000.0 * float(last["samen_kg"])), fontsize=10.5, color=TXT2)
fig.savefig(dst, dpi=110)
print(dst)
