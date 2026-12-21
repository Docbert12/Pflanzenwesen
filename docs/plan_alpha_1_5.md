# Plan Alpha 1.5 – Ökosystem I: Pflanzen und Pilze

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.5“ (Muss 1–11, Abnahme), Prompt 8 §1–6, §15, §17–20 (Schritte 1–2; `design/prompts/prompt_08_oekosystem_tiere_landwirtschaft.txt`), Entscheidung D14 des Nutzers („alle Updates bis 1.5, danach eine Übergabedatei“).
**Ziel:** Pflanzen und Pilze wachsen, vermehren sich, konkurrieren und zersetzen sich im Jahreslauf. Die Nahrung der Wesen stammt aus diesem Kreislauf.
**Beginn:** 20.12.2026 im Chat, direkt nach der Lieferung von Alpha 1.4. **Arbeitszweig:** `wip/alpha-1.5`. **Lieferung:** auf `main` und `version/alpha-1.5`, danach Übergabedatei an den Nutzer (D14 d).

**Nicht in 1.5** (Roadmap): Tiere (1.9), Landwirtschaft (1.11), Waldbrand (1.10).

## 1. Bestandsprüfung
Ausgangsstand ist **Alpha 1.4** (Commit `1e9dd7e`, Zweig `version/alpha-1.4`; `main` mit Nachtrag `6ccbded`).

| Punkt | Befund | Quelle |
|---|---|---|
| Ausgangstests | Lieferläufe von Alpha 1.4 am selben Tag, Kopien des Lieferstands: **1.062/1.062** auf Godot 4.7.2 (1.729,3 s) und 4.5 (1.750,2 s); Szenen 10/10; Python 39/39 | `docs/test_results.md` |
| Prüflinge Format 6 aus Alpha 1.4 | in AP0 aus **unverändertem** Spielcode erzeugt: `tests/fixtures/save_v6_alpha14.json` (Lichtung, 90 s, Göttermenü-Material), `…_landschaft.json` (Weite Landschaft, 60 s, zwei Blockeingriffe, laufender Erdwall mit Grabstock), `…_insel.json` (Insel, 60 s, Gezeiten). Das Werkzeug `tools/make_save_fixture.gd` hat dafür die Option `--mit-erdarbeit` bekommen (nur Werkzeug, kein Spielcode) | AP0 |
| Prüfsummen „Lichtung“ | gelten weiter (Plan 1.3 Abschnitt 5): Spiel `8a47aa1594d43d4b77048e00`, Testwerkstatt `dfcaaad48d16ffd95d1ff9b5`, Werkzeugkette `590346b6a35bfeae34110cce` | `tools/state_hash.gd` |
| Nahrung heute | `FoodSource` (endliche Menge je Pflanze, Reservierungen, **kein Nachwachsen**; sichtbare Testoption „Nachfüllen“ im Entwicklermodus), `FoodItem` (getragene Portionen), Bilanz `ResourceLedger` (Anfang + Nachfüllen + Gaben = Bestand + Portionen + gegessen) | `scripts/ecology/` |
| Pflanzen heute | Weltobjekte aus `PlantGenerator` (Strauch, Pilz rot, Pilz braun) an deterministischen Standorten; nur Beerenstrauch (P007) und die zwei Pilze (P009, P010) sind Nahrungsquellen (`life.json` → `food.kinds`). Pflanzen wachsen nicht, sterben nicht, vermehren sich nicht | `world_objects.gd`, `world_generator.gd`, `landscape_generator.gd` |
| Excel-Arten | 20 Pflanzen in `data/generated/excel/plants.json` (Eiche … Leuchtmoos) mit Wachstumsrate, Licht- und Wasserbedarf, Härte, Ertrag, Biom; Status: 3 „partial“, 2 „preview_only“, Rest „data_only“ | `implementation_status.json` |
| Ressourcen für Pflanzen | Licht: `DayNightSystem.light` (seit 1.3 mit Jahreszeit und Tageslänge). Temperatur: `ClimateModel` (Luft, Boden). Wasser im Boden: `HydrologySystem` (Bodenfeuchte in mm je Rasterzelle 4 m, Verdunstung über Pflanzen als Ganzes gebucht). Bodennährstoffe: **fehlen**. Tote Biomasse: **fehlt** | `docs/climate.md` |
| Gesundheit | Teilschäden je Körperteil, Ursachen, Heilen nur durch Göttereingriff; Gift gibt es nicht | `creature_health.gd`, `god_commands.gd` |
| Lernen über Nahrung | Wesen merken sich Nahrungsquellen und Ergebnisse eigener Handlungen (`LearningSystem.on_own_action`), Hinweise anderer (Hörensagen) | `scripts/mind/` |
| Zonen | Simulationszonen A/B/C (seit 1.2): Wesen fern der Kamera werden seltener gerechnet | `zones_module.gd` |
| Gelände | seit 1.4 veränderlich (Graben, Bauen, Rutschen, Einsturz, Göttermenü); Signal `VoxelWorld.terrain_changed` | `docs/terrain.md` |

