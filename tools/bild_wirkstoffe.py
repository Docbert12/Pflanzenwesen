#!/usr/bin/env python3
"""Alpha 1.5 AP8: Bild „Wirkstoffe und Lernen“ aus der Ausgabe von tools/run_ecology_tests.gd -- --only=_t10.
python3 tools/bild_wirkstoffe.py /tmp/eco_t10.log docs/bilder/alpha15_wirkstoffe.png"""
import re, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

log = open(sys.argv[1], encoding="utf-8").read()
def f(p):
    m = re.search(p, log)
    if not m:
        raise SystemExit("nicht gefunden: " + p)
    return [float(x) for x in m.groups()]
harm, = f(r"schadet dem Rumpf um ([\d.]+)")
seen, own = f(r"Belege ([\d.]+) statt ([\d.]+)")
alpha, = f(r'"alpha": ([\d.]+)')
heard = alpha - 1.0
d0, d1 = f(r"Schaden ([\d.]+) → ([\d.]+)")
A, B, C, TXT, TXT2 = "#257de0", "#f47230", "#00b894", "#191919", "#666666"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "axes.edgecolor": "#bbbbbb", "axes.labelcolor": TXT2, "xtick.color": TXT2, "ytick.color": TXT2})
fig, axs = plt.subplots(1, 3, figsize=(15, 6.0), gridspec_kw={"wspace": 0.4, "width_ratios": [1, 1, 1.3]})
def style(ax, title, unit):
    ax.set_title(title, loc="left", fontsize=12, color=TXT)
    ax.set_ylabel(unit)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.grid(axis="y", color="#e6e6e6", lw=0.8)
    ax.set_axisbelow(True)
def labels(ax, bars, vals, fmt="%.2f"):
    lo, hi = ax.get_ylim()
    for bar, v in zip(bars, vals):
        ax.text(bar.get_x() + bar.get_width() / 2, v + 0.02 * (hi - lo), (fmt % v).replace(".", ","), ha="center", va="bottom", color=TXT, fontsize=10.5)
ax = axs[0]
bars = ax.bar([0, 1], [0.0, harm], color=[A, B], width=0.6)
ax.set_xticks([0, 1], ["vorher", "nach 0,1 kg\nGiftpflanze"])
ax.set_ylim(0, 0.5)
style(ax, "Giftpflanze: Schaden am Rumpf", "Schaden (0 … 1)")
labels(ax, bars, [0.0, harm])
ax = axs[1]
bars = ax.bar([0, 1], [d0, d1], color=[B, C], width=0.6)
ax.set_xticks([0, 1], ["verletzt", "nach 0,1 kg\nHeilkraut"])
ax.set_ylim(0, 0.5)
style(ax, "Heilkraut: Schaden sinkt", "Schaden (0 … 1)")
labels(ax, bars, [d0, d1])
ax = axs[2]
vals = [own, seen, heard]
bars = ax.bar([0, 1, 2], vals, color=[A, A, A], width=0.6)
ax.set_xticks([0, 1, 2], ["selbst gegessen", "zugesehen", "gehört"])
ax.set_ylim(0, 1.2)
style(ax, "„Giftpflanze macht krank“: Gewicht der Belege", "Belege")
labels(ax, bars, vals)
ax.axhline(0.9, color="#999999", lw=1, ls="--")
ax.text(2.45, 0.92, "ab hier gemieden", ha="right", va="bottom", color=TXT2, fontsize=10)
fig.suptitle("Alpha 1.5 – Wirkstoffe: Heilkraut heilt, Giftpflanze schadet; die Wesen lernen es (Prüfung in der Welt)", x=0.05, ha="left", fontsize=15, color=TXT, y=0.98)
fig.text(0.05, 0.895, "Wer Giftpflanze isst, merkt es am eigenen Leib und meidet sie danach. Wer zusieht, vermutet es schwächer; wer es nur erzählt bekommt, noch\n"
         "schwächer (nach Vertrauen in den Sprecher). Pilz rot ist bei etwa jedem dritten Pilz schwach giftig. Auf der „Lichtung“ (Profil statisch) wirkt nichts.",
         fontsize=10.5, color=TXT2, va="top", linespacing=1.4)
fig.subplots_adjust(left=0.05, right=0.98, top=0.76, bottom=0.14)
fig.savefig(sys.argv[2], dpi=110)
print(sys.argv[2])
