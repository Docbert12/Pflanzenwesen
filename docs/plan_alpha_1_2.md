# Plan Alpha 1.2 – Große Welt I: Chunk-Streaming, große Karte, Biome

**Auftrag:** `docs/ROADMAP_ALPHA.md` Abschnitt 6 „Alpha 1.2“ (Muss 1–12, Abnahme), Abschnitt 8.4–8.9 (Zielarchitektur); Zusatz Weltarchitektur (`design/prompts/prompt_zusatz_weltarchitektur_abbau_bauen.txt`) §3–5, §12 (vorbereitend), §13, §15–17; Excel-Biome (Wald, Wiese, Berg, Seeufer, Pilzwald); D3; Wunsch D9 („mach das Spiel noch cooler“).
**Ziel:** Eine deutlich größere, gestreamte Welt mit sichtbar verschiedenen Landschaften. 50 Wesen laufen darauf flüssig, und nichts verschwindet außerhalb der Kamera. Die Karte „Lichtung“ (Generator `lichtung_v0`) bleibt verhaltensgleich zu Alpha 1.1.
**Beginn:** 03.12.2026. **Umsetzung:** im Dauerlauf (`docs/AUTOLAUF.md`, D8), ein Arbeitspaket je Lauf; Arbeitszweig `wip/alpha-1.2`; Lieferung automatisch nach `main` und `version/alpha-1.2`, sobald die Lieferbedingungen erfüllt sind. **Danach hält der Dauerlauf an (D10).**

**Nicht in 1.2** (Roadmap): Abbau und Bau (1.4), Jahreszeiten und Wetter (1.3), neue Lebewesen. Die Abbau-Teile der Weltarchitektur (§6–11, §14, Szenarien Grube/Tunnel/Wall) gehören zu 1.4.

## 1. Bestandsprüfung
Ausgangsstand ist **Alpha 1.1** (Commit `33c0765`, unverändert auf `main`).

| Punkt | Befund | Quelle |
|---|---|---|
| Ausgangstests 4.7.2 | **564/564** (459,5 s), 03.12.2026, Arbeitsumgebung mit 2 Kernen | Lauf vor jeder Änderung |
| Ausgangstests 4.5 | **564/564** (454,0 s), 03.12.2026 | Lauf vor jeder Änderung |
| Szenenstarts, Python | 8/8 Szenen (`tools/scene_smoke.gd`), 39/39 Python-Tests, 03.12.2026 | dto. |
| Karte „Lichtung“ | 64 × 32 × 64 Zellen à 0,50 m = 32 × 16 × 32 m (1.024 m²), dichtes Zellfeld 1 Byte je Zelle, 16 Chunks à 16 × 32 × 16 | `docs/world_expansion.md` Abschnitt 2 (Vermessung 1.1) |
| Netz + Kollision | 9,6 ms je Chunk (8.192 Zellen); alle 16 Chunks 154 ms | `world_expansion.md` Abschnitt 3 |
| Wasser | Spaltenmodell über **alle** 4.096 Spalten, 2,48 ms je Schritt, läuft in `VoxelWorld._physics_process` (nur Spielszene, nicht in Tests) | dto. |
| Navigation | Spaltenraster, A* mit Knotenlimit 2.500, höchstens 4 Suchen je Takt; quer über die Karte Ø 8,5 ms | dto. |
| Simulation | 50 Wesen Ø 2,95 ms je Takt; 89 % der Modulzeit in Handlungen, Wahrnehmung, Stoffwechsel (skaliert mit Wesen, nicht mit Fläche) | dto. |
| Vorbereitet in 1.1 | Kartenvorlagen `data/maps/*.json` (Felder für Biome, Startgebiet, Generatorversion), `WorldAccess` als einziger Geländezugriff, Chunk-Deltas im Spielstand (`RegionStore`), Module mit Zonen-Parameter `tick(dt, zone)` (heute alles Zone A), Zufallsströme je Modul | `world_expansion.md` Abschnitt 5 |
| Hochrechnung 20-fache Fläche ohne Umbau | 7,9 Mio. Zellen; Netze aller Chunks ≈ 9 s; Wasserschritt ≈ 50 ms; Knotenlimit reicht nicht | `world_expansion.md` Abschnitt 4 |
| Prüflinge Format 6 | fehlten (nur Format 1–5) → in AP0 erzeugt: `tests/fixtures/save_v6_alpha11.json` (90 s, 50 Wesen, Göttermenü-Material), `…_werkstatt.json` (Verbund, laufender Heizversuch), `…_werkzeugkette.json` (Kette „bauen“ nach 40 s mitten im Ablauf) | AP0 |
| Vermessung AP0 | `tools/benchmark_world.gd` (120 s, „Lichtung“): neues Spiel 604 ms; Netz + Kollision aller 16 Chunks 116 ms (Ø 7,3 ms je Chunk); Navigation aufbauen 4,7 ms; Wegsuche quer Ø 6,79 ms (längste 30 ms, Ø 318 Knoten); Wasser Ø 2,06 ms je Schritt; Takt 50 Wesen Ø 2,30 ms (99 % unter 4,41 ms); 111 MB; Spielstand 1.132 kB, Speichern 112 ms. Rund 20–30 % schneller als die Messung von 1.1, gleiche Größenordnung (andere Maschine). | AP0 |

**Am Code geprüft (AP0, 03.12.2026):**

