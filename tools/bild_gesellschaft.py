#!/usr/bin/env python3
"""Bild zu Alpha 1.14: Fürsorge (Wundheilung), einfache Eingriffe (Risiko und Erfahrung), Gefangenschaft (Gehege, Tor, Flucht).
Aufruf: python3 tools/bild_gesellschaft.py <ordner mit heilung.csv, eingriff.csv, gehege.csv> <ziel.png>
(CSV aus tools/gesellschaft_verlauf.gd; Risiko-Erwartung aus data/config/society.json)."""
import csv, json, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle

TXT, TXT2, GRID = "#191919", "#666666", "#e6e6e6"
FARBEN = ["#257de0", "#00b894", "#f47230", "#8e44ad"]


def lese(p):
    with open(p, encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter=";"))


def achse(ax, titel, ylab, xlab):
    ax.set_title(titel, loc="left", fontsize=11, color=TXT, pad=8)
    ax.set_ylabel(ylab, color=TXT2, fontsize=9)
    ax.set_xlabel(xlab, color=TXT2, fontsize=9)
    ax.grid(axis="y", color=GRID, linewidth=0.8)
    for s in ["top", "right"]:
        ax.spines[s].set_visible(False)
    for s in ["left", "bottom"]:
        ax.spines[s].set_color("#bbbbbb")
    ax.tick_params(colors=TXT2, labelsize=8)


def main():
    d, ziel = sys.argv[1], sys.argv[2]
    h, e, g = lese(d + "/heilung.csv"), lese(d + "/eingriff.csv"), lese(d + "/gehege.csv")
    cfg = json.load(open("data/config/society.json", encoding="utf-8"))["care"]
    fig, axs = plt.subplots(1, 3, figsize=(16, 5.2), dpi=110)
    # 1: Wundheilung
    ax = axs[0]
    namen = [k for k in h[0].keys() if k != "tag"]
    tage = [float(r["tag"]) for r in h]
    for i, n in enumerate(namen):
        ys = [float(r[n]) for r in h]
        ax.plot(tage, ys, color=FARBEN[i], linewidth=2, label=n)
    ax.legend(frameon=False, fontsize=8, loc="upper right")
    ax.set_ylim(0, 0.32)
    achse(ax, "Wundheilung im Gesundheitsmodell (Schaden 0,3 am Rumpf)", "Schaden am Rumpf", "Spieltage")
    # 2: Trepanation – Komplikationen kumuliert gegen Erwartung
    ax = axs[1]
    nr = [int(r["nr"]) for r in e]
    kum, ek = [], []
    s = es = 0.0
    for r in e:
        s += int(r["komplikation"])
        es += float(r["risiko"])
        kum.append(s)
        ek.append(es)
    ax.plot(nr, kum, color=FARBEN[2], linewidth=2, label="Komplikationen (Lauf)")
    ax.plot(nr, ek, color=TXT2, linewidth=1.2, linestyle=(0, (4, 3)), label="Erwartung aus dem Risiko")
    ax2 = ax.twinx()
    ax2.plot(nr, [float(r["risiko"]) for r in e], color=FARBEN[0], linewidth=1.5)
    ax2.set_ylim(0, 0.5)
    ax2.set_ylabel("Risiko je Eingriff", color=FARBEN[0], fontsize=9)
    ax2.tick_params(colors=FARBEN[0], labelsize=8)
    for sp in ["top"]:
        ax2.spines[sp].set_visible(False)
    achse(ax, "Trepanation: Erfahrung senkt das Risiko (%.2f → %.2f)" % (cfg["procedures"]["trepanation"]["risk"], cfg["procedures"]["trepanation"]["risk"] * cfg["skill_risk_factor"]),
          "Komplikationen (Summe)", "Eingriffe desselben Wesens")
    ax.legend(frameon=False, fontsize=8, loc="upper left")
    # 3: Gehege
    ax = axs[2]
    farbe = {"frei": "#f4f1e8", "wand": "#8a8a8a", "tor": "#c0782c"}
    for r in g:
        if r["art"] == "zelle":
            x, z = int(r["x"]), int(r["z"])
            ax.add_patch(Rectangle((x - 0.5, z - 0.5), 1, 1, facecolor=farbe[r["wert"]], edgecolor="white", linewidth=0.5))
    zu = [r for r in g if r["art"] == "weg_zu"]
    of = [r for r in g if r["art"] == "weg_offen"]
    ax.plot([float(r["x"]) for r in zu], [float(r["z"]) for r in zu], "o", color=FARBEN[3], markersize=7, label="Tor zu: bleibt drinnen (eingeschlossen)")
    ax.plot([float(r["x"]) for r in of], [float(r["z"]) for r in of], "-o", color=FARBEN[1], markersize=3, linewidth=2, label="Tor offen: geht hinaus (frei)")
    ax.text(3, -1.2, "Tor\n(Stange)", ha="center", va="top", fontsize=8, color=TXT)
    ax.add_patch(Rectangle((0, 0), 0, 0, facecolor=farbe["wand"], label="höher als ein Schritt (Steinwand 3 Zellen, Hang)"))
    ax.text(0, 0.7, "Gefangener", ha="center", fontsize=8, color=TXT)
    ax.set_aspect("equal")
    ax.set_xlim(-5.6, 8.6)
    ax.set_ylim(-5.6, 5.6)
    ax.set_xticks([])
    ax.set_yticks([])
    for sp in ax.spines.values():
        sp.set_visible(False)
    ax.set_title("Gefangenschaft nur hinter echten Hindernissen", loc="left", fontsize=11, color=TXT, pad=8)
    ax.legend(frameon=False, fontsize=8, loc="lower left", bbox_to_anchor=(0.0, -0.27))
    fig.suptitle("Alpha 1.14 – Fürsorge, einfache Eingriffe, Gefangenschaft (Messung mit den Spielsystemen)", x=0.01, ha="left", fontsize=13, color=TXT)
    fig.tight_layout(rect=(0, 0.04, 1, 0.94))
    fig.savefig(ziel)


if __name__ == "__main__":
    main()
