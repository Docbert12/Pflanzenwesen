#!/usr/bin/env python3
"""Bild zu Alpha 1.4 AP5: Seitenansichten der Stabilitätsversuche vorher und nachher (tools/stabilitaet_schnitt.gd).
Aufruf: python3 tools/bild_stabilitaet.py <Ordner mit stabil_*.png und stabil.txt> <ziel.png>"""
import sys
from PIL import Image, ImageDraw, ImageFont

src, ziel = sys.argv[1:3]
W, PAD = 1600, 28
INK, MUTED, BG, LINE = (32, 36, 44), (96, 104, 116), (250, 250, 247), (214, 214, 208)


def font(size, bold=False):
    try:
        return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else ""), size)
    except OSError:
        return ImageFont.load_default()


head = open(src + "/stabil.txt", encoding="utf-8").read().splitlines()
stats = dict(p.split("=") for p in head[0].split())
colors = [l.split(";")[1:] for l in head[1:] if l.startswith("farbe;")]
rows = [("tuerme", "Türme", "Sand (4 Blöcke) und Kies (3) rutschen auseinander, bis keine Stufe höher als ein Block ist – je ein Block liegt danach hinter der Bildebene. Erde, Ton und Stein bleiben stehen."),
        ("erde", "Decke aus Erde über einem Gang", "1 und 2 Blöcke breit: hält. 3 Blöcke: der mittlere fällt. 5 Blöcke: die drei mittleren fallen."),
        ("material", "Decke aus Ton, Stein, Sand", "Ton trägt 3 Blöcke und verliert bei 5 nur die Mitte. Stein trägt wie bisher. Sand trägt gar nicht."),
        ("stuetze", "Holzstütze", "Links mit Stütze unter der Mitte: die Decke hält. Rechts derselbe Gang ohne Stütze: die Mitte fällt.")]
f_title, f_h, f_t, f_s = font(34, True), font(21, True), font(17), font(16)
imgs = {}
for key, _, _ in rows:
    for when in ("vorher", "nachher"):
        imgs[(key, when)] = Image.open("%s/stabil_%s_%s.png" % (src, key, when)).convert("RGB")
iw, ih = imgs[("tuerme", "vorher")].size
col_w = (W - 2 * PAD - 40) // 2
scale = col_w / iw
ih2 = int(ih * scale)
H = PAD + 50 + 34 + 30 + len(rows) * (30 + 24 + ih2 + 22) + 30 + 3 * 24 + PAD
out = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(out)
y = PAD
d.text((PAD, y), "Pflanzenwesen Alpha 1.4 – was hält und was fällt", font=f_title, fill=INK)
y += 50
d.text((PAD, y), "Seitenansicht von Versuchen im Spielcode, jeder Block 0,5 m. Links der Aufbau, rechts dasselbe nach %s Sekunden." % stats["sekunden"].replace(".0", ""), font=f_t, fill=MUTED)
y += 34
d.text((PAD, y), "vorher", font=f_h, fill=MUTED)
d.text((PAD + col_w + 40, y), "nachher", font=f_h, fill=MUTED)
y += 30
for key, title, text in rows:
    d.text((PAD, y), title, font=f_h, fill=INK)
    y += 30
    d.text((PAD, y), text, font=f_s, fill=MUTED)
    y += 24
    for i, when in enumerate(("vorher", "nachher")):
        im = imgs[(key, when)].resize((col_w, ih2), Image.NEAREST)
        x = PAD + i * (col_w + 40)
        out.paste(im, (x, y))
        d.rectangle((x, y, x + col_w - 1, y + ih2 - 1), outline=(170, 170, 170))
    y += ih2 + 22
x = PAD
for name, col in colors:
    d.rectangle((x, y + 2, x + 20, y + 20), fill=col, outline=(120, 120, 120))
    d.text((x + 28, y), name, font=f_s, fill=INK)
    x += 28 + int(d.textlength(name, font=f_s)) + 24
d.rectangle((x + 7, y + 1, x + 13, y + 21), fill="#8A5A2B")
d.text((x + 28, y), "Holzstütze", font=f_s, fill=INK)
y += 30
for line in ("Geprüft wird nur dort, wo sich das Gelände geändert hat – gewachsener Boden steht. Je Takt bewegen sich höchstens vier Blöcke.",
             "Ein Block, der rutscht oder fällt, bleibt ein Block: es geht keine Masse verloren. Wer unter einer fallenden Decke steht, wird verletzt.",
             "In diesem Versuch: %s Blöcke gerutscht, %s eingestürzt, danach alles in Ruhe." % (stats["gerutscht"], stats["eingestuerzt"])):
    d.text((PAD, y), line, font=f_s, fill=MUTED)
    y += 24
out.save(ziel)
print(ziel, out.size)