| Teil | Datei / Klasse | Befund für 1.2 |
|---|---|---|
| Zellspeicher | `scripts/world/voxel_data.gd` `VoxelData` | dichtes `PackedByteArray` (`cells`), Index `x + size.x·(y + size.y·z)`; Zugriff über `get_cell`/`set_cell`, dazu `column_top`, `hash_sha256`, `count_by_type`, `mass_by_material`. **Direkt auf `cells` greifen zu:** `VoxelChunk.rebuild` (kopiert den Chunk), `RegionStore` (Deltas gegen `LifeSimulation.base_cells`), `LifeSimulation` (Kopie des Grundgeländes), Tests in `tests/test_world.gd` (Flächenzählung, Modellvergleich). Diese Stellen muss AP1 umstellen (Tests nur mit Begründung, Aussage unverändert). |
| Zellzugriffe | `get_cell`/`set_cell` | Aufrufer: `voxel_world.gd` (5), `support_system.gd` (3), `world_generator.gd` (2), `world_preview.gd`, `world_access.gd`, `voxel_chunk.gd`. Außerhalb von `scripts/world` nur über `WorldAccess` (Test aus 1.1). |
| Chunks, Netze | `voxel_world.gd` `VoxelWorld`, `voxel_chunk.gd` `VoxelChunk`, `scripts/rendering/voxel_mesher.gd` `VoxelMesher`, `chunk_collision.gd` `ChunkCollision` | Chunkmaß aus `data/config/world.json` (`chunk_dims`, heute 16 × 32 × 16); **alle** Chunks werden beim Erzeugen angelegt; Neubau über `_mark_dirty_around` (Nachbarn an Chunkgrenzen) und `flush_rebuilds(max_count)` im Hauptthread. |
| Generator | `world_generator.gd` `WorldGenerator.generate` | erzeugt die **ganze Karte auf einmal**: Höhenfeld aus `FastNoiseLite` (Simplex, Frequenz 0,045, 3 Oktaven), Startfläche, ein kreisrunder See, Schichten Grundgestein/Stein/Erde/Gras; Pflanzenstandorte über **einen** Zufallsstrom (`seed + 1`) über die ganze Karte. Nicht chunkweise deterministisch → `landschaft_v1` (AP2) braucht Zufall je Chunk; `lichtung_v0` bleibt unverändert. |
| Wasser | `water_system.gd` `WaterSystem` | Mengenmodell je Spalte (eine Wasserschicht), 4er-Nachbarn, paarweise gebucht; Arrays über **alle** Spalten (`amount`, `ground`). |
| Navigation | `navigation_service.gd` `NavigationService` | Spaltenraster über die ganze Karte (`ground`, `blocked`), A* mit 8er-Nachbarschaft, `max_expansions` 2.500, 4 Suchen je Takt, spaltenweise Aktualisierung (`version`). |
| Region, Vorlagen | `region_store.gd` `RegionStore`, `map_template.gd` `MapTemplate`, `world_access.gd` `WorldAccess` | Region speichert Vorlage, Größe, Generatorversion und Chunk-Deltas; Vorlage „lichtung“ überschreibt keine Generatorwerte (`generator_params` leer). |


## 2. Entscheidungen (mit Grund)
| Nr | Entscheidung | Grund |
|---|---|---|
| E1 | **Neuer Generator als eigene ID** (`landschaft_v1`) neben `lichtung_v0`. Alte Welten behalten Generator, Größe und Zellgröße. | Weltarchitektur §15; HANDOVER Abschnitt 10. Die Karte „Lichtung“ bleibt so bitgleich überprüfbar. |
| E2 | **Umsetzung im Dauerlauf** in Arbeitspaketen (Abschnitt 4). Jedes AP endet mit vollständigem Testlauf auf 4.7.2 und Push auf `wip/alpha-1.2`. | D8 vom 03.12.2026 |
| E3 | **„Lichtung“ ist der Gleichheitsnachweis:** `tools/state_hash.gd` (spiel, werkstatt, kette; 120 s) muss nach jedem AP dieselben Prüfsummen liefern wie in AP0 gemessen. Weicht etwas bewusst ab (z. B. Wasser im Simulationspfad, AP7), wird die Abweichung begründet, neu vermessen und im Änderungsprotokoll der Roadmap vermerkt. | Roadmap-Risiko „Umbau bricht Verhalten“, Vorgehen wie in 1.1 |
| E4 | **D9 („noch cooler“) innerhalb von 1.2:** Die Kartenvorlagen müssen sichtbar verschieden sein (Höhenzüge, Täler, Seen, Bäche, Waldränder, Lichtungen, Pilzwald im Schatten), die Übersichtskarte zeigt sie farbig, und der Neues-Spiel-Dialog zeigt Größe und eine kleine Vorschau. Keine Inhalte aus späteren Versionen. | Wunsch des Nutzers vom 03.12.2026; Zuschnitt der Roadmap bleibt verbindlich |

| E5 | **Speicher-Chunks 16 × 16 × 16** in `VoxelData` (homogen oder dicht im Pool; kompakte Form homogen/Lauflängen). Darstellungs-Chunks bleiben vorerst 16 × 32 × 16. | Messung AP1 (`world_expansion.md` Abschnitt 8): große Welt 47 % des dichten Speichers, Zugriff wie 32³, Index klein; 8³ hat großen Index und langsames Aufteilen, 32³ spart kaum Speicher. Lauflängen sind kompakter als Palette + Bits für dieses Gelände (Schichten). |

| E6 | **Auslegung der Excel-Biome in `landschaft_v1`:** Höhe_min/max (Einheit in der Excel offen) gilt als Höhe über dem Seespiegel in Einheiten zu 0,3 m (Berg ab 9 m); Wahl je Spalte nach Feuchte, Höhe und Anteil in der Vorlage; Boden_Material Schlamm und Pilz_Boden bleiben Erde (keine neuen Palettentypen in AP2); Pflanzendichte 0,02 je m² × Faktor je Biom; alle Längen in Metern. Alle Werte stehen in `LandscapeGenerator.DEFAULTS` und lassen sich je Vorlage in `generator_params.landscape` überschreiben. | Excel nennt keine Einheit; mit 0,3 m passen Berg (30–80) und Wald/Wiese (5–25, 0–10) in Karten von 24–48 m Höhe. Eigene Bodentypen ändern Palette und Definitionen – das gehört zur sichtbaren Gestaltung (AP4/AP10) und wird dort entschieden. |

| E7 | **Streaming-Einheit ist die Chunk-Spalte** (alle Speicher-Chunks einer x/z-Position: 16 × 16 Zellen, ganze Höhe). Entladen = **Säulenprofil** je Spalte (Höhe, Oberflächentyp, Bodentiefe; Schichtaufbau wie `landschaft_v1`), für unveränderte Spalten **zellgenau**. Geänderte Chunks werden beim Entladen kompakt zurückgelegt und beim Laden über die Generatorausgabe gelegt. Gestreamt werden nur Welten eines Chunk-Generators (`landschaft_v1`); „Lichtung“ (`lichtung_v0`) bleibt ganz geladen. Im Simulationspfad lädt `LifeSimulation` jede Sekunde die Spalten um die Wesen (Radius 12 m), entladen wird nur in der Spielszene mit Kamera (Laderadius 48 m, Entladeradius 64 m, Vorladen 24 m in Blickrichtung, Budget 4 Spalten je Bild). Vor dem Speichern werden zurückgelegte Änderungen geladen. | Das Gelände wird ohnehin spaltenweise erzeugt (AP2); ein zellgenaues Profil heißt: Lesen braucht kein Laden, Wesen und Wasser sehen dieselbe Welt wie vollständig geladen (A8, „Lichtung“ und Prüfsummen unverändert), und nur Schreiben verlangt geladene Chunks. Entladen ohne Kamera brächte im Test nichts und erschwerte die Nachprüfbarkeit. |

