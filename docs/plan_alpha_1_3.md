# Plan Alpha 1.3 – Zeit, Himmel und Klima

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.3“ (Muss 1–10, Abnahme), Entscheidung D2 (Jahreszeiten, Mond, Sterne), Prompt 8 §5 (Sonnenlicht als Energieeintrag, Austauschflüsse), Zusatz Weltarchitektur §11 (Wasser: keine stille Vernichtung, keine unendliche Erzeugung), Prompt 13 §9 (Zeitbeschleunigung nur geprüft); Wunsch D9 („noch cooler“), Entscheidung D11 (alle Updates nacheinander).
**Ziel:** Die Welt bekommt Jahreslauf, Mond, Sterne und Wetter. Pflanzen und Wesen spüren Licht, Wärme, Kälte und Regen. Die Karte „Lichtung (klein, wie v0.6)“ bleibt verhaltensgleich zu Alpha 1.2.
**Beginn:** 19.12.2026 im Chat (D11). **Arbeitszweig:** `wip/alpha-1.3`. **Lieferung:** nach `docs/AUTOLAUF.md` Abschnitt 5 auf `main` und `version/alpha-1.3`.

**Nicht in 1.3** (Roadmap): Pflanzenwachstum nach Jahreszeit (1.5), Kalender als Aufzeichnung der Wesen (1.16), Navigation nach Sternen (später), Feuer durch Blitz (1.10 – der Blitz ist bis dahin Ereignis mit Licht und Schall).

## 1. Bestandsprüfung
Ausgangsstand ist **Alpha 1.2** (Commit `582a47a`, Zweig `version/alpha-1.2`; `main` = `75633ae` mit Stoppschalter).

| Punkt | Befund | Quelle |
|---|---|---|
| Ausgangstests 4.7.2 | **792/792** (1.641,8 s), 19.12.2026, Arbeitsumgebung mit 2 Kernen – diese Maschine ist rund 1,7-mal langsamer als die der Lieferung von 1.2 (dort 971,7 s) | Lauf vor jeder Änderung |
| Ausgangstests 4.5 | **kein eigener Ausgangslauf.** Der Versuch am 19.12.2026 war ungültig (Schnappschuss nicht angelegt, der Lauf lief dadurch im Arbeitsordner, während dort schon geändert wurde) und wurde abgebrochen und verworfen. Stand vor 1.3 auf 4.5 ist der Lieferlauf von Alpha 1.2: 792/792 (04.12.2026). Der erste Lauf auf 4.5 in 1.3 prüft den Stand nach AP2 (Protokoll). | `docs/test_results.md` (Alpha 1.2), Protokoll |
| Szenenstarts, Python | Szenentests im vollständigen Lauf enthalten (bestanden); `tools/scene_smoke.gd` und Python-Tests: Stand Lieferung 1.2 (8/8, 39/39), erneut bei der Lieferung (Q3) | – |
| Prüfsummen „Lichtung“ | spiel/werkstatt/kette identisch mit Alpha 1.2 (19.12.2026) | `tools/state_hash.gd`, Abschnitt 5 |
| Prüflinge Format 6 aus Alpha 1.2 | fehlten → in AP0 aus unverändertem Spielcode erzeugt: `tests/fixtures/save_v6_alpha12.json` (90 s, 50 Wesen, Göttermenü-Material), `…_werkstatt.json` (laufender Heizversuch, 21,4 s), `…_werkzeugkette.json` (Kette „bauen“ nach 40 s), `…_waldtal.json` (Landschaftskarte „Waldtal“, 60 s, gestreamte Welt). Dafür hat `tools/make_save_fixture.gd` die Angabe `--map=ID` bekommen (nur das Werkzeug, kein Spielcode). | AP0 |

**Am Code geprüft (19.12.2026):**

| Teil | Datei / Klasse | Befund für 1.3 |
|---|---|---|
| Uhr | `scripts/core/simulation_clock.gd` `SimulationClock` | Simulationszeit in Sekunden, fester Schritt; `TIME_SCALE` ist eine Konstante 1,0 – „Zeitbeschleunigung bewusst nicht implementiert“. Zeitraffer (M2) braucht hier eine geprüfte Erweiterung. |
| Tag/Nacht | `scripts/world/day_night_system.gd` `DayNightSystem` | reine Funktion der Simulationszeit, ohne Zustand: Tag 600 s, Start 0,3 (07:12), Licht = max(0, sin(2π(t − 0,25))) – jeden Tag gleich, 12 h hell, Mittag = 1,0. Kein Kalender, keine Breite. `day_number` zählt nur Tage. |
| Aufrufer von Licht/Tageszeit | `LifeModule` (Photosynthese je Wesen), `TimeModule` (Messwerte), `LifeSimulation.summary`, `LivingWorld` (Sonnenrichtung, Kopfzeile), `PopulationPanel` | alle über `ctx.day_night` – **eine** Stelle. Wird sie erweitert, folgen alle Aufrufer ohne Parallelpfad (Leitprinzip 4). |
| Modul Zeit | `scripts/modules/time_module.gd` `TimeModule` (`time.sky`) | ohne Abschnitt, ohne Zustand; im Kommentar schon als künftiges Kalender- und Himmelsmodul vorgesehen. Steht in der exakten Modulliste von `tests/test_modules.gd` (Zeile 98). |
| Photosynthese | `scripts/biology/photosynthesis.gd` | Leistung = 230 W/m² × Blattfläche × Licht (0…1, begrenzt) × Schatten. Licht über 1 wird abgeschnitten (wirkt wie Lichtsättigung). |
| Stoffwechsel | `scripts/biology/metabolism.gd` | Energie- und Nährstoffbilanz je Wesen mit Summen (`totals`); **keine Temperatur, kein Wasserhaushalt** der Wesen. „Hitze erhöht den Wasserbedarf“ (M7) hat heute keinen Träger – siehe E8. |
| Temperatur | `data/settings/simulation.json` (`lab.ambient_temperature_k` 293,15 K) | Umgebungstemperatur gibt es nur im Physiklabor/Testwerkstatt als feste Zahl. Die Welt hat keine Temperatur. |
| Wasser | `scripts/world/water_system.gd`, `scripts/modules/water_module.gd` (`world.water`) | Mengenmodell je Spalte, aktive Spalten, Schritte aus der Simulationszeit (höchstens 10 je Bild). Keine Quelle, kein Regen, keine Verdunstung: Bäche laufen leer (O6 aus 1.2). Wassermenge wird summiert (`total()`), Bilanzprüfung vorhanden. |
| Kartenvorlagen | `scripts/world/map_template.gd`, `data/maps/*.json` | `latitude_deg` (überall 50) und `sea` (überall false) werden gelesen und geprüft, aber nirgends benutzt. Kein Feld für Klima. Acht Vorlagen: `lichtung`, `weite_landschaft`, `waldtal`, `seenland`, `huegelland`, `tal_256`, `experimentell_512`, `pruefkarte_schmal`. |
| Spielstand | `scripts/persistence/save_schema.gd`, `scripts/core/module_registry.gd` | Format 6; ein Modul mit `has_section` und `section_optional` lädt ältere Spielstände mit Startzustand (Hinweis im Ladeprotokoll). Neue Definitionen (`data/config`, `data/maps`) ändern den Fingerabdruck → Eintrag `alpha-1.3` in `SHIPPED_DEFINITIONS`. |
| Wahrnehmung, Überzeugungen | `scripts/agents/perception.gd`, `scripts/mind/` (Beta-Überzeugungen) | Wesen nehmen Objekte und Ereignisse wahr; Tageszeit, Wetter und Himmel bisher nicht. Das Überzeugungsmodell kann Regelmäßigkeiten als Vermutung tragen (M10). |
| Darstellung Himmel | `scripts/world/living_world.gd` (`_update_light`, Zeile ≈ 645; Kopfzeile ≈ 1102) | ein Sonnenlicht mit Drehung aus der Tageszeit; kein Mond, keine Sterne, keine Wolken. Kopfzeile „Tag N · Uhrzeit · Phase · Licht“. |

