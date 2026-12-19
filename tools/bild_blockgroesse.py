# Maßstabsbild: ein Pflanzenwesen (0,85 m) neben Blöcken verschiedener Kantenlänge.
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Ellipse

OUT = sys.argv[1]
H = 0.85                                   # Standhöhe des Wesens in Metern (creature_defaults.json, Excel KR002: 85 cm)
INK, MUTED, GRID = "#191919", "#666666", "#d9d9d9"
BODY, BLOCK_FILL, BLOCK_EDGE, MARK = "#00b894", "#e8f1fc", "#257de0", "#f47230"
CASES = [
    (0.5,   "Heute",                  "Block 0,50 m",  "Wesen = 1,7 Blöcke hoch",  "so läuft das Spiel jetzt"),
    (0.425, "Genau 2 Blöcke",         "Block 0,425 m", "Wesen = 2,0 Blöcke hoch",  "1,6-mal so viele Blöcke"),
    (0.25,  "Kante halbiert",         "Block 0,25 m",  "Wesen = 3,4 Blöcke hoch",  "8-mal so viele Blöcke"),
    (0.125, "Kante geviertelt",       "Block 0,125 m", "Wesen = 6,8 Blöcke hoch",  "64-mal so viele Blöcke"),
]

fig, axes = plt.subplots(1, 4, figsize=(16, 7.0), dpi=100)
fig.patch.set_facecolor("white")
fig.suptitle("Wie groß ist ein Wesen im Vergleich zu einem Block?", x=0.035, y=0.975, ha="left", fontsize=22, color=INK, fontweight="bold")
fig.text(0.035, 0.89, "Alle vier Bilder im selben Maßstab. Das Wesen ist immer 0,85 m hoch – nur die Blöcke werden kleiner.", ha="left", fontsize=13.5, color=MUTED)

def creature(ax, x0):
    w = 0.27 * H
    parts = [
        (x0 - 0.115 * H, 0.0, 0.085 * H, 0.405 * H),            # Bein links
        (x0 + 0.03 * H, 0.0, 0.085 * H, 0.405 * H),             # Bein rechts
        (x0 - w / 2, 0.405 * H, w, 0.30 * H),                   # Rumpf
        (x0 - w / 2 - 0.075 * H, 0.36 * H, 0.065 * H, 0.33 * H),  # Arm links
        (x0 + w / 2 + 0.01 * H, 0.36 * H, 0.065 * H, 0.33 * H),   # Arm rechts
        (x0 - 0.13 * H, 0.725 * H, 0.26 * H, 0.26 * H),         # Kopf
    ]
    for (x, y, ww, hh) in parts:
        ax.add_patch(Rectangle((x, y), ww, hh, facecolor=BODY, edgecolor="white", linewidth=1.5, zorder=3))
    ax.add_patch(Ellipse((x0 + 0.05 * H, 1.06 * H), 0.16 * H, 0.09 * H, angle=35, facecolor=BODY, edgecolor="white", linewidth=1.2, zorder=3))
    for ex in (-0.055, 0.055):
        ax.add_patch(Rectangle((x0 + ex * H - 0.015 * H, 0.845 * H), 0.03 * H, 0.04 * H, facecolor=INK, edgecolor="none", zorder=4))

for ax, (cell, title, l1, l2, l3) in zip(axes, CASES):
    ax.set_xlim(-0.62, 1.02)
    ax.set_ylim(-0.62, 1.2)
    ax.set_aspect("equal")
    ax.axis("off")
    n_up = int(1.0 / cell + 1e-9)
    n_side = max(1, int(0.5 / cell + 1e-9))
    for i in range(n_up):                                    # Blockstapel bis 1 m Höhe
        for j in range(n_side):
            ax.add_patch(Rectangle((0.36 + j * cell, i * cell), cell, cell, facecolor=BLOCK_FILL, edgecolor=BLOCK_EDGE, linewidth=1.6, zorder=2))
    clip = Rectangle((-0.62, -0.26), 1.64, 0.26, transform=ax.transData)
    rows = int(0.26 / cell) + 1
    x = -0.62
    while x < 1.02:                                           # Boden aus Blöcken (bis 0,26 m Tiefe gezeigt)
        for r in range(1, rows + 1):
            b = Rectangle((x, -r * cell), cell, cell, facecolor="#f3f3f3", edgecolor="#c8c8c8", linewidth=1.0, zorder=1)
            ax.add_patch(b)
            b.set_clip_path(clip)
        x += cell
    creature(ax, -0.12)
    ax.plot([-0.5, 0.3], [H, H], color=MARK, linewidth=1.6, linestyle=(0, (4, 3)), zorder=5)   # Scheitelhöhe
    ax.text(-0.5, H + 0.025, "0,85 m", color=INK, fontsize=11, ha="left", va="bottom")
    ax.text(0.2, 1.17, title, fontsize=17, color=INK, fontweight="bold", ha="center", va="bottom")
    ax.text(0.2, -0.32, l1, fontsize=13, color=MUTED, ha="center", va="top")
    ax.text(0.2, -0.415, l2, fontsize=15, color=INK, fontweight="bold", ha="center", va="top")
    ax.text(0.2, -0.53, l3, fontsize=12.5, color=MUTED, ha="center", va="top")

fig.text(0.035, 0.052, "Gemessen in Alpha 1.2 (Standardkarte 144 m, ohne Grafikkarte) bei 0,25 m statt 0,50 m: neues Spiel 28,5 s statt 5,9 s · Darstellungs-Teile 2.940 statt 336 · Rechentakt 8,5 statt 5,9 ms.",
         ha="left", fontsize=11.5, color=MUTED)
fig.text(0.035, 0.022, "Für 0,125 m gibt es keine Messung; rechnerisch 64-mal so viele Blöcke wie heute.", ha="left", fontsize=11.5, color=MUTED)
fig.subplots_adjust(left=0.02, right=0.98, top=0.86, bottom=0.1, wspace=0.04)
fig.savefig(OUT, facecolor="white")
