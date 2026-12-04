# Changelog

## Alpha 1.2 – Große Welt I (in Arbeit auf `wip/alpha-1.2`, noch nicht geliefert)
Arbeitspakete und Nachweise: `docs/plan_alpha_1_2.md`. Wird bei der Lieferung zum Abschnitt „Alpha 1.2 – Große Welt I: Chunk-Streaming, große Karte, Biome“.
- **AP0:** Prüflinge Format 6 aus unverändertem Alpha-1.1-Code (`tests/fixtures/save_v6_alpha11*.json`), Ladeprüfung `TestWorldLarge._t01_fixtures_v6`.
- **AP1 – Neu:** Speicher-Chunks in `VoxelData` (16³; homogen ohne Zellfeld oder dicht im Pool; kompakte Form homogen/Lauflängen: `pack_chunk`/`unpack_chunk`), dazu `row`, `copy_box`, `to_dense`, `from_dense`, `compact`, `memory_stats`, `duplicate_data`; Messwerkzeug `tools/measure_chunk_store.gd`; Tests `TestWorldLarge._t02_chunk_store`, `_t03_chunk_store_lichtung`.
- **AP1 – Geändert:** `VoxelData.cells` ist kein gespeichertes Feld mehr, sondern ein Verträglichkeitszugang (Lesen = dichte Kopie, Schreiben = ganzen Inhalt ersetzen); Grund: kompakte Ablage für die große Welt. `VoxelChunk.rebuild` holt den Quader mit `copy_box`, `RegionStore` und `LifeSimulation` benutzen `to_dense`/`from_dense`, `WorldGenerator` fasst am Ende homogene Chunks zusammen. Gelände, Prüfsummen und Verhalten von „Lichtung“ unverändert (E3). Keine Tests geändert.
- **AP2 – Neu:** Generator `landschaft_v1` (`scripts/world/landscape_generator.gd`, `LandscapeGenerator`): Höhenzüge, Täler, Seen, Bäche, Biome aus den importierten Excel-Definitionen (Wald, Wiese, Berg, Seeufer, Pilzwald), Startvegetation je Chunk aus eigenem Zufallsstrom, Startgebiet nach Vorlage; Ergebnis unabhängig von der Erzeugungsreihenfolge der Chunks; alle Längen in Metern. `MapTemplate.GENERATOR_VERSIONS` (vorhandene Versionen je Generator), Prüfung von Landschaftsvorlagen (Biome aus der Datenbasis, Startgebiet, Wasserspiegel). `LifeSimulation.build_world`/`new_game` nehmen optional eine Vorlage im Speicher. Probe mit Übersichtsbild: `tools/probe_landscape.gd`. Tests `TestWorldLarge._t04_landscape_generator`, `_t05_landscape_order`, `_t06_landscape_game` (23 Prüfungen).
- **AP2 – Geändert:** `RegionStore.load_into` weist eine Region ab, deren Generator oder Generatorversion nicht zur Vorlage passt („world_mismatch“), statt sie mit dem aktuellen Generator neu zu erzeugen (Weltarchitektur §15). Alle vorhandenen Spielstände tragen `lichtung_v0`/1 und laden unverändert. `MapTemplate.world_cfg` gibt Biome und Startgebiet der Vorlage nur an neue Generatoren weiter; „Lichtung“ bekommt dieselbe Konfiguration wie bisher (Prüfsummen E3 unverändert). Keine Tests geändert.
- **AP3a – Neu:** Streaming der Chunk-Spalten (`scripts/world/chunk_streamer.gd`, `ChunkStreamer`): Laden und Entladen nach Interessenpunkten (Kamera mit Vorladen in Blickrichtung, Wesen), Hysterese zwischen Lade- und Entladeradius, Budget und Priorität (nah und vor der Kamera zuerst). `VoxelData` kennt entladene Chunks (`UNLOADED`) mit **Säulenprofil** (nie Luft, für unveränderte Spalten zellgenau), Änderungsmarken je Chunk und zurückgelegte geänderte Chunks (`unload_column`, `begin_load_column`/`finish_load_column`, `modified_chunks`). `LandscapeGenerator.generate(…, streamed)`, `load_column`, `scratch_for`. Tests `TestWorldLarge._t07_stream_profile`, `_t08_stream_changes`, `_t09_stream_world` (25 Prüfungen).
- **AP3a – Geändert:** Welten mit `landschaft_v1` werden gestreamt erzeugt (nur das Startgebiet geladen, der Rest als Profil); `VoxelWorld.set_voxel` lädt die Spalte vor einer Änderung; `WorldAccess.is_loaded` ist für entladene Spalten false; `RegionStore.save` lädt vorher zurückgelegte Änderungen; `LifeSimulation.step` lädt jede Sekunde die Spalten um die Wesen. `VoxelData.set_cell` setzt die Änderungsmarke nur bei tatsächlicher Änderung; `from_dense` markiert alle Chunks als geändert. „Lichtung“ wird nicht gestreamt (Prüfsummen E3 unverändert). Keine Tests geändert.
- **AP3b – Neu:** Streaming der Darstellung: `VoxelWorld.update_render_set` (Darstellungs-Chunks nur im Sichtbereich, Freigabe mit Hysterese), `render_tick` (Netzaufträge im `WorkerThreadPool`, Übergabe von Netz und Kollision im Hauptthread mit Budget, nah und vor der Kamera zuerst), `finish_render`, `wait_render_jobs`, `render_summary`; `VoxelChunk.make_job`/`run_job`/`apply_job_result`; `VoxelMesher.build_arrays` (nur Felder, mit Randzellen-Schnappschuss) und `finish`; `VoxelData.box_is_air`; neue Werte in `ChunkStreamer.DEFAULTS` (`render_radius_m`, `render_release_m`, `max_jobs_in_flight`, `max_commits_per_frame`, `threaded`); Messwerkzeug `tools/measure_render_chunks.gd`. Tests `TestWorldLarge._t10_render_stream` (12 Prüfungen).
- **AP3b – Geändert:** `VoxelMesher.build` ruft jetzt `build_arrays` + `finish` auf (gleiches Ergebnis). Gestreamte Welten legen beim Erzeugen nur die Darstellungs-Chunks im Sichtbereich um das Startgebiet an; `VoxelWorld._mark_dirty_around` und `flush_rebuilds` übergehen nicht angelegte Chunks. „Lichtung“ unverändert (alle Chunks, Bau im Hauptthread). Keine Tests geändert.
- **AP3c – Neu:** Erzeugung der Chunk-Spalten im `WorkerThreadPool`: `LandscapeGenerator.column_cells` (Speicher-Chunks einer Spalte als reine Felder, ohne `VoxelData`), `job_plan` (eigener Plan je Auftrag mit eigenen Rauschquellen), `column_layers` (Oberfläche und Bodentiefe, gemeinsam mit `generate_chunk`); `VoxelData.install_column` (fertige Spalte anhängen, Pool bei vielen freien Abschnitten neu packen); `ChunkStreamer.update_async` (Übergabe mit Budget, Priorität, Verwerfen überholter Ergebnisse), `wait_gen_jobs`, `finish_async`, neue Werte `gen_threaded`, `max_gen_jobs_in_flight`. Tests `TestWorldLarge._t11_gen_background` (12 Prüfungen).
- **AP3c – Geändert:** `VoxelWorld._process` lädt Spalten über `update_async` (Erzeugung im Hintergrund); `VoxelWorld.generate` und `NOTIFICATION_PREDELETE` warten laufende Erzeugungsaufträge ab. `LandscapeGenerator.generate_chunk` bestimmt Oberfläche und Bodentiefe über `column_layers` (gleiches Ergebnis). Simulationspfad, Tests und „Lichtung“ unverändert (synchron, Prüfsummen E3 gleich). Keine Tests geändert.
- **AP4 – Neu:** Kartenvorlagen „Weite Landschaft“ (Standardkarte, 144 × 48 × 144 m, 20,25-fache Fläche der Lichtung), „Waldtal“, „Seenland“, „Hügelland“ (gleich groß, sichtbar verschiedene Landschaften) und Messvorlagen „Tal 256 m“ (gelistet, mit Hinweis) und „experimentell 512 m“ (nicht gelistet). `MapPreview` (`scripts/world/map_preview.gd`): Kennzahlen (Fläche, Vielfaches der Lichtung, Zellen, Chunks) und Vorschau aus den Spaltenwerten des Generators. Neues-Spiel-Dialog zeigt Größe, Beschreibung, Vorschau (Biome, Wasser, Startgebiet) und Landschaftsanteile; ein anderer Startwert erneuert die Vorschau. Messwerkzeug `tools/probe_maps.gd`. 10 neue Prüfungen (`_t12`), 1 neue Szenenprüfung.
- **AP4 – Geändert:** `config/version` auf `wip/alpha-1.2` jetzt `alpha-1.2` (Startbildschirm „Alpha 1.2“) und `SaveSchema.SHIPPED_DEFINITIONS["alpha-1.2"]` eingetragen (Plan E10: wird bis zur Lieferung bei jeder Definitionsänderung nachgezogen; die Prüfung bleibt unverändert). `LandscapeGenerator.plan` nimmt auch `null` als Palette (nur Spaltenwerte, für die Vorschau); mit Palette unverändert. Dialogbreite 640 statt 520 Bildpunkte.
- **AP5 – Neu:** Spielstand gestreamter Welten nur aus geänderten Chunks: `RegionStore.deltas_streamed` (vergleicht nur geänderte Speicher-Chunks – geladen oder zurückgelegt – mit der Generatorausgabe ihrer Spalte, ohne dichte Kopie und ohne Laden), `apply_deltas_streamed` (lädt beim Laden nur die betroffenen Spalten; erst prüfen, dann schreiben), `store_chunks_hash`; Feld `hash_mode` „profil+chunks“ und `changed_store_chunks` in der Region gestreamter Welten; `VoxelData.changed_chunk_indices`, `chunk_bytes`, `unpack_bytes`, `profile_hash`. Tests `TestWorldLarge._t13_save_streamed` (10 Prüfungen).
- **AP5 – Geändert:** Gestreamte Welten halten keine dichte Kopie des Grundgeländes mehr (`LifeSimulation.base_cells` leer, `base_hash` = Prüfsumme des Säulenprofils; Ereignis `world_generated` nennt für sie diese Prüfsumme); neues Spiel auf der Standardkarte ≈ 6 s statt ≈ 8 s. `RegionStore.save` lädt zurückgelegte Änderungen nicht mehr vor dem Speichern (Speichern verändert den Ladezustand nicht). Lichtung und alle Spielstände bis Alpha 1.1 unverändert (kein `hash_mode`, gleicher Weg, Prüfsummen E3 gleich); Speicherformat und Abschnittsversion unverändert, keine Migration. Entscheidungen E12 (eine Datei statt Ordner) und E13 (keine Erweiterung bestehender Welten in 1.2, → 1.17).
- **AP5 – Geänderte Prüfung:** `TestWorldLarge._t09`, „A3/A4-Vorstufe Speichern lädt zurückgelegte Änderungen: Region zellgenau (1 geänderte Zelle)“ → „A3/A4-Vorstufe Speichern erfasst zurückgelegte Änderungen ohne Laden: Region zellgenau (1 geänderte Zelle, Generator + Änderungen = Welt vor dem Entladen)“. Grund: Speichern lädt nichts mehr nach, und `current_hash` ist bei gestreamten Welten die Prüfsumme der abweichenden Chunks. **Aussage und Strenge unverändert bzw. strenger:** weiterhin genau 1 geänderte Zelle; statt `current_hash` = Prüfsumme der Welt wird jetzt die ganze Welt aus Generator + gespeicherten Änderungen neu gebaut und ihre Prüfsumme über alle Zellen mit der Welt vor dem Entladen verglichen; zusätzlich geprüft, dass die Spalte entladen und der Chunk zurückgelegt bleibt.
- **AP6 – Neu:** Hierarchische Wegsuche (`scripts/world/nav_clusters.gd`, `NavClusters`, HPA*): Cluster aus 16 × 16 Spalten, Portale an zusammenhängenden passierbaren Abschnitten der Clustergrenzen (gerichtete Kanten nach Stufenhöhe), Innenkanten per lokaler Dijkstra-Suche, alles bei Bedarf gebaut und je Cluster zwischengespeichert; Verfeinerung zum Spaltenweg mit lokaler A*-Suche je Abschnitt; veralteter Zwischenspeicher (z. B. Wasser ohne Meldung) wird erkannt, verworfen und einmal neu gesucht. `NavigationService`: Körpergrößenklassen „klein“, „mittel“, „groß“ (Breite, Kopffreiheit, Stufen, Wassertiefe; vorbereitet, die Wesen benutzen „mittel“ = Werte aus `locomotion`), Wegkosten Steigung (`slope_cost`) und Wasser (`water_cost_per_m`), `walkable_k`, `step_ok_k`, `step_cost_k`, `path_cost`, `check_path`, `local_fields`, `dijkstra_local`, `invalidate_cols`, `on_water_changed` (für AP7), `set_hierarchical`. Parameter in `data/config/life.json` → `navigation.hierarchical` und `navigation.size_classes`. Messwerkzeug `tools/measure_navigation.gd` (Bericht `user://navigation_report.txt`). Tests `TestWorldLarge._t14_navigation` (13 Prüfungen).
- **AP6 – Geändert:** `NavigationService.find_path` hat den zusätzlichen Parameter `size_class` (Standard „mittel“). Gestreamte Welten und Karten ab 16.384 Spalten suchen kurze Wege (≤ 24 Spalten) fein mit Knotenlimit und weite bzw. am Limit gescheiterte hierarchisch, mit Wasserkosten. Die Karte „Lichtung“ benutzt unverändert die alte feine Suche (`_find_path_flat`, Code unverändert, keine Wasserkosten; Prüfsummen E3 gleich). `_push`/`_pop` sind statisch (gleicher Inhalt). `RegionStore.load_into` baut für gestreamte Welten nach dem Anwenden der Änderungen nicht mehr die ganze Navigation neu (`nav.setup`), sondern meldet nur die geänderten Zellen (`on_terrain_changed`). Definitionseintrag `alpha-1.2` nachgezogen (E10, `life.json` geändert). Keine Tests geändert.
- **AP7 – Neu:** Modul **`world.water`** (`scripts/modules/water_module.gd`, `WaterModule`): Wasser im Simulationspfad (Spielszene, Werkzeuge und Tests sehen dasselbe Wasser), feste Schritte von 0,1 s aus der Simulationszeit (höchstens 10 je Bild), Messwerte (aktive Spalten, Menge, Schritte) und Prüfung (keine negativen Mengen); meldet Spalten, deren Tiefe eine Grenze der Navigation kreuzt, an `NavigationService.on_water_changed`. `WaterSystem`: aktive Spalten (`active`, `activate`, `mark_all_active`, `setup_count`, `last_active`, `last_pairs`, `depth_marks`, `last_crossed`), `step_all` (Rechnung über alle Spalten als Vergleich). `VoxelWorld.water_sim_driven`, `water_changed`. Tests `TestWorldLarge._t15_water_module` (9 Prüfungen).
- **AP7 – Geändert:** `WaterSystem.step` rechnet nur Paare mit einer aktiven Spalte – bitgleich zur bisherigen Rechnung über alle Spalten (geprüft), auf der Standardkarte Ø 3,4 ms statt 40,2 ms je Schritt. `update_column` aktiviert eine Spalte nur, wenn sich ihr Boden ändert. `VoxelWorld._physics_process` rechnet das Wasser nur noch, wenn keine Lebenssimulation es tut (Weltvorschau). In der Spielszene läuft Wasser jetzt in Simulationszeit (Pause hält es an, Zeitraffer beschleunigt es; vorher in Echtzeit). Speicherformat unverändert (Mengen weiter in `regions.main.water_b64`), keine Migration. Lichtung: See von Anfang an in Ruhe, Prüfsummen E3 gleich.
- **AP7 – Geänderte Prüfungen** (`tests/test_modules.gd`): „Vorhandene Systeme sind als Module angemeldet; Reihenfolge … = Taktreihenfolge bis v0.6.1“ erwartet jetzt die 16 Module aus 1.1 in unveränderter Reihenfolge **plus `world.water` am Ende**; „Zeitmessung je Modul“ erwartet 17 statt 16 gemessene Module. Grund: ein neues Modul. **Aussage und Strenge unverändert** (weiter exakter Vergleich der ganzen Liste bzw. der Anzahl).
- **AP8 – Neu:** Modul **`mind.exploration`** (`scripts/modules/exploration_module.gd`, `ExplorationModule`, erreichbar als `ctx.exploration`): Erkundungswissen je Wesen. Gebiete im Raster von 8 m (= ein Navigationscluster) mit Zustand unbekannt / mitgeteilt / gesehen; gesehen = schneidet den Wahrnehmungskreis (Takt 1 s, geometrisch, ohne Zufall); mitgeteilt = Ort einer gehörten Aussage (Hörensagen aus den vorhandenen Gesprächen). Orte: Nahrungsquellen (bleiben über das kurze Nahrungsgedächtnis hinaus, bis das Wesen sie vor Ort leer oder verschwunden sieht), Wasser, Lebensbaum, mitgeteilte Erlebnisse (höchstens 48 je Wesen). Eigener, optionaler Speicherabschnitt (Abschnittsversion 1, ein Schlüssel `exploration`); Messwerte und Prüfung. **Planung nur über Bekanntes** auf großen bzw. gestreamten Karten (`exploration.restrict` „auto“ = wenn die Navigation hierarchisch sucht): Bewegungsziel muss bekannt oder Rand des Bekannten sein (sonst `unknown_area`), ein Weg darf höchstens 2 unbekannte Gebiete queren (sonst `unknown_route`); Erkunden geht mit einer Wahrscheinlichkeit nach Neugier an den Rand des Bekannten, Nahrungssuche zuerst zu einem erinnerten Nahrungsort. Startplätze auf großen Karten nur mit Weg zum Lebensbaum (`PopulationSpawner`, Grund „nicht_erreichbar“). Hook `SimModule.on_world_built` / `ModuleRegistry.world_built_all` (nach `LifeSimulation.build_world`). Parameter `data/config/life.json` → `exploration`. Tests `TestWorldLarge._t16_exploration` (16 Prüfungen).
- **AP8 – Geändert:** `MoveToAction` prüft Ziel und Weg gegen das Erkundungswissen (nur große Karten); `BasicBehavior.explore` hat einen Zweck (`"food"` bei der Nahrungssuche); Karte „Lichtung“ unverändert (Prüfsummen E3 gleich). Definitionseintrag `alpha-1.2` nachgezogen (E10).
- **AP8 – Geänderte Prüfungen** (`tests/test_modules.gd`): Modulliste erwartet jetzt zusätzlich `mind.exploration` zwischen `ecology.food` und `world.water`; „Zeitmessung je Modul“ erwartet 18 statt 17 Module; „Format 6: Kopf + Abschnitt je Modul …“ erwartet 11 statt 10 Abschnitte und „Abschnitte gehören den Modulen mit Zustand …“ zusätzlich `mind.exploration`. Grund: ein neues Modul mit Zustand. **Aussage und Strenge unverändert** (exakter Vergleich der ganzen Liste bzw. der Anzahl).
- **AP9 – Neu:** Modul **`sim.zones`** (`scripts/modules/zones_module.gd`, `ZonesModule`, erreichbar als `ctx.zones`): Simulationszonen A/B/C als Grundgerüst (Roadmap 8.6, Plan E17). Zone je Wesen nach waagerechtem Abstand zum Fokus (Kamera der Spielszene bzw. `set_focus` für Messungen und Tests): A bis 48 m, B bis 96 m, C darüber, Absteigen erst 4 m jenseits der Grenze (Hysterese); kritische Vorgänge heben auf A (laufende Arbeitskette, ausdrückliche Anhebung `raise_area` für spätere Vorgänge wie Feuer oder Geburt). In B/C laufen nur die Akteur-Module mit `tick_hz` > 0 seltener (Wahrnehmung, Technik-Wahrnehmung, Siedlung, Entscheidung: 4 Hz bzw. 1 Hz, Raster je Wesen mit Phase aus der ID) und bekommen die aufgelaufene Zeit; Körper und Stoffwechsel (`life`), Handlungen, Bewegung, Wasser und alle Bilanzen laufen überall jedes Bild. Aufstieg (C→B, B→A, C→A) holt im selben Bild nach. Wirkt nur auf gestreamten Karten und nur mit Fokus (`zones.mode` „auto“); ohne Fokus (Simulationspfad, Tests, Werkzeuge) und auf der Lichtung ist alles Zone A. Eigener optionaler Speicherabschnitt (Version 1, Schlüssel `zones`: Zone, aufgelaufene Zeit, nächster Takt je Wesen, Anhebungen), Messwerte und Prüfung. `ModuleRegistry.zoning` und Zonenlogik in `tick_all`. Parameter `data/config/life.json` → `zones`. Tests `TestWorldLarge._t17_zones` (14 Prüfungen).
- **AP9 – Geändert:** `LifeModule.tick_hz` = 0 in allen Zonen (Körper und Bilanz jedes Bild). `ModuleRegistry.tick_all` übergibt Akteur-Modulen in Zone A unverändert `dt` (Lichtung und Tests ohne Fokus bitgleich, Prüfsummen E3 gleich). Definitionseintrag `alpha-1.2` nachgezogen (E10).
- **AP9 – Geänderte Prüfungen** (`tests/test_modules.gd`): Modulliste erwartet jetzt zusätzlich `sim.zones` direkt nach `core`; „Zeitmessung je Modul“ erwartet 19 statt 18 Module; „Format 6: Kopf + Abschnitt je Modul …“ erwartet 12 statt 11 Abschnitte und „Abschnitte gehören den Modulen mit Zustand …“ zusätzlich `sim.zones`. Grund: ein neues Modul mit Zustand. **Aussage und Strenge unverändert** (exakter Vergleich der ganzen Liste bzw. der Anzahl).
- **AP10 – Neu:** **Fernsicht** gestreamter Welten (`scripts/world/far_terrain.gd`, `FarTerrain`, M6c): Höhenfeld-Kacheln über die ganze Karte aus `column_top` (ungeladen aus dem Säulenprofil, ohne Laden), Farbe = Oberflächentyp, **ohne Kollision**; Kachel aus, wo die Darstellungs-Chunks fertig sind, und jenseits der Sichtweite (192 m); Neubau geänderter Kacheln mit Budget. **Übersichtskarte** (`scripts/ui/overview_map.gd`, `OverviewMap`, Taste M bzw. Knopf „Karte (M)“, M10b): Spielerwissen mit Biomfarben wie die Vorschau im Neues-Spiel-Dialog, Relief, Wasser, Lebensbaum, Wesen, Kamera; Klick setzt die Kamera; im Entwicklermodus zusätzlich geladene Chunk-Spalten, Sichtbereich, Zone je Wesen und Erkundungswissen des ausgewählten Wesens („ENTWICKLERANSICHT“). **Weltanzeige** (`scripts/ui/world_info.gd`, `WorldInfo`, W16): Weltgröße, Grundfläche, Höhe, Blockgröße im Kartenkopf; geladene Chunk-Spalten, Darstellungs-Chunks, Fernsicht und Zonen in der Leistungsanzeige. Werkzeug `tools/capture_large_world.gd` (Bildschirmfotos), Testschalter `--nur-grosse-welt-szene`. Plan E18.
- **AP10 – Geändert:** `VoxelWorld` legt auf gestreamten Welten mit Szenenbaum die Fernsicht an (`ensure_far`, im Simulationspfad nur bei Bedarf), markiert sie bei Geländeänderungen (`_mark_dirty_around`) und führt sie je Bild nach; neu `chunk_built`. `LivingWorld`: auf gestreamten Welten Kamera-Sichtweite = Fernsicht + 60 m, Zoom bis 120 m (`LabCamera.max_distance`, Vorgabe weiter 60 m) und Tiefendunst; „Lichtung“ unverändert. Leistungsanzeige um eine Zeile „Welt: …“ ergänzt. `WorldAccess` um `column_chunk_count`, `storage_chunk_dims`, `is_column_loaded`, `landscape_plan`, `water_level_cells` und `view_stats` ergänzt (Übersichtskarte und Anzeigen lesen die Welt nur darüber; die Prüfung „Kein Skript außerhalb der Welt-Schicht … greift direkt auf VoxelData zu“ bleibt unverändert und grün). Keine Definitionen geändert.
- **AP10 – Tests:** 17 neue Prüfungen (`TestWorldLarge._t18_surface_far`), 8 neue Szenenprüfungen (`_scene_tests_large_world`, Spielszene auf „Weite Landschaft“). Keine Prüfung geändert.
- **AP11 – Neu:** **Messszene „Leistungsprobe“** (`scripts/debug/benchmark_scene.gd`, `BenchmarkScene`, M12): Startbildschirm → „Leistungsprobe (Messszene)“ → Messreihe (Standardmessung, Blockgrößenvergleich, nur Standardkarte, große Messvorlagen). Je Profil ein neues Spiel in der echten Spielszene (`LivingWorld`, Modus `messung`, Speichern aus), feste Kamerafahrt (Start, Flug über die Karte, Übersicht), Bildsynchronisation während der Messung aus; Bericht `user://benchmark_report.txt` mit Hardware, Weltgröße, Sichtweite, Chunks, Bildzeiten, Grafikkarte und Zeichnen getrennt von der Simulation (A7), Speicher, Netz- und Kollisionsdauer (W17), Vergleichstabelle 0,50/0,25 m. `MapTemplate.with_cell_size` (dieselbe Vorlage mit anderer Blockgröße, nur im Speicher, nur `landschaft_v1`). Messwerkzeug `tools/measure_block_size.gd` (Blockgrößenvergleich und Messvorlagen ohne Grafikkarte). Entscheidung E19: 0,50 m bleibt Standard, 0,25 m experimentell (`docs/world_expansion.md` Abschnitt 20).
- **AP11 – Geändert:** Die **Wasseroberfläche** ist in Kacheln zu 32 × 32 Spalten geteilt (`VoxelWorld._redraw_water`, `water_changed_cols`, `water_triangles`); neu gezeichnet werden nur Kacheln mit sichtbar geänderten Spalten statt der ganzen Karte (Standardkarte vorher 30 ms alle 0,2 s, E20). `WaterModule` meldet dazu nach jedem Schritt die bewegten Spalten (nur mit Darstellung) statt `water_changed()`; `water_changed()` zeichnet weiter alles neu. Reine Darstellung: Wassermengen, Simulationspfad und Prüfsummen „Lichtung“ unverändert. `LivingWorld.do_save` speichert in der Messszene nicht.
- **AP11 – Tests:** 10 neue Prüfungen (`TestWorldLarge._t19_block_size`), 7 neue Szenenprüfungen (`_scene_tests_benchmark`, einzeln mit `--nur-messszene`). Keine Prüfung geändert.
- **AP12a – Neu:** **10-Minuten-Lauf mit 50 Wesen auf der Standardkarte** (`TestWorldLarge._t20_long_run_large`, A6/A11; mit `--quick` 60 s): Bilanz und Prüfungen jede Minute, alle Wesen und Nahrungsquellen bleiben, keine feststeckenden Handlungen oder Fehlschlag-Schleifen, begrenztes Wachstum, Wesen in der Karte und nie im Boden, Wesen essen, wandern und erkunden, keine Einbahn-Fallen, Wasser erhalten, Takt Ø/99 %/längster im Bericht. Werkzeug `tools/probe_traps.gd` (Einbahn-Fallen je Kartenvorlage zählen). `run_world_tests.gd` kennt `--quick`.
- **AP12a – Geändert (Fehler behoben):** Der 10-Minuten-Lauf fand eine **Fehlschlag-Schleife** (ein Wesen 126 × „unreachable“ in 23 s): Bachbetten von `landschaft_v1` hatten 1 m hohe senkrechte Wände – Wesen durften 2 Zellen hinab, aber nur 1 hinauf; sobald das Bachwasser abgeflossen war, liefen sie hinein und kamen nie heraus (157 Fallenspalten auf der Standardkarte). (1) **Bachböschung** (Plan E21): neben dem Bachbett wird das Gelände um höchstens eine Zelle abgesenkt und läuft bis `stream_width × stream_bank_factor` (4) sanft aus; Bachbett, Wasser und Lage der Bäche unverändert. `landschaft_v1` bleibt Version 1 (nie ausgeliefert, E10). (2) **Abstieg ≤ Aufstieg auf großen Karten** (E22): Bei hierarchischer Suche planen Wesen keinen Abstieg, den sie nicht wieder hinaufkommen (`navigation.hierarchical.symmetric_drop`, Vorgabe an; alle Körpergrößenklassen); Lichtung unverändert (Prüfsummen E3 gleich). Ergebnis: 0 Fallen auf der Standardkarte, Waldtal und Seenland nach 40 s, 6 Spalten (Diagonalecken) im Hügelland.
- **AP12a – Geändert:** `TestWorldLarge.run_all` hat den zusätzlichen Parameter `p_long_run_s` (Vorgabe 600 s); `tests/run_tests.gd` übergibt dieselbe Dauer wie dem Dauerlauf der Lichtung (`--quick` 60 s). Der vollständige Testlauf dauert dadurch ≈ 5 Minuten länger.
- **Entfernt:** nichts.

