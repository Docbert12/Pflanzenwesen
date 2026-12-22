# Übergabe nach dem Bau von Alpha 1.5.1 … 1.14 – Prompt für den nächsten Chat

Stand: 22.12.2026, 14:00. Grundlage: dein Auftrag D20 („mach jetzt alle Updates bis 1.20“) und D21 („wir starten mit 3, die
vermehren sich dann bis zu 50 über Zeit“). Gebaut wurden die Versionen **1.5.1 bis 1.14** auf ihren Arbeitszweigen; **geliefert
ist noch keine davon** (main = `version/alpha-1.5`). Der nächste Chat liefert sie der Reihe nach aus und baut dann 1.15 bis 1.20.

So geht es weiter: einen neuen Chat öffnen und den Block „Prompt A“ **ganz** hineinkopieren.

---

## Prompt A – Bau- und Liefer-Chat

```
Pflanzenwesen, Repository Docbert12/Pflanzenwesen – weiter nach dem Bau von Alpha 1.5.1 bis 1.14 (Auftrag D20: alle Updates bis 1.20).

Hänge das Repository an (add_repo, owner Docbert12, repo Pflanzenwesen, Zugriff push), klone es und lies:
1. docs/UEBERGABE_alpha_1_14_bau.md (diese Übergabe: Stand je Zweig, Reihenfolge, Hilfsskripte, Stolperfallen),
2. docs/HANDOVER.md (Abschnitt 0, 3 „Feste Regeln“, 5 „Ablauf“, 9 „Stolperfallen“, 10 „Offene Punkte“),
3. docs/ROADMAP_ALPHA.md (Abschnitt 1 mit meinen Entscheidungen D1–D21, Abschnitt 6 je Version, Statustabelle, Änderungsprotokoll),
4. je Version den Plan docs/plan_alpha_1_N.md auf ihrem Arbeitszweig (wip/alpha-1.N).

Stand: main = version/alpha-1.5 (geliefert). Gebaut und gepusht, aber NICHT geliefert: wip/alpha-1.5.1, wip/alpha-1.6 … wip/alpha-1.14 (jede Stufe enthält die vorige per Merge). Es gibt keinen automatischen Dauerlauf: richte KEINE geplante Aufgabe ein, die Datei AUTOLAUF_STOPP bleibt auf main. Prüfe vor jedem Push die Sperre (bash tools/autolauf_sperre.sh pruefen) und pushe nicht, solange ein Lauf arbeitet.

Auftrag 1 – Alpha 1.5.1 fertig machen und liefern (wip/alpha-1.5.1, Plan docs/plan_alpha_1_5_1.md):
- Offen ist nur AP4 (Abnahme) und AP5 (Lieferung). Die Abnahmeläufe (je 50 Wesen, 32 Spieltage, tools/oekologie_jahr.gd) auf „Lichtung im Jahreslauf“ und „Seenland“ wurden durch einen Neustart der Sitzung bei Tag 19,0 bzw. 14,0 abgebrochen – bis dahin lebten alle 50, keine Skriptfehler, Vorrat und Fischfang liefen. Sie müssen neu laufen.
- Weil ein Lauf 15–25 Stunden dauert und Sitzungen neu starten können: ergänze zuerst in tools/oekologie_jahr.gd einen Zwischenstand (alle 2 Spieltage SaveManager.save, CSV im Anhängemodus, Argument zum Fortsetzen) und prüfe das Fortsetzen an einem kurzen Lauf. Dann beide Läufe parallel auf Kopien starten (Kopie ohne .git, eigenes XDG_DATA_HOME je Lauf, siehe Hilfsskripte in der Übergabe).
- Bilder AP2–AP4: python3 tools/bild_nahrung_reicht.py abnahme|fischen|vorrat <lichtung.csv> <seenland.csv> <ziel.png>.
- Danach Lieferung nach HANDOVER (Tests 4.7.2 UND 4.5, Szenenstarts, Python-Tests, compare_versions gegen version/alpha-1.5, Leitlinie, Doku, ZIP und Windows-Build, main + version/alpha-1.5.1) und die Übergabedatei.

Auftrag 2 – Alpha 1.6 bis 1.14 der Reihe nach liefern. Je Version: wip/alpha-1.N auf den gelieferten Stand der Vorversion bringen (git merge version/alpha-1.(N-1); Konflikte nur in der Leitlinien-Excel und data/generated/leitlinie/ durch Neubau lösen), Plan prüfen, fehlende Nachweise nachholen (siehe „Stand je Zweig“ in der Übergabe), Beobachtungslauf ab 1.6 mit Start 3 Wesen (D21) über 2 Spieljahre, Modul-Testliste und SHIPPED_DEFINITIONS in tests/test_modules.gd um neue Module ergänzen (bekannte 6 Fehler in test_modules ab 1.11 kommen genau daher), dann liefern.

Auftrag 3 – danach Alpha 1.15 bis 1.20 bauen und liefern (Roadmap Abschnitt 6; D19-Zusätze: 1.15 Messing und Löten, Glasblasen mit Metallrohr; 1.16 Papier; 1.17 Segel; 1.18 Fahrstühle (D16); 1.19 Draht ziehen). Je Version Plan docs/plan_alpha_1_N.md, Arbeitszweig wip/alpha-1.N, Prüflinge der Vorversion.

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
- Meine Entscheidungen gelten weiter: D11 im Chat bauen, Bild je Abschnitt, alles auf GitHub; D12 Blockgröße 0,5 m; D13 Spielwelt ist eine Insel, Inselwelt in 1.17; D14 Alpha 1.22 = NSES 1.0 nach Prompt 14 (dort fragst du mich, welche Standards 01–19 ich will, 01 und 02 Pflicht), 1.23 = Grafik und Animation; D15 Schwarzstein → Tiefstein → unzerstörbares Grundgestein; D16 Wesen graben höchstens 3 Blöcke unter sich, tiefer über Treppen (1.4), Leitern (1.8) und Fahrstühle (1.18); D19 Plan bis 1.33 mit vorgezogenen Grundlagen; D20 alle Updates bis 1.20; D21 neue Spiele starten mit 3 Wesen und wachsen über Nachwuchs bis 50 (ab 1.6; „Lichtung“ und Prüflinge behalten 50, 1.5.1 bleibt bei 50).

Ablauf je Arbeitspaket: Prüfdatei der Version ergänzen, Modultests, Prüfsummen „Lichtung“, vollständiger Lauf auf einer Kopie (im Hintergrund, in derselben Antwort abwarten), Plan/CHANGELOG/Protokoll (Uhrzeit mit date lesen), Fingerabdruck der Definitionen nachführen, Commit und Push auf den Arbeitszweig, Bild an mich.
Lieferung jeder Version: vollständige Tests auf Godot 4.7.2 UND 4.5, Szenenstarts (tools/scene_smoke.gd), Python-Tests (python3 -m unittest discover -s tools/tests), Versionsvergleich gegen die letzte Version (tools/compare_versions.py), Leitlinie nachziehen (HANDOVER Schritt 4a: tools/leitlinie/vokabular.py → A, python3 tools/build_leitlinie.py und --json), Doku (README, CHANGELOG, HANDOVER, Roadmap, test_results, architecture, save_format, implementation_status), ZIP und Windows-Build, Push nach main und version/alpha-1.N.

Nicht verifiziert und bei mir zu testen: Grafikkarte (GTX 1660 Ti / RTX 3080), Windows-Build, Bedienung von Hand, echtes Ollama.
```

