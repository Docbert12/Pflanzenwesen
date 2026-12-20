# Tierarten – Stand der Umsetzung (Alpha 1.9)

Erzeugt mit `python3 tools/build_species_status.py` aus `data/generated/excel/species.json` (Excel, Blatt „06_Kreaturen“, nur gelesen)
und `data/config/animals.json`. **Nicht von Hand bearbeiten.**

Prompt 8 §3 trennt: *importierte* Artdefinition · *darstellbare* Art · *vollständig spielbare und geprüfte* Art.
Eine Spielart ist eine Excel-Familie (z. B. „Grasfresser“ = KR049, KR050, KR051); ihre Excel-Einträge sind die Entwicklungsstufen
(höchstens 10). Namen, Größe, Tempo, Lebenspunkte, Angriff, Verteidigung, Tragkraft und Erfahrungspunkte stammen aus der Excel;
Körperbau, Stoffwechsel, Verhalten und Kadaveranteile sind Annahmen (`animals.json`, `unverified: true`).

**Zusammenfassung:** 34 Familien mit 106 Excel-Einträgen – 25 spielbar und geprüft, 4 darstellbar (Körper, Bewegung), nicht spielbar, 5 nur importiert.

| Spielart | Excel | Ernährung | Stufen (Excel-Stufe: Größe, Tempo) | Körperbau | Frisst | Status | Grund / offen |
|---|---|---|---|---|---|---|---|
| Schattenwolf (`schattenwolf`) | KR003, KR004, KR005, KR006 | Fleischfresser | L1: 120 cm, 1.8 m/s; L4: 210 cm, 3.1 m/s; L8: 330 cm, 5.0 m/s; L12: 450 cm, 6.8 m/s | vierbeiner | Fleisch, Aas, jagt herbivore/omnivore/creature | spielbar und geprüft |  |
| Dornenkatze (`dornenkatze`) | KR007, KR008, KR009, KR010 | Fleischfresser | L1: 120 cm, 1.8 m/s; L4: 210 cm, 3.1 m/s; L8: 330 cm, 5.0 m/s; L12: 450 cm, 6.8 m/s | vierbeiner | Fleisch, Aas, jagt herbivore/omnivore/creature | spielbar und geprüft |  |
| Blutläufer (`blutlaeufer`) | KR011, KR012, KR013, KR014 | Fleischfresser | L1: 120 cm, 1.8 m/s; L4: 210 cm, 3.1 m/s; L8: 330 cm, 5.0 m/s; L12: 450 cm, 6.8 m/s | vierbeiner | Fleisch, Aas, jagt herbivore/omnivore/creature | spielbar und geprüft |  |
| Nachtjäger (`nachtjaeger`) | KR015, KR016, KR017, KR018 | Fleischfresser | L1: 120 cm, 1.8 m/s; L4: 210 cm, 3.1 m/s; L8: 330 cm, 5.0 m/s; L12: 450 cm, 6.8 m/s | vierbeiner | Fleisch, Aas, jagt herbivore/omnivore/creature | spielbar und geprüft |  |
| Waldläufer (`waldlaeufer`) | KR019, KR020, KR021 | Allesfresser | L1: 100 cm, 1.5 m/s; L6: 200 cm, 3.0 m/s; L12: 320 cm, 4.8 m/s | vierbeiner | weidet kraut, Nahrung N001, N005, N002, F001, Fleisch, Aas, jagt herbivore | spielbar und geprüft |  |
| Sammler (`sammler`) | KR022, KR023, KR024 | Allesfresser | L1: 100 cm, 1.5 m/s; L6: 200 cm, 3.0 m/s; L12: 320 cm, 4.8 m/s | vierbeiner | weidet kraut, Nahrung N001, N005, N002, F001, Fleisch, Aas, jagt herbivore | spielbar und geprüft |  |
| Allesfresser (`allesfresser`) | KR025, KR026, KR027 | Allesfresser | L1: 100 cm, 1.5 m/s; L6: 200 cm, 3.0 m/s; L12: 320 cm, 4.8 m/s | vierbeiner | weidet kraut, Nahrung N001, N005, N002, F001, Fleisch, Aas, jagt herbivore | spielbar und geprüft |  |
| Räuber (`raeuber`) | KR028, KR029, KR030 | Allesfresser | L1: 100 cm, 1.5 m/s; L6: 200 cm, 3.0 m/s; L12: 320 cm, 4.8 m/s | vierbeiner | weidet kraut, Nahrung N001, N005, N002, F001, Fleisch, Aas, jagt herbivore | spielbar und geprüft |  |
| Streuner (`streuner`) | KR031, KR032, KR033 | Allesfresser | L1: 100 cm, 1.5 m/s; L6: 200 cm, 3.0 m/s; L12: 320 cm, 4.8 m/s | vierbeiner | weidet kraut, Nahrung N001, N005, N002, F001, Fleisch, Aas, jagt herbivore | spielbar und geprüft |  |
| Jäger (`jaeger`) | KR034, KR035, KR036 | Allesfresser | L1: 100 cm, 1.5 m/s; L6: 200 cm, 3.0 m/s; L12: 320 cm, 4.8 m/s | vierbeiner | weidet kraut, Nahrung N001, N005, N002, F001, Fleisch, Aas, jagt herbivore | spielbar und geprüft |  |
| Nomade (`nomade`) | KR037, KR038, KR039 | Allesfresser | L1: 100 cm, 1.5 m/s; L6: 200 cm, 3.0 m/s; L12: 320 cm, 4.8 m/s | vierbeiner | weidet kraut, Nahrung N001, N005, N002, F001, Fleisch, Aas, jagt herbivore | spielbar und geprüft |  |
| Pirscher (`pirscher`) | KR040, KR041, KR042 | Allesfresser | L1: 100 cm, 1.5 m/s; L6: 200 cm, 3.0 m/s; L12: 320 cm, 4.8 m/s | vierbeiner | weidet kraut, Nahrung N001, N005, N002, F001, Fleisch, Aas, jagt herbivore | spielbar und geprüft |  |
| Sucher (`sucher`) | KR043, KR044, KR045 | Allesfresser | L1: 100 cm, 1.5 m/s; L6: 200 cm, 3.0 m/s; L12: 320 cm, 4.8 m/s | vierbeiner | weidet kraut, Nahrung N001, N005, N002, F001, Fleisch, Aas, jagt herbivore | spielbar und geprüft |  |
| Wanderer (`wanderer`) | KR046, KR047, KR048 | Allesfresser | L1: 100 cm, 1.5 m/s; L6: 200 cm, 3.0 m/s; L12: 320 cm, 4.8 m/s | vierbeiner | weidet kraut, Nahrung N001, N005, N002, F001, Fleisch, Aas, jagt herbivore | spielbar und geprüft |  |
| Grasfresser (`grasfresser`) | KR049, KR050, KR051 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | weidet gras, Nahrung F001 | spielbar und geprüft |  |
| Blattkauer (`blattkauer`) | KR052, KR053, KR054 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | weidet kraut/strauch, Nahrung F002 | spielbar und geprüft |  |
| Wurzelfresser (`wurzelfresser`) | KR055, KR056, KR057 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | Nahrung N005 | spielbar und geprüft |  |
| Beerenesser (`beerenesser`) | KR058, KR059, KR060 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | Nahrung N001 | spielbar und geprüft |  |
| Moosfresser (`moosfresser`) | KR061, KR062, KR063 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | – | darstellbar (Körper, Bewegung), nicht spielbar | Moos gibt es im Ökosystem nicht (keine Art mit dieser Form). |
| Algenfresser (`algenfresser`) | KR064, KR065, KR066 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | – | darstellbar (Körper, Bewegung), nicht spielbar | Algen gibt es im Ökosystem nicht (Gewässer haben nur einen Fischbestand, Alpha 1.5.1). |
| Samenfresser (`samenfresser`) | KR067, KR068, KR069 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | Nahrung F001 | spielbar und geprüft |  |
| Rindenfresser (`rindenfresser`) | KR070, KR071, KR072 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | – | darstellbar (Körper, Bewegung), nicht spielbar | Rinde ist keine Nahrungsquelle: Bäume sind Weltobjekte ohne Ökosystem-Biomasse. |
| Pilzfresser (`pilzfresser`) | KR073, KR074, KR075 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | Nahrung N002 | spielbar und geprüft |  |
| Krautesser (`krautesser`) | KR076, KR077, KR078 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | weidet kraut, Nahrung F003 | spielbar und geprüft |  |
| Wiesenläufer (`wiesenlaeufer`) | KR079, KR080, KR081 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | weidet gras/kraut | spielbar und geprüft |  |
| Waldkuh (`waldkuh`) | KR082, KR083, KR084 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | weidet strauch/kraut | spielbar und geprüft |  |
| Baumkletterer (`baumkletterer`) | KR085, KR086, KR087 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | – | darstellbar (Körper, Bewegung), nicht spielbar | Klettern an Bäumen ist nicht unterstützt (Bäume sind Weltobjekte, keine Kletterwege). |
| Bodenwühler (`bodenwuehler`) | KR088, KR089, KR090 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | Nahrung N005 | spielbar und geprüft |  |
| Friedlicher (`friedlicher`) | KR091, KR092, KR093 | Pflanzenfresser | L1: 90 cm, 1.3 m/s; L6: 171 cm, 2.5 m/s; L12: 268 cm, 3.9 m/s | vierbeiner | weidet gras/kraut, Nahrung N001 | spielbar und geprüft |  |
| Sporenläufer (`sporenlaeufer`) | KR094, KR095, KR096 | Pilzwesen | L1: 70 cm, 1.1 m/s; L6: 147 cm, 2.3 m/s; L12: 239 cm, 3.8 m/s | offen | – | nur importiert | Körperform offen: die Excel nennt nur „Kopf_Pilz“ (KT005) und „Prothese_Bein“ (KT015) – das beschreibt keinen Körperbau (Prompt 8 §3, Roadmap Muss 11). |
| Myzelwächter (`myzelwaechter`) | KR097, KR098, KR099 | Pilzwesen | L1: 70 cm, 1.1 m/s; L6: 147 cm, 2.3 m/s; L12: 239 cm, 3.8 m/s | offen | – | nur importiert | Körperform offen: die Excel nennt nur „Kopf_Pilz“ (KT005) und „Prothese_Bein“ (KT015) – das beschreibt keinen Körperbau (Prompt 8 §3, Roadmap Muss 11). |
| Kappenkrieger (`kappenkrieger`) | KR100, KR101, KR102 | Pilzwesen | L1: 70 cm, 1.1 m/s; L6: 147 cm, 2.3 m/s; L12: 239 cm, 3.8 m/s | offen | – | nur importiert | Körperform offen: die Excel nennt nur „Kopf_Pilz“ (KT005) und „Prothese_Bein“ (KT015) – das beschreibt keinen Körperbau (Prompt 8 §3, Roadmap Muss 11). |
| Giftpilz (`giftpilz`) | KR103, KR104, KR105 | Pilzwesen | L1: 70 cm, 1.1 m/s; L6: 147 cm, 2.3 m/s; L12: 239 cm, 3.8 m/s | offen | – | nur importiert | Körperform offen: die Excel nennt nur „Kopf_Pilz“ (KT005) und „Prothese_Bein“ (KT015) – das beschreibt keinen Körperbau (Prompt 8 §3, Roadmap Muss 11). |
| Leuchtpilz (`leuchtpilz`) | KR106, KR107, KR108 | Pilzwesen | L1: 70 cm, 1.1 m/s; L6: 147 cm, 2.3 m/s; L12: 239 cm, 3.8 m/s | offen | – | nur importiert | Körperform offen: die Excel nennt nur „Kopf_Pilz“ (KT005) und „Prothese_Bein“ (KT015) – das beschreibt keinen Körperbau (Prompt 8 §3, Roadmap Muss 11). |

