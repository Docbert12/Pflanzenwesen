# Übergabe nach Alpha 1.7 – Prompt für den nächsten Chat

Stand: 23.12.2026. **Alpha 1.7 – Vererbung und Mutationen** ist geliefert (`main` = `version/alpha-1.7`). Alpha 1.8 bis 1.14 sind auf ihren Arbeitszweigen gebaut, aber nicht geliefert; 1.15 ist im Bau. Stand je Zweig: Liste unten, dazu `docs/UEBERGABE_alpha_1_14_bau.md`.

So geht es weiter: einen neuen Chat öffnen und den Block **ganz** hineinkopieren. (Läuft dieser Chat noch, ist nichts zu tun.)

```
Pflanzenwesen, Repository Docbert12/Pflanzenwesen – weiter nach Alpha 1.7 (Auftrag D20: alle Updates bis 1.20).

Hänge das Repository an (add_repo, owner Docbert12, repo Pflanzenwesen, Zugriff push), klone es und lies:
1. docs/UEBERGABE_alpha_1_7.md und docs/UEBERGABE_alpha_1_14_bau.md (Stand je Zweig, Hilfsskripte, Stolperfallen),
2. docs/HANDOVER.md (Abschnitt 0, 3, 5, 9, 10),
3. docs/ROADMAP_ALPHA.md (Abschnitt 1 mit D1–D23, Abschnitt 6 je Version, Status, Änderungsprotokoll),
4. je Version den Plan docs/plan_alpha_1_N.md auf ihrem Arbeitszweig.

Stand: main = version/alpha-1.7. Richte KEINE geplante Aufgabe ein, AUTOLAUF_STOPP bleibt auf main. Prüfe vor jedem Push die Sperre (bash tools/autolauf_sperre.sh pruefen).

Auftrag 1 – Alpha 1.8 bis 1.14 der Reihe nach liefern. Je Version: version/alpha-1.(N-1) einmischen; Programmversion in project.godot und Eintrag in SaveSchema.SHIPPED_DEFINITIONS; Prüflinge aus dem unveränderten Code der Vorversion erzeugen und in tests/test_save_fixtures.gd eintragen; Plan prüfen, fehlende Nachweise; Beobachtungslauf mit 3 Wesen über 2 Spieljahre; vollständige Tests auf 4.7.2 und 4.5; liefern. Bei 1.9 im Beobachtungslauf zeigen, dass die Raubtierlösung (T21) die Startbevölkerung schützt.
Auftrag 2 – Alpha 1.15 (Arbeitszweig wip/alpha-1.15, Plan docs/plan_alpha_1_15.md) bis 1.20 bauen und liefern (Roadmap Abschnitt 6; D19-Zusätze: 1.15 Messing und Löten, Glasblasen mit Metallrohr; 1.16 Papier; 1.17 Segel; 1.18 Fahrstühle (D16); 1.19 Draht ziehen).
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
- Meine Entscheidungen gelten weiter: D11 im Chat bauen, Bild je Abschnitt, alles auf GitHub; D12 Blockgröße 0,5 m; D13 Spielwelt ist eine Insel, Inselwelt in 1.17; D14 Alpha 1.22 = NSES 1.0 nach Prompt 14 (dort fragst du mich, welche Standards 01–19 ich will, 01 und 02 Pflicht), 1.23 = Grafik und Animation; D15 Schwarzstein → Tiefstein → unzerstörbares Grundgestein; D16 Wesen graben höchstens 3 Blöcke unter sich, tiefer über Treppen (1.4), Leitern (1.8) und Fahrstühle (1.18); D19 Plan bis 1.33 mit vorgezogenen Grundlagen; D20 alle Updates bis 1.20; D21 neue Spiele starten mit 3 Wesen und wachsen über Nachwuchs bis 50 (ab 1.6; „Lichtung“ und Prüflinge behalten 50, 1.5.1 bleibt bei 50); D22 Metall, Stein, Holz und Tierteile im Körper, die Wesen merken, dass sie anders sind, und bewundern oder verabscheuen es (1.7: Bemerken, Stein/Kupfer/Holz über das Göttermenü; 1.9: Tierteile; 1.14: selbst ein- und ausbauen, Haltung von Gruppen; weitere Metalle mit 1.15 und 1.19); D23 ein Wesen bekommt immer mehr zu sagen und kann eine Linie verfolgen – nur Kupferwesen (Opferung der anderen, Kupfer in den Lebensbaum) oder zurück zum Ursprung (Opferung der Veränderten) – nie automatisch, Gefolgsleute können sich weigern (1.9: Kupfer im Lebensbaum; 1.14: Einfluss, Linie, Opferung).

Ablauf je Arbeitspaket: Prüfdatei der Version ergänzen, Modultests, Prüfsummen „Lichtung“, vollständiger Lauf auf einer Kopie (im Hintergrund, in derselben Antwort abwarten), Plan/CHANGELOG/Protokoll (Uhrzeit mit date lesen), Fingerabdruck der Definitionen nachführen, Commit und Push auf den Arbeitszweig, Bild an mich.
Lieferung jeder Version: vollständige Tests auf Godot 4.7.2 UND 4.5, Szenenstarts (tools/scene_smoke.gd), Python-Tests (python3 -m unittest discover -s tools/tests), Versionsvergleich gegen die letzte Version (tools/compare_versions.py), Leitlinie nachziehen (HANDOVER Schritt 4a: tools/leitlinie/vokabular.py → A, python3 tools/build_leitlinie.py und --json), Doku (README, CHANGELOG, HANDOVER, Roadmap, test_results, architecture, save_format, implementation_status), ZIP und Windows-Build, Push nach main und version/alpha-1.N.

Nicht verifiziert und bei mir zu testen: Grafikkarte (GTX 1660 Ti / RTX 3080), Windows-Build, Bedienung von Hand, echtes Ollama.
```

