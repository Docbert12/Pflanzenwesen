#!/usr/bin/env python3
"""Alpha 1.9 (Prompt 8 §3, Roadmap 1.9 Muss 2): Übersicht der Tierarten aus der Excel – importiert / darstellbar / spielbar.

Liest data/generated/excel/species.json (Excel, nur gelesen) und data/config/animals.json (Spielarten) und schreibt
docs/species_status.md. Aufruf: python3 tools/build_species_status.py
"""
import json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ex = json.load(open(os.path.join(ROOT, "data/generated/excel/species.json"), encoding="utf-8"))
cfg = json.load(open(os.path.join(ROOT, "data/config/animals.json"), encoding="utf-8"))
sp = cfg["species"]
by_excel = {}
for key, s in sp.items():
    for eid in s.get("excel_family", []):
        by_excel[eid] = key
DIET = {"herbivore": "Pflanzenfresser", "omnivore": "Allesfresser", "carnivore": "Fleischfresser", "pilzwesen": "Pilzwesen"}
STATUS = {"spielbar": "spielbar und geprüft", "darstellbar": "darstellbar (Körper, Bewegung), nicht spielbar", "importiert": "nur importiert"}
lines = []
lines.append("# Tierarten – Stand der Umsetzung (Alpha 1.9)")
lines.append("")
lines.append("Erzeugt mit `python3 tools/build_species_status.py` aus `data/generated/excel/species.json` (Excel, Blatt „06_Kreaturen“, nur gelesen)")
lines.append("und `data/config/animals.json`. **Nicht von Hand bearbeiten.**")
lines.append("")
lines.append("Prompt 8 §3 trennt: *importierte* Artdefinition · *darstellbare* Art · *vollständig spielbare und geprüfte* Art.")
lines.append("Eine Spielart ist eine Excel-Familie (z. B. „Grasfresser“ = KR049, KR050, KR051); ihre Excel-Einträge sind die Entwicklungsstufen")
lines.append("(höchstens 10). Namen, Größe, Tempo, Lebenspunkte, Angriff, Verteidigung, Tragkraft und Erfahrungspunkte stammen aus der Excel;")
lines.append("Körperbau, Stoffwechsel, Verhalten und Kadaveranteile sind Annahmen (`animals.json`, `unverified: true`).")
lines.append("")
counts = {}
for s in sp.values():
    counts[s["status"]] = counts.get(s["status"], 0) + 1
lines.append("**Zusammenfassung:** %d Familien mit %d Excel-Einträgen – %s." % (len(sp), sum(len(s["excel_family"]) for s in sp.values()),
    ", ".join("%d %s" % (counts.get(k, 0), STATUS[k]) for k in ["spielbar", "darstellbar", "importiert"])))
lines.append("")
lines.append("| Spielart | Excel | Ernährung | Stufen (Excel-Stufe: Größe, Tempo) | Körperbau | Frisst | Status | Grund / offen |")
lines.append("|---|---|---|---|---|---|---|---|")
for key, s in sp.items():
    st = "; ".join("L%d: %.0f cm, %.1f m/s" % (x["level"], x["size_cm"], x["speed_m_s"]) for x in s["stages"])
    eats = s.get("eats", {})
    food = []
    if eats.get("graze_forms"):
        food.append("weidet " + "/".join(eats["graze_forms"]))
    if eats.get("foods"):
        food.append("Nahrung " + ", ".join(eats["foods"]))
    if eats.get("meat"):
        food.append("Fleisch")
    if eats.get("carrion"):
        food.append("Aas")
    if eats.get("hunts"):
        food.append("jagt " + "/".join(eats["hunts"]))
    lines.append("| %s (`%s`) | %s | %s | %s | %s | %s | %s | %s |" % (s["name"], key, ", ".join(s["excel_family"]), DIET.get(s["diet"], s["diet"]), st,
        s.get("body", ""), ", ".join(food) or "–", STATUS[s["status"]], s.get("open", "")))
lines.append("")
lines.append("## Excel-Einträge ohne Tierfamilie")
lines.append("")
lines.append("| Excel | Name | Kategorie | Status |")
lines.append("|---|---|---|---|")
for e in ex["entries"]:
    if e["id"] not in by_excel:
        lines.append("| %s | %s | %s | %s |" % (e["id"], e["name"], e["category"], "Lebensbaum bzw. Pflanzenwesen – eigene Systeme (1.6), keine Tierart"))
lines.append("")
lines.append("## Hinweise zu den Excel-Daten (nicht frei ausgelegt)")
lines.append("")
lines.append("- Pflanzenfresser nennen den Körperteil „Kopf_Pilz“ (KT005) – vermutlich ein Eintragsfehler; gebaut wird ein Tierkopf, der Hinweis bleibt hier sichtbar.")
lines.append("- Allesfresser und Fleischfresser nennen „Arm“ und „Bein“ je einer Seite: als Vorder- und Hinterbein eines Vierbeiners gedeutet (Tierkopf, Tempo bis 6,8 m/s). Annahme mit Grund, kein beschriebener Zweibeiner.")
lines.append("- Pilzwesen nennen nur „Kopf_Pilz“ (KT005) und „Prothese_Bein“ (KT015): das beschreibt keinen Körperbau – **offen**, nicht spielbar (Roadmap 1.9 Muss 11).")
lines.append("- „Wird stärker mit Level“, „Entwickelt sich durch XP“: Stufenwechsel nur nach tatsächlich gefressener Menge (Erfahrungspunkte der nächsten Stufe × `growth.stage_xp_kg` kg) und mit bezahlter Wachstumsenergie.")
out = os.path.join(ROOT, "docs/species_status.md")
open(out, "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("geschrieben:", out, "-", len(sp), "Arten")
