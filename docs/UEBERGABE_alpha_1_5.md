# Übergabe nach Alpha 1.5 – Prompts für neue Chats

Stand: 20.12.2026, nach der Lieferung von **Alpha 1.5 – Ökosystem I: Pflanzen und Pilze** (`main` = Zweig
`version/alpha-1.5`, Commit 651918f). Diese Datei gibt es nach der Entscheidung D14 d.

So geht es weiter: Einen neuen Chat öffnen und den passenden Block unten **ganz** hineinkopieren. Prompt A ist der
**Bau-Chat**, er baut weiter. Prompt B ist der **Prüf-Chat**, er prüft Alpha 1.5 unabhängig. Beide können
nebeneinander laufen. Sie arbeiten auf verschiedenen Zweigen, und nur der Bau-Chat liefert aus.

Deine Entscheidungen vom 20.12.2026 stehen schon im Prompt A: **Zuerst wird das Verhungern gelöst** (D17) – als
**Alpha 1.5.1 – Nahrung reicht** (Nachbesserung innerhalb der Version, Roadmap Abschnitt 4) –, und **neue Spiele
beginnen mit 10 Wesen statt 50** (D18). Danach kommt Alpha 1.6.

---

## Prompt A – Bau-Chat (weiter mit der nächsten Version)