## 2. Entscheidungen (mit Grund)
Vorläufig – jede Entscheidung wird mit ihrem Arbeitspaket bestätigt oder mit Grund geändert.

| Nr | Entscheidung | Grund |
|---|---|---|
| E1 | **Die „Lichtung“ bleibt der Gleichheitsnachweis.** Ökosystem-Profil je Karte: `statisch` (wie bis 1.4: endliche Nahrung, nichts wächst) für die „Lichtung“, `kreislauf` für die Landschaftskarten, die „Insel“ und die „Lichtung im Jahreslauf“. Ein Spielstand ohne Ökosystem-Abschnitt lädt im Profil `statisch` | Prüfsummen „Lichtung“ (Plan 1.3 Abschnitt 5); alte Spielstände laden so, wie sie gespeichert wurden |
| E2 | **Ressourcenmodell mit Buchung** (Prompt 8 §5): Licht ist ein Energieeintrag; Kohlenstoff für Biomasse kommt als gebuchter Austausch aus der Luft; Wasser begrenzt das Wachstum über die Bodenfeuchte des Wasserkreislaufs (seine Verdunstung über Pflanzen gilt als Transpiration – keine zweite Wasserbuchung); **Bodennährstoffe** (ein Nährstoff „N“ als Stellvertreter, kg je Rasterzelle 2 × 2 m) und **tote Biomasse** (Streu, kg je Rasterzelle) sind neu. Jede Änderung einer Menge ist gebucht | Roadmap Muss 1, Prompt 8 §5 |
| E3 | **Pflanze = Datensatz mit Biomasse in Teilen** (Blätter, Holz/Stängel, Wurzel, Frucht, Reserve), Zustand (Samen, Keimling, jung, reif, Winterruhe, tot) und Schaden. Wachstum je Spielstunde: Nettoprimärproduktion = Lichtnutzung × aufgenommenes Licht × Temperatur-, Wasser- und Nährstofffaktor − Erhaltung. Die Pflanze ist die einzige Quelle der Wahrheit; ihr Weltobjekt zeigt nur an | Roadmap Muss 2–3 |
| E4 | **Frucht ist die Nahrungsquelle:** die Fruchtmasse einer Pflanze **ist** die Menge der `FoodSource` (gleiche Zahl, keine Kopie). Ernte nimmt reale Masse, Wachstum fügt Masse aus dem Biomassehaushalt hinzu und ist in der Nahrungsbilanz als „gewachsen“ gebucht, abgefallene Frucht als „zu Streu“ | Roadmap Muss 7, Prompt 8 §5 „keine doppelten Ernten“ |
| E5 | **Erst eine Pflanze vollständig** (Beerenstrauch P007), dann ein Pilz mit Substratverbrauch (Pilz braun P010, dann rot P009), dann die übrigen kompatiblen Excel-Arten über eine Artentabelle `data/config/ecology.json` (Werte mit Quelle oder als Annahme gekennzeichnet) | Roadmap Muss 2, Prompt 8 §20 |
| E6 | **Pilze leben von Streu:** Myzel je Rasterzelle wächst aus Streu (verbraucht sie), bei genug Myzel, Feuchte und Wärme entstehen Fruchtkörper (Nahrungsquellen). Keine Photosynthese | Prompt 8 §6 |
| E7 | **Samen sind reale Masse:** eine Samenbank je Rasterzelle (Art, Anzahl, Masse); Verbreitung durch Fallen und Wind, Keimung nach Licht, Wasser, Temperatur und Platz. Ausläufer und Sporen je Art. Wesen sammeln Samen erst mit Landwirtschaft (1.11) | Roadmap Muss 4; Samen als einzelne Gegenstände wären bei tausenden Samen zu teuer |
| E8 | **Keine versteckte Wiederherstellung:** stirbt eine Art in einem Gebiet aus, bleibt sie weg, bis Samen hineinwehen. Der Sandbox-Modus (nur ausdrücklich) ergänzt sichtbar und protokolliert | Prompt 8 §17 |
| E9 | **Format 6 bleibt, keine Migration;** neuer optionaler Abschnitt `ecology.plants` | wie 1.2–1.4 |
| E10 | **Fernsimulation:** Pflanzen außerhalb der aktiven Zonen werden seltener und in größeren Schritten gerechnet (gleiche Bilanz, gleiche Formeln); einzelne Darstellungsobjekte nur in Sichtweite | Roadmap Muss 9; Leistung |

