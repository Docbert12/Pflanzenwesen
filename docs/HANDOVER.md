# HANDOVER – zuerst lesen (für jede KI-Sitzung, jeden neuen Chat)

Dieses Dokument ist das **Gedächtnis des Projekts**. Es hängt nicht am Chatverlauf. Wer an Pflanzenwesen weiterarbeitet, liest es **vor** jeder Änderung und aktualisiert es **am Ende** jedes Prompts bzw. jeder Alpha-Version.

**Stand 19.12.2026: Alpha 1.3 – Zeit, Himmel und Klima ist in Arbeit** (Entscheidung D11: alle Versionen nacheinander, im Chat, nichts Automatisches). Arbeitszweig **`wip/alpha-1.3`**, Plan mit Arbeitspaketen und Nachweisen **`docs/plan_alpha_1_3.md`**, Modell `docs/climate.md`. `main` ist weiter der Lieferstand Alpha 1.2. Wer weiterbaut oder prüft, liest zuerst **Abschnitt 0**.

**Stand 04.12.2026: Alpha 1.2 – Große Welt I ist geliefert. Der Dauerlauf ist danach angehalten (D10).** Offene Punkte: Abschnitt 10 und `docs/plan_alpha_1_2.md` Abschnitt 6.

**Seit 03.12.2026 Dauerlauf (Entscheidung D8):** Eine geplante Aufgabe startet stündlich einen Lauf ohne Chat; immer nur einer arbeitet (Sperre `autolauf/sperre`). Jeder Lauf erledigt ein Arbeitspaket aus `docs/plan_alpha_1_N.md` und liefert eine fertige Version selbst aus. **Regeln: `docs/AUTOLAUF.md`.** Alpha 1.2 wurde so gebaut und am 04.12.2026 geliefert (Plan `docs/plan_alpha_1_2.md`, Verlauf auf `wip/alpha-1.2`). Fragen an den Nutzer: `docs/autolauf_fragen.md`; Verlauf: `docs/autolauf_protokoll.md`. **Zielversion des Dauerlaufs war Alpha 1.2 (D10):** Er ist angehalten – Stoppschalter `AUTOLAUF_STOPP` liegt auf `main`, die geplante Aufgabe „Pflanzenwesen Dauerlauf“ ist pausiert. Fortsetzen nur auf Entscheidung des Nutzers (neue Zielversion in `docs/AUTOLAUF.md` Abschnitt 1, Datei löschen, Aufgabe wieder einschalten).

**Ab 25.11.2026 gilt die Roadmap `docs/ROADMAP_ALPHA.md`:** Versionen heißen **Alpha 1.1, 1.2, …**; dort stehen die Entscheidungen des Nutzers (D1–D6), die Reihenfolge Alpha 1.1–1.21, der Zuschnitt jeder Version, die Zielarchitektur (Modularisierung, große Welten, Weltkarte) und das Versionsschema. Nach diesem Dokument **immer** die Roadmap lesen.

## 0. Übergabe vom 19.12.2026: Bau-Chat und Prüf-Chat (D11)
Der Nutzer führt die Arbeit in zwei neuen Chats weiter. Beide binden `Docbert12/Pflanzenwesen` an und holen den Arbeitszweig: `git fetch --depth=50 origin wip/alpha-1.3` und `git checkout -B wip/alpha-1.3 FETCH_HEAD`.

**Bau-Chat (baut weiter):**
1. Diese Datei, `docs/ROADMAP_ALPHA.md` (Abschnitt 1 mit D11, Abschnitt 6 „Alpha 1.3“), `docs/plan_alpha_1_3.md` und `docs/climate.md` lesen.
2. `bash tools/autolauf_einrichten.sh`, `godot --headless --path . --import`, `godot --headless --path . -s res://tools/check_scripts.gd`.
3. Das erste Arbeitspaket in Plan Abschnitt 4 mit Status „offen“ oder „teilweise“ nehmen. Je Paket: neue Prüfungen in `tests/test_climate.gd` (Einzelstart `godot --headless --path . -s res://tools/run_climate_tests.gd -- --only=_tNN`), Modultests, Prüfsummen „Lichtung“ (Plan Abschnitt 5), vollständiger Lauf auf einem Schnappschuss (`tools/volllauf_schnappschuss.sh`, Abschnitt 9), Status und Nachweis im Plan, Zeile im Protokoll, Commit „Alpha 1.3 (Arbeit): APx – kurz“, Push auf `wip/alpha-1.3`.
4. Sind alle Pakete erledigt und die Lieferbedingungen erfüllt (`docs/AUTOLAUF.md` Abschnitt 5): liefern nach Abschnitt 5 „Ende“ (`main` und `version/alpha-1.3`), dann Alpha 1.4 mit `docs/plan_alpha_1_4.md` beginnen (D11).
5. Nichts Automatisches einrichten (keine geplante Aufgabe); `AUTOLAUF_STOPP` bleibt auf `main`.

**Prüf-Chat (prüft, baut nichts Neues):**
1. Dieselben Dokumente lesen. Geprüft wird der Stand von `wip/alpha-1.3` gegen den Plan: Stimmt jeder Status „erledigt“ mit Code und Prüfung überein? Fehlt eine Prüfung für eine Behauptung?
2. Selbst laufen lassen, nicht dem Protokoll glauben: vollständiger Lauf auf 4.7.2 **und** 4.5 (nacheinander), `tools/scene_smoke.gd`, Python-Tests, Prüfsummen „Lichtung“ (`tools/state_hash.gd`, Sollwerte Plan Abschnitt 5), Versionsvergleich gegen `version/alpha-1.2` (`python3 tools/compare_versions.py git:FETCH_HEAD .` nach `git fetch --depth=1 origin version/alpha-1.2`).
3. Besonders ansehen: die Entscheidungen E1–E8 im Plan (vor allem E1: Lichtung bleibt gleichmäßig; E3: Licht mit Sättigung, Winter = 30 % Lichtenergie, Risiko für die Bevölkerung), die geänderten Prüfungen in `tests/test_modules.gd` (CHANGELOG „Geänderte Prüfungen“), Rechenmodell in `docs/climate.md` gegen `scripts/world/sky_model.gd`, `game_calendar.gd`, `star_field.gd`.
4. Befunde als Liste mit Datei und Zeile an den Nutzer; Korrekturen macht der Bau-Chat (nicht beide Chats gleichzeitig auf `wip/alpha-1.3` pushen – vor jedem Push `git fetch` und prüfen, ob der Zweig weitergelaufen ist).

## 1. Projekt in einem Satz
Godot-4-Spiel „Pflanzenwesen“: 3D-Voxelwelt mit 50 individuellen Pflanzenwesen (Körper aus Teilen und Materialien, Stoffwechsel, Wahrnehmung, Gedächtnis, Lernen, Beziehungen, Gespräche), Lebensbaum, Göttermenü, optionale lokale KI über Ollama. Aufgebaut in **13 Prompts**, die der Nutzer nacheinander liefert. Datenbasis: Excel `design/Pflanzenwesen_Voxel_Datenbasis.xlsx` (wird nie verändert, nur importiert).

## 1a. Repository
- GitHub: **https://github.com/Docbert12/Pflanzenwesen** (seit 2026-11-24), Hauptzweig `main` = immer der neueste ausgelieferte Stand.
- **Umzug:** Bis v0.6.0 lag das Projekt in `Robert-JosepSubiranaSlotos/pflanzenwesen`. Der Stand v0.6.0 wurde unverändert übernommen (neues Repository: Zweig `version/v0.6.0`, Commit 2e60241). Der ältere Verlauf v0.1.0–v0.6.0 und die Versionszweige liegen weiter im alten Repository; die Commit-Nummern in der Tabelle unten bis v0.6.0 beziehen sich auf das alte Repository. Beide Repositorys heißen `pflanzenwesen` und lassen sich deshalb nicht in derselben Claude-Sitzung anbinden.
- **Versionsmarken sind Zweige `version/vX.Y.Z`**, ab Alpha **`version/alpha-1.N`** (die Claude-Arbeitsumgebung darf keine Git-Tags hochladen). Ein Versionszweig wird nach der Lieferung nicht mehr verändert. Versionsschema Alpha: `docs/ROADMAP_ALPHA.md` Abschnitt 4.
- Das ZIP für den Nutzer enthält **kein** `.git` (Befehl in Abschnitt 5; die Arbeitsumgebung klont flach, ein mitgeliefertes `.git` hätte nur einen unvollständigen Verlauf). Der vollständige Verlauf liegt auf GitHub. Tags `vX.Y.Z` entstehen nur lokal in der Arbeitsumgebung und können nicht hochgeladen werden; maßgeblich sind die Versionszweige.

