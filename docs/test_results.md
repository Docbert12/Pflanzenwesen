# Testergebnisse (Alpha 1.10; darunter Alpha 1.9, darunter Alpha 1.8, darunter Alpha 1.7, darunter Alpha 1.6, darunter Alpha 1.5.1, darunter Alpha 1.5, Alpha 1.4, 1.3, 1.2, 1.1 und 0.6.1-prototype – Prompt 6B und älter)

Alle Angaben stammen aus tatsächlich ausgeführten Läufen. Prompt 6B: 25.11.2026; Prompt 6: 22.11.2026; die Abschnitte zu Prompt 5 und Prompt 4 weiter unten sind vom 21.11. bzw. 19.11.2026. Protokolle liegen in `docs/test_reports/`.

> **Wichtig:** Alle Modellantworten in diesen Tests stammen vom **SIMULIERTEN Testdienst** (`MockOllama`) oder einer lokalen **HTTP-Attrappe** (`tools/ollama_attrappe.py`). **Mit einem echten Ollama-Modell wurde nichts getestet**, auch keine Versuchsvorschläge aus Prompt 6 und keine Arbeitsvorschläge (`work`) aus Prompt 6B.
>
> **Gezielt ausgelöst ≠ entdeckt:** Die Technik-Abnahmetests (1)–(15) und die Arbeitsketten (lagern, bauen, schmelzen) werden gezielt ausgelöst. Sie beweisen, dass die Regeln funktionieren, nicht, dass Wesen etwas von selbst entdecken. Eigenständiges Verhalten steht unter „Beobachtungsläufe“ und ist ein Messwert.

## Testumgebung
| | |
|---|---|
| System | Linux-Container, Intel Xeon 2,1 GHz, **2 Kerne**, 7,8 GB RAM |
| Grafik | **keine GPU**; Bildschirmfotos mit Xvfb + OpenGL über Mesa **llvmpipe** (Software-Rendering) |
| Godot | **4.7.2-stable** und **4.5-stable** (GDScript) |
| Python | 3.13 mit openpyxl (nur Importer) |

**Nicht geprüft:**
- Windows;
- echte Grafikkarte;
- Bedienung mit Maus und Tastatur von Hand. Die Szenentests rufen dieselben Funktionen auf, die auch die Knöpfe auslösen.
- **echtes Ollama** (nicht erreichbar, kein Modell, keine GPU).

## Gesamtergebnis (Alpha 1.10 – Feuer, 29.12.2026)

| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| `tests/run_tests.gd` vollständig auf einer Kopie des Lieferstands | **1.604/1.604 (4.786,5 s)** | **1.604/1.604 (5.697,2 s)** |
| Start aller Szenen (`tools/scene_smoke.gd`) | **10/10** | – |
| Python-Tests (`tools/tests`) | **40/40** | – |
| Prüfsummen „Lichtung“ | alle drei gleich den Sollwerten | – |

**Beobachtungslauf über zwei Spieljahre** (`tools/oekologie_jahr.gd -- lichtung_jahreslauf 64 3 1/60`; `docs/test_reports/alpha110_zwei_jahre.csv`): „Lichtung im Jahreslauf“, Start 3 Wesen: 9 nach dem ersten Spieljahr, 16 nach dem zweiten (13 Geburten, keine Toten); mittlerer Hunger am Ende 0,54, Vorrat 1.797 kJ.
Feuer aus der Natur: 24 Blitze, 4 Schwelbrände, 2 Feuer; verbrannt sind 1,3 kg Bewuchs (Trockenmasse) und 1,5 kg Holz. 15 von 16 Wesen haben ein Feuer gesehen. Es entstand eine Feuerstelle am Lebensbaum. Eigene Entdeckungen: 3 Einträge in der Chronik (Tragekorb (Tag 13,9), Glut tragen (Tag 15,0), Feuerstelle (Tag 15,0)).
**Was frühere Läufe zeigten:** Im ersten Beobachtungslauf der 1.10 schlugen in zwei Spieljahren 24 Blitze ein, und keiner zündete, weil es bei Gewitter schon vor dem ersten Blitz regnet. Danach brannte in der Messung jedes Feuer die ganze Karte ab. Beides ist behoben (Plan B18, B19); die Zahlen oben sind vom Lieferstand.
**Glut heimtragen:** In einem Spielstand aus einem früheren Lauf wurde ein Blitzschlag ausgelöst; in beiden Versuchen trug ein Wesen von sich aus einen brennenden Ast zur Feuerstelle.
**Wegsuche** („Seenland“, erster Spieltag, ohne Grafikkarte): schlechtester Takt 3.669 → 108 ms, Wegsuche 55,6 → 13,5 s, ganzer Tag 249 → 192 s.
**Wiederholter Abschnitt:** Im ersten Lauf auf Godot 4.5 verfehlte die Zeitprüfung A15/Ü4 (50 Wesen, 20 mit Erdarbeiten) ihre Grenze (8,84 ms, erlaubt 7,65 ms), während nebenher Dateien kopiert wurden. Abschnitt 12 wurde auf einem freien Kern mit demselben Code wiederholt und bestand; das Gesamtergebnis oben enthält die Wiederholung.

## Gesamtergebnis (Alpha 1.9 – Ökosystem II: Tiere, Jagd, tierische Werkstoffe, 29.12.2026)

| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| `tests/run_tests.gd` vollständig auf einer Kopie des Lieferstands | **1.532/1.532 (2.781,3 s)** | **1.532/1.532 (3.134,9 s)** |
| Start aller Szenen (`tools/scene_smoke.gd`) | **10/10** | – |
| Python-Tests (`tools/tests`) | **40/40** | – |
| Prüfsummen „Lichtung“ | alle drei gleich den Sollwerten | – |

**Beobachtungslauf über zwei Spieljahre** (`tools/oekologie_jahr.gd -- seenland 64 3 1/60`; `docs/test_reports/alpha19_zwei_jahre.csv`): „Seenland“ mit Raubtieren, Start 3 Wesen: 8 nach dem ersten Spieljahr, 16 nach dem zweiten (13 Geburten, keine Toten); mittlerer Hunger am Ende 0,47, Vorrat 1.204 kJ.
Raubtiere (T21): In zwei Spieljahren gab es keinen Biss auf ein Wesen; näher als 30,9 m kam kein Jäger. Tiere: 25 am Anfang, 23 nach dem ersten Jahr, 7 nach dem zweiten (6 Grasfresser, 1 Waldläufer); 9 geboren, 27 gestorben (davon 2 gerissen, die übrigen verhungert), 10 zugezogen, 10 über den Kartenrand fortgezogen. Eigene Entdeckungen: ein Eintrag in der Chronik (Tragekorb (Tag 41,8)).
**Was der Lauf vorher zeigte:** Im ersten Beobachtungslauf waren nach einem Jahr alle Tiere verhungert (Startbestand zu groß und schwer für die Karte, im Winter kein Futter). Danach kamen Winterfutter aus der Streu, ein kleinerer Startbestand (T31) und der Austausch mit der Umgebung (T32); die Zahlen oben sind vom Lieferstand.
**Bekannt und offen:** Im zweiten Jahr wachsen die Weidetiere über das hinaus, was 1,7 ha hergeben, und ein Teil verhungert. Vorgesehen für 1.11 (Tierhaltung): früher abwandern, Zuzug und Futterangebot aufeinander abstimmen.
**Gesamtläufe:** Auf 4.7.2 fiel zuerst eine Prüfung durch (A14/Ü2, geladen ≠ ununterbrochen am überspülten Ufer), auf 4.5 eine (M9, letzte Stelle gespeicherter Zahlen); beide Ursachen sind behoben und eigens geprüft (CHANGELOG). Auf 4.5 wurde Abschnitt 19 wiederholt, weil ein eigener Entwicklungslauf die Zeitmessung Z25 gestört hatte (26 ms statt höchstens 16,7 ms; auf freiem Kern bestanden).

## Gesamtergebnis (Alpha 1.8 – Steinzeit I: Steinbearbeitung, Fasern, Werfen, Leiter, 23.12.2026)

| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| `tests/run_tests.gd` vollständig auf einer Kopie des Lieferstands | **1.419/1.419 (3.179,9 s)** | **1.419/1.419 (3.230,5 s)** |
| Start aller Szenen (`tools/scene_smoke.gd`) | **10/10** | – |
| Python-Tests (`tools/tests`) | **40/40** | – |
| Prüfsummen „Lichtung“ | alle drei gleich den Sollwerten | – |

**Beobachtungslauf über zwei Spieljahre** (`tools/oekologie_jahr.gd -- lichtung_jahreslauf 64 3 1/60`, Startwert 12345; `docs/test_reports/alpha18_zwei_jahre.csv`): Start 3 Wesen, 9 nach dem ersten Spieljahr, 18 nach dem zweiten (15 Geburten, keine Toten), mittlerer Hunger am Ende 0,47, Vorrat am Ende 1.927 kJ.
Eigene Entdeckungen in zwei Spieljahren: ein Eintrag in der Chronik (Tragekorb (Tag 14,8)). Diese Karte hat keine Gesteinsschichten und damit keinen Feuerstein; Steinwerkzeuge können dort nicht entstehen. Der Lauf wurde einmal unterbrochen und vom Zwischenstand fortgesetzt; laufende Handlungen brechen beim Laden ab.
**Erste Gesamtläufe:** zwei veraltete Prüfungen fielen auf – die feste Stoffliste kannte den Feuerstein nicht, die Prüfung A12 verglich Fundnamen mit dem alten Modellmaterial. Beide vergleichen jetzt mit der Definition (CHANGELOG „Geänderte Prüfung“). Ein weiterer Lauf brach wegen Speichermangels der Rechenumgebung ab; seitdem rechnet jeder Abschnitt in einem eigenen Prozess. Die Tabelle oben zeigt die Läufe danach auf dem Lieferstand.
**Befund für 1.9:** Im Vorrat sammelten sich 1.183 winzige Portionen (Median 6 g), weil eine Wildgetreidepflanze nur wenige Gramm gibt; das kostet Rechenzeit und Wege. Behoben in Alpha 1.9 (Plan T27).

## Gesamtergebnis (Alpha 1.7 – Vererbung und Mutationen, 23.12.2026)

| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| `tests/run_tests.gd` vollständig auf einer Kopie des Lieferstands | **1.331/1.331 (3.437,3 s)** | **1.331/1.331 (2.941,9 s)** |
| Start aller Szenen (`tools/scene_smoke.gd`) | **10/10** | – |
| Python-Tests (`tools/tests`) | **40/40** | – |
| Prüfsummen „Lichtung“ | alle drei gleich den Sollwerten | – |

