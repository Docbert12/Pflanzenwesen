# Plan Alpha 1.16 – Zeichen, Zählen, Maße, Schrift und Bücher

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt „Alpha 1.16“; Prompt 11 vollständig (`design/prompts/prompt_11_schrift_buecher_wissen.txt`, §1–24);
Entscheidungen **D19** (Papier, Papyrus, Pergament) und **D20**.
**Ziel:** Wesen halten Wissen außerhalb ihres Gedächtnisses fest – auf wirklichen Dingen, mit Werkzeug, Zeit und Fläche – und andere können es
später lesen, wenn sie die Zeichen gelernt haben. Zählen, Messen und ein Kalender aus eigener Beobachtung werden möglich.
**Beginn:** 23.12.2026 im Chat (D11), auf `wip/alpha-1.15` aufgesetzt. **Arbeitszweig:** `wip/alpha-1.16`.
**Lieferung:** `main` und `version/alpha-1.16` (nach 1.15).

## 1. Bestandsprüfung (Prompt 11 §1)
| Punkt | Befund | Quelle |
|---|---|---|
| Erinnerungen, Überzeugungen | je Wesen begrenzter Speicher; Mitteilungen mit Quelle, Sicherheit und Ursprung (`ClaimEvaluator`) | Prompt 4 |
| Verfahrenswissen | Stufen gehört – zugesehen – versucht – erfolgreich; Ursprung zählt je Quelle nur einmal | Prompt 6 |
| Unterricht | erklären, vorführen, üben lassen; Rückmeldung statt Allwissen | Prompt 6 |
| Werkzeuge, Rillen, Abtrag | Kanten und Spitzen aus der Geometrie, Abtrag nach Härteverhältnis, Werkzeug wird stumpf | 1.8 |
| Schreibträger | Holz, Stein, Kalkstein, Ton (feucht formbar, trocken, gebrannt), Knochen, Haut, Wachs auf einer Tafel (`WaxCraft`), Kupfer, Blei | 1.8–1.15 |
| Farbpulver, Bindemittel, Wasser im Gefäß | gemahlene Holzkohle und Ocker, Honig, Fett, `farm.water_in` | 1.8, 1.11 |
| Lager, Besitz, Gruppen, Regeln, Deutungen | `StoragePlace`, Ansprüche, `NormSystem`, `ReligionSystem` | 6B, 1.12, 1.14 |
| Himmel | Mondphase, Wolken, Tageskennzahl; Wesen sehen den Mond (`SkySense`) | 1.3 |
| Bruch und Zerteilen | Risse und Teilstücke mit Massenanteilen | 1.8 |
| Ollama | Kontext je Wesen, Antworten geprüft | Prompt 5 |

Lücken, die 1.16 schließt: keine Zeichen, keine Aufzeichnungen, kein Papier, keine Maße, kein Kalender. Eine zweite Wissensverwaltung entsteht
**nicht**: Gelesenes wird zu Verfahrenswissen, Mitteilung, Regel oder Deutung in den vorhandenen Systemen.