| Version | Commit |
|---|---|
| v0.1.0 | 2034603 |
| v0.2.0 | 91aee27 |
| v0.3.0 | c7d0b98 |
| v0.4.0 | 26dc574 |
| v0.5.0 | 098a957 |
| v0.5.1 | 2668786 (+ Doku-Nachtrag Repository) |
| v0.6.0 | 50bc72c (+ Nachtrag Commit-Hash) – altes Repository |
| v0.6.0 (Übernahme) | 2e60241 – neues Repository `Docbert12/Pflanzenwesen`, inhaltlich identisch |
| v0.6.1 | 3a968e9 (+ Nachtrag Commit-Hash) – Prompt 6B |
| alpha-1.1 | 33c0765 – Zweig `version/alpha-1.1`, Fundament, 28.11.2026 |
| alpha-1.2 | 582a47a – Zweig `version/alpha-1.2`, Große Welt I, 04.12.2026 (im Dauerlauf) |
| alpha-1.3 | **in Arbeit** – Arbeitszweig `wip/alpha-1.3` (seit 19.12.2026), noch kein Versionszweig |

**Arbeitszweige:** `wip/alpha-1.2` = Arbeitsverlauf von Alpha 1.2 (ein Commit oder mehrere je Arbeitspaket, Dauerlauf); abgeschlossen auf `main`. `autolauf/sperre` = Sperre des Dauerlaufs (Zustands-Commits, bleibt bestehen). `wip/alpha-1.1` = Arbeitsverlauf von Alpha 1.1 (erster Commit: die Prüflinge Format 5 aus unverändertem v0.6.1-Code); abgeschlossen auf `main`. `wip/prompt-06b` = Arbeitsverlauf von Prompt 6B (Zwischenstände vom 24./25.11.2026); abgeschlossen und als v0.6.1 ausgeliefert. Der Zweig bleibt als Verlauf erhalten, weitergearbeitet wird auf `main`. Entscheidungen und Begründungen von 6B: `docs/plan_prompt_06b.md`.

**Neuer Chat** (seit 28.11.2026 etwa alle 3 Versionen, Gruppen in `docs/ROADMAP_ALPHA.md` Abschnitt 4): Der Nutzer schreibt „Pflanzenwesen, Repository Docbert12/Pflanzenwesen, weiter mit Alpha 1.N“ (früher: „hier ist Prompt N“). Dann: Repository anbinden, klonen, diese Datei und `docs/ROADMAP_ALPHA.md` lesen, den Abschnitt der Version und die dort genannten Prompt-Abschnitte lesen, `docs/plan_alpha_1_N.md` anlegen. Für den Versionsvergleich die letzte Version holen: `git fetch --depth=1 origin version/vX.Y.Z` und `python3 tools/compare_versions.py git:FETCH_HEAD .` (oder `git:origin/version/vX.Y.Z`).

## 2. Stand
Testzahlen: **792 Prüfungen** (Godot 4.7.2 und 4.5), 8 Szenenstarts, 39 Python-Tests – Stand Alpha 1.2 (`docs/test_results.md`).

| Prompt | Inhalt | Version | Status |
|---|---|---|---|
| 1 | Physiklabor | v0.1.0 | fertig |
| 2 | Voxelwelt, Modelle, Excel-Import | v0.2.0 | fertig |
| 3 | Lebenssimulation (Hunger, Nahrung, Handlungen, Speichern) | v0.3.0 | fertig |
| 4 | Persönlichkeit, Erinnerung, Lernen, Beziehungen, Göttermenü | v0.4.0 | fertig |
| 5 | Ollama-Anbindung, Pläne, Gespräche, Hörensagen | v0.5.0 | fertig – **echte Ollama-Verbindung noch nicht verifiziert** |
| – | HANDOVER, Versionsvergleich, Git-Verlauf | v0.5.1 | fertig |
| 6 | Experimente, Werkzeugherstellung, praktisches Wissen, Testwerkstatt | v0.6.0 | fertig – Modellvorschläge für Versuche **mit echtem Ollama nicht verifiziert** |
| 6B | Excel-Abgleich, Arbeitsanimationen, eigenständige Herstellung + verbindlicher Zusatz Werkzeug- und Materialkette (Hammer bauen → schlagen → Bruchstücke sammeln → lagern / verbauen / schmelzen) | v0.6.1 | fertig – Gegenstandsherstellung und **ein** einfaches Einzelbauwerk (Steinreihe); **Siedlungsbau nicht** (Prompt 9); Graben/Verdichten nur vorbereitet; Ollama-Anfrageart `work` **mit echtem Ollama nicht verifiziert**; Animationen nur als Standbilder geprüft. Texte: `design/prompts/prompt_06b_*.txt`, Doku: `docs/work_chains.md`, `docs/animations.md` |
| Leitlinie | Leitlinien-Excel „Steinzeit → Zukunft“ (Designdokument, kein Spielinhalt): `design/Leitlinie_Steinzeit_bis_Zukunft.xlsx`, Quellen `design/leitlinie/`, Doku `docs/leitlinie.md`; mit **Alpha-Plan** (ab welcher Alpha-Version jede Erfindung physikalisch möglich sein soll) | – (Stand 0.6.1) | fertig (25.11.2026) |
| Roadmap | **Plan Alpha 1.1 – 1.21** nach den Entscheidungen des Nutzers vom 25.11.2026 – `docs/ROADMAP_ALPHA.md` | – (Stand 0.6.1) | fertig (25.11.2026) |
| **Alpha 1.1** | **Fundament:** 16 Simulationsmodule (`SimModule`, `ModuleRegistry`), `WorldAccess`, Kartenvorlagen `data/maps`, Neues-Spiel-Dialog, Speicherformat 6 (Abschnitte je Modul, Chunk-Deltas, Migration 5 → 6), Zufallsströme je Modul, Vermessung, Windows-Exportprofil. Keine neuen Spielinhalte, Verhalten bitgleich zu v0.6.1. Plan und Aufgabenliste: `docs/plan_alpha_1_1.md` | alpha-1.1 | **fertig (28.11.2026)**, 564/564 auf 4.7.2 und 4.5. Nicht verifiziert: Bildzeiten auf Grafikkarte, Windows-Build unter Windows, Dialog von Hand. **Nächste Version: Alpha 1.2** |
| **Alpha 1.2** | **Große Welt I:** Speicher-Chunks 16³, Generator `landschaft_v1` (Höhenzüge, Täler, Seen, Bäche, fünf Excel-Biome), Streaming von Daten und Darstellung im Hintergrund, Kartenvorlagen „Weite Landschaft“ (144 × 48 × 144 m, 20,25-fach), „Waldtal“, „Seenland“, „Hügelland“, „Tal 256 m“, Neues-Spiel-Dialog mit Vorschau, Spielstand nur geänderter Chunks, hierarchische Navigation, Module `world.water`, `mind.exploration`, `sim.zones`, Fernsicht, Übersichtskarte (M), Messszene „Leistungsprobe“. Lichtung bitgleich zu 1.1, Format 6 unverändert. Plan: `docs/plan_alpha_1_2.md` | alpha-1.2 | **fertig (04.12.2026)**, 792/792 auf 4.7.2 und 4.5. Nicht verifiziert: Bildzeiten auf Grafikkarte, Windows-Build unter Windows, Bedienung von Hand. **Dauerlauf danach angehalten (D10)** |
| Zusatz | Weltarchitektur: 20-fache Fläche, 0,25-m-Blöcke, Abbau und Bau mit Massenbilanz – `design/prompts/prompt_zusatz_weltarchitektur_abbau_bauen.txt` | → Alpha 1.1 (Vorbereitung, **erledigt**), **1.2** (große Welt, **erledigt**), **1.4** (Abbau, Bau, Geologie) | 1.1- und 1.2-Anteil fertig; 1.4 geplant |
| 7 | Lebensbaum, Fortpflanzung, Vererbung, Mutationen, weitere Bäume – `prompt_07_…` | → Alpha **1.6** (Nachwuchs) und **1.7** (Vererbung) | geplant |
| 8 | Ökosystem, Wildtiere, Zähmung, Zucht, Landwirtschaft – `prompt_08_…` | → Alpha **1.5** (Pflanzen), **1.9** (Tiere), **1.11** (Zähmung, Landwirtschaft) | geplant |
| 9 | Siedlungen, gemeinsames Bauen, Vorräte, Arbeitsteilung, Besitz, Handel – `prompt_09_…` | → Alpha **1.12** | geplant |
| 10 | Gemeinschaften, Religion, Regeln, Führung, Konflikte, Gefangenschaft – `prompt_10_…` | → Alpha **1.14** | geplant |
| 11 | Schrift, Bücher, Wissen – `prompt_11_schrift_buecher_wissen.txt` | → Alpha **1.16** (nach 9 und 10, Entscheidung des Nutzers) | geplant |
| 12 | Materialphysik, Reaktionen/Verbrennung, Strahlung, Mechanik, Elektrik – `prompt_12_…` | → **vorgezogen**: Verbrennung Alpha 1.10, Hebel 1.12, Reduktion/Legieren 1.15; Rest 1.18 (Mechanik II) und 1.20 (Strahlung, Elektrik) | geplant |
| 13 | Gesamtaudit, Balance, Leistung, Windows-Export – `prompt_13_…` | → Alpha **1.21** (Windows-Build wird ab 1.1 versucht) | geplant |
| Neu | Zwischenschritte aus der Leitlinie: Zeit/Himmel/Klima **1.3**, Steinwerkzeuge/Fasern/Werfen **1.8**, Feuer **1.10**, Ton/Keramik/eigener Ofen **1.13**, Erz/Bronze **1.15**, Weltkarte mit Regionen **1.17**, Eisen **1.19** | Alpha 1.x | geplant (Entscheidung D1: Claude ordnet organisch) |