## Dauerlauf und Plan Alpha 1.2 (keine neue Version, Stand Alpha 1.1)
Entscheidungen D8, D9 und D10 des Nutzers vom 03.12.2026 (Wortlaut: `docs/ROADMAP_ALPHA.md` Abschnitt 1). Zielversion des Dauerlaufs ist Alpha 1.2; danach hält er an (D10).
- **Neu:**
  - `docs/AUTOLAUF.md` – Dauerlauf: Eine geplante Aufgabe startet stündlich einen Lauf; ein Arbeitspaket je Lauf auf `wip/alpha-1.N`; Lieferbedingungen für die automatische Übernahme nach `main` und `version/alpha-1.N`; verbindliche Versionsnamen 1.2–1.21; wann ein Lauf fragt; was ein Lauf nie tut.
  - `tools/autolauf_sperre.sh` – Sperre über den dauerhaften Zweig `autolauf/sperre` (Zustand im Betreff der Spitze, nur Fast-Forward-Pushes, weil Löschen und Force-Push in der Arbeitsumgebung gesperrt sind). Getestet am 03.12.2026: Ein zweiter Lauf wird abgewiesen, eine fremde Sperre wird nicht freigegeben, eine abgelaufene Sperre wird übernommen.
  - `tools/autolauf_einrichten.sh` – Godot 4.7.2 (`godot`) und 4.5 (`godot45`) für einen Lauf laden und verlinken.
  - `docs/plan_alpha_1_2.md` – Bestandsprüfung, Entscheidungen E1–E4, Aufgabenliste mit Nachweis (Muss 1–12, Abnahme, Weltarchitektur-Abschnitte, übernommene Punkte aus 1.1), Arbeitspakete AP0–AP12.
  - `docs/autolauf_protokoll.md` (Verlauf der Läufe), `docs/autolauf_fragen.md` (Fragen an den Nutzer).
