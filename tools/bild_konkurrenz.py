#!/usr/bin/env python3
"""Alpha 1.5 AP6: Bild „Konkurrenz und Verarmung“ aus der Ausgabe von tools/run_ecology_tests.gd (Prüfungen _t08).
python3 tools/bild_konkurrenz.py /tmp/eco_all.log docs/bilder/alpha15_konkurrenz.png"""
import re, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

log = open(sys.argv[1], encoding="utf-8").read()
def num(pat):
    m = re.search(pat, log)
    if not m:
        raise SystemExit("nicht gefunden: " + pat)
    return [float(x) for x in m.groups()]
under, alone = num(r"wächst in 4 Spieltagen weniger \(([\d.]+) g\) als ein Keimling allein \(([\d.]+) g\)")
crown, free = num(r"Lebensbaums \(Lichtanteil 0,35\) bindet ein Strauch weniger Kohlenstoff als im Freien \(([\d.]+) kg zu ([\d.]+) kg\)")
n_small, n_alone = num(r"neben dem Strauch weniger Gewebe auf \((-?[\d.]+) g\) als allein \((-?[\d.]+) g\)")
seeds_h, seeds_n, kh, kn = num(r"kaum Samen \(([\d.]+) g statt ([\d.]+) g\) und im nächsten Frühling keimt nichts \((\d+) Keimlinge statt (\d+)\)")
A, B, TXT, TXT2 = "#257de0", "#f47230", "#191919", "#666666"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "axes.edgecolor": "#bbbbbb", "axes.labelcolor": TXT2, "xtick.color": TXT2, "ytick.color": TXT2})
fig, axs = plt.subplots(1, 4, figsize=(15, 6.2), gridspec_kw={"wspace": 0.45})
panels = [
    ("Licht in der Rasterzelle", "Zuwachs Keimling in 4 Tagen [g]", ["allein", "unter dem\nStrauch"], [alone, under]),
    ("Krone des Lebensbaums", "gebunden in 2 Tagen [kg]", ["im Freien", "unter der\nKrone"], [free, crown]),
    ("Bodenstickstoff knapp", "Gewebezuwachs in 4 Tagen [g]", ["allein", "neben dem\nStrauch"], [n_alone, n_small]),
    ("Übernutzung: alles geerntet", "Samen bis zum Frühling [g]", ["nicht\ngeerntet", "täglich\nabgeerntet"], [seeds_n, seeds_h]),
]
for ax, (title, unit, labels, vals) in zip(axs, panels):
    bars = ax.bar([0, 1], vals, color=[A, B], width=0.6)
    ax.axhline(0, color="#999999", lw=0.8)
    ax.set_xticks([0, 1], labels)
    ax.set_title(title, loc="left", fontsize=12, color=TXT)
    ax.set_ylabel(unit)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.grid(axis="y", color="#e6e6e6", lw=0.8)
    ax.set_axisbelow(True)
    lo, hi = ax.get_ylim()
    for bar, v in zip(bars, vals):
        y = v + 0.02 * (hi - lo) if v >= 0 else v - 0.06 * (hi - lo)
        ax.text(bar.get_x() + bar.get_width() / 2, y, ("%.2f" % v).replace(".", ","), ha="center", va="bottom", color=TXT, fontsize=10.5)
axs[3].text(0.5, -0.30, "Keimlinge im Frühling: %d statt %d" % (int(kh), int(kn)), transform=axs[3].transAxes, ha="center", color=TXT2, fontsize=10.5)
fig.suptitle("Alpha 1.5 – Konkurrenz um Licht, Boden und Platz; Verarmung bei Übernutzung (Modellprüfungen)", x=0.05, ha="left", fontsize=15, color=TXT, y=0.98)
fig.text(0.05, 0.895, "Höhere Pflanzen beschatten niedrigere, die größere Wurzel erschließt den Bodenstickstoff zuerst, je Rasterzelle wachsen nur so viele\n"
         "Pflanzen, wie ausgewachsen Platz haben. Wer jede Frucht erntet, nimmt den Sträuchern die Samen: keine Keimlinge, keine versteckte Wiederherstellung.",
         fontsize=10.5, color=TXT2, va="top", linespacing=1.4)
fig.subplots_adjust(left=0.05, right=0.98, top=0.75, bottom=0.2)
fig.savefig(sys.argv[2], dpi=110)
print(sys.argv[2])