## 2. Entscheidungen (mit Grund)
| Nr | Entscheidung | Grund |
|---|---|---|
| E1 | **Klimaprofil je Welt; die „Lichtung“ bleibt der Gleichheitsnachweis.** Jede Kartenvorlage nennt ein Klimaprofil (`"climate": {"profile": …}`): `gleichmaessig` = Stand bis 1.2 (jeder Tag gleich, kein Wetter, keine Temperaturwirkung), `jahreslauf` = das Modell von 1.3. „Lichtung (klein, wie v0.6)“ behält `gleichmaessig` und muss dieselben Prüfsummen liefern wie Alpha 1.2 (`tools/state_hash.gd`, Abschnitt 5). Neu: Vorlage **„Lichtung im Jahreslauf“** (gleiches Gelände, Profil `jahreslauf`) – klein und schnell, für Klimatests und für Spieler. Alle Landschaftskarten bekommen `jahreslauf`. Das Profil steht ab 1.3 im Spielstand; **Spielstände aus 1.2 laufen mit `gleichmaessig` weiter** – eine alte Welt bekommt nie unbemerkt ein neues Klima. | Vorgehen wie 1.1/1.2 (Risiko „Umbau bricht Verhalten“): Der Jahreslauf ändert das Licht und damit jede Energiebilanz – ohne festen Vergleichspunkt wäre nicht mehr prüfbar, ob der Einbau alte Systeme verschoben hat. Die 792 vorhandenen Prüfungen laufen fast alle auf der Lichtung und bleiben so in Aussage und Strenge unverändert. Weltarchitektur §15 (alte Welten nicht unbemerkt neu gestalten). Der Nutzer kann die Lichtung jederzeit auf `jahreslauf` stellen lassen. |
| E2 | **Kalender ohne Zustand aus der Simulationszeit:** Spieltag 600 s → Jahreszeit 8 Tage → Jahr 32 Tage (4 Jahreszeiten; ≈ 5,3 h Echtzeit bei 1×). Das Jahr beginnt mit dem **Frühlingsanfang** (Tagundnachtgleiche) – ein neues Spiel startet an Tag 1 des Frühlings im Jahr 1 um 07:12 wie bisher. Alle Werte in `data/config/climate.json` (`calendar`), je Vorlage überschreibbar. | Roadmap Muss 1 und Annahme 13.2. Ohne Zustand heißt: kein Speicherabschnitt für das Datum, Laden ergibt dasselbe Datum wie der ununterbrochene Lauf (wie E15 in 1.2 beim Wasser). Start zur Tagundnachtgleiche: Die ersten Tage entsprechen dem bisherigen Tag (12 h hell). |
| E3 | **Sonne astronomisch, Licht mit Sättigung:** Deklination δ = Achsneigung × sin(2π × Jahresanteil), Sonnenhöhe aus Breite, δ und Stundenwinkel. Licht für die Photosynthese = sin(Sonnenhöhe) / sin(Sättigungshöhe), auf 0…1 begrenzt; **Sättigungshöhe 40°** (`sky.full_light_elevation_deg`). Auf 50° Breite ist die Tagundnachtgleiche damit **genau** der bisherige Tag (12 h, Mittag 1,0, gleiche Kurve). Achsneigung konfigurierbar (`sky.axial_tilt_deg`, Vorgabe 23,44°). | Abnahme „Tageslänge im Winter kürzer als im Sommer (Breite 50°)“. Die vorhandene Balance (230 W/m² bei vollem Licht) wurde am bisherigen Tag eingestellt; sie bleibt als Jahresmitte gültig. Rechnung für 50°: Tageslicht im Sommer ≈ 16,1 h, im Winter ≈ 7,9 h; Tagesenergie im Winter ≈ 30 % des bisherigen Tages. **Risiko:** Vor 1.6 gibt es keinen Nachwuchs – ein harter Winter verkleinert die Bevölkerung dauerhaft. Die Vorgabe der Achsneigung wird deshalb erst nach dem Jahreslauf-Beobachtungslauf (AP7, AP12) festgelegt und im Änderungsprotokoll der Roadmap vermerkt; nichts wird heimlich abgemildert. |
| E4 | **Eine Quelle der Wahrheit:** `DayNightSystem` bleibt die einzige Stelle für Tageszeit und Licht und bekommt Kalender (`GameCalendar`) und Himmelsmodell (`SkyModel`). Alle Aufrufer bleiben. Das Modul `time.sky` bekommt einen **optionalen** Abschnitt (Klimaprofil und Werte dieser Welt). Temperatur, Wetter und Wasserkreislauf kommen in ein neues Modul `world.climate` mit eigenem Zufallsstrom (`ctx.rng_streams`) und optionalem Abschnitt. Format bleibt 6. | Leitprinzip 4; HANDOVER 9 (neue Module nur über `depends_on`, Zufall nur über eigene Ströme, neuer Zustand unter eigenem Schlüssel, `section_optional`). |
| E5 | **Version und Definitionseintrag schon mit AP1:** `project.godot` steht auf `wip/alpha-1.3` ab AP1 auf `alpha-1.3`; `SaveSchema.SHIPPED_DEFINITIONS["alpha-1.3"]` trägt den jeweils aktuellen Fingerabdruck, endgültig bei der Lieferung. Die Einträge älterer Versionen bleiben unverändert. | wie E10 in 1.2: neue Dateien in `data/config` und `data/maps` ändern den Fingerabdruck, die Prüfung „Ausgelieferte Definitionen dieser Version sind eingetragen“ bleibt unverändert streng. |
| E6 | **D9 („noch cooler“) innerhalb von 1.3:** Der Himmel wird sichtbar – Sonnenbahn je Jahreszeit, Mond mit Phasen, Sternenhimmel mit Sternbildern, Wolken und Regen, Kalender in der Kopfzeile. Keine Inhalte späterer Versionen. | Roadmap D9; Zuschnitt bleibt verbindlich. |
| E7 | **Umsetzung:** im Chat begonnen (D11, 19.12.2026), in Arbeitspaketen wie im Dauerlauf (Abschnitt 4): jedes AP mit neuen Prüfungen, vollständigem Lauf auf 4.7.2, Prüfsummen „Lichtung“, Push auf `wip/alpha-1.3`. Ob der stündliche Dauerlauf wieder eingerichtet wird, entscheidet der Nutzer (Frage vom 19.12.2026); die geplante Aufgabe „Pflanzenwesen Dauerlauf“ gibt es im Konto nicht mehr. | D11; `docs/AUTOLAUF.md` Abschnitt 9. |
| E8 | **Wasserbedarf der Wesen:** Der Stoffwechsel hat heute keinen Wasserhaushalt. „Hitze erhöht den Wasserbedarf“ (Muss 7) wird in AP7 am Code entschieden: entweder kleiner Wasserhaushalt je Wesen mit Bilanz (Trinken an Gewässern als Handlung) oder – falls das den Zuschnitt sprengt – Hitze als Mehrverbrauch von Energie, mit Kennzeichnung „Wasserhaushalt offen → 1.5“. | Bestandsprüfung; Roadmap verlangt Bilanzen (Leitprinzip 3). Entscheidung mit Messung, nicht vorab. |