- **Geändert (Doku):** Roadmap (D8, D9, Zeile „Dauerlauf“ in Abschnitt 4, Status 1.2 „in Arbeit“, Commit-Nummer 1.1, Änderungsprotokoll); HANDOVER (Stand, Commit-Nummer `33c0765` für alpha-1.1, Dauerlauf, Werkzeuge, Stolperfallen „Git in der Arbeitsumgebung“, offene Punkte); `CLAUDE.md` (Dauerlauf, Sperre prüfen); README (nannte noch „Alpha 1.1“ als nächste Version); Köpfe von `docs/architecture.md` und `docs/implementation_status.md` (standen noch auf 0.6.0 bzw. 0.6.1); `docs/leitlinie.md` (Vermerk: Alpha 1.1 ändert die Leitlinie nicht). Am Spiel (Code, Daten, Szenen, Speicherformat) ist nichts geändert.
- **Ausgangsbasis vor Alpha 1.2 (03.12.2026, unveränderter Stand Alpha 1.1):** Godot 4.7.2 564/564 (459,5 s), Godot 4.5 564/564 (454,0 s), Szenenstarts 8/8, Python-Tests 39/39.
- **Entfernt:** nichts.

## Alpha 1.1 – Fundament: modulare Architektur, Kartenvorlagen, Speicherformat 6
Auftrag: `docs/ROADMAP_ALPHA.md` Abschnitt 6 (Alpha 1.1). Plan, Entscheidungen und **Aufgabenliste mit Nachweis**: `docs/plan_alpha_1_1.md`. Keine neuen Spielinhalte; das Verhalten ist gegenüber v0.6.1 **bitgleich** (Zustandsprüfsummen nach 120 s in Spiel, Testwerkstatt und Testszene Werkzeugkette identisch).
- **Neu – Module:** `SimModule` und `ModuleRegistry` (`scripts/core/`). Die vorhandenen Systeme sind als 16 Module angemeldet (`scripts/modules/`); die Taktreihenfolge ergibt sich aus Abhängigkeiten und entspricht der bisherigen. Zeitmessung je Modul, Messwerte, Prüfung und Speicherabschnitt je Modul. Akteur-Module laufen je Wesen nacheinander (Körper → Wahrnehmung → Entscheidung).
- **Neu – Welt-Schicht:** `WorldAccess` (`ctx.terrain`) als einziger Geländezugriff außerhalb von `scripts/world`; `set_material` als einziger Schreibweg.
- **Neu – Kartenvorlagen:** `data/maps/*.json`, `MapTemplate`. „Lichtung (klein, wie v0.6)“ ist die bisherige Welt (Gelände bitgleich). Neues-Spiel-Dialog mit Kartenwahl und Startwert. Nicht gelistete Prüfkarte 48 × 32 × 80 Zellen als Nachweis, dass keine feste Kartengröße angenommen wird.
- **Neu – Speicherformat 6:** Kopf (`meta`) + Abschnitt je Modul mit eigener Version (`modules`) + Region mit **Chunk-Deltas** gegenüber dem Generator (`regions`, `RegionStore`). Abschnitte werden vor dem Laden geprüft und je Modul angehoben; unbekannte Module, neuere Abschnittsversionen und fehlende Abschnitte werden abgewiesen, ohne etwas teilweise zu laden. **Migration 5 → 6**, getestet mit drei echten v0.6.1-Spielständen (vor jeder Änderung erzeugt), darunter die Testszene Werkzeugkette mitten in einer Kette.
- **Neu – Zufallsströme je Modul:** `RngStreams` (Weltstartwert + Strom-ID), im Spielstand gespeichert.
- **Neu – Vermessung:** `tools/benchmark_world.gd` (Bericht `user://benchmark_report.txt`), `docs/world_expansion.md` mit Messwerten und Folgerungen für Alpha 1.2; Leistungsanzeige zeigt die Zeit je Modul.
- **Neu – Werkzeuge:** `tools/state_hash.gd` (Vergleichslauf vorher/nachher), `tools/make_work_chain_fixture.gd`, `tools/run_module_tests.gd`.
- **Neu – Versionsschema und Windows:** `config/version="alpha-1.1"`, Startbildschirm „Alpha 1.1“; `export_presets.cfg` (Windows Desktop). Ein Windows-Build wurde erzeugt; **unter Windows nicht gestartet (nicht verifiziert)**.
- **Tests:** `tests/test_modules.gd` (71 neue Prüfungen), 2 neue Szenenprüfungen. Gesamt **564/564** auf Godot 4.7.2 und 4.5 (`docs/test_results.md`).
- **Geändert (mit Grund):**
  - `LifeSimulation.step` ruft das Modulregister statt der fest verdrahteten Folge; `build_world`/`new_game` nehmen eine Kartenvorlage (Vorgabe „lichtung“) und geben bei ungültiger Vorlage einen Fehler zurück. `build_world` gibt jetzt `bool` zurück (vorher nichts).
  - `SaveManager.snapshot` liefert die **flache Sicht** auf das Format-6-Dokument (gleiche Schlüssel wie bisher; `world.terrain_diff` heißt jetzt `world.changed_cells` + `world.chunks`). Die Datei selbst enthält `SaveManager.document`.
  - Definitionsprüfung: Fingerabdruck umfasst `data/maps`; Spielstände mit den Definitionen einer **ausgelieferten Vorversion** werden geladen (`SaveSchema.SHIPPED_DEFINITIONS`), veränderte Definitionen weiter abgewiesen.
  - 4 bestehende Prüfungen an Format 6 angepasst: „Pflichtfeld fehlt“, „Geänderte Excel-Definitionen“ und „Abweichendes Grundgelände“ (`tests/test_life.gd`) verändern jetzt `modules.actors.creatures`, `meta.definitions` bzw. `regions.main.base_hash`; „Migrationsschnittstelle“ erwartet die Stufen 1→…→6; „Terrainänderung übersteht den Zyklus“ liest `changed_cells`. „Ausgelieferte Definitionen v0.6.1“ (`tests/test_mind.gd`) prüft gegen den echten v0.6.1-Spielstand, weil die aktuellen Definitionen neuer sind. Aussage und Strenge der Prüfungen sind unverändert.
  - Startbildschirm: „Neues Spiel“ öffnet den Dialog statt sofort zu starten; Untertitel beginnt mit „Alpha 1.N“.
