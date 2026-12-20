#!/usr/bin/env python3
"""Alpha 1.5 AP1/AP2/AP4: Bild „Ein Jahr Beerensträucher“ aus der CSV von tools/oekologie_jahr.gd.
python3 tools/bild_oekologie.py /tmp/oeko_jahr.csv docs/bilder/alpha15_jahreslauf.png"""
import csv, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

src, dst = sys.argv[1], sys.argv[2]
rows = list(csv.DictReader(open(src, encoding="utf-8"), delimiter=";"))
f = lambda k: [float(r[k]) for r in rows]
t = f("tag")
S1, S2, S3, TXT, TXT2, GRID = "#257de0", "#f47230", "#00b894", "#191919", "#666666", "#e6e6e6"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "axes.edgecolor": "#bbbbbb", "axes.labelcolor": TXT2,
                     "xtick.color": TXT2, "ytick.color": TXT2})
fig, axs = plt.subplots(3, 1, figsize=(13, 9.5), sharex=True, gridspec_kw={"hspace": 0.28})
seasons = [(0, 8, "Frühling"), (8, 16, "Sommer"), (16, 24, "Herbst"), (24, 32, "Winter")]

def frame(ax, title, unit):
    for i, (a, b, n) in enumerate(seasons):
        if i % 2 == 1:
            ax.axvspan(a, b, color="#f4f4f4", zorder=0)
    ax.set_title(title, loc="left", fontsize=12.5, color=TXT, pad=6)
    ax.set_ylabel(unit)
    ax.grid(axis="y", color=GRID, lw=0.8)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.set_xlim(0, 32)

def lines(ax, series):
    ends = []
    for label, ys, col in series:
        ax.plot(t, ys, color=col, lw=2, label=label)
        ends.append([ys[-1], label])
    lo, hi = ax.get_ylim()
    gap = 0.07 * (hi - lo)                     # Endbeschriftungen nicht übereinander
    ends.sort()
    for i in range(1, len(ends)):
        if ends[i][0] - ends[i - 1][0] < gap:
            ends[i][0] = ends[i - 1][0] + gap
    for y, label in ends:
        ax.annotate(label, (t[-1], y), xytext=(6, 0), textcoords="offset points", va="center", color=TXT, fontsize=10.5)
    ax.legend(loc="upper left", frameon=False, ncol=len(series), fontsize=10)

ax = axs[0]
frame(ax, "27 Beerensträucher: Blätter und Reserve (Trockenmasse), Beeren an den Sträuchern (Frischmasse = Nahrungsquelle)", "kg")
lines(ax, [("Blätter", f("blatt_kg"), S1), ("Reserve", f("reserve_kg"), S2), ("Beeren", f("beeren_kg"), S3)])
for a, b, n in seasons:
    ax.text((a + b) / 2, 1.02, n, transform=ax.get_xaxis_transform(), ha="center", va="bottom", color=TXT2, fontsize=10.5)
ax.set_title(ax.get_title(), loc="left", fontsize=12.5, color=TXT, pad=22)

ax = axs[1]
frame(ax, "Kohlenstoff, aufsummiert: aus der Luft gebunden, von Pflanzen veratmet, aus der Streu zersetzt", "kg TM")
lines(ax, [("gebunden", f("gebunden_kg"), S1), ("veratmet", f("veratmet_kg"), S2), ("zersetzt", f("zersetzt_kg"), S3)])

ax = axs[2]
frame(ax, "Nahrung, aufsummiert: Beeren gewachsen und abgefallen (zu Streu)", "kg frisch")
lines(ax, [("gewachsen", f("gewachsen_kg"), S1), ("zu Streu", f("zu_streu_kg"), S2)])
ax.set_xlabel("Spieltag (ein Spieljahr = 32 Tage)")
fig.suptitle("Alpha 1.5 – Ein Spieljahr auf der „Lichtung im Jahreslauf“ (Profil Kreislauf, ohne Wesen)", x=0.06, ha="left", fontsize=15, color=TXT, y=0.985)
fig.text(0.06, 0.94, "Trockenmassen-, Stickstoff- und Nahrungsbilanz in jedem Schritt geschlossen (Fehler unter 10⁻¹¹ kg).\n"
         "Austrieb aus der Reserve, Frucht im Sommer, Laubfall im Herbst, Winterruhe. Die Dürre im Frühsommer (Tag 7–10) bremst das Wachstum.",
         fontsize=10.5, color=TXT2, va="top", linespacing=1.4)
fig.subplots_adjust(left=0.06, right=0.9, top=0.855, bottom=0.07)
fig.savefig(dst, dpi=110)
print(dst)