| E8 | **Darstellungs-Chunks bleiben 16 × 32 × 16 Zellen**, getrennt von den Speicher-Chunks (16³). Gestreamte Welten legen sie nur im Sichtbereich an (48 m, Freigabe jenseits 64 m); Netze entstehen im `WorkerThreadPool` aus einem Schnappschuss mit Randzellen, Netz und Kollision werden im Hauptthread übergeben (2 je Bild, höchstens 4 Aufträge gleichzeitig), nah und vor der Kamera zuerst. Sicher leere Chunks (Luft über dem Gelände) werden ohne Schnappschuss übersprungen. „Lichtung“ baut wie bisher alle Chunks im Hauptthread. Die **Generierung der Spalten** bleibt vorerst im Hauptthread (eigenes AP3c). | Messung AP3b (`tools/measure_render_chunks.gd`, `world_expansion.md` Abschnitt 11): 16 × 32 × 16 hat die kleinste Übergabezeit je Chunk neben 16³ (Ø 0,2 ms, max 1,3 ms) bei halb so vielen Knoten; 32er-Chunks brauchen bis 4,4 ms im Hauptthread und bis 34 ms je Auftrag (spätes Erscheinen). Der Generator schreibt direkt in `VoxelData` und nutzt geteilte `FastNoiseLite`-Objekte; für den Hintergrund braucht er einen eigenen Puffer je Auftrag – das ist ein eigener Schritt. |

| E9 | **Erzeugung der Spalten im Hintergrund nur in der Spielszene** (`ChunkStreamer.update_async`, aufgerufen von `VoxelWorld._process`): Aufträge im `WorkerThreadPool` mit eigenem Plan (`LandscapeGenerator.job_plan`: eigene `FastNoiseLite`-Objekte mit gleichen Einstellungen, tiefe Kopien) erzeugen die Speicher-Chunks einer Spalte als reine Felder (`column_cells`), der Hauptthread hängt sie nur an (`VoxelData.install_column`, höchstens 4 je Bild, nah und vor der Kamera zuerst, höchstens 4 Aufträge gleichzeitig). Der **Simulationspfad** (`LifeSimulation`, Tests, Prüfsummen) und das Laden vor einer Änderung bleiben **synchron**; ein überholtes Hintergrundergebnis wird verworfen. Dichte Chunks werden an den Pool angehängt; sind mehr als die Hälfte freie Abschnitte, wird der Pool neu gepackt. | Ein synchroner Simulationspfad bleibt bitgleich und reproduzierbar (E3, A8); nur die Spielszene braucht einen freien Hauptthread. Eigene Rauschquellen je Auftrag vermeiden jede Frage nach Threadsicherheit von `FastNoiseLite`. Messung AP3c: Übergabe Ø 0,02 ms statt Ø 4,7 ms Laden im Hauptthread; der Auftrag selbst ist mit Ø 2,7 ms schneller als das Laden über `set_cell`. |

Weitere Entscheidungen tragen die Läufe hier ein (E10, E11 …), jeweils mit Grund.

## 3. Aufgabenliste mit Nachweis
Status: offen / teilweise / erledigt / blockiert (Fn) / nicht verifiziert – Test beim Nutzer. „Erledigt“ nur mit Nachweis.

