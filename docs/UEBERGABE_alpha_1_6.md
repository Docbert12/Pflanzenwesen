# Übergabe nach Alpha 1.6 – Prompt für den nächsten Chat

Stand: 23.12.2026. **Alpha 1.6 – Lebensbaum und Nachwuchs** ist geliefert (`main` = `version/alpha-1.6`). Alpha 1.7 bis 1.14 sind auf ihren
Arbeitszweigen gebaut, aber nicht geliefert. Stand je Zweig: `docs/UEBERGABE_alpha_1_14_bau.md`, ergänzt durch die Liste unten.

So geht es weiter: einen neuen Chat öffnen und den Block **ganz** hineinkopieren.

```
Pflanzenwesen, Repository Docbert12/Pflanzenwesen – weiter nach Alpha 1.6 (Auftrag D20: alle Updates bis 1.20).

Hänge das Repository an (add_repo, owner Docbert12, repo Pflanzenwesen, Zugriff push), klone es und lies:
1. docs/UEBERGABE_alpha_1_6.md und docs/UEBERGABE_alpha_1_14_bau.md (Stand je Zweig, Hilfsskripte, Stolperfallen),
2. docs/HANDOVER.md (Abschnitt 0, 3, 5, 9, 10),
3. docs/ROADMAP_ALPHA.md (Abschnitt 1 mit D1–D21, Abschnitt 6 je Version, Status, Änderungsprotokoll),
4. je Version den Plan docs/plan_alpha_1_N.md auf ihrem Arbeitszweig.

Stand: main = version/alpha-1.6. Richte KEINE geplante Aufgabe ein, AUTOLAUF_STOPP bleibt auf main. Prüfe vor jedem Push die Sperre (bash tools/autolauf_sperre.sh pruefen).

Auftrag 1 – Alpha 1.7 bis 1.14 der Reihe nach liefern. Je Version: version/alpha-1.(N-1) einmischen; Programmversion in project.godot und Eintrag in SaveSchema.SHIPPED_DEFINITIONS; Prüflinge aus dem unveränderten Code der Vorversion erzeugen und in tests/test_save_fixtures.gd eintragen; Plan prüfen, fehlende Nachweise; Beobachtungslauf mit 3 Wesen über 2 Spieljahre; vollständige Tests auf 4.7.2 und 4.5; liefern. Bei 1.9 im Beobachtungslauf zeigen, dass die Raubtierlösung (T21) die Startbevölkerung schützt.
Auftrag 2 – Alpha 1.15 bis 1.20 bauen und liefern (Roadmap Abschnitt 6; D19-Zusätze: 1.15 Messing und Löten, Glasblasen mit Metallrohr; 1.16 Papier; 1.17 Segel; 1.18 Fahrstühle (D16); 1.19 Draht ziehen).
Arbeite, bis ich „stop“ sage. Nach jeder gelieferten Version bekomme ich eine Übergabedatei.

Feste Regeln (HANDOVER Abschnitt 3 gilt vollständig):
- Antworten an mich auf Deutsch. Am Ende jedes Abschnitts (Arbeitspakets) bekomme ich ein Bild, und alles kommt auf GitHub (Arbeitszweig pushen).
- Nichts unbemerkt entfernen. Tests nie löschen oder abschwächen (geänderte Prüfungen im CHANGELOG unter „Geänderte Prüfung“ begründen). Eine Quelle der Wahrheit, keine Parallelsysteme.
- Die Original-Excel nie ändern. Keine erfundenen Testergebnisse: Ungeprüftes heißt „nicht verifiziert“. Quellen nie erfinden – Werte ohne Quelle als Annahme kennzeichnen (unverified: true).
- Ollama nur abfragen, nie verwalten; Zugangsschlüssel nie speichern oder protokollieren.
- Kein Technologiebaum; gezielt ausgelöst ist nicht entdeckt.
- Spielstandformat: jede Änderung mit Migration, getestet an echten Prüflingen der Vorversion.
- Kein Force-Push, keine Zweige oder Tags löschen, gelieferte Versionszweige nie verändern; main ändert sich nur bei der Lieferung (dazu reine Doku-Nachträge).
- Die Karte „Lichtung“ ist der Gleichheitsnachweis: Prüfsummen nach jedem Arbeitspaket gleich (Sollwerte Plan 1.3 Abschnitt 5: 8a47aa1594d43d4b77048e00, dfcaaad48d16ffd95d1ff9b5, 590346b6a35bfeae34110cce; tools/state_hash.gd -- 120 spiel|werkstatt|kette).
- Meine Entscheidungen gelten weiter: D11 im Chat bauen, Bild je Abschnitt, alles auf GitHub; D12 Blockgröße 0,5 m; D13 Spielwelt ist eine Insel, Inselwelt in 1.17; D14 Alpha 1.22 = NSES 1.0 nach Prompt 14 (dort fragst du mich, welche Standards 01–19 ich will, 01 und 02 Pflicht), 1.23 = Grafik und Animation; D15 Schwarzstein → Tiefstein → unzerstörbares Grundgestein; D16 Wesen graben höchstens 3 Blöcke unter sich, tiefer über Treppen (1.4), Leitern (1.8) und Fahrstühle (1.18); D19 Plan bis 1.33 mit vorgezogenen Grundlagen; D20 alle Updates bis 1.20; D21 neue Spiele starten mit 3 Wesen und wachsen über Nachwuchs bis 50 (ab 1.6; „Lichtung“ und Prüflinge behalten 50, 1.5.1 bleibt bei 50).

Ablauf je Arbeitspaket: Prüfdatei der Version ergänzen, Modultests, Prüfsummen „Lichtung“, vollständiger Lauf auf einer Kopie (im Hintergrund, in derselben Antwort abwarten), Plan/CHANGELOG/Protokoll (Uhrzeit mit date lesen), Fingerabdruck der Definitionen nachführen, Commit und Push auf den Arbeitszweig, Bild an mich.
Lieferung jeder Version: vollständige Tests auf Godot 4.7.2 UND 4.5, Szenenstarts (tools/scene_smoke.gd), Python-Tests (python3 -m unittest discover -s tools/tests), Versionsvergleich gegen die letzte Version (tools/compare_versions.py), Leitlinie nachziehen (HANDOVER Schritt 4a: tools/leitlinie/vokabular.py → A, python3 tools/build_leitlinie.py und --json), Doku (README, CHANGELOG, HANDOVER, Roadmap, test_results, architecture, save_format, implementation_status), ZIP und Windows-Build, Push nach main und version/alpha-1.N.

Nicht verifiziert und bei mir zu testen: Grafikkarte (GTX 1660 Ti / RTX 3080), Windows-Build, Bedienung von Hand, echtes Ollama.
```