## 3. Aufgabenliste mit Nachweis

### 3.1 Muss-Punkte (Roadmap Alpha 1.5)
| Nr | Punkt | Status | Nachweis | Paket |
|---|---|---|---|---|
| M1 | Ressourcenmodell: Licht, Wasser, Bodennährstoffe (2 × 2 m), Biomasse, tote Biomasse, Austauschflüsse, dokumentiert | **erledigt** (AP1) | `docs/ecology.md` Abschnitt 2; `_t02_resource_model` (6 Prüfungen) | AP1 |
| M2 | Ablauf: eine Pflanze vollständig, dann ein Pilz, dann alle kompatiblen Arten; Übersicht „importiert / darstellbar / spielbar“ | **erledigt** (AP2, AP3, AP7): 10 von 20 Excel-Arten spielbar, jede andere mit Grund | `_t03`, `_t06`, `_t09_species`; Übersicht `docs/ecology.md` Abschnitt 4a | AP2, AP3, AP7 |
| M3 | Wachstum nach Licht, Wasser, Temperatur, Jahreszeit; Austrieb, Blüte, Frucht, Laubfall, Winterruhe; sichtbare Stufen | **erledigt** (AP2 Modell, AP10 sichtbare Stufen und Phasen) | `_t03_berry_bush`, `_t12_ui`; Bilder `docs/bilder/alpha15_jahreslauf.png`, `alpha15_oberflaeche.png` | AP2, AP10 |
| M4 | Vermehrung: Samen (Fallen, Wind), Keimung; Ausläufer, Sporen | **erledigt** (AP5) | `_t07_reproduction` (9 Prüfungen); `docs/ecology.md` Abschnitt 7 | AP5 |
| M5 | Zersetzung: tote Biomasse → Bodennährstoffe; Pilze auf Substrat | **erledigt** (AP3, AP4) | `_t04_decomposition`, `_t06_fungi`; Bild `docs/bilder/alpha15_pilze.png` | AP3, AP4 |
| M6 | Konkurrenz und Dichte, Verarmung möglich | **erledigt** (AP6) | `_t08_competition` (6 Prüfungen); `docs/ecology.md` Abschnitt 8; Bild `docs/bilder/alpha15_konkurrenz.png` | AP6 |
| M7 | Nahrung an echte Pflanzenteile gebunden, keine Doppelernte, nie zugleich Baumressource | **erledigt** (Strauch AP2, Pilze AP3) | Frucht = Menge der FoodSource (E4); `_t03` A3/M7, `_t05` M2/M7, `_t06` A3/M7 | AP2, AP3 |
| M8 | Wirkstoffe: Heilkraut heilt, Giftpflanze schadet; Lernen aus eigener Erfahrung und Weitergabe | **erledigt** (AP8) | `_t10_effects` (8 Prüfungen); `docs/ecology.md` Abschnitt 6a; Bild `docs/bilder/alpha15_wirkstoffe.png` | AP8 |
| M9 | Fernsimulation mit gleicher Bilanz, deterministisch | **erledigt** (AP9) – Einzelpflanzen in größeren Schritten statt Biomassefelder (E10, begründet) | `_t11_far` (6 Prüfungen); Messung `tools/oekologie_last.gd`; Bild `docs/bilder/alpha15_fernsimulation.png` | AP9 |
| M10 | Oberfläche: Ökosystem-Übersicht, Pflanzeninspektor | **erledigt** (AP10) | `_t12_ui`; Bild `docs/bilder/alpha15_oberflaeche.png` | AP10 |
| M11 | Sandbox-Modus nur ausdrücklich, sichtbar und protokolliert | **erledigt** (AP11) | `_t13_sandbox`; Bild `docs/bilder/alpha15_sandbox.png` | AP11 |