Alle Prompt-Texte werden in `design/prompts/prompt_NN_*.txt` abgelegt, sobald sie kommen.

## 3. Feste Regeln (gelten für alle Prompts, bis der Nutzer sie ändert)
1. **Nichts unbemerkt entfernen.** Bestehende Funktionen, Tests, Daten und Dokumente bleiben. Wer etwas entfernt oder umbaut, begründet es im CHANGELOG unter „Entfernt/Geändert“. Pflicht: `tools/compare_versions.py` vor jeder Lieferung (Abschnitt 6).
2. **Tests werden nie gelöscht, nur ergänzt.** Umbenennen nur mit Grund. Alle Tests müssen auf Godot 4.7.2 **und** 4.5 bestehen, bevor geliefert wird.
3. **Eine Quelle der Wahrheit, keine Parallelsysteme.** Vorhandene Module erweitern statt duplizieren. `DecisionSystem` ist der **einzige** Entscheider je Wesen; `ActionExecutor` die einzige Handlungsausführung; `LifeSimulation` der einzige Simulationspfad (Spielszene und Tests nutzen denselben).
4. **Die Original-Excel nie ändern.** Ein Excel-Eintrag allein aktiviert nichts – erst Code + Test machen etwas wirksam (Status in `data/config/implementation_status.json`).
5. **Keine erfundenen Testergebnisse.** Ungeprüftes ausdrücklich als „nicht verifiziert“ kennzeichnen. Simulierte Dienste nie als echte ausgeben.
6. **Ollama nur abfragen:** nie Modelle laden/löschen, nie Dienst starten/stoppen; Adresse und Modell konfigurierbar; nur lokal, außer ausdrücklich erlaubt; keine Cloud-Ausweichverbindung; Zugangsschlüssel nie speichern oder protokollieren.
7. **Modellantworten sind untrusted data.** Wirkung nur über Prüfung (`ResponseValidator`) und vorhandene Handlungen; Regeln im Code, nicht nur im Prompt.
8. **Erfindungen-Excel** (`design/Erfindungen_nach_Kategorien_und_Stufen.xlsx`) nur als **inaktive Ideenliste** (`data/generated/ideas/inventions_catalog.json`, alle `idea_only`) – keine globalen Boni, keine Epochen, keine Freischaltungen.
8a. **Kein Technologiebaum (seit Prompt 6):** Technik entsteht nur aus Material, Geometrie, Energie, Körper und ausgeführten Handlungen. Kein Name und kein Modellvorschlag erzeugt eine Fähigkeit. Wissen ist je Wesen (`Creature.tech`), mit Stufen gehört < zugesehen < versucht < erfolgreich; „versucht/erfolgreich“ nur durch **eigene** ausgeführte Versuche. Testausrüstung (Heizung, Tiegel, Form) gibt es nur in der Testwerkstatt.
8b. **Gezielt ausgelöst ≠ entdeckt:** Regeltests und Werkstattknöpfe beweisen, dass ein Vorgang funktioniert. Spontanes Verhalten wird nur im Beobachtungslauf gemessen und als Messwert berichtet, nie als Erfolg ausgegeben.
9. **Speicherformat:** Jede Formatänderung erhöht `SaveSchema.FORMAT_VERSION` und bekommt eine Migration aus der **tatsächlich vorhandenen** Vorversion, getestet mit einem **echten** Spielstand der Vorversion (Prüfling vor jeder Codeänderung erzeugen, Abschnitt 7). Original vor der Migration sichern.
10. **Sprache:** Antworten, Oberfläche und Doku auf Deutsch.

## 4. Hardware und Umgebung des Nutzers
- Entwicklung/Spielen auf PC mit **GTX 1660 Ti** (6 GB) → Modelle 3–4 Mrd. Parameter; zweiter PC mit **RTX 3080** (10 GB) → 7–9 Mrd.
- Ollama ist auf dem Nutzer-PC installiert. Die Cloud-Arbeitsumgebung der KI hat **kein** Ollama und **keine** GPU: Modelltests laufen beim Nutzer (`tools/ollama_live_test.gd`, Bericht `user://ollama_live_report.txt`) oder, falls die Claude-Desktop-App den Ordner freigibt, über diese.
- Godot-Versionen für Tests: 4.7.2 und 4.5 (Arbeitsumgebung: `/home/claude/tools/godot/`).

## 5. Ablauf eines Prompts (Checkliste)
Im **Dauerlauf** gilt zusätzlich `docs/AUTOLAUF.md` (Ablauf je Lauf, Sperre, Lieferbedingungen).

**Beginn**
1. Repository klonen/aktualisieren; `docs/HANDOVER.md` (dieses Dokument) lesen, danach die im Prompt genannten Dokumente.
2. Prompt-Text nach `design/prompts/prompt_NN_*.txt` legen.
3. Bestandsprüfung wie vom Prompt verlangt; bei Formatänderung **zuerst** Prüfling der Vorversion erzeugen. Ab Alpha: `docs/plan_alpha_1_N.md` mit **Aufgabenliste mit Nachweis** (jeder Muss-Punkt und jeder Prompt-Abschnitt; offene Punkte der Vorversion übernehmen) – Roadmap Abschnitt 4. Nach einer automatischen Kürzung des Chats: HANDOVER, Roadmap und diese Liste neu lesen.
4. Vor dem Bauen: `godot --headless --path . --import`, dann vollständige Tests laufen lassen (Ausgangsbasis bestätigen).