---

## Stand je Zweig (22.12.2026, 14:00)

| Zweig | Kopf | Inhalt | Nachweis bisher | Offen bis zur Lieferung |
|---|---|---|---|---|
| `wip/alpha-1.5.1` | 7e66b28 (+ diese Übergabe) | Wildpflanzen fürs Frühjahr, Fischen (`ecology.fish`), Sammeln und Lagern mit Verderb, Spielwerte (B4), O8 | `test_food_supply` 39/39, Python 40/40, Prüfsummen gleich | **Abnahmeläufe A1/A2 neu** (siehe oben), A3/A4 aus den Läufen, Bilder AP2–AP4, Lieferung |
| `wip/alpha-1.6` | cf9a7ca | Lebensbaum und Nachwuchs (Prompt 7 Teil 1); **D21:** Startzahl im Neues-Spiel-Dialog (Standard 3, 1 … 50, nur Karten mit Ökokreislauf; „Lichtung“ unverändert) | `test_life_tree` _t09 PASS (Wahl 5 → 5, 999 → 50, Lichtung 50) | Dialogprüfung in `tests/run_tests.gd` im Gesamtlauf; Beobachtungslauf 2 Jahre mit Start 3 |
| `wip/alpha-1.7` | 6d532dc | Vererbung und Mutationen | `test_life_tree` 5/5 (A2: Prüfung zählt jetzt alle gleichzeitigen Geburten – im CHANGELOG „Geänderte Prüfung“) | Gesamtlauf |
| `wip/alpha-1.8` | 2b6cbac | Steinzeit I (Abschlagen, Fasern, Werfen, Leiter, mehrstöckige Wegsuche) | Modultests der Version | Gesamtlauf |
| `wip/alpha-1.9` | 4723f3d | Tiere, Jagd, tierische Werkstoffe | `test_animals` 53/53 | Gesamtlauf |
| `wip/alpha-1.10` | 0580702 | Feuer | `test_fire` 23/23 | Gesamtlauf; bekannte Meldung `fire_system.gd:102/105` in `test_modules` prüfen |
| `wip/alpha-1.11` | 7409d88 | Zähmung, Anbau, Haltbarmachen; **D19:** Gären/Mikroben, Salz, Bienen, Öl, Wachs | Haltung 45/45, Vorrat D19 34/34, Nahrung 40/40 | Gesamtlauf; Modul-Testliste |
| `wip/alpha-1.12` | 6da5d78 | Siedlungen, gemeinsames Bauen, Hebel, Spinnen und Weben | Siedlung 34/34 | Gesamtlauf |
| `wip/alpha-1.13` | e59decd | Ton, Keramik, eigener Ofen, Kupferguss, Kalk; **D19:** Glas, Auszüge, Salzsieden | Keramik 22/22, Glas 16/16, Feuer 23/23, Vorrat 34/34, Haltung 45/45; Module 65/71 (Modulliste, Abschnitte, Zeitmessung, SHIPPED_DEFINITIONS, VoxelData-Zugriff in `fire_system.gd:102/105`) | Gesamtlauf; Modulliste; `fire_system._covered` über WorldAccess statt `ctx.world.data` |
| `wip/alpha-1.14` | 1c06788 | Gemeinschaften, Regeln, Ruf, Führung, Religion, Rituale, Konflikte, Gefangenschaft, Zwang; **Fürsorge** mit Wundheilung, Hygiene, **einfachen Eingriffen (D19)**; Gemeinschaftsfenster (U) | `test_society` 37/37, Siedlung 34/34, Tiere 53/53, Geist 40/40, Vorrat D19 34/34, Module 65/71 (dieselben bekannten Fehler), Prüfsummen „Lichtung“ gleich, Leitlinie A 851 | Beobachtungsläufe mit `tools/gesellschaft_beobachtung.gd` (siehe „Beobachtung 1.14“); Gesamtlauf |
| `wip/alpha-1.15` … `1.20` | – | nicht begonnen | – | bauen |