| E9 | **Achsneigung bleibt 23,44°** (Entscheidung aus E3 nach Messung). | Beobachtungsläufe AP7 (`docs/climate.md` Abschnitt 9): Die Bevölkerung verhungert auf der unveränderten „Lichtung“ ohne Jahreszeiten nach vier Spieltagen (alle 50), im Winter mit 23,44° nach acht (49 von 50), mit 12° nach sieben (50). Ursache ist die Nahrung, die nicht nachwächst – nicht der Winter. Ein milderer Winter verlängert das Leben nicht (wärmer = schnellerer Stoffwechsel). Nichts wird abgemildert; der Befund steht in Abschnitt 6 und geht an den Nutzer. |
| E10 | **Hitze wirkt als höherer Verbrauch, nicht als Wasserbedarf** (löst E8 auf). Stoffwechselrate nach der Q10-Regel über die ganze Temperaturspanne; kein neuer Bilanzposten. Der Wasserhaushalt der Wesen bleibt offen. | Der Stoffwechsel hat keinen Wasserhaushalt; ein echter braucht Trinkhandlung, Entscheider-Option, Speicherfelder und Prüfungen – und würde die Prüfsummen der „Lichtung“ ändern, wenn er dort gälte. Sinnvoll zusammen mit dem Bodenwasser in 1.5. Als „teilweise“ in der Aufgabenliste (M7b). |
| E11 | **Kein Eis in 1.3.** | Wassermodell: eine flüssige Schicht je Spalte, kein Phasenmodell; Wassertemperatur ≥ 5 °C auf 50° Breite. Roadmap Muss 7 erlaubt die Kennzeichnung als offen. |

Weitere Entscheidungen werden hier eingetragen (E12 …), jeweils mit Grund.

## 3. Aufgabenliste mit Nachweis
Status: erledigt / teilweise / offen. „Erledigt“ nur mit Nachweis (Testname, Datei, Messwert).