## Excel-Einträge ohne Tierfamilie

| Excel | Name | Kategorie | Status |
|---|---|---|---|
| KR001 | Mutterbaum | Pflanzlich | Lebensbaum bzw. Pflanzenwesen – eigene Systeme (1.6), keine Tierart |
| KR002 | Setzling_Pflanzenwesen | Pflanzlich | Lebensbaum bzw. Pflanzenwesen – eigene Systeme (1.6), keine Tierart |

## Hinweise zu den Excel-Daten (nicht frei ausgelegt)

- Pflanzenfresser nennen den Körperteil „Kopf_Pilz“ (KT005) – vermutlich ein Eintragsfehler; gebaut wird ein Tierkopf, der Hinweis bleibt hier sichtbar.
- Allesfresser und Fleischfresser nennen „Arm“ und „Bein“ je einer Seite: als Vorder- und Hinterbein eines Vierbeiners gedeutet (Tierkopf, Tempo bis 6,8 m/s). Annahme mit Grund, kein beschriebener Zweibeiner.
- Pilzwesen nennen nur „Kopf_Pilz“ (KT005) und „Prothese_Bein“ (KT015): das beschreibt keinen Körperbau – **offen**, nicht spielbar (Roadmap 1.9 Muss 11).
- „Wird stärker mit Level“, „Entwickelt sich durch XP“: Stufenwechsel nur nach tatsächlich gefressener Menge (Erfahrungspunkte der nächsten Stufe × `growth.stage_xp_kg` kg) und mit bezahlter Wachstumsenergie.