**Beobachtungslauf über zwei Spieljahre** (`tools/oekologie_jahr.gd -- lichtung_jahreslauf 64 3 1/60`, Startwert 12345; `docs/test_reports/alpha17_zwei_jahre.csv`): Start 3 Wesen, 9 nach dem ersten Spieljahr, 17 nach dem zweiten (14 Geburten, keine Toten), mittlerer Hunger am Ende 0,47, Vorrat am Ende 2.279 kJ. Haltungen gleichzeitig höchstens: Bewunderung 15, Abscheu 3, bemerkte Besonderheiten 46.
**Neigungen** (400 zufällige Betrachter, dasselbe ungewohnte Aussehen): 128 bewundern, 144 schaudern, 128 nehmen es nur wahr, Mittel −0,010 – keine eingebaute Schlagseite. **Lichtung** mit 50 Wesen und einem kupferbeschlagenen: nach einem halben Tag bewundern es 8, 3 meiden es (ein Lauf).
**Erster Gesamtlauf** (4.7.2): 1.329 von 1.331. Zwei Fehlschläge: Der Szenentest verglich die Zahl der Eingriffe mit festen Werten, obwohl zwei dazugekommen waren (Prüfung angepasst, CHANGELOG); die Zeitprüfung A15/Ü4 überschritt 16,7 ms (17,78 ms), während auf dem zweiten Kern andere Läufe rechneten. Die Tabelle oben zeigt die Läufe danach auf dem Lieferstand.

## Gesamtergebnis (Alpha 1.6 – Lebensbaum und Nachwuchs, 23.12.2026)

| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| `tests/run_tests.gd` vollständig auf einer Kopie des Lieferstands | **1.246/1.246 (3.111,3 s)** | **1.246/1.246 (2.854,8 s)** |
| Start aller Szenen (`tools/scene_smoke.gd`) | **10/10** | – |
| Python-Tests (`tools/tests`) | **40/40** | – |
| Prüfsummen „Lichtung“ | alle drei gleich den Sollwerten | – |

**Beobachtungslauf über zwei Spieljahre** (`tools/oekologie_jahr.gd -- lichtung_jahreslauf 64 3 1/60`, Startwert 12345; `docs/test_reports/alpha16_zwei_jahre.csv`): Start 3 Wesen, 10 nach dem ersten Spieljahr, 16 nach dem zweiten (13 Geburten, keine Toten), mittlerer Hunger am Ende 0,50, Vorrat am Ende 2.505 kJ. Bilanzen geschlossen: Nahrung 3·10⁻¹¹ kg, Trockenmasse −2·10⁻¹⁰ kg, Stickstoff −5·10⁻¹³ kg; Konsistenzprüfung ohne Befund, keine Skriptfehler.
**Vorläufer:** Der erste Lauf ohne Stickstoffrückgabe blieb bei 6 Wesen stehen (`alpha16_zwei_jahre_vor_l11.csv`); im zweiten verhungerte ein Jungwesen 1,12 m neben Nahrung – beides behoben. Nicht gemessen: Landschaftskarten über zwei Jahre.

## Gesamtergebnis (Alpha 1.5.1 – Nahrung reicht, 23.12.2026)

| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| `tests/run_tests.gd` vollständig auf einer Kopie des Lieferstands | **1.205/1.205 (3.305,4 s)** | **1.205/1.205 (3.331,9 s)** |
| Start aller Szenen (`tools/scene_smoke.gd`) | **10/10** | – |
| Python-Tests (`tools/tests`) | **40/40** | – |
| Prüfsummen „Lichtung“ | alle drei gleich den Sollwerten | – |

**Beobachtungsläufe über ein Spieljahr** (`tools/oekologie_jahr.gd -- <karte> 32 50 1/60`, Werte je Vierteltag in `docs/test_reports/alpha151_jahr_*.csv`, Bilder `docs/bilder/alpha151_*.png`; je ein Lauf mit dem Startwert 12345):
- **„Lichtung im Jahreslauf“:** 50 von 50 Wesen leben am Tag 32, mittlerer Hunger 0,43–0,55; gegessen 398 kg (14.140 kJ); Vorrat höchstens 2.092 kJ (Tag 15), am Ende leer, freie Nahrung am Ende 479 kJ – knapp; gefangen 0,36 kg Fisch, verdorben 8,0 kg. Fortgesetzt an Tag 14
- **„Seenland“:** 50 von 50 Wesen leben am Tag 32, mittlerer Hunger 0,43–0,55; gegessen 465 kg (14.787 kJ); Vorrat höchstens 1.943 kJ, am Ende 177 kJ, freie Nahrung am Ende 910 kJ; gefangen 4,0 kg Fisch, verdorben 8,8 kg. Fortgesetzt an Tag 12 und 30
- **Bilanzen:** Nahrung −6·10⁻⁹ kg und −1·10⁻⁸ kg, Trockenmasse −7·10⁻¹² und −2·10⁻¹⁰ kg, Stickstoff −2·10⁻¹³ und 4·10⁻¹² kg (Lichtung, Seenland); Konsistenzprüfung ohne Befund, keine Skriptfehler

## Gesamtergebnis (Alpha 1.5 – Ökosystem I: Pflanzen und Pilze, 20.12.2026)

| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| Ausgangsbasis Alpha 1.4 (Lieferläufe vom 20.12.2026) | 1.062/1.062 | 1.062/1.062 |
| Projektimport, `tools/check_scripts.gd` | ohne Fehler | – |
| `tests/run_tests.gd` vollständig auf einer Kopie des Lieferstands (Code gleich bis auf den Kommentar „ausgeliefert“ am Fingerabdruck in `save_schema.gd`; inkl. Dauerläufe, Beobachtungsläufe, Szenentests); beide Versionen liefen gleichzeitig auf den zwei Kernen | **1.162/1.162 (1.848,0 s)** | **1.162/1.162 (1.862,4 s)** |
| davon Alpha 1.5 (`tests/test_ecology.gd`, `[Pflanzen, Pilze]`) | **100/100** | **100/100** |
| Start aller Szenen (`tools/scene_smoke.gd`) | **10/10 ohne Fehler** | – |
| Python-Tests (`tools/tests`) | **39/39** | – |
| Leitlinie (`tools/build_leitlinie.py`) | A 133 → 139 (+6; Plan +13 – Samen → 1.11, Harz → 1.10) | – |
| Prüfsummen „Lichtung“ nach 120 s (`tools/state_hash.gd`: Spiel, Testwerkstatt, Werkzeugkette) | identisch mit Alpha 1.4 (`8a47aa15…`, `dfcaaad4…`, `590346b6…`), geprüft nach jedem Arbeitspaket | – |
| Versionsvergleich gegen `version/alpha-1.4` | nichts entfernt (keine Datei, Klasse, Funktion, Testprüfung oder Konfigurationsschlüssel); Testtexte 1.024 → 1.116 | – |

**10-Minuten-Lauf Standardkarte** (50 Wesen, Lieferlauf): Ø 7,27 ms je Takt auf 4.7.2, 7,32 ms auf 4.5 (Ziel der Roadmap 8 ms); längster Takt rund 2,3 s beim Aufbau der Navigationscluster (bekannt). Berichte: `docs/test_reports/test_run_godot_4.7.2.txt`, `test_run_godot_4.5.txt`.

Zwischenläufe auf Kopien (4.7.2): Stand AP1 1.096/1.097 (die Reihenfolge der Module erwartete noch kein neues Modul – angepasst, siehe CHANGELOG „Geänderte Prüfungen“), AP6 1.118/1.118, AP9 1.139/1.139. Ökologie-Tests allein: AP10 87/87, AP11 100/100.

**Beobachtungslauf über ein Spieljahr** (`tools/oekologie_jahr.gd -- lichtung_jahreslauf 32 50 1/60`, 1.060 s; Werte je Vierteltag `docs/test_reports/alpha15_jahr_50wesen.csv`, Bild `docs/bilder/alpha15_beobachtung.png`): Bilanz Trockenmasse −2·10⁻¹² kg, Stickstoff −2·10⁻¹⁴ kg, Nahrung −5·10⁻¹¹ kg, Konsistenzprüfung ohne Befund. Pflanzen 66 → 152 (28 gekeimt, dazu Ausläufer), Streu 239 → 114 kg, im Jahr 35,4 kg Ernteteile gebildet. **Die 50 Wesen aßen die Startnahrung (27,8 kg) in rund 3 Spieltagen und waren bis Tag 5,75 alle verhungert** – im Frühling wächst noch keine Frucht nach (Plan 1.5, O6).

**Leistung auf großen Karten** (`tools/oekologie_grosse_karte.gd`, 50 Wesen, Takt 1/60 s; `docs/test_reports/alpha15_grosse_karte_*.txt`):

| Karte | Pflanzen (nah/fern) | Ökosystem je Takt Ø / max | ganzer Takt Ø / 99 % | teuerstes Modul |
|---|---|---|---|---|
| Tal 256 m, 3 Spielstunden | 1.201 (321/880) | 0,034 ms / 3,5 ms | 19,4 ms / 75,5 ms | Wasser 7,1 ms |
| Experimentell 512 m, 1 Spielstunde | 4.674 (186/4.488) | 0,072 ms / 13,5 ms | 65,9 ms / 187,4 ms | Wasser 18,3 ms |

Beim ersten Lauf (Tal 256 m) gab es einmal einen Takt von 6,3 s im Modul `actions` (nicht Ökosystem; Plan O7). Die Messung lief neben einem zweiten Prozess auf dem anderen Kern.

## Gesamtergebnis (Alpha 1.4 – Gelände und Geologie, 20.12.2026)

| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| Ausgangsbasis Alpha 1.3 (Lieferläufe vom 19.12.2026) | 934/934 | 934/934 |
| Projektimport, `tools/check_scripts.gd` | ohne Fehler | – |
| `tests/run_tests.gd` vollständig auf einer Kopie des Lieferstands (inkl. 10-Minuten-Dauerlauf Lichtung, 10-Minuten-Lauf Standardkarte, Beobachtungsläufe, Szenentests); beide Versionen liefen gleichzeitig auf den zwei Kernen | **1.062/1.062 (1.729,3 s)** | **1.062/1.062 (1.750,2 s)** |
| davon Alpha 1.4 (`tests/test_terrain.gd`, `[Gelände, Geologie]`) | **128/128** | **128/128** |
| Start aller Szenen (6 + Testwerkstatt + Werkzeugkette + Insel + Lichtung im Jahreslauf, je 240 Bilder, `tools/scene_smoke.gd`) | **10/10 ohne Fehler** | – |
| Python-Tests (`tools/tests`) | **39/39** | – |
| Leitlinie (`tools/build_leitlinie.py`) | A 100 → 133 (+33; Plan +42 – Stollen und Schüttgut im Behälter sind auf 1.8 verschoben) | – |
| Prüfsummen „Lichtung“ nach 120 s (`tools/state_hash.gd`: Spiel, Testwerkstatt, Werkzeugkette) | identisch mit Alpha 1.3 (`8a47aa15…`, `dfcaaad4…`, `590346b6…`), geprüft nach jedem Arbeitspaket | – |
| Versionsvergleich gegen `version/alpha-1.3` | keine Datei, Klasse, Funktion oder Konfigurationsschlüssel entfernt; vier geänderte Prüftexte, im CHANGELOG begründet | – |