### 3.1 Muss-Punkte (Roadmap Alpha 1.3)
| Nr | Aufgabe | Status | Nachweis | Bemerkung |
|---|---|---|---|---|
| M1a | Kalender aus der Simulationszeit: Spieltag → Jahreszeit → Jahr, Werte konfigurierbar (4 × 8 Tage) | **erledigt** | `TestClimate._t01_calendar` (7 Prüfungen), `GameCalendar`, `data/config/climate.json` | AP1 |
| M1b | Kalenderanzeige für den Spieler | **erledigt** | `TestClimate._t03_new_game` (Datum in Übersicht und Messwerten); Bild `docs/bilder/alpha13_lichtung_im_jahreslauf_fruehling.png` | AP1, AP11; Bedienung von Hand: Test beim Nutzer |
| M2 | Zeitraffer 2×, 5×, 10× – nur für Module mit geprüfter Bilanz; Prüftest je Modul | **erledigt** | `TestClimate._t18_time_lapse` (10× und 5× = gleiche Folge wie einzeln; Konsistenzprüfung jedes Moduls nach Zeitraffer; Rechenbudget; Pause); `tools/scene_smoke.gd` (Szene mit 10×) | AP10. Lösung anders als im Entwurf: keine Freigabe je Modul nötig, weil der Zeitraffer nur mehr unveränderte Schritte je Bild rechnet – kein Modul rechnet anders als bei 1×. |
| M3a | Sonnenstand aus geografischer Breite (Kartenvorlage) und Datum: Tageslänge, Lichtstärke | **erledigt** | `TestClimate._t06_sun` (Tageslänge, Breite, Mittagshöhe, Auf-/Untergang, Lichtkurve), `SkyModel` | AP2 |
| M3b | Photosynthese nutzt das neue Licht; Schattenrichtung | **erledigt** | `TestClimate._t06_sun` (Sonnenrichtung, Darstellung), `_t07_sun_in_game` (Lichtenergie Sommer/Winter: Winter 30 %) | AP2; Schatten auf einer Grafikkarte: Test beim Nutzer |
| M4 | Mond: Umlauf (8 Spieltage), Phasen, Mondlicht in der Nacht (Wahrnehmung) | **erledigt** | `TestClimate._t08_moon` (Modell), `_t16_sky_view` (Mondscheibe), `TestClimate._t17_sky_awareness` (Wesen nehmen die Mondhelligkeit wahr, Helligkeit der Nacht aus Mondlicht) | AP3, AP11, AP8 |
| M5 | Sterne: fester Sternenhimmel je Welt mit Sternbildern, Drehung in der Nacht, Sichtbarkeit nach Jahreszeit | **erledigt** | `TestClimate._t09_stars` (Modell), `_t16_sky_view` (Darstellung: Drehung = Modell, alle Sterne, Linien); Bild `docs/bilder/alpha13_nachthimmel_vollmond.png` | AP3, AP11; Aussehen auf einer Grafikkarte: Test beim Nutzer |
| M6 | Gezeiten nur auf Karten mit Meer (Vorlage „Küste“): Meeresspiegel schwankt mit dem Mond, Modell dokumentiert | **erledigt** (als Karte „Insel“, D13) | `TestClimate._t19_tides` (Modell: Hochwasser bei Neumond mittags und nachts, zwei Hoch- und Niedrigwasser je Mondtag, Spring- und Nipptide, das Hochwasser folgt dem Mond; Insel: Gezeitengebiet, Schwellen, Ebbe und Flut am Strand, Buchung, Navigation, Kosten, im Spiel, Spielstand, Regen); Modell in `docs/climate.md` Abschnitt 13; Bild `docs/bilder/alpha13_insel_ebbe_und_flut.png` | AP9. Abweichung: Karte „Insel“ (Meer ringsum, Wunsch des Nutzers D13) statt Vorlage „Küste“; eine einzelne Küste ist über `coast_side` möglich. Der Strand folgt dem Pegel ohne Verzögerung (Badewanne mit Schwellen). |
| M7a | Temperatur: Tages- und Jahresgang, Höhe, Gewässer, Bodentemperatur | **erledigt** | `TestClimate._t10_temperature` (7 Prüfungen), `_t11_temperature_in_game` (4 Prüfungen); `ClimateModel`, Modul `world.climate` | AP4; Gewässernähe aus der Ausgangslage der Karte (Grenze in `docs/climate.md` Abschnitt 6) |
| M7b | Wirkung auf Wesen: Kälte senkt Stoffwechsel und Wachstum, Hitze erhöht den Wasserbedarf | teilweise | `TestClimate._t15_organisms` (7 Prüfungen): Kälte senkt den Stoffwechsel (Q10), Photosynthese nach Temperatur, im Spiel je Wesen, Energiebilanz geht auf | AP7. **Offen: „Hitze erhöht den Wasserbedarf“** – die Wesen haben keinen Wasserhaushalt; Hitze wirkt nur als höherer Energie- und Nährstoffverbrauch (E10). „Wachstum“ hat noch keinen Träger (1.6). |
| M7c | Eis auf Gewässern im Winter, wenn das Phasenmodell es trägt – sonst als offen kennzeichnen | offen (begründet) | – | AP7: nicht umgesetzt – das Wassermodell kennt nur eine flüssige Schicht je Spalte, die Wassertemperatur fällt nicht unter 5 °C (E11). Roadmap erlaubt „sonst als offen kennzeichnen“. |
| M8a | Wetter: Wolken, Regen, Wind (Richtung, Stärke) | **erledigt** | `TestClimate._t12_weather` (Wetterlagen, Anteile, Stetigkeit, Schrittweite), `_t13_weather_in_game` (Licht unter Wolken, Wettertext); `WeatherSystem` | AP5; 3 Jahre: Regen 804 mm/Jahr, es regnet 24 % der Zeit |
| M8b | Gewitter mit Blitz als Ereignis mit Licht und Schall (zündet erst ab 1.10) | **erledigt** | `TestClimate._t12_weather` (Gewitter nur bei Wärme, Blitze nur im Gewitter), `_t13_weather_in_game` (Ereignis `lightning` mit Ort im Protokoll) | AP5; Blitz zündet nichts (1.10); Wahrnehmung durch Wesen: AP8 |
| M8c | Schnee (optional) | **erledigt** | `TestClimate._t12_weather` (Schneefall bei Frost), `TestClimate._t14_water_cycle` (Schneedecke wächst um den Niederschlag, schmilzt bei Tauwetter in den Boden) | AP5, AP6; sichtbare Schneedecke: AP11 |
| M9 | Wasserkreislauf: Regen → Bodenfeuchte und Gewässer, Verdunstung; Atmosphäre als dokumentierter externer Fluss (Bilanz) | **erledigt** | `TestClimate._t14_water_cycle` (8 Prüfungen): Regen → Boden und Gewässer, Verdunstung, Grundwasser, Schnee und Schmelze, Spielstand; `HydrologySystem` | AP6; Bodenfeuchte wirkt noch auf nichts (Pflanzen: 1.5) |
| M10a | Wesen nehmen Tageszeit, Jahreszeitmerkmale, Mondphase und Wetter wahr | **erledigt** | `TestClimate._t17_sky_awareness` (im Spiel: jedes lebende Wesen nimmt je Spielstunde wahr; Wahrnehmung in Worten); Modul `mind.sky` | AP8. Tageszeit als hell/dämmerig/dunkel, Wetter, Kälte (als Merkmal der Jahreszeit), Mondhelligkeit. Ohne Wirkung auf Entscheidungen; Anzeige im Wesen-Fenster fehlt. |
| M10b | Regelmäßigkeiten können als Vermutung entstehen (Überzeugungsmodell); kein vorgegebenes Kalenderwissen | **erledigt** | `TestClimate._t17_sky_awareness` (4 Vermutungen aus Wahrnehmungsfolgen, Belege und Gegenbelege, Konfidenz ≤ 0,2 nach einem Erlebnis; keine Kalenderdaten in der Aufzeichnung) | AP8 |

