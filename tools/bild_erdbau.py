#!/usr/bin/env python3
"""Bild zu Alpha 1.4 AP4: Baustelle (tools/capture_terrain.gd --scene=bau) mit den gemessenen Mengen.
Aufruf: python3 tools/bild_erdbau.py <foto.png> <ziel.png> "<Bilanzzeile aus der Ausgabe des Fotowerkzeugs>" """
import sys
from PIL import Image, ImageDraw, ImageFont

foto, ziel = sys.argv[1:3]
bilanz = sys.argv[3] if len(sys.argv) > 3 else ""
W, PAD = 1600, 28
INK, MUTED, BG, LINE = (32, 36, 44), (96, 104, 116), (250, 250, 247), (214, 214, 208)


def font(size, bold=False):
    try:
        return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else ""), size)
    except OSError:
        return ImageFont.load_default()


photo = Image.open(foto).convert("RGB").crop((330, 80, 1180, 665))
pw = 900
photo = photo.resize((pw, int(photo.height * pw / photo.width)), Image.LANCZOS)
f_title, f_h, f_t, f_s, f_big = font(34, True), font(22, True), font(18), font(16), font(30, True)
H = PAD + 50 + 34 + photo.height + 30 + 4 * 24 + PAD
out = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(out)
y = PAD
d.text((PAD, y), "Pflanzenwesen Alpha 1.4 – tragen, aufschütten, verbauen", font=f_title, fill=INK)
y += 50
d.text((PAD, y), "Aus dem Abraum der Grube steht ein Wall aus Erde. Ein Wesen stampft die nächste Zelle, eines holt eine Ladung vom Haufen.", font=f_t, fill=MUTED)
y += 34
out.paste(photo, (PAD, y))
tx = PAD + pw + 34
ty = y
facts = [("3,5 kg", "trägt ein Wesen mit beiden Händen", "(Standardwesen, 11,7 kg schwer; eine Hand: 1,8 kg)"),
         ("50 Gänge", "für eine Zelle Erde (175 kg)", "gemessen: 10,6 kg über 5,5 m in 3 Gängen von je 9 s"),
         ("175 kg", "verbraucht eine Zelle Erde beim Verbauen", "fehlt Material, entsteht keine Zelle"),
         ("0,156 → 0,125 m³", "lose im Haufen → fest gestampft", "das Volumen schrumpft, die Masse bleibt"),
         ("0 kg", "Abweichung in der Mengenbilanz", "abgebaut − verbaut = Haufen + Ladungen + Funde")]
for big, line, sub in facts:
    d.text((tx, ty), big, font=f_big, fill=INK)
    ty += 40
    d.text((tx, ty), line, font=f_t, fill=INK)
    ty += 25
    d.text((tx, ty), sub, font=f_s, fill=MUTED)
    ty += 34
    d.line((tx, ty - 8, W - PAD, ty - 8), fill=LINE, width=1)
y += photo.height + 22
lines = ["Wer trägt, hat keine Hand frei: erst das Werkzeug ablegen, dann die Ladung nehmen. Abgeladenes geht im Haufen desselben Materials auf.",
         "Eine Zelle entsteht nur, wo sie Halt hat (Boden darunter oder Wand daneben) – und nur aus dem Material, das wirklich im Haufen liegt."]
if bilanz:
    lines.append("In diesem Bild: " + bilanz)
lines.append("Bild in Software-Darstellung; Aussehen auf einer echten Grafikkarte nicht verifiziert.")
for line in lines:
    d.text((PAD, y), line, font=f_s, fill=MUTED)
    y += 24
out.save(ziel)
print(ziel, out.size)