### 3.1 Muss-Punkte (Roadmap Alpha 1.2)
| Nr | Aufgabe | AP | Status | Nachweis | Bemerkung |
|---|---|---|---|---|---|
| M1a | Chunkgröße messen (Vorschlag 32 × 32 × 32 Zellen) und festlegen | AP1, AP3b | **erledigt** (AP3b) | Speicher-Chunks 8³/16³/32³ gemessen, **16³ festgelegt** (E5, `world_expansion.md` Abschnitt 8, `tools/measure_chunk_store.gd`); Darstellungs-Chunks 16³, 16 × 32 × 16, 32 × 16 × 32, 32³ gemessen, **16 × 32 × 16 festgelegt** (E8, `world_expansion.md` Abschnitt 11, `tools/measure_render_chunks.gd`) | |
| M1b | Kompakte Chunk-Speicherung: homogen, Palette + Bits oder Lauflängen | AP1 | erledigt | `VoxelData`: homogene Chunks ohne Zellfeld, dichte im Pool, kompakte Form homogen/Lauflängen; `TestWorldLarge._t02_chunk_store` (16 Prüfungen, 8³ und 16³ gegen dichtes Referenzfeld), `_t03_chunk_store_lichtung` (3); große Welt 288×96×288: 47 % des dichten Speichers, kompakt 374 kB statt 7.776 kB | Palette + Bits nicht nötig (Lauflängen kompakter, Messung) |
| M1c | Laden und Entladen nach Interessenpunkten (Kamera, aktive Akteure), Vorladen in Blickrichtung | AP3a | **erledigt** (AP3a) | `ChunkStreamer` (Laderadius, Entladeradius mit Hysterese, Vorladen in Blickrichtung, Budget, Priorität nah/vor der Kamera); `VoxelWorld._process` (Kamera + Wesen), `LifeSimulation.step` → `stream_sim_tick` (Wesen); `TestWorldLarge._t07` (Budget, Priorität, Radius, Vorladen, Hysterese), `_t09` (Spiel 96 m: Start geladen, Fernes entladen, 50 Wesen) | Darstellung (Netze) folgt in AP3b |
| M1d | Ungeladene Bereiche sind **keine Luft**: Höhenfeld ersetzt sie (`surface_height` auch ungeladen) | AP3a | **erledigt** (AP3a) | `VoxelData` Säulenprofil (E7); `_t07`: ganz entladene Karte hat dieselbe Prüfsumme wie die vollständig erzeugte, `column_top` = Generatorhöhe in jeder Spalte; `_t08`: geänderte, entladene Spalte zeigt die geänderte Höhe; `_t09`: `WorldAccess.surface_height` ungeladen = Generatorhöhe | |
| M2 | Generator-Pipeline je Chunk, deterministisch aus Startwert, Generatorversion, Region, Chunk: Höhe → Biome → Gewässer (Seen, Bäche) → Startvegetation → Startgebiet; Generatorversion gespeichert, alte Regionen nie unbemerkt neu | AP2 | **erledigt** (AP2) | `LandscapeGenerator` (`landschaft_v1`); `TestWorldLarge._t04`–`_t06` (Determinismus, Reihenfolge, Relief/Seen/Bäche, Startvegetation, Spiel mit 50 Wesen, Generator im Spielstand, Abweisung fremder Generatorversion); `world_expansion.md` Abschnitt 9 | Startgebiet wird vor der Chunk-Erzeugung einmal bestimmt (Plan), danach in jeder Spalte gleich berücksichtigt |
| M3 | Standardkarte mit etwa 20-facher Fläche: Seiten × √20 auf Chunkgrenzen gerundet (Vorschlag 144 × 144 m = 20,25-fach), Höhe etwa 48 m, Startpopulation 50 | AP4 | offen | | tatsächliche Fläche dokumentieren (WA §3) |
| M4 | Größere Vorlagen zum Messen („Tal 256 m“, „experimentell 512 m“), tragfähige Obergrenze für 1.17 | AP4, AP11 | offen | | |
| M5 | Blockgrößenvergleich 0,50 m gegen 0,25 m bei gleicher physischer Kartengröße: Bildzeit, Simulationszeit, Speicher, Mesh- und Kollisionsdauer; Entscheidung dokumentiert; feineres Profil sonst experimentell | AP11 | offen | | Bildzeit nur beim Nutzer |
| M6a | Generierung und Netze im `WorkerThreadPool` | AP3b, AP3c | **erledigt** (AP3c) | **Netze (AP3b):** `VoxelChunk.make_job`/`run_job` (Schnappschuss mit Randzellen, reine Felder), `VoxelWorld.render_tick`; `TestWorldLarge._t10`: Auftrag = Netzbau im Hauptthread (Lichtung, Landschaft, auch über ungeladenen Spalten), Aufträge liefen im Pool und wurden alle übergeben. **Generierung (AP3c):** `LandscapeGenerator.column_cells` + `job_plan`, `ChunkStreamer.update_async`; `_t11`: eigener Plan je Auftrag, Hintergrund-Erzeugung jeder Spalte in zufälliger Reihenfolge = Hauptthread (Prüfsumme, homogene/dichte Chunks gleich), Rückfall ohne Threads gleich, Spielwelt lädt die ferne Ecke im Hintergrund, 50 Wesen leben | E9: Simulationspfad bleibt synchron |
| M6b | Übergabe an Szenenbaum und Physik nur im Hauptthread mit Budget je Bild, priorisiert (sichtbar und nah zuerst) | AP3b | **erledigt** (AP3b) | `VoxelWorld.render_tick` (Budget `max_commits_per_frame` 2, `max_jobs_in_flight` 4, Priorität Abstand, vor der Kamera halbiert), `update_render_set` (Sichtbereich 48 m, Freigabe jenseits 64 m); `_t10`: Budget eingehalten, nah zuerst, ferne Chunks freigegeben, Freigabe während laufendem Auftrag verwirft das Ergebnis | Übergabe der **geladenen Spalten** aus Hintergrundaufträgen: **AP3c erledigt** (`VoxelData.install_column`, Budget `max_loads_per_update` 4, höchstens `max_gen_jobs_in_flight` 4 Aufträge, Priorität wie Laden; `_t11`: Budget eingehalten, Ergebnis = synchrones Laden, zurückgelegte Änderungen darüber, überholtes Ergebnis verworfen) |
| M6c | Fern-Darstellung (vereinfachte Netze oder Höhenfeld) bis zur Sichtweite; Kollision nur in geladenen Chunks | AP10 | offen | | |
| M7 | Navigation hierarchisch: Chunk-Portale + lokales A*, nur betroffene Chunks neu, Körpergrößenklassen (klein, mittel, groß) vorbereitet, Wegkosten (Steigung, Wasser) | AP6 | offen | | |
| M8a | Erkundungswissen: Wesen kennen nur gesehene oder mitgeteilte Orte und Gebiete; Gedächtnis um Orte und Gebiete erweitert; Wesen planen nur über Bekanntes | AP8 | offen | | |
| M8b | Startgruppe beginnt in einem geeigneten zusammenhängenden Gebiet (WA §13) | AP2, AP8 | teilweise | AP2: Startgebiet im Generator (Biom der Vorlage, eben, über Wasser, See ≤ 15 m, nicht am Rand; `_t04`); Wesen entstehen dort (`_t06`) | AP8: Zusammenhang/Erreichbarkeit mit der hierarchischen Navigation prüfen |
| M9 | Simulationszonen A/B/C als Grundgerüst (Roadmap 8.6); außerhalb der Kamera gleiche Bilanz; Übergänge deterministisch | AP9 | offen | | |
| M10a | Kartenvorlagen zur Wahl (Waldtal, Seenland, Hügelland) im Neues-Spiel-Dialog | AP4 | offen | | E4 |
| M10b | Übersichtskarte für den Spieler (Spielerwissen, kein Wissen der Wesen) | AP10 | offen | | E4 |
| M11 | Spielstand: nur geänderte Chunks; alte Welten bleiben in ihrer Größe; Erweiterung nur ausdrücklich, geprüft, mit Sicherung | AP5 | offen | | |
| M12 | Leistungsprobe: Messszene + Bericht `user://benchmark_report.txt`; Ergebnisse in `docs/test_results.md` | AP11 | offen | | Messung auf GTX 1660 Ti / RTX 3080: Test beim Nutzer |

### 3.2 Abnahme (Roadmap Alpha 1.2 und Weltarchitektur §17)
| Nr | Prüfung | AP | Status | Nachweis |
|---|---|---|---|---|
| A1 | WA §17.1: Grundfläche der Standardkarte ≈ 20-fach (dokumentierte tatsächliche Fläche) | AP4 | offen | |
| A2 | WA §17.2: Blockgröße und physische Weltgröße stimmen überein | AP4 | offen | |
| A3 | WA §17.13: Chunkwechsel (Entladen/Laden) verlieren keine Änderungen | AP3a | **erledigt** | `_t08` (Ändern → Entladen → Laden: Prüfsumme gleich; wiederholt), `_t09` (Speichern lädt Zurückgelegtes: Region zellgenau) |
| A4 | WA §17.14: Speichern und Laden erhalten geänderte Bereiche | AP5 | offen | |
| A5 | WA §17.15: Alte Spielstände (Format 1–6, echte Prüflinge) bleiben unverändert ladbar | AP5 | Prüfung vorhanden (AP0), gilt bis zur Lieferung | Format 6: `TestWorldLarge._t01_fixtures_v6`; Format 1–5: bestehende Migrationstests |
| A6 | WA §17.16: 50 Wesen funktionieren auf der größeren Karte | AP12 | offen | |
| A7 | WA §17.17: Grafik- und Simulationskosten getrennt gemessen | AP11 | offen | Grafik: Test beim Nutzer |
| A8 | Unveränderte Chunks reproduzierbar (gleicher Inhalt unabhängig von Ladereihenfolge) | AP2, AP3a | **erledigt** | AP2: Erzeugung zeilenweise = rückwärts = zufällig, Einzelchunk = Chunk der ganzen Karte (`_t05`); AP3a: Laden nach Interessenpunkt und ganze Karte entladen/zufällig neu geladen = Erzeugung am Stück (`_t07`, `_t08`) |
| A9 | Änderungen an Chunkgrenzen bleiben erhalten | AP3a | **erledigt** | `_t08`: Änderungen beidseits x = 31/32 und z = 15/16, eine Seite entladen, dann alle in anderer Reihenfolge – Prüfsumme gleich |
| A10 | Entfernte Regionen werden neu geladen, unverändert | AP3a | **erledigt** | `_t08`: ferne Spalte entladen/geladen = Erzeugung; nach Entladen der ganzen Karte weichen genau die 7 geänderten Zellen ab |
| A11 | 10-Minuten-Lauf mit 50 Wesen auf der großen Karte | AP12 | offen | |
| A12 | Nichts verschwindet außerhalb der Kamera (Wesen, Nahrung, laufende Vorgänge) | AP9 | offen | |
| A13 | Karte „Lichtung“ verhaltensgleich zu Alpha 1.1 (E3) | jedes AP | offen | Prüfsummen AP0 ↔ AP12 |