### 3.2 Abnahme (Roadmap Alpha 1.3)
| Nr | Aufgabe | Status | Nachweis | Bemerkung |
|---|---|---|---|---|
| A1 | Kalenderrechnung | **erledigt** | `TestClimate._t01_calendar` | AP1 |
| A2 | Tageslänge im Winter kürzer als im Sommer (Breite 50°) | **erledigt** | `TestClimate._t06_sun`: Sommer 16,15 h, Winter 7,85 h, Tagundnachtgleiche 12,00 h | AP2 |
| A3 | Mondphasen periodisch | **erledigt** | `TestClimate._t08_moon`: Periode 8 Spieltage an 200 Zeiten, acht Phasen in Folge | AP3 |
| A4 | Gezeiten nur mit Meer | **erledigt** | `TestClimate._t19_tides` (nur „insel“ hat ein Meer; Karte ohne Meer: kein Gezeitengebiet, nichts im Spielstand, keine Anzeige; Insel ohne Mond: keine Gezeiten) | AP9 |
| A5 | Temperaturkurve plausibel | **erledigt** | `TestClimate._t10_temperature`: Jahresmittel 10,0 °C, Tagesmittel 0…20 °C, wärmste Stunde 15 Uhr, Frost in Winternächten, kein Sprung | AP4 |
| A6 | Regenmenge = Wasserzuwachs (Bilanz) | **erledigt** | `TestClimate._t14_water_cycle`: 75 s Regen ohne Boden, Verdunstung, Grundwasser → Zuwachs der Gewässer = Regenmenge (12 mm × Kartenfläche, 1e-6 m³); Buchungsfehler < 1e-9 m³ in allen Fällen | AP6 |
| A7 | Datum und Wetter im Spielstand | **erledigt** | `TestClimate._t04_save_date` (Profil, Kalender, Himmelswerte), `_t11_temperature_in_game` (Temperaturwerte), `_t12_weather` und `_t13_weather_in_game` (Wetterzustand im Abschnitt; nach dem Laden 40 s wie ununterbrochen) | AP1, AP4, AP5 |
| A8 | Determinismus | teilweise | `TestClimate._t03_new_game`, `_t09_stars`, `_t12_weather`, `_t13_weather_in_game`, `_t14_water_cycle` (zwei gleiche Spiele → gleicher Zustand des Wasserkreislaufs) | erledigt für alles bis AP6; Wirkung auf Wesen folgt in AP7 |
| A9 | Zeitraffer ändert keine Bilanz | **erledigt** | `TestClimate._t18_time_lapse` (Zustand nach 60 s mit 10×/5× bitgleich mit 3.600 Einzelschritten: Wesen, Nahrung, Bilanzen, Wetter, Wasserkreislauf, Wassermenge) | AP10 |
| A10 | Leistung (Takt je Modul; Bildzeiten beim Nutzer) | offen | – | AP12 |
| A11 | „Lichtung“ verhaltensgleich zu Alpha 1.2 (E1) | teilweise | Abschnitt 5: Prüfsummen spiel/werkstatt/kette nach AP1, AP2, AP3 identisch mit Alpha 1.2; `_t06_sun` („gleichmaessig“ bitgleich nach der alten Formel) | wird nach jedem AP wiederholt |

### 3.3 Prompt-Abschnitte
| Nr | Aufgabe | Status | Nachweis | Bemerkung |
|---|---|---|---|---|
| X1 | Prompt 8 §5: Sonnenlicht ist ein Energieeintrag, keine direkte Erzeugung beliebiger Materie | **erledigt** | `TestClimate._t07_sun_in_game`: Energiebilanz jedes Wesens geht auf (Sommer und Winter), aufgenommenes Licht = gebuchte Lichtenergie | AP2 |
| X2 | Prompt 8 §5: atmosphärischer Austausch als externer Stofffluss dokumentiert | **erledigt** | `TestClimate._t14_water_cycle`: Verdunstung und Niederschlag als gebuchte Flüsse; `docs/climate.md` Abschnitt 8 | AP6 |
| X3 | Weltarchitektur §11: keine stille Wasservernichtung, keine unendliche Wassererzeugung | **erledigt** | `TestClimate._t14_water_cycle`: keine negative Wassermenge, Buchungsprüfung in `ClimateModule.audit` | AP6 |
| X4 | Prompt 13 §9: Zeitbeschleunigung nur, wenn Physik, Stoffwechsel und Aktionen dafür geprüft sind; simulierte Zeit, reale Laufzeit und Beschleunigung getrennt ausweisen | **erledigt** | `TestClimate._t18_time_lapse`; Anzeige: Kopfzeile (simulierte Zeit, gewünschtes und gemessenes Tempo), Hinweis an der Schaltfläche (zusätzlich reale Laufzeit), `LivingWorld.time_text`; Bild `docs/bilder/alpha13_zeitraffer.png` | AP10. Anzeige von Hand im Bild geprüft, nicht automatisch. |

### 3.4 Übernommen aus Alpha 1.2 (`docs/plan_alpha_1_2.md` Abschnitt 6)
| Nr | Aufgabe | Status | Nachweis | Bemerkung |
|---|---|---|---|---|
| Ü1 | O1: Bildzeiten auf GTX 1660 Ti und RTX 3080 (Messszene), danach E19 prüfen | offen | – | nicht verifiziert – Test beim Nutzer |
| Ü2 | O2: Windows-Build unter Windows starten (1.1 und 1.2) | offen | – | nicht verifiziert – Test beim Nutzer |
| Ü3 | O3: Neues-Spiel-Dialog, Übersichtskarte, Kamera und Fernsicht von Hand | offen | – | nicht verifiziert – Test beim Nutzer |
| Ü4 | O4: echte Ollama-Tests; Animationen als bewegte Bilder | offen | – | nicht verifiziert – Test beim Nutzer |
| Ü5 | O5: Takt Standardkarte ≤ 8 ms auf dem PC des Nutzers | offen | – | nicht verifiziert – Test beim Nutzer |
| Ü6 | O6: Wasser als teuerster Posten großer Karten; Quellen, Regen, Verdunstung (Bäche werden nicht nachgespeist) | teilweise | `TestClimate._t14_water_cycle` (Quellwasser, Regen, Verdunstung); Messung Standardkarte 120 s: 13 % mehr gerechnete Paare im Wassermodul | Regen, Verdunstung und Quellen erledigt (AP6). Offen: langer Lauf, ob die Bäche dauerhaft Wasser führen (AP12); Ruheschwelle des Wassermodells bleibt Kandidat – Wasser ist mit ≈ 70 % weiter der teuerste Posten |
| Ü7 | O7: Spitzen beim Bau der Navigationscluster | offen | – | bleibt Kandidat, nicht Teil von 1.3 |
| Ü8 | O8: neues Spiel großer Karten im Hauptthread | offen | – | bleibt Kandidat |
| Ü9 | O9, O10: Wasser dünn besetzt im Spielstand; Ordner je Region; Erweiterung bestehender Welten | offen | – | → 1.17 |
| Ü10 | O11: Bestandsmodelle für Zone B/C | offen | – | → 1.5, 1.9 |
| Ü11 | O12: eigene Bodentypen Schlamm/Pilzboden | offen | – | → 1.4/1.5 |
| Ü12 | O13, O14: Einbahn-Spalten Hügelland, Klettern/Graben; Abbau, Bau, Geologie | offen | – | → 1.4 |

