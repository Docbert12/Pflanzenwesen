# Plan Alpha 1.5.1 – Nahrung reicht (Nachbesserung, D17)

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.5.1“ (Bausteine 1–4, Abnahme), Entscheidung **D17** des Nutzers
vom 20.12.2026 („wir müssen das mit dem Verhungern lösen – Fischen? Nahrung sammeln wie Gras, Kohl …“), Übergabe-Prompt
`docs/UEBERGABE_alpha_1_5.md` (Prompt A, Auftrag 1). Dazu **D20** (zuerst als D18 eingetragen) vom 20.12.2026, 18:40: „mach jetzt alle Updates bis 1.20“ –
nach 1.5.1 folgen 1.6 … 1.20 der Reihe nach im Chat.
**Ziel:** Die 50 Wesen verhungern nicht mehr. Befund aus 1.5 (Plan 1.5, O6): Auf „Lichtung im Jahreslauf“ bilden die
Pflanzen rund 35 kg Ernteteile im Jahr, 50 Wesen brauchen rund 300–380 kg; die Startnahrung ist nach 3 Spieltagen
aufgegessen, im Frühling wächst keine Frucht nach, bis Tag 6 sind alle verhungert.
**Beginn:** 20.12.2026 im Chat (D11). **Arbeitszweig:** `wip/alpha-1.5.1`. **Lieferung:** `main` und `version/alpha-1.5.1`,
danach Übergabedatei und weiter mit Alpha 1.6.

**Nicht in 1.5.1:** Tiere an Land, Jagd (1.9); Ackerbau, Säen, Haltbarmachen durch Trocknen/Räuchern (1.11, Feuer 1.10);
gemeinsames Bauen von Speichern (1.12); Nachwuchs (1.6).

## 1. Bestandsprüfung
Ausgangsstand ist **Alpha 1.5** (Commit `651918f`, Zweig `version/alpha-1.5`; `main` mit Nachtrag `9c27726`).

| Punkt | Befund | Quelle |
|---|---|---|
| Ausgangstests | Lieferläufe von Alpha 1.5 am selben Tag: **1.162/1.162** auf Godot 4.7.2 (1.848,0 s) und 4.5 (1.862,4 s); Szenen 10/10; Python 39/39 | `docs/test_results.md` |
| Prüflinge Format 6 aus Alpha 1.5 | in AP0 aus **unverändertem** Spielcode erzeugt (20.12.2026, 18:43): `tests/fixtures/save_v6_alpha15.json` (Lichtung, 90 s, Göttermenü-Material), `…_jahreslauf.json` (Lichtung im Jahreslauf, 60 s, Profil „kreislauf“ mitten im Wachstum), `…_landschaft.json` (Weite Landschaft, 60 s, Blockeingriffe, laufender Erdwall), `…_insel.json` (Insel, 60 s) | AP0 |
| Prüfsummen „Lichtung“ | gleich den Sollwerten aus Plan 1.3 Abschnitt 5 (AP0, 18:47): Spiel `8a47aa1594d43d4b77048e00`, Testwerkstatt `dfcaaad48d16ffd95d1ff9b5`, Werkzeugkette `590346b6a35bfeae34110cce` | `tools/state_hash.gd` |
| Nahrungsweg | `FoodSource` = Menge eines Ernteteils einer Pflanze (E4/E17 aus 1.5); Wesen sehen Quellen im Umkreis von 10 m (`Perception.scan`), wählen die nächste (`BasicBehavior.choose_food`), essen über `pick_up`/`eat` (`ActionExecutor`); getragene Portionen sind `FoodItem` | `scripts/ecology/`, `scripts/agents/` |
| Bedarf | gemessen im Beobachtungslauf 1.5: 50 Wesen essen rund 12 kg Beeren (Energie 45 kJ/kg) je Spieltag, solange Nahrung da ist, d. h. etwa 430 kJ verdaute Energie je Spieltag für alle; nach dem Ende der Nahrung sterben die Wesen binnen 0,5–1,5 Spieltagen | `docs/test_reports/alpha15_jahr_50wesen.csv` |
| Pflanzendecke „Lichtung im Jahreslauf“ | nur 27 Sträucher und 39 Pilze an den Standorten des Generators `lichtung_v0`; **keine Kräuter und Gräser** – der Generator setzt auf der Lichtung keine Gras-Standorte. Gebunden im ganzen Jahr 47,8 kg Trockenmasse auf rund 1.000 m² (0,05 kg/m²) | Bericht 1.5, `spot_species` |
| Excel-Nahrung | nur N001 Beeren, N002 Pilz, N003 Wasser, N004 Blätter, N005 Wurzel – kein Getreide, kein Kohl, kein Fisch | `data/generated/excel/food.json` |
| Gewässer | „Lichtung“ hat einen See (Wasserspiegel aus `world.generated["water"]`), Landschaftskarten Seen und Bäche, Insel das Meer; Fische gibt es nicht | `water_module.gd`, `hydrology_system.gd` |
| Lager | Prompt 6B: Lager (`scripts/settlement/`) für Materialstücke, angelegt von Wesen in der Kette „lagern“; Nahrung wird nicht gelagert | `docs/work_chains.md` |