Zwischenläufe auf Kopien (4.7.2): Stand AP1 959/959, AP3 995/1.003 (acht Prüfungen erwarteten noch die alte Kartenhöhe bzw. `world.water` als letztes Modul – angepasst, siehe CHANGELOG), AP5 1.028/1.028, AP6 1.040/1.040, AP8 1.053/1.053.

**10-Minuten-Lauf Standardkarte** (50 Wesen, Lieferlauf): Ø 7,33 ms je Takt auf 4.7.2, 7,49 ms auf 4.5 (Ziel der Roadmap 8 ms); längster Takt rund 2,2 s beim Aufbau der Navigationscluster (bekannt, Ü11).

**Lastprobe Erdarbeiten** (`_t15_dig_load`, dieselbe Welt mit und ohne 20 grabende Wesen, je 60 s): 4.7.2 Ø 6,56 → 7,44 ms, 4.5 Ø 6,75 → 7,88 ms; Modul „Erdarbeiten“ unter 0,01 ms.

**Gezielt geprüft, nicht entdeckt:** Abbau, Bau, Einsturz und Wasser werden in den Prüfungen gezielt aufgebaut. Die autonomen Erdarbeiten (Freigraben, Erdwall) sind echte Entscheidungen der Wesen; ob sie in langen Läufen sinnvoll oft vorkommen, ist **nicht beobachtet**.

**Lieferpakete:** `Pflanzenwesen_alpha-1.4.zip` (33,5 MB; frisch entpackt, importiert, alle Skripte ohne Fehler, Stichprobe `_t02` 9/9) und `Pflanzenwesen_alpha-1.4_windows.zip` (39,7 MB, Export „Windows Desktop“ mit Godot 4.7.2 aus dem entpackten ZIP, ohne Fehler; unter Windows **nicht gestartet**).

**Nicht geprüft in Alpha 1.4:** Aussehen von Gelände, Haufen, Balken und Hinweis auf einer Grafikkarte (alle Bilder aus Software-Rendering); Windows; Bedienung von Hand (Mauszeiger auf Blöcken, Göttermenü „Block entfernen/setzen“).

## Gesamtergebnis (Alpha 1.3 – Zeit, Himmel und Klima, 19.12.2026)
Der Arbeitsrechner war an diesem Tag deutlich langsamer als bei der Lieferung von Alpha 1.2 (gleicher Stand: 1.642 s statt 972 s); einzelne Messungen schwanken um ±15 %.

| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| Ausgangsbasis Alpha 1.2 vor jeder Änderung | **792/792** (1.641,8 s) | nicht gelaufen (der Lauf wurde verworfen, weil er im Arbeitsordner lief, während dort schon geändert wurde – `docs/plan_alpha_1_3.md`) |
| Projektimport, `tools/check_scripts.gd` | ohne Fehler | – |
| `tests/run_tests.gd` vollständig auf einer Kopie des Lieferstands (inkl. 10-Minuten-Dauerlauf Lichtung, 10-Minuten-Lauf Standardkarte, Beobachtungsläufe, Szenentests); beide Versionen liefen gleichzeitig auf den zwei Kernen | **934/934 (1.412,6 s)** | **934/934 (1.434,5 s)** |
| davon Alpha 1.3 (`tests/test_climate.gd`, `[Zeit, Himmel, Klima]`) | **142/142** | **142/142** |
| Start aller 6 Szenen + Testwerkstatt + Testszene Werkzeugkette + „Lichtung im Jahreslauf“ mit Zeitraffer 10× + „Insel“ mit Meeresfläche auf Pegelhöhe, je 240 Bilder (`tools/scene_smoke.gd`) | **10/10 ohne Fehler** | **10/10 ohne Fehler** |
| Python-Tests (`tools/tests`) | **39/39** | – |
| Leitlinie (`tools/build_leitlinie.py`) | A 95 → 100 (+5 Jahreslauf, wie im Alpha-Plan) | – |
| Prüfsummen „Lichtung“ nach 120 s (`tools/state_hash.gd`: Spiel, Testwerkstatt, Werkzeugkette) | identisch mit Alpha 1.2 (`8a47aa15…`, `dfcaaad4…`, `590346b6…`) | – |
| Versionsvergleich gegen `version/alpha-1.2` | keine Datei entfernt; zwei geänderte Prüftexte, im CHANGELOG begründet | – |

Zwischenläufe auf Kopien während der Arbeit (4.7.2): Stand AP2 843/844, AP6 889/890, AP7 896/897, AP10 914/915, AP9 934/934. Die Fehlschläge waren: die Reihenfolge der neuen Karte im Dialog (behoben), die Prüfung der Wassermenge ohne Wasserkreislauf (Prüfung angepasst, CHANGELOG) und ab AP7 „A11 Takt unter 16,7 ms“ (18,1–18,7 ms) – ein echter Leistungsverlust durch den Wasserkreislauf, gefunden und behoben (siehe unten).

**Gezielt geprüft, nicht entdeckt:** Wetterlagen, Jahreszeiten und Gezeiten werden in den Tests gezielt eingestellt (Starttag, erzwungene Wetterlage, Uhrzeit). Das beweist die Regeln. Ob die Wesen über ein ganzes Jahr zurechtkommen, ist **nicht geprüft** – sie verhungern vorher (Beobachtungsläufe unten).

### Leistung Alpha 1.3 (Arbeitsrechner, headless, 2 Kerne, keine Grafikkarte)
| Messung | Ergebnis |
|---|---|
| `tools/benchmark_world.gd --map=weite_landschaft --secs=120`, 50 Wesen, vor der Korrektur | Takt Ø 20,6 ms (Wasser 12,2 ms, 9.827 aktive Wasserspalten) |
| dasselbe nach der Korrektur | Takt Ø **8,7 ms**, Median 5,5 ms, 99 % 37 ms (Wasser 2,5 ms, 7.345 aktive Spalten, Klima 0,06 ms) |
| `--map=insel` | Takt Ø **8,2 ms**, Median 5,7 ms, 99 % 47 ms (Wasser 0,9 ms, Klima mit Gezeiten 0,2 ms); neues Spiel 11,4 s |
| 10-Minuten-Lauf Standardkarte im vollständigen Testlauf (`TestWorldLarge._t20`), nachmittags | Stand Alpha 1.2 13,5 ms → vor der Korrektur 18,1 ms → **11,6 ms** je Takt |
| derselbe Lauf in den Lieferläufen (abends, der Rechner war schneller; beide Godot-Versionen gleichzeitig) | **7,51 ms** (4.7.2) und **7,70 ms** (4.5) je Takt, 99 % 28–29 ms, längster 2,2 s (Bau der Navigationscluster); Wasser Ø 1,88 ms, Handlungen Ø 1,68 ms; 50 Wesen leben. Ein Vergleichswert von Alpha 1.2 zur selben Stunde fehlt |
| Gezeiten allein (`TestClimate._t19`) | 0,13 ms je Simulationsschritt (Uferband 18.067 Spalten, reihum) |

Das Ziel der Roadmap (≤ 8 ms je Takt) ist in den Lieferläufen erreicht, in den Messungen vom Nachmittag knapp nicht – die Zahlen hängen stark vom Rechner ab. **Bildzeiten auf einer Grafikkarte, Takt auf dem PC des Nutzers: nicht verifiziert – Test beim Nutzer.**

### Beobachtungsläufe Alpha 1.3 (Messwerte, `tools/observe_year.gd`, Startwert 12345, Karte „Lichtung“)
| Lauf | lebende Wesen nach jedem Spieltag |
|---|---|
| ohne Jahreszeiten (Stand Alpha 1.2) | 50, 50, 23, 0 |
| Winter, Achsneigung 23,44° | 50, 50, 50, 50, 41, 16, 4, 1 |
| Winter, Achsneigung 12° | 50, 50, 50, 49, 21, 2, 0 |

Todesursache überall „Verhungert (Energie leer)“. Die Bevölkerung verhungert also **unabhängig von den Jahreszeiten**, weil keine Nahrung nachwächst (Berichte `docs/test_reports/beobachtung_*.txt`). Ein Lauf über ein ganzes Jahr (32 Spieltage) ist deshalb nicht aussagekräftig und wurde nicht gemacht.

**Nicht geprüft in Alpha 1.3:** Aussehen von Himmel, Wetter und Meer auf einer Grafikkarte (alle Bilder stammen aus Software-Rendering); Windows; Bedienung von Hand (Taste T, Kartenwahl „Insel“); Verhalten der Wesen am Strand über viele Gezeiten; ein ganzes Spieljahr.

