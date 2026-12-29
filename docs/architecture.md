# Architektur (Stand Alpha 1.2; Grundaufbau seit 0.6.0-prototype)

> **Zielarchitektur ab Alpha 1.1** (Modulvertrag, Weltkarte → Region → Chunk, Streaming, Simulationszonen, Speicherformat 6): `docs/ROADMAP_ALPHA.md` Abschnitt 8. Dieses Dokument beschreibt den Ist-Stand und wird mit jeder Alpha-Version nachgezogen.

## Grundsätze
1. **Eine Quelle der Wahrheit je Größe.** Physikalische Materialeigenschaften kommen ausschließlich aus `data/materials/*.json` (MaterialRegistry). Die Excel-Materialien sind Designdaten und haben keine eigene Physik.
2. **Simulationsdaten, Darstellung, Kollision und Animation sind getrennt.**
3. **Erzeugte und handgeschriebene Daten sind getrennt:** `data/generated/excel/` (nur Importer) vs. `data/config/` und `data/materials/` (nur von Hand).
4. **Ein Excel-Eintrag aktiviert nichts.** Spielstatus steht in `data/config/implementation_status.json`.

| Größe | Quelle der Wahrheit | Darstellung | Kollision |
|---|---|---|---|
| Laborproben: Masse, Energie | `PhysicalObject` | `PhysicalBody` (Würfel/Schmelze) | Godot-RigidBody |
| Terrain | `VoxelData` (Byte je Zelle; seit Alpha 1.2 in Speicher-Chunks 16³: homogen oder dicht, kompakt als Lauflängen) | `VoxelChunk` (ein Netz je Chunk) | `ChunkCollision` (konkave Form aus denselben Dreiecken) |
| Wasser | `WaterSystem` (m³ je Spalte) | Wassernetz in `VoxelWorld` | keine |
| Bruchstücke | `PhysicalObject` je Material + entfernte Terrainzellen | Netz aus dem Teilgitter | konvexe Hülle (Näherung) |
| Lebensbaum, Pflanzen | `VoxelModel` + `PhysicalObject` je Material | ein Netz je Objekt | konkav aus Holzflächen (Baum), Busch/Pilz konkav, Gras/Farn keine |
| Wesen | `BodyPlan` | `CreatureView` (Gelenk + Netz je Teil) | `Area3D` + Quader je Teil |
| Animation | `CreatureAnimator` (bewegt nur vorhandene Gelenke) | – | – |
| Lebendes Wesen | `Creature` (Körperplan, Gesundheit, Stoffwechsel, Wahrnehmung, Verhalten) | `CreatureView` in `LivingWorld` | keine Godot-Physik; kinematisch über Spaltenraster (`Locomotion`) |
| Nahrung | `FoodSource` (Restmenge), `FoodItem` (Portion), `ResourceLedger` | Pflanzenmodell skaliert mit Restmenge; Kugel je Portion | – |
| Handlung | `GameAction` im `ActionExecutor` | Animation je Handlungstyp | – |
| Licht | `DayNightSystem` (aus Simulationszeit) | Sonne/Umgebung in `LivingWorld` | – |

## Ordner
```
scenes/main.tscn                       Startbildschirm
scenes/tests/physics_lab.tscn          Physiklabor (Prompt 1)
scenes/world_preview.tscn              Weltvorschau
scenes/tools/creature_preview.tscn     Kreaturenvorschau
scenes/living_world.tscn               Lebenssimulation (Neues Spiel / Laden)
scripts/core/                          Simulation, Uhr, Register, Ereignisse, Weltzustand, JSON
scripts/materials/                     MaterialDefinition, MaterialRegistry
scripts/physics/                       PhysicalObject, Wärme, Phasen, Schaden, Laboroperationen
scripts/lab/                           Laboraufbau
scripts/data/definition_db.gd          lädt data/generated/excel + data/config
scripts/world/                         voxel_palette, voxel_data, voxel_chunk, world_generator,
                                       chunk_collision, support_system, water_system, voxel_world, world_preview,
                                       world_objects (Baum/Pflanzen, gemeinsam für Vorschau und Spiel),
                                       life_context, life_simulation, living_world, population_spawner,
                                       navigation_service, day_night_system
scripts/rendering/                     voxel_mesher (Flächen + Kollisionsdreiecke), material_visuals
scripts/generation/                    voxel_model, tree_generator, plant_generator, creature_generator, creature_view
scripts/biology/                       body_plan, body_capabilities, health, metabolism, photosynthesis
scripts/actions/                       Handlungssystem (Definition, Validator, Executor, Ergebnis, Implementierungen)
scripts/agents/                        creature, perception, basic_behavior, locomotion
scripts/ecology/                       food_source, food_item, resource_ledger
scripts/persistence/                   save_manager, save_schema, save_migrations
scripts/debug/performance_monitor.gd   Leistungsanzeige
scripts/animation/creature_animator.gd Animationen
scripts/tools/creature_preview.gd      Kreaturenvorschau
scripts/ui/                            Kamera, Labor-UI, Startbildschirm, Nav-Hilfen,
                                       creature_inspector, population_panel, event_viewer
data/materials/                        Physikmaterialien (6, handgeschrieben, mit Quellen)
data/config/                           handgeschriebene Konfiguration (Welt, Palette, Wesen, Status, Zuordnung)
data/generated/excel/                  vom Importer erzeugt – nicht von Hand bearbeiten
design/                                Original-Excel (nur lesen)
tools/                                 Importer (Python), Importer-Tests, Bildschirmfoto-Werkzeuge
tests/                                 Godot-Tests (Physik, Welt, Wesen, Lebenssimulation, Szenen)
reports/import_report.md               Importbericht
docs/                                  Dokumentation, Testprotokolle, Bildschirmfotos (.gdignore)
```

## Kern (aus Prompt 1, weiterverwendet)
`Simulation` initialisiert in fester Reihenfolge: Einstellungen → Uhr → Ereignisprotokoll → Register → Materialien → Systeme → Zufall. Eine zweite Initialisierung wird ignoriert. Alle drei Bereiche haben einen eigenen `Simulation`-Knoten und nutzen dieselben Materialien, Einheiten, Entitäts-IDs und Ereignisse.

**Änderung gegenüber Prompt 1 (Grund: Wesen und Weltobjekte im selben Register):**
- `Simulation.add_entity()` registriert nicht-physikalische Entitäten (z. B. `BodyPlan`) mit eindeutiger ID.
- `ThermalSystem`, `PhaseChangeSystem` und `Simulation.total_mass()` überspringen solche Entitäten.

Alle Physiktests aus Prompt 1 bestehen weiterhin.

## Excel-Import
`tools/import_definitions.py` (Python + openpyxl) → `data/generated/excel/*.json` mit `entries` (übernommen) und `rejected` (abgewiesen, mit Zelle) + `_manifest.json` (Prüfsumme) + `_id_registry.json` (stabile IDs). Ohne `--write` wird nur geprüft und es werden Unterschiede gemeldet. `DefinitionDB` lädt die erzeugten Dateien im Spiel. Details: `docs/excel_mapping.md`.

## Voxelwelt
```
data/config/world.json + voxel_palette.json ─► WorldGenerator (Startwert) ─► VoxelData + Wasser + Pflanzenorte
   (seit Alpha 1.2: Vorlage mit "generator": "landschaft_v1" ─► LandscapeGenerator – Höhe → Biome → Seen/Bäche →
    Startvegetation je Chunk, Startgebiet vorab; reihenfolgeunabhängig; docs/world_expansion.md Abschnitt 9)
VoxelWorld.set_voxel(cell, typ)
   ├─ VoxelData ändern
   ├─ betroffenen Chunk + Nachbarchunks an Grenzen als „dirty“ markieren
   ├─ WaterSystem.update_column()
   ├─ bei Entfernen: SupportSystem.check_after_removal() → ggf. _detach()
   └─ Ereignis protokollieren
VoxelWorld._process: höchstens 4 Chunks pro Bild neu bauen (Netz + Kollision)
VoxelWorld._physics_process: Wasser alle 0,1 s; Bruchstücke über Godot-Physik
```
- Karte 64×32×64 Zellen à 0,5 m = 32×16×32 m. Chunk 16×32×16 Zellen → 16 Chunks.
- `VoxelMesher` erzeugt nur Außenflächen (Fläche nur, wenn der Nachbar nicht fest ist) und liefert dieselben Dreiecke für die Kollision. Nachbarn über Chunkgrenzen werden über die Weltdaten abgefragt.
- Auswahl und Bearbeitung nutzen eine Voxel-Strahlverfolgung direkt auf `VoxelData`. Die Physik-Kollision der Chunks wird davon unabhängig aktualisiert (im Szenentest mit echter Physik-Strahlabfrage geprüft).

## Wesen
```
DefinitionDB (KR002, Farben, Genetik) + creature_defaults.json
   └─ CreatureGenerator.make_genes(Startwert)   gekoppelte Variation
        └─ build_plan()  → BodyPlan (Teile, Material, Maße, Eltern, Status)
             └─ build_view() → CreatureView (Gelenke, Netz je Teil, Area3D je Teil)
                  └─ CreatureAnimator (nur vorhandene Gelenke)
```
Körperänderungen ändern nur den `BodyPlan`. Danach baut `CreatureView.rebuild()` Darstellung, Kollision und Gelenke neu auf, und der Animator prüft, ob die laufende Animation noch möglich ist. Netze werden pro Teilform zwischengespeichert.

## Szenenwechsel
`Nav.go()` setzt vor jedem Wechsel `SceneTree.paused = false`, damit eine Pause nicht in den nächsten Bereich übernommen wird.

# Ergänzungen aus Prompt 3 – Lebenssimulation

Details: `docs/life_simulation.md` (Systeme, Annahmen, Bedienung) und `docs/save_format.md`.

## Ein Simulationspfad
`LifeSimulation` (RefCounted) enthält die gesamte Logik der Lebenssimulation. Die Szene `LivingWorld` stellt nur dar und leitet Eingaben weiter. Die Tests benutzen exakt dieselbe Klasse. Es gibt keinen zweiten, abweichenden Simulationspfad.

```
LivingWorld._physics_process(Δt fest) ─► LifeSimulation.step(Δt)
    Simulation.step ─► (Pause → 0, Ende)
    Nachbarraster · Wegsuchbudget
    ActionExecutor.step ─► MoveTo/PickUp/Eat/Drop/Wait ─► Locomotion · FoodSource.take_reserved · Metabolism.ingest
    je Wesen: Photosynthesis → Metabolism.step → Health → ggf. Creature.die
    je Wesen versetzt: Perception.scan (1 s) · BasicBehavior.decide (0,5 s) ─► ActionExecutor.request
LivingWorld._process ─► Darstellung (Position, Animation je Handlung, Restmenge, Portionen, Licht), Oberfläche alle 0,25 s
```

- **Takt:** Der Simulationsknoten tickt in der Lebenswelt nicht selbst (`set_physics_process(false)`); der Takt kommt nur über `LifeSimulation.step`. So läuft jede Größe genau einmal je Takt.
- **Pause:** `Simulation.set_paused` hält Uhr und SceneTree an. `LivingWorld`, Kamera und Oberfläche laufen mit `PROCESS_MODE_ALWAYS` weiter. Wasser und Bruchstücke (`PROCESS_MODE_PAUSABLE`) stehen.

## Wiederverwendete Systeme (keine Parallelimplementierungen)
| Bedarf | verwendet |
|---|---|
| IDs | `EntityRegistry` über `Simulation.add_entity` (neu: `ensure_next_id`, `next_id` für das Laden) |
| Zeit, Pause | `SimulationClock`, `Simulation.set_paused` |
| Material/Masse | `MaterialRegistry`, `BodyPlan.total_mass` (Prothesen über ihr Material) |
| Körper | `BodyPlan`, `CreatureGenerator`, `CreatureView`, `CreatureAnimator` |
| Gelände, Sicht | `VoxelData`, `VoxelWorld.raycast`, Signal `terrain_changed` |
| Baum, Pflanzen | `WorldObjects.spawn` (aus `world_preview.gd` herausgelöst; die Weltvorschau nutzt dieselbe Funktion) |
| Ereignisse | `EventLog` (Routineereignisse gefiltert, Länge 1000) |
| Konfiguration | `DefinitionDB.config("life")`; Startanzahl nur aus `simulation.json → initial_population` |

