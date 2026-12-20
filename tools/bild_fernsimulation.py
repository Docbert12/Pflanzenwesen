#!/usr/bin/env python3
"""Alpha 1.5 AP9: Bild „Rechenzeit: verteilte Schritte und Fernsimulation“ aus tools/oekologie_last.gd.
python3 tools/bild_fernsimulation.py /tmp/oeko_last.csv docs/bilder/alpha15_fernsimulation.png 60"""
import csv, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

rows = list(csv.DictReader(open(sys.argv[1], encoding="utf-8"), delimiter=";"))
dst = sys.argv[2]
sph = int(sys.argv[3]) if len(sys.argv) > 3 else 60
once = [float(r["ms"]) for r in rows if r["modus"] == "einmal"]
once_avg = sum(once[1:]) / max(1, len(once[1:]))
series = {}
for r in rows:
    if r["modus"] in ("nah", "fern"):
        series.setdefault(r["modus"], []).append((int(r["abschnitt"]) / sph, float(r["ms"])))
A, B, C, TXT, TXT2 = "#257de0", "#00b894", "#f47230", "#191919", "#666666"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "axes.edgecolor": "#bbbbbb", "axes.labelcolor": TXT2, "xtick.color": TXT2, "ytick.color": TXT2})
fig, axs = plt.subplots(1, 2, figsize=(15, 6.2), gridspec_kw={"wspace": 0.25, "width_ratios": [2.2, 1]})
ax = axs[0]
hours = int(max(t for t, _ in series["nah"])) + 1
ax.vlines(range(1, hours + 1), 0, once_avg, color=C, lw=3, label="alles auf einmal (je Stunde, Ø %.0f ms)" % once_avg)
for name, col, lab in [("nah", A, "verteilt, alle Pflanzen nah"), ("fern", B, "verteilt, alle Pflanzen fern")]:
    ts = [t for t, _ in series[name]]
    ms = [m for _, m in series[name]]
    ax.plot(ts, ms, color=col, lw=1.2, label=lab)
ax.set_xlabel("Spielstunde")
ax.set_ylabel("Rechenzeit je Abschnitt [ms]")
ax.set_xlim(0, hours)
ax.grid(axis="y", color="#e6e6e6", lw=0.8)
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
ax.legend(loc="center right", frameon=True, facecolor="white", edgecolor="none", framealpha=0.95, fontsize=10)
ax.set_title("3.000 Pflanzen auf 128 × 128 m: Rechenzeit über 12 Spielstunden", loc="left", fontsize=12, color=TXT)
ax2 = axs[1]
tot = {k: sum(m for _, m in v) / 12.0 for k, v in series.items()}
peak = {k: max(m for _, m in v) for k, v in series.items()}
labels = ["auf einmal", "verteilt\nnah", "verteilt\nfern"]
vals = [once_avg, peak["nah"], peak["fern"]]
bars = ax2.bar([0, 1, 2], vals, color=[C, A, B], width=0.6)
for b, v in zip(bars, vals):
    ax2.text(b.get_x() + b.get_width() / 2, v + 1, ("%.1f ms" % v).replace(".", ","), ha="center", va="bottom", color=TXT, fontsize=10.5)
ax2.set_xticks([0, 1, 2], labels)
ax2.set_ylabel("längster einzelner Rechenschritt [ms]")
ax2.grid(axis="y", color="#e6e6e6", lw=0.8)
for s in ("top", "right"):
    ax2.spines[s].set_visible(False)
ax2.set_title("Längster Rechenschritt (ein Bild sind 16,7 ms)", loc="left", fontsize=12, color=TXT)
fig.suptitle("Alpha 1.5 – Verteilte Schritte und Fernsimulation der Pflanzen (Messung, Modell ohne Welt)", x=0.05, ha="left", fontsize=15, color=TXT, y=0.98)
fig.text(0.05, 0.9, "Jede Spielstunde ist in %d Abschnitte geteilt; jede Pflanze rechnet in ihrem Abschnitt. Ohne Wesen im Umkreis von 40 m rechnet eine Pflanze nur alle 6 Stunden\n"
         "einen Schritt über die ganze Zeit (gleiche Formeln, gleiche Bilanz; Biomasse nach 6 Tagen auf 0,4 %% gleich). Je Stunde: nah %.0f ms, fern %.0f ms, auf einmal %.0f ms." % (sph, tot["nah"], tot["fern"], once_avg),
         fontsize=10.5, color=TXT2, va="top", linespacing=1.4)
fig.subplots_adjust(left=0.05, right=0.98, top=0.78, bottom=0.12)
fig.savefig(dst, dpi=110)
print(dst)