## Was sich auf den Arbeitszweigen seit der letzten Übergabe geändert hat
- **1.9:** Raubtier am Spielbeginn gelöst (Plan T21, Prüfungen Z22 4/4): Der Jäger lernt nach zwei Bissen, dass Wesen kein Fleisch geben; Tiere gehen als Beute vor; Reviere mindestens 50 m vom Lebensbaum. Die Wirkung auf die ganze Bevölkerung ist noch im Beobachtungslauf zu messen.
- **1.9 bis 1.14:** Modul-, Abschnitts- und Zeitmessungsliste in `tests/test_modules.gd` um das jeweils neue Modul ergänzt; `FireSystem` fragt das Gelände über `WorldAccess` (1.10). Noch nicht in einem Gesamtlauf geprüft.
- **Alle Zweige:** Speicherleck und schnellere Wahrnehmung aus 1.5.1 sind eingemischt. Der gelieferte Stand von 1.6 ist in 1.7 bis 1.14 eingemischt (alle kompilieren).
- **1.7:** Prüflinge aus 1.6, Programmversion und Fingerabdruck sind eingetragen; Baum 30/30, Vererbung 26/26, Prüflinge 18/18, Module 71/71, Prüfsummen gleich. Offen: V11 (Bild der sichtbaren Unterschiede), Beobachtungslauf, Gesamtlauf, Lieferung.
- **1.9:** Der Stickstoff von Tieren gefressener Nahrung wird nicht doppelt zurückgegeben; Tiere 57/57, Baum 31/31.
- **Ab 1.8:** Programmversion, `SHIPPED_DEFINITIONS` und Prüflinge der Vorversion fehlen noch (je Version bei der Lieferung).

## Hinweise für lange Läufe
- `godot --headless --path . -s res://tools/oekologie_jahr.gd -- <karte> <tage> <wesen> 0.0166666667 <csv> stand=<datei.json> alle=2 fortsetzen=1` – nach einem Neustart denselben Befehl noch einmal aufrufen.
- Jeden Lauf mit `taskset -c 0` bzw. `taskset -c 1` binden. Zeitprüfungen (16,7 ms) bestehen nur auf einem freien Kern.
- Nach Testläufen immer auf `SCRIPT ERROR` prüfen: Eine Prüfung, die mit einem Skriptfehler abbricht, fehlt still im Ergebnis.
- Prüfungen, die 50 Wesen brauchen: `life.sim.settings["fixed_population"] = true` vor `new_game` (seit D21 startet ein neues Spiel mit 3).
- Rechenzeiten hier: Volltest 50–60 Minuten je Godot-Version, zwei Spieljahre mit 3 Wesen auf der Lichtung 90 Minuten, auf „Seenland“ rund ein Tag (Wasser).

## Kurzüberblick für dich
- **Fertig in 1.6:** Neue Spiele beginnen mit 3 Wesen (im Dialog wählbar). Der Lebensbaum bringt Nachwuchs hervor, sichtbar im Baumfenster (Taste B).
- **Gemessen:** auf „Lichtung im Jahreslauf“ werden aus 3 Wesen in zwei Spieljahren 16, niemand stirbt (ein Lauf).
- **Tests:** 1.246/1.246 auf Godot 4.7.2, 1.246/1.246 auf 4.5, Szenen 10/10, Python 40/40.
- **Frage an dich:** Ein weiterer Lebensbaum braucht nach Prompt 7 genau 50 Opfer. Bei höchstens 50 Wesen wäre das die ganze Bevölkerung. Soll die Zahl kleiner werden, die Grenze höher, oder bleibt es so?
- **Bitte bei dir testen:** Grafikkarte, Windows-Build `Pflanzenwesen_alpha-1.6_windows.zip`, Startwahl im Dialog, Taste B, echtes Ollama.
