#!/usr/bin/env python3
"""Bild zu Alpha 1.4 AP9: Göttermenü mit Blockeingriffen (tools/capture_god_blocks.gd).
Aufruf: python3 tools/bild_goetter.py <screenshot_goetter_bloecke.png> <ziel.png>"""
import sys
from PIL import Image, ImageDraw, ImageFont

src, ziel = sys.argv[1:3]
W, PAD = 1600, 28


def font(size, bold=False):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else ""), size)


im = Image.open(src).convert("RGB")
im2 = im.resize((W - 2 * PAD, int(im.size[1] * (W - 2 * PAD) / im.size[0])))
out = Image.new("RGB", (W, PAD + 50 + 30 + im2.size[1] + 20 + 3 * 24 + PAD), (250, 250, 247))
d = ImageDraw.Draw(out)
y = PAD
d.text((PAD, y), "Pflanzenwesen Alpha 1.4 – Blöcke im Spiel nur als göttlicher Eingriff", font=font(34, True), fill=(32, 36, 44))
y += 50
d.text((PAD, y), "Bildschirmfoto der Lebenssimulation („Lichtung“, Software-Rendering). Göttermenü mit „Block setzen“; vor dem Wesen eine Grube und Sand, der sofort nachrutscht.", font=font(17), fill=(96, 104, 116))
y += 30
out.paste(im2, (PAD, y))
d.rectangle((PAD, y, PAD + im2.size[0] - 1, y + im2.size[1] - 1), outline=(170, 170, 170))
y += im2.size[1] + 20
for t in ("Göttermenü: „Block entfernen“ nimmt die oberste Zelle der Spalte an der gewählten Stelle weg, „Block setzen“ setzt eine Zelle obenauf (Erde, Sand, Kies, Lehm, Stein).",
          "Jeder Blockeingriff steht in der Liste der Eingriffe; Wesen in Sichtweite sehen den Boden verschwinden oder erscheinen. Nicht möglich: unter einem Wesen, am Lebensbaum, Grundgestein.",
          "Die freie Blockbearbeitung der Weltvorschau heißt jetzt „ENTWICKLERMODUS“ – sie dient zum Prüfen der Voxelwelt und ist kein Teil des Spiels."):
    d.text((PAD, y), t, font=font(16), fill=(96, 104, 116))
    y += 24
out.save(ziel)
print(ziel, out.size)
