#!/usr/bin/env python3
"""Bild zum Nachtrag D19 (Alpha 1.13): Glas und Auszüge.
Aufruf: python3 tools/bild_glas_d19.py <heizen.csv> <auszug.csv> <ziel.png> (CSV aus tools/glas_verlauf.gd; Liquidus-Kurve aus data/config/ceramics.json)."""
import csv, json, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

TXT, TXT2, GRID = "#191919", "#666666", "#e6e6e6"
B, O, A = "#257de0", "#f47230", "#00b894"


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
    h, a, ziel = lese(sys.argv[1]), lese(sys.argv[2]), sys.argv[3]
    cer = json.load(open("data/config/ceramics.json", encoding="utf-8"))
    g, k = cer["glass"], cer["kiln"]
    fig, axs = plt.subplots(1, 3, figsize=(15, 5), dpi=110)
    # 1: Liquidus nach Flussmittel (Kalk 10 %)
    ax = axs[0]
    fl = [i / 100 for i in range(0, 31)]
    liq = [max(g["liq_min_c"], g["liq_pure_c"] - g["liq_per_flux"] * f + g["liq_per_cao"] * 0.10) for f in fl]
    ax.plot([f * 100 for f in fl], liq, color=B, linewidth=2, label="Schmelzen ab (Liquidus)")
    grube = k["grube"]["t_max_k"] - 273.15
    ofen = k["ofen"]["t_max_k"] - 273.15
    ofen_bb = ofen + k["air_bonus_k"]["blasebalg"]
    for y, name in [(grube, f"Brenngrube höchstens {grube:.0f} °C"), (ofen, f"Töpferofen ohne Luftzufuhr {ofen:.0f} °C"), (ofen_bb, f"Töpferofen mit Blasebalg {ofen_bb:.0f} °C")]:
        ax.axhline(y, color="#999999", linewidth=1, linestyle=(0, (3, 3)))
        ax.text(0.5, y + 12, name, fontsize=8, color=TXT2)
    ax.set_ylim(700, 1800)
    achse(ax, "Flussmittel senkt den Schmelzpunkt (Kalk 10 %)", "Temperatur [°C]", "Pottasche im Glas (K₂O) [%]")
    ax.legend(frameon=False, fontsize=8, loc="upper right")
    # 2: Aufheizen eines Gemenges
    ax = axs[1]
    t = [float(r["t_c"]) for r in h]
    m = [float(r["masse_kg"]) * 1000 for r in h]
    co2 = [float(r["co2_g"]) for r in h]
    fu = [float(r["anteil_geschmolzen"]) * 100 for r in h]
    ax.plot(t, co2, color=O, linewidth=2, label="CO₂ entwichen [g]")
    ax.plot(t, fu, color=A, linewidth=2, label="geschmolzen [%]")
    liqc = float(h[0]["liquidus_c"])
    ax.axvline(liqc, color="#999999", linewidth=1, linestyle=(0, (3, 3)))
    ax.text(liqc - 8, 160, f"Liquidus {liqc:.0f} °C", fontsize=8, color=TXT2, ha="right")
    ax.text(340, 60, "Kalkstein zerfällt ab 800 °C,\nPottasche ab 891 °C (CO₂ entweicht)", fontsize=8, color=TXT2)
    ax.set_ylim(0, 175)
    achse(ax, f"Gemenge aufgeheizt: {m[0]:.0f} g → {m[-1]:.0f} g Glas", "CO₂ [g]  /  geschmolzen [%]", "Temperatur [°C] (je Stufe 6 Bio-Stunden)")
    ax.legend(frameon=False, fontsize=8, loc="upper left")
    # 3: Auszug
    ax = axs[2]
    hh = [int(r["stunde"]) for r in a]
    ax.plot(hh, [float(r["eingeweicht"]) * 100 for r in a], color=B, linewidth=2, label="eingeweicht")
    ax.plot(hh, [float(r["gekocht"]) * 100 for r in a], color=O, linewidth=2, label="am Feuer ausgekocht")
    ax.set_ylim(0, 105)
    achse(ax, "Auszug: gelöster Anteil", "gelöst [%]", "Bio-Stunden")
    ax.legend(frameon=False, fontsize=8, loc="center right")
    fig.suptitle("Alpha 1.13 – Nachtrag D19: Glas und Auszüge", x=0.01, ha="left", fontsize=13, color=TXT)
    fig.text(0.01, 0.01, "Aus tools/glas_verlauf.gd und data/config/ceramics.json. Liquidus und Kinetik sind Annahmen in der Größenordnung (unverified).", fontsize=7.5, color=TXT2)
    fig.tight_layout(rect=(0, 0.03, 1, 0.94))
    fig.savefig(ziel, facecolor="white")
    print("Bild:", ziel)


if __name__ == "__main__":
    main()