- **Entfernt:** private Hilfsfunktionen `SaveManager._rng`, `_set_rng`, `_sorted` – ersetzt durch die öffentlichen `rng_to_dict`, `rng_from_dict`, `sorted_keys` (die Module brauchen sie). Konstante `SaveManager.HISTORY_TAIL` bleibt, zusätzlich `ActionsModule.HISTORY_TAIL`. Sonst nichts; Versionsvergleich: `reports/versionsvergleiche/versionsvergleich_v0.6.1_zu_alpha-1.1.md`.
- **Abweichungen vom Plan (Roadmap-Änderungsprotokoll):** Spielstand als eine Datei statt Ordner (bis 1.2); Wasser bleibt in der Welt-Schicht und ist noch kein eigenes Modul; Bildzeiten auf Grafikkarten nicht gemessen (keine Grafikkarte in der Arbeitsumgebung).

## Roadmap Alpha 1.x und Alpha-Plan in der Leitlinie (keine neue Version, Stand 0.6.1)
- **Neu:** `docs/ROADMAP_ALPHA.md` – verbindlicher Plan nach den Entscheidungen des Nutzers vom 25.11.2026 (D1–D6, Wortlaut und Auslegung): Versionsschema **Alpha 1.N** (Zweige `version/alpha-1.N`), Reihenfolge und Zuschnitt **Alpha 1.1–1.16** im Detail (Ziel, Quellen, Muss, Nicht, Abnahme, Leitlinien-Wirkung) und **1.17–1.21** als Ausblick, Zielarchitektur für Modularisierung und große Welten (Modulvertrag, Weltkarte → Region → Chunk, Streaming, Simulationszonen, Navigation, Speicherformat 6, Leistungsziele), „lebendige Welt“ (Problemlöse-Schleife, eigene Erfindungen, Leitlinie als Chronik und Ideenkatalog ohne Freischaltung), Risiken und Änderungsprotokoll.
- **Leitlinien-Excel erweitert:** Alpha-Plan je Verfahren und Material (`ALPHA_VERSIONEN`, `ALPHA_PLAN_VERFAHREN`, `ALPHA_PLAN_MATERIALIEN` in `tools/leitlinie/vokabular.py`); je Erfindung „geplant möglich ab (Alpha-Plan)“ (neue Spalte O im Blatt „Erfindungen“, Hilfsspalte Y „Alpha-Rang“); neue Blätter **„Alpha-Plan“** (je Version: Inhalt, neue Grundlagen, Erfindungen ab dieser Version, kumuliert, Beispiele) und **„Alpha-Zeitalter“** (Matrix Zeitalter × Version, farbig). Ergebnis: nach Alpha 1.16 989 (36,9 %), nach 1.21 1.248 (46,6 %) der 2.680 Erfindungen physikalisch möglich. 7.779 Formeln, mit LibreOffice nachgerechnet: 0 Fehler, Werte gleich der Python-Zählung.
- **Geändert (Leitlinien-Excel, mit Grund):** Im Blatt „Erfindungen“ rücken die Spalten ab „Heute im Testbereich vorführbar“ um eine Stelle nach rechts (neue Spalte O); alle Formeln wurden angepasst. Das ist eine erzeugte Datei, Quelle bleiben die Textdateien.
- **Tests:** `tools/tests/test_leitlinie.py` + 1 Test „Alpha-Plan“ (alle Prompt-Codes eingeplant, nur Sprengen „nie“, Stichproben, Rang je Erfindung) und erweiterte Excel-Prüfung (neue Blätter und Spalten) – Python **39/39**.
- **Geändert (Doku):** `CLAUDE.md` (Roadmap lesen), `docs/HANDOVER.md` (Roadmap-Hinweis, Stand-Tabelle mit Zuordnung Prompt → Alpha-Version, Versionsschema, Ablauf Schritte 4a/5/6, offene Punkte: nächster Schritt Alpha 1.1, Entscheidungen D1–D6), `README.md`, `docs/leitlinie.md`, `docs/test_results.md`, `design/leitlinie/README.md`. Am Spiel (Code, Daten, Szenen, Speicherformat) ist nichts geändert.
- **Nachtrag 28.11.2026:** Neuer Chat etwa alle 3 Versionen (Entscheidung D7, Gruppen in Roadmap Abschnitt 4); Pflicht-Aufgabenliste mit Nachweis je Version in `docs/plan_alpha_1_N.md` (Roadmap Abschnitt 4, HANDOVER Abschnitt 5).
- **Entfernt:** nichts.

