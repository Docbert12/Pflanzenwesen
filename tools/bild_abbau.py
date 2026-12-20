#!/usr/bin/env python3
"""Bild zu Alpha 1.4 AP3: Grabstelle (tools/capture_terrain.gd) und gemessene Abbauzeiten (tools/observe_digging.gd).
Aufruf: python3 tools/bild_abbau.py <foto.png> <abbauzeiten.txt> <ziel.png>"""
import sys
from PIL import Image, ImageDraw, ImageFont

foto, zeiten, ziel = sys.argv[1:4]
W, PAD = 1600, 28
INK, MUTED, BG, LINE = (32, 36, 44), (96, 104, 116), (250, 250, 247), (214, 214, 208)


def font(size, bold=False):
    try:
        return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else ""), size)
    except OSError:
        return ImageFont.load_default()


def dauer(s):
    if s == "-":
        return "zu hart"
    s = int(s)
    return "%d s" % s if s < 90 else "%.0f min" % (s / 60.0)


rows = []
for line in open(zeiten, encoding="utf-8").read().splitlines():
    p = line.split(";")
    if len(p) == 8 and p[0] != "material":
        rows.append(p)
COL = {"sand": "#D6BC82", "soil": "#6D4C33", "gravel": "#9C9A90", "clay": "#A77B5B", "limestone": "#D8D2BE", "stone": "#8A8A85",
       "ore_rock": "#6E8070", "blackstone": "#2F2F36", "deepstone": "#4B5263"}

photo = Image.open(foto).convert("RGB").crop((330, 80, 1180, 665))
pw = 900
photo = photo.resize((pw, int(photo.height * pw / photo.width)), Image.LANCZOS)
f_title, f_h, f_t, f_s = font(34, True), font(22, True), font(18), font(16)
H = PAD + 50 + 34 + photo.height + 34 + 5 * 24 + PAD
out = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(out)
y = PAD
d.text((PAD, y), "Pflanzenwesen Alpha 1.4 – Wesen graben", font=f_title, fill=INK)
y += 50
d.text((PAD, y), "Grube im Hügelland: oben Erde, darunter Kalkstein. Der Abraum liegt als Haufen daneben – braun Erde, weiß Kalkstein.", font=f_t, fill=MUTED)
y += 34
out.paste(photo, (PAD, y))
tx = PAD + pw + 34
ty = y
d.text((tx, ty), "So lange dauert eine Zelle (0,5 m)", font=f_h, fill=INK)
ty += 40
cols = [tx, tx + 190, tx + 285, tx + 385, tx + 485]
for cx, head in zip(cols, ["Material", "Masse", "Hand", "Holzstab", "Stein"]):
    d.text((cx, ty), head, font=f_s, fill=MUTED)
ty += 26
d.line((tx, ty, W - PAD, ty), fill=LINE, width=1)
ty += 8
for p in rows:
    d.rectangle((tx, ty + 3, tx + 20, ty + 21), fill=COL.get(p[0], "#888888"), outline=(120, 120, 120))
    d.text((tx + 30, ty), p[1].replace(" und Kreide", ""), font=f_t, fill=INK)
    d.text((cols[1], ty), "%.0f kg" % float(p[2]), font=f_t, fill=INK)
    for cx, v in zip(cols[2:], p[5:8]):
        d.text((cx, ty), dauer(v), font=f_t, fill=MUTED if v == "-" else INK)
    ty += 32
ty += 6
d.line((tx, ty, W - PAD, ty), fill=LINE, width=1)
ty += 12
for line in ("Ein Wesen wiegt rund 12 kg und trägt", "mit beiden Händen 3,5 kg.", "", "Fels geht nur mit einem Stein in der Hand.", "Schwarzstein und Tiefstein dauern am längsten."):
    d.text((tx, ty), line, font=f_s, fill=MUTED)
    ty += 22
y += photo.height + 22
for line in ("Was abgebaut wird, liegt danach mit derselben Masse als Haufen da: eine Zelle Erde = 175 kg, aufgelockert 0,16 m³ statt 0,125 m³.",
             "Arbeiten zwei Wesen an derselben Zelle, zählt beider Arbeit zusammen – die Zelle fällt einmal, das Material entsteht einmal.",
             "Feuerstein, Fossilien, Erz und Ocker fallen beim Abbau als eigene Stücke an, jede Zelle höchstens einmal.",
             "Abgebrochene Arbeit bleibt zwei Minuten stehen und verfällt dann langsam. Alles steht im Spielstand.",
             "Zeiten gemessen im Spielcode am Standardwesen. Bild in Software-Darstellung; Aussehen auf einer echten Grafikkarte nicht verifiziert."):
    d.text((PAD, y), line, font=f_s, fill=MUTED)
    y += 24
out.save(ziel)
print(ziel, out.size)