### 3.2 Abnahme (Roadmap Alpha 1.5; Prompt 8 §21, Pflanzen- und Pilzteil)
| Nr | Punkt | Status | Nachweis | Paket |
|---|---|---|---|---|
| A1 | Wachstum verbraucht die definierten Ressourcen; kein Wachstum ohne Ressourcen | **erledigt** | `_t03`: ohne Licht, Wasser, Wärme, Bodenstickstoff kein Zuwachs | AP2 |
| A2 | Pilze brauchen geeignetes Substrat | **erledigt** | `_t06`: ohne Streu keine Fruchtkörper, Myzel schrumpft und verhungert; Fruchtkörper nur bei Feuchte | AP3 |
| A3 | Ernten dupliziert keine Nahrung | **erledigt** | `_t03` A3/M7 (Ernte gebucht, Bilanzen geschlossen) | AP2 |
| A4 | Bilanz über ein Spieljahr | **erledigt** (AP12) | Beobachtungslauf „Lichtung im Jahreslauf“ mit 50 Wesen über 32 Spieltage (`tools/oekologie_jahr.gd`): Abweichung Trockenmasse −2·10⁻¹² kg, Stickstoff −2·10⁻¹⁴ kg, Nahrungsbilanz −5·10⁻¹¹ kg, Konsistenzprüfung ohne Befund; `docs/test_reports/alpha15_jahr_50wesen.*`; Bild `docs/bilder/alpha15_beobachtung.png` | AP12 |
| A5 | Jahreszeitenwirkung | **erledigt** | `_t03` M3/A5, Bild Jahreslauf | AP2 |
| A6 | Verarmung bei Übernutzung | **erledigt** | `_t08`: täglich abgeerntet → kaum Samen, keine Keimlinge; ausgestorbene Fläche bleibt leer | AP6 |
| A7 | Speichern und Laden mitten im Wachstum | **erledigt** (Modell, Welt, Pilze, Samenbank, Fernschritt, Sandbox) | `_t03` A7, `_t05` A7, `_t06`, `_t07`, `_t11` A7, `_t13` | AP2 ff. |
| A8 | Leistung auf großer Karte | **erledigt** (AP12) | `tools/oekologie_grosse_karte.gd` mit 50 Wesen im Takt 1/60 s: „Tal 256 m“ 1.201 Pflanzen (321 nah) – Ökosystem Ø 0,034 ms, höchstens 3,5 ms je Takt (0,3 % der Modulzeit); „Experimentell 512 m“ 4.674 Pflanzen (186 nah) – Ø 0,072 ms, höchstens 13,5 ms (0,3 %); Bilanzen geschlossen. Teuerster Posten bleibt das Wasser (7 bzw. 18 ms). Dazu AP9: 3.000 Pflanzen verteilt höchstens 7,5 ms je Abschnitt. `docs/test_reports/alpha15_grosse_karte_*.txt` | AP12 |
| A9 | „Lichtung“ verhaltensgleich zu Alpha 1.4 (E1) | **erledigt** – nach jedem Arbeitspaket AP0–AP12 gleich | Prüfsummen; `_t02` A9/E1 | nach jedem AP |

### 3.3 Übernommen aus Alpha 1.4 und früher
| Nr | Punkt | Status | Nachweis | Paket |
|---|---|---|---|---|
| Ü1 | 1.3 P1 / 1.4 Ü1: Bevölkerung verhungert ohne nachwachsende Nahrung | **beobachtet, nicht gelöst** – die Nahrung wächst jetzt nach, reicht aber auf „Lichtung im Jahreslauf“ nicht für 50 Wesen: Startnahrung (37 kg) nach rund 3 Spieltagen aufgegessen, alle verhungert bis Tag 5,75 (Frühling); neue Früchte erst ab Sommer, 35 kg Ernteteile im ganzen Jahr. Tragfähigkeit grob 5–6 Wesen. → offener Punkt O6, gelöst in Alpha 1.5.1 (D17) | Beobachtungslauf AP12; Bild `alpha15_beobachtung.png` | AP12 |
| Ü2 | 1.3 P2: Wasserhaushalt der Wesen | offen | – | Kandidat; nur wenn Zeit bleibt |
| Ü3 | 1.3 P5: Beobachtungslauf über ein ganzes Spieljahr | **erledigt** (AP12) | 32 Spieltage mit 50 Wesen, Werte je Vierteltag in `docs/test_reports/alpha15_jahr_50wesen.csv`; Pflanzen 66 → 152 (gekeimt 28, Ausläufer), Streu 239 → 114 kg | AP12 |
| Ü4 | 1.2 O12: Bodentypen Schlamm und Pilzboden (hängen an Feuchte und Bewuchs) | offen | – | AP4 (Anzeige), sonst später |
| Ü5 | 1.4 O1–O5: Tunnel, Grundwasser, Weg freimachen, weitere Erdarbeiten | offen – übernommen | – | → 1.8 und später |
| Ü6 | Nicht verifiziert – Test beim Nutzer: Grafikkarte, Windows-Build, Bedienung von Hand, Ollama | offen | – | bleibt beim Nutzer |

