#!/usr/bin/env python3
"""Alpha 1.6 – Bevölkerungsverlauf aus Beobachtungsläufen (CSV von tools/oekologie_jahr.gd).
python3 tools/bild_bevoelkerung.py <ziel.png> <titel> <name1>=<lauf1.csv> [<name2>=<lauf2.csv> …]   (höchstens 3 Läufe)"""
import csv, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

dst, title = sys.argv[1:3]
runs = [a.split("=", 1) for a in sys.argv[3:6]]
COL, TXT, TXT2 = ["#257de0", "#f47230", "#00b894"], "#191919", "#666666"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "axes.edgecolor": "#bbbbbb", "axes.labelcolor": TXT2, "xtick.color": TXT2, "ytick.color": TXT2})
data = [(n, list(csv.DictReader(open(p, encoding="utf-8"), delimiter=";"))) for n, p in runs]
val = lambda rows, k: [float(r.get(k) or 0.0) for r in rows]
end = max(val(r, "tag")[-1] for _, r in data)
panels = [("Lebende Wesen", "Wesen", lambda r: val(r, "wesen_lebend")),
          ("Nahrung in der Welt und im Vorrat", "kJ", lambda r: [a + b for a, b in zip(val(r, "nahrung_kj"), val(r, "vorrat_kj"))]),
          ("Stickstoff im Boden der Karte", "kg", lambda r: val(r, "boden_n_kg"))]
steps = [0]          # Felder mit ganzen Zahlen: als Treppe, Endwert beschriftet
if any(max(val(r, "tiere")) > 0 for _, r in data):          # Alpha 1.9: Karten mit Tieren
    panels.insert(1, ("Tiere auf der Karte", "Tiere", lambda r: val(r, "tiere")))
    steps.append(1)
fig, axs = plt.subplots(len(panels), 1, figsize=(13, 0.5 + 3.0 * len(panels)), sharex=True, gridspec_kw={"hspace": 0.32})
for pi, (ax, (t, unit, f)) in enumerate(zip(axs, panels)):
    for k in range(int(end // 8) + 1):
        a, b = 8 * k, min(8 * k + 8, end)
        if a >= end:
            break
        if k % 2:
            ax.axvspan(a, b, color="#f4f4f4", zorder=0)
        if pi == 0:
            ax.text((a + b) / 2, 1.02, ["Frühling", "Sommer", "Herbst", "Winter"][k % 4], transform=ax.get_xaxis_transform(), ha="center", va="bottom", color=TXT2, fontsize=10)
    for i, (n, rows) in enumerate(data):
        ys = f(rows)
        ax.plot(val(rows, "tag"), ys, color=COL[i], lw=2.2, drawstyle="steps-post" if pi in steps else "default", label=n)
        if pi in steps:
            # dicht beieinander liegende Endwerte auseinanderziehen, damit die Zahlen lesbar bleiben
            near = [f(r)[-1] for j, (_, r) in enumerate(data) if j != i and abs(f(r)[-1] - ys[-1]) < 2]
            dy = 0 if not near else (7 if ys[-1] > max(near) or (ys[-1] == max(near) and i == 0) else -7)
            ax.annotate("%d" % ys[-1], (val(rows, "tag")[-1], ys[-1]), xytext=(6, dy), textcoords="offset points", va="center", color=COL[i], fontweight="bold")
    ax.set_title(t, loc="left", fontsize=12.5, color=TXT, pad=22 if pi == 0 else 6)
    ax.set_ylabel(unit); ax.set_ylim(bottom=0); ax.set_xlim(0, end); ax.grid(axis="y", color="#e6e6e6", lw=0.8)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
axs[0].legend(loc="upper left", frameon=False)
axs[-1].set_xlabel("Spieltag (ein Spieljahr = 32 Tage)")
fig.suptitle(title, x=0.01, ha="left", fontsize=16, color=TXT)
fig.savefig(dst, dpi=100, bbox_inches="tight", facecolor="white")
print("Bild:", dst)