## Leitlinien-Excel „Steinzeit → Zukunft“ (keine neue Version, Stand 0.6.1)
- **Neu:** `design/Leitlinie_Steinzeit_bis_Zukunft.xlsx` – 24 Zeitalter (Namen wie in `Erfindungen_Echt_nach_Kategorien.xlsx`), **2.680 Erfindungen** (je Zeitalter 54–192), je Erfindung Materialien → Verfahren → Energie/Temperatur → Funktion, Vorläufer, Spielstand (A, WA, P7–P12, Lücke), „im normalen Spiel möglich ab“, Testbereich, was fehlt, Stand (historisch/in Entwicklung/spekulativ). Kein Technologiebaum, keine Boni; die Excel wird nicht ins Spiel importiert.
- Blätter: Anleitung (Kennzahlen als Formeln), Zeitalter (mit Diagramm), Erfindungen (Filter, Farben, Auswahllisten), Zwischenschritte (gebündelte Lücken, Diagramm, **Auswahl zum Ausprobieren**), Lücken, Prompt-Abgleich, Verfahren, Materialien, Katalogabgleich (echte Namen der alten Excel → Leitlinie). 7.157 Formeln, nachgerechnet mit LibreOffice: 0 Fehler, alle Werte gleich der Python-Zählung.
- Quellen `design/leitlinie/zeitalter_01.txt` … `24.txt` (+ `README.md`), Werkzeug `tools/build_leitlinie.py` mit `tools/leitlinie/` (Vokabular mit Physik und Spielstand je Verfahren/Material, Prüfungen, Katalogzuordnung), Doku `docs/leitlinie.md`.
- **Tests:** `tools/tests/test_leitlinie.py` (15 neue Python-Tests: Anzahl je Zeitalter, eindeutige Namen, Vorläufer, keine Boni, Spielstand-Stichproben, Testbereich nur mit Testofen, Zeitalter 24 spekulativ, Sprengstoffe ohne Stoffangaben, keine Massenvernichtungswaffen, jede Lücke in genau einem Zwischenschritt, Entwicklungslinie Steinhammer → Schmelzen → Legieren → Bronzepickel, Excel-Aufbau und Formeln).
- **Geändert:** `docs/HANDOVER.md` (Stand-Tabelle, Befehl, Schritt 4a „Leitlinie nachziehen“, offene Punkte), `README.md`, `docs/test_results.md`, `docs/plan_prompt_06b.md` (Abschnitt 8: Verweis), `docs/inventions_catalog.md` (Verweis). Am Spiel (Code, Daten, Szenen, Speicherformat) ist **nichts** geändert; die Original-Excel-Dateien sind unverändert.
- **Entfernt:** nichts.

## 0.6.1-prototype – Prompt 6B (Excel-Abgleich, Arbeitsanimationen, Werkzeug- und Materialkette)
- **Bestandsprüfung vor der Umsetzung** (aus Code und Tests, nicht aus der Doku): `docs/plan_prompt_06b.md` Abschnitt 3, `docs/implementation_status.md`. Ausgangsbasis v0.6.0: 432/432 auf Godot 4.7.2 und 4.5. Prüflinge Format 4 vor jeder Codeänderung erzeugt (`tests/fixtures/save_v4_prompt06*.json`, `tools/make_workshop_fixture.gd`).
- **Werkzeug- und Materialkette** (`scripts/technology/work_chain.gd`, `work_system.gd`; `docs/work_chains.md`):
  - Hammer aus vorhandenem Holzstiel, Steinkopf und Fasern binden (Teile werden erst hingetragen) → genau dieser Hammer (eigene ID) wird aufgenommen → Stein zerschlagen bzw. Kupfer verformen → tatsächliche Bruchstücke sammeln → tragen → **lagern**, **verbauen** oder im **Testofen schmelzen und gießen**.
  - Jeder Schritt ist eine normale Handlung über den `ActionExecutor`; zustandsbasiert (kein doppelter Schritt nach Unterbrechung oder Laden); Umplanen (weiteren Stein zerschlagen, anderer Zugang), nachvollziehbarer Abbruch mit Grund.
  - Aus eigenem Bedarf und eigenem Wissen (`DecisionSystem`-Optionen `work:start/continue/model`); Hunger und andere Ziele pausieren; wer schon selbst erfolgreich gebaut hat, beginnt eher eine eigene Steinreihe (Kompetenzerleben).
  - Nach Kettenende wird getragenes Material abgelegt.