### 3.4 Querschnitt und Lieferung
| Nr | Punkt | Status | Nachweis | Paket |
|---|---|---|---|---|
| Q1 | Prüflinge Format 6 aus **unverändertem** Alpha-1.4-Code mit Ladeprüfung | **erledigt** | Abschnitt 1, `_t01_fixtures_alpha14` | AP0 |
| Q2 | Prüfsummen „Lichtung“ nach jedem Arbeitspaket | **erledigt** – gleich nach jedem Arbeitspaket | `/home/claude/skripte/lichtung_pruefsummen.sh` | laufend |
| Q3 | Vollständige Tests 4.7.2 und 4.5, Szenenstarts, Python-Tests bei der Lieferung | **erledigt** | 4.7.2 1.162/1.162 (1.848,0 s), 4.5 1.162/1.162 (1.862,4 s); Szenenstarts 10/10 ohne Fehler; Python 39/39 (`docs/test_results.md`) | AP12 |
| Q4 | Versionsvergleich gegen `version/alpha-1.4`, jede Entfernung begründet | **erledigt** – nichts entfernt (keine Datei, Klasse, Funktion, Testprüfung oder Konfigurationsschlüssel) | `reports/versionsvergleiche/versionsvergleich_alpha-1.4_zu_alpha-1.5.md` | AP12 |
| Q5 | Definitionsfingerabdruck `alpha-1.5` | **erledigt** (ausgeliefert eingetragen; `ecology.json` gehört zu den Definitionen) | `SaveSchema.SHIPPED_DEFINITIONS` | laufend |
| Q6 | Neues Fachdokument `docs/ecology.md` (Ressourcen, Wachstum, Vermehrung, Zersetzung, Konkurrenz, Grenzen) | **erledigt** | `docs/ecology.md` | ab AP1 |
| Q7 | Doku: README, CHANGELOG, HANDOVER, Roadmap, `docs/test_results.md`, `docs/architecture.md`, `docs/save_format.md` | **erledigt** | dazu `docs/implementation_status.md`, Spielstatus der Excel-Pflanzen und -Nahrung | AP12 |
| Q8 | Leitlinie nachziehen (+13 laut Alpha-Plan) | **erledigt mit Abweichung:** A 133 → 139 (+6: Zersetzen, Wirkstoffe nutzen, wilde Pflanzen); Samen (noch kein Gegenstand der Wesen) → 1.11, Harz/Pech (keine Bäume, Pech braucht Feuer) → 1.10 | `docs/leitlinie.md`, Änderungsprotokoll der Roadmap | AP12 |
| Q9 | ZIP, Windows-Build, ein Bild je Abschnitt (D11); **Übergabedatei** an den Nutzer (D14 d) | **erledigt** – Bilder je Arbeitspaket (`docs/bilder/alpha15_*.png`), ZIP und Windows-Build, Übergabe-Prompt `docs/UEBERGABE_alpha_1_5.md` | – | laufend, AP12 |