### 3.3 Prompt-Abschnitte (Zusatz Weltarchitektur)
| Nr | Abschnitt | AP | Status | Nachweis |
|---|---|---|---|---|
| W3 | §3 „20-mal größer“: Fläche, nicht Seiten × 20; Höhe separat; Startpopulation 50 | AP4 | offen | |
| W4 | §4 Blockgröße 0,25 m prüfen, Vergleich mit 0,50 m, Engpass dokumentieren, feineres Profil ggf. experimentell; Auflösung je Welt fest | AP11 | offen | |
| W5 | §5 Weltarchitektur: keine Node und kein Starrkörper je Block, nur sichtbare Flächen, nur geänderte Chunks + Nachbarn neu, Aufträge begrenzt und priorisiert, homogene Bereiche kompakt, Laden nach Bedarf, ungeladen ≠ Luft, Engpass vor nativen Erweiterungen messen | AP1, AP3a, AP3b | **erledigt** (AP3b) | AP1: homogene Bereiche kompakt, Engpass gemessen (`world_expansion.md` 8); AP3a: Laden nach Bedarf mit Budget und Priorität, ungeladen ≠ Luft (Säulenprofil); AP3b: Netzaufträge begrenzt und priorisiert im Hintergrund, Darstellung nur im Sichtbereich, leere Bereiche ohne Kopie übersprungen (`VoxelData.box_is_air`, `_t10`), Messung `world_expansion.md` 11 |
| W12 | §12 (vorbereitend): Wegfindung nach Körperabmessungen (Breite, Kopffreiheit, Stufenhöhe, Steigung); keine weltweite Neuberechnung je Block | AP6 | offen | Terrainänderungen durch Abbau: 1.4 |
| W13 | §13: Darstellung, geladene Geometrie, aktive Physik und gespeicherter Zustand getrennt; nichts verschwindet; vereinfachte Fernsimulation dokumentiert; Wesen kennen nicht die ganze Karte | AP8, AP9 | offen | |
| W15 | §15: neue Welten speichern Größe, Auflösung, Startwert, Generatorversion, Änderungen; alte Welten behalten Größe; keine automatische Skalierung; Erweiterung nur ausdrücklich; Chunkgrenzen und entfernte Regionen testen | AP2, AP5 | teilweise | AP2: Region speichert Generator, Version, Größe, Zellgröße (`_t06`); fremde Generatorversion wird beim Laden abgewiesen (`RegionStore.load_into`), Vorlage mit fehlender Version ungültig (`_t04`). Rest AP5 |
| W16 | §16 (Teil 1.2): Anzeige Weltgröße in m, Grundfläche, Blockgröße, geladene und aktive Chunks; Spielmodus und Entwicklerwerkzeuge klar getrennt | AP10 | offen | Abbau-Anzeigen: 1.4 |
| W17 | §17 Bericht: Hardware, Weltgröße, Sichtweite, aktive Chunks, Bildzeiten, Simulationszeiten, Speicher, Mesh- und Kollisionsdauer | AP11 | offen | |
| W18 | §18 (Teil 1.2): `docs/world_expansion.md`, Architektur, Speicherformat, Testbericht, Implementierungsstatus; startbare größere Welt; gemessene Leistung; offene Grenzen | AP12 | offen | Szenarien Wall/Grube/Tunnel: 1.4 |
| XB | Excel-Biome Wald, Wiese, Berg, Seeufer, Pilzwald aus der Datenbasis (nur importierte Definitionen, Excel unverändert) | AP2 | **erledigt** (AP2) | Biome aus `data/generated/excel/biomes.json` (Feuchtigkeit, Höhenbereich, Boden_Material); alle fünf kommen vor (`_t04`), Bodenmaterial Berg = Stein, Wiese = Gras; unbekanntes Biom in einer Vorlage wird abgewiesen |

### 3.4 Übernommen aus Alpha 1.1 (`docs/plan_alpha_1_1.md` Abschnitt 5)
| Nr | Punkt | AP | Status |
|---|---|---|---|
| Ü1 | Bildzeiten auf Grafikkarten (GTX 1660 Ti, RTX 3080) | AP11 | Messszene in 1.2; Messung: nicht verifiziert – Test beim Nutzer |
| Ü2 | Wasser als Modul mit aktiven Spalten im Simulationspfad | AP7 | offen |
| Ü3 | Spielstand als Ordner je Region und Chunk (Roadmap 8.8) | AP5 | offen |
| Ü4 | Windows-Build unter Windows starten | – | nicht verifiziert – Test beim Nutzer (Rückmeldung zu `Pflanzenwesen_alpha-1.1_windows.zip` steht aus) |
| Ü5 | Neues-Spiel-Dialog von Hand bedienen (jetzt mit den neuen Vorlagen) | – | nicht verifiziert – Test beim Nutzer |
| Ü6 | Aus v0.6.1: echte Ollama-Tests; Animationen als bewegte Bilder auf einer Grafikkarte | – | nicht verifiziert – Test beim Nutzer |

