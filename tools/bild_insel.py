# Bild für den Nutzer: Insel von oben und dieselbe Bucht bei Ebbe und Flut (Ausschnitte aus Bildschirmfotos des Spiels).
import sys
from PIL import Image, ImageDraw, ImageFont
import matplotlib
B = "/home/claude/bilder/"
font_dir = matplotlib.get_data_path() + "/fonts/ttf/"
def font(size, bold=False):
    return ImageFont.truetype(font_dir + ("DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"), size)
INK, MUTED = (25, 25, 25), (102, 102, 102)
ebbe = Image.open(B + "_bucht_ebbe.png").crop((330, 85, 1180, 660))
flut = Image.open(B + "_bucht_flut.png").crop((330, 85, 1180, 660))
oben = Image.open(B + "_insel_oben.png").crop((645, 300, 1180, 730))
W = 1600
pad = 40
gap = 24
cw = (W - 2 * pad - gap) // 2
ch = int(cw * ebbe.height / ebbe.width)
ow = 700
oh = int(ow * oben.height / oben.width)
H = 150 + ch + 70 + oh + 90
img = Image.new("RGB", (W, H), "white")
d = ImageDraw.Draw(img)
d.text((pad, 34), "Die neue Karte „Insel“: Meer ringsum, mit Ebbe und Flut", font=font(34, True), fill=INK)
d.text((pad, 84), "Bildschirmfotos aus dem Spiel. Oben dieselbe Bucht neben dem Lebensbaum am selben Spieltag (Neumond = größter Unterschied).", font=font(19), fill=MUTED)
y0 = 150
img.paste(ebbe.resize((cw, ch), Image.LANCZOS), (pad, y0))
img.paste(flut.resize((cw, ch), Image.LANCZOS), (pad + cw + gap, y0))
d.text((pad, y0 + ch + 12), "07:34 Uhr – Niedrigwasser, Pegel −0,6 m", font=font(22, True), fill=INK)
d.text((pad + cw + gap, y0 + ch + 12), "12:32 Uhr – Hochwasser, Pegel +0,7 m: die Bucht läuft voll", font=font(22, True), fill=INK)
y1 = y0 + ch + 70
img.paste(oben.resize((ow, oh), Image.LANCZOS), (pad, y1))
tx = pad + ow + 36
lines = [("Die ganze Insel von oben", True, 24), ("", False, 10),
         ("192 × 192 m, Meer an allen Seiten.", False, 20), ("Jenseits des Kartenrands geht das", False, 20), ("Meer weiter – nichts wirkt abgeschnitten.", False, 20), ("", False, 10),
         ("Das Wasser steigt und fällt mit dem", False, 20), ("Mond: zweimal Hochwasser je Mondtag,", False, 20), ("bei Neu- und Vollmond am stärksten.", False, 20), ("", False, 10),
         ("Aus der Ferne zeichnet das Spiel", False, 20), ("das Land vereinfacht und blasser.", False, 20)]
ty = y1 + 20
for text, bold, size in lines:
    if text:
        d.text((tx, ty), text, font=font(size, bold), fill=INK if bold else MUTED)
    ty += size + 12
img.save(sys.argv[1])
print(img.size)