```
Pflanzenwesen, Repository Docbert12/Pflanzenwesen – weiter nach Alpha 1.5.

Hänge das Repository an (add_repo, owner Docbert12, repo Pflanzenwesen, Zugriff push), klone es und lies in dieser Reihenfolge:
1. docs/HANDOVER.md (vor allem Abschnitt 0, 3 „Feste Regeln“, 5 „Ablauf“, 9 „Stolperfallen“, 10 „Offene Punkte“),
2. docs/ROADMAP_ALPHA.md (Abschnitt 1 mit meinen Entscheidungen D1–D16, Abschnitt 6 der nächsten Version, Änderungsprotokoll am Ende),
3. docs/plan_alpha_1_5.md (Abschnitt 3 Aufgabenliste mit Nachweis, Abschnitt 7 Offene Punkte O1–O8),
4. docs/ecology.md (Ökosystem, Grenzen in Abschnitt 11).
5. Für die späteren Versionen: docs/planung_alpha_1_24_bis_1_33.md (meine Entscheidung D19: Plan bis Alpha 1.33 – Bauvorlage mit Regeln, Muss, Abnahme, Materialien, Lagerstätten, Modulen) und docs/leitlinie_erfindungen_je_version.md (alle Erfindungen je Version). Einige Grundlagen sind dadurch in frühere Versionen gerückt (z. B. Gären, Salz, Wachs in 1.11; Glas in 1.13; Papier in 1.16) – das steht in den Roadmap-Abschnitten dieser Versionen.

Stand: Alpha 1.5 ist geliefert (main = version/alpha-1.5). Alpha 1.4 und 1.5 wurden im Chat gebaut (D11), es gibt keinen automatischen Dauerlauf: richte KEINE geplante Aufgabe ein, die Datei AUTOLAUF_STOPP bleibt auf main. Prüfe vor jedem Push die Sperre (bash tools/autolauf_sperre.sh pruefen) und pushe nicht, solange ein Lauf arbeitet.

Auftrag 1 – zuerst: Alpha 1.5.1 – Nahrung reicht (meine Entscheidungen vom 20.12.2026: D17 „wir müssen das mit dem Verhungern lösen – Fischen? Nahrung sammeln wie Gras, Kohl …“ und D18 „man startet später mit 10 Figuren“; beide stehen schon in der Roadmap, Abschnitt 1 und Abschnitt 6 „Alpha 1.5.1“).
Befund aus Alpha 1.5 (Plan 1.5, O6; docs/test_results.md, Bild docs/bilder/alpha15_beobachtung.png): Auf „Lichtung im Jahreslauf“ (32 × 32 m) bilden die Pflanzen rund 35 kg Ernteteile im Jahr, 50 Wesen brauchen rund 300 kg. Die Startnahrung (37 kg) ist nach 3 Spieltagen aufgegessen, im Frühling wächst keine Frucht nach, und bis Tag 6 sind alle verhungert.
Lege docs/plan_alpha_1_5_1.md an (Bestandsprüfung, Entscheidungen, Aufgabenliste mit Nachweis, Arbeitspakete) und arbeite auf dem Zweig wip/alpha-1.5.1. Erzeuge vor der ersten Codeänderung echte Prüflinge aus dem unveränderten Alpha-1.5-Code. Bausteine – in dieser Reihenfolge prüfen und so viel bauen, wie nötig ist, damit die Abnahme besteht:
  a) Mehr essbare Wildpflanzen im Ökosystem, besonders für das Frühjahr: Gras mit essbaren Samen (Wildgetreide, Ernteteil Samen), Wildkohl (Blätter fast das ganze Jahr), frühe Kräuter. Als neue Arten bzw. Ernteteile in data/config/ecology.json (Werte ohne Quelle als Annahme, unverified: true), über den vorhandenen Weg „Ernteteil = Nahrungsquelle“, mit Platz im Kartengenerator über spot_species (Prüfsummen der „Lichtung“ bleiben gleich).
  b) Fischen: Fische als gebuchter Bestand je Gewässer (Biomasse, Vermehrung, Tod, keine heimliche Wiederherstellung), Fang durch die Wesen mit einer Handlung am Ufer bzw. im flachen Wasser über DecisionSystem und ActionExecutor; ein vorgezogener, kleiner Teil von Alpha 1.9 (Tiere) – in der Roadmap vermerken.
  c) Nahrung sammeln und lagern: Im Sommer und Herbst Vorrat in die vorhandenen Lager (Prompt 6B) tragen, im Winter und Frühling daraus essen; Verderb einfach und gebucht. Ein vorgezogener Teil von 1.11/1.12 – vermerken.
  d) Start mit 10 Wesen (D18): Neue Spiele beginnen mit 10 statt 50 Wesen – Vorgabe im Neues-Spiel-Dialog, am besten eine Startanzahl je Kartenvorlage. Die einzige Quelle der Startanzahl ist heute data/settings/simulation.json → initial_population (50). Die Karte „Lichtung“ (Gleichheitsnachweis, Prüfsummen), die Prüflinge und alle Tests, die 50 Wesen erwarten, behalten ausdrücklich 50; wer eine Prüfung ändert, begründet das im CHANGELOG unter „Geänderte Prüfung“.
  e) Erst danach, falls a)–d) nicht reichen: Spielwerte (Erträge, Energiebedarf der Wesen) begründet anpassen und dokumentieren.
Abnahme 1.5.1: 10 Wesen (neuer Start) überleben ein ganzes Spieljahr (32 Spieltage) sicher auf „Lichtung im Jahreslauf“ UND auf einer Landschaftskarte; zusätzlich übersteht eine Landschaftskarte ein Spieljahr mit 50 Wesen (Beobachtungsläufe mit tools/oekologie_jahr.gd, Wesen-Spalten); beide Bilanzen des Ökosystems und die Nahrungsbilanz bleiben geschlossen; keine Nahrung ohne Quelle; die Karte „Lichtung“ bleibt bitgleich; alle Tests auf Godot 4.7.2 und 4.5. Liefere 1.5.1 aus (main und version/alpha-1.5.1) und behebe dabei auch Plan 1.5, O8 (Konsolenmeldung beim Speichern in der ersten Spielminute).

Auftrag 2 – danach: Alpha 1.6 – Lebensbaum und Nachwuchs laut Roadmap (Prompt 7, Teil 1; Text in design/prompts/prompt_07_lebensbaum_fortpflanzung_vererbung.txt). Lege docs/plan_alpha_1_6.md an (offene Punkte aus den Plänen 1.5 und 1.5.1 übernehmen), Zweig wip/alpha-1.6, Prüflinge aus 1.5.1. Die Bevölkerung wächst von 10 Wesen über den Nachwuchs, aber nur, wenn die Nahrung reicht.

Arbeite die Arbeitspakete nacheinander durch, bis ich „stop“ sage. Nach jeder gelieferten Version bekomme ich eine Übergabedatei mit einem Prompt für den nächsten Chat.

Feste Regeln (HANDOVER Abschnitt 3 gilt vollständig):
- Antworten an mich auf Deutsch. Am Ende jedes Abschnitts (Arbeitspakets) bekomme ich ein Bild, und alles kommt auf GitHub (Arbeitszweig pushen).
- Nichts unbemerkt entfernen. Tests nie löschen oder abschwächen (geänderte Prüfungen im CHANGELOG unter „Geänderte Prüfung“ begründen). Eine Quelle der Wahrheit, keine Parallelsysteme.
- Die Original-Excel nie ändern. Keine erfundenen Testergebnisse: Ungeprüftes heißt „nicht verifiziert“. Quellen nie erfinden – Werte ohne Quelle als Annahme kennzeichnen (unverified: true).
- Ollama nur abfragen, nie verwalten; Zugangsschlüssel nie speichern oder protokollieren.
- Kein Technologiebaum; gezielt ausgelöst ist nicht entdeckt.
- Spielstandformat: jede Änderung mit Migration, getestet an echten Prüflingen der Vorversion.
- Kein Force-Push, keine Zweige oder Tags löschen, gelieferte Versionszweige nie verändern; main ändert sich nur bei der Lieferung (dazu reine Doku-Nachträge).
- Die Karte „Lichtung“ ist der Gleichheitsnachweis: Prüfsummen nach jedem Arbeitspaket gleich (Sollwerte Plan 1.3 Abschnitt 5: 8a47aa1594d43d4b77048e00, dfcaaad48d16ffd95d1ff9b5, 590346b6a35bfeae34110cce; tools/state_hash.gd -- 120 spiel|werkstatt|kette).
- Meine Entscheidungen gelten weiter: D11 im Chat bauen, Bild je Abschnitt, alles auf GitHub; D12 Blockgröße 0,5 m; D13 Spielwelt ist eine Insel, Inselwelt in 1.17; D14 Alpha 1.22 = NSES 1.0 nach Prompt 14 (dort fragst du mich, welche Standards 01–19 ich will, 01 und 02 Pflicht), 1.23 = Grafik und Animation; D15 Schwarzstein → Tiefstein → unzerstörbares Grundgestein; D16 Wesen graben höchstens 3 Blöcke unter sich, tiefer über Treppen (1.4), Leitern (1.8) und Fahrstühle (1.18).

Ablauf je Arbeitspaket: Prüfdatei der Version ergänzen, Modultests, Prüfsummen „Lichtung“, vollständiger Lauf auf einer Kopie (tools/volllauf_schnappschuss.sh, im Hintergrund, in derselben Antwort abwarten), Plan/CHANGELOG/Protokoll (Uhrzeit mit date lesen), Fingerabdruck der Definitionen nachführen, Commit und Push auf den Arbeitszweig, Bild an mich.
Lieferung jeder Version: vollständige Tests auf Godot 4.7.2 UND 4.5, Szenenstarts (tools/scene_smoke.gd), Python-Tests (python3 -m unittest discover -s tools/tests), Versionsvergleich gegen die letzte Version (tools/compare_versions.py), Leitlinie nachziehen (HANDOVER Schritt 4a), Doku (README, CHANGELOG, HANDOVER, Roadmap, test_results, architecture, save_format, implementation_status), ZIP und Windows-Build, Push nach main und version/alpha-1.N.

Nicht verifiziert und bei mir zu testen: Grafikkarte (GTX 1660 Ti / RTX 3080), Windows-Build, Bedienung von Hand, echtes Ollama.
```

