#!/usr/bin/env python3
"""Bild zu Alpha 1.4 AP7: Wege über die Versuchsfläche (tools/wege_karte.gd).
Aufruf: python3 tools/bild_wege.py <Ordner mit wege_*.png und wege.txt> <ziel.png>"""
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


st = dict(p.split("=", 1) for p in open(src + "/wege.txt", encoding="utf-8").read().split())
f_title, f_h, f_t, f_s = font(34, True), font(21, True), font(17), font(16)
a = Image.open(src + "/wege_offen.png").convert("RGB")
b = Image.open(src + "/wege_tunnel.png").convert("RGB")
col_w = (W - 2 * PAD - 40) // 2
ih = int(a.size[1] * col_w / a.size[0])
H = PAD + 50 + 30 + 34 + ih + 26 + 34 + 5 * 24 + PAD
out = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(out)
y = PAD
d.text((PAD, y), "Pflanzenwesen Alpha 1.4 – Wege nach dem Graben und Bauen", font=f_title, fill=INK)
y += 50
d.text((PAD, y), "Draufsicht auf eine Versuchsfläche aus Stein, je Kästchen eine Spalte von 0,5 m. Die Punkte sind die Wege, die die Wegsuche findet.", font=f_t, fill=MUTED)
y += 30
d.text((PAD, y), "Grube mit Treppe, Wand mit schmaler und breiter Lücke", font=f_h, fill=INK)
d.text((PAD + col_w + 40, y), "dieselbe Wand, die schmale Lücke hat jetzt eine Decke", font=f_h, fill=INK)
y += 34
for i, im in enumerate((a, b)):
    x = PAD + i * (col_w + 40)
    out.paste(im.resize((col_w, ih), Image.NEAREST), (x, y))
    d.rectangle((x, y, x + col_w - 1, y + ih - 1), outline=(170, 170, 170))
y += ih + 26
x = PAD
for name, col in (("Fläche", "#B9B4A8"), ("tiefer (Grube, dunkler = tiefer)", "#6F8EA0"), ("höher (Wand)", "#4F4B45"), ("Weg „mittel“", "#E8C547"), ("Weg „groß“ (2 Spalten breit)", "#C0392B"), ("Weg aus der Grube", "#3FA34D")):
    d.rectangle((x, y + 2, x + 20, y + 20), fill=col, outline=(120, 120, 120))
    d.text((x + 28, y), name, font=f_s, fill=INK)
    x += 28 + int(d.textlength(name, font=f_s)) + 22
y += 34
for t in ("Die Grube ist 3 Blöcke tief. Ohne Treppe findet die Wegsuche keinen Weg hinaus (ein Wesen steigt 1 Block). Mit zwei Stufen geht es Stufe für Stufe hinauf (grün).",
          "Die Wand ist 3 Blöcke hoch und reicht über die ganze Karte. „Mittel“ geht durch die schmale Lücke (0,5 m), „groß“ passt nur durch die breite (1 m).",
          "Rechts liegt über der schmalen Lücke eine Decke: der Gang darunter ist ein Tunnel. Die Wegsuche kennt eine Oberfläche je Spalte – durch Tunnel geht kein Körper.",
          "Jede Änderung an einer Zelle ändert sofort die Standhöhe ihrer Spalte. Wer unterwegs ist und nicht weiterkommt, plant neu.",
          "Auf großen Karten prüft die Wegsuche Diagonalen jetzt in beide Richtungen: auf „Hügelland“ gab es 3203 Einbahn-Diagonalen, jetzt keine."):
    d.text((PAD, y), t, font=f_s, fill=MUTED)
    y += 24
out.save(ziel)
print(ziel, out.size)