## Stand je Arbeitszweig
- **1.8** (`wip/alpha-1.8`): Code fertig, 1.7 eingemischt, Prüflinge aus 1.7 eingetragen (13/13). Offen: Beobachtungslauf, Gesamtläufe, Lieferung.
- **1.9** (`wip/alpha-1.9`): dazu Tierteile im Körper (D22 c) und Kupfer oder Stein im Lebensbaum (D23 a) gebaut. Offen: ganze Tierprüfung noch einmal, Beobachtungslauf mit dem Nachweis zu T21, Gesamtläufe, Prüflinge aus 1.8, Lieferung.
- **1.10 bis 1.13:** gebaut, Vorversionen eingemischt; Prüflinge, Beobachtungsläufe und Gesamtläufe fehlen.
- **1.14** (`wip/alpha-1.14`): dazu Einfluss, Linie, Opferung, Rückkehr zum Ursprung, selbst ein- und ausbauen (D22 d, D23 b–d) mit `tests/test_power.gd`. Offen: Gesellschafts- und Machtprüfung noch einmal zusammen, Prüfsummen, Häufigkeit im Beobachtungslauf messen, Gesamtläufe, Lieferung.
- **1.15** (`wip/alpha-1.15`): im Bau – Erze, Aufbereitung, Verhütten, Legierungen, zweiteilige Formen, Pickel, Gänge für die Wegsuche (Stand im Plan).

## Hinweise für lange Läufe
- `godot --headless --path . -s res://tools/oekologie_jahr.gd -- <karte> <tage> <wesen> 0.0166666667 <csv> stand=<datei.json> alle=2 fortsetzen=1` – nach einem Neustart denselben Befehl noch einmal aufrufen.
- Jeden Lauf mit `taskset -c 0` bzw. `taskset -c 1` binden. Zeitprüfungen (16,7 ms) bestehen nur auf einem freien Kern.
- Nach Testläufen immer auf `SCRIPT ERROR` prüfen: Eine Prüfung, die mit einem Skriptfehler abbricht, fehlt still im Ergebnis.
- Prüfungen, die 50 Wesen brauchen: `life.sim.settings["fixed_population"] = true` vor `new_game` (seit D21 startet ein neues Spiel mit 3).
- Rechenzeiten hier: Volltest 50–60 Minuten je Godot-Version, zwei Spieljahre mit 3 Wesen auf der Lichtung 90 Minuten, auf „Seenland“ rund ein Tag (Wasser).

## Kurzüberblick für dich
- **Fertig in 1.7:** Nachkommen erben zehn Merkmale mit Vor- und Nachteilen, Mutationen, Merkmale über das Wurzelbeet. Wesen merken, wenn jemand anders aussieht, und bewundern oder meiden ihn; Stein, Kupfer und Holz lassen sich einbauen (Göttermenü G).
- **Gemessen:** aus 3 Wesen werden in zwei Spieljahren 17, niemand stirbt; am Ende bewundern 15 Wesen ein ungewohntes Aussehen, 1 schaudert (ein Lauf).
- **Tests:** 1.331/1.331 auf Godot 4.7.2, 1.331/1.331 auf 4.5, Szenen 10/10, Python 40/40.
- **Frage an dich (noch offen):** Ein weiterer Lebensbaum braucht nach Prompt 7 genau 50 Opfer. Bei höchstens 50 Wesen wäre das die ganze Bevölkerung. Soll die Zahl kleiner werden, die Grenze höher, oder bleibt es so?
- **Bitte bei dir testen:** Grafikkarte, Windows-Build `Pflanzenwesen_alpha-1.7_windows.zip`, Baumfenster (Taste B), Einbauten im Göttermenü (G), echtes Ollama.
