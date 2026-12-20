#!/usr/bin/env python3
"""Bild zu Alpha 1.4 AP10: Hinweis am Mauszeiger und Arbeitsfortschritt am Block (tools/capture_block_ui.gd).
Aufruf: python3 tools/bild_oberflaeche.py <screenshot_oberflaeche.png> <ziel.png>"""
import sys
from PIL import Image, ImageDraw, ImageFont

src, ziel = sys.argv[1:3]
W, PAD = 1600, 28


def font(size, bold=False):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else ""), size)


im = Image.open(src).convert("RGB")
full = im.resize((W - 2 * PAD, int(im.size[1] * (W - 2 * PAD) / im.size[0])))
out = Image.new("RGB", (W, PAD + 50 + 30 + full.size[1] + 20 + 3 * 24 + PAD), (250, 250, 247))
d = ImageDraw.Draw(out)
y = PAD
d.text((PAD, y), "Pflanzenwesen Alpha 1.4 – was ist das für ein Block?", font=font(34, True), fill=(32, 36, 44))
y += 50
d.text((PAD, y), "Bildschirmfoto der Lebenssimulation („Lichtung“, Software-Rendering). Der Mauszeiger steht auf der Zelle, an der das ausgewählte Wesen gräbt.", font=font(17), fill=(96, 104, 116))
y += 30
out.paste(full, (PAD, y))
d.rectangle((PAD, y, PAD + full.size[0] - 1, y + full.size[1] - 1), outline=(170, 170, 170))
y += full.size[1] + 20
for t in ("Hinweis am Mauszeiger: Block und Material, Härte und Masse je Block, ob er lose ist (rutscht) oder unzerstörbar, wie weit er abgegraben oder verdichtet ist und wer daran arbeitet.",
          "Das ist Spielerwissen – die Wesen kennen davon nur, was sie selbst erfahren. Funde in einem Block verrät die Anzeige nicht.",
          "Balken über den Blöcken: orange = wird abgegraben, grün = wird verdichtet; die Länge ist der Fortschritt."):
    d.text((PAD, y), t, font=font(16), fill=(96, 104, 116))
    y += 24
out.save(ziel)
print(ziel, out.size)