### 3.5 Querschnitt und Lieferung
| Nr | Punkt | AP | Status | Nachweis |
|---|---|---|---|---|
| Q1 | Prüflinge Format 6 aus **unverändertem** Alpha-1.1-Code (Spiel, Werkstatt, Werkzeugkette mitten in einer Kette) in `tests/fixtures/` | AP0 | erledigt | `tests/fixtures/save_v6_alpha11*.json`; `TestWorldLarge._t01_fixtures_v6` 14/14 |
| Q2 | Zustandsprüfsummen „Lichtung“ vor jeder Codeänderung (E3) | AP0 | erledigt | Abschnitt 5 |
| Q3 | Ausgangsvermessung `tools/benchmark_world.gd` | AP0 | erledigt | Abschnitt 1, Zeile „Vermessung AP0“ |
| Q4 | Vollständige Tests 4.7.2 und 4.5, Szenenstarts, Python-Tests | AP12 | offen | |
| Q5 | Versionsvergleich alpha-1.1 → alpha-1.2, jede Entfernung begründet | AP12 | offen | |
| Q6 | Definitionsfingerabdruck in `SaveSchema.SHIPPED_DEFINITIONS` | AP12 | offen | |
| Q7 | Doku: README, CHANGELOG, HANDOVER, Roadmap-Status, `architecture.md`, `save_format.md`, `world_expansion.md`, `physics_model.md` (falls betroffen), `test_results.md`, `implementation_status.md` | AP12 | offen | |
| Q8 | Leitlinie nachziehen (Alpha-Plan +0; `python3 tools/build_leitlinie.py --pruefen`) | AP12 | offen | |
| Q9 | Version `alpha-1.2`, Startbildschirm „Alpha 1.2“, Lieferung nach `docs/AUTOLAUF.md` Abschnitt 5, ZIP, Windows-Build-Versuch | AP12 | offen | |

## 4. Arbeitspakete (Reihenfolge für den Dauerlauf)
Jedes AP endet mit: neuen Tests für das Neue, vollständigem Testlauf auf 4.7.2 ohne Fehler, Prüfsummen „Lichtung“ (E3), Status in Abschnitt 3, Protokollzeile, Push auf `wip/alpha-1.2`. Ein zu großes AP wird hier geteilt (AP3a, AP3b …).

| AP | Inhalt | Voraussetzung | Status | Lauf / Commit |
|---|---|---|---|---|
| AP0 | **Ausgangsbasis:** Bestandsprüfung am Code (Abschnitt 1 ergänzen); Prüflinge Format 6 aus unverändertem Code (Q1: `make_save_fixture.gd`, `make_workshop_fixture.gd`, `make_work_chain_fixture.gd` → `tests/fixtures/save_v6_alpha11*.json`) mit Lade-Test; Prüfsummen `state_hash.gd` spiel/werkstatt/kette (Q2) → Abschnitt 5; `benchmark_world.gd` (Q3) | – | **erledigt** (03.12.2026) | Chat-Sitzung, Commit „AP0 – Prüflinge Format 6 …“; vollständiger Lauf 4.7.2: **578/578** (475,5 s), davon 14 neu |
| AP1 | **Chunk-Speicher:** Chunkgröße messen (16³/32³), kompakter Speicher (homogen, Palette + Bits oder Lauflängen) hinter der bestehenden Zelldaten-Schnittstelle; `WorldAccess` unverändert; Speicher- und Zugriffszeit gemessen; „Lichtung“ bitgleich | AP0 | **erledigt** (03.12.2026) | lauf-20261203T2102Z-13059; Speicher-Chunks 16³ (E5), 19 neue Prüfungen, Prüfsummen „Lichtung“ identisch, Vermessung unverändert (Takt Ø 2,29 ms); vollständiger Lauf 4.7.2: **597/597** (458,0 s) |
| AP2 | **Generator `landschaft_v1`:** Pipeline je Chunk (Höhe als Rauschen mit Höhenzügen und Tälern → Biome nach Höhe, Feuchte und Vorlagenanteilen → Seen und Bäche → Startvegetation aus vorhandenen Pflanzen → Startgebiet); deterministisch und unabhängig von der Ladereihenfolge (A8); Generatorversion im Spielstand; Biome aus den importierten Excel-Definitionen (XB) | AP1 | **erledigt** (03.12.2026) | lauf-20261203T2205Z-13964; `LandscapeGenerator`, 23 neue Prüfungen (`_t04`–`_t06`), Prüfsummen „Lichtung“ spiel/werkstatt/kette identisch mit AP0; vollständiger Lauf 4.7.2: **620/620** (456,2 s) |
| AP3a | **Streaming der Daten:** Interessenpunkte (Kamera, aktive Akteure), Laden/Entladen von Chunk-Spalten mit Vorladen, Hysterese, Budget und Priorität; Säulenprofil für ungeladene Bereiche (M1d); geänderte Chunks zurücklegen; Tests A3, A8, A9, A10 | AP1, AP2 | **erledigt** (03.12.2026) | lauf-20261203T2305Z-26396; `ChunkStreamer`, `VoxelData` (UNLOADED, Profil, Zurücklegen), 25 neue Prüfungen (`_t07`–`_t09`), Prüfsummen „Lichtung“ spiel/werkstatt/kette identisch mit AP0; vollständiger Lauf 4.7.2: **645/645** (465,0 s) |
| AP3b | **Streaming der Darstellung:** Größe der Darstellungs-Chunks messen (M1a, heute 16 × 32 × 16); Darstellungs-Chunks nur im Sichtbereich anlegen/freigeben; Netze im `WorkerThreadPool` (M6a), Übergabe an Szenenbaum und Physik im Hauptthread mit Budget, Priorität nah/sichtbar (M6b) | AP3a | **erledigt** (04.12.2026) | lauf-20261204T0005Z-31105; E8, `VoxelWorld.render_tick`/`update_render_set`, `VoxelChunk.make_job`/`run_job`, `VoxelMesher.build_arrays`/`finish`, `VoxelData.box_is_air`, Messwerkzeug `tools/measure_render_chunks.gd`; 12 neue Prüfungen (`_t10`), Prüfsummen „Lichtung“ spiel/werkstatt/kette identisch mit AP0; Szenenstarts 8/8, Python 39/39; vollständiger Lauf 4.7.2: **657/657** (463,0 s) |
| AP3c | **Generierung im Hintergrund:** Laden der Spalten (Generator `landschaft_v1`) im `WorkerThreadPool` – eigener Puffer je Auftrag statt direkter Schreibzugriffe auf `VoxelData`, `FastNoiseLite` je Auftrag (oder geprüft threadsicher), Übergabe der fertigen Spalte im Hauptthread mit Budget; Ergebnis bitgleich zum Laden im Hauptthread (A8); Schreibzugriffe auf eine Spalte, deren Auftrag läuft, laden sie sofort (wie heute) | AP3b | **erledigt** (04.12.2026) | lauf-20261204T0105Z-28104; E9, `LandscapeGenerator.column_cells`/`column_layers`/`job_plan`, `VoxelData.install_column`, `ChunkStreamer.update_async`/`wait_gen_jobs`/`finish_async`, `VoxelWorld._process` nutzt `update_async`; 12 neue Prüfungen (`_t11`), Prüfsummen „Lichtung“ spiel/werkstatt/kette identisch mit AP0; vollständiger Lauf 4.7.2: **669/669** (473,3 s) |
| AP4 | **Kartenvorlagen:** Standardkarte (M3, A1, A2), „Waldtal“, „Seenland“, „Hügelland“ (M10a, E4), Messvorlagen „Tal 256 m“ und „experimentell 512 m“ (M4, nicht als Standard), Neues-Spiel-Dialog mit Größe und Vorschau | AP2, AP3 | offen | |
| AP5 | **Spielstand:** nur geänderte Chunks, Ordner je Region/Chunk oder begründete Alternative (Ü3), alte Welten behalten Größe und Generator, ausdrückliche Erweiterung mit Sicherung, Migration mit den Prüflingen aus AP0; Tests A4, A5 | AP3 | offen | |
| AP6 | **Navigation hierarchisch:** Chunk-Graph mit Portalen, lokales A*, Körpergrößenklassen, Wegkosten Steigung/Wasser, nur betroffene Chunks neu; Messung quer über die Standardkarte | AP3 | offen | |
| AP7 | **Wasser als Modul:** aktive Spalten statt aller, im Simulationspfad (Tests sehen Wasser), Bäche und Seen aus AP2; Wirkung auf „Lichtung“ nach E3 | AP3 | offen | |
| AP8 | **Erkundungswissen und Startgebiet:** Orte und Gebiete im Gedächtnis (gesehen, mitgeteilt über vorhandene Gespräche), Planung nur über Bekanntes, Startgruppe im zusammenhängenden geeigneten Gebiet | AP4, AP6 | offen | |
| AP9 | **Simulationszonen A/B/C:** Zuordnung nach Kamera und kritischen Vorgängen, Takte nach Roadmap 8.6, gleiche Bilanzformeln, deterministische Übergänge; Tests Nah ↔ Fern ↔ Nah und A12 | AP3, AP7 | offen | |
| AP10 | **Oberfläche und Fernsicht:** Übersichtskarte (M10b, E4), Anzeigen W16, Fern-Darstellung (M6c), Entwicklermodus getrennt; Bildschirmfotos mit `xvfb-run` wie HANDOVER 7 | AP3, AP4 | offen | |
| AP11 | **Messszene und Blockgrößenvergleich:** Messszene + Bericht (M12), 0,50 m gegen 0,25 m (M5, W4, W17), Messvorlagen 256/512 m (M4), Entscheidung in `world_expansion.md`; Bildzeiten: Test beim Nutzer | AP3, AP4 | offen | |
| AP12 | **Abnahme und Lieferung:** 10-Minuten-Lauf 50 Wesen auf der großen Karte (A6, A11), alle Abnahme-Punkte, Q4–Q9, Lieferung nach `docs/AUTOLAUF.md` Abschnitt 5; danach **Dauerlauf beenden (D10)**: `AUTOLAUF_STOPP` auf `main`, geplante Aufgabe pausieren, kein Plan 1.3; offene Punkte in Abschnitt 6 | alle | offen | |

