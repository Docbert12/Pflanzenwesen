#!/usr/bin/env python3
"""Bild zum Nachtrag D21 (Alpha 1.11): Verlauf dreier Gäransätze und eines Bienenvolks.
Aufruf: python3 tools/bild_vorrat_d19.py <gaer.csv> <bienen.csv> <ziel.png> (CSV aus tools/gaer_verlauf.gd)."""
import csv, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

TXT, TXT2, GRID = "#191919", "#666666", "#e6e6e6"
COL = {"zucker": "#257de0", "ethanol": "#f47230", "milchsaeure": "#00b894", "essigsaeure": "#f2a600", "staerke": "#ee7fac"}
NAME = {"zucker": "Zucker", "ethanol": "Ethanol", "milchsaeure": "Milchsäure", "essigsaeure": "Essigsäure", "staerke": "Stärke"}


def end_labels(ax, items, top):
    """Namen am Linienende, senkrecht entzerrt (Mindestabstand 6 % der Höhe)."""
    items = sorted(items, key=lambda it: it[1])
    gap = 0.06 * top
    ys = []
    for name, y, x in items:
        y2 = max(y, ys[-1] + gap) if ys else y
        ys.append(y2)
    for (name, y, x), y2 in zip(items, ys):
        ax.annotate(name, (x, y), xytext=(x + 0.6, y2), textcoords="data", va="center", fontsize=8, color=TXT)


def lese(p):
    with open(p, encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter=";"))


def achse(ax, titel, ylab):
    ax.set_title(titel, loc="left", fontsize=11, color=TXT, pad=8)
    ax.set_ylabel(ylab, color=TXT2, fontsize=9)
    ax.grid(axis="y", color=GRID, linewidth=0.8)
    for s in ["top", "right"]:
        ax.spines[s].set_visible(False)
    for s in ["left", "bottom"]:
        ax.spines[s].set_color("#bbbbbb")
    ax.tick_params(colors=TXT2, labelsize=8)


def main():
    g, b, ziel = lese(sys.argv[1]), lese(sys.argv[2]), sys.argv[3]
    fig, axs = plt.subplots(2, 2, figsize=(12, 8), dpi=110)
    fig.patch.set_facecolor("white")
    plan = [("frucht", "Beeren mit Wasser (geschlossen, ab Tag 12 offen)", ["zucker", "ethanol", "essigsaeure"]),
            ("korn", "Korn als Maische (6 l Wasser)", ["staerke", "zucker", "ethanol", "milchsaeure"]),
            ("blatt", "Kohlblätter mit Salz", ["zucker", "ethanol", "milchsaeure"])]
    for ax, (k, titel, comps) in zip([axs[0][0], axs[0][1], axs[1][0]], plan):
        rows = [r for r in g if r["ansatz"] == k]
        t = [int(r["tag"]) for r in rows]
        top = 0
        ends = []
        for c in comps:
            y = [float(r[c + "_g"]) for r in rows]
            top = max(top, max(y))
            ax.plot(t, y, color=COL[c], linewidth=2, label=NAME[c])
            ends.append((NAME[c], y[-1], t[-1]))
        end_labels(ax, ends, top)
        prod = rows[-1]["produkt"]
        achse(ax, f"{titel} – nach 30 Tagen: {prod}", "Masse im Ansatz [g]")
        ax.set_xlim(0, 37)
        ax.set_ylim(0, top * 1.1 if top > 0 else 1)
        ax.set_xlabel("Spieltag (20 °C)", color=TXT2, fontsize=9)
        ax.legend(frameon=False, fontsize=8, loc="upper center", ncol=len(comps), bbox_to_anchor=(0.5, 1.0))
        if k == "frucht":
            ax.axvline(12, color="#999999", linewidth=1, linestyle=(0, (3, 3)))
            ax.text(12.4, top * 0.8, "Gefäß geöffnet", fontsize=8, color=TXT2)
    ax = axs[1][1]
    t = [int(r["tag"]) for r in b]
    serien = [("honig_kg", "Honig", "#257de0"), ("bienen_kg", "Bienen", "#f47230"), ("wachs_kg", "Waben (Wachs)", "#00b894")]
    ends = []
    top = 0
    for key, name, col in serien:
        y = [float(r[key]) for r in b]
        top = max(top, max(y))
        ax.plot(t, y, color=col, linewidth=2, label=name)
        ends.append((name, y[-1], t[-1]))
    ax.set_ylim(0, top * 1.15)
    end_labels(ax, ends, top)
    for i, s in enumerate(["Frühling", "Sommer", "Herbst", "Winter"]):
        ax.text(i * 8 + 4, ax.get_ylim()[1] * 0.98, s, ha="center", va="top", fontsize=8, color=TXT2)
        if i:
            ax.axvline(i * 8, color="#cccccc", linewidth=0.8)
    err = max(abs(float(r["bilanz_kg"])) for r in b)
    achse(ax, f"Wildes Bienenvolk über ein Spieljahr (Bilanzfehler {err:.0e} kg)", "Masse [kg]")
    ax.set_xlabel("Spieltag", color=TXT2, fontsize=9)
    ax.set_xlim(0, 39)
    ax.legend(frameon=False, fontsize=8, loc="center left", bbox_to_anchor=(0.0, 0.62))
    fig.suptitle("Alpha 1.11 – Nachtrag D21: Gären und Mikroben, Wildbienen", x=0.01, ha="left", fontsize=13, color=TXT)
    fig.text(0.01, 0.005, "Aus tools/gaer_verlauf.gd: Populationen von Hefe, Milchsäure-, Essigbakterien und fremden Mikroben nach Kardinaltemperaturen und Stöchiometrie; "
             "Nektar des Volkes als Zufuhr gebucht. Werte sind Annahmen (unverified).", fontsize=7.5, color=TXT2)
    fig.tight_layout(rect=(0, 0.02, 1, 0.96))
    fig.savefig(ziel, facecolor="white")
    print("Bild:", ziel)


if __name__ == "__main__":
    main()