## Leistungsprobe Alpha 1.2 (AP11, 04.12.2026)
- **Arbeitsumgebung (headless, 2 Kerne, keine Grafikkarte)** – `tools/measure_block_size.gd`, 50 Wesen, je 30 s: Standardkarte 144 m bei 0,50 m Takt Ø 5,9 ms (99 % 23 ms), neues Spiel 5,9 s; dieselbe Karte bei 0,25 m Takt Ø 8,5 ms, neues Spiel 28,5 s, 2.940 statt 336 Darstellungs-Chunks im Sichtbereich; Tal 256 m Takt Ø 15,2 ms; experimentell 512 m Takt Ø 58 ms. Tabelle und Entscheidung: `docs/world_expansion.md` Abschnitt 20, Plan E19.
- **Bildzeiten auf Grafikkarte: nicht verifiziert – Test beim Nutzer.** Startbildschirm → „Leistungsprobe (Messszene)“ → „Standardmessung“ auf GTX 1660 Ti und RTX 3080; Bericht `benchmark_report.txt` (Windows: `%APPDATA%\Godot\app_userdata\Pflanzenwesen\`). Ergebnisse hier eintragen:

| PC | Profil | Bildzeit Ø / 99 % (Flug) | Grafikkarte Ø | Simulation Ø je Takt | Datum |
|---|---|---|---|---|---|
| GTX 1660 Ti | Weite Landschaft 0,50 m | ausstehend | | | |
| GTX 1660 Ti | Weite Landschaft 0,25 m | ausstehend | | | |
| RTX 3080 | Weite Landschaft 0,50 m | ausstehend | | | |
| RTX 3080 | Weite Landschaft 0,25 m | ausstehend | | | |

## Gesamtergebnis (Alpha 1.2 – Große Welt I, 04.12.2026)
| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| Ausgangsbasis Alpha 1.1 vor jeder Änderung (03.12.2026) | **564/564** (459,5 s) | **564/564** (454,0 s) |
| Projektimport, `tools/check_scripts.gd` | ohne Fehler | – |
| `tests/run_tests.gd` vollständig (inkl. 10-Minuten-Dauerlauf Lichtung, 10-Minuten-Lauf Standardkarte, Beobachtungsläufe, Szenentests) – Lieferstand | **792/792** (971,7 s) | **792/792** (987,0 s) |
| davon Alpha 1.2 (`tests/test_world_large.gd`, `[Große Welt]`) | **212/212** | **212/212** |
| davon neue Szenenprüfungen (Spielszene „Weite Landschaft“, Messszene, Neues-Spiel-Dialog 1.2) | grün | grün |
| Start aller 6 Szenen + Testwerkstatt + Testszene Werkzeugkette, je 240 Bilder (`tools/scene_smoke.gd`) | **8/8** | **8/8** |
| Python-Tests (`tools/tests`) | **39/39** | – |
| Leitlinie prüfen (`tools/build_leitlinie.py --pruefen`) | bestanden (Alpha 1.2: +0 Erfindungen, nichts zu ändern) | – |
| Versionsvergleich gegen `version/alpha-1.1` | 0 Dateien, Klassen, Funktionen, Prüfungen oder Schlüssel entfernt (`reports/versionsvergleiche/versionsvergleich_alpha-1.1_zu_alpha-1.2.md`) | – |
| Windows-Export (`--export-release "Windows Desktop"`) | Build erzeugt (`Pflanzenwesen.exe` + `.pck`, 6,2 MB); das Spielpaket läuft mit der Linux-Engine: neues Spiel „Weite Landschaft“ und „Lichtung“, je 10 s, Speichern, Laden in eine frische Welt, Prüfung ohne Befund, Version alpha-1.2 | – |

Zwischenstände je Arbeitspaket (nur 4.7.2): `docs/autolauf_protokoll.md` (578 → 792 Prüfungen).

**Nachweis „Lichtung verhaltensgleich zu Alpha 1.1“** (`tools/state_hash.gd`, je 120 s, Startwert 12345, nach jedem Arbeitspaket): Spiel `8a47aa1594d43d4b77048e00`, Testwerkstatt `dfcaaad48d16ffd95d1ff9b5`, Testszene Werkzeugkette `590346b6a35bfeae34110cce` – **identisch** mit Alpha 1.1 (`docs/plan_alpha_1_2.md` Abschnitt 5).

**10-Minuten-Lauf mit 50 Wesen auf der Standardkarte** (`_t20`, headless, 2 Kerne, ohne Kamera = alle Wesen in Zone A): 50 → 50 Wesen, 200 → 200 Nahrungsquellen, 0 feststeckende Handlungen, höchstens 1 Fehlschlag je Wesen, keine Einbahn-Fallen (0 von 75.117 erreichbaren Spalten), Wasser 2.118,5 m³ erhalten, statischer Speicher +18,7 MB (4.5: +19,8 MB), 38 Wesen gehen ≥ 20 m, weitestes 124 m vom Start, gesehene Gebiete Ø 0 → 74 von 324. Takt **Ø 9,48 ms, 99 % 41,8 ms, längster 2,22 s** (4.7.2) bzw. Ø 9,25 ms, 99 % 39,9 ms, längster 2,31 s (4.5); im Lauf von AP12a Ø 8,64 ms. Wasser Ø 4,4 ms je Aufruf. Der längste Takt ist der Bau der Navigationscluster beim ersten weiten Weg (offener Punkt O7).

**Neue Prüfungen (`[Große Welt]`, gezielte Regeltests – keine Aussage über eigenständiges Verhalten außer dem 10-Minuten-Lauf):** Prüflinge Format 6 aus Alpha 1.1 (`_t01`); Speicher-Chunks 8³/16³ gegen dichtes Referenzfeld (`_t02`, `_t03`); Generator `landschaft_v1`: Determinismus, Reihenfolge, Relief, Seen, Bäche, Biome, Startvegetation, Startgebiet, Abweisung fremder Generatorversion (`_t04`–`_t06`); Streaming: Budget, Priorität, Hysterese, Säulenprofil, Änderungen an Chunkgrenzen und in fernen Spalten (`_t07`–`_t09`); Netze und Erzeugung im Hintergrund bitgleich zum Hauptthread (`_t10`, `_t11`); Kartenvorlagen und Vorschau (`_t12`); Spielstand nur geänderter Chunks (`_t13`); hierarchische Navigation, Körpergrößenklassen (`_t14`); Wasser als Modul, aktive Spalten bitgleich (`_t15`); Erkundungswissen (`_t16`); Simulationszonen, nichts verschwindet (`_t17`); Fernsicht, Übersichtskarte, Anzeigen (`_t18`); Blockgröße und Messszene (`_t19`); 10-Minuten-Lauf (`_t20`).

**Nicht verifiziert (Alpha 1.2):**
- **Bildzeiten und Darstellung auf einer Grafikkarte** (Messszene beim Nutzer, Tabelle oben);
- **Start des Windows-Builds unter Windows**;
- **Neues-Spiel-Dialog, Übersichtskarte und Kamera von Hand**;
- weiterhin: echtes Ollama, Animationen als bewegte Bilder.

## Gesamtergebnis (Alpha 1.1 – Fundament, 28.11.2026)
| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| Ausgangsbasis v0.6.1 vor jeder Änderung (`--quick`) | **491/491** (373 s) | – |
| Projektimport | ohne Fehler | ohne Fehler |
| `tests/run_tests.gd` vollständig (inkl. 10-Minuten-Dauerlauf und beiden 10-Minuten-Beobachtungsläufen) | **564/564** (597 s) | **564/564** (584 s) |
| davon Alpha 1.1 (`tests/test_modules.gd`, neu) | **71/71** | **71/71** |
| davon neue Szenenprüfungen (Neues-Spiel-Dialog, Startmeldung mit Karte) | 2/2 | 2/2 |
| Start aller 6 Szenen + Testwerkstatt + Testszene Werkzeugkette, je 240 Bilder (`tools/scene_smoke.gd`) | 8/8 | 8/8 |
| Python-Tests (`tools/tests`) | **39/39** | – |
| Leitlinie prüfen (`tools/build_leitlinie.py --pruefen`) | bestanden (Alpha 1.1: +0 Erfindungen, nichts zu ändern) | – |
| Versionsvergleich gegen v0.6.1 + Roadmap (`tools/compare_versions.py`) | 36 Dateien neu, 0 entfernt, 21 geändert; 3 private Hilfsfunktionen und 1 Testtext als entfernt gelistet und begründet (`reports/versionsvergleiche/README.md`) | – |
| Windows-Export (`--export-release "Windows Desktop"`) | Build erzeugt (`Pflanzenwesen.exe` + `.pck`); das Spielpaket startet mit der Linux-Engine (neues Spiel, 10 s, Speichern, Prüfung ohne Befund) | – |

Nach dem vollständigen Lauf wurde nur noch ein Messwert-Text in `tests/test_modules.gd` gekürzt (irreführende Angabe „bewegte Wesen“); danach liefen die 71 Modul-Prüfungen erneut auf beiden Versionen (71/71).

**Nachweis „Umbau ohne Verhaltensänderung“** (`tools/state_hash.gd`, je 120 s, Startwert 12345): Zustandsprüfsummen vor der ersten Codeänderung und nach dem Umbau **identisch** – Spiel `8a47aa1594d43d4b77048e00`, Testwerkstatt `dfcaaad48d16ffd95d1ff9b5`, Testszene Werkzeugkette `590346b6a35bfeae34110cce` (Beschriftung am 03.12.2026 berichtigt; sie war vertauscht, die Werte sind unverändert). Taktzeit 50 Wesen: 2,89 ms vorher, 2,95 ms nachher (Dauerlauf 600 s im Testlauf: 3,24 ms).

**Neue Prüfungen (`[Module]`, gezielte Regeltests – keine Aussage über eigenständiges Verhalten):**
1. Reihenfolge der 16 Module = Taktreihenfolge v0.6.1; Akteur-Gruppe; zusätzliche Module werden eingeordnet und laufen im selben Pfad; Pause.
2. Registerfehler: Zyklus, unbekannte Abhängigkeit, doppelte ID, stabile Sortierung.
3. Zufallsströme je Modul: reproduzierbar, unabhängig, gespeichert; ein neuer Strom verändert den Ablauf der 50 Wesen nicht.
4. `WorldAccess`: 400 Stichproben gegen die Weltdaten, Oberflächenhöhe, Schreibweg mit Navigation und Protokoll, Ablehnungen, Strahl.
5. Kartenvorlagen: Lichtung = Welt von v0.6.x (Gelände bitgleich), unbekannte und ungültige Vorlagen.
6. Nicht-quadratische Karte 48 × 32 × 80: neues Spiel, 60 s mit 50 Wesen (289 Wegsuchen, 0 fehlgeschlagen), Speichern und Laden.
7. Format 6 im Rundlauf: jeder Abschnitt nach dem Laden identisch, Region mit Chunk-Deltas, Zufallszustände; Abweisung ohne Teil-Laden (4 Fälle); Menü-Kurzinfo.
8. Chunk-Deltas: 299 Zufallsänderungen, Kartenkante, Umrechnung der Format-5-Liste, beschädigte Daten.
9. **Migration 5 → 6 mit drei echten v0.6.1-Spielständen** (normales Spiel, Testwerkstatt, Werkzeugkette mitten in einer Kette): Inhalt, Zeit, IDs, Zufall, Gelände, Wasser; die laufende Kette wird zu Ende geführt; danach Format 6 ohne Migration; veränderte Definitionen und unvollständige Stände abgewiesen.
10. Determinismus: zwei Läufe à 30 s – Zustand und Messwerte je Modul gleich.
11. Abschnittsversionen: Anheben durch das Modul, optionaler Abschnitt fehlt → Startzustand, ungültige Version abgewiesen.
12. Kein Skript außerhalb `scripts/world` greift direkt auf die Zelldaten zu.
13. Zeitmessung je Modul (Anteile = 100 %, abschaltbar), Messwerte je Modul.
14. Definitionen und Version: Karten im Fingerabdruck, „Alpha 1.N“, ausgelieferte Fingerabdrücke v0.6.1 und alpha-1.1 eingetragen, unbekannte abgewiesen.

**Messwerte Alpha 1.1** (headless, 2 Kerne; vollständig in `docs/world_expansion.md`): Simulationstakt Ø 2,95 ms (99 % unter 6,4 ms); größte Anteile Handlungen 41 %, Wahrnehmung 26 %, Leben 22 %; Netz + Kollision 9,6 ms je Chunk; Wegsuche quer über die Karte Ø 8,5 ms; Wasserschritt 2,5 ms; Arbeitsspeicher 111 MB; Spielstand 1,1 MB.

**Nicht verifiziert (Alpha 1.1):**
- **Bildzeiten und Darstellung auf einer Grafikkarte** (keine in der Arbeitsumgebung);
- **Start des Windows-Builds unter Windows**;
- **Neues-Spiel-Dialog von Hand** mit Maus und Tastatur (der Szenentest ruft dieselben Funktionen auf);
- weiterhin: echtes Ollama, Animationen als bewegte Bilder.

## Gesamtergebnis (Prompt 6B)
| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| Ausgangsbasis v0.6.0 vor jeder Änderung (24.11.2026) | **432/432** | **432/432** |
| Projektimport | ohne Fehler | ohne Fehler |
| `tests/run_tests.gd` vollständig (inkl. 10-Minuten-Dauerlauf, 10-Minuten-Werkstattbeobachtung, 10-Minuten-Arbeitsbeobachtung) | **491/491** (566 s) | **491/491** (582 s, frischer Ordner) |
| davon Arbeitsketten und Arbeitsposen (`tests/test_work_chain.gd`, neu) | **54/54** | **54/54** |
| davon Szenentest Testszene Werkzeugkette (neu) | **4/4** | **4/4** |
| davon Technik (`tests/test_technology.gd`, Prompt 6, unverändert) | **71/71** | **71/71** |
| Start aller 6 Szenen + Testwerkstatt + Testszene Werkzeugkette headless, je 240 Bilder (`tools/scene_smoke.gd`) | 8/8, 0 Fehler, 0 Warnungen | 8/8, 0 Fehler, 0 Warnungen (frischer Ordner, Import ohne Fehler) |
| Python-Tests (Importer, Importkonfiguration, beide Erfindungskataloge, Versionsvergleich) | **23/23** | – |
| Versionsvergleich gegen v0.6.0 (`tools/compare_versions.py`) | 0 Dateien, Klassen, Funktionen oder Schlüssel entfernt; 2 Testprüfungs-Texte geändert (begründet); 51 neue Dateien, 63 geänderte (`reports/versionsvergleiche/versionsvergleich_v0.6.0_zu_v0.6.1.md`) | – |
| Bildschirmfotos Testszene Werkzeugkette (`tools/capture_work_chain.gd`, Software-Rendering) | 15 Bilder (lagern, bauen, schmelzen), ohne Fehler (nur fehlende Audioausgabe der Umgebung gemeldet); 10 davon in `docs/screenshots/` | – |

**Neue und geänderte Prüfungen:**
- `tests/test_work_chain.gd` (neu, 54 Prüfungen): Arbeitsposen-Geometrie, Körpergrenzen, die drei Ketten, sieben Fehlerfälle, Unterbrechung, Speichern/Laden, Schlagkontakt, normales Spiel, Modellvorschlag und Modellanfrage (SIMULIERT), Beobachtungslauf, Excel-Abgleich, aktivierte Erfindungen, Erfindungskatalog, Migration 4→5 mit beiden echten v0.6.0-Spielständen.
- Szenentest Testszene Werkzeugkette (neu, 4 Prüfungen); eine neue Prüfung „ausgelieferte Definitionen v0.6.1“.
- 3 bestehende Prüfungen angepasst und im CHANGELOG begründet: Werkstatt-Griffpunkt (strenger), Migrationsstufen (1→2→3→4→5), Fingerabdruck v0.6.0 (jetzt am echten v0.6.0-Spielstand geprüft).
- Ein erster vollständiger Lauf auf 4.7.2 ergab 488/490: genau diese zwei veralteten Migrationsprüfungen schlugen fehl (Stufen 1→2→3→4 bzw. Fingerabdruck v0.6.0 gegen die neuen Definitionen). Sie wurden angepasst. Nach den Bildschirmfotos wurden noch die Knopfbeschriftungen und die Größe der schwebenden Beschriftungen geändert; die Läufe oben sind die vollständigen Läufe auf dem **ausgelieferten** Stand.

## Roadmap und Alpha-Plan der Leitlinie (25.11.2026, keine neue Spielversion)
| Lauf | Ergebnis |
|---|---|
| Python-Tests (`python3 -m unittest discover -s tools/tests`), davon 16 in `tools/tests/test_leitlinie.py` | **39/39** |
| Nachrechnen der Leitlinien-Excel mit LibreOffice (inkl. Blätter „Alpha-Plan“, „Alpha-Zeitalter“) | 7.779 Formeln, **0 Fehler** |
| Formelwerte gegen die Python-Zählung (zusätzlich: Alpha-Spalte, Alpha-Rang, Alpha-Plan je Version, Matrix Zeitalter × Version) | 0 Abweichungen |
| Sichtprüfung der neuen Blätter als PDF | lesbar, Farbskala der Matrix korrekt |

Godot-Tests wurden nicht erneut ausgeführt: Am Spiel hat sich nichts geändert.

## Leitlinien-Excel „Steinzeit → Zukunft“ (25.11.2026, keine neue Spielversion)
| Lauf | Ergebnis |
|---|---|
| Python-Tests (`python3 -m unittest discover -s tools/tests`), davon 15 neu in `tools/tests/test_leitlinie.py` | **38/38** |
| Quellenprüfung `python3 tools/build_leitlinie.py --pruefen` | 2.680 Erfindungen, 24 Zeitalter (54–192 je Zeitalter), 0 Fehler |
| Nachrechnen der Excel mit LibreOffice (`recalc.py` des xlsx-Werkzeugs) | 7.157 Formeln, **0 Fehler** |
| Formelwerte gegen die Python-Zählung (alle Zählspalten, Kennzahlen, Zwischenschritte, Lücken, Prompt-Abgleich, Katalog) | 0 Abweichungen |
| Auswahl geändert (Werkzeugformen dazu, Erz ab, Großbuchstabe „X“) und neu gerechnet | Ergebnis gleich der Python-Zählung |
| Sichtprüfung als PDF (Vorschau mit verkleinerter Erfindungsliste) | Kopfzeilen, Spaltenbreiten, Farben, Diagramme lesbar |

Godot-Tests wurden nicht erneut ausgeführt: Am Spiel (Code, Daten, Szenen) hat sich nichts geändert.

## Prompt 6B – Werkzeug- und Materialkette (gezielt in der Testszene ausgelöst)
Alle drei Ketten laufen über dieselben Handlungen wie im normalen Spiel (`WorkSystem` → `DecisionSystem`-Option bzw. `WorkSystem.tick` → `ActionExecutor`). Messwerte aus `tests/test_work_chain.gd` (Startwert fest) und `tools/probe_work_chain.gd`.

| Kette | Ergebnis | Messwerte |
|---|---|---|
| **lagern** | abgeschlossen | Hammer #159 aus Stiel, Steinkopf und Fasern gebunden (eigene ID); ausgerüstet ohne Kopie; großer Stein 2,7 kg nach **16 Schlägen mit genau 16 Kontakten** zerbrochen; 2 Bruchstücke, Masse 2,700000 kg von 2,700000 kg, Wärmeenergie erhalten; beide Stücke eingelagert, das schwerere (1,80 kg) **zweihändig** getragen; Gesamtmasse der Welt 23,135787 → 23,135787 kg; Wissen verbucht (Binden, Schlagen, Lagern); Audit leer. Probe: abgeschlossen nach **59,5 s** Spielzeit. |
| **bauen** | abgeschlossen | Steinreihe 3/3 aus realen Steinen (Bruchstücke + vorhandener Stein), zusammenhängend; Funktion aus den Teilen gemessen („markiert eine Linie am Boden, Höhe 0,11 m; kein Hindernis für die Wegsuche“); verbaute Teile nicht mehr greifbar; Masse erhalten. Probe: **66,9 s** Spielzeit; Reihe 0,44 m lang, 0,108 m hoch, 3,839 kg. |
| **schmelzen** | abgeschlossen | Kupfer mit dem Hammer **kalt verformt** (Dehnung 0,042, kein Bruch); Stücke in den Tiegel, im Testofen geschmolzen, vor dem Gießen vereinigt; **Guss 0,1671 kg von 0,1671 kg**; Kupfermasse gesamt erhalten. Testofen = Testausrüstung. Probe: **185,0 s** Spielzeit. |

**Sichtbarkeit (Geometrie gemessen, Aussehen nur als Standbild):**
- Arbeitsposen: Die Gelenkkette der Animation trifft die `WorkPose`-Kontaktpunkte in 42 Posen (beide Seiten, Schlag/Einsetzen/Gießen) mit größter Abweichung 0,0000 m. Ziele von Bodenhöhe bis 0,2 m sind erreichbar.
- Schlag in der Simulation: 6 Kontakte gemessen, sichtbarer Hammerkopf höchstens **0,022 m** vom Ziel (Grenze 8 cm); Phasen Anlauf → Ausholen → Kontakt → Rückkehr; **0,0000 m** Fußgleiten während der Arbeit.
- Szene: Hammer-Modell sitzt am Griffpunkt der animierten Hand (Abweichung 0,0000 m), Kopf beim Kontakt 0,022 m vom Ziel.

## Prompt 6B – Fehlerfälle (gezielt ausgelöst)
| Fall | Verhalten (gemessen) |
|---|---|
| Fehlendes Material | Fasern entfernt → „Nicht planbar: Bauteile für einen Hammer fehlen: Fasern nicht bekannt“ |
| Blockierter Weg | Lager ummauert → Kette „fehlgeschlagen“, Grund „Weg blockiert: Wegsuche … abgebrochen“; Getragenes danach abgelegt |
| Fehlender Arm | rechter Unterarm entfernt → Hammer **einarmig** gebunden (Variante, länger, weniger straff); zu breites Stück (0,11 m) mit Begründung „eine zweite greiffähige Hand fehlt“ liegen gelassen; Schlag weicht auf die linke Hand aus; entfernte Teile werden nie bewegt |
| Zu schwer | Block 17,5 kg → „Auch mit beiden Händen zu schwer (17,50 kg > 4,60 kg)“, kein Tragen, keine Teleportation |
| Unterbrechung | Schlagfolge abgebrochen, ausgeführte Schläge bleiben wirksam (Schaden 0,132 bleibt), Kette pausiert, nach 2 s fortgesetzt und abgeschlossen – ein Hammer, Stücke genau einmal eingelagert |
| Ungeeignetes Schmelzgut | Holz nicht in den Tiegel („brennbar; Verbrennung ist noch nicht simuliert – Schmelzen abgewiesen“), Kupfer wird geschmolzen |
| Fehlende Wärmequelle | Testofen entfernt → „Nicht planbar: keine Wärmequelle: Ofen #157 fehlt“ |
| Speichern/Laden mitten in der Kette | Kette, Werkzeug und Gehaltenes erhalten (Format 5); Zustand identisch bis auf den Fortsetzungsvermerk; danach abgeschlossen ohne Verdopplung, Masse erhalten |
| Graben/Verdichten | als Pose vorbereitet, Handlung abgewiesen („es gibt noch keine Grabhandlung (Weltarchitektur-Zusatz)“) |

**Normales Spiel:** Arbeitssystem aktiv, aber ohne Testausrüstung, Lager, Baustelle oder Kette beim Start. Mit Göttermenü-Material läuft dieselbe Kette (WorkSystem → Handlungen) und wird abgeschlossen; Audit leer.

**Modell (SIMULIERT):** Eine gescheiterte eigene Kette löst eine Anfrage `work` aus. Der Vorschlag wird geprüft und nur als Option abgelegt (noch keine Handlung). Gewählt wird er wie jede andere Option; ausgeführt nur über Spielhandlungen (2 Stücke real eingelagert, Herkunft „Modellvorschlag (SIMULIERT, geprüft)“). Abgewiesen: erfundener Schritt (Stufe 5), unbekannte ID (Stufe 3), erfundenes Feld (Stufe 2), `teleport`, unbekannter Gegenstand #999999.

## Prompt 6B – Beobachtungslauf (eigenständiges Verhalten, Messwert)
**Arbeits-Beobachtungslauf 600 s** in `run_tests.gd` (Testszene, ein Wesen, Verhalten AN **nach** einer gezielt ausgelösten ersten Steinreihe und neu hingelegten Steinen): autonom gestartete Ketten **1**, abgeschlossen **1** (#2 „bauen“, 3 Stücke verbaut); Wesen lebt, Hunger am Ende 23 %.
- Das Wesen hat **von selbst** eine Kette „bauen“ gewählt (Anlass: eigene Erfahrung mit Steinreihen, Kompetenzerleben) und abgeschlossen.
- **Nicht beobachtet:** eigenständiges Lagern, eigenständiges Schmelzen, ein ganz ohne Vorgeschichte begonnenes Bauwerk. Das ist ein Messwert, kein Fehler – es gibt keine Pflicht zur Entdeckung.
- Gezielt ausgelöste Ketten (Tabelle oben) und dieser Lauf sind getrennt ausgewiesen; die Herkunft steht an jeder Kette („gezielt ausgelöst“ / „eigener Bedarf“ / „Modellvorschlag“).

## Prompt 6B – Excel-Abgleich
- Importkonfiguration `design/import_config/datenbasis_korrekturen.json`: 5 Korrekturen (Kupfer-Voxeltyp → MAT111, Wasser-Voxeltyp → MAT206, MAT_Erde/Gras/Holz → soil/plant_tissue/wood) und Projektentscheidungen (Voxelgröße überstimmt, Fortpflanzungszeilen nicht übernommen, Setzling-Ernährung dokumentiert). Neuimport: **1 Fehler** (vorher 4 abgewiesene Zeilen), 319 Warnungen (`reports/import_report.md`). Die Original-Excel wurde nicht verändert.
- Erfindungskatalog „echte Namen“: 5.862 Quellenzeilen → 2.785 Einträge (nur gleicher Name + gleiche Kategorie zusammengefasst), alles „catalog“, **0 Startverfahren** (`reports/inventions_real_import_report.md`).
- Aktivierte Erfindungen: 8 Definitionen, alle Handlungen, Materialien, aktiven Animationen, Spielparameter und Katalogverweise existieren (Konsistenztest).

## Gesamtergebnis (Prompt 6)
| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| Ausgangsbasis v0.5.1 vor jeder Änderung | **354/354** | **354/354** |
| Projektimport | ohne Fehler | ohne Fehler |
| `tests/run_tests.gd` vollständig (inkl. 10-Minuten-Dauerlauf und 10-Minuten-Werkstattbeobachtung) | **432/432** | **432/432** |
| davon Technik (`tests/test_technology.gd`) | **71/71** | **71/71** |
| davon Szenentest Testwerkstatt | **7/7** | **7/7** |
| Start aller 6 Szenen + Testwerkstatt headless, je 240 Bilder (`tools/scene_smoke.gd`) | 7/7, 0 Fehler, 0 Warnungen | 7/7, 0 Fehler, 0 Warnungen |
| Python-Tests (Importer, Erfindungskatalog, Versionsvergleich) | **17/17** | – |
| Versionsvergleich gegen v0.5.1 (`tools/compare_versions.py`) | 0 Dateien/Klassen/Funktionen/Schlüssel entfernt; 2 Testprüfungen umbenannt (begründet) | – |
| Bildschirmfotos Testwerkstatt (`tools/capture_workshop.gd`, Software-Rendering) | 6 Bilder, ohne Fehler (nur fehlende Audioausgabe der Umgebung gemeldet) | – |

**Neue und geänderte Prüfungen:**
- `tests/test_technology.gd` mit den Abnahmetests (1)–(15), (3b) Zusammentragen und dem Beobachtungslauf;
- Szenentest Testwerkstatt;
- 5 bestehende Prüfungen angepasst und im CHANGELOG begründet: Materialliste, Materialanzahl, Migrationsstufen, Fingerabdruck v0.6.0, Portsuche im Spielstand.

## Prompt 6 – Abnahmetests (gezielt in der Testwerkstatt ausgelöst)
| Nr. | Prüfung | Messwert |
|---|---|---|
| 1 | „Hammer“ mit weichem Kopf: Name ändert nichts; Bewertung sagt Zerfall voraus, er tritt ein; erster Schlag exakt wie vorhergesagt | Steinkopf ε 0,0391 nach 4 Schlägen; „Hammer“ 0,0032 (1. Schlag), danach trifft der Holzstiel |
| 2 | Stein in der Hand vs. bloße Hand | 16 Schläge: Stein ε = 0,0371 (Höhe 20 → 19,27 mm); Hand ε = 0,0083 plus Handschaden |
| 3 | Verbinden: Masse exakt, Fasern Teil des Verbunds, falsches Bindemittel und falsche Methode abgewiesen | 16 g Fasern → Belastbarkeit 3,24 J/Schlag (Geschick 45 % beim 1. Versuch) |
| 3b | Verstreute Teile (2 m) werden zusammengetragen, dann verbunden; gescheiterte Versuche gemerkt | 2 × „hintragen und ablegen“ + verbinden, Masse exakt |
| 4/5 | Überlast bricht die Verbindung, alle Teile genau einmal erhalten, Fasern zerrissen, Stiel bleibt in der Hand; Steinbruch erhält Masse und Wärme | Kopf 0,58 kg mit 5 g Fasern: 0,109 J < Rückprall 1,42 J → Bruch beim 1. Schlag |
| 6 | Δε = W/(σ(ε)·V) exakt; Verfestigung; Risse jenseits ε 1,6; Stein: Schaden = W/(m·Zähigkeit) | – |
| 7 | Kupfer schmilzt nicht bei 40 W/120 s; schmilzt erst nach ausreichender Zufuhr | Probe 0,140 kg braucht 86 597 J; zugeführt bis flüssig 464 042 J (Tiegel und Verluste eingeschlossen) |
| 8 | Gießen erhält Masse und Energie exakt; Gesamtbilanz (Objekte + Umgebung + Körper − Heizung) geschlossen; Guss erstarrt | Versuch 5 dauert 138 s |
| 9 | Heißer Stein (420 K) nicht greifbar, Verbrennung bilanziert; Schmelze ohne Behälter nicht greifbar; heißer Griff verhindert das Gießen; Reflex lässt heiß Gewordenes los | – |
| 10 | Abbruch beim Verformen/Verbinden/Versuch: Zwischenstand bleibt, Energie nicht erstattet, keine Fasern verbraucht vor Abschluss | – |
| 11 | Modellvorschlag (SIMULIERT) → nur ungeprüfte Hypothese; „Generator“, unbekannte ID, erfundenes Material abgewiesen; Evidenz erst durch Versuch | – |
| 12 | Wissen individuell; Wesen außer Sicht bekommt nichts; Tod überträgt nichts | – |
| 13 | Erklären → „gehört“; Vorführung → „zugesehen“ (0 eigene Versuche); Üben → „versucht“/„erfolgreich“; dieselbe Quelle zählt einmal | – |
| 14 | Speichern/Laden mit Werkzeug, Versuchen, Wissen, mitten im Erhitzen; Versuch „unterbrochen“; Erhitzen läuft weiter; Migration echter v0.5.1-Spielstand | – |
| 15 | Normales Spiel ohne Testausrüstung; Göttermenü-Fasern/Stab; Leben läuft weiter | – |

## Prompt 6 – Beobachtungsläufe (eigenständiges Verhalten, keine Auslöser)
**10 min in `run_tests.gd`:** 4 eigene Versuche, alle „untersuchen“, alle abgeschlossen; Versuchszeit A 0 %, B 8 % (Budget 25 %); gegessen 0,60 kg; kein Verfahren entstanden; Audit ohne Befund. Bei 10 min reicht die Zeit für Untersuchungen, aber noch nicht für eigenes Verbinden.

**30 min mit `tools/observe_workshop.gd -- 1800`** (Startwert 12345, 4.7.2). Protokoll: `docs/test_reports/werkstatt_beobachtung_1800s.txt`.
- 14 eigene Versuche, alle abgeschlossen: 12 × untersuchen, dazu 1 × Verbinden durch B.
- **B (Neugier 0,59) hat von selbst** Kopf und Fasern zum Stiel getragen und einen **Kupferkopf** an einen Holzstiel gebunden. Gewählt hat es Kupfer, nicht Stein. Das ist nicht falsch: Kupfer ist ein kompakter, harter Block.
- **A (Neugier 0,33)** kannte das Verfahren danach durch B (Beobachtung oder Mitteilung; das Protokoll unterscheidet das nicht), hat es selbst geübt (Herkunft „Übung“) und ist jetzt ebenfalls auf „erfolgreich“.
- Gegessen: A 0,90 kg, B 1,00 kg. Audit ohne Befund.
- **Vor** den Korrekturen „Zusammentragen“ und „Gedächtnis für Fehlschläge“ scheiterten im selben Lauf alle Verbindungsversuche an der Reichweite. Derselbe Versuch wurde bis zu siebenmal wiederholt.
- Nicht beobachtet wurden: spontanes Schlagen von Kupfer, spontanes Heizen und Gießen, spontanes Erklären oder Vorführen. Das ist ein Messwert, kein Fehler. Es gibt keine Pflicht zur Entdeckung.

## Gesamtergebnis (Prompt 5)
| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| Projektimport | ohne Fehler | ohne Fehler |
| `tests/run_tests.gd` vollständig (inkl. 10-Minuten-Dauerlauf) | **354/354** (334 s) | **354/354** (328 s) |
| davon KI/Gespräche/Hörensagen/Format 3 (`tests/test_ai.gd`, SIMULIERT + Attrappe) | **60/60** | **60/60** |
| Start aller 6 Szenen headless, je 240 Bilder (`tools/scene_smoke.gd`) | 0 Fehler, 0 Warnungen | 0 Fehler, 0 Warnungen |
| Python-Importertests | **15/15** | – |
| Bildschirmfotos mit Grafik (`tools/capture_living.gd`, KI-Panel im SIMULIERT-Modus) | 13 Bilder, ohne Fehler | – |
| Live-Werkzeug `tools/ollama_live_test.gd` | nur gegen die **Attrappe** gelaufen (Werkzeugprüfung, `docs/test_reports/ollama_live_test_gegen_ATTRAPPE.txt`) | – |
| **Live-Tests 1–5 mit echtem Ollama** | **nicht ausgeführt** | **nicht ausgeführt** |

**Aufteilung der 354 Prüfungen:** Physik 69 · Welt 36 · Wesen/Vorschau 30 · Lebenssimulation 68 · Geist/Soziales/Göttermenü/Migration 39 · **KI/Gespräche 60 (neu)** · Szenentests 52 (neu: KI-Panel und Gesprächsansicht öffnen sich ohne Dienst).

## Prompt 5 – Tests mit kontrolliertem (SIMULIERTEM) Testdienst
Geforderte Fälle aus Prompt 5, Abschnitt 17 – alle bestanden auf 4.7.2 und 4.5:
| Fall | Prüfung |
|---|---|
| Gültiger Plan über das Handlungssystem | Gehen → Aufnehmen → Essen tatsächlich ausgeführt, Plan „abgeschlossen“, Entscheidungsquelle „modellplan“, Bilanz geschlossen |
| Unbekannte IDs | abgelehnt in Stufe 3, kein Plan |
| Verbotene Handlungen | `create_food`, `build_generator` abgelehnt in Stufe 5; keine Nahrung, keine Objekte |
| Erfundenes Material | Zusatzfeld `material` abgelehnt in Stufe 2; Freitext über Gold/Fahrzeug bewirkt nichts |
| Veraltete Antwort nach Laden/Zurücksetzen | offene Anfrage beim Beenden der Welt abgebrochen; späte Antwort mit alter Sitzungsnummer verworfen und gezählt |
| Tod des Akteurs | laufende Anfrage abgebrochen, aktiver Plan „abgebrochen“ |
| Pause | keine Sendungen; eingetroffene Antwort bleibt im Eingang; nach dem Fortsetzen geprüft und angewendet |
| Zeitüberschreitung | Simulation läuft 12 s weiter, Wesen entscheidet lokal, genau 1 Wiederholung, danach „fehlgeschlagen“, kein Plan |
| Keine fremden Erinnerungen | Kontext enthält nur eigene Erinnerungen; keine Persönlichkeitswerte anderer, keine Spielerabsicht, kein Technologiekatalog; Größe begrenzt |
| Hörensagen gekennzeichnet | nicht im Nahrungsgedächtnis, keine Überzeugungsänderung, Wesenfenster zeigt HÖRENSAGEN |
| Weitererzählen ≠ unabhängig | A→B→C und A→C: unabhängig 1, weitererzählt 1; eine echte zweite Beobachtung ergibt unabhängig 2 |
| Keine doppelten Ressourcen | Bilanz und Prüfung nach Plänen und Gesprächen ohne Befund |

Zusätzlich: Einstellungen (nur lokal, Schlüssel nie gespeichert), Client nur Abfragen, Warteschlange (Länge, Duplikate, Verdrängung, Priorität, Fairness, Ablauf, Wiederholung), Unterbrecher nach 3 Fehlern und Wiederherstellung, Modell fehlt, kein Modell gewählt, ungültiges JSON, leere Antwort, fremde Anfrage-ID, unmögliche Schrittfolge, kritischer Hunger, gegessenes Planziel (kein Ersatzobjekt, Signatur gesperrt), Prüfstatus bestätigt/veraltet/widersprochen/Fehler, Vertrauensänderung, Prüfung eines Hinweises durch hungriges Wesen, Sicherheit auf eigene begrenzt, Täuschung nicht möglich, Format-3-Rundlauf, Migration 2→3 mit echtem v0.4.0-Spielstand, Welt ohne Ollama, echter HTTP-Weg zu geschlossenem Port und zur Python-Attrappe.

**50 Wesen, SIMULIERT, 180 s, 1,5 s Antwortzeit, 8 Anfragen/min:** gesendet 24 (= Ratengrenze), angenommen 23, abgelehnt 1 (Prüfung), Anlässe: 23 Gesprächsgelegenheiten, 8 knappe Wahlen; Abstand je Wesen eingehalten, Warteschlange ≤ 16, Prüfung ohne Befund. Das sagt nichts über ein echtes Modell aus.

**Fehler, die die Tests gefunden haben (behoben):**
- HTTP-Antworten kamen leer an: `PackedByteArray` ist ein Werttyp – angehängte Daten gingen verloren.
- Server, die nach der Antwort schließen, galten als Verbindungsfehler: jetzt wird vor dem nächsten `poll()` gelesen.
- Ein bereits erfüllter Planschritt („hingehen“, schon dort) ließ das Wesen bis zur nächsten Entscheidung ruhen: erfüllte Schritte werden jetzt sofort abgehakt.
- Die KI-Fähigkeit eines Wesens wurde nie gesetzt (keine automatischen Anfragen): jetzt fest aus dem Körper-Startwert.

## Dauerlauf 10 Minuten mit 50 Wesen (Prompt 5, KI aus, lokale Gespräche an)
| Prüfpunkt | 4.7.2 | 4.5 |
|---|---|---|
| Laufzeit-, Bilanz-, Reservierungs- und Geistesprüfung jede Minute | ohne Befund | ohne Befund |
| Feststeckende Handlungen / Fehlschlagschleifen | 0 / höchstens 3 je Wesen | gleich |
| Anfragen / erfolgreich / fehlgeschlagen / abgewiesen | 6803 / 6711 / 28 / 15 | gleich |
| Lebend nach 10 min / gegessen / Rest | 50 / 19,3 kg / 16,5 kg | gleich |
| Speicher | +53 Objekte, +14,8 MB | +14,9 MB |
| Simulationstakt Ø / max | 3,43 ms / 24 ms | 3,20 ms / 59 ms |

**Vergleich auf derselben Maschine am selben Tag** (`smoke_life.gd -- 600`, 4.7.2): v0.4.0 **2,97 ms**/Takt, v0.5.0 **3,03 ms**/Takt (+2 %). Die höheren Werte gegenüber dem Bericht vom 19.11. (2,18 ms) liegen an der langsameren Umgebung, nicht am Code. Lokale Gespräche in 10 min: 53 (alle zugestellt); Hörensagen danach: 23 „selbst beobachtet“, 2 „bestätigt“, 3 „nicht prüfbar“.

# Ergebnisse aus Prompt 4 (19.11.2026)

## Gesamtergebnis
| Lauf | Godot 4.7.2 | Godot 4.5 |
|---|---|---|
| Projektimport | ohne Fehler | ohne Fehler |
| `tests/run_tests.gd` vollständig (inkl. 10-Minuten-Dauerlauf) | **293/293** (188 s) | **293/293** (188 s) |
| Start aller 6 Szenen headless, je 240 Bilder (`tools/scene_smoke.gd`) | 0 Fehler, 0 Warnungen | 0 Fehler, 0 Warnungen |
| Python-Importertests (Excel + Erfindungskatalog) | **15/15** | – |
| Bildschirmfotos mit Grafik (`tools/capture_living.gd`) | 10 Bilder, ohne Fehler | – |
| 30-Minuten-Lauf ohne Grafik (`tools/smoke_life.gd -- 1800`) | ohne Befund, Speicher begrenzt | – |

**Aufteilung der 293 Prüfungen:**
- Physik 69
- Welt 36
- Wesen/Vorschau 30
- Lebenssimulation 68
- **Geist/Soziales/Göttermenü/Migration 39 (neu)**
- Szenentests 51 (davon neu: Göttermenü, Vergleich, getrennte Ebenen, Eingriffe nach Speichern/Laden, Geistlabor im Menü)

Die einzige ERROR-Zeile im Protokoll („EntityRegistry: doppelte ID 5 abgewiesen“) ist beabsichtigt: Ein Physiktest prüft genau diese Abweisung.

## Prompt 4 – kontrollierte Szenarien (je 3 Startwerte: 101, 202, 303)
Die Szenarien liegen in `scripts/lab/mind_scenarios.gd` und sind im Spiel unter „Geistlabor (Testbereich)“ sichtbar ausführbar.

**Geskriptet:** Verhalten aus, Handlungen und Eingriffe direkt per Code. Das ist **Funktionsprüfung**, nicht spontanes Verhalten (dazu unten).

| Szenario | Teilprüfungen | Kernergebnis (Startwert 101) |
|---|---|---|
| A Individuelle Erfahrung | 18/18 | a erhält Hilfe von c, b wird von c abgelehnt. Vertrauen a→c 0,71, b→c 0,56. Die Bedeutung der eigenen Hilfe (0,68) liegt über der nur beobachteten (0,23). Die Ablehnung senkt das Vertrauen nur leicht (0,59 → 0,53). |
| B Hilfe | 15/15 | 0,1 kg Portion tatsächlich übertragen, beim Geber abgezogen, während der Übergabe nicht essbar; Bilanz geschlossen. Empfänger→Geber Vertrauen ↑ und „Hilfe erhalten 1“; Geber→Empfänger unverändert (gerichtet). |
| C Verdecktes Ereignis | 15/15 | Ein Wesen 22 m entfernt: keine Erinnerung, keine Beziehungsänderung, keine Deutung. Empfänger und nahes Wesen haben es wahrgenommen. Heilen ohne Verletzung wird abgewiesen. |
| D Belohnungsassoziation | 18/18 | „Arme heben“, 1 s später Gabe, 6×: Häufigkeit 0,67 → 0,87, Konfidenz 0,20 → 0,58 (nach einer Gabe ≤ 0,2), Vorteil zur Grundhäufigkeit +0,41. Die Kontrolle mit Gabe 20 s später ergibt keine Erwartung. Der Beobachter bildet „nach Geste eines anderen“. Zuordnung: Arme heben 0,92, Warten (8 s früher) 0. |
| E Widerspruch | 12/12 | 8× ohne Gabe: Häufigkeit 0,87 → 0,40, größter Schritt 0,106 (begrenzt), 8 Gegenbeispiele, Vorteil 0,41 → 0,17 |
| F Ähnlichkeit und Erfahrung | 9/9 | Ähnlichkeit 0,93 vs 0,41 → Anfangsvertrauen 0,61 vs 0,55. Nach 3 Hilfen des Unähnlichen 0,81 vs 0,61. |
| G Speichern/Laden | 15/15 | Geist, Eingriffsprotokoll, Materialstücke, Bitten und Bilanz gleich; gelernte Bewertung nach dem Laden gleich. Unter 4.5 gleich innerhalb von 10⁻¹² relativ. |

**Weitere Prüfungen (Auswahl):**
- **Persönlichkeit:** reproduzierbar, begrenzt, Mittel 0,499 über 1000 Werte; unverändert nach Ereignissen.
- **Hilfsbereitschaft:** hilfsbereit → geben, wenig hilfsbereit → ablehnen; sehr hungrig gibt nicht ab.
- **Gelernte Vorliebe:** Sie wird versorgt gewählt (`repeat:raise_arms`), bei kritischem Hunger gewinnt `seek_food`.
- **Erklärbarkeit:** Entscheidungen protokollieren ihre Beiträge; Zielbindung, Vorschlags-Schnittstelle (begrenzt, unbekannte Ziele abgewiesen) und Wartezeit gegen sofortige erneute Bitte sind geprüft.
- **Wert eines Geschenks:** hungrig 0,92, satt und vorsichtig −0,04.
- **Göttermenü:**
  - keine Platzierung im Baum, im Körper oder außerhalb; Mengen und Materialien begrenzt;
  - die Vorschau zeigt alle vier Angaben;
  - Nahrung wird extern bilanziert, Material hat die Masse Dichte × Volumen (Kupfer 15,5 kg);
  - Heilen 0,60 → 0,20 Schaden, der Unterarm bleibt fehlend; Heilen von Toten wird abgewiesen;
  - IDs 1, 2, 3.
- **Privatsphäre:** Das zugeordnete Ereignis gelangt nicht in den Geist. Nach Leeren des Ereignisprotokolls bleibt der Geist unverändert.
- **Pause** stoppt das Lernen.
- **Erinnerungen:** Kapazität 64 (238 vergessen); bei der Verdichtung bleibt die Sicherheit beim Minimum.
- **Migration** mit einem echten v0.3.0-Spielstand (50 Wesen, Prothese, Verletzung, ein toter):
  - Original gesichert, Körper und Zustände gleich, Persönlichkeit reproduzierbar;
  - Geist leer, kein Spawner-Aufruf, die Simulation läuft weiter;
  - ein Format-1-Stand mit veränderten Definitionen wird abgewiesen.

## Spontanes Verhalten (nicht geskriptet)
**10 Minuten, 50 Wesen, Startwert 12345, normales Spiel:**
- **Soziales:** 16 Bitten, 2 Gaben auf Bitte, 9 Ablehnungen, 4 verfallen; 13 unaufgeforderte Angebote, davon 6 angenommen.
- **Ereignisse:** 495 verteilte Ereignisse, 8467 Sichtstrahlen, 5901 Beobachtungen.
- **Geist am Ende:** 2000 Erinnerungen und 177 Überzeugungen in 50 Wesen.

Teilen entsteht vor allem, wenn versorgte, hilfsbereite Wesen eine Portion tragen und ein hungriges, geselliges Wesen in der Nähe ist. Bei reichlich Nahrung in der Nähe gehen die meisten lieber selbst zur Quelle (Wegkosten).

**Gefundene und behobene Fehler:**
- Die Konsistenzprüfung im 10-Minuten-Lauf fand zwei Portionen, deren Träger sie „nicht hielt“: Ein laufendes Aufnehmen überschrieb eine gerade erhaltene Gabe. Behoben: `hands_full`; zusätzlich nimmt ein Empfänger, der gerade mit Nahrung beschäftigt ist, nichts an.
- Im 30-Minuten-Lauf hörten hungrige Wesen nach erschöpfter Nahrung nach 3 Erkundungen ganz auf zu suchen. Das war eine Regression gegenüber Prompt 3 und ist behoben (8 s warten, dann erneut suchen).

## Dauerlauf 10 Minuten mit 50 Wesen (in `run_tests.gd`)
| Prüfpunkt | 4.7.2 | 4.5 |
|---|---|---|
| Laufzeit-, Bilanz-, Reservierungs- und Geistesprüfung jede Minute | ohne Befund | ohne Befund |
| Feststeckende Handlungen / Fehlschlagschleifen | 0 / höchstens 2 je Wesen | 0 / höchstens 2 |
| Anfragen / erfolgreich / fehlgeschlagen / abgewiesen | 6804 / 6716 / 17 / 21 | gleich |
| Lebend nach 10 min / gegessen / Rest | 50 / 18,3 kg / 17,3 kg | gleich |
| Speicher | +56 Objekte, +13,7 MB statisch | +13,8 MB |

### Speicher über 30 Minuten (`smoke_life.gd -- 1800`, 4.7.2)
| Zeit | statischer Speicher | Erinnerungen gesamt | Überzeugungen gesamt | Objekte |
|---|---|---|---|---|
| 0 s | 82,4 MB | 0 | 0 | 2737 |
| 300 s | 90,2 MB | 823 | 103 | 2792 |
| 600 s | 96,0 MB | 2034 | 181 | 2793 |
| 900 s | 99,2 MB | 2697 | 248 | 2792 |
| 1200 s | 101,3 MB | 2983 | 309 | 2787 |
| 1770 s | 101,4 MB | 3030 | 311 | 2762 |

Der Zuwachs kommt von den Geistesspeichern und **flacht ab**, wenn sie ihre Kapazität erreichen (64 Erinnerungen je Wesen, höchstens 3200). Es gibt kein unbegrenztes Wachstum.

**Ökologie:** Nach etwa 20 Minuten ist die Nahrung aufgebraucht, danach verhungern Wesen (bis 29,5 Minuten 24 von 50). Das war schon in Prompt 3 so und ist kein ausgeglichenes Ökosystem.

## Leistung (gemessen)
| Größe | Wert | Bedingung |
|---|---|---|
| Simulationstakt, 50 Wesen, Mittel über 10 min | **2,18 ms** (4.7.2) / 2,20 ms (4.5) | headless; Prompt 3: 1,87 ms |
| Simulationstakt, schlechtester | 13–18 ms im 10-min-Lauf, einmal 53 ms im 30-min-Lauf | einzelne Spitzen (Wegsuchen + Entscheidungen + Speicherverwaltung) |
| Anteil am 60-Hz-Budget | ≈ 13 % im Mittel | |
| Bildzeit mit Grafik, 50 Wesen | ≈ 300 ms (≈ 3–4 FPS) | **Software-Rendering, keine GPU** – sagt nichts über deine Grafikkarte |

**Bewertung:**
- Wahrnehmung und Entscheidungen bleiben auch mit Geist effizient: Kandidaten kommen aus dem räumlichen Raster, die Takte sind versetzt, Erinnerungen werden nicht in jedem Bild ausgewertet und alle Listen sind begrenzt.
- Eine Unterstützung für 1000 Wesen wird nicht behauptet.

## Bildschirmfotos
`docs/screenshots/screenshot_life_*.png` (neu in Prompt 5: 10 KI-Panel im SIMULIERT-Modus, 11 Wesenfenster mit Modellplan-Option, 12 Gesprächsansicht – mit dem SIMULIERTEN Testdienst aufgenommen):
- 0 Startbildschirm (mit Geistlabor);
- 1 Übersicht;
- 2 Wesen untersuchen (getrennte Ebenen);
- 3 Entwicklermodus;
- 4 Pause;
- 5 Nacht;
- 6 Göttermenü mit Vorschau und zugeordnetem Ereignis;
- 7 Gabe ausgeführt (Leuchtzeichen, „Arme heben“-Symbol);
- 8 Vergleichsansicht;
- 9 Geistlabor mit Szenario D.

Gesehen wurden Standbilder; die Animation „Arme heben“ in Bewegung ist **ungeprüft**.

**Neu in Prompt 6:** `docs/screenshots/screenshot_werkstatt_*.png` (`tools/capture_workshop.gd`, Versuche gezielt ausgelöst, ohne Ollama):
- 1 Testausrüstung;
- 2 Werkzeug (Stiel + Steinkopf) in der Hand;
- 3 verformte Kupferprobe mit Versuchs-/Gegenstandsansicht (Spielerdiagnose und Wahrnehmung getrennt);
- 4 Wissensansicht;
- 5 Schmelze im Tiegel in der Testheizung;
- 6 glühendes Gussstück in der Form.

Die Bilder zeigten drei Darstellungsfehler, die behoben sind (CHANGELOG). Schlagbewegung, Gießen und Abkühlen in Bewegung sind **ungeprüft** (nur Standbilder).

**Neu in Prompt 6B:** `docs/screenshots/screenshot_werkzeugkette_*.png` (`tools/capture_work_chain.gd`, Ketten gezielt ausgelöst, ohne Ollama; die Simulation wird für jedes Bild angehalten, damit Bild und Zustand übereinstimmen). Ausgewählt (alle 15 Bilder entstehen beim Lauf im Benutzerordner):
- 1 Ausgangslage der Testszene mit Bedienfeld;
- 3 Hammer binden (Haltung „Zusammenfügen“);
- 4 Ausholen mit dem Hammer in der Hand;
- 5 Kontakt: Hammerkopf am großen Stein;
- 7 Bruchstück zweihändig tragen (Hammer liegt sichtbar abgelegt);
- 10 Stein in die Steinreihe setzen;
- 11 fertige Steinreihe (3/3);
- 13 Tiegel in den Testofen setzen;
- 14 Gießen;
- 15 Guss in der Form.

Die Bilder zeigten zwei Darstellungsmängel, die behoben sind: abgeschnittene, kaum unterscheidbare Knopftexte im Bedienfeld (jetzt kurze Beschriftungen) und schwebende Beschriftungen, die in Nahansichten das Bild verdeckten (jetzt feste Bildschirmgröße). Bild 7 wirkt aus der Kameraperspektive einhändig; nachgemessen sitzt das Stück mittig zwischen beiden Griffpunkten (seitlich 0,000 m, Griffe bei ±0,126 m, 0,21 m vor dem Körper). Bewegungsabläufe sind **ungeprüft** (nur Standbilder).

## Was nicht geprüft werden konnte
- Windows, echte GPU, Bildrate auf deiner Hardware.
- Bedienung mit Maus und Tastatur von Hand (Klick auf Position im Göttermenü nur über denselben Strahlaufruf getestet).
- Ob die Entscheidungen „natürlich“ wirken – das ist eine Spielgefühl-Frage. Gemessen sind nur Häufigkeiten und Regeln.