## Änderungen an bestehendem Code (mit Grund)
- **`world_preview.gd`:** Der Aufbau von Baum und Pflanzen steckt jetzt in `WorldObjects.spawn`. Grund: Lebenswelt und Vorschau sollen denselben Code nutzen.
- **`EntityRegistry`:** neu sind `ensure_next_id()` und `next_id()`. Grund: IDs beim Laden fortsetzen.
- **`simulation.json`:**
  - `event_log_max_entries` steigt von 300 auf 1000. Grund: 50 Wesen.
  - Hinweis zu `initial_population` aktualisiert.
- **`implementation_status.json`:** aktualisiert, danach Import mit `--write` neu erzeugt, damit `game_status` in den erzeugten Dateien stimmt. Die Excel selbst ist unverändert.
- **`main_menu.gd`:** neue Einträge „Neues Spiel“ und „Fortsetzen / Laden“ (bei beschädigtem Spielstand ggf. „Sicherung laden“); die drei Vorschaubereiche bleiben.

# Ergänzungen aus Prompt 4 – Geist, Soziales, Göttermenü

Details: `docs/mind_and_learning.md`, `docs/god_interactions.md`.

## Zuordnung der Zielmodule
| Vorschlag im Auftrag | umgesetzt in | Bemerkung |
|---|---|---|
| `scripts/mind/personality.gd` | ebenda | neu |
| `scripts/mind/observation.gd` | ebenda | neu; erzeugt von `Perception.broadcast` (bestehende Wahrnehmung erweitert, keine zweite) |
| `scripts/mind/memory_store.gd`, `belief_store.gd`, `relationship_store.gd` | ebenda | neu, je Wesen ein Objekt (`Creature.memory/beliefs/relations`) |
| `scripts/mind/learning_system.gd` | ebenda | einzige Stelle, die Beobachtungen und eigene Handlungsergebnisse in Geistesdaten umsetzt |
| `scripts/mind/goal_manager.gd`, `decision_system.gd` | ebenda | **einziger Entscheider**; `BasicBehavior.decide` entfernt, `BasicBehavior` enthält nur noch Ausführungshilfen |
| `scripts/social/social_interaction_system.gd` | ebenda | Weltseite der Bitten; die Handlungen liegen im **bestehenden** Handlungssystem (`request_food`, `offer_food`, `give_food`, `decline_request`, `raise_arms`) |
| `scripts/god/god_commands.gd`, `intervention_system.gd`, `reward_association.gd` | ebenda | neu |
| `scripts/ui/god_menu.gd` | ebenda | neu; Vergleichsansicht in `living_world.gd`, Geistanzeige in `creature_inspector.gd` |
| Testbereich | `scripts/lab/mind_scenarios.gd`, `scenes/tests/mind_lab.tscn`, `tests/test_mind.gd` | dieselben Szenarien für Tests und sichtbaren Testbereich |
| Ereignisse | **bestehendes** `EventLog` über `LifeContext.publish` | kein zweites Ereignissystem |

## Datenfluss eines Ereignisses
```
Handlung/Eingriff ──► LifeContext.publish(ev) ──► EventLog.add (Weltfakt, Spieler/Diagnose)
                                          └──► Perception.broadcast: Raster-Kandidaten → Reichweite → Sichtlinie → Qualität
                                                     └──► je Beobachter: Observation ──► LearningSystem.on_observation
                                                                                         ├─ MemoryStore.remember
                                                                                         ├─ RelationshipStore (Vertrautheit/Vertrauen)
                                                                                         ├─ BeliefStore (Hypothesen)
                                                                                         └─ RewardAssociation (nur Eingriffe)
Ende eigener Handlung ──► Creature.on_action_finished ──► LearningSystem.on_own_action (Selbstwissen)
1-s-Takt je Wesen    ──► LearningSystem.tick (ausgebliebene Folgen, Grundhäufigkeit, Verfall von Bitten)
0,5-s-Takt je Wesen  ──► DecisionSystem.decide ──► ActionExecutor.request
```

## Änderungen an bestehendem Code (mit Grund)
- **`Perception`:**
  - erfasst sichtbare Wesen: die nächsten 8, mit Sichtlinie;
  - verteilt Ereignisse (`broadcast`) – Erweiterung statt neuer Wahrnehmung.
- **`ActionExecutor`:**
  - `reserve_carried` reserviert getragene Portionen beim Anbieten und Geben;
  - fünf neue Handlungstypen.
- **Handlungen:**
  - `EatAction` verweigert reservierte Portionen;
  - `PickUpAction` bricht ab, wenn die Hände inzwischen belegt sind. Das verhindert das Überschreiben einer gerade erhaltenen Gabe; der Fehler wurde im 10-Minuten-Lauf durch die Konsistenzprüfung gefunden.
- **Körper und Darstellung:**
  - `BodyCapabilities` hat die Fähigkeit `gesture` (Oberarm, Funktion `arm`);
  - `CreatureAnimator` hat die Animation `raise_arms`.
- **`ResourceLedger`:** `god_kg` für externe Zufuhr.
- **`LifeSimulation`:** Takt um `LearningSystem.tick`, `DecisionSystem.decide`, `social.tick` und `interventions.tick` erweitert, `audit` um Geistes- und Reservierungsprüfungen.
- **Speichern:** `SaveSchema` bekommt Format 2 und `mind.json` im Fingerabdruck; `SaveMigrations` die Stufe 1→2; `SaveManager` sichert vor der Migration.
- **Startbildschirm:** zusätzlicher Eintrag „Geistlabor (Testbereich)“.


# Ergänzungen aus Prompt 5 – Ollama-Anbindung, Pläne, Gespräche

Ausführlich: `docs/ai_integration.md`, `docs/communication.md`, `docs/ollama_setup.md`.

## Zuordnung der Zielmodule
| Vorgabe | Umsetzung |
|---|---|
| `scripts/ai/ollama_client.gd` | Abfragen version/tags/ps/chat; Transport `http_transport.gd` (echt) oder `mock_ollama.gd` (SIMULIERT) |
| `scripts/ai/request_queue.gd` | Warteschlange |
| `scripts/ai/context_builder.gd` | Kontext nur aus eigenen Daten |
| `scripts/ai/response_validator.gd` | 7 Prüfstufen |
| `scripts/ai/plan_manager.gd` | Annahme, schrittweise Ausführung über `ActionExecutor`, Ergebnis |
| `scripts/ai/ai_settings.gd` | Anwendungseinstellungen |
| zusätzlich `scripts/ai/ai_service.gd` | anwendungsweiter Zustand (überlebt Laden/Neustart), Unterbrecher, Statistik |
| zusätzlich `scripts/ai/ai_system.gd` | Weltseite (`ctx.ai`), Anlässe, Sitzungsnummer |
| `scripts/social/communication_system.gd` | Gesprächsthemen aus eigenem Wissen, Äußerungen, Zustellung (`ctx.comm`) |
| `scripts/social/claim_evaluator.gd` | Hörensagen, Herkunft, Prüfung, Vertrauen |
| `scripts/ui/ai_status_panel.gd`, `conversation_viewer.gd` | KI-Panel (K), Gesprächsansicht (C) |
| `data/ai/*.json`, `data/ai/prompts/`, `data/settings/ai.json` | Schemata, Systemanweisungen, Einstellungen |

## Wiederverwendet statt dupliziert
- **Eine Entscheidungsinstanz:** `DecisionSystem` bleibt der einzige Entscheider. Modellpläne sind die Option `follow_plan`, Zielvorschläge laufen über die vorhandene Schnittstelle `GoalManager.suggest`.
- **Handlungen:** Planschritte werden ausschließlich als vorhandene Handlungen (`move_to`, `pick_up`, `eat`, `give_food`, `request_food`, `offer_food`, `wait`, `raise_arms`) oder die neue Handlung `talk` ausgeführt – mit allen bisherigen Prüfungen und Reservierungen.
- **Gespräche:** „Nahrung erbitten“ und „Hilfe anbieten“ nutzen die vorhandenen sozialen Handlungen aus Prompt 4; nur Hinweis/Erfahrung/Vermutung brauchen `talk`.
- **Vertrauen:** vorhandenes Beta-Vertrauen der `RelationshipStore` (`trust_update`).
- **Wahrnehmung:** Prüfung von Hörensagen nur über die vorhandene `Perception.scan` (`ClaimEvaluator.on_perception`).

## Datenfluss einer Modellanfrage
`DecisionSystem.decide` → `AISystem.consider` (Anlass?) → `RequestQueue` → `AISystem._dispatch_one` (`ContextBuilder` frisch) → `AIService.send_chat` → `OllamaClient`/Transport (nicht blockierend) → `AIService.poll` verteilt nach Sitzung → `AISystem._apply` (nur wenn nicht pausiert) → `ResponseValidator` (1–7) → `PlanManager.accept` → beim nächsten `decide`: Option `follow_plan` → `PlanManager.execute_next` prüft den Schritt neu → `ActionExecutor` → Ergebnis über `Creature.on_action_finished` → `PlanManager.on_action_finished`.

## Änderungen an bestehendem Code (mit Grund)
- `Creature`: Feld `ai` (Plan, Hörensagen, Wartezeiten), `ai_eligible`, Fehlschlagserie in `on_action_finished`, Abbruch bei Tod.
- `DecisionSystem`: Optionen `follow_plan`, `talk`, `check_hint`; Quelle der Entscheidung; Aufruf `consider`.
- `GoalManager.GOAL_TYPES`: `plan`, `talk`, `check_hint`.
- `LearningSystem`: markiert bedeutsame neue Erinnerungen als möglichen Anlass.
- `LifeSimulation`: erzeugt `ctx.comm`, `ctx.ai`; Takt ruft `ClaimEvaluator.on_perception` und `ctx.ai.update` (auch in der Pause, dann nur Netzwerk); `dispose` beendet die Sitzung.
- `ActionDefinition`/`ActionExecutor`: Handlung `talk` (`on_load: cancel`).
- Speichern: Format 3, Migration 2→3; Kette 1→2→3.
- `LivingWorld`: Tasten K und C, Entwicklerknöpfe „KI: … anfragen (Test)“, Pause-Abfrage des Netzwerks, `ai_service_override` für Tests.
- `mind.json`: Abschnitte `plans`, `ai_triggers`, `communication`, `hearsay`.


# Ergänzungen aus Prompt 6 – Experimente, Werkzeuge, praktisches Wissen
Fachdokumente:
- `docs/experimentation.md`;
- `docs/tools_and_construction.md`;
- `docs/practical_knowledge.md`;
- Bestandsprüfung `docs/progress_audit.md`.