### 3.5 Querschnitt und Lieferung
| Nr | Aufgabe | Status | Nachweis | Bemerkung |
|---|---|---|---|---|
| Q1 | Prüflinge Format 6 aus **unverändertem** Alpha-1.2-Code (Lichtung, Werkstatt, Werkzeugkette, eine Landschaftskarte) mit Ladeprüfung | **erledigt** | `tests/fixtures/save_v6_alpha12*.json` (4 Prüflinge), `TestClimate._t05_fixtures_alpha12` (16 Prüfungen) | AP0 |
| Q2 | Prüfsummen „Lichtung“ vor jeder Änderung | **erledigt** | Abschnitt 5 | AP0 |
| Q3 | Vollständige Tests 4.7.2 und 4.5, Szenenstarts, Python-Tests bei der Lieferung | offen | – | AP12 |
| Q4 | Versionsvergleich gegen `version/alpha-1.2`, jede Entfernung begründet | offen | – | AP12 |
| Q5 | Definitionsfingerabdruck `alpha-1.3` endgültig | offen | – | AP12 (E5) |
| Q6 | Beobachtungslauf über ein Spieljahr (32 Tage) mit festem Startwert: Bevölkerung, Energie, Wetter, Wasserbilanz als Messwerte | teilweise | `tools/observe_year.gd`; Berichte `docs/test_reports/beobachtung_*.txt` (Winter 8 Tage mit 23,44° und 12°, Kontrolle Lichtung ohne Jahreszeiten 8 Tage) | AP7. Ein Lauf über ein ganzes Jahr ist nicht aussagekräftig, solange die Bevölkerung nach 4–8 Spieltagen verhungert (E9, Abschnitt 6). |
| Q7 | Doku: README, CHANGELOG, HANDOVER, Roadmap (Status), `docs/test_results.md`, `docs/architecture.md`, neues Fachdokument `docs/climate.md`, `docs/save_format.md` | offen | – | laufend, AP12 |
| Q8 | Leitlinie nachziehen (+5 Jahreslauf), `python3 tools/build_leitlinie.py` | offen | – | AP12 |
| Q9 | ZIP, Windows-Build, Bildschirmfotos des Himmels | teilweise | Bilder `docs/bilder/alpha13_*.png` (Spielszene Tag, Nachthimmel mit Vollmond, Regen, Sternkarte, Jahreslauf-Diagramm) | AP11; ZIP und Windows-Build bei der Lieferung (AP12) |

## 4. Arbeitspakete
Jedes AP endet mit: neuen Prüfungen für das Neue (`tests/test_climate.gd`, Einzelstart `tools/run_climate_tests.gd`), vollständigem Testlauf auf 4.7.2 ohne Fehler, Prüfsummen „Lichtung“ (E1), Status in Abschnitt 3, Protokollzeile, Push auf `wip/alpha-1.3`. Ein zu großes AP wird hier geteilt.

