#!/usr/bin/env python3
"""Bild zu Alpha 1.4 AP8: autonome Erdarbeiten (tools/erdarbeit_bild.gd).
Aufruf: python3 tools/bild_erdarbeit.py <Ordner mit erd_*.png und erd.txt> <ziel.png>"""
import sys
from PIL import Image, ImageDraw, ImageFont

src, ziel = sys.argv[1:3]
W, PAD = 1600, 28
INK, MUTED, BG = (32, 36, 44), (96, 104, 116), (250, 250, 247)


def font(size, bold=False):
    try:
        return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else ""), size)
    except OSError:
        return ImageFont.load_default()


st = dict(p.split("=", 1) for p in open(src + "/erd.txt", encoding="utf-8").read().split())
f_title, f_h, f_t, f_s = font(34, True), font(21, True), font(17), font(16)
rows = [("treppe", "Eingeschlossen in einer Grube: das Wesen gräbt sich selbst eine Treppe hinaus",
         "Grube 3 Blöcke tief, es steigt nur 1 Block. Es merkt selbst, dass es eingeschlossen ist, nimmt den Grabstock und gräbt %s Zellen aus dem Rand – nach %s s ist es oben." % (st["treppe_zellen"], st["treppe_s"])),
        ("wall", "Erdwall: Baumaterial aus einer flachen Grube",
         "Kennt keinen Stein, möchte aber bauen: gräbt drei Zellen Erde aus einer Grube von 1 Block (aus der kommt jeder wieder heraus) und stampft daraus eine Wand – %s s." % st["wall_s"])]
col_w = (W - 2 * PAD - 40) // 2
imgs = {}
for key, _, _ in rows:
    for when in ("vorher", "nachher"):
        imgs[(key, when)] = Image.open("%s/erd_%s_%s.png" % (src, key, when)).convert("RGB")
H = PAD + 50 + 30
for key, _, _ in rows:
    a = imgs[(key, "vorher")]
    H += 30 + 26 + int(a.size[1] * col_w / a.size[0]) + 24
H += 3 * 24 + PAD
out = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(out)
y = PAD
d.text((PAD, y), "Pflanzenwesen Alpha 1.4 – Wesen graben von sich aus", font=f_title, fill=INK)
y += 50
d.text((PAD, y), "Seitenansichten, jeder Block 0,5 m. Links vorher, rechts nachher. Die Wesen entscheiden und arbeiten selbst – mit gewöhnlichen Handlungen.", font=f_t, fill=MUTED)
y += 30
for key, title, text in rows:
    d.text((PAD, y), title, font=f_h, fill=INK)
    y += 30
    d.text((PAD, y), text, font=f_s, fill=MUTED)
    y += 26
    ih = 0
    for i, when in enumerate(("vorher", "nachher")):
        im = imgs[(key, when)]
        ih = int(im.size[1] * col_w / im.size[0])
        x = PAD + i * (col_w + 40)
        out.paste(im.resize((col_w, ih), Image.NEAREST), (x, y))
        d.rectangle((x, y, x + col_w - 1, y + ih - 1), outline=(170, 170, 170))
    y += ih + 24
for t in ("Graben aus eigenem Bedarf gibt es nur auf Karten mit Landschaft (Weite Landschaft, Waldtal, Seenland, Hügelland, Insel) – die Lichtung bleibt wie in Alpha 1.3.",
          "Eingeschlossen zu sein schlägt den Hunger: wer nicht herauskommt, erreicht keine Nahrung. Andere Erdarbeiten gibt es nur satt genug.",
          "Ein Sprachmodell kann Erdarbeiten nicht vorgeben – das Wesen plant sie selbst aus dem Gelände vor sich."):
    d.text((PAD, y), t, font=f_s, fill=MUTED)
    y += 24
out.save(ziel)
print(ziel, out.size)