## 2. Entscheidungen (mit Grund)
Vorläufig – jede Entscheidung wird mit ihrem Arbeitspaket bestätigt oder mit Grund geändert.

| Nr | Entscheidung | Grund |
|---|---|---|
| F1 | **Die „Lichtung“ bleibt der Gleichheitsnachweis.** Alles Neue wirkt nur im Ökosystem-Profil „kreislauf“; im Profil „statisch“ tun die neuen Teile nichts und schreiben nichts in den Spielstand | Prüfsummen „Lichtung“ (Plan 1.3 Abschnitt 5) |
| F2 | **Eigene Arten und eigene Nahrung** (keine Excel-Einträge) stehen in `data/config/ecology.json` mit `"own": true`, Namen und `_note`; die Datei trägt weiter `"unverified": true`. Eigene Nahrung (`foods`) mit Nährwert und Wassergehalt als **Annahme** (Größenordnung aus gängigen Nährwerttabellen, auf die Beeren der Excel bezogen). Die Original-Excel bleibt unverändert | Regeln „Original-Excel nie ändern“, „Quellen nie erfinden“ |
| F3 | **Wildbestand beim neuen Spiel:** Karten mit Profil „kreislauf“ bekommen neben den Standorten des Generators einen Wildbestand essbarer Kräuter und Gräser je Biom (Dichte je m² Land, fest aus dem Startwert der Welt, nur wo Platz ist), gebucht im Anfangsbestand wie die Standort-Pflanzen. Auf den Landschaftskarten werden zusätzlich Anteile der Gras-Standorte über `spot_species` zu den neuen Arten | Die Lichtung hat keine Gras-Standorte; Generator und Prüfsummen bleiben unverändert |
| F4 | **Fische als gebuchter Bestand je Gewässer** (Modul `ecology.fish`): Biomasse je zusammenhängendem Gewässer, Zuwachs logistisch aus der (nicht einzeln modellierten) Produktion des Gewässers – als Zufuhr gebucht –, natürlicher Tod, Fang; keine heimliche Wiederherstellung (ein leergefischtes Gewässer erholt sich nur aus dem Restbestand) | D17 (b); vorgezogener kleiner Teil von 1.9 |
| F5 | **Fang über die vorhandenen Wege:** neue Handlung `fish` (am Ufer bzw. im flachen Wasser) in `ActionDefinition`/`ActionExecutor`, Option im `DecisionSystem`; ein Fang wird eine getragene Portion (`FoodItem`), die Nahrungsbilanz bekommt den Posten „gefangen“ | Regel „ein Entscheider, eine Handlungsausführung“ |
| F6 | **Vorrat in Lagern:** Nahrung wird als `FoodItem` in ein Lager getragen und dort abgelegt; im Lager verdirbt sie je Nahrungsart (Posten „verdorben“ der Nahrungsbilanz); Wesen kennen ihre Lager und gehen bei Hunger dorthin | D17 (c); vorgezogener Teil von 1.11/1.12; vorhandenes Lager aus 6B erweitern statt ein zweites System |
| F7 | **Spielwerte erst danach** (D17 d): Erträge oder Bedarf werden nur geändert, wenn die Bausteine a)–c) die Abnahme nicht erreichen; jede Änderung mit Grund im Plan und als Annahme gekennzeichnet | D17 |
| F8 | **Format 6 bleibt;** neue optionale Abschnitte (Fische, Vorrat) und neue Schlüssel nur im Profil „kreislauf“; Spielstände aus 1.5 laden ohne Migration | wie 1.2–1.5 |
| F9 | **Startbevölkerung an die Tragfähigkeit gekoppelt** (Baustein 4): Tragfähigkeit = gemessenes Nahrungsangebot der Karte ÷ Bedarf je Wesen und Jahr (221 kJ aus dem gemessenen Energiehaushalt); Startbevölkerung = min(`initial_population`, Tragfähigkeit). Nur Profil „kreislauf“, nur Karten mit Messung (`ecology.json → carrying`); Ereignis `carrying_capacity` | Roadmap 1.5.1 Baustein 4; Prompt 7 §18.1 „genau 50“ bleibt, wo die Karte 50 trägt. „Lichtung im Jahreslauf“ ist die einzige kleine Karte im Profil „kreislauf“ (32 × 32 m; alle anderen ab 144 × 144 m) und trägt nach der Messung 76 Wesen → 50 |