- **Lager und Baustelle** (`scripts/settlement/`): reale Lagerplätze (Kapazität Masse/Volumen, Platzraster, Temperaturgrenze); Baustelle mit Bauplan „Steinreihe“ (3 Plätze) und messbarer Funktion. Einfaches Einzelbauwerk – gemeinsames Siedlungsbauen ist **nicht** umgesetzt (Prompt 9).
- **3 neue Handlungen:** `deposit_in_storage`, `place_building_part`, `put_into_container`.
- **Arbeitsanimationen** (`scripts/animation/work_pose.gd`, `creature_animator.gd`; `docs/animations.md`): `walk_short`, `carry`, `carry_two`, `put_down(_two)`, `place(_two)`, `strike` (Ausholen → Kontakt → Rückkehr), `assemble`, `assemble_one`, `operate_heater`, `pour`; `dig`/`compact` vorbereitet, abgewiesen. Phasen kommen aus der Handlung (`a.state.anim`), die Animation liest nur; Gelenkwinkel aus Körperproportionen und Werkzeuglänge (gleiche Geometrie wie der Standpunkt der Handlung), Rumpfneigung mit Gegensteuern der Beine, Hocke über die Knie, Griffwinkel 45°, weiches Zurückblenden nach Abbruch, Vorführung im Kreaturen-Werkzeug.
- **Schlag synchronisiert:** Anlauf zum Standpunkt, an dem der Werkzeugkopf das Ziel trifft; genau ein Kontakt (= ein Schaden) je Schlag; gemessen ≈ 2 cm Abstand zwischen sichtbarem Hammerkopf und Ziel. Während der Arbeit kein Fußgleiten.
- **Gehaltene Gegenstände am Griffpunkt** der animierten Hand (zweihändig mittig zwischen den Händen); Lager (Bodenrahmen, Belegung) und Baustellen (Platzmarken) sichtbar; Arbeitsanzeige über dem Wesen (schwebende Beschriftungen mit fester Bildschirmgröße).
- **Hände:** Tragen mit zwei Händen für zu schwere oder zu breite Stücke (`check_carry`, `carry_two_max_width_m`); ohne zweite Hand nachvollziehbar abgelehnt; einarmige Variante beim Verbinden (Dauer ×1,8, Passung ×0,8); verliert die haltende Hand ihre Greiffähigkeit, wird abgelegt.
- **Schmelzen ist keine Recyclingaktion:** `melt_support` weist Stein, brennbares Holz/Fasern und unverträgliche Behälter ab; gleichartige vollständig flüssige Stücke vereinigen sich vor dem Gießen (`merge_melts`, Masse und Energie exakt). Bruchstücke übertragen Testausrüstungs-Kennzeichen, Behälter und Verlauf.
- **Testszene Werkzeugkette** (Startbildschirm, `scripts/lab/work_chain_scene.gd`): ein Testwesen, Material, Lager, Baustelle, Testofen; drei Ketten und sieben Fehlerfälle per Knopf (kurze Beschriftung, ausführlicher Hinweis beim Darüberfahren); eigener Spielstand `user://saves/werkzeugkette.json`; Wesenfenster-Abschnitt **ARBEIT** (Ziel, Handlung, Werkzeug-ID, Zielobjekt, getragene/transportierte Masse, Fortschritt, Abbruch-/Pausegrund); Zielobjekte zeigen jetzt auch Gegenstände, Lager und Bauwerke.
- **Ollama:** Anfrageart `work` nach einer gescheiterten eigenen Kette (`data/ai/work_schema.json`, `data/ai/prompts/work_system.txt`, `ResponseValidator.validate_work`, SIMULIERTER Testdienst). Ergebnis nur geprüfter Vorschlag als Option; Ausführung nur über Handlungen. Echte Verbindung **nicht verifiziert**.
- **Excel-Abgleich:**
  - Importkonfiguration `design/import_config/datenbasis_korrekturen.json` (vom Importer gelesen, im Bericht und am Eintrag gekennzeichnet): Kupfer-Voxeltyp → MAT111, Wasser-Voxeltyp → MAT206, MAT_Erde/Gras/Holz → Physikmaterial; Projektentscheidungen Voxelgröße (überstimmt), Fortpflanzung (nicht übernommen), Setzling-Ernährung (dokumentiert, nicht aktiviert). Ergebnis: 1 statt 4 abgewiesene Zeilen.
  - Erfindungskatalog aus `design/Erfindungen_Echt_nach_Kategorien.xlsx` (`tools/import_inventions_real.py`): 5.862 Zeilen → 2.785 Einträge, nur gleicher Name + gleiche Kategorie zusammengefasst, Herkunft je Zeile, Stufe nur Metadatum, Effekte nie angewendet, kein Startwissen. Bericht `reports/inventions_real_import_report.md`.
  - Strukturierte Definitionen der tatsächlich umgesetzten Verfahren: `data/config/inventions_activated.json` (8 Verfahren + 2 vorbereitete) mit Konsistenztest.
  - Statusnotizen der Excel-Einträge neu importiert (sie stammten noch aus Prompt 5).
- **Speicherformat 5** (Lager, Bauwerke, Arbeitsketten, Haltemodus); Migration 4→5 mit beiden echten v0.6.0-Prüflingen getestet; Stufe 3→4 prüft die aktuellen Definitionen nicht mehr; laufende Arbeitsketten werden nach dem Laden fortgesetzt.
- **Tests:** `tests/test_work_chain.gd` (`tools/run_work_tests.gd`), Szenentest Testszene Werkzeugkette (`--nur-werkzeugkette-szene`), Python-Tests für Katalog und Importkonfiguration (`tools/tests/test_import_inventions_real.py`); Werkzeuge `tools/probe_work_chain.gd`, `tools/capture_work_chain.gd` (15 Bildschirmfotos der drei Ketten, 10 davon in `docs/screenshots/screenshot_werkzeugkette_*.png`).
- **Geändert (Prüfungen, vom Versionsvergleich als „entfernt“ gemeldet, weil der Text sich ändert):**
  - „Werkstatt-Szene: Verbund … in der Hand gehalten“ heißt jetzt „… am Griffpunkt der Hand gehalten“ und ist strenger: Das Modell muss am Griffrahmen der animierten Hand sitzen, nicht nur an der festen Simulationsposition.
  - „Migrationsschnittstelle: … nur die tatsächlich vorhandenen Stufen 1→2→3→4“ heißt jetzt „… 1→2→3→4→5“ und erwartet die Stufen 1, 2, 3, 4 (neue Migration 4→5 für Format 5).
- **Geändert (Prüfung mit gleichem Text, anderer Nachweis):** „Migration: ausgelieferte Definitionen v0.6.0 entsprechen dem eingetragenen Fingerabdruck“ vergleicht jetzt den Fingerabdruck im **echten v0.6.0-Spielstand** (`tests/fixtures/save_v4_prompt06.json`) mit `V4_SHIPPED_DEFINITIONS`, weil die aktuellen Definitionen seit dem Neuimport die von v0.6.1 sind. Neu dazu: „… v0.6.1 entsprechen dem eingetragenen Fingerabdruck“ (aktuelle Definitionen = `V5_SHIPPED_DEFINITIONS`).
- **Geändert (sonst):**
  - `WorkPose`-Kontaktposen suchen jetzt auch angehobene oder hängende Arme. Damit sind Ziele von Bodenhöhe bis 0,2 m erreichbar.
  - Excel-Importbericht und erzeugte Definitionen neu geschrieben (neuer Fingerabdruck `V5_SHIPPED_DEFINITIONS`).
  - Konfiguration (nur Ergänzungen): `data/config/technology.json` neue Abschnitte `motion` (u. a. Standtoleranz 0,02 m), `storage`, `structures`, `containers`, `work` (alle Werte als Spielparameter dokumentiert) und neuer Schlüssel `hands.carry_two_max_width_m` 0,4 m; `data/config/mind.json` neuer Schlüssel `ai_triggers.priority.work` 2.
  - `tools/scene_smoke.gd` startet zusätzlich die Testszene Werkzeugkette (jetzt 8 Starts).
- **Entfernt:** nichts.

## Repository-Umzug (keine neue Version, Stand 0.6.0)
- Projekt ins neue Repository **Docbert12/Pflanzenwesen** übernommen (Zweige `main` und `version/v0.6.0`). Der ältere Verlauf bleibt im alten Repository `Robert-JosepSubiranaSlotos/pflanzenwesen`.
- `docs/HANDOVER.md`: Repository-Adresse, Umzugshinweis, Zeile für Prompt 6B.
- `design/prompts/prompt_06b_zusatz_werkzeug_materialkette.txt`: verbindlicher Zusatz zu Prompt 6B abgelegt (Haupttext folgt).
- Entfernt/Geändert: nichts an Spiel, Daten oder Tests.

## 0.6.0-prototype – Prompt 6 (Experimente, Werkzeugherstellung, praktisches Wissen)
- **Bestandsprüfung** `docs/progress_audit.md`: Funktionen, Dateien, Status, Evidenz und Blocker, aus Code und Testläufen (Ausgangsbasis v0.5.1: 354/354 auf 4.7.2 und 4.5).
- **Gegenstände** (`scripts/technology/`):
  - `MaterialPiece` ist jetzt ein `PhysicalObject` mit Form, Maßen, Wärme, Phase, Verformung, Verschleiß, Träger und Behälter.
  - Verbünde (`Assembly`); `ConstructionSystem` mit Eindeutigkeitsprüfung (`audit`).
  - Halten (`Creature.held_object_id`, getrennt von getragener Nahrung).
- **Werkzeuggebrauch:**
  - Schlagmodell aus Armlänge, Trägheitsmoment, Körperarbeit, Härte, Kopplung, Masse und Verschleiß.
  - Verbrennungen, bilanziert in die Hand; Loslass-Reflex.
  - Funktionale Bewertung ohne Namen, inklusive Haltbarkeit des Kopfes.
- **Verbindungen:**
  - Umwickeln mit Pflanzenfasern (Fasern werden Bauteil, Masse exakt).
  - Belastbarkeit aus Fasermenge, Passung und Geschick.
  - Bruch bei Überlast; Teile bleiben genau einmal erhalten.
  - Feste Testhalterung nur für Testausrüstung.
- **Bearbeiten:** Kupfer kalt verformen (Δε = W/(σ·V), Verfestigung, Risse); spröde Stücke beschädigen und brechen (`MaterialProcessSystem`).
- **Heizen und Gießen:**
  - Extern versorgte Testheizung, Keramiktiegel mit Holzgriff, Gussform.
  - Schmelzen über das vorhandene Phasenmodell.
  - Gießen mit exakter Masse und Energie; Wärmebilanz einschließlich Körper geschlossen.
- **Versuche:**
  - `ExperimentSystem`/`ExperimentRecord`: Simulation und Wahrnehmung getrennt; nur über `ActionExecutor` (neu: `dry_run`).
  - Eigenständig und begrenzt (Neugier, Hunger, Risiko, Zeitbudget, Weg); Abbruch mit Zwischenstand.
  - Kein Technologiebaum.
- **10 Handlungen:** `inspect_object`, `equip_tool`, `strike_target`, `deform_material`, `connect_parts`, `disconnect_parts`, `place_in_heater`, `pour_into_mold`, `demonstrate_procedure`, `practice_procedure`.
- **Praktisches Wissen:**
  - `ProceduralKnowledge`: Stufen gehört < zugesehen < versucht < erfolgreich; Herkunft, unabhängige Ursprünge, Sicherheit, Versionen, Hypothesen.
  - `TeachingSystem`: erklären, Vorführung anbieten, vorführen, zusehen, üben.
  - Gesprächsabsichten `explain_procedure`, `offer_demo`.
  - Kein Wissensübergang beim Tod.
- **Ollama:** Art `experiment` (Schema, Systemanweisung, Kontext aus eigenem Wissen); Prüfung jedes Schritts über `dry_run`. Ergebnis ist nur eine ungeprüfte Hypothese. Echte Verbindung **nicht verifiziert**.
- **Testwerkstatt** (`scripts/lab/test_workshop.gd`, Startbildschirm): 2 Testwesen, Testausrüstung, 6 gezielt auslösbare Versuche, Beobachtungslauf, eigener Spielstand. Im normalen Spiel keine Testausrüstung.
- **Oberfläche und Darstellung:**
  - Versuchs-/Gegenstandsansicht (E) und Wissensansicht (W); Spielerdiagnose getrennt gekennzeichnet.
  - Gegenstände per Klick wählbar.
  - Voxelmodelle der Gegenstände aus den Daten (`ObjectGenerator`).
