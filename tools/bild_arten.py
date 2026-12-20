#!/usr/bin/env python3
"""Alpha 1.5 AP7: Bild „Arten“ – lebende Pflanzen je Gruppe im Jahreslauf und Übersicht importiert/darstellbar/spielbar.
python3 tools/bild_arten.py /tmp/oeko_ap7.csv docs/bilder/alpha15_arten.png"""
import csv, json, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

rows = list(csv.DictReader(open(sys.argv[1], encoding="utf-8"), delimiter=";"))
dst = sys.argv[2]
eco = json.load(open("data/config/ecology.json", encoding="utf-8"))
plants = {e["id"]: e for e in json.load(open("data/generated/excel/plants.json", encoding="utf-8"))["entries"]}
groups = [("Sträucher", ["P007", "P008"], "#257de0"), ("Gras", ["P011"], "#00b894"), ("Kräuter", ["P012", "P013", "P017", "P018", "P019"], "#f2a600"),
          ("Pilze", ["P009", "P010"], "#f47230")]
t = [float(r["tag"]) for r in rows]
counts = []
for r in rows:
    c = {}
    for part in (r.get("arten") or "").split(","):
        if ":" in part:
            k, v = part.split(":")
            c[k] = int(v)
    counts.append(c)
TXT, TXT2 = "#191919", "#666666"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "axes.edgecolor": "#bbbbbb", "axes.labelcolor": TXT2, "xtick.color": TXT2, "ytick.color": TXT2})
fig = plt.figure(figsize=(15, 8.4))
ax = fig.add_axes([0.05, 0.12, 0.42, 0.66])
for i, (a, b) in enumerate([(0, 8), (8, 16), (16, 24), (24, 32), (32, 40), (40, 48)]):
    if i % 2 == 1:
        ax.axvspan(a, b, color="#f4f4f4", zorder=0)
ends = []
for name, ids, col in groups:
    ys = [sum(c.get(k, 0) for k in ids) for c in counts]
    ax.plot(t, ys, color=col, lw=2, label=name)
    ends.append([ys[-1], name])
lo, hi = ax.get_ylim()
ends.sort()
for i in range(1, len(ends)):
    if ends[i][0] - ends[i - 1][0] < 0.06 * (hi - lo):
        ends[i][0] = ends[i - 1][0] + 0.06 * (hi - lo)
for y, name in ends:
    ax.annotate(name, (t[-1], y), xytext=(6, 0), textcoords="offset points", va="center", color=TXT, fontsize=10.5)
ax.set_xlim(0, max(t))
ax.set_xlabel("Spieltag (Spieljahr = 32 Tage; grau: Sommer und Winter)")
ax.set_ylabel("lebende Pflanzen")
ax.grid(axis="y", color="#e6e6e6", lw=0.8)
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
ax.legend(loc="upper left", frameon=False, fontsize=10)
ax.set_title("Lebende Pflanzen je Gruppe („Lichtung im Jahreslauf“, ohne Wesen)", loc="left", fontsize=12, color=TXT)
# Übersicht
ax2 = fig.add_axes([0.60, 0.06, 0.38, 0.74])
ax2.axis("off")
own = {"P007", "P009", "P010", "P011", "P013"}
ids = sorted(plants)
ax2.set_xlim(0, 10)
ax2.set_ylim(len(ids) + 1, -0.5)
for j, h in enumerate(["importiert", "darstellbar", "spielbar"]):
    ax2.text(5.2 + j * 1.6, -0.2, h, ha="center", fontsize=10, color=TXT2)
for i, sid in enumerate(ids):
    y = i + 0.8
    ax2.text(0.0, y, "%s %s" % (sid, plants[sid]["name"].replace("_", " ")), va="center", fontsize=10, color=TXT)
    marks = [True, "own" if sid in own else ("subst" if sid in eco["spot_species"]["grass"]["mix"].get("Wiese", {}) or sid in ("P008", "P019") else False), sid in eco["species"]]
    for j, m in enumerate(marks):
        x = 5.2 + j * 1.6
        if m is True or m == "own":
            ax2.plot(x, y, "o", ms=9, color="#008a17")
        elif m == "subst":
            ax2.plot(x, y, "o", ms=9, mfc="white", mec="#008a17", mew=2)
        else:
            ax2.plot(x, y, "x", ms=7, color="#999999", mew=1.5)
ax2.text(0.0, len(ids) + 0.8, "● ja   ○ ersatzweise mit fremdem Modell   × nein (Grund in docs/ecology.md)", fontsize=9.5, color=TXT2, va="center")
ax2.set_title("Übersicht der 20 Excel-Pflanzen", loc="left", fontsize=12, color=TXT)
fig.suptitle("Alpha 1.5 – Weitere Arten: Gras, Kräuter, Himbeerstrauch (10 von 20 Excel-Pflanzen spielbar)", x=0.05, ha="left", fontsize=15, color=TXT, y=0.975)
fig.text(0.05, 0.905, "Gräser und Kräuter breiten sich über Samen und Ausläufer bis an die Platzgrenze aus, ziehen im Winter ein und treiben im Frühling aus der Reserve aus.\n"
         "Klee bindet Stickstoff aus der Luft, die Wurzelknolle ist Nahrung auch im Winter. Bäume, Moose und Wasserpflanzen bleiben importiert, nicht spielbar.",
         fontsize=10.5, color=TXT2, va="top", linespacing=1.4)
fig.savefig(dst, dpi=110)
print(dst)