## 2. Entscheidungen
| Nr | Entscheidung | Grund |
|---|---|---|
| S1 | **Eine Einheit:** Modul `culture.writing` (`WritingModule`), Zustand in `ctx.writing` (`WritingSystem`) mit den Teilsystemen Zeichen, Lesekenntnis, Aufzeichnungen, Abschreiben, Sammlungen, Maße, Papier | Prompt 11 §4, keine Parallelsysteme |
| S2 | **Zeichen** gehören zu einem Zeichensystem; dieselbe Form kann in zwei Systemen Verschiedenes bedeuten. Form = Strichmuster aus 12 möglichen Strichen; Zahlen sind Striche und Bündelzeichen | §5, §6 |
| S3 | **Zeichenkenntnis je Wesen** (0…1), ab 0,5 verstanden; ohne Gebrauch vergessen (Halbwertszeit 90 Spieltage) | §6 |
| S4 | **Aussage ↔ Zeichenfolge** ist eine Übersetzung in beide Richtungen (`DocumentContent`); der Rückweg nutzt nur Verstandenes und Lesbares. Fehlt ein nötiges Zeichen, gibt es keine Aussage | §12: nichts ergänzen |
| S5 | **Träger = wirkliches Stück**, Platz aus Fläche und Zeichengröße; Rillen tragen Stoff ab und machen das Werkzeug stumpf, Tinte wird verbraucht | §7 |
| S6 | **Lesbarkeit je Zeichen** (0…1). Abtrag, Hitze, Nässe und weicher Ton treffen die Stelle, an der sie wirken; beim Teilen wandert jedes Zeichen auf genau ein Teilstück | §18 |
| S7 | **Abschreiben:** drei Fehlerarten mit Protokoll, Lücken bleiben Lücken; Kette zum Ursprung, zehn Abschriften = ein Beleg | §13 |
| S8 | **Buch** = Verbund aus Seiten und Schnur; Tafeln brauchen ein Loch, Blätter werden durchstochen; Masse und Reihenfolge aus den Teilen | §9 |
| S9 | **Sammlung** = Lagerplatz mit mindestens zwei Aufzeichnungen, den ein Wesen geordnet hat; die Ordnung kennt nur, wer dort war; ein Verzeichnis ist selbst eine Aufzeichnung und veraltet | §15 |
| S10 | **Entschlüsseln** nur aus eigenem Wissen: ein einziges unbekanntes Zeichen in einem Verfahren, das das Wesen selbst kennt; falsche Schlüsse merkt es nicht. **Vergleich** zweier Aufzeichnungen Zeichen für Zeichen | §16, §19: keine Übersetzung durch das Sprachmodell |
| S11 | **Maße aus dem Körper:** Einheit = Viertel der Körperhöhe des Erbauers; wer einen Stab nachkerbt, übernimmt die Einheit (±0,5 %) | Roadmap „Messen“ |
| S12 | **Balkenwaage** als Hebel mit Reibung und ungleich langen Armen: sie kann falsch gehen, das Vertauschen zeigt es | Roadmap |
| S13 | **Kalender** aus eigenen Tageskerben und selbst gesehenen Vollmonden; verpasste Tage bleiben falsch stehen | Roadmap, Abnahme |
| S14 | **Papier** aus Pflanzenfasern in fünf Schritten mit Wasserbilanz; nass verliert es 95 % der Festigkeit und zerfällt nach Stunden | D19 |
| S15 | **Was einem Wesen wichtig ist**, wird Thema: eigenes gelungenes Verfahren, mehrfacher Fehlschlag, bessere Fassung, ergiebiger Ort, Biss (Warnung), gezählter Vorrat, Maß, Himmelsregel, Regel der Gemeinschaft, eigene Deutung | §2, §17 |
| S16 | **Fassungen eines Verfahrens** werden an eigenen Ergebnissen verglichen (Anteil geglückt, dann Dauer), mindestens drei Versuche je Fassung | §17 |
| S17 | **Aufzeichnungen sind kein Rohstoff** – für Wesen, die sie kennen. Wer nichts davon weiß, nimmt das Brett | §16: Verlust entsteht aus Unkenntnis, nicht aus Zufall |
| S18 | **Darstellung:** eine Textur je beschriebener Fläche mit den wirklichen Zeichen; Blässe = Lesbarkeit | §10 |
| S19 | **Fenster (Taste I)** mit zwei getrennten Ansichten: Spielerdiagnose und Sicht des Wesens; dazu Lernstand, Vergleich, Sammlungen | §20 |
| S20 | **Sprachmodell** bekommt nur, was das Wesen verstanden hat, als Daten mit Quelle; nie Dokumenttexte als Anweisung | §19 |
| S21 | **Verhalten** mit kleinen Gewichten und Tagesbudget (2 je Art), damit Hunger und Gefahr vorgehen | Prompt 4 |
| S22 | **„Lichtung“** bleibt unverändert: ohne Schrift ist der Abschnitt leer und keine Option entsteht vor drei eigenen Erfolgen | Gleichheitsnachweis |