## Zuordnung der Zielmodule
| Modul | Aufgabe |
|---|---|
| `scripts/technology/experiment_system.gd` | Versuche aus eigenem Wissen, Ablauf über `ActionExecutor`, Auswertung, Begrenzung (`ctx.experiments`) |
| `scripts/technology/experiment_record.gd` | Protokoll: Simulation und Wahrnehmung getrennt |
| `scripts/technology/procedural_knowledge.gd` | Verfahrenswissen je Wesen (`Creature.tech`), Stufen, Quellen, Versionen, Hypothesen |
| `scripts/technology/construction_system.gd` | Weltgegenstände: Stücke, Verbünde, Träger, Behälter, Verbinden/Lösen/Bruch, Prüfung |
| `scripts/technology/connection_definition.gd` | unterstützte Verbindungsmethoden und ihre Prüfung |
| `scripts/technology/object_evaluator.gd` | funktionale Bewertung als Schlagwerkzeug (ohne Namen) |
| `scripts/technology/tool_use_system.gd` | Greifen, Halten, Schwung, Schlag, Temperaturkategorien, Verbrennung, Heizung |
| zusätzlich `assembly.gd`, `test_heater.gd` | Datenklassen Verbund, Testheizung |
| `scripts/social/teaching_system.gd` | Erklären, Vorführung anbieten/beobachten, Üben |
| `scripts/ui/experiment_inspector.gd`, `knowledge_viewer.gd` | Versuchs-/Gegenstandsansicht (E), Wissensansicht (W) |
| `scripts/lab/test_workshop.gd` | getrennte Testwerkstatt mit Testausrüstung |
| `scripts/generation/object_generator.gd` | Voxelmodelle der Gegenstände aus den Daten |
| `scripts/actions/implementations/*` | 10 neue Handlungen + `tech_action_util.gd` |

## Wiederverwendet statt dupliziert
- **Physik:** Materialstücke sind `PhysicalObject`. Es gelten dieselbe Wärmebilanz (`ThermalSystem`), dasselbe Phasenmodell (`PhaseChangeSystem`) und dieselbe Bruchaufteilung (`DamageSystem.fragment_shares`). Die Bearbeitung erweitert `MaterialProcessSystem`.
- **Ein Entscheider:** Versuche, Unterricht und Üben sind Optionen `tech:*` in `DecisionSystem`. Wählt ein Wesen etwas anderes, endet ein laufender Versuch.
- **Eine Handlungsausführung:** Versuchsschritte und Modellvorschläge laufen nur über `ActionExecutor`. `dry_run` prüft ohne Seiteneffekte; der Validator nutzt es für jeden Modellschritt.
- **Wahrnehmung:** Gegenstände über den Wahrnehmungstakt (`ExperimentSystem.perceive_objects`, Sichtlinie wie `Perception`). Vorführungen und Schläge sind Ereignisse über das vorhandene `publish` → Beobachtung → `LearningSystem` → `TeachingSystem.on_observation`.
- **Gespräche:** neue Absichten im vorhandenen `CommunicationSystem`; Hörensagen mit Ursprung wie in Prompt 5.
- **Göttermenü:** vorhandener Eingriff „Material platzieren“, erweitert um Formen und Pflanzenfasern.
- **Lebenssimulation:** Die Testwerkstatt nutzt denselben `LifeSimulation`-Pfad (`new_workshop`) und dieselbe Spielszene (`LivingWorld`, Modus `workshop`).

## Datenfluss eines Versuchs
`DecisionSystem.decide` → Option `tech:start` (aus `ExperimentSystem.candidates`) → `ExperimentSystem.start` (Protokoll, Ausgangslage) → `advance`: `dry_run` → ggf. `move_to`/`drop` → `ActionExecutor.request` → Handlung (z. B. `deform_material` → `ToolUseSystem.strike` → `MaterialProcessSystem.work_piece`) → `Creature.on_action_finished` → `ExperimentSystem.on_action_finished` → nächster Schritt … → `_evaluate` (Wahrnehmungsschwellen) → `ProceduralKnowledge.record_own` → Ereignis für Beobachter.

## Änderungen an bestehendem Code (mit Grund)
- `MaterialPiece`: erbt `PhysicalObject` statt `RefCounted` (Wärme, Phase, Form, Verformung). Alte Felder bleiben, `from_dict` liest auch Format 3.
- `MaterialDefinition`/`MaterialRegistry`: optionaler Abschnitt `working`.
- `ThermalSystem`: Körperenergie als Bilanzposten, `add_contact_g`, `remove_contact`, `remove_heater`, `transfer_to_body`.
- `DamageSystem`: Bruchaufteilung als statische Funktion herausgelöst (Verhalten unverändert, Tests bestehen).
- `Creature`: `held_object_id`, `tech`; Tod bricht den Versuch ab und lässt den Gegenstand fallen (das Wissen geht nicht über).
- `pick_up`/`drop`: freie Hand prüfen bzw. gehaltenen Gegenstand ablegen.
- `ActionExecutor`: `dry_run`, 10 Handlungen.
- `LifeContext`/`LifeSimulation`: `assemblies`, `heaters`, `experiments`, `tech_cfg`; Takt mit `ToolUseSystem.tick`, Gegenstandswahrnehmung, `experiments.tick`; `new_workshop`.
- `ContextBuilder`/`ResponseValidator`/`AISystem`/`MockOllama`: Art `experiment`.
- `CommunicationSystem`: Absichten `explain_procedure`, `offer_demo`.
- `GodCommands`/`InterventionSystem`/`god_menu.gd`: Formen, Pflanzenfasern.
- `LivingWorld`/`main_menu.gd`: Modus Testwerkstatt, Gegenstandsdarstellung, Auswahl per Klick, Tasten E/W.
- Speichern: Format 4, Migration 3→4; Kette 1→2→3→4.

---

# Prompt 6B – Arbeitsposen und Werkzeug-/Materialkette (v0.6.1)

## Zuordnung der Zielmodule
| Modul | Aufgabe |
|---|---|
| `scripts/animation/work_pose.gd` | Geometrie der Arbeitsbewegung aus Körperplan und gehaltenem Werkzeug (Schulter, Arm bis Handgelenk, Griff, Griffwinkel 45°, Kopfabstand); Kontaktpose (Arm-/Werkzeugwinkel, Rumpfneigung, Hocke), Standpunkt, Körper↔Welt, Werkzeugrahmen |
| `scripts/animation/creature_animator.gd` | antriebsgesteuerte Arbeitsposen aus `a.state["anim"]` (nur lesend), Zweihand-/Einarmprüfung, vorbereitete abgewiesene Posen, weiches Zurückblenden, Vorführung ohne Handlung, `grip_frame` |
| `scripts/actions/work_motion.gd` | Phasen approach → prepare → work/contact → recover, Anlauf mit Voxelprüfung, Animationsangabe, Händeprüfung |
| `scripts/technology/work_chain.gd`, `work_system.gd` | Arbeitsketten (`ctx.work`): Planung, Bedarf, Optionen, Ausführung, Rückmeldungen, Anzeige, Modellvorschläge, Speichern |
| `scripts/settlement/storage_place.gd`, `storage_system.gd` | reale Lagerplätze (`ctx.storages`) |
| `scripts/settlement/structure.gd`, `structure_system.gd` | Baustellen/Einzelbauwerke (`ctx.structures`), Bauplan Steinreihe |
| `scripts/actions/implementations/deposit_in_storage_action.gd`, `place_building_part_action.gd`, `put_into_container_action.gd` | 3 neue Handlungen |
| `scripts/lab/work_chain_scene.gd` | Testszene Werkzeugkette (Modus `werkzeugkette` in `LivingWorld`) |
| `data/ai/work_schema.json`, `data/ai/prompts/work_system.txt`, `ResponseValidator.validate_work` | Anfrageart `work` (nur geprüfter Vorschlag) |
| `design/import_config/datenbasis_korrekturen.json`, `tools/import_inventions_real.py`, `data/config/inventions_activated.json` | Excel-Abgleich: Korrekturen, Erfindungskatalog, aktivierte Definitionen |

## Wiederverwendet statt dupliziert
- **Ein Entscheider:** Arbeitsketten sind Optionen `work:start` / `work:continue` / `work:model` im `DecisionSystem`. Andere Ziele pausieren eine Kette (nicht abbrechen). Gezielt ausgelöste Ketten (Testszene) treibt `WorkSystem.tick` nur bei Wesen mit abgeschaltetem Verhalten – wie beim Versuchssystem.
- **Eine Handlungsausführung:** jeder Kettenschritt ist eine normale Handlung über `ActionExecutor` (`dry_run` vor dem Anfordern). Schlag, Bruch und Gießen nutzen die vorhandenen `ToolUseSystem.strike`, `MaterialProcessSystem.work_piece/fracture_piece/pour`.
- **Eine Geometrie:** `WorkPose` bestimmt Standpunkt (Handlung) und Gelenkwinkel (Animation). Die Darstellung setzt gehaltene Gegenstände an den Griffrahmen der animierten Hand.
- **Wahrnehmung:** Lager und Baustellen über den Wahrnehmungstakt (`StorageSystem.perceive`, `StructureSystem.perceive`) in dasselbe `cr.tech.objects`.
- **Wissen:** Ergebnisse über `ProceduralKnowledge.record_own` (Schlüssel `lagern:stone`, `bauen:steinreihe:stone`, vorhandene Verbinde-/Schlag-/Gießschlüssel).

## Datenfluss einer Arbeitskette
Bedarf (`WorkSystem.needs`) → `DecisionSystem` wählt `work:start` → `WorkSystem.plan` → `start` → `advance` → `_step` (zustandsbasiert: erledigt? sonst Teilhandlung) → `_request_with_prep` (`dry_run`, ggf. `move_to`/`drop`) → `ActionExecutor.request` → Handlung (z. B. `deform_material` mit Anlauf, Ausholen, genau einem Kontakt je Schlag) → `Creature.on_action_finished` → `WorkSystem.on_action_finished` (Werkzeug-ID, Bruchstücke, Gießen) → nächster Schritt … → `_check` (messen, Wissen verbuchen) → `_finish`. Darstellung: `LivingWorld._sync_views` liest `a.state.anim`, `CreatureAnimator` setzt Gelenke, `_place_held` setzt den Gegenstand an den Griffpunkt.

## Änderungen an bestehendem Code (mit Grund)
- `Creature`: `hold_mode` ("" / "one" / "two"), `hold_side`; Tod bricht die Arbeitskette ab.
- `MaterialPiece`: `storage_id`, `structure_id`; `is_free()` berücksichtigt Verbautes.
- `ToolUseSystem`: Zweihandtragen (`check_carry`, `carry_limit_two_kg`, `carry_two_max_width_m`), `release_at`, verbaute Stücke nicht greifbar, Heizung prüft Schmelzeignung.
- `MaterialProcessSystem`: `melt_support` (Schmelzen ist keine Recyclingaktion), `merge_melts` (gleichartige Schmelzen vereinigen sich vor dem Gießen; Masse/Energie exakt), Bruch überträgt Testausrüstung/Behälter/Verlauf.
- `tech_action_util.strike_series`, `equip_tool`, `drop`, `connect_parts` (einarmige Variante), `place_in_heater`, `pour_into_mold`: Bewegungsphasen und Animationsangaben; Wirkung weiterhin genau einmal in der Handlung.
- `LifeSimulation.after_body_change`: prüft auch die haltende Seite bzw. die zweite Hand beim Zweihandtragen.
- `LivingWorld`: Animation aus `a.state.anim`, gehaltene Gegenstände am Griffpunkt, Lager/Baustellen, Arbeitsanzeige, Modus und Bedienfeld Werkzeugkette.
- `CreatureInspector`: Abschnitt ARBEIT; Gegenstände/Lager/Bauwerke als Zielobjekt lesbar.
- `ContextBuilder`/`ResponseValidator`/`AISystem`/`MockOllama`: Art `work`.
- `tools/import_definitions.py`: liest die Importkonfiguration.
- Speichern: Format 5 (Lager, Bauwerke, Arbeitsketten, Haltemodus), Migration 4→5; Kette 1→2→3→4→5.


# Ergänzungen aus Alpha 1.1 – Fundament (Module, Welt-Schicht, Speicherformat 6)

Details: `docs/plan_alpha_1_1.md` (Entscheidungen, Aufgabenliste mit Nachweis), `docs/world_expansion.md` (Vermessung), `docs/save_format.md` (Format 6), `docs/ROADMAP_ALPHA.md` Abschnitt 8 (Zielarchitektur).