**Ende**
1. Vollständige Tests auf 4.7.2 und 4.5, Szenenstart (`tools/scene_smoke.gd`), Python-Tests (`python3 -m unittest discover -s tools/tests`).
2. `python3 tools/compare_versions.py git:origin/version/vX.Y.Z . --md reports/versionsvergleiche/versionsvergleich_vX.Y.Z_zu_vNEU.md` – jede Entfernung begründen (CHANGELOG und `reports/versionsvergleiche/README.md`) oder rückgängig machen.
3. Definitionsfingerabdruck neu eintragen, falls `data/config/*.json`, `data/materials`, `data/maps` o. ä. geändert: `tools/print_definitions_fingerprint.gd` ausführen und den Wert unter der neuen Version in **`SaveSchema.SHIPPED_DEFINITIONS`** (`scripts/persistence/save_schema.gd`) eintragen – die Einträge der Vorversionen bleiben stehen, damit deren Spielstände ladbar sind. Der Test „Ausgelieferte Definitionen dieser Version sind eingetragen“ schlägt fehl, solange der Eintrag fehlt. (Bis v0.6.1: Konstanten in `save_migrations.gd`.)
4. Doku: README, CHANGELOG (mit „Entfernt/Geändert“), `docs/architecture.md`, `docs/implementation_status.md`, `docs/test_results.md`, betroffene Fachdokumente, **dieses HANDOVER** (Stand-Tabelle, neue Regeln, offene Punkte).
4a. Leitlinie nachziehen: Verfahren und Materialien, die der Prompt bzw. die Alpha-Version tatsächlich spielbar macht, in `tools/leitlinie/vokabular.py` auf Spielstand `A` setzen (Texte in `STATUS_BESCHREIBUNG` anpassen), Abweichungen vom Alpha-Plan (`ALPHA_PLAN_*`) im Änderungsprotokoll der Roadmap festhalten, dann `python3 tools/build_leitlinie.py` und die Python-Tests (`docs/leitlinie.md`, Roadmap Abschnitt 10).
5. Version in `project.godot` erhöhen (ab Alpha: `alpha-1.N`); Commit mit Nachricht „Alpha 1.N – Titel“ (früher „vX.Y.Z – Prompt N“); lokal Tag `alpha-1.N`; Push nach `main` **und** als Versionszweig: `git push origin HEAD:main` und `git push origin HEAD:refs/heads/version/alpha-1.N`; Commit-Tabelle in Abschnitt 1a und Statustabelle in `docs/ROADMAP_ALPHA.md` Abschnitt 11 ergänzen.
6. ZIP für den Nutzer: `zip -qr ../Pflanzenwesen_alpha-1.N.zip . -x ".git/*" ".godot/*" "*/__pycache__/*" "*.tmp"` (früher `Pflanzenwesen_vX.Y.Z_promptNN.zip`), in frischem Ordner entpacken, importieren, Schnelltests – dann senden.
7. Schlussnachricht auf Deutsch: was spielbar ist, wie man es prüft, welche Tests bestanden, was nicht verifiziert ist.

## 6. Schutz vor Verlust
- **Git:** jeder Prompt = Commit + Versionszweig `version/vX.Y.Z` (lokal zusätzlich Tag). Ältere Stände auf GitHub: Zweig-Auswahl oben links → `version/v0.4.0`; lokal `git checkout v0.4.0` oder `git diff v0.4.0 v0.5.0 -- pfad`.
- **Versionsvergleich:** `tools/compare_versions.py ALT NEU` (Ordner, ZIP oder `git:TAG`) listet entfernte Dateien, Klassen, Funktionen, Testprüfungen und Konfigurationsschlüssel; Rückgabe 1, sobald etwas entfernt wurde.
- **Tests** sind das Funktionsregister: jede wichtige Funktion hat mindestens eine Prüfung.
- **ZIPs** beim Nutzer nie überschreiben (Versionsnummer im Namen).