## 3. Aufgaben und Nachweise (`tests/test_writing.gd`)
| Prompt | Aufgabe | Nachweis |
|---|---|---|
| §5–6, §23.2 | Zeichensysteme, unbekannte Zeichen, mehrere Schriften | W3, W13 |
| §7, §23.1 | Schreiben braucht Werkzeug, Zeit, Fläche, geeigneten Zustand; Abtrag und Verschleiß wirklich | W1, W2 |
| §8, §12, §23.3–5 | Aufzeichnung ≠ Wahrheit ≠ Überzeugung ≠ Können; Lesen braucht Zugang | W3, W4, W5 |
| §9 | Buch aus Tafeln, fehlende Seite | W10 |
| §10, §20 | Zeichen sichtbar, Zustand = Lesbarkeit; zwei Ansichten; Vergleich zweier Wesen | W26 |
| §11 | sieben Handlungen (`mark_surface` … `organize_collection`) im gemeinsamen Handlungssystem | W1–W12 |
| §13, §23.6–7 | Abschreiben mit Quellenkette und benannten Fehlern | W6, W7 |
| §14 | Unterricht mit Rückmeldung, gemeinsames Lesen, Vorführangebot | W11 |
| §15 | Sammlung an einem wirklichen Ort, Verzeichnis veraltet, Zugang | W12 |
| §16, §23.10–11 | Tod des Autors, verlorene Schrift, Entschlüsseln, Vergleich | W4, W13 |
| §17, §23.12 | Fassungen vergleichen, Fehlschlag festhalten, Prüfung durch eigene Ergebnisse | W5, W28 |
| §18, §23.8–9 | Abtrag, Bruch, Hitze, Nässe; Teilen verdoppelt nichts | W8, W9, W18 |
| §19, §23.13 | Sprachmodell bekommt nur Verstandenes | W22 |
| §21, §23.14 | Speichern und Laden mitten im Schreiben | W20 |
| §23 Szenario | A schreibt – B lernt – A ist tot – B liest – B versucht es | W4 (gestellt), W23, W25, W27 (Wesen entscheiden selbst) |
| Roadmap | Kerbholz und Zahlzeichen, Messstab, Waage und Gewichte, Kalender | W14–W17 |
| D19 | Papier, Papyrus, Pergament, Tinte | W2, W18, W19 |
| D4 | Chronik: 16 Erfindungen an wirklichen Ergebnissen erkannt | W24 |
| – | Göttermenü „Schreibplatz hinstellen“ | W27 |
| §23.15 | alte Systeme unverändert | Gesamttest, Prüfsummen „Lichtung“ |

## 4. Arbeitspakete
| AP | Inhalt | Stand |
|---|---|---|
| AP1 | Zeichen, Lesekenntnis, Aussagen, Träger, Schreiben, Lesen | gebaut |
| AP2 | Abschreiben, Bücher, Beschädigung, Teilen | gebaut |
| AP3 | Unterricht, Entschlüsseln, Vergleich, Sammlungen | gebaut |
| AP4 | Zählen, Messen, Waage, Kalender | gebaut |
| AP5 | Papier, Papyrus, Pergament, Tinte | gebaut |
| AP6 | Verhalten: lesen, schreiben, lehren, kerben, ordnen, abschreiben, aufbewahren, messen, Papier; Themen; Warnungen | gebaut |
| AP7 | Darstellung, Fenster (I), Göttermenü, Bilder, Doku | gebaut |
| AP8 | Lieferung: Prüflinge 1.15, Beobachtungslauf, Gesamttests 4.7.2 und 4.5, Vergleich mit 1.15, ZIP, Windows | offen |

## 5. Grenzen (dokumentiert, nicht verschwiegen)
- Zeichen haben im Spiel eine feste, strukturierte Bedeutung; die Entstehung natürlicher Sprache wird nicht nachgebildet. Es gibt keine Grammatik,
  nur die Reihenfolge der Teile einer Aussage.
- Alle Zeiten, Zeichengrößen und Lernraten sind Spielwerte (`writing.json`, `unverified: true`).
- **Rinde** ist kein eigener Schreibträger (kein Stoff dafür); Rinde liefert weiter Fasern.
- Waage und Bücher entstehen nur gezielt (Testszene, Göttermenü, Handlung) – von sich aus baut ein Wesen Messstab und Abschrift, keine Waage und kein Buch.
- Eine gelesene Warnung lenkt nur das Erkunden (Umkreis 12 m, 10 Spieltage), nicht jeden Weg.
- Ein Zeichen ist auf dem Modell als Bild aufgetragen, nicht als eingeschnittene Rille.

## 6. Offene Punkte
| Nr | Punkt | Wohin |
|---|---|---|
| O1 | Grafikkarte, Windows, Bedienung von Hand, echtes Ollama | beim Nutzer |
| O2 | Wie oft Wesen ohne Hilfe zu schreiben beginnen, zeigt erst der Beobachtungslauf | Lieferung |