## Module
Jedes Teilsystem der Simulation ist ein `SimModule` (`scripts/core/sim_module.gd`). Das `ModuleRegistry` (`scripts/core/module_registry.gd`) ordnet die Module nach ihren Abhängigkeiten (`depends_on`), ruft sie in dieser Reihenfolge auf, misst die Zeit je Modul und verwaltet die Speicherabschnitte. `LifeSimulation.step` ist weiter der **einzige** Simulationspfad:

```
LifeSimulation.step(Δt)
    Simulation.step ─► Pause → ModuleRegistry.tick_paused_all (nur Netzwerk der KI), Ende
    ModuleRegistry.tick_all(Δt, Wesen-IDs aufsteigend)
        core → time.sky → actors → actions → technology.tools
        je lebendem Wesen:  life → mind.perception → technology.perception → settlement → mind.decision
        social → god → technology → work → communication → ecology.food
```

| Modul-ID | Datei (`scripts/modules/`) | ruft auf | Abschnitt |
|---|---|---|---|
| `core` | `core_module.gd` | – (Uhr läuft in `Simulation.step`) | Zeit, Takte, nächste ID, Zufall, Zufallsströme |
| `time.sky` | `time_module.gd` | `DayNightSystem` (seit 1.3 mit Kalender und Himmel, siehe „Ergänzungen aus Alpha 1.3“) | – (seit 1.3: `time.sky`, optional) |
| `actors` | `actors_module.gd` | Nachbarraster, Wegsuchbudget | Wesen |
| `actions` | `actions_module.gd` | `ActionExecutor.step` (einzige Handlungsausführung) | Handlungen |
| `technology.tools` | `tool_use_module.gd` | `ToolUseSystem.tick` | – |
| `life` (je Wesen) | `life_module.gd` | `Photosynthesis`, `Metabolism`, `Health`, `Creature.die` | – |
| `mind.perception` (je Wesen) | `perception_module.gd` | `Perception.scan`, `ClaimEvaluator`, `LearningSystem` | – |
| `technology.perception` (je Wesen) | `tech_perception_module.gd` | `ExperimentSystem.perceive_objects` | – |
| `settlement` (je Wesen) | `settlement_module.gd` | `StorageSystem.perceive`, `StructureSystem.perceive` | Lager, Bauwerke |
| `mind.decision` (je Wesen) | `decision_module.gd` | `DecisionSystem.decide` (einziger Entscheider) | – |
| `social` | `social_module.gd` | `SocialInteractionSystem.tick` | Bitten |
| `god` | `god_module.gd` | `InterventionSystem.tick` | Eingriffe |
| `technology` | `technology_module.gd` | `ExperimentSystem.tick` | Gegenstände, Verbünde, Testheizungen, Versuche, Wärme |
| `work` | `work_module.gd` | `WorkSystem.tick` | Arbeitsketten, Rollen der Testszenen |
| `communication` | `communication_module.gd` | `AISystem.update` | Gespräche |
| `ecology.food` | `food_module.gd` | Testoption Nachfüllen | Nahrung, Portionen, Bilanz |

**Regeln:**
- **Akteur-Module** (`per_actor`) bilden eine Gruppe und laufen je Wesen nacheinander. So bleibt die Reihenfolge je Wesen genau die von v0.6.1 (Nachweis: bitgleiche Zustandsprüfsummen, `docs/plan_alpha_1_1.md` Abschnitt 4). Ein totes Wesen wird von den folgenden Modulen übersprungen.
- **Neues Modul:** Klasse von `SimModule` ableiten, `id`, `title`, `depends_on` setzen, in `LifeSimulation._register_modules` eintragen. Mit Zustand: `has_section = true`, `save_section`/`load_section`, bei einem Modul, das ältere Spielstände nicht kennen, `section_optional = true`. Zufall nur über `ctx.rng_streams.stream(id)`.
- **Fehler** (Zyklus, unbekannte Abhängigkeit, doppelte ID) verhindern den Start (`LifeSimulation.setup` gibt `false` zurück).
- Module greifen auf den `LifeContext` zu, nicht auf Felder anderer Module. Beispiel: Wer in diesem Simulationsbild wahrgenommen hat, steht in `ctx.perceived_actor_id`.
- Die Systeme selbst (`scripts/actions`, `mind`, `social`, `technology`, `settlement`, `god`, `ai`) sind unverändert; die Module hüllen sie ein („erst einhüllen, dann umziehen“).

## Welt-Schicht
- `WorldAccess` (`scripts/world/world_access.gd`, im Kontext als `ctx.terrain`): einziger Geländezugriff außerhalb von `scripts/world`. Abfragen: Größe, Zellgröße, `is_loaded`, `type_at`, `material_at`, `is_solid`, `surface_height`, `generated_height`, `water_depth_m`, `raycast`. Schreiben nur über `set_material(cell, typ, ursache)`.
- `MapTemplate` (`scripts/world/map_template.gd`): Kartenvorlagen aus `data/maps/`. `LifeSimulation.build_world(startwert, karten_id)` und `new_game(startwert, karten_id)`; ohne Angabe „lichtung“.
- `RegionStore` (`scripts/world/region_store.gd`): Speicherabschnitt der Region mit Chunk-Deltas.
- `VoxelWorld.apply_map_cfg`, `mark_all_dirty`, `restore_water`: neue, schmale Eingänge für Kartenvorlage und Laden.

## Kern
- `RngStreams` (`scripts/core/rng_streams.gd`): Zufallsstrom je Modul aus Weltstartwert + Strom-ID (SHA-256), im Abschnitt `core` gespeichert.
- Zeitmessung: `ModuleRegistry.timing_report()`; Anzeige in `PerformanceMonitor.module_lines`; Bericht `tools/benchmark_world.gd`.

## Änderungen an bestehendem Code (mit Grund)
| Datei | Änderung | Grund |
|---|---|---|
| `scripts/world/life_simulation.gd` | `step` ruft das Register statt der fest verdrahteten Folge; `build_world`/`new_game` mit Kartenvorlage; `audit` sammelt die Prüfungen der Module ein | Modulvertrag, Kartenvorlagen |
| `scripts/world/life_context.gd` | neu: `terrain`, `rng_streams`, `perceived_actor_id` | Welt-Schnittstelle, Zufallsströme, Austausch zwischen Modulen |
| `scripts/persistence/save_manager.gd` | `document()` (Format 6), `flat()`, `apply()` über Region + Modulabschnitte; `snapshot()` liefert die flache Sicht | Speicherformat 6 |
| `scripts/persistence/save_schema.gd` | `FORMAT_VERSION` 6, `validate_document`, `SHIPPED_DEFINITIONS`, `data/maps` im Fingerabdruck | Speicherformat 6 |
| `scripts/persistence/save_migrations.gd` | Stufe 5 → 6; Stufe 4 → 5 setzt in einer längeren Kette den Fingerabdruck von v0.6.1 | Migration |
| `scripts/world/voxel_world.gd` | `apply_map_cfg`, `mark_all_dirty`, `restore_water` | Kartenvorlage, Laden ohne Zugriff auf interne Felder |
| `scripts/god/god_commands.gd`, `scripts/settlement/structure_system.gd`, `scripts/agents/perception.gd`, `scripts/lab/mind_scenarios.gd` | Geländezugriff über `ctx.terrain` | einzige Geländeschnittstelle |
| `scripts/ui/main_menu.gd`, `scripts/world/living_world.gd` | Neues-Spiel-Dialog (Karte, Startwert), Anzeige „Alpha 1.N“, Startmeldung nennt die Karte | Kartenwahl, Versionsschema |
| `scripts/debug/performance_monitor.gd` | Zeile „Module (ms je Takt)“ | Leistung je Modul |


# Ergänzungen aus Alpha 1.2 – Große Welt I (Chunk-Streaming, große Karte, Biome)

Details: `docs/plan_alpha_1_2.md` (Entscheidungen E1–E22, Aufgabenliste mit Nachweis), `docs/world_expansion.md` Abschnitte 8–21 (Messungen je Arbeitspaket), `docs/save_format.md` (Format 6, unverändert).

## Module (neu: 3, insgesamt 19)
```
core → sim.zones → time.sky → actors → actions → technology.tools
je lebendem Wesen:  life → mind.perception → technology.perception → settlement → mind.decision   (in Zone B/C seltener, außer life)
social → god → technology → work → communication → ecology.food → mind.exploration → world.water
```
| Modul-ID | Datei (`scripts/modules/`) | Aufgabe | Abschnitt |
|---|---|---|---|
| `sim.zones` | `zones_module.gd` | Zone A/B/C je Wesen nach Abstand zum Fokus (Kamera), Hysterese, kritische Vorgänge → A; Akteur-Module mit `tick_hz` > 0 laufen in B/C seltener, Körper und Bilanz überall jedes Bild (E17) | `zones` (optional) |
| `mind.exploration` | `exploration_module.gd` | Erkundungswissen je Wesen (Gebiete 8 m, Orte); auf großen Karten Planung nur über Bekanntes (E16) | `exploration` (optional) |
| `world.water` | `water_module.gd` | Wasser im Simulationspfad, nur aktive Spalten, Schritte aus der Simulationszeit (E15) | – (Mengen in der Region) |

## Welt-Schicht (Alpha 1.2)
| Teil | Datei | Aufgabe |
|---|---|---|
| Speicher-Chunks | `scripts/world/voxel_data.gd` `VoxelData` | 16³-Chunks homogen oder dicht im Pool, kompakt mit Lauflängen; entladene Chunks mit **Säulenprofil** (nie Luft); `install_column`, `changed_chunk_indices`, `profile_hash` (E5, E7) |
| Generator | `scripts/world/landscape_generator.gd` `LandscapeGenerator` | `landschaft_v1`: Höhe → Biome → Seen/Bäche (mit Böschung) → Startvegetation → Startgebiet; je Spalte deterministisch, auch als reine Felder für Hintergrundaufträge (`column_cells`, `job_plan`) (E6, E9, E21). `lichtung_v0` (`WorldGenerator`) unverändert |
| Streaming | `scripts/world/chunk_streamer.gd` `ChunkStreamer` | Laden/Entladen von Chunk-Spalten nach Interessenpunkten (Kamera, Wesen), Vorladen, Hysterese, Budget; Erzeugung im `WorkerThreadPool` nur in der Spielszene (E7, E9) |
| Darstellung | `scripts/world/voxel_world.gd`, `voxel_chunk.gd` | Darstellungs-Chunks 16 × 32 × 16 nur im Sichtbereich, Netze im `WorkerThreadPool`, Übergabe im Hauptthread mit Budget (E8); Wassernetz in Kacheln (E20) |
| Fernsicht | `scripts/world/far_terrain.gd` `FarTerrain` | Höhenfeld-Kacheln aus dem Säulenprofil, ohne Kollision, bis 192 m (E18) |
| Navigation | `scripts/world/navigation_service.gd`, `nav_clusters.gd` `NavClusters` | große/gestreamte Karten: fein bis 24 Spalten, sonst HPA* über Cluster 16 × 16; Körpergrößenklassen; Abstieg ≤ Aufstieg (E14, E22). Lichtung: feine Suche wie 1.1 |
| Vorlagen, Vorschau | `map_template.gd`, `map_preview.gd`, `data/maps/*.json` | 8 Vorlagen: Lichtung, Prüfkarte schmal (aus 1.1), neu Weite Landschaft, Waldtal, Seenland, Hügelland, Tal 256 m, experimentell 512 m (nicht gelistet); Vorschau aus Spaltenwerten (E11) |
| Spielstand | `region_store.gd` | gestreamte Welten: nur abweichende Zellen geänderter Speicher-Chunks gegenüber der Generatorausgabe (E12) |

