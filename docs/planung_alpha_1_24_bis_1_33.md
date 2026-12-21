# Planung Alpha 1.24 – 1.33: von der Renaissance bis in die Zukunft (Entscheidung D19)

**Stand:** 20.12.2026, nach der Lieferung von Alpha 1.5. **Auftrag des Nutzers (D19):** „schreib diese Updates, schreib
ganz genau, was wir brauchen, guck, was wir haben und welche Erfindungen, damit es gut funktioniert – der
Programmier-Chat macht den Rest.“

Dieses Dokument ist die **Bauvorlage** für die Versionen nach Alpha 1.23. Es sagt je Version, was das Spiel danach
können muss, worauf es aufbaut, welche Materialien, Modelle, Handlungen und Oberflächen nötig sind, wie die Abnahme
aussieht und welche Erfindungen der Leitlinie danach physikalisch möglich werden. Der Programmier-Chat macht daraus zu
Beginn jeder Version wie bisher `docs/plan_alpha_1_N.md` (Bestandsprüfung aus Code und Tests, Entscheidungen,
Aufgabenliste mit Nachweis, Arbeitspakete). Wo dieses Dokument und ein späterer Prompt-Text des Nutzers sich
widersprechen, gilt der Prompt-Text für Inhalte und die Roadmap für die Reihenfolge.

Dazu gehören:
- `docs/ROADMAP_ALPHA.md` – Reihenfolge, Kurzfassung jeder Version, Entscheidungen D1–D19, Änderungsprotokoll;
- `docs/leitlinie_erfindungen_je_version.md` – **vollständige Liste aller 2.680 Erfindungen nach Version** (erzeugt mit
  `python3 tools/leitlinie_je_version.py`), mit Zeitalter, Verfahren und Materialien;
- `tools/leitlinie/vokabular.py` – der Alpha-Plan als Daten (`ALPHA_VERSIONEN`, `ALPHA_PLAN_*`, `PLAN_ENDE = "1.33"`);
- `design/Leitlinie_Steinzeit_bis_Zukunft.xlsx` – Blätter „Alpha-Plan“ und „Alpha-Zeitalter“ bis 1.33.

---