## 4. Arbeitspakete
| AP | Inhalt | braucht | Status | Bemerkung |
|---|---|---|---|---|
| AP0 | Bestandsprüfung, Prüflinge aus 1.4, Prüfdatei `tests/test_ecology.gd`, Plan | – | **erledigt** (20.12.2026) | Chat |
| AP1 | **Ressourcenmodell** (M1): Profil je Karte, Bodenraster (Nährstoff, Streu), Artentabelle, Modul `ecology.plants`, Buchung, Spielstand | AP0 | **erledigt** (20.12.2026) | zusammen mit AP2 und AP4 |
| AP2 | **Eine Pflanze vollständig** (M2, M3, M7, A1, A3, A5): Beerenstrauch mit Biomasse, Jahreslauf, Frucht als Nahrungsquelle, Schaden und Tod | AP1 | **erledigt** (20.12.2026) | sichtbare Stufen mit AP10 erledigt |
| AP3 | **Pilze** (M2, M5, A2): Myzel aus Streu, Fruchtkörper als Nahrung | AP2 | **erledigt** (20.12.2026) | beide Pilzarten |
| AP4 | **Zersetzung** (M5): Streu → Nährstoff + gebuchter Austausch | AP1 | **erledigt** (20.12.2026) | vorgezogen, gehört zum Ressourcenmodell |
| AP5 | **Vermehrung** (M4): Samenbank, Verbreitung, Keimung, Ausläufer, Sporen | AP2 | **erledigt** (20.12.2026) | Ausläufer als Mechanismus (Beerenstrauch ohne) |
| AP6 | **Konkurrenz und Dichte** (M6, A6): Licht, Nährstoff, Platz; Verarmung | AP5 | **erledigt** (20.12.2026) | – |
| AP7 | **Weitere Arten** (M2): Artentabelle für alle kompatiblen Excel-Arten, Übersicht importiert/darstellbar/spielbar | AP6 | **erledigt** (20.12.2026) | Gras, Kräuter, Himbeerstrauch |
| AP8 | **Wirkstoffe** (M8): Heilkraut, Giftpflanze, Lernen | AP7 | **erledigt** (20.12.2026) | dazu Pilz rot teils giftig |
| AP9 | **Fernsimulation** (M9) | AP7 | **erledigt** (20.12.2026) | dazu verteilte Schritte (60 Abschnitte je Stunde) |
| AP10 | **Oberfläche** (M10): Übersicht, Pflanzeninspektor, sichtbare Stufen | AP2 | **erledigt** (20.12.2026) | `_t12_ui` 10/10, Bild `alpha15_oberflaeche.png` |
| AP11 | **Sandbox** (M11) | AP7 | **erledigt** (20.12.2026) | `_t13_sandbox` 13/13, Bild `alpha15_sandbox.png` |
| AP12 | **Abnahme und Lieferung** (A4, A8, Ü1, Ü3; Q3–Q9): Jahreslauf, Leistung, Tests, Doku, ZIP, Übergabedatei | alle | **erledigt** (20.12.2026) | Ü1 nicht gelöst (O6) |

## 5. Vergleichsläufe „Lichtung“ (E1)
Sollwerte unverändert aus Plan 1.3 Abschnitt 5 (`tools/state_hash.gd -- 120 spiel|werkstatt|kette`): `8a47aa1594d43d4b77048e00`, `dfcaaad48d16ffd95d1ff9b5`, `590346b6a35bfeae34110cce`. Geprüft nach AP0.