## Oberfläche und Messung (Alpha 1.2)
- `scripts/ui/overview_map.gd` `OverviewMap` (Taste M, Spielerwissen; Entwickleransicht getrennt), `scripts/ui/world_info.gd` `WorldInfo` (Weltgröße, Fläche, Blockgröße; Chunks und Zonen in der Leistungsanzeige).
- `scripts/debug/benchmark_scene.gd` `BenchmarkScene` (Startbildschirm „Leistungsprobe“, Modus `messung` in `LivingWorld`, Bericht `user://benchmark_report.txt`).

## Änderungen an bestehendem Code (mit Grund)
Vollständig im CHANGELOG, Abschnitt „Alpha 1.2“, je Arbeitspaket („Neu“, „Geändert“, „Geänderte Prüfungen“). Die wichtigsten: `VoxelData.cells` ist nur noch ein Verträglichkeitszugang (kompakte Ablage); `RegionStore.load_into` weist fremde Generatoren/Versionen ab statt neu zu erzeugen; `NavigationService.find_path` hat den Parameter `size_class`; `WaterSystem.step` rechnet nur aktive Spalten (bitgleich); `VoxelWorld._physics_process` rechnet Wasser nur noch ohne Lebenssimulation (Weltvorschau). Die Karte „Lichtung“ ist bitgleich zu Alpha 1.1 (Plan Abschnitt 5).

# Ergänzungen aus Alpha 1.3 – Zeit, Himmel und Klima

Details: `docs/plan_alpha_1_3.md` (Entscheidungen E1–E11, Aufgabenliste mit Nachweis), `docs/climate.md` (alle Modelle mit Formeln und Grenzen), `docs/save_format.md` (Format 6, drei neue optionale Abschnitte).

## Module (neu: 2, insgesamt 21)
```
core → sim.zones → time.sky → world.climate → actors → actions → technology.tools
je lebendem Wesen:  life → mind.perception → technology.perception → settlement → mind.decision
social → god → technology → work → communication → ecology.food → mind.exploration → mind.sky → world.water
```
| Modul-ID | Datei (`scripts/modules/`) | Aufgabe | Abschnitt |
|---|---|---|---|
| `time.sky` (erweitert) | `time_module.gd` | Klimaprofil der Welt, Kalender, Sonne, Mond, Sterne über `ctx.day_night` (`DayNightSystem`) | `time.sky` (optional) |
| `world.climate` | `climate_module.gd` | `ctx.climate`: Temperatur an jedem Ort (`ClimateModel`), Wetter (`WeatherSystem`, eigener Zufallsstrom), Wasserkreislauf (`HydrologySystem`, je Spielstunde), Gezeiten (`TideSystem`, nur mit Meer), Wirkung der Temperatur auf Lebewesen | `world.climate` (optional) |
| `mind.sky` | `sky_awareness_module.gd` | Wesen nehmen je Spielstunde Himmel und Wetter wahr und bilden Vermutungen über Regelmäßigkeiten (`BeliefStore`, Art `sky_pattern`) | `mind.sky` (optional) |

**Klimaprofil je Welt (E1):** `gleichmaessig` = Verhalten bis Alpha 1.2, bitgleich (Karte „Lichtung“, alte Spielstände); `jahreslauf` = alles oben. Wer etwas baut, das von Himmel oder Klima abhängt, fragt `ctx.day_night.seasons` bzw. `ctx.climate.enabled`.

## Welt-Schicht (Alpha 1.3)
| Teil | Datei (`scripts/world/`) | Aufgabe |
|---|---|---|
| Kalender | `game_calendar.gd` `GameCalendar` | 4 Jahreszeiten × 8 Spieltage, reine Funktion der Simulationszeit |
| Himmel | `sky_model.gd` `SkyModel`, `star_field.gd` `StarField` | Sonnenstand aus Breite und Achsneigung, Tageslänge, Licht; Mond (Umlauf 8 Tage, Phase, Licht); fester Sternenhimmel je Startwert mit 13 Sternbildern |
| Tag und Nacht | `day_night_system.gd` `DayNightSystem` | einzige Stelle für Tageszeit, Datum, Licht, Mond, Sterne; im Profil `gleichmaessig` die alte Formel |
| Temperatur | `climate_model.gd` `ClimateModel` | Luft, Boden, Gewässer aus Jahreszeit, Tageszeit, Bewölkung, Höhe, Gewässernähe (geschlossene Formel) |
| Wetter | `weather_system.gd` `WeatherSystem` | Wetterlagen nach Jahreszeit, Bewölkung, Regen, Schnee, Gewitter, Wind |
| Wasserkreislauf | `hydrology_system.gd` `HydrologySystem` | Bodenfeuchte (Raster 4 m), Quellwasser je Gewässer, Verdunstung, Grundwasser, Schneedecke; gebuchte Bilanz |
| Gezeiten | `tide_system.gd` `TideSystem` | Pegel aus Mond und Sonne; Gezeitengebiet mit Schwellen, tiefes Meer ohne Kosten, Uferband reihum |
| Wasser | `water_system.gd` `WaterSystem` | neu: `frozen` (festgehaltene Spalten), `rest_m` (Ruheschwelle); `step` mit Merkfeldern (bitgleich, schneller) |
| Generator | `landscape_generator.gd` | neu: Meer am Kartenrand (`coast_side`, `coast_width_m`, `coast_depth_m`, `coast_wobble_m`) – nur wenn die Vorlage es setzt |
| Vorlagen | `data/maps/*.json` | neu „Insel“ (192 m, Meer ringsum, D13) und „Lichtung im Jahreslauf“; Landschaftskarten mit `climate.profile: jahreslauf`, „Lichtung“ mit `gleichmaessig` |

## Darstellung und Oberfläche (Alpha 1.3)
- `scripts/rendering/sky_view.gd` `SkyView`: Sterne und Sternbildlinien auf einer Himmelskugel, Mond mit Phase, Sonnenscheibe, Wolken, Regen und Schnee, Blitz – nur in Welten mit Jahreszeiten.
- `VoxelWorld`: Meeresfläche als ein Netz auf Pegelhöhe, über den Kartenrand hinaus weitergezeichnet; Wasserkacheln bekommen ihr Material (vorher grau).
- `LivingWorld`: Kopfzeile zweizeilig (Datum · Uhr · Tagesabschnitt · Licht · Tempo), **Zeitraffer** 2×/5×/10× (Taste T; `LifeSimulation.step_many` rechnet mehrere unveränderte Schritte je Bild); Übersicht links mit Temperatur, Wetter, Mond, Sternbild, Gezeiten.

## Änderungen an bestehendem Code (mit Grund)
Vollständig im CHANGELOG, Abschnitt „Alpha 1.3“, je Arbeitspaket. Die wichtigsten: `LifeModule` rechnet Photosynthese und Stoffwechselrate in Welten mit Jahreszeiten nach der Lufttemperatur; `Metabolism.rate_factor`; `WaterModule` und `VoxelWorld.water_changed_cols` ohne Kopien und Aufrufe je Spalte (Leistung); `SaveSchema.DEFINITION_FILES` um `climate.json` ergänzt.

# Ergänzungen aus Alpha 1.4 – Gelände und Geologie

Details: `docs/plan_alpha_1_4.md` (Entscheidungen E1–E13, Aufgabenliste mit Nachweis), `docs/terrain.md` (Materialien, Geologie, Abbau, Tragen und Verbauen, Stabilität, Wasser, Wege, autonome Erdarbeiten, Göttermenü, Anzeige – mit Grenzen), `docs/save_format.md` (Format 6 bleibt; ein neuer optionaler Abschnitt).

## Neues Modul
Reihenfolge der Module: unverändert, `world.terrain` läuft als letztes Modul (nach `world.water`).

| Modul-ID | Datei (`scripts/modules/`) | Aufgabe | Abschnitt |
|---|---|---|---|
| `world.terrain` | `earthworks_module.gd` | `ctx.earthworks` (`EarthworksSystem`): Arbeit an Zellen (Graben, Verdichten), Haufen, Funde, Erdbuch; darin `StabilitySystem` (Rutschen, Decken, Stützen) | `world.terrain` (optional; Schlüssel `dig_*`, eindeutig im flachen Spielstand) |

## Welt-Schicht (Alpha 1.4)
| Teil | Datei (`scripts/world/`) | Aufgabe |
|---|---|---|
| Bodenmaterialien | `terrain_materials.gd` `TerrainMaterials` | Abschnitt `ground` der Materialdateien: Porenraum, Auflockerung, Reibung, Böschungswinkel, Kohäsion, lose |
| Geologie | `geology_model.gd` `GeologyModel` | Geologiewort je Spalte, Schichtfolge `cell_type`, Funde `find_at` (eigener 32-bit-Streuwert, gleich auf 4.7.2 und 4.5) |
| Generator | `landscape_generator.gd` | Version 2 von `landschaft_v1` mit Geologie und 16 m mehr Tiefe; Version 1 bleibt für alte Regionen |
| Erdarbeiten | `earthworks_system.gd` `EarthworksSystem` | Arbeit je Zelle, Wirkungsgrad nach Härte, Grabtiefe (D16), Haufen und Schüttgut, Verdichten, Erdbuch, Anzeige (`block_info`) |
| Stabilität | `stability_system.gd` `StabilitySystem` | Regel (a) loses Material rutscht (nur gemachte Stufen), Regel (b) Decken aus Boden, Holzstützen, Einsturz trifft Wesen |
| Planung | `dig_planner.gd` `DigPlanner` | eingeschlossenes Gebiet, Treppe aus einer Falle, Erdwall aus einer flachen Grube |
| Gezeiten | `tide_system.gd` | neu: `update_column` (Nachführen einer Geländeänderung, gleich einer Neuberechnung), `rebuild` |
| Wasserkreislauf | `hydrology_system.gd` | neu: `mark_survey`, `survey` (Gewässer nachmessen), Aufbau aus einer Liste von Gewässerspalten |
| Navigation | `navigation_service.gd` | neu: `diag_ok`, symmetrische Diagonalen auf großen Karten; eine Oberfläche je Spalte (E13) |

## Handlungen und Arbeit
- Neue Handlungen (`scripts/actions/implementations/`): `dig`, `take_bulk`, `dump_bulk`, `compact`, `place_prop`.
- `WorkSystem`: Ziele `freigraben` und `erdwall`, Schritte `dig`, `compact`, `goto`; Option `work:escape` im Entscheider (auch bei Hunger). Nur auf Karten mit `terrain_work` (`MapTemplate`).
- Göttermenü (`GodCommands`, `InterventionSystem`): Eingriffe `remove_block`, `place_block`; Ereignis `ground_changed`.

## Datenfluss einer Geländeänderung
`WorldAccess.set_material` → `VoxelWorld.set_voxel` → Signal `terrain_changed(Zelle)` (bei einem abgelösten Felsverband für jede frei gewordene Zelle) → `NavigationService.on_terrain_changed` (Standhöhe der Spalte), `StabilitySystem.on_terrain_changed` (Spalten vormerken), `ClimateModule._on_terrain_changed` (Gezeitengebiet nachführen, Wasserkreislauf nachmessen lassen), `WaterSystem` (Spalte aktiv).

## Änderungen an bestehendem Code (mit Grund)
Vollständig im CHANGELOG, Abschnitt „Alpha 1.4“, je Arbeitspaket.

# Ergänzungen aus Alpha 1.5 – Ökosystem I: Pflanzen und Pilze

Details: `docs/plan_alpha_1_5.md` (Entscheidungen E1–E19, Aufgabenliste mit Nachweis), `docs/ecology.md` (Ressourcenmodell,
Pflanze, Arten, Pilze, Wirkstoffe, Vermehrung, Konkurrenz, Zersetzung, Spielstand, Oberfläche, Sandbox, Grenzen),
`docs/save_format.md` (Format 6 bleibt; ein neuer optionaler Abschnitt).

## Neues Modul
Reihenfolge der Module: `ecology.plants` läuft als letztes Modul (nach `world.terrain`); geladen wird es direkt nach `ecology.food` (Ladereihenfolge 12).