Leitlinie (Spielstand A): 1.13 → 703, 1.14 → 851.

## Beobachtung 1.14 und Vergleich mit 1.13
Seenland, 10 Wesen, Startwert 12345, ein halber Spieltag, auf 1.13 und 1.14 gleich gemessen (Werkzeug wie
`tools/gesellschaft_beobachtung.gd`): **in beiden Versionen dieselben 3 Toten**, alle „getötet von Schattenwolf #1745“ in den
ersten 130 Sekunden (t = 50, 75, 129 s); gleiche Fluchtzeiten. 1.14 ändert daran nichts – zusätzlich waschen Wesen Wunden aus
(Zustand „pflegt“). **Befund für die Lieferung von 1.9 … 1.14:** Ein Raubtier tötet am Spielbeginn mehrere Wesen in zwei
Minuten; mit dem Start mit 3 Wesen (D21) kann das die ganze Bevölkerung auslöschen. Vor der Lieferung von 1.9 prüfen und
begründet lösen (z. B. Abstand der Raubtiere zum Start, Scheu/Sättigung der Raubtiere, Schutz in der Gruppe) – mit Messung.

## Bekannte offene Punkte
- 1.11 → 1.13: Beim Merge war die Korrektur „Bienenflächen über WorldAccess“ verloren gegangen – auf 1.13 und 1.14 nachgetragen
  (e59decd, 1c06788).