---

## Prompt B – Prüf-Chat (Alpha 1.5 unabhängig prüfen)

```
Pflanzenwesen, Repository Docbert12/Pflanzenwesen – bitte Alpha 1.5 unabhängig prüfen, NICHT weiterbauen.

Hänge das Repository an (add_repo, owner Docbert12, repo Pflanzenwesen), klone es und lies docs/HANDOVER.md, docs/ROADMAP_ALPHA.md (Abschnitt „Alpha 1.5“), docs/plan_alpha_1_5.md und docs/ecology.md.

Prüfe den Lieferstand version/alpha-1.5 gegen den Plan:
1. Jeder Muss-Punkt M1–M11 und jede Abnahme A1–A9: Stimmt der Nachweis? Läuft die genannte Prüfung wirklich, und prüft sie, was sie behauptet? Gibt es Prüfungen, die immer bestehen?
2. Bilanzen: Werden alle Flüsse des Ökosystems gebucht (Trockenmasse, Stickstoff)? Gibt es einen Weg, auf dem Masse ohne Buchung entsteht oder verschwindet (Ernte, Sandbox, Göttermenü, Laden, Fernschritt, Tod, Keimung, Ausläufer, Kartenrand)?
3. Regeln: keine versteckte Wiederherstellung (E8), „Lichtung“ verhaltensgleich (Prüfsummen), alte Spielstände laden (Prüflinge 1.4), keine erfundenen Quellen in data/config/ecology.json, kein Technologiebaum.
4. Tests selbst laufen lassen: godot --headless --path . --import; godot --headless --path . -s res://tools/run_ecology_tests.gd; Prüfsummen mit tools/state_hash.gd; wenn Zeit ist, der vollständige Lauf auf einer Kopie (tools/volllauf_schnappschuss.sh).
5. Doku: Stimmen README, CHANGELOG und docs/test_results.md mit dem Code und den Zahlen überein?

Ergebnis: eine Liste der Befunde, je Befund Datei und Zeile, wie es zum Fehler kommt und wie schwer er ist, als docs/pruefung_alpha_1_5.md auf einem eigenen Zweig pruefung/alpha-1.5 (nicht main, keine Codeänderungen). Antworten auf Deutsch. Richte keine geplante Aufgabe ein, AUTOLAUF_STOPP bleibt auf main.
```

