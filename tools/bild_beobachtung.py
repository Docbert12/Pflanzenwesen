#!/usr/bin/env python3
"""Alpha 1.5 AP12: Bild zum Beobachtungslauf über ein Spieljahr (Lichtung im Jahreslauf, 50 Wesen).
python3 tools/bild_beobachtung.py [csv=docs/test_reports/alpha15_jahr_50wesen.csv] [png=docs/bilder/alpha15_beobachtung.png]
Die CSV schreibt tools/oekologie_jahr.gd (Spalten tag … todesursachen)."""
import csv, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

src = sys.argv[1] if len(sys.argv) > 1 else "docs/test_reports/alpha15_jahr_50wesen.csv"
dst = sys.argv[2] if len(sys.argv) > 2 else "docs/bilder/alpha15_beobachtung.png"
rows = list(csv.DictReader(open(src, encoding="utf-8"), delimiter=";"))
f = lambda k: [float(r[k]) for r in rows]
day = f("tag")
alive = f("wesen_lebend")
free = f("nahrung_frei_kg")
grown = f("gewachsen_kg")
eaten = f("gegessen_kg")
blue, orange, green, amber = "#257de0", "#f47230", "#00b894", "#f2a600"
ink, muted, grid = "#1f2328", "#6a737d", "#e6e8eb"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "axes.edgecolor": muted, "axes.labelcolor": ink,
                     "xtick.color": muted, "ytick.color": muted})
fig, axes = plt.subplots(2, 1, figsize=(12, 7.6), sharex=True, gridspec_kw={"hspace": 0.18})
seasons = [(0, 8, "Frühling"), (8, 16, "Sommer"), (16, 24, "Herbst"), (24, 32, "Winter")]
for ax in axes:
    for i, (a, b, name) in enumerate(seasons):
        if i % 2 == 1:
            ax.axvspan(a, b, color="#f4f5f7", zorder=0)
    ax.grid(axis="y", color=grid, linewidth=0.8)
    ax.spines[["top", "right"]].set_visible(False)
    ax.set_xlim(0, 32)
for a, b, name in seasons:
    axes[0].text((a + b) / 2, 54, name, ha="center", va="bottom", color=muted, fontsize=10)
ax = axes[0]
ax.plot(day, alive, color=blue, linewidth=2)
ax.set_ylim(0, 58)
ax.set_ylabel("lebende Wesen")
ax.text(6.2, 3, "alle verhungert (Tag 5,75)", color=blue, fontsize=10, va="bottom")
ax.set_title("Lichtung im Jahreslauf, 50 Wesen: die Startnahrung reicht drei Tage, neue Früchte kommen erst im Sommer",
             loc="left", fontsize=12.5, color=ink)
ax = axes[1]
ax.plot(day, free, color=orange, linewidth=2)
ax.plot(day, grown, color=green, linewidth=2)
ax.plot(day, eaten, color=amber, linewidth=2, linestyle="--")
ax.set_ylabel("kg frisch")
ax.set_xlabel("Spieltag")
ax.set_ylim(0, 40)
ends = [(free, orange, "frei verfügbar"), (grown, green, "im Jahr gebildet (Ernteteile)"), (eaten, amber, "gegessen (Summe)")]
ys = sorted([(e[0][-1], e[1], e[2]) for e in ends])
placed = []
for y, col, lab in ys:
    yy = y
    for p in placed:
        if abs(yy - p) < 2.4:
            yy = p + 2.4
    placed.append(yy)
    ax.text(32.3, yy, ("%s %.1f" % (lab, y)).replace(".", ","), color=col, fontsize=10, va="center", clip_on=False)
fig.text(0.01, 0.005, "Bilanz über das ganze Jahr geschlossen (Trockenmasse −2·10⁻¹² kg, Stickstoff −2·10⁻¹⁴ kg).\n"
         "Tragfähigkeit grob: 35 kg Ernteteile im Jahr ÷ etwa 0,19 kg je Wesen und Tag ≈ 5–6 Wesen.", color=muted, fontsize=9.5)
fig.subplots_adjust(left=0.07, right=0.80, top=0.93, bottom=0.11)
fig.savefig(dst, dpi=110)
print("geschrieben", dst)