## Inhalt
1. [Was wir haben](#1-was-wir-haben)
2. [Gesamtbild: Zahlen und Zeitalter](#2-gesamtbild-zahlen-und-zeitalter)
3. [Änderungen an früheren Versionen](#3-änderungen-an-früheren-versionen)
4. [Gemeinsame Regeln für 1.24 – 1.33](#4-gemeinsame-regeln-für-124--133)
5. [Die Versionen im Einzelnen](#5-die-versionen-im-einzelnen)
6. [Anhang A: neue Materialien und Richtwerte](#6-anhang-a-neue-materialien-und-richtwerte)
7. [Anhang B: neue Lagerstätten und Weltinhalte](#7-anhang-b-neue-lagerstätten-und-weltinhalte)
8. [Anhang C: neue Module und Spielstand](#8-anhang-c-neue-module-und-spielstand)
9. [Anhang D: Abhängigkeiten](#9-anhang-d-abhängigkeiten)

---

## 1. Was wir haben

### 1.1 Im Spiel (Stand Alpha 1.5, 20.12.2026)
| Bereich | Vorhanden | Wo |
|---|---|---|
| Physik | Massepunkte, Stöße, Wärmeleitung, Phasenwechsel (Schmelzen, Erstarren), Brechen, Teilen und Zusammenführen mit Masse- und Energieerhaltung | `scripts/physics/` (`thermal_system`, `phase_change_system`, `damage_system`, `material_process_system`) |
| Materialien | 15 Materialdateien mit Quellen: Stein (Granit), Schwarzstein, Tiefstein, Kalkstein, Erzgestein, Sand, Kies, Lehm/Ton, Erde, Holz, Pflanzenfaser, Pflanzengewebe, Kupfer, Wasser, feuerfeste Keramik (nur Testausrüstung) | `data/materials/*.json` (Abschnitte `properties`, `mechanical`, `working`, `combustion`, `ground`, `sources`) |
| Welt | Voxelwelt 0,5-m-Blöcke, gestreamte Karten bis 512 m, Generator mit Geologie (Schichten, Erzbänder, Funde: Feuerstein, Fossil, Malachit, gediegenes Kupfer, Ocker, Zinnerz, Gold), Abbau, Bauen, Stabilität | `scripts/world/`, `docs/terrain.md` |
| Klima und Himmel | Kalender, Sonne mit Tageslänge, Mond, Sternbilder, Temperatur, Wetter mit **Wind** (Richtung, Stärke), Regen, Wasserkreislauf, Gezeiten | `docs/climate.md` |
| Wasser | mengenbasiertes Höhenmodell mit Fließen, Seen, Bäche, Meer | `world.water`, `world.climate` |
| Ökosystem | Pflanzen und Pilze mit Biomasse, Bodenstickstoff, Streu, Samen, Wirkstoffe | `docs/ecology.md` |
| Technik | Gegenstände als Materialstücke und Verbunde, Werkzeuggebrauch, Versuche der Wesen, praktisches Wissen je Wesen (gehört < zugesehen < versucht < erfolgreich), Arbeitsketten, Lager, Einzelbau | `scripts/technology/`, `docs/work_chains.md` |
| Geist | Wahrnehmung, Gedächtnis, Überzeugungen, Lernen, Beziehungen, Gespräche, Hörensagen, optionale Modellvorschläge über Ollama | `scripts/mind/`, `scripts/social/`, `scripts/ai/` |
| Grundsatz | **kein Technologiebaum**: Technik entsteht nur aus Material, Geometrie, Energie, Körper und ausgeführten Handlungen | HANDOVER Abschnitt 3 |

Leitlinie heute: **139 von 2.680 Erfindungen** (5,2 %) sind physikalisch möglich.

### 1.2 Bis Alpha 1.23 eingeplant (Roadmap Abschnitt 6 und 7)
Darauf bauen 1.24 – 1.32 auf. Wer eine dieser Versionen beginnt, prüft zuerst, ob die genannten Grundlagen
tatsächlich geliefert sind (Bestandsprüfung), und trägt Lücken in den Plan ein.

| Version | Grundlage, die später gebraucht wird |
|---|---|
| 1.6 / 1.7 | Nachwuchs, Erbgut und Vererbung der Wesen und Pflanzen (Datenmodell für 1.31) |
| 1.8 | Abschlagen, Schneiden, Bohren, Schleifen, Schnur, Flechten, Werfen, Farbe, Klang; Erfindungs-Chronik |
| 1.9 | Tiere, Leder, Knochen, Sehnen, Wolle |
| 1.10 | Feuer, Verbrennung mit Brennwerten, Holzkohle, Licht |
| 1.11 | Landwirtschaft, Haltbarmachen, **Gären, Mikroben (Hefe), Salz, Wachs, Öl** (D19) |
| 1.12 | Siedlungen, gemeinsames Bauen, Hebel, Spinnen, Weben |
| 1.13 | Ton, Keramik, Ofen mit Luftzufuhr (über 1.100 °C), Schmelzen, Gießen, Kalk, Ziegel, **Glas, Auszüge** (D19) |
| 1.14 | Gemeinschaften, Regeln, Fürsorge, Hygiene, **einfache Eingriffe** (D19) |
| 1.15 | Verhüttung, Bronze, Zinn, Blei, Gold, Silber, **Messing, Löten** (D19) |
| 1.16 | Zeichen, Schrift, Bücher, Zählen, Messen (Länge, Waage), Kalender, Tinte, **Papier** (D19) |
| 1.17 | Weltkarte mit Regionen, Reisen, Auftrieb, Floß, Boote, **Segel** (D19) |
| 1.18 | Rad und Achse, Wagen, Winde, Flaschenzug, Getriebe, Fahrstuhl (D16) |
| 1.19 | Eisen, Stahl, Schmieden, Härten, **Draht ziehen** (D19) |
| 1.20 | Strahlung mit Abschirmung, Gleichstromkreise mit Quelle (endlicher Vorrat), Schwefel, Titan |
| 1.21 | Gesamtaudit I (Zwischenaudit), Leistung bis 1.000 Wesen, Windows-Export |
| 1.22 / 1.23 | NSES-Standards (D14), Grafik und Animation (D14) |

---

## 2. Gesamtbild: Zahlen und Zeitalter

| Version | Inhalt | neu möglich | kumuliert | Anteil |
|---|---|---|---|---|
| bis 1.21 | (heutiger Plan mit den Änderungen aus Abschnitt 3) | – | 1.597 | 59,6 % |
| **1.24** | Optik, Druck, Uhren und Navigation | 98 | 1.695 | 63,2 % |
| **1.25** | Chemie und Baustoffe: Säuren und Laugen, Zement, Destillieren, Elektrolyse, Zink, Quecksilber | 100 | 1.795 | 67,0 % |
| **1.26** | Wasser- und Windkraft, Hydraulik, Vakuum, Walzen | 77 | 1.872 | 69,9 % |
| **1.27** | Wärmekraft: Kohle, Dampf, Motoren, Erdöl und Gas | 110 | 1.982 | 74,0 % |
| **1.28** | Elektrotechnik II: Magnetismus, Generator, Wechselstrom, Licht, Funk, Akku | 95 | 2.077 | 77,5 % |
| **1.29** | Krankheiten und Medizin: Erreger, Ansteckung, Diagnose, Impfen | 17 | 2.094 | 78,1 % |
| **1.30** | Elektronik, Rechnen und Netze | 341 | 2.435 | 90,9 % |
| **1.31** | Biotechnik | 97 | 2.532 | 94,5 % |
| **1.32** | Hochtechnologie und Raumfahrt | 129 | 2.661 | **99,3 %** |
| **1.33** | Schlussaudit, Balance, Leistung, Export | 0 | 2.661 | 99,3 % |
| nie | Sprengen (Projektregel: keine Rezepte) | 19 | – | – |

Vor D19 waren nach 1.21 1.248 Erfindungen möglich; die Änderungen aus Abschnitt 3 bringen 349 mehr. Die Zahlen sind
**Möglichkeiten, keine Ziele**: Was die Wesen tatsächlich erfinden, entscheidet die Simulation.

**Anteil je Zeitalter (kumuliert):**

| Nr | Zeitalter | heute | 1.16 | 1.21 | 1.24 | 1.25 | 1.26 | 1.27 | 1.28 | 1.29 | 1.30 | 1.31 | 1.32 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Tierwelt | 78 % | 98 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 2 | Frühe Steinzeit | 67 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 3 | Altsteinzeit | 13 % | 98 % | 99 % | 99 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 4 | Mittelsteinzeit | 7 % | 97 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 5 | Jungsteinzeit / Steinzeit | 10 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 6 | Kupferzeit | 13 % | 94 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 7 | Bronzezeit | 2 % | 95 % | 98 % | 98 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 8 | Eisenzeit | 3 % | 66 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 9 | Klassische Antike | 1 % | 61 % | 84 % | 86 % | 88 % | 96 % | 99 % | 99 % | 100 % | 100 % | 100 % | 100 % |
| 10 | Spätantike | 2 % | 79 % | 90 % | 92 % | 94 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 11 | Frühmittelalter | 0 % | 66 % | 79 % | 84 % | 89 % | 95 % | 95 % | 96 % | 97 % | 97 % | 97 % | 97 % |
| 12 | Hochmittelalter | 1 % | 63 % | 83 % | 87 % | 89 % | 98 % | 99 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| 13 | Spätmittelalter | 0 % | 62 % | 76 % | 87 % | 89 % | 94 % | 94 % | 96 % | 96 % | 96 % | 96 % | 96 % |
| 14 | Renaissance | 1 % | 50 % | 69 % | 89 % | 93 % | 97 % | 97 % | 97 % | 97 % | 97 % | 97 % | 97 % |
| 15 | Zeitalter der Entdeckungen | 2 % | 58 % | 71 % | 84 % | 85 % | 91 % | 92 % | 95 % | 97 % | 97 % | 97 % | 97 % |
| 16 | Aufklärung | 2 % | 46 % | 62 % | 77 % | 81 % | 91 % | 95 % | 98 % | 99 % | 99 % | 99 % | 99 % |
| 17 | Industrielle Revolution | 1 % | 21 % | 48 % | 52 % | 63 % | 66 % | 85 % | 94 % | 96 % | 97 % | 97 % | 98 % |
| 18 | Viktorianisches Zeitalter | 1 % | 19 % | 41 % | 47 % | 57 % | 62 % | 77 % | 91 % | 93 % | 95 % | 97 % | 98 % |
| 19 | Moderne / Erster Weltkrieg | 1 % | 17 % | 32 % | 34 % | 40 % | 43 % | 55 % | 68 % | 69 % | 94 % | 95 % | 100 % |
| 20 | Atomzeitalter | 0 % | 9 % | 16 % | 17 % | 24 % | 25 % | 32 % | 34 % | 36 % | 77 % | 82 % | 100 % |
| 21 | Informationszeitalter | 0 % | 9 % | 10 % | 11 % | 16 % | 16 % | 18 % | 22 % | 23 % | 81 % | 89 % | 100 % |
| 22 | Digitalzeitalter | 0 % | 7 % | 8 % | 8 % | 9 % | 10 % | 12 % | 16 % | 16 % | 79 % | 91 % | 100 % |
| 23 | Biotechnologie-Ära | 0 % | 15 % | 15 % | 15 % | 17 % | 17 % | 20 % | 24 % | 24 % | 56 % | 83 % | 100 % |
| 24 | Zukunft / Singularität | 0 % | 10 % | 12 % | 12 % | 15 % | 16 % | 17 % | 18 % | 18 % | 44 % | 65 % | 100 % |

---

## 3. Änderungen an früheren Versionen
Damit frühe Zeitalter nicht erst nach 1.24 vollständig werden, sind einige Grundlagen in die Version gerückt, in die
sie organisch gehören („schnelle Gewinne“ und „organisch vorgezogen“, D19). Die Roadmap-Abschnitte dieser Versionen
sind entsprechend ergänzt.

| Grundlage | vorher | jetzt | Grund | Wirkung |
|---|---|---|---|---|
| **Papier** (Verfahren und Material) | offen | **1.16** | Schrift und Bücher brauchen einen Schreibträger; Fasern gibt es seit Prompt 6, Schöpfen und Pressen sind einfache Handlungen | allein 177 Erfindungen hingen nur an Papier |
| **Glas** (Verfahren und Material) | offen | **1.13** | der Ofen mit Luftzufuhr erreicht die nötige Temperatur; Sand gibt es seit 1.4 | Glasperle, Glasur, Glasblasen; Grundlage der Optik (1.24) |
| **Messing** | offen | **1.15** | Zementation von Kupfer mit Zinkerz (Galmei) im Tiegel, ohne reines Zink | Messingherstellung mit Galmei, Instrumente |
| **Löten** | offen | **1.15** | Weichlot aus Zinn und Blei liegt mit 1.15 vor | Schmuck, Gefäße, Bleiruten |
| **Draht ziehen** | offen | **1.19** | Ziehstein aus gehärtetem Stahl | Kupferdraht, Kettenhemd, später Leitungen (1.28) |
| **Gären, Mikroben** | offen | **1.11** | Sauerteig, Bier, Wein und Käse gehören zum Haltbarmachen der Jungsteinzeit | Mikroben als Population ohne Krankheit; Erreger erst 1.29 |
| **Salz** | offen | **1.11** | Salzsieden und Einsalzen sind Haltbarmachen | Salzsieden, Salzbergwerk, Seife (mit 1.25) |
| **Wachs** | offen | **1.11** | Wildbienen und Imkerei mit den Tieren aus 1.9 | Kerze, Wachstafel, Guss in verlorener Form (1.15) |
| **Auszüge** (Lösen, Extrahieren) | offen | **1.13** | Kochgefäße aus Keramik erlauben Auskochen und Einweichen | Färben mit Pflanzen, Öl pressen, Pfeilgift |
| **Einfache Eingriffe** (Chirurgie) | offen | **1.14** | Fürsorge nach Prompt 10; Splitter entfernen, Wunde nähen, Zahnbohrung, Trepanation mit Werkzeugen aus 1.8 | Diagnose und Impfen bleiben 1.29 |
| **Segeln** | offen | **1.17** | Wasserwege, Boote und Wind (1.3) liegen dann vor; Stoff aus 1.12 | Segelboot, Kogge, Karavelle |

---

## 4. Gemeinsame Regeln für 1.24 – 1.33
Alles aus HANDOVER Abschnitt 3 gilt weiter. Dazu für diese Versionen:

1. **Kein Technologiebaum, keine Freischaltung.** Eine Version liefert Physik, Materialien, Weltinhalte und
   Handlungen. Ein Wesen „kann“ eine Erfindung erst, wenn es sie selbst ausgeführt hat (praktisches Wissen). Die
   Leitlinie bleibt Ideenkatalog und Chronik (D4), Namen und Excel schalten nichts frei.
2. **Bilanzen.** Jede neue Umwandlung bucht Masse und Energie (wie Wasser, Gelände, Ökosystem): chemische
   Reaktionen mit Stoffmengen, Kraftmaschinen mit Arbeit und Abwärme, Strom mit Energie und Verlusten. Die
   Konsistenzprüfung (`life.audit()`) prüft jede neue Bilanz.
3. **Drei Modellstufen** – je Bereich wird ausdrücklich festgelegt und dokumentiert, welche gilt:
   - **Stufe A – Physik:** gerechnet aus Größen der Welt (Temperatur, Druck, Strömung, Kraft, Licht). Beispiele:
     Wasserrad, Dampfdruck, Linse, Stromkreis.
   - **Stufe B – Bauteil mit Kennwerten:** ein Teil hat gemessene Kennwerte und eine Kennlinie, die Welt rechnet nur
     mit diesen. Beispiele: Diode, Transistor, Akku, Solarzelle, Motor.
   - **Stufe C – Funktionsmodell:** nur Wirkung und Bedingungen, ohne innere Physik. Beispiele: Software-Programm,
     lernendes System, Genschere, Nanomaterial, Fusionsplasma.
   Je später das Zeitalter, desto mehr Stufe B und C. Das ist gewollt und wird in der Oberfläche ehrlich angezeigt.
4. **Werte mit Quelle.** Jeder Kennwert in `data/` hat eine Quelle (`sources`) oder ist als Annahme gekennzeichnet
   (`unverified: true`). Die Richtwerte in Anhang A sind Lehrbuchwerte zur Planung und **müssen im Bau-Chat mit einer
   echten Quelle belegt werden**; Quellen werden nie erfunden.
5. **Sicherheitsregel des Projekts.** Keine realen Herstellungsrezepte für Sprengstoffe, chemische, biologische oder
   nukleare Waffen und keine Anleitungen zur Verbreitung von Erregern. Chemie (1.25), Treibstoffe (1.27, 1.32),
   Erreger (1.29), Biotechnik (1.31) und Kernenergie (1.32) werden als **vereinfachte Reaktions- und Wirkungstabellen mit
   Kennwerten** umgesetzt, ohne Syntheseschritte. Waffen der Massenvernichtung gibt es nicht (Test in
   `tools/tests/test_leitlinie.py`). „Sprengen“ bleibt „nie“.
6. **Neue Lagerstätten** (Kohle, Erdöl, Erdgas, Salz, Zinkerz, Zinnober, Bauxit, Uran …) kommen über eine **neue
   Generatorversion** (`landschaft_v1` Version 3) in die Geologie. Regionen alter Spielstände behalten ihre Version
   (wie seit 1.4). Neue Karten bekommen die Lagerstätten; die „Lichtung“ bleibt unverändert.
7. **Spielstand.** Neue Zustände in eigenen Modulen mit optionalen Abschnitten (Format 6 bleibt, solange der Kopf
   gleich bleibt). Echte Prüflinge der Vorversion vor der ersten Codeänderung. Migration nur mit Test.
8. **Gleichheitsnachweis.** Die Karte „Lichtung“ bleibt bitgleich (Prüfsummen nach jedem Arbeitspaket).
9. **Leistung.** Jede Version misst ihre neuen Module auf der Standardkarte und auf einer großen Karte. Ziel bleibt
   ≤ 8 ms je Takt auf der Standardkarte mit 50 Wesen; Maschinen, Netze und Programme rechnen verteilt (wie das
   Ökosystem seit 1.5) und fern seltener.
10. **Entdecken.** Jede Version nennt **natürliche Anlässe**, durch die Wesen auf die neue Physik stoßen können
    (z. B. Wassertropfen als Linse, Dampf hebt einen Deckel, Kompassnadel im Erdfeld). Gezielte Regeltests beweisen
    die Physik; ob Wesen es entdecken, misst nur ein Beobachtungslauf (Messwert, kein Erfolg).
11. **Wissenschaft der Wesen.** Spätere Zeitalter hängen an Messen, Aufschreiben und Weitergeben (1.16). Ab 1.24 kann
    ein Wesen einen **Versuch mit Messung** anlegen (Größe, Wert, Bedingung) und das Ergebnis in Büchern
    festhalten; andere können ihn wiederholen. Das baut auf dem Versuchssystem aus Prompt 6 auf.
12. **Ollama** bleibt optional und nur für Vorschläge im Geist der Wesen. Die „KI“ in 1.30 ist ein **System im Spiel**
    (Stufe C), kein Aufruf eines echten Modells.

---

## 5. Die Versionen im Einzelnen

### Alpha 1.24 – Optik, Druck, Uhren und Navigation
**Ziel:** Licht wird gelenkt (Linse, Spiegel, Prisma), Zeit wird gleichmäßig gemessen, Texte werden vervielfältigt,
und Wesen finden mit Instrumenten über Land und Meer ihren Weg.
**Baut auf:** 1.3 (Sonne, Sterne, Licht), 1.13 (Glas), 1.16 (Papier, Tinte, Messen, Kalender), 1.17 (Weltkarte,
Segel), 1.18 (Zahnräder), 1.19 (Stahlfeder).
**Neue Grundlagen:** Optik, Drucken/Vervielfältigen, Schwingung und Zeitmessung, Navigation.

**Was wir dafür haben:** Sonnenstand und Sterne mit Positionen (Himmelsmodell), Lichtstärke je Ort, Glas (1.13),
Papier und Tinte (1.16), Zahnräder (1.18), Weltkarte (1.17).

**Was wir brauchen (Muss):**
- **Optikmodell (Stufe A, vereinfacht):** Brechung nach Brechzahl und Linsenform (dünne Linse: Brennweite),
  Spiegelung, Bündeln von Sonnenlicht (Brennglas → Wärme im Brennpunkt, Zündung über das Feuer aus 1.10),
  Vergrößerung (Lupe, Lesestein), Fernrohr aus zwei Linsen (Sichtweite der Wahrnehmung steigt messbar), Mikroskop
  (sieht kleine Dinge: Zellen, Mikroben aus 1.11). Kein Strahlverfolgen je Lichtstrahl in der Welt – das
  Instrument berechnet seine Wirkung aus Kennwerten.
- **Schleifen von Linsen** aus Glas (Schleifen aus 1.8): Formgenauigkeit bestimmt die Bildgüte.
- **Uhren:** Sonnenuhr und Stundenglas (Messen 1.16), dann **Pendel** (Schwingungsdauer aus der Länge) und
  **Hemmung**, Antrieb durch Gewicht oder Feder; Gangfehler als Kennwert. Die Spielzeit (Kalender) ist der Maßstab,
  an dem eine Uhr ihre Genauigkeit zeigt.
- **Drucken:** Stempel und Holzschnitt (Schnitzen 1.8), bewegliche Lettern (Guss 1.13/1.15), Druckerpresse (Schraube,
  Hebel); ein gedrucktes Buch ist eine Kopie eines Dokuments aus 1.16 mit Kosten je Exemplar – **Wissen entsteht
  trotzdem nur durch Lesen** (Prompt 11).
- **Navigation:** Himmelsrichtung nach Sonne und Polarstern, Breite aus der Höhe eines Sterns (Instrument:
  Quadrant/Jakobsstab), Logge und Koppelnavigation, Seekarten als Dokumente der Weltkarte. Der Kompass kommt erst mit
  dem Magnetismus (1.28).
- **Handlungen:** Linse schleifen, Instrument ausrichten und ablesen, drucken, setzen, Uhr aufziehen, Kurs bestimmen.
- **Oberfläche:** Ansicht durch ein Fernrohr/Mikroskop (vereinfachter Ausschnitt), Anzeige der Uhrzeit eines
  Wesens-Instruments neben der echten Zeit (Gangfehler sichtbar).

**Natürliche Anlässe:** Wassertropfen und klares Glas vergrößern, polierter Metallspiegel, Schatten eines Stabs,
schwingender Ast, Sterne über dem Meer.

**Abnahme:** Brennglas zündet nur bei genug Sonne und kurzer Brennweite; Fernrohr erhöht die Sichtweite um den
Vergrößerungsfaktor (gemessen); Pendeldauer folgt der Länge (Toleranz); Uhrenfehler je Tag messbar; gedruckte Kopie
gleicht dem Original, Kosten gebucht; Breitenbestimmung stimmt mit der Weltkarte innerhalb der Instrumentengenauigkeit;
Speichern und Laden; „Lichtung“ bitgleich.

**Erfindungen (+98),** z. B. Brennglas, Brennspiegel, Dioptra, Lesestein, Brille, Lochkamera, Räderuhr mit
Spindelhemmung, Turmuhr, Pendeluhr, Ankerhemmung, Unruh mit Spiralfeder, Blockdruck, Buchdruck mit beweglichen
Lettern, Druckerpresse, Flugblatt, Logscheit, Seekarte, Kartenatlas, Optischer Telegraf, Leuchtturmlinse.

**Nicht:** Kompass (1.28), Fotografie mit Chemie (1.25), Elektrische Uhren (1.28).
**Risiko:** Optik verleitet zu teurem Strahlverfolgen → Instrumente als Bauteile mit berechneten Kennwerten (Stufe A
im Modell, Stufe B in der Welt).

### Alpha 1.25 – Chemie und Baustoffe
**Ziel:** Stoffe reagieren nach einer Reaktionstabelle zu neuen Stoffen; Wesen trennen Stoffe durch Destillieren,
stellen Säuren, Laugen, Seife, Zement und Beton her, gewinnen Zink und Quecksilber und zerlegen Stoffe mit Strom.
**Baut auf:** 1.10 (Verbrennung, Brennwerte), 1.11 (Salz, Gären, Öl), 1.13 (Kalk brennen, Glas, Auszüge, Tiegel,
Keramik), 1.15 (Metalle, Messing), 1.19 (Eisen), 1.20 (Gleichstrom, Schwefel).
**Neue Grundlagen:** Chemische Umwandlung, Zement/Beton, Destillieren, Elektrolyse; Materialien Zink, Quecksilber,
Säuren und Laugen, Grundchemikalien, Mineraldünger.

**Was wir dafür haben:** Wärme und Phasenwechsel mit Energiebilanz, Tiegel und Öfen (bis 1.13), Verbrennung als
begrenzte Reaktion (1.10), Verhüttung als Reduktion (1.15), Stromquelle (1.20).

**Was wir brauchen (Muss):**
- **Reaktionssystem (Stufe A/B):** eine Tabelle von Reaktionen mit Edukten und Produkten (Stoffmengen), Mindest-
  temperatur, Reaktionswärme (exo/endotherm), Geschwindigkeit, nötigen Bedingungen (Wasser, Luft, Behälter,
  Katalysator als Bedingung). Masse- und Energiebilanz je Reaktion. Erweitert die Verbrennung aus 1.10 und die
  Reduktion aus 1.15 zu **einem** System (keine Parallelsysteme).
- **Stoffe als Inhalte von Behältern:** Flüssigkeiten und Pulver mit Menge, Konzentration, Temperatur (heute gibt es
  nur Stücke und Wasser im Gelände) – Gefäß, Mischen, Erhitzen, Abgießen, Filtern.
- **Destillieren:** Verdampfen nach Siedepunkt, Kondensieren an kühler Fläche (Destillierhelm, Kühler) – trennt z. B.
  Alkohol (aus 1.11), Teer und Holzessig (aus Holz), Wasser.
- **Säuren und Laugen** als Stoffklasse mit Stärke (vereinfacht): Pottasche und Asche (Lauge), Essig (Gärung),
  Seife aus Fett und Lauge, Schwefelsäure aus Schwefel (1.20) nur als Tabelleneintrag.
- **Baustoffe:** gebrannter Kalk und Kalkmörtel (1.13) → **hydraulischer Mörtel** (mit Vulkanasche/Ziegelmehl),
  **Portlandzement** (Klinker im Ofen), **Beton** mit Zuschlag; Abbinden über Zeit, Festigkeit als Kennwert; Beton als
  Baumaterial im Gelände (eigene Bodenart „Beton“ mit Festigkeit, wie die Bodenarten aus 1.4).
- **Zink:** Zinkerz rösten und reduzieren; weil Zink unter der Reduktionstemperatur siedet, braucht es
  **Destillation** (geschlossener Tiegel, Vorlage). **Quecksilber:** Zinnober rösten, Dampf kondensieren;
  Amalgam für Gold und Silber (aus 1.15). Giftigkeit als Wirkung im Gesundheitsmodell (Dampf in der Nähe).
- **Elektrolyse:** Gleichstrom (1.20) zersetzt Wasser (Gase als Menge, ohne Sprengwirkung) und scheidet Metalle aus
  Lösungen ab (Verkupfern); Energiebedarf gebucht.
- **Mineraldünger:** Stickstoff-, Phosphat- und Kalidünger als Stoffe, die im Ökosystem (1.5) den Bodenstickstoff
  erhöhen – über dieselbe Buchung wie die Sandbox, aber hergestellt.
- **Handlungen:** mischen, erhitzen, filtern, abgießen, destillieren, Zement anrühren, gießen, elektrolysieren.
- **Oberfläche:** Gefäßinhalt (Stoffe, Mengen, Temperatur), Reaktionsanzeige (was gerade reagiert).

**Natürliche Anlässe:** Asche im Regen (Lauge), Fett am Feuer, Kondenswasser am Deckel, roter Stein (Zinnober)
im Feuer, Kalk mit Wasser wird heiß.

**Abnahme:** jede Reaktion bilanziert (Masse und Energie); Destillat nach Siedepunkten getrennt; Zink nur mit
Destillation; Beton härtet über Zeit und trägt mehr als Lehm; Elektrolyse nur mit Strom, Menge nach Ladung;
Dünger erhöht den Bodenstickstoff gebucht; Quecksilberdampf schadet; Speichern; „Lichtung“ bitgleich.

**Erfindungen (+100),** z. B. Birkenpech, Ägyptisch Blau, Seife, Messing (Legierung), Beton, Quecksilbergewinnung,
Destillierhelm, Rosenwasser, Teer, Weingeist, Branntwein, Pottasche, Druckerschwärze, Radierung, Thermometer mit Skala,
Chlorbleiche, Elektrolyse von Wasser, Periodensystem.

**Nicht:** Kunststoffe (1.30), Erdölchemie (1.27), Biochemie der Zellen (1.31), Sprengstoffe (nie).
**Risiko:** Kombinatorische Explosion vieler Stoffe → feste Reaktionstabelle mit überschaubar vielen Stoffklassen
(etwa 40 Stoffe, 60 Reaktionen); neue Reaktionen nur mit Test.

### Alpha 1.26 – Wasser- und Windkraft, Hydraulik, Vakuum, Walzen
**Ziel:** Strömung und Wind treiben Maschinen; Druck in Flüssigkeiten und Luft wird genutzt; Metall wird mit
Maschinenkraft gewalzt.
**Baut auf:** 1.2/1.3 (Wasserfluss, Bäche, Wind), 1.12 (Siedlungen, Hebel), 1.18 (Rad und Achse, Getriebe, Winde),
1.19 (Eisen, Stahl), 1.24 (Messen).
**Neue Grundlagen:** Wasserkraft, Windkraft, Hydraulik/Pneumatik, Druck und Vakuum, Walzen/Pressen.

**Was wir dafür haben:** Wasser als Menge mit Fließen je Spalte, Bäche, Gezeiten, Wind aus dem Wetter (Richtung,
Stärke), Zahnräder und Wellen (1.18).

**Was wir brauchen (Muss):**
- **Kraftübertragung (Stufe A):** Wellen, Riemen, Zahnräder aus 1.18 als **Antriebsstrang** mit Drehmoment, Drehzahl,
  Reibungsverlust; eine Maschine (Mühle, Säge, Hammer, Blasebalg, Pumpe) verbraucht Leistung.
- **Wasserrad:** Leistung aus Durchfluss und Fallhöhe des Wassermodells (P = ρ·g·Q·h·η); unter-, mittel-,
  oberschlächtig; das Wasser fließt weiter (keine Entnahme aus der Bilanz). Mühlgraben und Wehr mit dem Gelände (1.4).
  **Gezeitenmühle** auf der Insel (Gezeiten aus 1.3).
- **Windmühle:** Leistung aus Windgeschwindigkeit (P = ½·ρ·A·v³·c_p, Grenze nach Betz), Ausrichtung zum Wind.
- **Hydraulik und Pneumatik:** Druck in eingeschlossener Flüssigkeit (Pascal), Kolbenpumpe, Saug- und Druckpumpe,
  Schleuse und Stemmtor im Gelände, Wasserturm (Druck aus Höhe).
- **Vakuum und Luftdruck:** Luftdruck als Größe der Welt (heute nicht vorhanden; mit Höhe abnehmend), Saughöhe
  begrenzt (~10 m Wassersäule), Barometer (Quecksilber aus 1.25), Vakuumpumpe.
- **Walzen und Pressen:** Walzwerk mit Wasserkraft → Blech, Schienen; Ölpresse und Schraubenpresse mit Maschinenkraft.
- **Handlungen:** Mühle bauen (gemeinsames Bauen 1.12), Rad einhängen, Wehr setzen, Flügel ausrichten, Pumpe
  bedienen, Schleuse öffnen.
- **Arbeitsteilung:** Arbeitsketten (Prompt 6B) können eine Maschine als Werkzeug nutzen (Mahlen, Sägen, Hämmern).

**Natürliche Anlässe:** Treibgut dreht sich in der Strömung, Wind treibt Blätter und Segel (1.17), Wasser steigt im
Halm.

**Abnahme:** Leistung des Wasserrads folgt Durchfluss und Fallhöhe, Wassermenge der Karte bleibt erhalten; Windmühle
steht bei Flaute; Antriebsstrang bucht Arbeit und Verluste; Saughöhe begrenzt; Schleuse gleicht Pegel aus;
Speichern; Leistung (viele Maschinen) gemessen.

**Erfindungen (+77),** z. B. Noria, Druckpumpe, Wasserorgel, Schiffsmühle, Gezeitenmühle, Windmühle, Bockwindmühle,
Walkmühle, Schmelzhütte mit Wasserrad, Wasserturm mit Pumpwerk, Stemmtor, Barometer, Vakuumpumpe,
Magdeburger Halbkugeln, gewalzte Schiene, wassergetriebene Spinnmaschine.

**Nicht:** Dampf (1.27), Strom aus Wasserkraft (1.28 Generator).
**Risiko:** Maschinen in großen Siedlungen kosten Rechenzeit → Antriebsstränge verteilt rechnen, fern im Mittel.

### Alpha 1.27 – Wärmekraft: Kohle, Dampf, Motoren, Erdöl und Gas
**Ziel:** Wärme wird zu Arbeit: Dampfmaschine, Dampfturbine, Verbrennungsmotor; Kohle, Erdöl und Erdgas werden
gefördert und genutzt; Kältemaschinen kühlen.
**Baut auf:** 1.10 (Verbrennung), 1.13 (Öfen), 1.19 (Eisen, Stahl, Kessel), 1.25 (Destillieren, Chemie),
1.26 (Antriebsstrang, Pumpen, Druck).
**Neue Grundlagen:** Dampfkraft, Verbrennungsmotor, Turbine, Kältetechnik; Materialien Steinkohle/Koks, Erdöl und
Treibstoffe, Brenngas, Wasserstoff, Helium.

**Was wir dafür haben:** Wärmeleitung und Phasenwechsel (Wasser verdampft), Brennwerte (1.10), Antriebsstrang (1.26).

**Was wir brauchen (Muss):**
- **Lagerstätten:** Steinkohle in Flözen, Erdöl und Erdgas in porösem Gestein unter Deckschichten (Generator
  Version 3, Anhang B); Förderung durch Bergbau (1.4/1.15) bzw. Bohrung (Bohren 1.8, Gestänge 1.26).
- **Kessel und Dampf (Stufe A):** Wasser im Kessel, Wärmezufuhr, Dampfdruck nach Temperatur (Dampftabelle),
  Sicherheitsventil, Kessel versagt bei Überdruck (Schaden in der Umgebung, **ohne** Sprengstoffrezept).
- **Dampfmaschine:** Kolben, Zylinder, Kondensator (getrennt: besserer Wirkungsgrad), Fliehkraftregler; Arbeit an
  den Antriebsstrang, Abwärme gebucht. **Dampfturbine** (Schaufelrad) als zweite Bauart.
- **Koks** aus Kohle (Verkokung im Ofen), Kokshochofen (mit 1.19).
- **Erdöl:** Destillation (1.25) zu Fraktionen (Lampenöl, Treibstoff, Schmieröl, Bitumen) als Tabelle.
- **Verbrennungsmotor (Stufe B):** Treibstoff + Luft → Arbeit mit Wirkungsgrad, Abgas und Abwärme gebucht; Fahrzeuge
  (Wagen aus 1.18 mit Motor), Schiffe, Pumpen.
- **Gas:** Leuchtgas aus Kohle, Erdgas, Wasserstoff (aus 1.25) als Brenngas in Leitungen und Behältern.
- **Kältetechnik (Stufe B):** Verdampfen und Verdichten eines Kältemittels (als Kennwerte) → Kühlraum; nützt dem
  Haltbarmachen (1.11).
- **Luftbilanz:** CO₂ aus Verbrennung als Größe der Atmosphäre (wirkt nur, wenn ein Klimamodell es aufgreift – hier
  nur gebucht und angezeigt).
- **Handlungen:** Kessel heizen, Ventil bedienen, Maschine anfahren, bohren, fördern, tanken.
- **Fahrzeuge** als neue Objektart (Masse, Antrieb, Weg; Wegsuche für Wege und Schienen).

**Natürliche Anlässe:** Topfdeckel hebt sich (1.13), brennendes schwarzes Gestein, Öl an einer Quelle.

**Abnahme:** Dampfdruck folgt der Temperatur; Wirkungsgrad mit Kondensator höher; Energiebilanz Brennstoff → Arbeit
+ Abwärme geschlossen; Überdruck führt zu Kesselschaden, Sicherheitsventil verhindert ihn; Motor ohne Treibstoff
steht; Förderung leert die Lagerstätte (endlich); Speichern; Leistung.

**Erfindungen (+110),** z. B. Heronsball, Steinkohleabbau, Dampfpumpe, Sicherheitsventil, Dampfkochtopf,
Dampfmaschine mit getrenntem Kondensator, Doppelt wirkende Dampfmaschine, Bunsenbrenner, Spektralanalyse, Traktor,
Motorschiff, Rohrfernleitung, Kreiskolbenmotor, Gas-und-Dampf-Kraftwerk, Wärmepumpe.

**Nicht:** Strom aus Dampf (1.28 mit Generator), Flugzeuge (1.32).
**Risiko:** Rauch, Abgas und Fahrzeuge belasten Leistung und Wegsuche → Fahrzeuge zuerst nur auf Wegen und Schienen.

### Alpha 1.28 – Elektrotechnik II: Magnetismus, Generator, Wechselstrom, Licht, Funk, Akku
**Ziel:** Magnetfelder und Induktion, Strom aus Bewegung, Übertragung über weite Strecken, elektrisches Licht,
Funk und wiederaufladbare Speicher.
**Baut auf:** 1.15/1.19 (Kupfer, Eisen, Draht), 1.20 (Gleichstromkreise, Bauteile, Quelle), 1.24 (Navigation),
1.25 (Elektrolyse, Chemie), 1.26/1.27 (Wasserkraft, Dampf als Antrieb).
**Neue Grundlagen:** Magnetismus/Induktion, Generator, Wechselstrom und Transformator, Energiespeicher, Elektrisches
Licht, Funk; Materialien Kautschuk/Gummi, Aluminium, Nickel/Chrom, Wolfram, Seltene Erden, Lithium.

**Was wir dafür haben:** Gleichstromkreise mit Quelle und Bauteilen aus 1.20 (Prompt 12 §12–14), Kupferdraht (1.19).

**Was wir brauchen (Muss):**
- **Magnetismus (Stufe A, vereinfacht):** Magneteisenstein (Magnetit) als Fund, magnetisierbares Eisen,
  **Erdmagnetfeld** als Richtung der Welt → **Kompass** (Navigation aus 1.24 wird vollständig); Elektromagnet.
- **Induktion:** Generator und Dynamo (Bewegung → Spannung), Elektromotor (Strom → Bewegung) am Antriebsstrang
  (1.26); Wirkungsgrade als Kennwerte.
- **Netze (Stufe B):** Leitungen mit Widerstand (Länge, Querschnitt, Material), Wechselstrom, Transformator, Verluste;
  ein **Stromnetz** als Graph aus Erzeugern, Leitungen und Verbrauchern mit Leistungsbilanz je Takt (verteilt).
- **Isolierung:** Kautschuk aus Milchsaft einer Pflanze (neue Pflanzenart im Ökosystem, Werte als Annahme) → Gummi
  (Vulkanisieren mit Schwefel aus 1.20 als Reaktion aus 1.25).
- **Elektrisches Licht:** Bogenlampe, Glühlampe (Wolframfaden im Glaskolben, Vakuum aus 1.26), Lichtstärke wirkt auf
  das Lichtmodell der Welt (Nachtarbeit).
- **Akkus (Stufe B):** Blei-Akku, später Nickel- und Lithium-Akku mit Kapazität, Ladezyklen, Verlusten.
- **Aluminium:** Schmelzflusselektrolyse (Elektrolyse aus 1.25) aus Bauxit (neue Lagerstätte), hoher Strombedarf.
- **Funk (Stufe B):** Sender, Empfänger, Antenne; Reichweite nach Leistung und Gelände; Nachrichten zwischen Wesen
  über Funk (an das Gesprächssystem angebunden: Inhalt bleibt strukturierte Mitteilung, Hörensagen und Vertrauen
  gelten weiter).
- **Gefahren:** Stromschlag im Gesundheitsmodell (Prompt 12), Brand durch Überlast.
- **Handlungen:** wickeln (Spule), Leitung legen, anschließen, schalten, laden, senden und empfangen.
- **Oberfläche:** Netzansicht (Erzeuger, Verbraucher, Verluste), Messgeräte (Spannung, Strom).

**Natürliche Anlässe:** Magnetstein zieht Eisen an, Nadel auf Wasser richtet sich aus, Blitz (1.3).

**Abnahme:** Kompass zeigt nach dem Erdfeld; Generator liefert nur bei Bewegung; Energiebilanz von Erzeuger bis
Verbraucher mit Verlusten geschlossen; Transformator senkt Verluste über lange Strecken (gemessen); Akku hält seine
Kapazität und altert; Aluminium nur mit Strom; Funkreichweite gemessen; Speichern; Leistung eines Netzes mit vielen
Verbrauchern.

**Erfindungen (+95),** z. B. Löffelkompass, Kompass mit schwimmender Nadel, Trockenkompass, Elektrisiermaschine,
Leidener Flasche, Voltasche Säule, Daniell-Element, Bogenlampe, Gummiball, Radiergummi, Aluminium-Elektrolyse,
Elektromagnetische Wellen, Lithium-Ionen-Akku, Energiesparlampe, Elektroauto.

**Nicht:** Halbleiter, Röhren und Rechner (1.30).
**Risiko:** Netze werden groß → Netz als Graph mit Bilanz je Abschnitt statt Einzelfelder; fern seltener.

### Alpha 1.29 – Krankheiten und Medizin: Erreger, Ansteckung, Diagnose, Impfen
**Ziel:** Krankheiten gibt es im Spiel – mit Erregern, Ansteckung und Abwehr. Wesen lernen, Krankheiten zu erkennen,
zu messen und sich durch Impfen zu schützen. Grundlage für Hygiene (1.14), Mikroskop (1.24) und Biotechnik (1.31).
**Baut auf:** 1.11 (Mikroben ohne Krankheit), 1.14 (Fürsorge, Hygiene, einfache Eingriffe), 1.24 (Mikroskop,
Thermometer aus 1.25), 1.25 (Desinfektion mit Alkohol und Chlor).
**Neue Grundlagen:** Diagnose/Bildgebung, Impfen.

**Was wir dafür haben:** Gesundheitsmodell mit Teilen, Schaden, Heilung (Prompt 3/4, 1.5 Wirkstoffe), Hygiene als
Verhalten (1.14).

**Was wir brauchen (Muss):**
- **Erregermodell (Stufe C, abstrakt):** wenige erfundene Erregertypen für Pflanzenwesen (keine realen Krankheiten),
  je Typ Übertragungsweg (Berührung, Wasser, Luft in der Nähe), Ansteckungswahrscheinlichkeit, Verlauf, Abwehr; keine
  Anleitung zur Verbreitung oder Verstärkung (Regel 4.5).
- **Ausbreitung** in der Bevölkerung (Kontakte aus der Simulation), Quarantäne und Hygiene wirken messbar.
- **Abwehr und Impfen:** Immunität je Wesen nach überstandener Krankheit; Impfen mit abgeschwächtem Material als
  Handlung mit Risiko; Herdenschutz entsteht aus der Simulation.
- **Diagnose:** Symptome sichtbar (Fieber über Temperatur, Puls), Messgeräte (Fieberthermometer, Stethoskop), unter
  dem Mikroskop erkennbare Erreger; Diagnose als Überzeugung eines Wesens (kann falsch sein).
- **Behandlung:** Wirkstoffe aus 1.5, Destillate aus 1.25, Pflege aus 1.14; keine Wunderheilung.
- **Oberfläche:** Gesundheitsübersicht der Bevölkerung (Erkrankte, Immun, Verlauf), Inspektor zeigt Krankheit.

**Natürliche Anlässe:** Kranke Nachbarn, verdorbenes Wasser, ein Wesen übersteht eine Krankheit und bleibt danach
gesund.

**Abnahme:** Ansteckung nur über den Übertragungsweg; Quarantäne senkt die Ausbreitung (Vergleichslauf); Immunität nach
Krankheit und Impfung; Diagnose kann irren; keine Krankheit auf der „Lichtung“ (bitgleich) und in Spielständen ohne
das Modul; Speichern.

**Erfindungen (+17)** – wenige, aber eine Grundlage für viele spätere: Pulsmessung, Krankheiten unterscheiden,
Fieberthermometer, Pockenschutz durch Einimpfen, Stethoskop, Bakterienfärbung, Blutgruppen, Impfungen.

**Nicht:** Antibiotika aus Kulturen (1.31), Bildgebung mit Strahlung über 1.20 hinaus (1.30).
**Risiko:** Krankheiten können eine Bevölkerung auslöschen → Schalter je Karte wie das Ökosystem-Profil und eine
Sandbox nur ausdrücklich (wie 1.5).

### Alpha 1.30 – Elektronik, Rechnen und Netze
**Ziel:** Röhren und Halbleiter schalten und verstärken; aus Logikbausteinen entstehen Rechner, die **Programme im
Spiel** ausführen; Geräte tauschen Daten über Netze aus; Maschinen arbeiten selbsttätig; Solarzellen erzeugen Strom;
Kunststoffe und Faserverbund werden Werkstoffe. Die Version mit den meisten Erfindungen (+341).
**Baut auf:** 1.16 (Zeichen, Schrift), 1.20 (Bauteile), 1.24 (Optik), 1.25 (Chemie), 1.26 (Vakuum), 1.27 (Erdöl),
1.28 (Netze, Funk, Akkus).
**Neue Grundlagen:** Halbleiterelektronik, Digitales Rechnen, Programmieren/Software, Datennetz, Lernende
Systeme/KI, Robotik/Automatisierung, Photovoltaik; Materialien Silizium, Elektronische Bauteile, Kunststoff,
Faserverbund, Platin.

**Was wir dafür haben:** Stromnetze und Funk (1.28), Messen und Schrift (1.16/1.24), Glas und Vakuum (Röhren).

**Was wir brauchen (Muss):**
- **Bauteilmodell (Stufe B):** Röhre, Diode, Transistor als Schalter/Verstärker mit Kennlinie; integrierte Schaltung
  als Bauteil mit Funktion; Herstellung von reinem Silizium (Reduktion, Reinigung) als Tabelle, Dotieren als
  Bedingung; Fertigungsgüte als Kennwert (Ausbeute).
- **Rechner im Spiel (Stufe A/B):** Logikgatter aus Bauteilen, daraus ein **kleiner, fest definierter Rechner** (z. B.
  Registermaschine mit Speicher, wenigen Befehlen, Takt). Programme laufen **deterministisch mit Rechenbudget je Takt**
  (feste Obergrenze, damit das Spiel flüssig bleibt) und sind Teil des Spielstands.
- **Software (Stufe C oben, B unten):** Wesen schreiben Programme in einer Zeichensprache aus 1.16, übersetzt in die
  Befehle des Rechners; Fehler im Programm haben Folgen; Wissen über Programme ist praktisches Wissen je Wesen.
- **Datennetze (Stufe B):** Leitungen, Licht (Glasfaser aus 1.13/1.24) oder Funk (1.28) mit Bandbreite und Laufzeit;
  Nachrichten zwischen Geräten; das Gesprächssystem der Wesen kann Geräte nutzen (Inhalt bleibt strukturiert).
- **Lernende Systeme (Stufe C):** ein im Spiel gebautes System lernt aus gesammelten Spieldaten eine einfache Regel
  (Klassifikation/Vorhersage) mit messbarer Trefferquote. **Kein** Aufruf eines echten Sprachmodells, keine
  Verbindung nach außen.
- **Robotik:** Geräte mit Sensoren (Licht, Abstand, Temperatur), Steuerung (Programm) und Aktoren (Motor aus 1.28)
  führen Arbeitsschritte aus (Arbeitsketten aus Prompt 6B als Programm); immer über die vorhandene
  Handlungsausführung, nie an ihr vorbei.
- **Photovoltaik:** Solarzelle mit Wirkungsgrad, Leistung aus dem Lichtmodell (Sonne aus 1.3).
- **Kunststoff und Faserverbund:** aus Erdölfraktionen (1.27) über das Reaktionssystem (1.25), Werkstoffkennwerte.
- **Oberfläche:** Programmansicht eines Geräts (Befehle, Zustand), Netzansicht (Geräte, Verbindungen, Daten).

**Natürliche Anlässe:** schwer – Elektronik entsteht kaum zufällig. Anlass sind Messprobleme und Arbeitsketten, die
Wesen automatisieren wollen (Bedarf aus der Simulation), und Wissen aus Büchern.

**Abnahme:** Gatter und Rechner rechnen deterministisch richtig (Testprogramme); Rechenbudget wird nie überschritten;
Programme überleben Speichern und Laden; Netz überträgt mit Laufzeit; lernendes System erreicht eine messbare
Trefferquote auf Spieldaten und verbessert sich mit mehr Daten; Roboter arbeitet nur über Handlungen; Solarzelle
liefert nach Licht; Leistung mit 50 Geräten gemessen.

**Erfindungen (+341),** z. B. Lichtelektrischer Effekt, Rollfilm, Kinematograph, Echolot, Funkpeilung, Dosimeter,
Mikroprozessor, Halbleiterspeicher, Smartphone, mobiles Internet, Proteinstruktur-Vorhersage mit KI, künstliches
Blatt, allgemeine künstliche Intelligenz (als Funktionsmodell).

**Nicht:** Raumfahrt (1.32), Biotechnik (1.31).
**Risiko:** Größte Version → in Teilversionen bauen (z. B. 1.30 Bauteile und Rechner, 1.30.1 Netze und Software,
1.30.2 Robotik und lernende Systeme); Rechenbudget hart begrenzen; Sicherheit: kein Code von außen, keine Netzwerk-
verbindung des Spiels nach außen.

### Alpha 1.31 – Biotechnik
**Ziel:** Erbgut wird gelesen und gezielt verändert, Zellen und Mikroben werden kultiviert, Wirkstoffe aus Kulturen
gewonnen.
**Baut auf:** 1.6/1.7 (Erbgut und Vererbung der Wesen und Pflanzen), 1.11 (Mikroben), 1.24 (Mikroskop), 1.25
(Chemie), 1.29 (Erreger, Impfen), 1.30 (Rechner zur Auswertung).
**Neue Grundlagen:** Gentechnik im Labor, Zell- und Mikrobenkultur; Materialien Lebende Zellen/Gewebe,
Erbgut (DNA/RNA).

**Was wir dafür haben:** das Erbgut-Datenmodell aus 1.7 (Gene der Wesen und der Pflanzenarten), Mikroben- und
Erregerpopulationen aus 1.11/1.29.

**Was wir brauchen (Muss):**
- **Kultur (Stufe B):** Nährboden, Brutschrank (Temperatur), Wachstum einer Kultur, Verunreinigung; Antibiotikum als
  Wirkung gegen Erreger aus einer Kultur (Pilz aus 1.5 als Quelle).
- **Erbgut lesen (Stufe C):** Sequenzieren als Messung des Erbgut-Datenmodells mit Kosten und Fehlerrate.
- **Erbgut verändern (Stufe C):** gezielte Änderung eines Gens bei Pflanzen und Mikroben über eine Laborhandlung mit
  Erfolgswahrscheinlichkeit und Nebenwirkungen; Ergebnis vererbt sich nach 1.7. Veränderungen an den Wesen selbst nur
  mit sichtbaren Folgen und ohne Boni ohne Preis (Leitprinzip 2 der Roadmap); keine Verstärkung von Erregern
  (Regel 4.5).
- **Pflanzenzüchtung im Labor:** Pflanzenarten aus 1.5 mit veränderten Kennwerten (Ertrag, Trockenresistenz) –
  bucht weiter im Ökosystem (keine Gratis-Biomasse).
- **Oberfläche:** Labor (Kulturen, Proben, Ergebnisse), Erbgut-Ansicht einer Pflanze.

**Abnahme:** Kultur wächst nur unter Bedingungen; Antibiotikum wirkt auf Erreger (1.29), Resistenz kann entstehen;
Sequenz stimmt mit dem Erbgut überein (mit Fehlerrate); veränderte Pflanze vererbt die Änderung und bleibt in der
Ökosystem-Bilanz; Speichern.

**Erfindungen (+97),** z. B. Reinkultur, Nährboden mit Agar, Petrischale, Penicillin, Massenproduktion von Antibiotika,
Kinderlähmungs-Impfung, Restriktionsenzyme, rekombinante DNA, Genomprojekte, Genschere, Basen-Editierung, Pflanzen mit
eigener Stickstoffversorgung.

**Nicht:** Erreger erschaffen oder verstärken (nie, Regel 4.5).
**Risiko:** ethisch heikel bei den Wesen selbst → nur Pflanzen und Mikroben im ersten Schritt; Wesen-Erbgut nur mit
ausdrücklicher Entscheidung des Nutzers.

### Alpha 1.32 – Hochtechnologie und Raumfahrt
**Ziel:** Fliegen, Raketen und Umlaufbahnen; Kernenergie als Wärmequelle mit Abschirmung; Nano- und Quantentechnik
als Werkstoff- und Gerätekennwerte.
**Baut auf:** 1.17 (Weltkarte), 1.20 (Strahlung, Abschirmung), 1.24 (Navigation), 1.27 (Motoren, Treibstoffe),
1.28 (Leichtmetalle, Funk), 1.30 (Rechner, Steuerung).
**Neue Grundlagen:** Fliegen/Aerodynamik, Rückstoßantrieb, Raumfahrt, Kernspaltung, Kernfusion, Nanotechnik,
Quantentechnik; Materialien Uran, Supraleiter, Nanomaterial.

**Was wir brauchen (Muss):**
- **Fliegen (Stufe A, vereinfacht):** Auftrieb und Widerstand nach Geschwindigkeit, Fläche und Profil (Kennwerte),
  Gleiter, Fallschirm, Luftschiff (Auftrieb aus 1.17 mit Gas aus 1.27), Motorflugzeug, Hubschrauber; Flugobjekte
  über der Voxelwelt mit eigener, einfacher Bewegung; Sicht von oben auf die Weltkarte.
- **Raketen (Stufe A):** Impuls und Raketengleichung mit Treibstoffkennwerten (Energie je kg, Ausströmgeschwindigkeit),
  **keine Treibstoffrezepte** (Regel 4.5).
- **Umlaufbahn (Stufe B):** eine abstrakte Bahnschicht über der Weltkarte (Höhe, Umlaufzeit); Satelliten für Funk
  (1.28), Navigation (1.24) und Beobachtung; Rückkehr mit Hitzeschild als Bedingung.
- **Kernspaltung (Stufe B):** Uran als Lagerstätte, Anreicherung als Kennwert, Reaktor als Wärmequelle mit
  Kettenreaktion (Multiplikationsfaktor) und Regelung, Strahlung und Abschirmung aus 1.20, Abfall als dauerhafte
  Strahlungsquelle. **Nur Kraftwerk, keine Waffe** (Regel 4.5, Test).
- **Kernfusion (Stufe C):** Bedingungen (Temperatur, Einschluss) und Ergebnis als Kennwerte, ausdrücklich spekulativ
  wie in der Leitlinie markiert.
- **Nano und Quanten (Stufe C):** Werkstoffe mit besonderen Kennwerten (Graphen, Nanoröhren, Supraleiter mit
  Sprungtemperatur), Quantenrechner als Gerät mit Kennwerten.
- **Oberfläche:** Flugansicht, Bahnansicht (Satelliten), Reaktoranzeige.

**Abnahme:** Flugzeug hebt erst ab Mindestgeschwindigkeit ab; Rakete erreicht nach der Raketengleichung nur mit genug
Treibstoff die Umlaufbahn; Satellit verbessert Funkreichweite/Navigation messbar; Reaktor nur mit Regelung stabil,
Strahlung abgeschirmt, Abfall gebucht; keine Waffe; Speichern; Leistung.

**Erfindungen (+129),** z. B. Fallschirm, lenkbares Luftschiff, Gleitflug, Motorflugzeug, Hubschrauber, Kernkraftwerk,
Satellitennavigation, Raumstation, Multikopter-Drohne, Fusionskraftwerk, Raumtemperatur-Supraleiter.

**Nicht:** Kernwaffen, Sprengstoffe (nie).
**Risiko:** Spielgröße (Planet, Orbit) → Bahnschicht abstrakt halten; Kernenergie nur als Kraftwerk.

### Alpha 1.33 – Schlussaudit, Balance, Leistung, Export
**Ziel:** Das ganze Spiel von der Steinzeit bis zur Zukunft wird geprüft und abgestimmt; Alpha 1.21 war das
Zwischenaudit.
**Muss:** Funktionsaudit aller Module (Prompt 13 erneut angewandt); Langzeitläufe über viele Spieljahre mit
Nachwuchs (1.6), damit eine Bevölkerung mehrere Zeitalter durchlaufen kann; Balance (Kosten, Ertrag, Zeit je
Zeitalter); Leistungsstufen 100/250/500/1.000 Wesen mit Maschinen, Netzen und Geräten; Spielstände aus allen
Versionen ab 1.1 laden; Leitlinie: Chronik der tatsächlich gemachten Erfindungen im Beobachtungslauf (Messwert);
Windows-Export und Test beim Nutzer; ehrliche Versionsbezeichnung (Beta?).
**Abnahme:** alle Tests auf den aktuellen Godot-Versionen; Langzeitlauf ohne Befund; Leistungsziele je Stufe;
Bericht, welche Erfindungen Wesen in Beobachtungsläufen selbst gemacht haben.

---

## 6. Anhang A: neue Materialien und Richtwerte
Lehrbuch-Richtwerte zur Planung. **Im Bau-Chat mit Quelle belegen** (Regel 4.4); Format wie `data/materials/*.json`.

| Material | Version | wichtige Kennwerte (Richtwerte) | Herkunft im Spiel |
|---|---|---|---|
| Glas (Kalk-Natron) | 1.13 | Dichte ≈ 2,5 g/cm³; Schmelzen ≈ 1.400–1.500 °C, mit Flussmittel niedriger; Verarbeitung ≈ 1.000 °C; Brechzahl ≈ 1,5; spröde | Sand (1.4) + Pottasche/Soda (Asche) + Kalk |
| Papier | 1.16 | Flächengewicht ≈ 60–120 g/m²; brennbar; zerfällt nass | Pflanzenfaser (Prompt 6) schöpfen, pressen, trocknen |
| Messing | 1.15 | Smp ≈ 900–940 °C je Zinkanteil; goldfarben, gut gießbar | Kupfer + Zinkerz (Zementation) |
| Weichlot (Zinn-Blei) | 1.15 | Smp ≈ 180–250 °C | Zinn, Blei (1.15) |
| Salz (NaCl) | 1.11 | Smp 801 °C; Meerwasser ≈ 3,5 % Salz | Sieden von Meer- oder Solewasser, Steinsalz (Anhang B) |
| Wachs (Bienenwachs) | 1.11 | Smp ≈ 62–64 °C | Wildbienen/Imkerei (Tiere 1.9) |
| Zink | 1.25 | Smp ≈ 420 °C, Sdp ≈ 907 °C (siedet unter der Reduktionstemperatur → Destillation) | Zinkerz (Galmei, Zinkblende) |
| Quecksilber | 1.25 | Dichte ≈ 13,5 g/cm³; Smp ≈ −39 °C, Sdp ≈ 357 °C; Dampf giftig | Zinnober rösten (Anhang B) |
| Beton/Zement | 1.25 | Klinkerbrand ≈ 1.450 °C; Druckfestigkeit als Kennwert, Abbinden über Tage | Kalkstein + Ton (1.4), Zuschlag Kies/Sand |
| Ethanol | 1.25 | Sdp ≈ 78 °C; brennbar | Gärung (1.11) + Destillation |
| Steinkohle/Koks | 1.27 | Heizwert ≈ 25–33 MJ/kg (Holz ≈ 15–18, Holzkohle ≈ 29–30) | Flöze (Anhang B) |
| Erdöl/Fraktionen | 1.27 | Heizwert ≈ 42–44 MJ/kg | Lagerstätte (Anhang B), Destillation |
| Erdgas/Methan | 1.27 | Heizwert ≈ 50–55 MJ/kg | Lagerstätte |
| Wasserdampf | 1.27 | 100 °C bei 1 bar; Verdampfungswärme ≈ 2.257 kJ/kg; Dampftabelle für Druck über Temperatur | Kessel |
| Kautschuk/Gummi | 1.28 | elastisch, isolierend; Vulkanisieren mit Schwefel | neue Pflanzenart (Milchsaft) |
| Aluminium | 1.28 | Dichte ≈ 2,7 g/cm³; Smp ≈ 660 °C; Gewinnung durch Schmelzflusselektrolyse ≈ 950 °C, hoher Strombedarf | Bauxit (Anhang B) |
| Wolfram | 1.28 | Smp ≈ 3.420 °C (Glühfaden) | Wolframerz |
| Silizium | 1.30 | Smp ≈ 1.414 °C; Halbleiter, Bandlücke ≈ 1,1 eV | Quarzsand (1.4) reduzieren und reinigen |
| Uran | 1.32 | U-235-Anteil im Natururan ≈ 0,7 % | Uranerz (Anhang B) |

Welt- und Physikgrößen, die neu gebraucht werden: **Luftdruck** (≈ 101,3 kPa auf Meereshöhe, mit der Höhe abnehmend;
1.26), **Erdmagnetfeld** als Richtung (1.28), **Lichtgeschwindigkeit** (≈ 299.792 km/s; nur für Messversuche in 1.24),
**Brechzahlen** (Luft ≈ 1,0, Wasser ≈ 1,33, Glas ≈ 1,5; 1.24), **Windleistung** (½·ρ·A·v³, Betz-Grenze ≈ 59 %; 1.26),
**Wasserkraft** (ρ·g·Q·h; 1.26).

---

## 7. Anhang B: neue Lagerstätten und Weltinhalte
Alle über den Generator `landschaft_v1` **Version 3** (Regel 4.6), reproduzierbar aus dem Startwert, mit Funden wie
seit 1.4 (`GeologyModel.find_at`):

| Lagerstätte | Version | Geologie (vereinfacht) |
|---|---|---|
| Steinsalz, Solequellen | 1.11 | Salzschicht in der Tiefe, Sole an Quellen; Meersalz auf der Insel |
| Zinkerz (Galmei) | 1.15 | im Kalkstein, neben Bleiglanz |
| Zinnober (Quecksilbererz) | 1.25 | selten, in Gängen |
| Quarzsand (rein) | 1.13/1.30 | Strand und Bänke (Sand aus 1.4, Reinheit als Kennwert) |
| Steinkohle | 1.27 | Flöze zwischen Sandstein und Schiefer |
| Erdöl, Erdgas | 1.27 | in porösem Gestein unter einer dichten Deckschicht, meist tiefer als der Grabbereich (Bohren) |
| Magnetit | 1.28 | als Fund im Erzgestein |
| Bauxit | 1.28 | an der Oberfläche warmer Biome |
| Wolframerz | 1.28 | selten, in Gängen |
| Uranerz | 1.32 | selten, in Gängen; schwach strahlend (Strahlung aus 1.20) |

Weitere Weltinhalte: neue Pflanzenart **Kautschukbaum/Milchsaftpflanze** (1.28, im Ökosystem aus 1.5), **Wildbienen**
(1.11, mit den Tieren aus 1.9), **Luftdruck** und **Erdmagnetfeld** als Größen der Welt.

---

## 8. Anhang C: neue Module und Spielstand
Vorschlag; jede Version prüft im eigenen Plan, ob ein bestehendes Modul erweitert werden kann (eine Quelle der
Wahrheit).

| Modul (Vorschlag) | Version | Zustand im Spielstand (optionaler Abschnitt) |
|---|---|---|
| `technology.optics` | 1.24 | Instrumente, Uhren (Gangfehler), Druckformen |
| `technology.chemistry` | 1.25 | Gefäßinhalte, laufende Reaktionen, Reaktionsbuch (Bilanz); erweitert die Verbrennung aus 1.10 |
| `technology.machines` | 1.26 | Antriebsstränge, Maschinen, Wasserräder, Windmühlen, Pumpen |
| `technology.heat_engines` | 1.27 | Kessel, Maschinen, Fahrzeuge, Förderstellen |
| `technology.power` | 1.28 | Stromnetze, Akkus, Funkgeräte (baut auf den Kreisen aus 1.20 auf) |
| `biology.disease` | 1.29 | Erreger, Erkrankte, Immunität je Wesen |
| `technology.computing` | 1.30 | Geräte, Programme, Speicher, Datennetz, lernende Systeme |
| `biology.lab` | 1.31 | Kulturen, Proben, Sequenzen, veränderte Arten |
| `technology.aerospace` | 1.32 | Flugobjekte, Bahnschicht, Reaktoren |

Jedes Modul: eigener Zufallsstrom, Konsistenzprüfung seiner Bilanz, Messwerte (`metrics`), Abschnittsversion,
Prüflinge der Vorversion vor der ersten Änderung.

---

## 9. Anhang D: Abhängigkeiten
```
1.13 Glas ──► 1.24 Optik ──► 1.29 Diagnose (Mikroskop) ──► 1.31 Biotechnik
1.16 Papier ─► 1.24 Druck
1.18 Getriebe ─► 1.24 Uhrwerk;  1.18 ─► 1.26 Antriebsstrang ─► 1.27 Dampf/Motor ─► 1.28 Generator
1.20 Gleichstrom ─► 1.25 Elektrolyse ─► 1.28 Aluminium;  1.20 ─► 1.28 Netze ─► 1.30 Elektronik
1.25 Chemie ─► 1.27 Erdöl-Destillation ─► 1.30 Kunststoff
1.11 Mikroben ─► 1.29 Erreger ─► 1.31 Kultur, Antibiotika
1.7 Erbgut ─► 1.31 Gentechnik
1.17 Weltkarte + 1.27 Motor + 1.28 Funk + 1.30 Steuerung ─► 1.32 Fliegen, Raumfahrt
1.20 Strahlung ─► 1.32 Kernenergie
```
Wer eine Version vorziehen möchte, prüft diese Kette; die Reihenfolge darf sich nach Erfahrungen ändern
(Änderungsprotokoll der Roadmap).