| AP | Inhalt | Voraussetzung | Status | Lauf / Commit |
|---|---|---|---|---|
| AP0 | **Ausgangsbasis:** Bestandsprüfung (Abschnitt 1), Ausgangstests, Prüflinge Format 6 aus Alpha 1.2 mit Ladeprüfung (Q1), Prüfsummen (Q2) | – | **erledigt** (19.12.2026) | Chat; Ausgangstests 4.7.2 792/792, Prüflinge, Prüfsummen |
| AP1 | **Kalender und Klimaprofil:** `data/config/climate.json`, `GameCalendar` (Tag, Jahreszeit, Jahr, Jahresanteil), Klimaprofil je Kartenvorlage und im Spielstand (E1), Vorlage „Lichtung im Jahreslauf“, Kalender in Kopfzeile und Übersicht, Version `alpha-1.3` (E5); Prüfungen A1, A7 (Datum), A8, A11 | AP0 | **erledigt** (19.12.2026) | Chat; 38 neue Prüfungen; `GameCalendar`, `DayNightSystem` (Profil, Datum), `time.sky` mit optionalem Abschnitt, Vorlage `lichtung_jahreslauf`; Modultests 71/71; Prüfsummen identisch |
| AP2 | **Sonne:** `SkyModel` – Deklination, Sonnenhöhe, Azimut, Tageslänge aus Breite und Datum; Licht mit Sättigung (E3) für die Photosynthese; Sonnenrichtung der Darstellung; Prüfungen A2, X1 | AP1 | **erledigt** (19.12.2026) | Chat; 14 neue Prüfungen (52); `SkyModel`; Prüfsummen identisch; vollständiger Lauf: siehe Protokoll |
| AP3 | **Mond und Sterne:** Umlauf, Phase, Mondlicht; Sternenhimmel je Welt aus dem Startwert (Sternbilder, Drehung, Jahreszeit); Prüfung A3 | AP2 | **erledigt** (19.12.2026) | Chat; 13 neue Prüfungen (65); Mond in `SkyModel`, `StarField`; Prüfsummen identisch; vollständiger Lauf: siehe Protokoll |
| AP4 | **Temperatur:** Modul `world.climate` – Tages- und Jahresgang, Höhe, Gewässernähe, Bodentemperatur; Prüfung A5 | AP2 | **erledigt** (19.12.2026) | Chat; 11 neue Prüfungen (76); `ClimateModel`, `ClimateModule` (`ctx.climate`); Modul- und Abschnittslisten in `test_modules` ergänzt; Modultests 71/71; Prüfsummen identisch |
| AP5 | **Wetter:** Wolken, Regen, Wind, Gewitter und Blitz als Ereignis, Schnee; eigener Zufallsstrom, Abschnitt im Spielstand; Prüfungen A7 (Wetter), A8 | AP4 | **erledigt** (19.12.2026) | Chat; 14 neue Prüfungen (90); `WeatherSystem` im Modul `world.climate`; Klimatests 90/90, Modultests 71/71; Prüfsummen identisch |
| AP6 | **Wasserkreislauf:** Regen → Gewässer und Bodenfeuchte, Verdunstung, Quellen für Bäche (Ü6), Atmosphäre als gebuchter externer Fluss; Prüfungen A6, X2, X3 | AP5 | **erledigt** (19.12.2026) | Chat; 8 neue Prüfungen (98); `HydrologySystem` im Modul `world.climate`; Klimatests 98/98, Modultests 71/71; Prüfsummen identisch; Messung Standardkarte siehe Protokoll |
| AP7 | **Wirkung auf Wesen:** Kälte, Hitze, Wasserbedarf (E8), Eis oder Kennzeichnung; kleiner Jahreslauf-Beobachtungslauf („Lichtung im Jahreslauf“), Vorgabe der Achsneigung festlegen (E3) | AP4, AP6 | **erledigt mit offenen Punkten** (19.12.2026) | Chat; 7 neue Prüfungen (105); Stoffwechsel und Photosynthese nach Temperatur; `tools/observe_year.gd`, drei Beobachtungsläufe; E9–E11; offen: Wasserhaushalt der Wesen, Eis; Klimatests 105/105, Modultests 71/71; Prüfsummen identisch |
| AP8 | **Wahrnehmung und Gedächtnis:** Tageszeit, Jahreszeitmerkmale, Mondphase, Wetter; Vermutungen über Regelmäßigkeiten | AP3, AP5 | **erledigt** (19.12.2026) | Chat; 8 neue Prüfungen (118); Modul `mind.sky` (`SkyAwarenessModule`), `BeliefStore` Art `sky_pattern`; Modul- und Abschnittslisten in `test_modules` ergänzt; Klimatests `_t17` 8/8, Modultests 71/71; Prüfsummen identisch |
| AP9 | **Gezeiten:** Vorlage „Küste“ (Meer), Meeresspiegel mit dem Mond; Prüfung A4 | AP3, AP6 | **erledigt** (19.12.2026) | Chat; 19 neue Prüfungen (142); Karte „Insel“ (D13), `TideSystem`, `WaterSystem.frozen`/`rest_m`, Meer in der Darstellung; dazu Leistung des Wassers (Takt Standardkarte 20,6 → 8,7 ms) und Fehler „Wasser grau“ behoben; Klimatests 142/142, Modultests 71/71, `_t12` 10/10, `_t15` 9/9; Prüfsummen identisch |
| AP10 | **Zeitraffer:** 2×/5×/10× in der Uhr, Freigabe je Modul mit Bilanzprüfung; Prüfungen A9, X4 | AP6, AP7 | **erledigt** (19.12.2026) | Chat; 5 neue Prüfungen (123); `LifeSimulation.step_many`, Taste T/Schaltfläche, Kopfzeile zweizeilig; Klimatests 123/123, Modultests 71/71, Szenenlauf 9 Szenen ohne Fehler (10× erreicht); Prüfsummen identisch |
| AP11 | **Himmel und Oberfläche:** Sonnenbahn, Mond, Sterne, Wolken, Regen, Kalenderanzeige; Bildschirmfotos | AP3, AP5 | **erledigt** (19.12.2026, vor AP8–AP10 gezogen: Voraussetzungen AP3 und AP5 erfüllt, sichtbares Ergebnis für den Nutzer) | Chat; 5 neue Prüfungen (110); `SkyView`; Bildschirmfotos; Klimatests 110/110. Nicht verifiziert: Aussehen auf einer Grafikkarte |
| AP12 | **Abnahme und Lieferung:** Jahreslauf auf der Standardkarte (Q6), Leistung (A10), 4.5, Szenen, Python, Versionsvergleich, Doku, Leitlinie, Lieferung nach `docs/AUTOLAUF.md` Abschnitt 5 | alle | offen | – |

### Hinweise für die nächsten Pakete (Stand AP3)
- **Vollständige Läufe auf einem Schnappschuss:** Ein vollständiger Lauf dauert auf dieser Maschine rund 27 Minuten je Godot-Version. Damit währenddessen weitergearbeitet werden kann, läuft er auf einer Kopie des Arbeitsordners mit eigenem `user://`-Ordner (`XDG_DATA_HOME`), siehe HANDOVER Abschnitt 9. Nie im Arbeitsordner testen und gleichzeitig dort Skripte ändern.
- **`Vector3` rechnet mit einfacher Genauigkeit.** Höhen und Licht von Gestirnen deshalb über `SkyModel.sin_elevation`, `sphere_sin_elevation`, `moon_sin_elevation` (doppelt genau); `sun_vector`, `moon_vector`, `star_vector` nur für die Darstellung.
- **Jahreszeit im Test wählen:** Vorlage im Speicher mit `"climate": {"profile": "jahreslauf", "calendar": {"start_day_of_year": N}}` (`TestClimate._season_template`): 0 Frühling, 8 Sommer, 16 Herbst, 24 Winter. So muss kein Test ein Jahr lang laufen.
- **Neue Werte unter `sky`** gehören in `SkyModel.setup`, `to_dict` und `check`, sonst stehen sie nicht im Spielstand. Jede Änderung an `climate.json` oder `data/maps` ändert den Fingerabdruck → `SaveSchema.SHIPPED_DEFINITIONS["alpha-1.3"]` nachziehen (E5).
- **Parse-Fehler in `tests/test_climate.gd` lassen `run_climate_tests.gd` hängen** (HANDOVER 9). Einzelstart immer mit `timeout` und Ausgabe in eine Datei, dann nach `SCRIPT ERROR` suchen. Häufige Ursache: `var x := d.get(…) and …` (Typ nicht ableitbar) → `var x: bool = …`.
- **Vergleiche über JSON** nur mit voller Genauigkeit: `JSON.stringify(v, "", true, true)` (wie `SaveManager`), sonst gehen Nachkommastellen verloren und „gleich nach dem Laden“ schlägt fehl.
- **Vollständiger Lauf nach AP2 (4.7.2): 843 von 844** – einzig „M10a Neues-Spiel-Auswahl“ (1.2) schlug fehl, weil die neue Vorlage an zweiter Stelle stand. Behoben in AP5 durch `order` 55 (Prüfung unverändert).
- **Vollständiger Lauf nach AP2 auf 4.5: 842 von 844** – „M10a“ (wie oben) und „A11 Takt der Lebenssimulation auf der Standardkarte im Mittel unter 16,7 ms“ mit Ø 17,12 ms. Der A11-Wert hängt an der Maschine: Ausgangslauf Alpha 1.2 hier Ø 15,47 ms (Lieferung 1.2: 8,6–9,5 ms), der 4.5-Lauf lief neben Einzeltests auf dem zweiten Kern. `tools/benchmark_world.gd` schwankt auf dieser Maschine zwischen zwei Läufen desselben Codes um rund 2 ms (Takt 14,6 und 17,8 ms bei gleichen Paaren im Wassermodul). **Ein Lieferlauf braucht deshalb eine ruhige Maschine:** während `_t20_long_run_large` nichts anderes rechnen.
- **Kosten des Wasserkreislaufs** (Standardkarte, 120 s): Modul `world.climate` Ø 0,09 ms je Takt; das Wassermodul rechnet 13 % mehr Paare, weil Quellwasser die Bäche in Bewegung hält. Wer hier spart, setzt beim Wassermodell an (Ruheschwelle, Ü6), nicht beim Klima.
- **Wasserkreislauf im Test:** `TestClimate._cycle_game(id, starttag, wetterlage, hydro, temperatur)` baut ein Spiel mit festem Wetter. Der Kreislauf rechnet alle 25 s – Läufe in Vielfachen von 25 s wählen, sonst ist der letzte Niederschlag noch vorgemerkt und nicht gebucht.
- **Tests auf Landschaftskarten** (`weite_landschaft` usw.) laufen jetzt im Jahreslauf. Vorlagen im Speicher ohne `climate` bleiben `gleichmaessig`.