## 3. Aufgabenliste mit Nachweis

### 3.1 Bausteine (Roadmap Alpha 1.5.1)
| Nr | Punkt | Status | Nachweis | Paket |
|---|---|---|---|---|
| B1 | Mehr essbare Wildpflanzen, besonders fürs Frühjahr: Wildgetreide (Gras mit essbaren Samen), Wildkohl (Blätter fast das ganze Jahr), frühe Kräuter – über „Ernteteil = Nahrungsquelle“, Werte als Annahme, Platz über `spot_species` und Wildbestand | **erledigt** | `tests/test_food_supply.gd` B1 (6 Prüfungen: eigene Arten gültig, Fehler erkannt, Wildbestand fest aus dem Startwert, Frühkraut treibt im Frühling, Wildkohl winterhart, „Lichtung“ ohne Wildbestand), Lauf 21.12.2026 39/39 | AP1 |
| B2 | Fischen: Fische als gebuchter Bestand je Gewässer (Biomasse, Vermehrung, Tod, keine heimliche Wiederherstellung), Fang am Ufer über DecisionSystem und ActionExecutor | **erledigt** | `tests/test_food_supply.gd` B2 (6 Prüfungen: Gewässer mit Bestand, logistisches Wachstum mit gebuchtem Tod, Fang aus dem Bestand, Abweisung, Option im DecisionSystem, Speichern/Laden) | AP2 |
| B3 | Nahrung sammeln und lagern: Vorrat im Sommer und Herbst in Lager tragen, im Winter und Frühling daraus essen; Verderb einfach und gebucht | **erledigt** | `tests/test_food_supply.gd` B3 (7 Prüfungen: Vorratsplatz, Option „Vorrat anlegen“, Einlagern, Verderb je Biotag, „fetch_store“ im Winter/Frühling, Speichern/Laden) | AP3 |
| B4 | Spielwerte (Erträge, Energiebedarf) nur begründet anpassen; Startbevölkerung kleiner Karten an die Tragfähigkeit koppeln | **erledigt** | Spielwerte mit Grund in `docs/ecology.md` 4b (vier Jahresläufe); `tests/test_food_supply.gd` B4 (Kräfte sparen, Tragfähigkeit 20,5 → 20 Wesen, „Lichtung im Jahreslauf“ 20.680 kJ trägt 93 → Start 50) | AP4 |