### Hinweise aus AP3c für die nächsten Pakete
- **Laden im Hintergrund nur in der Spielszene** (E9): `VoxelWorld._process` → `ChunkStreamer.update_async`; Simulationspfad und Tests laden synchron (`update`, `load_column`, `ensure_loaded_cell`). Wer eine Spalte sofort braucht, lädt sie synchron; ein späteres Hintergrundergebnis wird verworfen (`gen_discarded`).
- **AP4/AP11:** Für Messungen auf der Standardkarte: `streamer.summary()` enthält `gen_job_ms`/`max_gen_job_ms` (Hintergrund) und `install_ms`/`max_install_ms` (Hauptthread). Auf der 48-m-Probe (Spalte 16 × 16 × 48 Zellen): Auftrag Ø 2,7 ms, Übergabe Ø 0,02 ms, synchrones Laden Ø 4,7 ms.
- **Neue Generatoren** brauchen für den Hintergrund dasselbe Paar: Zellen als reine Felder je Speicher-Chunk (wie `column_cells`) und einen eigenen Plan je Auftrag (wie `job_plan`). Oberfläche und Bodentiefe kommen aus `LandscapeGenerator.column_layers` – einzige Stelle, die `generate_chunk` und `column_cells` teilen.
- **Testläufe:** Ein Parse-Fehler in `tests/*.gd` lässt `run_world_tests.gd`/`run_tests.gd` hängen statt zu enden, und `tools/check_scripts.gd` prüft nur `scripts/`. Einzeltests deshalb mit `timeout` starten (HANDOVER 9).

### Hinweise aus AP3a für die nächsten Pakete
- **AP3b:** `VoxelWorld.generate` legt heute noch **alle** Darstellungs-Chunks an und baut sie sofort (aus dem Profil, zellgenau). Für die Standardkarte (288 × 96 × 288 Zellen) ist das der teure Teil. `VoxelWorld._on_stream_column` markiert Netze nur bei Spalten mit Änderungen neu, weil unveränderte geladen und entladen gleich aussehen. `VoxelData.row()` liest entladene Abschnitte zelleweise aus dem Profil (GDScript-Schleife) – für Netze ferner Bereiche besser direkt aus dem Profil bauen (Fern-Darstellung, M6c/AP10). Ein Spalten-Ladevorgang dauert Ø ≈ 5 ms (16 × 16 × 48 Zellen, `_t08`-Notiz).
- **AP5:** `RegionStore.save` ruft vorher `streamer.load_stashed()` (zurückgelegte Änderungen laden), dann wie bisher dichter Vergleich mit `LifeSimulation.base_cells`. `VoxelData.modified_chunks()` liefert die seit der Erzeugung geänderten Chunks – Grundlage für „nur geänderte Chunks speichern“. `from_dense` markiert alle Chunks als geändert (sicher, aber beim Entladen wird dann alles zurückgelegt); beim Laden besser je Chunk anwenden.
- **AP6/AP7:** Navigation und Wasser lesen Höhen über `column_top` – ungeladen aus dem Profil, also ohne Laden. Nur Schreiben verlangt geladene Spalten (`VoxelWorld.set_voxel` lädt vorher).