## 6. Bestätigte und neue Entscheidungen (AP1, AP2, AP4)
| Nr | Entscheidung | Grund |
|---|---|---|
| E1 | bestätigt: Profil in der Kartenvorlage (`ecology_profile`, Vorgabe `statisch`); Lichtung und Prüfkarte statisch, alle anderen Karten Kreislauf. Abschnitt im Profil statisch = nur `{"eco_profile": "statisch"}` | Prüfsummen „Lichtung“ gleich; Spielstände 1.4 der Kreislauf-Karten laden statisch |
| E2 | bestätigt; Stickstoff der Pflanze als eigener Vorrat je Pflanze (nicht aus festen Gehalten berechnet), Frucht-N hängt fest an der Fruchtmasse | nur so sind Aufnahme, Laubfall mit Rückverlagerung und Tod exakt buchbar |
| E3 | bestätigt; „Winterruhe“ ist ein Zustand der Anzeige (`dormant`), die Lebensstufe bleibt (jung/reif) | ein Strauch ist im Winter weiter reif; nach dem Winter treibt er aus derselben Stufe aus |
| E4 | bestätigt; die Ernte wird beim nächsten Pflanzenschritt aus der Abnahme der Menge gebucht – kein Eingriff in die Handlungen der Wesen. Reservierte Frucht fällt nicht ab | eine Zahl, ein Weg der Entnahme wie bis 1.4 |
| E11 | **Biotag:** Raten gelten je Biotag; ein Spieltag = 365 / (Tage je Spieljahr) Biotage | ein Spieljahr ist ein Wachstumsjahr, wie bei den Jahresmengen des Wasserkreislaufs |
| E12 | **Startzustand:** Sträucher starten reif mit Streuung ±25 %, Blätter nach der Jahreszeit des Spielbeginns (Frühling 30 %) | ein Spiel im Frühling beginnt nicht mit vollem Laub |
| E13 | **Zersetzung vorgezogen** (AP4 zusammen mit AP1): ohne Abbau wüchse die Streu nur an, die Stickstoffbilanz hätte keinen Rückweg | Ressourcenmodell ist erst mit dem Rückweg vollständig |
| E6 | bestätigt (AP3): Pilz = Datensatz mit Myzel (Teil „Wurzel“), ortsfest, Myzel durchzieht 3 × 3 Rasterzellen; Pilzatmung als eigener Posten der Bilanz | ein Myzel nur in seiner 2-m-Zelle hätte die Streu in einem Spieltag aufgezehrt; eigener Posten hält Pflanzenatmung und Pilzatmung auseinander |
| E7 | bestätigt (AP5): Samenbank Art → kg je Rasterzelle (Anzahl = Masse / Samenmasse); Sporen in derselben Bank; Verbreitung durch Fallen ohne Zufall, durch Wind mit eigenem Zufallsstrom; Ausfuhr über den Kartenrand gebucht | tausende Samen als Einzeldinge wären zu teuer; Masse und Stickstoff bleiben exakt |
| E15 | **Nahrungsquelle erst mit der ersten Frucht** einer neuen Pflanze; tote Pflanzen ohne Frucht verlassen die Liste, ihre Nahrungsquelle bleibt mit Menge 0 | keine leeren Nahrungsquellen für Keimlinge (Wahrnehmung geht über alle Quellen); Verweise der Wesen bleiben gültig |
| E16 | **Platz statt Höchstzahl:** je Art ein ausgewachsener Platzbedarf (`space_m2`); gekeimt wird nur, wo Platz für eine ausgewachsene Pflanze bleibt. Licht: Beer-Lambert innerhalb der Rasterzelle nach Höhe; Stickstoff: Reihenfolge nach Wurzelmasse | ersetzt das vorläufige `max_per_cell` aus AP5; verschiedene Arten (AP7) teilen sich eine Zelle nach ihrer Größe |
| E17 | **Ernteteil statt Frucht allein:** essbare Blätter und Knollen sind wie die Frucht ein eigener Teil der Pflanze (die Menge der Nahrungsquelle); Kräuter und Gräser als Form ohne Holz (`herb`); Arten ohne Weltmodell (Bäume, Moose, Wasserpflanzen) importiert, nicht spielbar, mit Grund | Muss 7 (Nahrung an Früchte, Knollen, Blätter, Pilze gebunden) mit einem Mechanismus; keine unsichtbaren Arten |
| E18 | **Standorte des Generators → Arten** beim neuen Spiel (Kreislauf): Sträucher im Wald werden Himbeersträucher, ein fester Anteil der Gräser Klee/Heilkraut/Wurzelknolle, der Farne im Wald Giftpflanzen | ohne Änderung am Kartengenerator (Prüfsummen und Prüflinge bleiben) |
| E19 | **Wirkstoffe nur im Kreislauf;** Lernen über das vorhandene Überzeugungsmodell (eigene Erfahrung 1, Zusehen 0,5, Hörensagen 0,35 × Vertrauen); Nahrungswahl meidet bzw. bevorzugt nach Überzeugung | „Lichtung“ bleibt gleich (Pilz rot wäre dort sonst giftig); keine neue Lernmaschine, sondern dieselben Wege wie bei Nahrungsorten und Vermutungen |
| E10 | bestätigt (AP9) mit Abweichung von der Roadmap: fern **keine Biomassefelder**, sondern dieselben Einzelpflanzen alle 6 Stunden in einem Schritt (gleiche Formeln, Licht als Stundenmittel); Nahbereich 40 m um lebende Wesen, im Spielstand. Dazu **verteilte Schritte**: 60 Abschnitte je Stunde, Pflanzen nach ID, Boden in Zeilenstreifen | Felder hätten beim Annähern Einzelpflanzen erfinden müssen (Masse und Lage); so bleibt jede Pflanze dieselbe, und die Rechenzeit sinkt fern auf ein Sechstel. Ohne Verteilung gäbe es zur vollen Stunde einen Rechenschritt von über 50 ms bei 3.000 Pflanzen |
| E14 | **Speichern und Laden:** gleich bis auf Rundung (relativ 10⁻¹²) – Godot liest 17-stellige JSON-Zahlen nicht immer bitgenau zurück | gleiche Regel wie Wasserkreislauf und Gelände; Raster bleiben bitgenau (Base64) |