### 3.2 Abnahme
| Nr | Punkt | Status | Nachweis | Paket |
|---|---|---|---|---|
| A1 | 50 Wesen überleben ein ganzes Spieljahr (32 Spieltage) auf „Lichtung im Jahreslauf“ (Beobachtungslauf `tools/oekologie_jahr.gd`, Wesen-Spalten) | **erledigt** | `docs/test_reports/alpha151_jahr_lichtung.csv`: 50 von 50 Wesen leben am Tag 32, mittlerer Hunger 0,43–0,55; gegessen 398 kg (14.140 kJ); Vorrat höchstens 2.092 kJ (Tag 15), am Ende leer, freie Nahrung am Ende 479 kJ – knapp; gefangen 0,36 kg Fisch, verdorben 8,0 kg. Fortgesetzt an Tag 14 | AP4 |
| A2 | 50 Wesen überleben ein ganzes Spieljahr auf einer Landschaftskarte | **erledigt** | `docs/test_reports/alpha151_jahr_seenland.csv`: 50 von 50 Wesen leben am Tag 32, mittlerer Hunger 0,43–0,55; gegessen 465 kg (14.787 kJ); Vorrat höchstens 1.943 kJ, am Ende 177 kJ, freie Nahrung am Ende 910 kJ; gefangen 4,0 kg Fisch, verdorben 8,8 kg. Fortgesetzt an Tag 12 und 30 | AP4 |
| A3 | Beide Bilanzen des Ökosystems und die Nahrungsbilanz bleiben geschlossen | **erledigt** | Nahrung −6·10⁻⁹ kg und −1·10⁻⁸ kg, Trockenmasse −7·10⁻¹² und −2·10⁻¹⁰ kg, Stickstoff −2·10⁻¹³ und 4·10⁻¹² kg (Lichtung, Seenland); Konsistenzprüfung ohne Befund, keine Skriptfehler | AP1–AP4 |
| A4 | Keine Nahrung ohne Quelle | **erledigt** | Nahrungsbilanz und Konsistenzprüfung (`audit_all`) am Ende beider Läufe ohne Befund; Prüfungen B1–B3 | AP1–AP4 |
| A5 | Karte „Lichtung“ bitgleich (Prüfsummen nach jedem Arbeitspaket) | **erledigt** | Lieferstand: alle drei Prüfsummen gleich | laufend |
| A6 | Alle Tests auf Godot 4.7.2 und 4.5 | **erledigt** | 1.205/1.205 (3.305,4 s) auf Godot 4.7.2, 1.205/1.205 (3.331,9 s) auf 4.5 | AP5 |
| A7 | Plan 1.5, O8 behoben (Konsolenmeldung beim Speichern in der ersten Spielminute) | **erledigt** | `tests/test_food_supply.gd` A7 (leerer Nahbereich als "", keine Meldung) | AP4 |

### 3.3 Übernommen aus Alpha 1.5 und früher
| Nr | Punkt | Status | Nachweis | Paket |
|---|---|---|---|---|
| Ü1 | 1.5 O6: Tragfähigkeit | → B1–B4, A1–A2 | – | AP1–AP4 |
| Ü2 | 1.5 O8: Konsolenmeldung beim Speichern in der ersten Spielminute | → A7 | – | AP4 |
| Ü3 | 1.5 O4/O5: mehrere Spieljahre nicht beobachtet; voll bewachsene große Karte nicht gemessen | offen – übernommen | – | 1.6 (Beobachtungslauf über 2 Spieljahre ist dort Abnahme) |
| Ü4 | 1.5 O7: Spitze im Modul `actions` auf „Tal 256 m“ | offen – übernommen | – | → 1.21 |
| Ü5 | 1.3 P2: Wasserhaushalt der Wesen; 1.2 O12: Bodentypen Schlamm/Pilzboden; 1.4 O1–O5: Tunnel, Grundwasser, Erdarbeiten | offen – übernommen | – | später (Roadmap) |
| Ü6 | Nicht verifiziert – Test beim Nutzer: Grafikkarte, Windows-Build, Bedienung von Hand, echtes Ollama | offen | – | bleibt beim Nutzer |

### 3.4 Querschnitt und Lieferung
| Nr | Punkt | Status | Nachweis | Paket |
|---|---|---|---|---|
| Q1 | Prüflinge Format 6 aus **unverändertem** Alpha-1.5-Code mit Ladeprüfung | **erledigt** (Prüflinge AP0; Ladeprüfung `_t01_fixtures_alpha15`) | Abschnitt 1, `tests/test_food_supply.gd` | AP0 |
| Q2 | Prüfsummen „Lichtung“ nach jedem Arbeitspaket | **erledigt** | gleich, zuletzt am Lieferstand | laufend |
| Q3 | Vollständige Tests 4.7.2 und 4.5, Szenenstarts, Python-Tests bei der Lieferung | **erledigt** | 1.205/1.205 (3.305,4 s) auf Godot 4.7.2, 1.205/1.205 (3.331,9 s) auf 4.5; Szenen 10/10; Python 40/40 | AP5 |
| Q4 | Versionsvergleich gegen `version/alpha-1.5`, jede Entfernung begründet | **erledigt** | `reports/versionsvergleiche/versionsvergleich_alpha-1.5_zu_alpha-1.5.1.md` | AP5 |
| Q5 | Definitionsfingerabdruck `alpha-1.5.1` | **erledigt** | `0496893f…`, geprüft mit Prüflingen in 1.6 | laufend |
| Q6 | Fachdokument `docs/ecology.md` ergänzt | **erledigt** | Abschnitte 4b, 11–14 | AP1–AP4 |
| Q7 | Doku | **erledigt** | README, CHANGELOG, HANDOVER, Roadmap, test_results, architecture, save_format, implementation_status | AP5 |
| Q8 | Leitlinie nachziehen (Fischen, Sammeln, Vorrat) | **erledigt** | keine Änderung des Spielstands: „Sammeln“ ist seit 0.6.1 A, Fischen und Vorrat stehen dort nicht als eigene Grundlage (Vorrat gehört zu „Siedlung“, 1.12) | AP5 |
| Q9 | ZIP, Windows-Build, ein Bild je Arbeitspaket (D11), Übergabedatei | **erledigt** | Windows-Build unter Windows **nicht verifiziert** | AP5 |