### Hinweise aus AP2 für die nächsten Pakete
- **AP3 (Streaming):** `LandscapeGenerator.plan(cfg, palette, seed)` einmal je Welt (Rauschquellen, Biomtabelle, Startgebiet), dann `generate_chunk(plan, data, cx, cz, out)` je Speicher-Chunk-Spalte (16 × 16 Spalten, alle Höhen) – in beliebiger Reihenfolge. `column(plan, x, z)` liefert Höhe, Biom und Wasser einer Spalte **ohne** Zellen: das ist das Höhenfeld für ungeladene Bereiche (M1d). FastNoiseLite wird nur gelesen; für Hilfsthreads je Thread einen eigenen Plan anlegen oder prüfen, ob gleichzeitiges Lesen sicher ist. Die ganze Karte 96 × 24 × 96 m dauert 0,69 s, die Standardkarte am Stück geschätzt 4–5 s.
- **AP4 (Vorlagen):** Vorlagen brauchen `"generator": "landschaft_v1"`, `"biomes"` (Anteile, Namen aus der Excel) und `"start_area"`; Feinabstimmung in `generator_params.landscape` (Schlüssel wie `LandscapeGenerator.DEFAULTS`, z. B. `water_level_m` für Seenland, `ridge_m`/`relief_m` für Hügelland). Vorschau: `tools/probe_landscape.gd -- --png=…` zeigt Biome, Wasser und Startgebiet. **Achtung:** Jede neue Datei in `data/maps/` ändert den Definitionsfingerabdruck. Dann schlägt die Prüfung „Ausgelieferte Definitionen dieser Version sind eingetragen“ (`tests/test_modules.gd`) fehl, solange `project.godot` `alpha-1.1` sagt und der Fingerabdruck nicht eingetragen ist. AP2 hat deshalb nur Vorlagen im Speicher benutzt (`LifeSimulation.new_game(seed, "", template)`). Der Lauf von AP4 muss das lösen (z. B. Version und Eintrag `alpha-1.2` schon mit AP4 setzen und bei jeder weiteren Definitionsänderung nachziehen) und die Lösung als Entscheidung eintragen.
- **AP10/E4:** Pilzwald und Seeufer haben bisher Erde als Oberfläche; sichtbar verschieden sind sie heute nur durch Pflanzen (Pilze) und Lage. Eigene Bodentypen (Schlamm, Pilzboden) wären neue Palettentypen.

### Hinweise aus AP1 für die nächsten Pakete
- **AP2/AP3:** `VoxelData` kann je Speicher-Chunk (16³) homogen, dicht oder kompakt sein: `chunk_index`, `chunk_coord_of`, `pack_chunk`/`unpack_chunk`, `compact()`, `memory_stats()`, `duplicate_data()`, `copy_box`, `row`. Ein Generator je Chunk (AP2) kann direkt in einen Speicher-Chunk schreiben; Entladen (AP3) = `pack_chunk` + Pool-Abschnitt freigeben (`_release`, heute intern). Ein „ungeladen“-Zustand je Chunk fehlt noch (M1d: nie Luft).
- **AP5:** Speichern vergleicht noch das ganze dichte Feld (`RegionStore.deltas` über `to_dense()`, `LifeSimulation.base_cells` dicht). Für die große Welt besser je Speicher-Chunk gegen die Generatorausgabe vergleichen.
- `VoxelData.cells` ist nur noch ein Verträglichkeitszugang (HANDOVER 9).

### Hinweise aus AP0 für die nächsten Pakete
- **AP1:** `VoxelData.cells` (dichtes Feld) wird außerhalb von `VoxelData` an vier Stellen direkt benutzt (Abschnitt 1, Zeile „Zellspeicher“). Wer den Speicher kompakt macht, braucht für diese Stellen eine Ersatzschnittstelle (z. B. Chunk kopieren, Deltas je Chunk, Prüfsumme). `hash_sha256()` muss für „Lichtung“ denselben Wert liefern (`b54f34964bfa264b…`, Grundlage von E3 und den Spielständen). Die Prüfsumme läuft deshalb weiter über die Zellen in der bisherigen Reihenfolge, auch wenn sie anders gespeichert sind.
- **AP2:** `WorldGenerator.generate` zieht die Pflanzenstandorte aus einem einzigen Zufallsstrom über die ganze Karte. Für `landschaft_v1` braucht jeder Chunk einen eigenen Strom (z. B. aus Startwert, Generatorversion und Chunkkoordinate), sonst hängt der Inhalt von der Ladereihenfolge ab (A8).
- **Testlauf-Dauer:** vollständig etwa 8 Minuten je Godot-Version (03.12.2026: 4.7.2 459,5 s, 4.5 454,0 s). Neue Tests von 1.2 stehen in `tests/test_world_large.gd`; einzeln: `godot --headless --path . -s res://tools/run_world_tests.gd -- --only=_t01`.

## 5. Vergleichsläufe „Lichtung“ (E3)
`tools/state_hash.gd`, je 120 s, Startwert 12345, Godot 4.7.2. Alpha-1.1-Werte aus `docs/plan_alpha_1_1.md` Abschnitt 4.

| Lauf | Alpha 1.1 (28.11.2026) | AP0 (vor 1.2-Code) | nach letztem AP |
|---|---|---|---|
| normales Spiel (50 Wesen), Modus `spiel` | `8a47aa1594d43d4b77048e00` | `8a47aa1594d43d4b77048e00` – identisch | |
| Testwerkstatt, Verhalten an, Modus `werkstatt` | `dfcaaad48d16ffd95d1ff9b5` | `dfcaaad48d16ffd95d1ff9b5` – identisch | |
| Testszene Werkzeugkette, Verhalten an, Modus `kette` | `590346b6a35bfeae34110cce` | `590346b6a35bfeae34110cce` – identisch | |

AP0 (03.12.2026, unveränderter Code Alpha 1.1) bestätigt alle drei Werte. In `plan_alpha_1_1.md`, `world_expansion.md` und `test_results.md` waren die Zeilen „Testwerkstatt“ und „Werkzeugkette“ vertauscht beschriftet; das ist dort berichtigt. Jedes AP muss diese drei Werte unverändert liefern, solange die Karte „Lichtung“ nicht bewusst geändert wird (E3).
Bisher bestätigt nach AP1, AP2, AP3a, AP3b und **AP3c** (04.12.2026: alle drei Werte identisch).

## 6. Offene Punkte nach Alpha 1.2
(wird bei der Lieferung gefüllt; nichts fällt stillschweigend weg. Nach D10 beginnt der Dauerlauf 1.3 nicht; die Punkte warten auf die nächste Entscheidung des Nutzers.)
