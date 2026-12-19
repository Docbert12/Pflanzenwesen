import json, math, sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.patheffects as pe

src, outdir = sys.argv[1], sys.argv[2]
d = json.load(open(src, encoding="utf-8"))
days = d["days"]
x = [r["day"] for r in days]
INK, INK2, GRID = "#191919", "#666666", "#e6e6e6"
S1, S2, S3 = "#257de0", "#f47230", "#00b894"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "axes.edgecolor": GRID, "axes.labelcolor": INK2,
                     "xtick.color": INK2, "ytick.color": INK2, "text.color": INK})

def style(ax, title):
    ax.set_title(title, loc="left", fontsize=12.5, fontweight="bold", color=INK, pad=10)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.grid(axis="y", color=GRID, linewidth=0.8)
    ax.set_axisbelow(True)
    ax.tick_params(length=0)

def seasons(ax, y):
    for i, name in enumerate(["Frühling", "Sommer", "Herbst", "Winter"]):
        if i:
            ax.axvline(i * 8 + 0.5, color=GRID, linewidth=0.8)
        ax.text(i * 8 + 4.5, y, name, ha="center", va="top", color=INK2, fontsize=10, transform=ax.get_xaxis_transform())

fig, axes = plt.subplots(3, 1, figsize=(10, 11.5), dpi=140)
fig.patch.set_facecolor("white")

ax = axes[0]
dl = [r["daylight_h"] for r in days]
ax.plot(x, dl, color=S1, linewidth=2)
style(ax, "Tageslicht je Spieltag (Stunden von 24), 50° Breite")
ax.set_xlim(0.5, 32.5); ax.set_ylim(6, 18); ax.set_yticks([6, 8, 10, 12, 14, 16, 18])
i_max, i_min = dl.index(max(dl)), dl.index(min(dl))
ax.annotate(("%.1f h" % dl[i_max]).replace(".", ","), (x[i_max], dl[i_max]), textcoords="offset points", xytext=(0, 8), ha="center", color=INK)
ax.annotate(("%.1f h" % dl[i_min]).replace(".", ","), (x[i_min], dl[i_min]), textcoords="offset points", xytext=(0, -16), ha="center", color=INK)
seasons(ax, 0.99)
ax.set_xticks([1, 8, 16, 24, 32])

ax = axes[1]
tm = [r["t_mean"] for r in days]
ax.fill_between(x, [r["t_min"] for r in days], [r["t_max"] for r in days], color=S1, alpha=0.18, linewidth=0)
ax.plot(x, tm, color=S1, linewidth=2)
ax.axhline(0, color=INK2, linewidth=0.8)
style(ax, "Lufttemperatur je Spieltag (°C): Tagesmittel, Fläche = kälteste bis wärmste Stunde")
ax.set_xlim(0.5, 32.5); ax.set_ylim(-8, 28)
seasons(ax, 0.99)
ax.text(32.3, 0.4, "Frost", ha="right", va="bottom", color=INK2, fontsize=10)
ax.set_xticks([1, 8, 16, 24, 32])

ax = axes[2]
runs = [("Alte Karte ohne Jahreszeiten (Stand Alpha 1.2)", [50, 50, 50, 23, 0, 0, 0, 0, 0], S1),
        ("Winter (Achsneigung 23,44°)", [50, 50, 50, 50, 50, 41, 16, 4, 1], S2),
        ("Milder Winter (Achsneigung 12°)", [50, 50, 50, 50, 49, 21, 2, 0, 0], S3)]
for name, vals, col in runs:
    ax.plot(range(0, 9), vals, color=col, linewidth=2, marker="o", markersize=5, label=name)