- 1.11: Erkenner „Sauerteigbrot“ feuert nie (Ereignis `food_cooked` mit Akteur 0) – beim Liefern beheben oder kennzeichnen.
- 1.11/1.13: Steinsalz und Solequellen brauchen Generator v3; Käse fehlt (keine Milch); Glasblasen erst mit Metallrohr (1.15).
- 1.14: Fesseln, Ollama für Regeln/Deutungen/Verhandlungen, Schienen von Brüchen nicht implementiert; Regeln, Rituale, Deutungen,
  Tore, Forderungen, Abspaltung und Eingriffe entstehen noch nicht spontan (Handlungen vorhanden, kontrolliert getestet).
- `tests/test_modules.gd`: 6 Fehler ab 1.11 (Modulliste, Abschnitte, Zeitmessung, SHIPPED_DEFINITIONS) – bei jeder Lieferung um die
  neuen Module (`ecology.farm` …, `technology.ceramics`, `society`) ergänzen.
- Beobachtungsläufe dauern lang (2 Kerne): Läufe parallel, Testketten nicht gleichzeitig mit den Abnahmeläufen starten.

## Hilfsskripte (im alten Chat unter /home/claude/skripte – im neuen Chat neu anlegen)
Vollständiger Testlauf auf einer Kopie (`volltest.sh <quelle> <name> [godot|godot45]`):
```bash
src=$1; name=$2; gd=${3:-godot}; dst=$HOME/pw_vt_$name
rm -rf "$dst"; mkdir -p "$dst"
(cd "$src" && tar cf - --exclude=.git --exclude=.godot . ) | (cd "$dst" && tar xf -)
export XDG_DATA_HOME=$HOME/xdg_vt_$name; rm -rf "$XDG_DATA_HOME"; mkdir -p "$XDG_DATA_HOME"
cd "$dst"; $gd --headless --path . --import >/dev/null 2>&1
timeout 14000 $gd --headless --path . -s res://tests/run_tests.gd > "$HOME/vt_$name.txt" 2>&1
```
Prüfsummen „Lichtung“ (`lichtung.sh <verzeichnis>`):
```bash
cd "$1"; declare -A S=([spiel]=8a47aa1594d43d4b77048e00 [werkstatt]=dfcaaad48d16ffd95d1ff9b5 [kette]=590346b6a35bfeae34110cce)
for m in spiel werkstatt kette; do h=$(timeout 900 godot --headless --path . -s res://tools/state_hash.gd -- 120 $m 2>&1 | grep GESAMT | awk '{print $2}')
  [[ "$h" == "${S[$m]}" ]] && echo "$m GLEICH" || echo "$m ABWEICHUNG $h"; done
```
Modultests nacheinander (`kette.sh <verzeichnis> <name> settlement module …` → `tools/run_<name>_tests.gd`), Beobachtungslauf
(`godot --headless --path . -s res://tools/oekologie_jahr.gd -- <karte> <tage> <wesen> 0.0166666667 <csv>` auf einer Kopie mit
eigenem `XDG_DATA_HOME`). Merge-Kaskade: Zweig für Zweig `git merge` der Vorstufe, nur Konflikte in
`design/Leitlinie_Steinzeit_bis_Zukunft.xlsx` und `data/generated/leitlinie/*` mit `--ours` und Neubau der Leitlinie lösen, bei
anderen Konflikten anhalten und von Hand lösen.

## Stolperfallen aus diesem Chat
- GDScript: `:=` kann aus ungetypten Werten (`ctx.society`, `ctx.farm`, `ctx.fire`, `ctx.kilns`, `ctx.ferment`) keinen Typ
  ableiten – explizit typisieren. Kein `%e`/`%g` (String.num_scientific). Neue `class_name` → erst `godot --headless --import`.
  `tools/check_scripts.gd` prüft `tests/` nicht – dafür `godot --headless --check-only -s res://tests/<datei>.gd`.
- Tests: nach dem Versetzen von Wesen einen kurzen Schritt laufen lassen, sonst findet der Raumindex (`nearby_creatures`) sie
  nicht. Gehege im Test mit 3 Zellen hohen Wänden (am Hang reicht 2 nicht).
- Neue Systeme nur aktiv, wenn etwas existiert (Gleichheitsnachweis „Lichtung“): neue Ereignisse nur senden, wenn ein Empfänger
  sie braucht (z. B. `project_task_abandoned` nur mit Regeln).
- Hintergrundläufe überleben einen Neustart der Sitzung nicht.