- **Göttermenü:** Pflanzenfasern; Formen kleiner Block, Stab, Faserbündel.
- **Daten:**
  - Abschnitt `working` in den Materialdateien;
  - neue Materialien `plant_fiber`, `ceramic`;
  - `data/config/technology.json`;
  - `mind.json`: Auslöser `experiment`, Göttermenü-Material `plant_fiber`.
- **Speicherformat 4:** Gegenstände mit Wärme, Verbünde, Heizungen, Wärmekontakte, Versuche, Verfahrenswissen. Migration 3→4, getestet mit echtem v0.5.1-Spielstand `tests/fixtures/save_v3_prompt05.json` (vor jeder Codeänderung erzeugt); Kette 1→2→3→4.
- **Tests:**
  - `tests/test_technology.gd`: Abnahmetests (1)–(15) und Beobachtungslauf.
  - Szenentest Testwerkstatt in `tests/run_tests.gd`.
  - Einzelläufer `tools/run_tech_tests.gd`.
  - `tools/scene_smoke.gd` startet zusätzlich die Testwerkstatt.
  - `tools/check_scripts.gd`: Kompilierprüfung aller Skripte.
  - `tools/make_save_fixture.gd --mit-material`.
- **Entfernt/Geändert (mit Grund):**
  - Test „1 Materialdefinitionen laden …“ (`test_suite.gd`) und „Materialien: Erde …“ (`test_world.gd`): erwartete Materialliste bzw. -anzahl um `ceramic` und `plant_fiber` erweitert (6 → 8), weil die beiden Materialien neu sind. Die Prüfung selbst ist unverändert.
  - Test „Migrationsschnittstelle …“ (`test_life.gd`): umbenannt von „… 1→2→3“ in „… 1→2→3→4“ und erwartet die Stufen [1, 2, 3], weil die Stufe 3→4 neu ist.
  - Test „Migration: ausgelieferte Definitionen v0.5.0 …“ (`test_mind.gd`): umbenannt in „… v0.6.0 …“ und vergleicht mit `V4_SHIPPED_DEFINITIONS`. Die aktuellen Definitionen sind absichtlich nicht mehr die von v0.5.0. Der v0.5.0-Fingerabdruck wird weiter geprüft: durch die Migration des echten v0.5.1-Spielstands (`V3_KNOWN_DEFINITIONS`) und die Kette 2→3.
  - Test „Laden lädt ohne Modell; Spielstand enthält keine Verbindungsdaten/Modellnamen“ (`test_ai.gd`): sucht jetzt die Adressform `:11434` statt der bloßen Ziffernfolge `11434`. Seit Format 4 enthält der Spielstand viele lange Gleitkommazahlen (Wärmeenergien), und eine davon enthielt zufällig „11434“ (z. B. `127.89911434…`). Die Prüfung schlug fehl, obwohl keine Verbindungsdaten gespeichert waren. Ihre Absicht (keine Dienstadresse im Spielstand) bleibt unverändert.
  - `SaveMigrations._migrate_2_to_3` vergleicht nur noch dann mit den aktuellen Definitionen, wenn Format 3 das Endformat ist. Sonst setzt es den v0.5.0-Fingerabdruck für die Folgestufe (wie seit 0.5.0 bei 1→2).
  - `MaterialPiece`: von `RefCounted` auf `PhysicalObject` umgestellt (Wärme, Phase). Bisherige Felder und das Lesen alter Daten bleiben.
  - `DamageSystem._fracture`: Aufteilung in `fragment_shares` herausgelöst, Verhalten unverändert.
  - `pick_up` prüft zusätzlich eine freie Hand; `drop` legt einen gehaltenen Gegenstand ab, wenn keine Nahrung getragen wird.
- **Fehler und Kalibrierung während der Entwicklung (gefunden durch die neuen Tests):**
  - Der Tiegelgriff wurde über die Halterung zu heiß (0,02 W/K; ein 30-cm-Holzstiel leitet nur ≈ 1,6·10⁻⁴ W/K). Jetzt 0,002 W/K, begründet in `technology.json`.
  - Versuche verloren stets gegen „Ruhen“: Im 240-s-Beobachtungslauf gab es keinen eigenen Versuch. Gewicht von 0,32 auf 0,6 gesetzt; Kandidaten bis 20 m mit Wegabzug, damit Wesen nach dem Essen zurückkehren.
  - Endloses Hin- und Herlaufen, wenn Teile weiter auseinanderliegen als die Reichweite: jetzt höchstens 3 Annäherungen je Schritt, dann ein ehrlicher Fehlschlag.
  - Fehlende Versuchszähler nach der Migration lösten Skriptfehler aus; `from_dict` ergänzt jetzt Standardwerte.
  - Im 30-min-Beobachtungslauf scheiterten **alle** eigenen Verbindungsversuche: Die Teile lagen 1,3–2,2 m auseinander. Derselbe Versuch wurde dabei bis zu siebenmal wiederholt.
    - Neu: Vorgang `bring` (aufnehmen → gehen → ablegen, nur über vorhandene Handlungen). Er wird vor dem Verbinden automatisch ergänzt.
    - Neu: Gedächtnis für gescheiterte Versuche (`failed_plan_memory_s`, `failed_plan_novelty_factor`).
    - Danach verbindet das neugierige Testwesen von selbst einen Kopf mit einem Stiel. Das zweite hat davon erfahren und übt das Verfahren danach selbst. Beides ist ein Messwert, keine Pflicht.
  - Gefunden auf Bildschirmfotos (`tools/capture_workshop.gd`):
    - Das Gussstück wurde im Formboden gezeichnet. Inhalte sitzen jetzt auf dem Innenboden (`MaterialPiece.inner_floor_m`).
    - Die Formwand war in der Tiefe zu dick (Wandstärke aus der Breite berechnet).
    - Das Werkstattfeld überdeckte das Wesenfenster; es sitzt jetzt links zwischen Population und Ereignisliste. Die Wissensansicht überdeckte die Ereignisliste und liegt jetzt unten in der Mitte.
- **Werkzeug** `tools/observe_workshop.gd`: Beobachtungslauf der Testwerkstatt ohne Auslöser mit Fehlschlaggründen.

## 0.5.1-prototype – Absicherung der Weiterentwicklung
- **Git-Verlauf** aller ausgelieferten Versionen (v0.1.0–v0.5.0 als Commits mit Tags, unverändert aus den ZIPs übernommen; v0.1.0/v0.2.0 ohne den damaligen Oberordner `pflanzenwesen/`).
- **`docs/HANDOVER.md`** und **`CLAUDE.md`**: Projektgedächtnis unabhängig vom Chatverlauf – Stand je Prompt, feste Regeln, Ablauf, Werkzeuge, Stolperfallen, offene Punkte.
- **`tools/compare_versions.py`** (+ 2 Python-Tests): listet entfernte Dateien, Klassen, Funktionen, Testprüfungen und Konfigurationsschlüssel zwischen zwei Ständen (Ordner, ZIP oder Git-Tag). Berichte der bisherigen Versionssprünge in `reports/versionsvergleiche/`.
- Entfernt/Geändert: nichts am Spiel; nur Versionsnummer.

## 0.5.0-prototype – Prompt 5 (Ollama-Anbindung, Pläne, Gespräche)
- **Ollama-Anbindung** (`scripts/ai/`): Einstellungen (`data/settings/ai.json`, `user://ai_settings.json`, nur lokale Adressen, Schlüssel nur aus Umgebungsvariable), nicht blockierender HTTP-Transport, Client nur mit Abfragen (version/tags/ps/chat), anwendungsweiter Dienst mit Gesundheitsprüfung, Unterbrecher, Ratenbegrenzung und Statistik; Warteschlange mit Priorität, Fairness, Duplikaten, Ablauf, Wiederholung; Sitzungsnummer je Welt.
- **Strukturierte Antworten:** JSON-Schemata (`data/ai/`), Systemanweisungen (`data/ai/prompts/`), 7-stufige Prüfung (`ResponseValidator`).
- **Pläne:** `PlanManager` – Abgleich mit Bedürfnis/Ziel, Option `follow_plan` im einzigen Entscheider, jeder Schritt neu geprüft, kein Ersatzobjekt, gescheiterte Pläne gesperrt; Zielvorschläge über `GoalManager.suggest`; Modelldeutungen nur als Notiz.
- **Gespräche und Hörensagen** (`scripts/social/`): Handlung `talk`, Themen nur aus eigenem Wissen, Vorlagentexte, Hörensagen mit Herkunft/Kette/Vertrauen, Prüfung durch eigene Wahrnehmung (bestätigt, veraltet, Fehler, widersprochen, nicht prüfbar), vorsichtige Vertrauensänderung, Option `check_hint`.
- **Oberfläche:** KI-Panel (K), Gesprächsansicht (C), Wesenfenster-Abschnitte MODELLVORSCHLAG/HÖRENSAGEN, Entscheidungsquelle, Entwicklerknöpfe für gezielte Anfragen.
- **Speicherformat 3** mit Migration 2→3 (getestet mit echtem v0.4.0-Spielstand) und Kette 1→2→3.
- **Tests:** `tests/test_ai.gd` mit SIMULIERTEM Testdienst und lokaler HTTP-Attrappe (`tools/ollama_attrappe.py`); Live-Test für echtes Ollama `tools/ollama_live_test.gd`; Prüfling-Werkzeug `tools/make_save_fixture.gd`.
- **Fehler behoben während der Entwicklung:** HTTP-Antworttext ging verloren (PackedByteArray ist ein Werttyp – nach dem Anhängen zurückschreiben); Lesen vor erneutem `poll()` im Antwortzustand, damit schließende Server nicht als Verbindungsfehler gelten; bereits erfüllte Planschritte blockierten den Plan bis zur nächsten Entscheidung.

