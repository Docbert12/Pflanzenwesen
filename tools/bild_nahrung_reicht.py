#!/usr/bin/env python3
"""Alpha 1.5.1 – Bilder aus den Abnahmeläufen (CSV von tools/oekologie_jahr.gd mit Wesen-Spalten).
python3 tools/bild_nahrung_reicht.py <modus> <lichtung.csv> <landschaft.csv> <ziel.png> [Name der Landschaftskarte]
Modus: abnahme (AP4: Wesen, Nahrung, Hunger), fischen (AP2: Bestand und Fang), vorrat (AP3: Vorrat und Verderb)."""
import csv, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

mode, src_a, src_b, dst = sys.argv[1:5]
name_b = sys.argv[5] if len(sys.argv) > 5 else "Seenland"
S1, S2, S3, TXT, TXT2, GRID = "#257de0", "#f47230", "#00b894", "#191919", "#666666", "#e6e6e6"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "axes.edgecolor": "#bbbbbb", "axes.labelcolor": TXT2,
                     "xtick.color": TXT2, "ytick.color": TXT2})
seasons = [(0, 8, "Frühling"), (8, 16, "Sommer"), (16, 24, "Herbst"), (24, 32, "Winter")]


def load(p):
    rows = list(csv.DictReader(open(p, encoding="utf-8"), delimiter=";"))
    def f(k):
        out = []
        for r in rows:
            try:
                out.append(float(r.get(k, "") or 0.0))
            except ValueError:
                out.append(0.0)
        return out
    return f


A, B = load(src_a), load(src_b)
maps = [("Lichtung im Jahreslauf", A, S1), (name_b, B, S2)]


def frame(ax, title, unit, top=False):
    for i, (a, b, n) in enumerate(seasons):
        if i % 2 == 1:
            ax.axvspan(a, b, color="#f4f4f4", zorder=0)
        if top:
            ax.text((a + b) / 2, 1.02, n, transform=ax.get_xaxis_transform(), ha="center", va="bottom", color=TXT2, fontsize=10.5)
    ax.set_title(title, loc="left", fontsize=12.5, color=TXT, pad=22 if top else 6)
    ax.set_ylabel(unit)
    ax.grid(axis="y", color=GRID, lw=0.8)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.set_xlim(0, 32)


def plot(ax, series, loc="upper left"):
    for label, t, ys, col, ls in series:
        ax.plot(t, ys, color=col, lw=2, ls=ls, label=label)
    ax.legend(loc=loc, frameon=False, ncol=len(series), fontsize=10)
    ax.set_ylim(bottom=0)


if mode == "abnahme":
    fig, axs = plt.subplots(3, 1, figsize=(13, 9.5), sharex=True, gridspec_kw={"hspace": 0.3})
    frame(axs[0], "Lebende Wesen (Start 50)", "Wesen", top=True)
    plot(axs[0], [(n, f("tag"), f("wesen_lebend"), c, "-") for n, f, c in maps], loc="lower left")
    axs[0].set_ylim(0, 55)
    frame(axs[1], "Nahrung in der Welt (an den Pflanzen, frei liegend, Fang) – Energie", "kJ")
    plot(axs[1], [(n, f("tag"), f("nahrung_kj"), c, "-") for n, f, c in maps])
    frame(axs[2], "Mittlerer Hunger der lebenden Wesen (0 satt, 1 verhungert)", "Hunger")
    plot(axs[2], [(n, f("tag"), f("hunger"), c, "-") for n, f, c in maps])
    axs[2].set_ylim(0, 1)
    title = "Alpha 1.5.1 – Abnahme: 50 Wesen ein Spieljahr auf zwei Karten"
elif mode == "fischen":
    fig, axs = plt.subplots(2, 1, figsize=(13, 7), sharex=True, gridspec_kw={"hspace": 0.3})
    frame(axs[0], "Fischbestand aller Gewässer (gebucht: Zuwachs, Tod, Fang)", "kg", top=True)
    plot(axs[0], [(n, f("tag"), f("fische_kg"), c, "-") for n, f, c in maps])
    frame(axs[1], "Gefangener Fisch, aufsummiert (Nahrungsbilanz „gefangen“)", "kg")
    plot(axs[1], [(n, f("tag"), f("gefangen_kg"), c, "-") for n, f, c in maps])
    title = "Alpha 1.5.1 – AP2 Fischen: Bestand und Fang in den Abnahmeläufen"
else:
    fig, axs = plt.subplots(2, 1, figsize=(13, 7), sharex=True, gridspec_kw={"hspace": 0.3})
    frame(axs[0], "Nahrung in den Vorratsplätzen (Energie)", "kJ", top=True)
    plot(axs[0], [(n, f("tag"), f("vorrat_kj"), c, "-") for n, f, c in maps])
    frame(axs[1], "Verdorbener Vorrat, aufsummiert (Nahrungsbilanz „verdorben“)", "kg frisch")
    plot(axs[1], [(n, f("tag"), f("verdorben_kg"), c, "-") for n, f, c in maps])
    title = "Alpha 1.5.1 – AP3 Sammeln und Lagern: Vorrat in den Abnahmeläufen"
axs[-1].set_xlabel("Spieltag (ein Spieljahr = 32 Tage)")
fig.suptitle(title, x=0.06, ha="left", fontsize=15, color=TXT, y=0.985)
fig.savefig(dst, dpi=110, bbox_inches="tight")
print("Bild:", dst)
