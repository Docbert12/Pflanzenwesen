#!/usr/bin/env python3
"""Bild zu Alpha 1.4 AP6: Strand der Insel vor und nach Graben und Wall (tools/wasser_karte.gd).
Aufruf: python3 tools/bild_wasser.py <Ordner mit wasser_*.png und wasser.txt> <ziel.png>"""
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


lines = open(src + "/wasser.txt", encoding="utf-8").read().splitlines()
st = dict(p.split("=", 1) for p in lines[0].split())
st.update(dict(p.split("=", 1) for p in lines[1].split()))
f_title, f_h, f_t, f_s = font(34, True), font(21, True), font(17), font(16)
a = Image.open(src + "/wasser_vorher.png").convert("RGB")
b = Image.open(src + "/wasser_nachher.png").convert("RGB")
col_w = (W - 2 * PAD - 40) // 2
ih = int(a.size[1] * col_w / a.size[0])
H = PAD + 50 + 30 + 34 + ih + 26 + 34 + 5 * 24 + PAD
out = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(out)
y = PAD
d.text((PAD, y), "Pflanzenwesen Alpha 1.4 – das Meer folgt dem Gelände", font=f_title, fill=INK)
y += 50
d.text((PAD, y), "Draufsicht auf einen Strand der Insel, je Kästchen eine Spalte von 0,5 m. Blau ist alles, was das Meer bei Hochwasser erreicht. Gelb: Graben, eine Stufe tief. Rot: Wall.", font=f_t, fill=MUTED)
y += 30
d.text((PAD, y), "vorher", font=f_h, fill=INK)
d.text((PAD + col_w + 40, y), "nachher (bis zum nächsten Hochwasser weitergerechnet)", font=f_h, fill=INK)
y += 34
for i, im in enumerate((a, b)):
    x = PAD + i * (col_w + 40)
    out.paste(im.resize((col_w, ih), Image.NEAREST), (x, y))
    d.rectangle((x, y, x + col_w - 1, y + ih - 1), outline=(170, 170, 170))
y += ih + 26
x = PAD
for name, col in (("Meer", "#2F5F8A"), ("Uferband, unterer Teil", "#4F8FC0"), ("Uferband, nur bei Flut nass", "#7BABD0"), ("Gezeitentümpel", "#8FD3E0"), ("Süßwasser", "#6FA8D8"), ("Land, heller = höher", "#B8A070")):
    d.rectangle((x, y + 2, x + 20, y + 20), fill=col, outline=(120, 120, 120))
    d.text((x + 28, y), name, font=f_s, fill=INK)
    x += 28 + int(d.textlength(name, font=f_s)) + 22
y += 34
for t in ("Der Graben liegt jetzt unter dem höchsten Hochwasser: %s von %s Spalten gehören zum Gezeitengebiet – bei Flut läuft dort Meerwasser hinein, bei Ebbe wieder ab." % (st["im_gezeitengebiet"], st["graben"]),
          "Der Wall liegt über dem höchsten Hochwasser: seine %s Spalten verlassen das Gezeitengebiet und sind Land; Regen auf ihnen fließt nach dem gewöhnlichen Wassermodell ab." % st["wall"],
          "Jede Änderung wird sofort nachgeführt (%s Änderungen an Zellen), ohne die Karte neu zu fluten – und das Ergebnis ist genau das einer Neuberechnung (geprüft: %s)." % (st["nachgefuehrt"], "gleich" if st["gleich_neu"] == "true" else "ABWEICHUNG"),
          "Gruben am See laufen über das Wassermodell voll und werden zu Gewässern; zugeschüttete Gewässerspalten werden Land. Das steht im Spielstand.",
          "Grenze: Wasser ist eine Schicht je Spalte. Ein Gang unter festem Boden bleibt trocken, auch unter einem See – das Spiel meldet das, statt es vorzutäuschen."):
    d.text((PAD, y), t, font=f_s, fill=MUTED)
    y += 24
out.save(ziel)
print(ziel, out.size)