## 5. Vergleichsläufe „Lichtung“ (E1)
`tools/state_hash.gd`, je 120 s, Startwert 12345, Godot 4.7.2. Werte von Alpha 1.2 aus `docs/plan_alpha_1_2.md` Abschnitt 5.

| Lauf | Alpha 1.2 (04.12.2026) | AP0 (vor 1.3-Code) | nach letztem AP |
|---|---|---|---|
| normales Spiel (50 Wesen), Modus `spiel` | `8a47aa1594d43d4b77048e00` | `8a47aa1594d43d4b77048e00` – identisch | `8a47aa1594d43d4b77048e00` (AP9) – identisch |
| Testwerkstatt, Modus `werkstatt` | `dfcaaad48d16ffd95d1ff9b5` | `dfcaaad48d16ffd95d1ff9b5` – identisch | `dfcaaad48d16ffd95d1ff9b5` (AP9) – identisch |
| Testszene Werkzeugkette, Modus `kette` | `590346b6a35bfeae34110cce` | `590346b6a35bfeae34110cce` – identisch | `590346b6a35bfeae34110cce` (AP9) – identisch |

Bestätigt nach AP1 bis AP11 (19.12.2026): Die Lichtung hat das Profil `gleichmaessig`; Kalender, Sonne, Mond, Sterne, Temperatur (auch ihre Wirkung auf die Wesen), Wetter und Wasserkreislauf wirken dort nicht.

## 6. Offene Punkte nach Alpha 1.3
Wird bei der Lieferung vervollständigt. Nichts fällt stillschweigend weg. Stand 19.12.2026 (nach AP9):

| Nr | Punkt | Wohin |
|---|---|---|
| P1 | **Die Bevölkerung verhungert nach wenigen Spieltagen** – auf der unveränderten „Lichtung“ (Stand Alpha 1.2) sind nach vier Spieltagen alle 50 Wesen tot, weil keine Nahrung nachwächst (`docs/climate.md` Abschnitt 9, Berichte `docs/test_reports/beobachtung_*.txt`). Kein Fehler von 1.3, aber seit 1.3 messbar. Abhilfe laut Roadmap: Alpha 1.5 (Pflanzen wachsen nach). **Entscheidung des Nutzers:** Reihenfolge lassen (1.4 vor 1.5) oder 1.5 vorziehen oder bis dahin die vorhandene Testoption „Nahrung nachfüllen“ im normalen Spiel sichtbar einschalten. | Nutzer; 1.5 |
| P2 | Wasserhaushalt der Wesen („Hitze erhöht den Wasserbedarf“, M7b, E10) | 1.5 |
| P3 | Eis auf Gewässern (M7c, E11) | offen, braucht Phasenmodell im Wasser |
| P4 | Gewässernähe und Gewässerspalten des Wasserkreislaufs aus der Ausgangslage der Karte (neue Seen verdunsten nicht) | 1.4 (Abbau ändert Gewässer) |
| P5 | Jahreslauf-Beobachtungslauf über 32 Tage (Q6) | nach P1 |
| P6 | Gezeitengebiet nach Geländeänderungen neu bestimmen (Graben und Bauen am Strand ändern die Schwellen); bis dahin gilt die Ausgangslage der Karte | 1.4 |
| P7 | Wesen und Meer: kein Schwimmen, kein Salzwasser, keine Boote; **nicht verifiziert:** Verhalten der Wesen am Strand über viele Gezeiten (ob sie bei Flut ausweichen, ob jemand auf einer Sandbank festsitzt) | 1.5 (Beobachtung), 1.17 (Boote) |
| P8 | **Inselwelt** (D13 b): mehrere Inseln mit eigenem Spielstand, Wechsel, Handel und Kampf, nur die bespielte Insel genau gerechnet; Frage des Nutzers zur Fairness bei verschiedenem Entwicklungsstand | 1.17 |
| P9 | Bäche enden an der Hochwasserlinie (das Bachbett im Gezeitengebiet ist bei Ebbe trocken); Tümpel sind von Anfang an gefüllt; der Strand folgt dem Pegel ohne Verzögerung | offen, kleine Modellgrenzen |
| P10 | Leistung: „außerhalb der Module“ rund 3 ms je Takt (Uhr, Wärme und Phasen der Weltmassen); fließende Bäche halten rund 7.000 Wasserspalten der Standardkarte aktiv (2,5 ms je Takt) – nächste Kandidaten für das Ziel ≤ 8 ms | 1.4 |
| P11 | Darstellung aus der Ferne ist blass (Fernsicht als Höhenfeld seit 1.2); Insel von oben wirkt deshalb verwaschen. Strand hat kein eigenes Material (Sand) | 1.4 (Materialien der Geologie) |