| Modul-ID | Datei (`scripts/modules/`) | Aufgabe | Abschnitt |
|---|---|---|---|
| `ecology.plants` | `plants_module.gd` `PlantsModule` | `ctx.ecology` (`EcologySystem`): bindet Licht, Jahreszeit, Luft- und Bodentemperatur, Bodenfeuchte, Wind, Kronenschatten und die Orte der Wesen an das Ökosystem; legt beim neuen Spiel aus jedem Standort des Kartengenerators einen Pflanzendatensatz an; Sandbox-Schalter | `ecology.plants` (optional; Schlüssel `eco_*`) |

## Ökosystem (`scripts/ecology/`)
| Teil | Datei | Aufgabe |
|---|---|---|
| Ökosystem | `ecology_system.gd` `EcologySystem` | Profil je Karte (`statisch`/`kreislauf`), Bodenraster 2 × 2 m (Stickstoff, Streu, Landanteil), Pflanzen, Samenbank, Buchung mit zwei geschlossenen Bilanzen (Trockenmasse, Stickstoff), Wachstum, Pilze, Vermehrung, Konkurrenz, Zersetzung, 60 Abschnitte je Spielstunde, Fernsimulation, Sandbox |
| Pflanzendatensatz | `plant.gd` `Plant` | Blätter, Holz, Wurzel, Reserve, Stickstoff, Lebensstufe, Winterruhe, Schaden, Phase, gesammelte Fernstunden |
| Wirkstoffe | `plant_effects.gd` `PlantEffects` | Heilen und Schaden nach dem Essen; Lernen aus eigener Erfahrung, Zusehen und Gesprächen |
| Buchung der Nahrung | `resource_ledger.gd` | neu: `grown_kg` (gebildete Frucht), `to_litter_kg` (abgefallene Frucht) |

## Oberfläche und Darstellung
| Teil | Datei | Aufgabe |
|---|---|---|
| Ökosystem-Übersicht | `scripts/ui/ecology_panel.gd` `EcologyPanel` | Taste P: Bestände, Biomasse, Boden, Flüsse, Vermehrung, Bilanz, Sandbox; Pflanzeninspektor |
| Pflanzenansicht | `scripts/world/plant_views.gd` `PlantViews` | Standort-Modelle an Datensätze gebunden, Modelle für neue Pflanzen in 45 m, Größe nach Biomasse, Färbung nach Phase, Klickauswahl |
| Göttermenü | `scripts/ui/god_menu.gd`, `scripts/god/*` | Sandbox-Schalter und Eingriffe `eco_seed`, `eco_plant`, `eco_soil`, `eco_litter`; Ereignis `plants_appeared` |

## Datenfluss einer Frucht
Pflanzenschritt (`EcologySystem._grow`) → Fruchtmasse der Pflanze = Menge ihrer `FoodSource` (`sync_fruit`) → Wesen essen
wie bisher aus der Nahrungsquelle (`EatAction`, Wirkstoffe je Bissen) → beim nächsten Pflanzenschritt wird die Abnahme als
Ernte gebucht → abgefallene Frucht wird Streu und Samen → Zersetzung gibt den Stickstoff an den Boden zurück.

## Änderungen an bestehendem Code (mit Grund)
Vollständig im CHANGELOG, Abschnitt „Alpha 1.5“, je Arbeitspaket. Die wichtigsten: `SimModule.on_new_game` und
`ModuleRegistry.new_game_all` (neues Spiel nach den Nahrungsquellen), `MapTemplate.ecology_profile`,
`HydrologySystem.soil_fraction_at`, `ClimateModule.ground_base_c`, `EatAction`/`BasicBehavior.choose_food`/`LearningSystem`/
`BeliefStore`/`CommunicationSystem`/`ClaimEvaluator` (Wirkstoffe und Lernen), `LivingWorld` (Übersicht, Pflanzenansicht,
Statuszeile), `SaveSchema.DEFINITION_FILES` um `ecology.json` ergänzt.


# Ergänzungen aus Alpha 1.5.1 – Nahrung reicht

Details: `docs/plan_alpha_1_5_1.md` (Entscheidungen F1–F9, Aufgabenliste mit Nachweis), `docs/ecology.md` Abschnitte 4b
(Wildpflanzen), 12 (Fische), 13 (Sammeln und Lagern), 14 (Kräfte sparen), `docs/save_format.md` (Format 6 bleibt; ein neuer
optionaler Abschnitt).

## Neues Modul
Reihenfolge der Module: `ecology.fish` läuft nach `ecology.plants` (Ladereihenfolge 13, hängt von `ecology.plants` ab).

| Modul-ID | Datei (`scripts/modules/`) | Aufgabe | Abschnitt |
|---|---|---|---|
| `ecology.fish` | `fish_module.gd` `FishModule` | `ctx.fish` (`FishSystem`): Gewässer aus dem Wasser der Ausgangslage, Fischbestand je Gewässer (logistischer Zuwachs, Tod, Fang – gebucht), Fang wird Nahrungsgegenstand (Nahrungsbilanz „gefangen“); Profil „statisch“: aus | `ecology.fish` (optional) |

## Neue Teile
| Teil | Datei | Aufgabe |
|---|---|---|
| Fischbestand | `scripts/ecology/fish_system.gd` `FishSystem` | Gewässer, Bestand, Ufer, eigene Erfolgsrate je Wesen (Laplace aus Versuchen und Fängen), Konsistenzprüfung |
| Fischen | `scripts/agents/fishing_behavior.gd` `FishingBehavior`, `scripts/actions/implementations/fish_action.gd` | Option „fish“ im `DecisionSystem`, Handlung `fish` im `ActionExecutor` |
| Vorrat | `scripts/settlement/food_store_system.gd` `FoodStoreSystem`, `scripts/actions/implementations/deposit_food_action.gd` | Vorratsplatz = Lager mit `kind = "nahrung"`; Optionen „store_food“ (Sommer, Herbst) und „fetch_store“; Verderb je Spielstunde gebucht |
| Tragfähigkeit | `PopulationSpawner.start_count` | Startbevölkerung = min(`initial_population`, gemessenes Angebot ÷ Bedarf) – nur Profil „kreislauf“, nur gemessene Karten |
| Wahrnehmung | `Perception.food_candidates` | Raster 4 m für Nahrungsquellen, höchstens 40 nächste je Blick |
| Register | `EntityRegistry.physical_ids` | Wärme und Phasen gehen nur über physikalische Objekte |

## Änderungen an bestehendem Code (mit Grund)
Vollständig im CHANGELOG, Abschnitt „Alpha 1.5.1“, je Arbeitspaket. Die wichtigsten: `EcologySystem.check` und
`PlantsModule` (eigene Arten und Nahrung ohne Excel, Wildbestand, `harvest_from_reserve`, `harvest_start_frac`),
`ResourceLedger` (`caught_kg`, `spoiled_kg`), `StoragePlace.kind`, `StorageSystem` (Nahrungslager getrennt vom Materiallager),
`DecisionSystem` (Fischen, Vorrat, Kräfte sparen nur im Profil „kreislauf“), `PlantViews.max_nodes` 2.400.

# Ergänzungen aus Alpha 1.6 – Lebensbaum und Nachwuchs

Details: `docs/plan_alpha_1_6.md` (L1–L11), `docs/reproduction_and_trees.md`, `docs/lineage.md`.

| Teil | Datei | Aufgabe |
|---|---|---|
| Modul `bio.tree` | `scripts/modules/life_tree_module.gd` | läuft nach `ecology.fish`; ein Schritt je Spielstunde: Rückgabe des Nahrungsstickstoffs, Licht und Erhaltung, Stickstoff aus dem Wurzelraum, Entwicklung, Freigabe, neuer Keim |
| Baum, Beet | `scripts/biology/life_tree.gd`, `root_bed.gd` | Vorrat, Bilanz; eingebrachte Biomasse |
| Nachwuchs | `development_system.gd`, `reproduction_system.gd`, `lineage_registry.gd` | Phasen, Voraussetzungen, Freigabe, Abstammung |
| Gründung, Versorgung | `tree_founding.gd`, `tree_feeding.gd` | Gründungsprojekt; Option `feed_tree` im `DecisionSystem` |
| Stickstoffkreislauf | `scripts/ecology/nutrient_return.gd` | gegessener und verdorbener Stickstoff zurück in den Boden |
| Vergeblicher Gang | `BasicBehavior.walk_in_vain` | verwirft Nahrung knapp außer Reichweite |
| Prüflinge | `tests/test_save_fixtures.gd` | echte Spielstände je Vorversion ab 1.5.1 |


# Ergänzungen aus Alpha 1.7 – Vererbung und Mutationen

Details: `docs/plan_alpha_1_7.md` (G1–G18), `docs/inheritance_and_mutations.md`, `docs/appearance_and_regard.md`.

| Teil | Datei | Aufgabe |
|---|---|---|
| Merkmale | `scripts/biology/trait_definition.gd`, `genome.gd`, `data/config/genetics.json` | Gen, Bereich, Wirkung, Kosten, Status je Merkmal; Bauplan aus Genen |
| Vererbung, Mutation | `inheritance_system.gd`, `mutation_system.gd` | Kombination aus Grundbauplan, Streuung, aufgenommenen Merkmalen; Prüfung vor der Geburt |
| Merkmalsaufnahme | `actions/implementations/deposit_part_action.gd`, `LifeTreeModule.take_part` | Körperteil eines toten Wesens ins Wurzelbeet |
| Anderssein | `scripts/mind/appearance_system.gd` | Gewohnheitsbild, Auffälligkeit, Haltung in `RelationshipStore.rel[id].regard`, Selbstbild; aus `Perception.scan` |
| Zeigen, Abstand | `show_regard_action.gd`, Optionen im `DecisionSystem` | Staunen, Bewunderung, Abscheu; drei Gesten im `CreatureAnimator` |
| Fremdteile | `BodyPlan.attach_inlay`, `scripts/biology/body_inlay.gd` | Einlage in einem Körperteil, Schutz und Verschleiß über `Health.damage_part(…, mechanical)`; Masse bleibt als Stück erhalten |
| Lebendes Gewebe | `Creature.living_kg()` | Grundumsatz, Speicher und Kraft nur aus lebendem Gewebe; Bewegung aus der ganzen Masse |


# Ergänzungen aus Alpha 1.8 – Steinwerkzeuge, Fasern, Werfen, Chronik, Leiter

Details: `docs/plan_alpha_1_8.md` (Entscheidungen S1–S15), `docs/tools_and_construction.md` (Abschnitt „Ergänzungen aus
Alpha 1.8“), `docs/experimentation.md` (Problemlöse-Schleife), `docs/inventions_catalog.md` (Chronik, Ideenkatalog).
**Kein neues Modul:** alles hängt am Modul `technology` (Abschnitt `technology`, neue optionale Felder `chronicle`, `ladders`).