## 0.4.0-prototype – Prompt 4 (Geist, Soziales, Göttermenü)
- **Geist je Wesen** (`scripts/mind/`):
  - Persönlichkeit (5 Werte, reproduzierbar, fest);
  - Beobachtungen nur bei tatsächlicher Wahrnehmung;
  - begrenzte Erinnerungen mit Verblassen und ehrlicher Verdichtung;
  - Überzeugungen als Beta-Schätzung mit Vergessen, Konfidenz und Grundhäufigkeit;
  - gerichtete Beziehungen, die Ähnlichkeit nur aus sichtbaren Merkmalen ableiten.
- **Lernen:** `LearningSystem` verarbeitet Beobachtungen und eigene Handlungen. `RewardAssociation` ordnet Eingriffe zeitgewichtet eigenen Handlungen zu; Beobachter bilden eigene Erklärungen.
- **Entscheidungen:** `DecisionSystem` ist der einzige Entscheider und ersetzt `BasicBehavior.decide`.
  - Er protokolliert die Bewertungsbeiträge.
  - Ziele bleiben eine Mindestzeit gebunden, Überleben hat Vorrang.
  - `GoalManager.suggest` ist als Schnittstelle für Ollama vorbereitet.
- **Soziale Handlungen:** `request_food`, `offer_food`, `give_food`, `decline_request` sowie `raise_arms` („Arme heben“, neutral) mit Animation.
- **Göttermenü** (`scripts/god/`, `ui/god_menu.gd`):
  - Nahrung schenken, Material platzieren, Heilen;
  - Ereigniszuordnung als privates Spielerwissen;
  - Vorschau, Positionsprüfung, Bilanz (`god_kg`), Protokoll mit IDs, Leuchtzeichen.
- **Oberfläche:** Das Beobachtungsfenster trennt Weltfakt, Beobachtung, Erinnerung, Vermutung und Entscheidung; dazu kommen eine Vergleichsansicht für zwei Wesen und Symbole bei sozialen Handlungen.
- **Speicherformat 2:** Migration aus Format 1 (v0.3.0) mit Sicherung vor der Migration. Es entstehen keine erfundenen Erinnerungen, und die Persönlichkeit ist reproduzierbar.
- **Testbereich** „Geistlabor“ und `tests/test_mind.gd`: Szenarien A–G über 3 Startwerte, Entscheidungen, Göttermenü, Privatsphäre, Pause, Migration mit echtem v0.3.0-Spielstand.
- **Fehler behoben:**
  - Ein laufendes Aufnehmen überschrieb eine gerade übergebene Portion; jetzt bricht es mit `hands_full` ab.
  - Ein Empfänger, der gerade mit Nahrung beschäftigt ist, nimmt nichts an.
- **Ideenkatalog** aus `Erfindungen_nach_Kategorien_und_Stufen.xlsx`: `tools/import_inventions.py`, nichts aktiv.
- **Prompt 11** unter `design/prompts/` aufbewahrt.

## 0.3.0-prototype – Prompt 3 (erste Lebenssimulation)
- **Handlungssystem** (`scripts/actions/`):
  - Handlungen move_to, pick_up, eat, drop und wait mit den Zuständen geplant, laufend, erfolgreich, fehlgeschlagen und abgebrochen.
  - Prüfung beim Start und in jedem Schritt.
  - Reservierungen mit atomarer Entnahme; Freigabe bei Abbruch, Tod, Zeitlimit, Zielverlust und Ablauf.
  - Strukturierte Ergebnisse für spätere Lernsysteme und Ollama.
- **Körper und Biologie:**
  - Fähigkeiten aus der Funktion der Körperteile; Gesundheit mit Teilschaden, Teilverlust und Tod.
  - Stoffwechsel mit Energie- und Nährstoffbilanz inklusive Abfall.
  - Photosynthese aus Blattfläche, Licht, Verschattung und Blattzustand.
  - Alle Werte sind Spielbiologie in `data/config/life.json`.
- **Nahrung:** endliche Quellen aus Excel N001 (Beeren) und N002 (Pilz), Restmenge sichtbar. Nachfüllen gibt es nur als sichtbare Testoption.
- **Wahrnehmung und Verhalten:**
  - Wahrnehmung mit Radius, Sichtprüfung und Merkliste.
  - Zustandsverhalten mit Hysterese, Verwerfen unerreichbarer Ziele und begrenztem Erkunden.
- **Navigation:**
  - Spaltenraster-A* mit Stufen, spaltenweiser Aktualisierung und begrenzter Suche bzw. Neuplanung.
  - Kinematische Bewegung mit Voxelprüfung und Ausweichen.
- **Lebenswelt** (`scenes/living_world.tscn`):
  - genau 50 Wesen mit reproduzierbaren Körpern und gültigen Startpositionen;
  - Animation an Handlungen gekoppelt; Tag und Nacht;
  - Beobachtungsfenster, Populationsanzeige, Ereignisanzeige, Leistungsanzeige;
  - Pause; Entwicklermodus.
- **Speichern und Laden** (`scripts/persistence/`):
  - Speicherort `user://saves/`; Schreiben über eine Temp-Datei, die vorherige Speicherung bleibt als Sicherung.
  - SHA-256-Prüfsumme und Formatversion mit Migrationsschnittstelle (leer).
  - Fingerabdruck der Definitionen, Ladeverhalten je Handlung, keine Offline-Zeit.
- **Menü:** „Neues Spiel“ und „Fortsetzen / Laden“ (ggf. „Sicherung laden“); die drei Vorschaubereiche bleiben.
- **Anpassungen am Bestand:**
  - `WorldObjects` aus der Weltvorschau herausgelöst.
  - `EntityRegistry.ensure_next_id/next_id` ergänzt.
  - Ereignisprotokoll auf 1000 Einträge erweitert.
  - `implementation_status.json` aktualisiert und Import neu geschrieben (Excel unverändert).
- **Tests:** 249 Godot-Prüfungen, darunter alle 15 Punkte des Auftrags und ein 10-Minuten-Dauerlauf mit 50 Wesen; geprüft mit Godot 4.7.2 und 4.5.

## 0.2.0-prototype – Prompt 2 (Schritte 3 + 4)
- **Excel-Import:** `tools/import_definitions.py` (Python/openpyxl, nur lesend), 21 Blätter → `data/generated/excel/`; Prüfung von IDs, Zahlen, Verweisen, Zusammensetzungen; stabile IDs; Diff vor dem Schreiben; Bericht `reports/import_report.md`; 10 Python-Tests. Ergebnis: 4 abgewiesene Zeilen, 321 Warnungen (siehe `docs/excel_mapping.md`).
- **Trennung** von erzeugten (`data/generated/`) und handgeschriebenen (`data/config/`) Daten; Spielstatus nur aus `implementation_status.json`.
- **Neues Physikmaterial** Erde (`soil`) mit Quelle.
- **Voxelwelt:** 64×32×64 Zellen à 0,5 m, 16 Chunks; Außenflächen-Netz + passende Kollision je Chunk; Bearbeitung (Auswählen/Hinzufügen/Entfernen/Material/Zurücksetzen); vereinfachte Abstützung mit Bruchstücken (Massenbilanz); mengenbasiertes Wasser-Höhenmodell.
- **Lebensbaum** (KR001, 8 m) mit Wurzeln und Wurzelbeet; **Pflanzen** Beerenstrauch, Grasbüschel, Farn; **Pilze** rot und braun.
- **Pflanzenwesen** (KR002): Körperplan mit Validierung, gekoppelte Variation, Voxel-Darstellung mit Gesicht, getrennte Kollisionsformen, Unterarm entfernen, Holz-/Kupferprothese, Blätter ±, Animationen Ruhe/Gehen/Greifen/Zum Mund mit Ersatzverhalten, Speichern/Laden.
- **Kreaturenvorschau** mit 10er- und 50er-Ansicht inkl. Leistungsmessung; **Startbildschirm** mit drei Bereichen.
- Anpassung Kern: nicht-physikalische Entitäten im gemeinsamen Register (`Simulation.add_entity`).
- 165 Godot-Tests (Physik, Welt, Wesen, Szenen), geprüft mit Godot 4.7.2 und 4.5.

## 0.1.0-prototype – Schritt 1 + 2
- Projektgrundlage: Simulation mit fester Initialisierungsreihenfolge, Simulationsuhr (Pause, keine Zeitbeschleunigung), Objektregister mit eindeutigen IDs, begrenztes Ereignisprotokoll, serialisierbarer Weltzustand.
- Einstellungen `data/settings/simulation.json` (Schema 1, Startwert 12345, initial_population 50 – nur Einstellung).
- Fünf Materialdefinitionen mit Herkunftskennzeichnung (Referenz / Annahme / abgeleitet / Spielparameter / nicht anwendbar) und Quellen; Validierung mit verständlichen Fehlermeldungen.
- Enthalpiebasiertes Wärmemodell: Heizung, Kühlung, Umgebungsreservoir, explizite Kontakte (exakte Zwei-Körper-Lösung + Überschwingschutz).
- Schmelzen/Erstarren mit latenter Wärme (vorgeführt an Kupfer; Wasser-Gefrieren im selben Modell).
- Spielmodell für Beschädigung, Bruch in wenige Fragmente, Teilen und Zusammenführen mit Massen- und Energieerhaltung.
- Interaktives 3D-Physiklabor mit vier Stationen, Orbitkamera, Auswahl, Falschfarbe, Ereignisanzeige.
- 90 automatisierte Tests (Logik + Szene), geprüft mit Godot 4.7.2 und 4.5.
