#!/usr/bin/env python3
"""Alpha 1.5 AP3: Bild „Pilze im Jahreslauf“ aus der CSV von tools/oekologie_jahr.gd.
python3 tools/bild_pilze.py /tmp/oeko_jahr2.csv docs/bilder/alpha15_pilze.png"""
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
fig, axs = plt.subplots(3, 1, figsize=(13, 9.5), sharex=True, gridspec_kw={"hspace": 0.3})
seasons = [(0, 8, "Frühling"), (8, 16, "Sommer"), (16, 24, "Herbst"), (24, 32, "Winter")]

def frame(ax, title, unit, pad=6):
    for i, (a, b, n) in enumerate(seasons):
        if i % 2 == 1:
            ax.axvspan(a, b, color="#f4f4f4", zorder=0)
    ax.set_title(title, loc="left", fontsize=12.5, color=TXT, pad=pad)
    ax.set_ylabel(unit)
    ax.grid(axis="y", color=GRID, lw=0.8)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.set_xlim(0, 32)

def lines(ax, series, loc="upper left"):
    ends = []
    for label, ys, col in series:
        ax.plot(t, ys, color=col, lw=2, label=label)
        ends.append([ys[-1], label])
    lo, hi = ax.get_ylim()
    gap = 0.07 * (hi - lo)
    ends.sort()
    for i in range(1, len(ends)):
        if ends[i][0] - ends[i - 1][0] < gap:
            ends[i][0] = ends[i - 1][0] + gap
    for y, label in ends:
        ax.annotate(label, (t[-1], y), xytext=(6, 0), textcoords="offset points", va="center", color=TXT, fontsize=10.5)
    if len(series) > 1:
        ax.legend(loc=loc, frameon=False, ncol=len(series), fontsize=10)

ax = axs[0]
frame(ax, "18 Pilze: Myzel im Boden (Trockenmasse) und Fruchtkörper über dem Boden (Frischmasse = Nahrungsquelle)", "kg", pad=22)
lines(ax, [("Myzel", f("myzel_kg"), S1), ("Fruchtkörper", f("pilze_kg"), S3)], loc="center right")
for a, b, n in seasons:
    ax.text((a + b) / 2, 1.02, n, transform=ax.get_xaxis_transform(), ha="center", va="bottom", color=TXT2, fontsize=10.5)

ax = axs[1]
frame(ax, "Streu auf der ganzen Karte (tote Biomasse; Pilze und Zersetzung bauen sie ab, Laub und Früchte füllen nach)", "kg TM")
lines(ax, [("Streu", f("streu_kg"), S2)])

ax = axs[2]
frame(ax, "Kohlenstoff aus der Streu in die Luft, aufsummiert: durch Pilze veratmet und durch Zersetzung", "kg TM")
lines(ax, [("Pilzatmung", f("pilzatmung_kg"), S1), ("Zersetzung", f("zersetzt_kg"), S3)])
ax.set_xlabel("Spieltag (ein Spieljahr = 32 Tage)")
fig.suptitle("Alpha 1.5 – Pilze leben von der Streu („Lichtung im Jahreslauf“, ohne Wesen)", x=0.06, ha="left", fontsize=15, color=TXT, y=0.985)
fig.text(0.06, 0.94, "Das Myzel wächst im feuchten Frühling, die Dürre im Frühsommer bremst es; Fruchtkörper entstehen ab genug Myzel bei feuchtem\n"
         "Boden, vor allem im Spätsommer und Herbst, und zerfallen in wenigen Tagen. Ohne Streu kein Pilz. Bilanzen in jedem Schritt geschlossen.",
         fontsize=10.5, color=TXT2, va="top", linespacing=1.4)
fig.subplots_adjust(left=0.06, right=0.89, top=0.83, bottom=0.07)
fig.savefig(dst, dpi=110)
print(dst)