## Neue Teile
| Teil | Datei | Aufgabe |
|---|---|---|
| Abschlagen | `scripts/technology/knapping_system.gd` `KnappingSystem` | Kern mit Kanten, Vorhersage und Schlag, Abschlag, Retusche, Absplisse |
| Form → Funktion | `scripts/technology/lithic_form.gd` `LithicForm` | Funktionen nur aus Geometrie (schneiden, schaben, hacken, stechen, bohren; binden, Behälter, abdecken, fangen) |
| Abtrag | `scripts/technology/abrasion_system.gd` `AbrasionSystem` | Archard-Abtrag: Schneiden, Schaben, Bohren, Schleifen; Werkzeugverschleiß; Farbpulver |
| Fasern | `scripts/technology/fiber_system.gd` `FiberSystem` | Fasern aus Pflanzen (gebucht), Schnur mit Reißkraft, Korb/Matte/Netz, Behälterinhalt |
| Werfen | `scripts/technology/throw_system.gd` `ThrowSystem` | Abwurf aus dem Schwung, Wurfparabel, Treffer, Wucht, Übung, Speer |
| Ausdruck | `scripts/technology/expression_system.gd` `ExpressionSystem` | Farbe auftragen, Trommeln mit Hörweite |
| Problemlösen | `scripts/mind/problem_solver.gd` `ProblemSolver` | Bedarfe, Hindernisse, Ideen mit Herkunft und Sicherheit → Pläne für `ExperimentSystem` |
| Chronik | `scripts/technology/invention_chronicle.gd` `InventionChronicle`, `data/config/chronicle.json`, `scripts/ui/chronicle_panel.gd` (Taste J) | Erkenner an Ergebnissen, Herkunft, eigene Erfindungen, Benennen |
| Ideenkatalog | `scripts/technology/idea_catalog.gd` `IdeaCatalog`, `data/generated/leitlinie/erfindungen.json` | mögliche Leitlinien-Erfindungen als Hinweis für das Modell und als Nachschlagewerk |
| Leiter | `scripts/technology/ladder_system.gd` `LadderSystem` | Leiter prüfen, binden, aufstellen, Last prüfen, Wiederherstellen; Wege über `NavigationService.links` |
| Handlungen | `scripts/actions/implementations/knap_action.gd`, `abrade_action.gd`, `fiber_work_action.gd`, `throw_action.gd`, `express_action.gd`, `ladder_action.gd` | `knap`, `retouch`, `abrade`, `fiber_work`, `throw`, `paint`, `drum`, `build_ladder`, `place_ladder` |

## Änderungen an bestehendem Code (mit Grund)
Vollständig im CHANGELOG, Abschnitt „Alpha 1.8“. Die wichtigsten: `MaterialPiece` (Formen `flake`, `cord`, `basket`, `mat`,
`net`; Feld `lithic` nur wenn belegt), `ObjectGenerator` (Netze dieser Formen), `ExperimentSystem` (Operationen `knap`,
`retouch`, `abrade`, `fiber`; Pläne der Problemlöse-Schleife), `Perception` (hörbare Ereignisse ohne Sichtlinie),
`NavigationService` (Verbindungen `links` mit Kosten, `can_step` beachtet sie), `Locomotion` (Klettern an Leitern),
`TakeBulkAction`/`DumpBulkAction` (Korb als Behälter), `EcologySystem` (Buchung `fiber_dm`), `ConnectionDefinition`
(Methode `ladder_binding`), `ProceduralKnowledge.from_save` (weitere Wissenseinträge werden nicht mehr verworfen),
`ContextBuilder`/`ResponseValidator`/`experiment_schema.json` (neue Operationen, Bedarfe, Katalog-Hinweise).

# Ergänzungen aus Alpha 1.9 – Tiere, Jagd, tierische Werkstoffe

Details: `docs/plan_alpha_1_9.md`, `docs/animals.md`, `docs/species_status.md`.

## Gemeinsame Akteursbasis
`Actor` (`scripts/agents/actor.gd`): Körper, Gesundheit, Stoffwechsel, Lage, Weg, Fähigkeiten, Handlungsfelder. `Creature extends Actor`
(Pflanzenwesen: Gene, Halten/Tragen, Geist) und `Animal extends Actor` (Art, Stufe, Gene, Fortpflanzung, Erinnerung).
`LifeContext.actor(id)`, `LifeContext.animal(id)`, `LifeContext.animals`, `LifeContext.animals_sys`. `Locomotion`, `ActionValidator`
und `ActionExecutor` arbeiten auf `Actor`; `ActionDefinition.allows(typ, art)` prüft, welche Akteure eine Handlung ausführen dürfen.

## Neues Modul
| Modul-ID | Datei | Aufgabe | Abschnitt |
|---|---|---|---|
| `ecology.animals` | `scripts/modules/animals_module.gd` `AnimalsModule` | `ctx.animals_sys` (`AnimalSystem`): Startbestand je Karte, Takt (Stoffwechsel, Wachstum, Trächtigkeit, Entscheider), Kadaver, Herden, Bilanzen; Ladereihenfolge 14 (nach Pflanzen und Fischen) | `ecology.animals` (optional) |

## Neue Teile
| Teil | Datei | Aufgabe |
|---|---|---|
| Tier | `scripts/agents/animal.gd` `Animal` | Zustand eines Tieres, Speichern/Laden |
| Körper | `scripts/ecology/animal_body.gd` `AnimalBody` | Vierbeiner-Bauplan, Fähigkeiten, Höhe, Kadaveranteile |
| Bestand | `scripts/ecology/animal_system.gd` `AnimalSystem` | Arten, Erzeugen, Takt, Wachstum/Stufen, Fortpflanzung, Fressen/Verdauen, Tod/Kadaver/Zerfall, Herden, Bilanzen |
| Entscheider | `scripts/ecology/animal_behavior.gd` `AnimalBehavior` | Wahrnehmung, Flucht, Fressen, Jagd, Paarung, Ruhen |
| Kadaver | `scripts/ecology/carcass.gd` `Carcass` | Teile aus der Körpermasse |
| Gene | `scripts/ecology/animal_genetics.gd` `AnimalGenetics` | Gene eines Jungtiers |
| Begegnungen | `scripts/agents/animal_encounter.gd` `AnimalEncounter` | Optionen der Wesen: Flucht, Jagd, Zerlegen; Schaden an Tieren |
| Werkstoffe | `scripts/technology/animal_craft.gd` `AnimalCraft` | Spalten, Haut schaben, Sehnenschnur, Nähen, Körperhülle, wirksame Körpertemperatur |
| Bogen | `scripts/technology/bow_system.gd` `BowSystem` | Bogen bauen, Federmodell, Schießen |
| Handlungen | `graze_action.gd`, `feed_action.gd`, `bite_action.gd` (Tiere); `attack_animal_action.gd`, `butcher_action.gd`, `hide_work_action.gd`, `bow_action.gd` (Wesen) | |
| Darstellung | `scripts/world/animal_views.gd` `AnimalViews`, `scripts/ui/animal_panel.gd` `AnimalPanel` (Taste L) | |
| Werkzeug | `tools/build_species_status.py` | `docs/species_status.md` aus Excel und `animals.json` |

## Änderungen an bestehendem Code (mit Grund)
`Creature` (Felder in `Actor` verschoben), `Locomotion`/`ActionValidator`/`ActionExecutor`/`MoveToAction` (Akteur statt Wesen),
`ThrowSystem` (Flug als `launch` für Wurf und Pfeil; Treffer und Schaden auch an Tieren), `ThrowAction` (Zielhöhe bei Tieren),
`EcologySystem` (`plants_near`, `graze`, `add_organic`; Buchungen `grazed_dm`, `dung_dm`, `carcass_dm`), `ResourceLedger`
(`animal_eaten_kg`, `from_carcass_kg`), `DecisionSystem` (Optionen aus `AnimalEncounter`), `LifeModule` (wirksame Temperatur mit
Körperhülle), `LithicForm` (Funktionen nähen, picken, haut, kleiden), `FiberWorkAction` (Sehne drehen), `DepositPartAction` und
`LifeTreeModule.take_animal_piece` (Tierteile ins Wurzelbeet), `InventionChronicle` (Erkenner 1.9), `ConnectionDefinition`
(Methoden `naht`, `bogensehne`), `LivingWorld` (Tieransicht, Tierinspektor).

---

# Ergänzungen aus Alpha 1.10 – Feuer

Details: `docs/plan_alpha_1_10.md`, `docs/physics_model.md`, `docs/work_chains.md`.

## Neues Modul (Alpha 1.10)
| Modul-ID | Datei | Aufgabe | Abschnitt |
|---|---|---|---|
| `technology.fire` | `scripts/modules/fire_module.gd` `FireModule` | `ctx.fire` (`FireSystem`): brennende Stücke, Vegetationsfeuer, Zünden, Wärme und Licht für Wesen, Garen, Holzkohle; Ladereihenfolge 45 (nach der Technik) | `technology.fire` (optional) |

## Neue Teile (Alpha 1.10)
| Teil | Datei | Aufgabe |
|---|---|---|
| Feuer | `scripts/technology/fire_system.gd` `FireSystem` | Verbrennung als begrenzte Reaktion (Abbrand ∝ Oberfläche × Luft), Aufteilung der Energie auf Stück, Nachbarn und Umgebung, Asche und Gase als Zähler, Ausbreitung in Rasterzellen |
| Handlung | `scripts/actions/implementations/fire_action.gd` `FireAction` | Feuerbohrer, Schlagfeuer, Nachlegen, Abdecken, Löschen, Garen, Glut tragen (`params.op`) |
| Verhalten | `scripts/agents/fire_behavior.gd` `FireBehavior` | Optionen für den einen Entscheider der Wesen (wärmen, garen, nachlegen, Gefahr meiden) |
| Werte | `data/config/fire.json`, `data/materials/charcoal.json`, `ash.json`, `pyrite.json`, Block `combustion` in den Stoffdateien | Spielwerte und Brennstoffdaten |

## Änderungen an bestehendem Code (Alpha 1.10, mit Grund)
`ThermalSystem` (`fire_energy_j` als Quelle in der Wärmebilanz), `Metabolism` (`digest_bonus` für Gegartes), `FoodItem` (`cooked`),
`ResourceLedger` (`cooking_loss_kg`: beim Garen verdampftes Wasser), `EatAction`/`FoodStoreSystem` (Gegartes sättigt mehr und hält länger),
`Perception` (nachts kürzere Sicht, am Feuer wieder volle), `LifeModule` (Wärme eines nahen Feuers), `ClimateModule` (ein Blitz zündet
trockenen Brennstoff), `DecisionSystem` (Optionen aus `FireBehavior`), `InventionChronicle` (Erkenner 1.10), `LifeContext` (`fire`, `thermal`).


# Ergänzungen aus Alpha 1.15 – Erz, Verhüttung, Bronze, Bergbau

Details: `docs/plan_alpha_1_15.md`, `docs/metallurgy.md`, `docs/terrain.md` Abschnitt 11.

## Neues Modul (Alpha 1.15)
| Modul-ID | Datei | Aufgabe | Abschnitt |
|---|---|---|---|
| `technology.metallurgy` | `scripts/modules/metallurgy_module.gd` `MetallurgyModule` | `ctx.metallurgy` (`SmeltSystem`); Takt nach den Brennstellen; tut nichts, solange es weder Erz noch gemischte Metalle gibt; hebt alte Funde beim Laden an | `technology.metallurgy` (optional) |

## Neue Teile (Alpha 1.15)
| Teil | Datei | Aufgabe |
|---|---|---|
| Erz | `scripts/technology/ore_system.gd` `OreSystem` | Anteile, Zerkleinern, Waschen, Rösten, Anheben alter Funde |
| Verhütten | `scripts/technology/smelt_system.gd` `SmeltSystem` | Reduktion im Tiegel und offen, Trennen, Schlacke, Mischen, Zementation, Weichglühen, Buchung |
| Legierung | `scripts/technology/alloy_system.gd` `AlloySystem` | berechnete `MaterialDefinition` je Zusammensetzung |
| Metallarbeit | `scripts/technology/metal_craft.gd` `MetalCraft` | zweiteilige Form, Gussstück, Öffnen, Schäften, Dengeln, Löten, Rohr |
| Wissen | `scripts/technology/metal_lore.gd` `MetalLore` | Verfahren nur aus gesehenen oder getanen Vorgängen |
| Verhalten | `scripts/agents/metal_behavior.gd` `MetalBehavior` | Optionen für den einen Entscheider |
| Kette | `scripts/technology/smelt_work.gd` `SmeltWork` | Arbeitskette „verhuetten“ im `WorkSystem` |
| Etagen | `scripts/world/nav_decks.gd` `NavDecks` | zusätzliche Standhöhen unter Decken, dünn besetzt |
| Stollenplan | `scripts/world/dig_planner.gd` | `tunnel_plan`, `ore_plan`, `breakout_plan` |
| Schnittansicht | `scripts/rendering/section_view.gd` `SectionView` | Berg über dem ausgewählten Wesen wegschneiden (Taste X) |
| Göttermenü | `scripts/god/foundry_kit.gd` `FoundryKit` | Gießerei als Geschenk |
| Handlungen | `scripts/actions/implementations/metal_action.gd` | Waschen, Körner lesen, Tiegel abdecken und aufdecken, Schlacke abziehen, Form zusammensetzen und öffnen, schäften, löten, Rohr biegen |