style(ax, "Beobachtungsläufe: lebende Wesen nach Spieltagen (Start 50, Karte Lichtung)")
ax.set_xlim(-0.2, 8.4); ax.set_ylim(-2, 56); ax.set_xticks(range(0, 9)); ax.set_xlabel("Spieltage seit Spielbeginn")
ax.legend(frameon=False, loc="lower left", fontsize=10)
ax.text(3.1, 23, "ohne Jahreszeiten:\nnach 4 Tagen alle tot", color=INK, fontsize=10, va="center")
ax.text(6.15, 18, "Winter", color=INK, fontsize=10)
ax.text(5.1, 8, "milder Winter", color=INK, fontsize=10, ha="right")
fig.suptitle("Pflanzenwesen Alpha 1.3 (in Arbeit) – Jahreslauf und Beobachtungsläufe", x=0.06, ha="left", fontsize=14, fontweight="bold")
fig.tight_layout(rect=(0, 0, 1, 0.97), h_pad=2.2)
fig.savefig(outdir + "/alpha13_jahreslauf_und_beobachtung.png", facecolor="white")

# Sternkarte (dunkle Fläche)
BG, T1, T2, LN = "#191919", "#efefef", "#9c9c9c", "#338ced"
fig, ax = plt.subplots(figsize=(13, 6.8), dpi=140)
fig.patch.set_facecolor(BG); ax.set_facecolor(BG)
st = d["stars"]
deg = lambda r: r * 180.0 / math.pi
for c in d["constellations"]:
    for a, b in c["lines"]:
        a, b = int(a), int(b)
        xa, xb = deg(st[a]["ra"]), deg(st[b]["ra"])
        if abs(xa - xb) < 180:
            ax.plot([xa, xb], [deg(st[a]["dec"]), deg(st[b]["dec"])], color=LN, linewidth=1.2, zorder=2)
ax.scatter([deg(s["ra"]) for s in st], [deg(s["dec"]) for s in st], s=[2 + 34 * s["mag"] ** 2 for s in st], color=T1, linewidths=0, zorder=3)
ra = [i for i in range(0, 361)]
ax.plot(ra, [d["axial_tilt_deg"] * math.sin(math.radians(v)) for v in ra], color=T2, linewidth=0.9, linestyle=(0, (4, 4)), zorder=1)
for c in d["constellations"]:
    cx, cy = deg(c["ra"]), deg(c["dec"])
    ax.text(cx, cy - 12.5 if cy < 60 else cy - 17, c["name"], color=T1, fontsize=9.5, ha="center", va="top", zorder=4,
            path_effects=[pe.withStroke(linewidth=3, foreground=BG)])
ps = st[int(d["pole_star"])]
ax.annotate("Wipfelstern (Polstern)", (deg(ps["ra"]), deg(ps["dec"])), textcoords="offset points", xytext=(10, 2), color=T2, fontsize=9)
for v, name in [(0, "Frühlingsanfang"), (90, "Sommeranfang"), (180, "Herbstanfang"), (270, "Winteranfang")]:
    ax.text(v + 2, -44, "Sonne am\n" + name, color=T2, fontsize=8.5, ha="left", va="top")
    ax.plot([v, v], [-40, d["axial_tilt_deg"] * math.sin(math.radians(v))], color=T2, linewidth=0.6, alpha=0.6)
ax.set_xlim(360, 0); ax.set_ylim(-60, 92)
ax.set_xticks([]); ax.set_yticks([-30, 0, 30, 60, 90]); ax.set_yticklabels(["−30°", "0°", "30°", "60°", "Pol"], color=T2)
for s in ax.spines.values():
    s.set_visible(False)
ax.tick_params(length=0)
ax.set_title("Sternenhimmel der Welt mit Startwert %d\n12 Sternbilder entlang der Sonnenbahn (gestrichelt), „Der Wipfel“ am Himmelspol" % d["seed"],
             loc="left", color=T1, fontsize=12.5, fontweight="bold", pad=12)
fig.tight_layout()
fig.savefig(outdir + "/alpha13_sternkarte.png", facecolor=BG)
print("ok")