## 4. Arbeitspakete
| AP | Inhalt | braucht | Status | Bemerkung |
|---|---|---|---|---|
| AP0 | Bestandsprüfung, D20 (zuerst D18) in die Roadmap, Prüflinge aus 1.5, Prüfdatei `tests/test_food_supply.gd`, Plan | – | **erledigt** (20.12.2026) | Chat |
| AP1 | **Essbare Wildpflanzen** (B1): eigene Arten und Nahrung, Wildbestand, `spot_species`, Austrieb aus der Reserve in den Ernteteil (frühe Kräuter) | AP0 | **erledigt** (21.12.2026) | B1-Prüfungen grün |
| AP2 | **Fischen** (B2): Modul `ecology.fish`, Handlung `fish`, Option, Nahrungsbilanz „gefangen“ | AP0 | **erledigt** (21.12.2026) | B2-Prüfungen grün |
| AP3 | **Sammeln und Lagern** (B3): Vorratsoption, Lager für Nahrung, Verderb, Essen aus dem Vorrat | AP2 | **erledigt** (21.12.2026) | B3-Prüfungen grün |
| AP4 | **Abnahme** (A1–A4, A7, B4) | AP1–AP3 | **erledigt** (23.12.2026) | Läufe mit Zwischenstand (`stand=`, `fortsetzen=1`) |
| AP5 | **Lieferung** (Q3–Q9) | alle | **erledigt** (23.12.2026) | – |

## 5. Vergleichsläufe „Lichtung“ (F1)
Sollwerte unverändert aus Plan 1.3 Abschnitt 5 (`tools/state_hash.gd -- 120 spiel|werkstatt|kette`): `8a47aa1594d43d4b77048e00`,
`dfcaaad48d16ffd95d1ff9b5`, `590346b6a35bfeae34110cce`. Geprüft nach AP0 (gleich).

## 6. Offene Punkte
| Nr | Punkt | Stand |
|---|---|---|
| O1 | Beobachtet sind die Läufe mit einem Startwert je Karte und ein Spieljahr; mehrere Jahre folgen in 1.6 | offen → 1.6 |
| O2 | Grafikkarte, Windows-Build, Bedienung von Hand, echtes Ollama | **nicht verifiziert** – Test beim Nutzer |
| O3 | **Zweites Jahr nicht gesichert:** am Winterende ist die Nahrung auf beiden Karten fast aufgebraucht (479 bzw. 910 kJ gegenüber 8.036 kJ am Start der Lichtung); ob 50 Wesen ein zweites Frühjahr überleben, ist nicht gemessen | ab 1.6 Start mit 3 Wesen (D21), Beobachtung über 2 Jahre |
| O4 | Der Stickstoff geernteter Nahrung verlässt den Kreislauf, der Boden verarmt | behoben auf wip/alpha-1.6 (L11) |
| O5 | Rechenzeit: auf Seenland ist das Wasser der teuerste Posten (33.000 aktive Spalten; neben anderen Läufen 45–50 ms je Takt gemessen); Standardkarte 16,1 ms in der ersten Minute auf einem Kern (Alpha 1.5 am selben Rechner 12,3 ms) | → 1.21, Leistung |
| O6 | Fischen trägt kaum bei (4 kg im Jahr bei 568 kg Bestand auf Seenland) | beobachten in 1.9 |