---

## Kurzüberblick für dich

- **Fertig in 1.5:** Pflanzen und Pilze wachsen aus Licht, Wasser, Wärme und Bodenstickstoff, vermehren sich, konkurrieren und zerfallen. 10 Excel-Arten sind spielbar. Heilkraut und Giftpflanze lernen die Wesen selbst kennen. Dazu Ökosystem-Übersicht (Taste P), Pflanzeninspektor und Sandbox im Göttermenü. Alles ist gebucht, und die Bilanzen gehen über ein ganzes Jahr auf.
- **Tests:** 1.162/1.162 (1.848,0 s) auf Godot 4.7.2, 1.162/1.162 (1.862,4 s) auf 4.5, Szenenstarts 10/10 ohne Fehler, Python 39/39; „Lichtung“ unverändert.
- **Offen:** Die Wesen verhungern auf „Lichtung im Jahreslauf“, das löst **Alpha 1.5.1** (dein D17, Prompt A, Auftrag 1). Dort beginnen neue Spiele dann mit **10 Wesen** (dein D18). Bäume, Moose und Wasserpflanzen sind noch nicht spielbar. Beobachtet ist nur ein Spieljahr, nicht mehrere.
- **Bitte bei dir testen:** Spiel auf der Grafikkarte, Windows-Build `Pflanzenwesen_alpha-1.5_windows.zip`, Taste P und Klick auf Pflanzen, Sandbox im Göttermenü (G).