## Änderungen an bestehendem Code (Alpha 1.15, mit Grund)
- `MaterialDefinition` (`melting_range_k`): Legierungen schmelzen über einen Bereich; Reinmetalle rechnen mit denselben Formeln wie vorher.
- `MaterialPiece` (`copy_substance`, `work_hardness`): Anteile bleiben beim Teilen erhalten; Kaltverfestigung wirkt auf die Härte.
- `MaterialProcessSystem`: Schläge auf Erz und Schlacke zerkleinern, Schläge auf eine Metallschneide dengeln; gleiche Schmelzen vereinigt es weiter selbst, gemischte überlässt es `AlloySystem` (Anteile).
- `NavigationService`, `Locomotion`, `Actor.path_floors`, `MoveToAction`: Wege mit Etagen; ohne Etagen derselbe Rechenweg.
- `WorkMotion`, `DropAction`, `PreserveAction`, `StorageSystem`, `BuildingSystem`, `StructureSystem`, `HeavyWork`, `FireSystem` (Asche), `PackAnimal`, `EarthworksSystem`: Ablegen und Haufen auf der Etage
  des Wesens statt auf der Oberfläche darüber.
- `ToolUseSystem.tick`: Ein Holzstab ab 0,45 m Länge bleibt an der Brennstelle am Griff kühl, solange er unter 480 K hat (Holz zersetzt sich noch nicht) – wie bei der Fackel seit 1.10.
- `InventionChronicle`: Erkenner der Metallurgie; Einträge mit geschenktem Gerät sagen das.
- `FireBehavior`: keine Glut nach Hause tragen, solange eine Verhüttungskette läuft.

# Ergänzungen aus Alpha 1.16 – Zeichen, Schrift, Bücher, Maße, Papier

Details: `docs/plan_alpha_1_16.md`, `docs/writing_and_literacy.md`, `docs/documents_and_collections.md`, `docs/knowledge_preservation.md`.

## Neues Modul (Alpha 1.16)
| Modul-ID | Datei | Aufgabe | Abschnitt |
|---|---|---|---|
| `culture.writing` | `scripts/modules/writing_module.gd` `WritingModule` | `ctx.writing` (`WritingSystem`); Takt nach der Gesellschaft: Beschädigung, Trocknen von Papier; tut nichts, solange niemand schreibt, misst oder Papier macht; stellt `ctx.sky_sense` bereit (gesehener Mond) | `culture.writing`, optional |

## Neue Teile (Alpha 1.16)
| Teil | Datei | Aufgabe |
|---|---|---|
| Schreiben und Lesen | `scripts/culture/writing_system.gd` `WritingSystem` | Träger, Werkzeug, Tinte, Verstehen, Wirkung auf den Geist, Bücher, Tageskerbe, Themen |
| Zeichen | `scripts/culture/symbol_system.gd` `SymbolSystem` | Zeichensysteme, Formen, Zahlzeichen |
| Lesekenntnis | `scripts/culture/literacy_system.gd` `LiteracySystem` | Kenntnis je Wesen, Lehren, Entschlüsseln, Vergleichen (Zustand im Geist des Wesens) |
| Aussage ↔ Zeichen | `scripts/culture/document_content.gd` `DocumentContent` | Übersetzung in beide Richtungen, ohne Ergänzen |
| Aufzeichnungen | `scripts/culture/document_system.gd` `DocumentSystem` | Träger, Abschnitte, Lesbarkeit, Beschädigung, Teilen, Prüfung |
| Abschreiben | `scripts/culture/copying_system.gd` `CopyingSystem` | Fehlermodell, Quellenkette |
| Sammlungen | `scripts/culture/knowledge_collection.gd` `KnowledgeCollection` | Ordnung an einem Lagerplatz, Verzeichnis |
| Fassungen | `scripts/culture/procedure_review.gd` `ProcedureReview` | Urteil aus eigenen Ergebnissen |
| Maße | `scripts/culture/measure_system.gd` `MeasureSystem` | Messstab, Balkenwaage, Gewichte, Kalender |
| Papier | `scripts/technology/paper_system.gd` `PaperSystem` | Papier, Papyrus, Pergament, Wasserbilanz |
| Verhalten | `scripts/agents/writing_behavior.gd` `WritingBehavior` | Optionen für den einen Entscheider |
| Handlungen | `scripts/actions/implementations/writing_action.gd`, `measure_action.gd` | 20 Handlungsarten |
| Darstellung | `scripts/generation/sign_texture.gd` `SignTexture` | eine Textur je beschriebener Fläche |
| Fenster | `scripts/ui/document_viewer.gd`, `learning_inspector.gd`, `knowledge_collection_viewer.gd` | Taste I: Spielerdiagnose, Sicht des Wesens, Lernstand, Vergleich, Sammlungen |
| Göttermenü | `scripts/god/writing_kit.gd` `WritingKit` | Schreibplatz als Geschenk |

## Änderungen an bestehendem Code (Alpha 1.16, mit Grund)
- `AbrasionSystem` (`engrave`, `engrave_sharpness`): Rillen gehen über dasselbe Abtragsgesetz wie Schleifen und Schaben; beim Zerteilen meldet es die Anteile an die Aufzeichnungen.
- `MaterialProcessSystem`: Ein Bruch meldet die Teilstücke an die Aufzeichnungen, damit kein Zeichen doppelt oder verloren ist.
- `ProceduralKnowledge` (`record_read`, Herkunft „Aufzeichnung“, vollständige kurze Stoffnamen): Gelesenes ist höchstens „davon gehört“.
- `ActionDefinition`, `ActionExecutor`, `DecisionSystem`, `Practice`, `ActionPoses`: neue Handlungen und Optionen im gemeinsamen System.
- `Perception`: Wer beim Schreiben zusieht, kennt später den Autor.
- `WorkSystem`, `MetalBehavior.near_pieces`, `CeramicsBehavior`, `DigPlanner`, `FireBehavior`: Bekannte Aufzeichnungen sind kein Rohstoff (`WritingSystem.kept`).
- `ExplorationModule.explore_target`: Gebiete mit gelesener Warnung oder eigenem Biss werden gemieden; `AnimalEncounter.note_attack` merkt den Ort.
- `ObjectGenerator`: lose Matten, Netze, Häute und Blätter liegen flach (vorher standen sie auf der Kante).
- `ContextBuilder`: Das Sprachmodell bekommt nur Aussagen, die das Wesen verstanden hat, mit Quelle und Sicherheit.


# Ergänzungen aus Alpha 1.17 – Boote, Weltkarte, Inselwelt

Details: `docs/plan_alpha_1_17.md`, `docs/boats_and_islands.md`.

## Neue Module (Alpha 1.17)
| Modul-ID | Datei | Aufgabe | Abschnitt |
|---|---|---|---|
| `technology.boats` | `scripts/modules/boats_module.gd` `BoatsModule` | `ctx.boats` (`BoatSystem`): Boote, Besatzung, Ladung, Fahrt; tut nichts ohne Boot | optional |
| `world.archipelago` | `scripts/modules/archipelago_module.gd` `ArchipelagoModule` | `ctx.archipelago` (`Archipelago`): Insel als Teil einer Welt, Horizont, Abfahrt, Ankunft; außerhalb einer Inselwelt aus | optional |

## Neue Teile (Alpha 1.17)
| Teil | Datei | Aufgabe |
|---|---|---|
| Physik der Boote | `scripts/technology/boat_physics.gd` `BoatPhysics` | Auftrieb, Freibord, Widerstand, Segel – reine Rechnung |
| Boote | `scripts/technology/boat_system.gd` `BoatSystem` | Bauen, Aushöhlen, Besegeln, Einsteigen, Ladung, Wasserwege, Fahrt |
| Verhalten | `scripts/agents/boat_behavior.gd`, `sea_behavior.gd`, `trade_behavior.gd` | Optionen für den einen Entscheider: Bauen und Ausflüge, Reisen, Tausch |
| Handlungen | `scripts/actions/implementations/boat_action.gd` | bauen, aushöhlen, zu Wasser lassen, ein- und aussteigen, verladen, fahren, aufbrechen |
| Weltkarte | `scripts/world/world_map.gd` `WorldMap` | Felder, Klimazonen, Inseln, Entfernung und Richtung, Kartenvorlagen, Bild |
| Ordner einer Welt | `scripts/world/world_store.gd` `WorldStore` | Verzeichnis, Pfade, Reisedateien; Schreiben über Zwischendatei |
| Insel in der Welt | `scripts/world/archipelago.gd` `Archipelago` | Horizont, Schätzung, Abfahrt, Ankunft, Speichern in fester Reihenfolge, Regel für Überfälle |
| Überfahrt | `scripts/world/sea_leg.gd` `SeaLeg` | Wetter, Fahrt, Stoffwechsel, Essen, Seegang in 30-s-Schritten |
| Umzug von Dingen und Wesen | `scripts/world/cargo_transfer.gd` `CargoTransfer` | Gegenstände, Verbünde, Aufzeichnungen, Zeichensysteme, Wesen mit neuen Nummern; Wissen je Insel ruhend |
| Fernrechner | `scripts/world/far_runner.gd` `FarRunner`, `far_main.gd` `FarMain` | die übrigen Inseln mit demselben Modell in groben Schritten, eigener Prozess |
| Laufende Inselwelt | `scripts/world/world_session.gd` `WorldSession` | Öffnen, Weltzeit, Auftrag an den Fernrechner, Wechsel |
| Fenster | `scripts/ui/world_panel.gd` (Taste N), `world_dialog.gd` (Startbildschirm) | Weltkarte, Stand der Inseln, Boote auf See, Wechsel, neue Welt |
| Göttermenü | `scripts/god/boat_kit.gd` `BoatKit` | Boot als Geschenk |

## Änderungen an bestehendem Code (Alpha 1.17, mit Grund)
- `MapTemplate.load_id`: Kennungen `welt<Startwert>_<Nummer>` werden aus der Weltkarte erzeugt statt aus einer Datei gelesen.
- `GameCalendar.south`, `DayNightSystem`, `SkyModel.star_seed`: Jahreszeiten südlich des Äquators versetzt, derselbe Sternenhimmel für alle Inseln einer Welt.
- `WeatherSystem.blows_to()`: einzige Umrechnung der Windrichtung; `EcologySystem` (Samen) und `FireSystem` benutzen sie jetzt (Fehlerbehebung).
- `LifeSimulation.start_time_s`, `start_empty`: neue Insel zur laufenden Weltzeit, auf Wunsch ohne Wesen. `population_summary` zählt Verreiste getrennt.
- `ResourceLedger`: Posten `exported_kg` und `imported_kg` für Nahrung, die mit Booten geht und kommt.
- `BasicBehavior.choose_food(…, not_cargo)`: Ladung in Booten zählt beim Zusammentragen von Vorrat nicht.
- `ConflictSystem.choose_step`: Ursache „überfall“ (der Räuber droht, greift nur Schwächere an, zieht sonst ab).
- `AbrasionSystem.engrave(…, sharp, chips)`: Späne beim Aushöhlen; Volumen und Abnutzung getrennt.
- `ObjectGenerator`: Boote und Segel aus ihren Teilen, große Stücke gröber, viele Späne als flacher Haufen.
- `MainMenu`: Einstieg „Inselwelt“; startet das Programm mit `--fern=<welt>`, wird es zum Fernrechner.
