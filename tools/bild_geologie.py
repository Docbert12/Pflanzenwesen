#!/usr/bin/env python3
"""Bild zu Alpha 1.4 AP1/AP2: Blick auf den Strand der Insel und zwei Schnitte durch den Untergrund mit Legende.
Eingaben: Bildschirmfoto (tools/capture_sky.gd) und Schnittbilder mit Farbtabelle (tools/geologie_schnitt.gd).
Aufruf: python3 tools/bild_geologie.py <foto.png> <schnitt1.png> <schnitt1.txt> <schnitt2.png> <schnitt2.txt> <ziel.png>"""
import sys
from PIL import Image, ImageDraw, ImageFont

foto, s1, t1, s2, t2, ziel = sys.argv[1:7]
W = 1600
PAD = 28
INK = (32, 36, 44)
MUTED = (96, 104, 116)
BG = (250, 250, 247)


def font(size, bold=False):
    for name in (["DejaVuSans-Bold.ttf"] if bold else ["DejaVuSans.ttf"]):
        try:
            return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/" + name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def legend(path):
    head, blocks, finds = "", [], []
    for i, line in enumerate(open(path, encoding="utf-8").read().splitlines()):
        if i == 0:
            head = dict(p.split("=") for p in line.split())
            continue
        p = line.split(";")
        if p[0] == "block":
            blocks.append((p[1], p[2]))
        elif p[0] == "find":
            finds.append((p[1], p[2], int(p[3])))
    return head, blocks, finds


photo = Image.open(foto).convert("RGB")
# Ausschnitt ohne die Bedienfelder links, rechts und unten
crop = photo.crop((330, 80, 1180, 665))
ph = int(crop.height * (W - 2 * PAD) / crop.width * 0.62)
crop = crop.resize((int(crop.width * ph / crop.height), ph), Image.LANCZOS)

sections = []
for sp, tp, title in ((s1, t1, "Schnitt durch die Insel"), (s2, t2, "Schnitt durch das Hügelland")):
    im = Image.open(sp).convert("RGB")
    head, blocks, finds = legend(tp)
    scale = (W - 2 * PAD) / im.width
    im = im.resize((W - 2 * PAD, int(im.height * scale)), Image.NEAREST)
    sections.append((im, head, blocks, finds, title))

f_title, f_h, f_t, f_s = font(34, True), font(22, True), font(18), font(16)
height = PAD + 50 + 34 + crop.height + 30
for im, head, blocks, finds, title in sections:
    height += 34 + im.height + 12 + 30 + 44
height += 70
out = Image.new("RGB", (W, height), BG)
d = ImageDraw.Draw(out)
y = PAD
d.text((PAD, y), "Pflanzenwesen Alpha 1.4 – Schichten bis zum Grundgestein", font=f_title, fill=INK)
y += 50
d.text((PAD, y), "Insel mit Sandstrand, Kalkfelsen (hell) und Steinfelsen (grau) – gleiche Karte und gleicher Startwert wie in Alpha 1.3", font=f_t, fill=MUTED)
y += 34
out.paste(crop, (PAD, y))
# rechts neben dem Foto: Kennwerte der Materialien
tx = PAD + crop.width + 30
ty = y + 4
d.text((tx, ty), "Was eine Zelle (0,5 m) wiegt", font=f_h, fill=INK)
ty += 36
rows = [("Sand", "#D6BC82", "194 kg", "lose, rutscht ab 32°"), ("Kies", "#9C9A90", "210 kg", "lose, rutscht ab 35°"), ("Erde", "#6D4C33", "175 kg", "bindig, hält 45°"),
        ("Lehm und Ton", "#A77B5B", "200 kg", "bindig, hält 60°"), ("Kalkstein", "#D8D2BE", "320 kg", "fest, trägt Feuerstein"), ("Stein (Fels)", "#8A8A85", "338 kg", "fest"),
        ("Erzgestein", "#6E8070", "338 kg", "fest, trägt Kupfererz"), ("Schwarzstein", "#2F2F36", "363 kg", "tief, härter als Stein"),
        ("Tiefstein", "#4B5263", "336 kg", "ganz unten, am härtesten"), ("Grundgestein", "#55555A", "–", "nicht aufbrechbar")]
for name, col, mass, note in rows:
    d.rectangle((tx, ty + 2, tx + 26, ty + 24), fill=col, outline=(120, 120, 120))
    d.text((tx + 38, ty), name, font=f_t, fill=INK)
    d.text((tx + 190, ty), mass, font=f_t, fill=INK)
    d.text((tx + 270, ty), note, font=f_s, fill=MUTED)
    ty += 33
ty += 10
for line in ("Alle Werte stehen mit Quelle in den", "Materialdateien (data/materials/).", "Die Karten sind jetzt 16 m tiefer:", "unten Tiefstein, darüber Schwarzstein."):
    d.text((tx, ty), line, font=f_s, fill=MUTED)
    ty += 22
y += crop.height + 30
for im, head, blocks, finds, title in sections:
    length_m = (int(head["x1"]) - int(head["x0"])) * float(head["cell_m"])
    depth_m = (int(head["ymax"]) - int(head["ymin"])) * float(head["cell_m"])
    d.text((PAD, y), "%s – %d m lang, %d m hoch; jeder Punkt ist ein Fund" % (title, round(length_m), round(depth_m)), font=f_h, fill=INK)
    y += 34
    out.paste(im, (PAD, y))
    d.rectangle((PAD, y, PAD + im.width - 1, y + im.height - 1), outline=(170, 170, 170))
    y += im.height + 12
    x = PAD
    for name, col in blocks:
        name = name.replace(" (Erde mit Grasdecke)", "").replace(" (verankert)", "")
        d.rectangle((x, y + 2, x + 20, y + 20), fill=col, outline=(120, 120, 120))
        d.text((x + 28, y), name, font=f_s, fill=INK)
        x += 28 + int(d.textlength(name, font=f_s)) + 22
    y += 30
    x = PAD
    for name, col, n in sorted(finds, key=lambda f: -f[2]):
        d.ellipse((x + 4, y + 6, x + 16, y + 18), fill=col)
        label = "%s (%d im Schnitt)" % (name, n)
        d.text((x + 28, y), label, font=f_s, fill=INK)
        x += 28 + int(d.textlength(label, font=f_s)) + 22
    y += 44
y += 14
d.text((PAD, y), "Funde sind Einschlüsse: sie fallen beim Abbau der Zelle an, genau einmal. Welche Zelle was trägt, folgt allein aus dem Startwert der Welt.", font=f_s, fill=MUTED)
y += 24
d.text((PAD, y), "Bild aus dem Spielcode erzeugt (Software-Darstellung ohne Grafikkarte); Aussehen auf einer echten Grafikkarte nicht verifiziert.", font=f_s, fill=MUTED)
out.save(ziel)
print(ziel, out.size)