## 7. Wichtige Werkzeuge und Befehle
```
godot --headless --path . --import                                 # nach neuen class_name-Skripten nötig
godot --headless --path . -s res://tests/run_tests.gd              # alles (ca. 10 min auf 2 Kernen, inkl. 10-min-Dauerlauf und Beobachtungsläufen)
godot --headless --path . -s res://tests/run_tests.gd -- --quick   # schneller (60-s-Dauerlauf)
godot --headless --path . -s res://tools/run_life_tests.gd -- 60   # nur Lebenssimulation
godot --headless --path . -s res://tools/run_mind_tests.gd         # nur Geist/Soziales/Migration
godot --headless --path . -s res://tools/run_ai_tests.gd           # nur KI/Gespräche (SIMULIERT)
godot --headless --path . -s res://tools/run_tech_tests.gd -- --quick [--only=_t07]   # nur Technik (Prompt 6)
godot --headless --path . -s res://tests/run_tests.gd -- --nur-werkstatt-szene          # nur Szenentest Werkstatt
godot --headless --path . -s res://tools/run_work_tests.gd -- [--quick] [--only=_t03]   # nur Werkzeug-/Materialkette (Prompt 6B)
godot --headless --path . -s res://tests/run_tests.gd -- --nur-werkzeugkette-szene      # nur Szenentest Testszene Werkzeugkette
godot --headless --path . -s res://tools/probe_work_chain.gd -- --goal=lagern|bauen|schmelzen [--case=material|weg|arm|schwer|unterbrechen|ungeeignet|ohne_ofen] [--auto] [--verbose] [--secs=N]   # eine Kette mit Protokoll
xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_work_chain.gd   # Bildschirmfotos Testszene Werkzeugkette
python3 tools/import_definitions.py --write                        # Excel-Datenbasis neu importieren (liest design/import_config/datenbasis_korrekturen.json)
python3 tools/import_inventions_real.py                            # Erfindungskatalog aus Erfindungen_Echt_nach_Kategorien.xlsx
python3 tools/build_leitlinie.py [--pruefen]                       # Leitlinien-Excel aus design/leitlinie/*.txt prüfen und erzeugen
godot --headless --path . -s res://tools/check_scripts.gd          # alle Skripte kompilieren (schnell, vor Testläufen)
godot --headless --path . -s res://tools/observe_workshop.gd -- 1800   # Werkstatt 30 min eigenständig beobachten (Messwerte)
godot --headless --path . -s res://tools/scene_smoke.gd            # alle 6 Szenen + Testwerkstatt starten
godot --headless --path . -s res://tools/smoke_life.gd -- 600      # 10 min Simulation, Messwerte
godot --headless --path . -s res://tools/make_save_fixture.gd -- user://saves/fixture.json 90 [--mit-material]   # echter Spielstand als Prüfling
godot --headless --path . -s res://tools/print_definitions_fingerprint.gd
xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_living.gd   # Bildschirmfotos
python3 tools/compare_versions.py git:v0.5.1 .                     # oder git:origin/version/v0.5.1
godot --headless --path . -s res://tools/run_module_tests.gd -- [--only=_t09]          # nur Alpha 1.1 (Module, Karten, Format 6, Migration 5→6), ca. 2 min
godot --headless --path . -s res://tools/run_world_tests.gd -- [--only=_t01] [--quick]  # nur Alpha 1.2 (Große Welt; tests/test_world_large.gd; _t20 = 10-Minuten-Lauf Standardkarte, --quick 60 s)
godot --headless --path . -s res://tools/probe_traps.gd -- [--maps=ID,…] [--seed=N] [--secs=40]   # Alpha 1.2: Einbahn-Fallen der Navigation je Kartenvorlage
godot --headless --path . -s res://tools/state_hash.gd -- 120 [spiel|werkstatt|kette]  # Zustandsprüfsummen: VOR und NACH einem Umbau vergleichen
godot --headless --path . -s res://tools/benchmark_world.gd -- [--map=ID] [--secs=120] # Vermessung → user://benchmark_report.txt
godot --headless --path . -s res://tools/measure_render_chunks.gd -- [--klein]       # Alpha 1.2: Darstellungs-Chunks messen → user://render_chunk_report.txt
godot --headless --path . -s res://tools/probe_maps.gd -- [--maps=weite_landschaft,waldtal] [--spiel] [--secs=10]   # Alpha 1.2: Kartenvorlagen vermessen, Vorschaubilder nach user://karten
godot --headless --path . -s res://tools/make_work_chain_fixture.gd -- user://saves/fx.json bauen 40   # Prüfling: Testszene Werkzeugkette mitten in einer Kette
godot --headless --path . --export-release "Windows Desktop" ../Pflanzenwesen_windows/Pflanzenwesen.exe   # Windows-Build (Exportvorlagen nötig, siehe Abschnitt 9)
python3 tools/ollama_attrappe.py --port 11999                      # HTTP-ATTRAPPE (kein Ollama), nur für Transporttests
godot --headless --path . -s res://tools/probe_landscape.gd -- [--size=96,24,96] [--cell=0.5] [--seed=N] [--png=PFAD]   # Generator landschaft_v1 ansehen (Biome, Wasser, Start)
xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_large_world.gd -- [--map=ID]   # Alpha 1.2: Bildschirmfotos Fernsicht und Übersichtskarte (Software-Rendering, einige Minuten)
godot --headless --path . -s res://tests/run_tests.gd -- --nur-grosse-welt-szene        # Alpha 1.2: nur Szenentest Spielszene auf „Weite Landschaft“ (≈ 15 s)
godot --headless --path . -s res://tools/measure_navigation.gd -- [--map=ID] [--pairs=6] [--ohne-optimum]   # Alpha 1.2: Wegsuche fein/hierarchisch quer über eine Karte → user://navigation_report.txt
godot --headless --path . -s res://tools/measure_block_size.gd -- [--size=144] [--secs=30] [--cells=0.5,0.25] [--map=ID]   # Alpha 1.2: Blockgrößenvergleich / Messvorlagen ohne Grafik → user://block_size_report.txt
godot --headless --path . -s res://tests/run_tests.gd -- --nur-messszene               # Alpha 1.2: nur Szenentest Messszene „Leistungsprobe“ (verkürzt, ≈ 30 s)
godot --headless --path . -s res://tools/run_climate_tests.gd -- [--only=_t06]         # nur Alpha 1.3 (Zeit, Himmel, Klima; tests/test_climate.gd), ca. 3 min
godot --headless --path . -s res://tools/make_save_fixture.gd -- user://saves/fx.json 60 --map=waldtal   # Prüfling auf einer anderen Kartenvorlage (Alpha 1.3)
nohup bash tools/volllauf_schnappschuss.sh ap4 godot godot45 > /tmp/voll_ap4.txt 2>&1 &   # vollständiger Lauf auf einem Schnappschuss, 4.7.2 dann 4.5 (Abschnitt 9)
bash tools/autolauf_einrichten.sh                                  # Dauerlauf: Godot 4.7.2 (godot) und 4.5 (godot45) laden und verlinken
bash tools/autolauf_sperre.sh pruefen|erwerben|erneuern|freigeben # Dauerlauf: Sperre (docs/AUTOLAUF.md Abschnitt 3)
```
Benutzerdaten von Godot (Linux): `~/.local/share/godot/app_userdata/Pflanzenwesen/` (Testbericht `test_report.txt`, `saves/`, Bilder). Windows: `%APPDATA%\Godot\app_userdata\Pflanzenwesen\`.

## 8. Architektur-Kurzüberblick (Details: `docs/architecture.md`)
- `scripts/world/life_simulation.gd` – Simulationspfad; `life_context.gd` – Dienste (`executor`, `social`, `interventions`, `comm`, `ai`, `nav`, `ledger` …).
- `scripts/agents/creature.gd` – Wesen (Körper, Geist, `ai`-Daten); `perception.gd`; `locomotion.gd`.
- `scripts/mind/` – Persönlichkeit, Gedächtnis, Überzeugungen (Beta), Beziehungen, Lernen, `goal_manager.gd` (`suggest`), `decision_system.gd`.
- `scripts/actions/` – `action_definition.gd` (Typen, Ladeverhalten), `action_executor.gd`, Implementierungen.
- `scripts/social/` – Bitten/Geben (Prompt 4), Gespräche, Hörensagen (Prompt 5).
- `scripts/ai/` – Ollama-Anbindung (Prompt 5); `scripts/god/` – Göttermenü.
- `scripts/technology/` – Gegenstände, Verbünde, Werkzeuggebrauch, Bewertung, Versuche, Verfahrenswissen (Prompt 6); `scripts/social/teaching_system.gd`; `scripts/lab/test_workshop.gd`; `scripts/generation/object_generator.gd`; Parameter `data/config/technology.json`, Materialabschnitt `working`.
- Prompt 6B: `scripts/technology/work_system.gd` + `work_chain.gd` (Arbeitsketten lagern/bauen/schmelzen; Optionen `work:start/continue/model` im `DecisionSystem`; ohne Verhalten treibt `WorkSystem.tick`), `scripts/settlement/` (Lager, Baustelle „Steinreihe“ – Namen wie in Prompt 9, dort erweitern statt ersetzen), `scripts/actions/work_motion.gd` (Phasen Anlauf→Ausgangspose→Arbeit/Kontakt→Rückkehr, `a.state.anim`), `scripts/animation/work_pose.gd` (Geometrie: Schulter, Handgelenk, Griffwinkel 45°, Kontaktposen-Suche) + `creature_animator.gd` (liest nur), `scripts/lab/work_chain_scene.gd` (Testszene). Details: `docs/work_chains.md`, `docs/animations.md`.
- `scripts/persistence/` – Format 5, Migrationen 1→2→3→4→5 (nur die letzte Stufe vergleicht mit den aktuellen Definitionen, `V5_SHIPPED_DEFINITIONS`).
- **Alpha 1.1 – Module:** `scripts/core/sim_module.gd` (Vertrag: `tick`, `actor_tick`, `save_section`, `load_section`, `migrate_section`, `after_load`, `metrics`, `audit`), `module_registry.gd` (Reihenfolge aus `depends_on`, Zeitmessung, Abschnitte), `rng_streams.gd`; 16 Module in `scripts/modules/`, angemeldet in `LifeSimulation._register_modules`. Die Module hüllen die Systeme oben nur ein. Tabelle Modul → System → Abschnitt: `docs/architecture.md` („Ergänzungen aus Alpha 1.1“).
- **Alpha 1.1 – Welt-Schicht:** `scripts/world/world_access.gd` (`ctx.terrain`, einziger Geländezugriff außerhalb `scripts/world`; ein Test durchsucht die Skripte), `map_template.gd` + `data/maps/*.json` (Kartenvorlagen; „lichtung“ = Welt von v0.6.x), `region_store.gd` (Region im Spielstand mit Chunk-Deltas).
- **Alpha 1.1 – Spielstand:** Format 6 = `meta` + `modules` (je Modul `"v"`) + `regions`; `SaveManager.document()` schreibt, `SaveManager.snapshot()`/`flat()` liefert die flache Sicht mit den alten Schlüsseln; Migrationen 1→…→6 (`docs/save_format.md`).
- Konfiguration: `data/config/*.json` (Spieldefinitionen, Fingerabdruck), `data/settings/*.json` (Anwendungseinstellungen; `simulation.json` gehört zum Fingerabdruck, `ai.json` nicht).

## 9. Bekannte Stolperfallen (GDScript/Godot)
- Kein `:=` bei Werten aus Dictionaries/Arrays (Variant) → explizit typisieren, sonst Parse-Fehler (Warnungen gelten als Fehler).
- `PackedByteArray`/`PackedStringArray` sind Werttypen: nach dem Ändern zurückschreiben.
- Namen wie `_set`, `set_path` kollidieren mit Engine-Methoden.
- Godot 4.5 liest manche 17-stellige Gleitkommazahlen um 1 ulp anders → Vergleiche mit relativer Toleranz 1e-12.
- RefCounted-Zyklen (LifeContext ↔ Systeme) → `LifeSimulation.dispose()` aufrufen.
- Nach neuen `class_name`-Dateien `--import` ausführen.
- `HTTPClient`: im Antwortzustand vor `poll()` lesen (schließende Server).
- Ein freigegebenes Objekt vergleicht als `null` (auch `!=` mit einem neuen Objekt) → in Tests `get_instance_id()` vor dem Freigeben merken.
- `String %` kennt kein `%e` → `str(x)` verwenden.
- `JSON.stringify`-Vergleich hängt von der Schlüsselreihenfolge ab → inhaltlich vergleichen (`TestTechnology.first_diff`).
- Testläufe auf 4.7.2 und 4.5 **nacheinander**, nie parallel: beide nutzen denselben `user://`-Ordner (Spielstände, Bericht).
- Neue Materialien/Konfigurationsdateien ändern den Definitionsfingerabdruck → `V*_SHIPPED_DEFINITIONS` neu setzen, und die vorige Migrationsstufe darf dann nicht mehr gegen die aktuellen Definitionen prüfen. Das gilt auch für einen Neuimport der Excel (`data/generated/excel/*.json`).
- Werkstatt-/Szenenangaben in `life.workshop` werden als Ganzzahlen gespeichert → Kennzeichen wie `work_scene` als `1`, nicht als Text/Wahrheitswert.
- Bewegungsziel: Ankunftsradius nie größer als der Restweg (`WorkSystem._move_near`), sonst endlose Anlaufschleife.
- Bildschirmfotos von Bewegungen: Simulation während der Aufnahme anhalten (`capture_work_chain.gd`), sonst liegt das Bild Bilder hinter dem Zustand.
- Arbeitsposen: Winkel und Standpunkt kommen aus derselben `WorkPose`-Geometrie wie die Handlung – wer Körperproportionen, Griffwinkel oder Werkzeuglänge ändert, prüft `TestWorkChain._t01/_t09` (Kontaktabstand) und den Szenentest Werkzeugkette.

- **Module (Alpha 1.1):** Wer die Reihenfolge der Module oder den Inhalt der Schleife je Wesen ändert, ändert das Verhalten. Vorher und nachher `tools/state_hash.gd` laufen lassen; ungewollte Abweichungen fallen dort sofort auf. Neue Module nur über `depends_on` einhängen und Zufall nur über `ctx.rng_streams.stream(id)` ziehen (nie `sim.rng`), dann bleiben die Prüfsummen der alten Systeme gleich.
- **Wassernetz (Alpha 1.2, AP11):** Die Wasseroberfläche wird in Kacheln gezeichnet, nur wo sich der Spiegel sichtbar geändert hat. Wer `water.amount[i]` von außen ändert und es **sehen** will, meldet die Spalte zusätzlich mit `world.water_changed_cols([i])` (oder `world.water_changed()` für alles); Geländeänderungen über `set_voxel` melden sich selbst.
- **Messszene (Alpha 1.2, AP11):** Modus `messung` in `LivingWorld` (Startbildschirm „Leistungsprobe“). Die Abfolge mehrerer Profile läuft über statische Felder von `BenchmarkScene` (`queue`, `results`), weil die Szene je Profil neu startet. Tests setzen `BenchmarkScene.scale` (verkürzte Phasen) und `on_finished` und setzen beides danach zurück.
- **Wasser (Alpha 1.2, AP7):** Wasser rechnet das Modul `world.water` im Simulationspfad, nur über **aktive Spalten**. Wer `water.amount[i]` von außen setzt (Tests, Göttermenü, später Abbau), ruft danach `water.activate(i)` bzw. `mark_all_active()` – sonst bleibt die Spalte ruhig. Ein neues Modul ändert die Modulliste in `tests/test_modules.gd` (exakte Liste, Anzahl in der Zeitmessung): dort ergänzen und im CHANGELOG begründen.
- **Erkundungswissen (Alpha 1.2, AP8):** Auf großen Karten (Navigation hierarchisch) plant ein Wesen nur über Bekanntes: `move_to` zu einem unbekannten Gebiet scheitert mit `unknown_area`, ein Weg durch mehr als 2 unbekannte Gebiete mit `unknown_route`. Tests, die auf großen Karten Wesen gezielt weit schicken, markieren das Ziel vorher (`ctx.exploration.mark(cid, gebiet, ExplorationModule.SEEN)`) oder setzen `exploration.restrict` auf „aus“. Lichtung: keine Grenze.
- **Abschnittsschlüssel in der flachen Sicht:** `SaveManager.flat`/`snapshot` legt die Schlüssel aller Modulabschnitte zusammen. Ein neuer Abschnitt mit einem schon benutzten Schlüssel (z. B. `creatures`) überschreibt den anderen in der flachen Sicht und ändert die Prüfsummen von `state_hash.gd`. Neue Module legen ihren Zustand unter einen eigenen Schlüssel (`mind.exploration` → `exploration`).
- **Simulationszonen (Alpha 1.2, AP9):** Ein neues **Akteur-Modul** (`per_actor`) läuft in Zone B/C nur im Zonentakt, solange sein `tick_hz` für B/C > 0 ist (Vorgabe von `SimModule`). Was Bilanzen führt (Energie, Stoff, Bewegung), muss `tick_hz = {"A": 0.0, "B": 0.0, "C": 0.0}` setzen wie `LifeModule`, sonst stimmt die Bilanz außerhalb der Kamera nicht. Zonen wirken nur mit Fokus (Kamera oder `ctx.zones.set_focus`); Tests ohne Fokus laufen wie bisher in Zone A.
- **Neues Modul mit Zustand:** `has_section = true` und – weil ältere Spielstände den Abschnitt nicht haben – `section_optional = true`. Ohne das wird jeder ältere Spielstand als unvollständig abgewiesen.
- **Untypisierte Schleifenvariablen** (`for m in _by(...)`, `for m in order`) liefern Variant: `var r := m.load_section(…)` ist dann ein Parse-Fehler. Vorher typisieren (`var m: SimModule = mm`).
- **Tests und flache Sicht:** `SaveManager.snapshot()` hat die alten Schlüssel; die **Datei** hat sie nicht mehr (`modules.<id>.…`, `regions.main.…`, `meta.definitions`). Tests, die die Datei von Hand verändern, müssen den neuen Aufbau benutzen.
- **Ladeverhalten ist nicht Migration:** Beim Laden werden laufende Handlungen ggf. abgebrochen und laufende Versuche als „unterbrochen“ beendet (seit v0.6.0). Vergleiche „Datei vor dem Laden ↔ Zustand danach“ müssen `last_result`, `next_decision_t`, `mind.tech.experiment_id` und laufende Versuche ausnehmen.
- **JSON-Schlüsselreihenfolge:** Die Datei wird mit sortierten Schlüsseln geschrieben; Listen von Abschnitten vor dem Vergleich sortieren.
- **Windows-Export in der Arbeitsumgebung:** Exportvorlagen von `github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz` (1,3 GB) laden und `windows_release_x86_64.exe`, `windows_debug_x86_64.exe` (+ `_console`) und `version.txt` nach `~/.local/share/godot/export_templates/4.7.2.stable/` legen. Das Paket lässt sich mit der Linux-Engine prüfen: `godot --headless --main-pack Pflanzenwesen.pck -s /pfad/pruefskript.gd`. Godot selbst: `…/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip` und `…/4.5-stable/…` (die Arbeitsumgebung ist in jedem Chat neu und leer).
- **Vollständiger Testlauf dauert jetzt etwa 16 Minuten je Godot-Version** (564 Prüfungen; 03.12.2026: 459,5 s auf 4.7.2 mit 2 Kernen; nach AP9 von 1.2: 742 Prüfungen, 601 s; nach AP12a mit dem 10-Minuten-Lauf auf der Standardkarte: 792 Prüfungen, 955 s); `--quick` etwa 9 Minuten. Befehle mit langem Zeitlimit oder im Hintergrund starten und währenddessen keine Skripte ändern.
- **Speicher-Chunks (Alpha 1.2, AP1):** `VoxelData.cells` ist kein Feld mehr, sondern ein Verträglichkeitszugang, der bei **jedem Lesen** eine dichte Kopie der ganzen Welt baut. Nie `data.cells[i]` in einer Schleife benutzen; stattdessen `get_cell`, `row`, `copy_box` oder einmal `to_dense()`. Schreiben über `cells = …` bzw. `from_dense()` ersetzt den ganzen Inhalt. `count_by_type()` behält die Schlüsselreihenfolge von 1.1 (erstes Vorkommen), weil `mass_by_material` darüber Gleitkommasummen bildet.
- **Neue Kartenvorlagen ändern den Definitionsfingerabdruck** (`data/maps/` gehört dazu). Solange `project.godot` noch die alte Version nennt, schlägt dann „Ausgelieferte Definitionen dieser Version sind eingetragen“ fehl. Tests mit Probevorlagen deshalb mit einer Vorlage im Speicher (`MapTemplate.new()` + `raw` + `_read()`, `LifeSimulation.new_game(seed, "", vorlage)`), siehe `TestWorldLarge._landscape_template`.
- **Entladene Chunks (Alpha 1.2, AP3a):** In gestreamten Welten (`landschaft_v1`) sind ferne Chunk-Spalten entladen. Lesen geht immer (Säulenprofil, für unveränderte Spalten zellgenau), aber `VoxelData.set_cell` in einem entladenen Chunk wird abgewiesen (Fehlermeldung, keine Änderung). Schreiben nur über `WorldAccess.set_material`/`VoxelWorld.set_voxel` (lädt vorher) oder nach `ChunkStreamer.ensure_loaded_cell`.
- **Hintergrundaufträge (Alpha 1.2, `WorkerThreadPool`):** Ein Auftrag darf weder `VoxelData` noch Palette, Knoten oder Ressourcen anfassen – nur einen Schnappschuss (`VoxelChunk.make_job`) und reine Felder. `ArrayMesh`, Kollisionsformen und alles im Szenenbaum entstehen bei der Übergabe im Hauptthread. Statische Zwischenspeicher wie `VoxelData._fill_cache` sind nicht threadsicher. Laufende Aufträge vor dem Freigeben der Welt abwarten (`VoxelWorld.wait_render_jobs`, geschieht beim Neuerzeugen und in `NOTIFICATION_PREDELETE`). Erzeugungsaufträge (AP3c) bekommen einen eigenen Plan mit eigenen `FastNoiseLite`-Objekten (`LandscapeGenerator.job_plan`) und laufen nur in der Spielszene (`ChunkStreamer.update_async`); der Simulationspfad lädt synchron.
- **Definitionsfingerabdruck während Alpha 1.2 (Plan E10):** `project.godot` steht auf `wip/alpha-1.2` schon auf `alpha-1.2`. Wer Definitionen ändert (neue oder geänderte Dateien in `data/maps`, `data/config`, `data/materials`, Neuimport der Excel), trägt den neuen Wert aus `tools/print_definitions_fingerprint.gd` unter `"alpha-1.2"` in `SaveSchema.SHIPPED_DEFINITIONS` ein – sonst schlägt „Ausgelieferte Definitionen dieser Version sind eingetragen“ fehl. Die Einträge älterer Versionen nie ändern.
- **Neues Spiel auf großen Karten dauert** (headless, 2 Kerne): Standardkarte 144 m ≈ 6 s seit AP5 (vorher ≈ 8 s), „Tal 256 m“ ≈ 21 s (Messung AP4). Tests mit neuem Spiel auf großen Karten sparsam einsetzen; kleine Landschaften (`TestWorldLarge._landscape_template`) reichen für die meisten Prüfungen.
- **Parse-Fehler in Testskripten:** Ein Fehler in `tests/*.gd` lässt `run_tests.gd`/`run_world_tests.gd` nach der Fehlermeldung **hängen** (kein Ende), und `tools/check_scripts.gd` prüft nur `scripts/`. Einzeltests mit `timeout` und im Hintergrund starten und die Ausgabe auf `SCRIPT ERROR` prüfen.
- **Spielstand gestreamter Welten (Alpha 1.2, AP5):** `LifeSimulation.base_cells` ist für gestreamte Welten **leer**, `base_hash` ist die Prüfsumme des Säulenprofils (nicht aller Zellen), `current_hash` die der abweichenden Speicher-Chunks (Region mit `"hash_mode": "profil+chunks"`). Wer `base_cells` oder `current_hash == data.hash_sha256()` benutzt, muss vorher `world.streamer == null` prüfen. Speichern lädt nichts (zurückgelegte Chunks werden kompakt gelesen). Spielstände über `SaveManager` lassen sich nur mit Vorlagen aus `data/maps` laden (Laden baut die Welt aus `map_id`); Tests mit Vorlagen im Speicher prüfen deshalb nur `RegionStore.save` bzw. bauen die Welt aus Generator + Änderungen selbst nach (`TestWorldLarge._t09`).
- **Navigation (Alpha 1.2, AP6):** Zwei Wege in `NavigationService.find_path`: „Lichtung“ (und Karten < 16.384 Spalten ohne Streaming) nimmt `_find_path_flat` – diesen Code nicht ändern, sonst ändern sich die Prüfsummen (E3). Große/gestreamte Karten nehmen `_find_path_h` (fein bis 24 Spalten, sonst `NavClusters`). Wer Boden oder Wasser ändert, ohne `on_terrain_changed`/`on_water_changed` aufzurufen, lässt den Zwischenspeicher der Cluster veralten; die Suche erkennt das bei der Verfeinerung und sucht einmal neu, aber Kosten können bis dahin falsch sein. Tests, die `nav.ground` oder Wasser direkt setzen, rufen danach `nav.invalidate_all()`. Der erste weite Weg über unbekannte Cluster kostet auf der Standardkarte einige 100 ms (Cluster werden gebaut), danach ≈ 20 ms.
- **Fernsicht (Alpha 1.2, AP10):** `FarTerrain` entsteht nur mit Szenenbaum automatisch (`VoxelWorld.generate` → `ensure_far`); im Simulationspfad und in Tests ist `world.far` null, bis `ensure_far()` gerufen wird. Wer Gelände ohne `_mark_dirty_around` ändert, lässt die Fernsicht veralten. `VoxelWorld.finish_render(points)` tut nichts, wenn nichts offen ist – nach einem Kamerawechsel erst `render_tick(points)` (Sichtbereich nachführen), dann `finish_render`.
- **Übersichtskarte im Szenenbaum:** Die Größe des Panels hängt vom Kartenformat und der Entwickleransicht ab; zentriert wird nach jedem Aufbau mit `set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)` (`LivingWorld._center_map`). Labels mit Zeilenumbruch in Containern brauchen eine Mindestbreite, sonst wächst das Panel falsch.
- **Einbahn-Fallen (Alpha 1.2, AP12a):** Wesen dürfen auf der Lichtung 2 Zellen hinab, aber nur 1 hinauf. Gelände mit senkrechten 1-m-Stufen (Bachbetten, Gruben ab 1.4) wird so zur Falle, aus der ein Wesen nie wieder herauskommt (Fehlschlag-Schleife „unreachable“). Große Karten planen deshalb Abstieg ≤ Aufstieg (`navigation.hierarchical.symmetric_drop`, E22), und `landschaft_v1` hat Bachböschungen (E21). Wer Gelände erzeugt oder verändert (Generatoren, Abbau in 1.4), prüft mit `tools/probe_traps.gd -- --maps=ID --secs=40` (Fallen = vom Start erreichbar, aber kein Weg zurück; nach dem Abfließen von Wasser messen).
- **Vollständiger Lauf auf einem Schnappschuss (seit Alpha 1.3):** `nohup bash tools/volllauf_schnappschuss.sh <name> godot [godot45] > /tmp/voll_<name>.txt 2>&1 &` kopiert den Arbeitsordner nach `../pw_run_<name>`, gibt dem Lauf einen eigenen `user://`-Ordner (`XDG_DATA_HOME`) und lässt die Versionen nacheinander laufen. Im Arbeitsordner darf währenddessen weitergearbeitet und einzeln getestet werden. **Nie** einen vollständigen Lauf im Arbeitsordner starten und dort Skripte ändern. In der Arbeitsumgebung fehlt `rsync` – ein Befehl wie `rsync … && cd kopie && …; godot …` läuft nach dem Fehler im **Arbeitsordner** weiter (so wurde am 19.12.2026 ein 4.5-Lauf ungültig). Zwei Läufe gleichzeitig belegen beide Kerne; Einzeltests werden dann langsam.
- **Rechenzeit schwankt je Sitzung:** Am 19.12.2026 brauchte der vollständige Lauf 1.642 s (4.7.2) statt 972 s bei der Lieferung von 1.2. Zeitlimits danach wählen.
- **`Vector3` ist einfach genau** (float32). Astronomische Größen (Sonnenhöhe, Mondhöhe, Licht) in `SkyModel` deshalb als `float` rechnen (`sin_elevation`, `sphere_sin_elevation`); Vektoren nur für die Darstellung. Prüfungen auf Vektorkomponenten mit Toleranz ≥ 1e-6.
- **Klimaprofil (Alpha 1.3):** `ctx.day_night` ist die einzige Stelle für Tageszeit, Datum, Licht, Mond und Sterne. Die Karte „Lichtung“ hat das Profil `gleichmaessig` (bitgleich wie bis 1.2), Landschaftskarten `jahreslauf`. Wer etwas baut, das vom Himmel oder Klima abhängt, fragt `ctx.day_night.seasons` bzw. das Modul ab und lässt das Profil `gleichmaessig` unverändert – sonst ändern sich die Prüfsummen (Plan 1.3, E1). Tests brauchen die Jahreszeit nicht abzuwarten: Vorlage im Speicher mit `calendar.start_day_of_year` (`TestClimate._season_template`).
- **Git in der Arbeitsumgebung:** Zweige löschen und Force-Push werden vom Proxy abgewiesen (HTTP 403). Darum ist die Sperre des Dauerlaufs ein dauerhafter Zweig mit Zustands-Commits (`tools/autolauf_sperre.sh`). Ein Befehl im Vordergrund darf höchstens 10 Minuten laufen: Testläufe im Hintergrund starten und abwarten.

## 10. Offene Punkte (Stand Alpha 1.2, 2026-12-04)
- **Dauerlauf angehalten (D10).** Alpha 1.2 ist die Zielversion des Dauerlaufs; danach „müssen andere Dinge gemacht werden“ (Nutzer). Es gibt **keinen Plan 1.3**. Die nächste Version oder Aufgabe legt der Nutzer fest. Laut Roadmap wäre es **Alpha 1.3 – Zeit, Himmel und Klima**; vorher `docs/plan_alpha_1_3.md` anlegen (Aufgabenliste mit Nachweis, offene Punkte aus `docs/plan_alpha_1_2.md` Abschnitt 6 übernehmen). Den Dauerlauf fortsetzen nur auf Anweisung: neue Zielversion in `docs/AUTOLAUF.md` Abschnitt 1 eintragen, `AUTOLAUF_STOPP` auf `main` löschen, geplante Aufgabe wieder einschalten.
- **Offene Punkte aus Alpha 1.2** (vollständig im Plan Abschnitt 6, O1–O14):
  - **Nicht verifiziert – Test beim Nutzer:** Bildzeiten auf GTX 1660 Ti / RTX 3080 mit der Messszene (danach E19 „0,25 m experimentell“ überprüfen); Windows-Build `Pflanzenwesen_alpha-1.2_windows.zip` unter Windows (Rückmeldung zu 1.1 steht ebenfalls aus); Neues-Spiel-Dialog, Übersichtskarte, Kamera/Fernsicht von Hand; Takt ≤ 8 ms auf dem Nutzer-PC (Arbeitsumgebung Ø 8,6–9,5 ms).
  - **Technisch:** Wasser ist der teuerste Posten großer Karten (Ruheschwelle oder Zone C seltener; Quellen/Regen mit 1.3); Spitzen bis ≈ 2,3 s beim Bau der Navigationscluster; neues Spiel großer Karten im Hauptthread (≈ 6 s); Wasser im Spielstand über alle Spalten; Ordner je Region, Erweiterung bestehender Welten und 512-m-Karten mit Regionen (1.17); eigene Bodentypen Schlamm/Pilzboden; Abbau, Bau, Geologie (1.4).
- **Aus Alpha 1.1, in 1.2 erledigt:** Wasser als Modul (E15), Spielstand als Ordner → begründet eine Datei mit geänderten Chunks (E12), Messszene für Bildzeiten (Messung beim Nutzer).
- **Entscheidungen des Nutzers:** D1–D6 vom 25.11.2026, **D7** vom 28.11.2026 (neuer Chat etwa alle 3 Versionen), **D8** vom 03.12.2026 (Dauerlauf, automatische Lieferung bei grünen Tests), **D9** vom 03.12.2026 (Alpha 1.2 sofort, „das Spiel noch cooler machen“), **D10** vom 03.12.2026 (nach Alpha 1.2 anhalten, danach andere Aufgaben) – Wortlaut in der Roadmap Abschnitt 1.

### Weiter offen aus v0.6.1 (unverändert)
- **Entscheidungen des Nutzers vom 25.11.2026 (D1–D6), Kurzfassung:** Ökosystem und Entwicklung aus den Prompts umsetzen, lebendige Welt, Claude ordnet organisch, Excel nur zum Sortieren, eigene Erfindungen der Wesen erwünscht (D1); Jahreszeiten/Mond/Sterne ja (D2); Spiel modularisieren für größere Karten und Weltkarten (D3); Leitlinie im Spiel als Ideenquelle ohne Freischaltung (D4); Versionen Alpha 1.1 … (D5); ausführliche Plandatei auf GitHub (D6) – Wortlaut und Auslegung in `docs/ROADMAP_ALPHA.md` Abschnitt 1.
- **Leitlinie Steinzeit → Zukunft (Wunsch des Nutzers):** Die Wesen sollen sich selbst entwickeln (Steinhammer → Schmelzen → Legieren → Abbauwerkzeuge). **Leitlinien-Excel gebaut (25.11.2026):** `design/Leitlinie_Steinzeit_bis_Zukunft.xlsx`, 24 Zeitalter, 2.680 Erfindungen (je 54–192) mit physikalischer Kette, Vorläufern, Spielstand und Lücke; Quellen `design/leitlinie/*.txt`, Werkzeug `tools/build_leitlinie.py`, Doku `docs/leitlinie.md`. Ergebnis: heute 95 möglich, bis Prompt 12 473 (17,6 %), Lücke 2.207. Die Zwischenschritte sind seit 25.11.2026 **in den Alpha-Plan eingeordnet** (Roadmap Abschnitt 5 und 10; Excel-Blätter „Alpha-Plan“ und „Alpha-Zeitalter“, Spalte „geplant möglich ab“): nach Alpha 1.16 wären 989 (36,9 %), nach 1.21 1.248 (46,6 %) physikalisch möglich – Möglichkeiten, keine Ziele. Die Excel ist nur Designdokument, nichts davon ist im Spiel aktiv; ab Alpha 1.8 dient sie im Spiel als Erfindungs-Chronik und Ideenkatalog ohne Freischaltung (D4).
- Erfindungs-Excel `design/Erfindungen_Echt_nach_Kategorien.xlsx` ist seit v0.6.1 als **Katalog** importiert (`data/generated/ideas/inventions_real_catalog.json`, 2.785 Einträge, Stufe nur Metadatum, Effekte nie angewendet). Aktiv sind nur die 8 Verfahren in `data/config/inventions_activated.json`. Die alte Datei `Erfindungen_nach_Kategorien_und_Stufen.xlsx` und ihr Katalog bleiben erhalten.
- Prompt 6B, Grenzen: Wesen schmelzen nur im **Testofen** der Testszene (eigener Ofen braucht Feuer/Ton); eigenständig beobachtet wurde bisher nur „bauen“ (nach einer gezielt ausgelösten Kette, siehe `docs/test_results.md`); eine Kette je Wesen; Lager/Baustelle nur durch Wesen oder Testaufbau; kein gemeinsames Bauen; Animationen headless und als Standbilder geprüft, **nicht** als bewegte Bilder auf einer Grafikkarte.
- **Echte Ollama-Tests** (Plan, Gespräch, 50 Wesen, Ausfall, Wiederkehr, **Versuchsvorschläge**, **Arbeitsvorschläge `work`**) beim Nutzer ausstehend → danach Rate/Zeitlimit/Modellempfehlung anpassen und hier eintragen.
- Prompt 6, Grenzen: nur Schlagwerkzeuge, nur Umwickeln, Gießen nur Tiegel → offene Form, keine Schmelzströmung, eine Temperatur je Teil, Zusammentragen nur vor dem Verbinden, Fasern nur Werkstatt/Göttermenü. Versuchsgewicht 0,6 ist kalibriert an 2 Werkstattwesen; im 50-Wesen-Spiel mit Göttermaterial beobachten.
- Strategische Täuschung bewusst nicht implementiert.
- Manuelle Prüfschritte für den Nutzer: `docs/implementation_status.md`.