## 7. Offene Punkte
| Nr | Punkt | Stand |
|---|---|---|
| O1 | Fruchtmenge im Spiel: ein Strauch bildet im Jahreslauf der „Lichtung im Jahreslauf“ rund 0,4 kg Beeren (frisch), die Dürre im Frühsommer bremst | **beantwortet (AP12): reicht nicht für 50 Wesen** – siehe O6 |
| O2 | Die Startbeeren (0,6–1,0 kg je Strauch aus dem Generator) fallen im Frühling nach und nach ab | beobachtet: mit 50 Wesen in drei Tagen aufgegessen, bevor viel abfällt |
| O3 | Die Startpilze (0,5–1,0 kg Fruchtkörper je Pilz) zerfallen in den ersten zwei, drei Spieltagen; neue Fruchtkörper vor allem im Spätsommer und Herbst | beobachtet: mit 50 Wesen gegessen statt zerfallen; neue Fruchtkörper ab Sommer |
| O4 | Die Streu der „Lichtung im Jahreslauf“ nahm im ersten Jahr ab (256 → 130 kg), weil nur Sträucher Laub lieferten | weiter so (239 → 114 kg im Beobachtungslauf): die Startstreu ist höher als das, was die Pflanzen in einem Jahr nachliefern; Gleichgewicht stellt sich erst über mehrere Jahre ein (nicht beobachtet) |
| O5 | Gräser und Kräuter breiten sich über Samen und Ausläufer bis an die Platzgrenze aus (Gras 1 m², Kraut 0,8 m² je Pflanze); auf großen Karten werden es viele Datensätze | gemessen mit 4.674 Pflanzen (512 m): Ø 0,072 ms je Takt; eine voll bewachsene große Karte nach mehreren Spieljahren ist nicht gemessen (Vorlauf zu teuer in der Arbeitsumgebung) |
| O6 | **Tragfähigkeit:** Auf „Lichtung im Jahreslauf“ (32 × 32 m) bilden die Pflanzen rund 35 kg Ernteteile im Jahr, 50 Wesen brauchen rund 300 kg. Dazu die Lücke im Frühling (erste Früchte im Sommer). Möglichkeiten: (a) Erträge anheben (Spielwerte in `ecology.json`, als Annahme gekennzeichnet), (b) weniger Wesen je Fläche bzw. größere Karten, (c) Energiebedarf der Wesen senken oder ihre Photosynthese stärken, (d) Vorräte und Haltbarmachen (1.11), (e) Bevölkerung passt sich mit Nachwuchs an (1.6) | **entschieden (D17, 20.12.2026):** wird als Alpha 1.5.1 gelöst – essbare Wildpflanzen fürs Frühjahr (Wildgetreide, Wildkohl, frühe Kräuter), Fischen, Sammeln und Lagern; erst danach Spielwerte; dazu **D18**: neue Spiele beginnen mit 10 Wesen (umgesetzt mit 1.5.1) |
| O8 | Speichern vor dem ersten gerechneten Abschnitt (in der ersten Spielminute) schreibt einen leeren Nahbereich; Godot meldet dabei „Condition ret.is_empty()“ aus `Marshalls.raw_to_base64` in der Konsole (seit AP9, ohne Folgen: der Spielstand lädt und rechnet gleich weiter, alle Prüfungen bestehen) | in der Lieferung bekannt, nicht mehr geändert (der Lieferlauf war schon gestartet); Abhilfe in der nächsten Version: leeren Nahbereich als "" schreiben und beim Laden so lesen |
| O7 | Einmalige Spitze von rund 6 s im Modul `actions` beim ersten Messlauf auf „Tal 256 m“ (nicht Ökosystem); im zweiten Lauf (512 m) 0,6 s | beobachtet, Ursache nicht untersucht → Leistung 1.21 |
