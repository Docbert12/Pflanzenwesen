class_name LifeSimulation
extends RefCounted
## Kern der Lebenssimulation (ohne Oberfläche). Wird von der Szene living_world.tscn und von den
## Tests gleichermaßen benutzt – es gibt keinen zweiten Simulationspfad.
##
## Ein Takt (fester Physikschritt, Standard 1/60 s), feste Reihenfolge:
##   1 Simulation.step (Uhr, Wärme/Phasen der Weltmassen) – bei Pause 0 → nur tick_paused der Module
##   2 Module in der Reihenfolge des ModuleRegistry (Alpha 1.1, docs/architecture.md „Module“):
##     core → time.sky → actors (Nachbarraster, Wegsuchbudget) → actions (ActionExecutor) → technology.tools
##     → je Wesen: life (Licht, Photosynthese, Stoffwechsel, Tod) → mind.perception → technology.perception
##       → settlement → mind.decision
##     → social → god → technology (Versuche) → work → communication (KI) → ecology.food (Testoption Nachfüllen)
## Die Reihenfolge entspricht genau der bis v0.6.1 fest verdrahteten; sie ergibt sich jetzt aus den
## Abhängigkeiten der Module. Prüfungen (audit) laufen auf Anforderung, nicht jeden Takt.

var ctx := LifeContext.new()
var sim: Simulation
var db: DefinitionDB
var world: VoxelWorld
var world_cfg: Dictionary
var objects_root: Node3D
var world_object_ids: Array = []     # IDs der Massen von Baum und Pflanzen (Simulation.create_object)
var tree_info: Dictionary = {}
var tree_model: VoxelModel
var tree_node: Node3D
var plant_nodes: Dictionary = {}     # FoodSource-ID -> Node3D (nur Anzeige der Restmenge)
var base_cells := PackedByteArray()  # unverändertes Gelände direkt nach der Erzeugung
var base_hash: String = ""
var footprint: Dictionary = {}       # vom Baum belegte Terrainspalten
var stepping: bool = false           # true während eines Takts (kein Speichern mitten im Takt)
var food_rng := RandomNumberGenerator.new()
var next_refill_t: float = 0.0
var errors: Array = []
var game_ready: bool = false
var workshop: Dictionary = {}        # Testwerkstatt (Prompt 6): Rollen → IDs; leer im normalen Spiel
var perf := {"ticks": 0, "last_tick_us": 0, "sum_us": 0, "max_us": 0, "window": []}
var modules := ModuleRegistry.new()  # Alpha 1.1: Simulationsmodule (Takt, Speicherabschnitte, Messwerte)
var map: MapTemplate                 # Alpha 1.1: Kartenvorlage der aktuellen Welt


## ai_service: anwendungsweite Ollama-Anbindung (LivingWorld: AIService.shared()). Ohne Angabe ist die
## Anbindung AUS – Tests und Werkzeuge laufen dann vollständig lokal und reproduzierbar.
func setup(p_sim: Simulation, p_db: DefinitionDB, p_world: VoxelWorld, p_objects_root: Node3D, ai_service: AIService = null) -> bool:
	sim = p_sim
	db = p_db
	world = p_world
	objects_root = p_objects_root
	errors.clear()
	ctx.sim = sim
	ctx.db = db
	ctx.world = world
	ctx.cfg = db.config("life")
	ctx.mind_cfg = db.config("mind")
	ctx.tech_cfg = db.config("technology")
	world_cfg = db.config("world")
	if ctx.cfg.is_empty():
		errors.append("data/config/life.json fehlt oder ist ungültig.")
	if ctx.mind_cfg.is_empty():
		errors.append("data/config/mind.json fehlt oder ist ungültig.")
	if world_cfg.is_empty():
		errors.append("data/config/world.json fehlt oder ist ungültig.")
	if ctx.tech_cfg.is_empty():
		errors.append("data/config/technology.json fehlt oder ist ungültig.")
	if not errors.is_empty():
		return false
	if world.data == null and world.palette.solid.is_empty():
		if not world.setup(sim, world_cfg, db.config("voxel_palette")):
			errors.append_array(world.errors)
			return false
	ctx.day_night = DayNightSystem.new()
	ctx.day_night.setup(ctx.cfg)
	ctx.day_night.setup_climate(db.config("climate"))   # Alpha 1.3: Klimaprofile und Kalender
	ctx.ledger = ResourceLedger.new()
	ctx.ledger.digest_efficiency = float(ctx.c("metabolism").get("digest_efficiency", 0.8))
	ctx.executor = ActionExecutor.new(ctx)
	ctx.social = SocialInteractionSystem.new()
	ctx.interventions = InterventionSystem.new(ctx)
	ctx.comm = CommunicationSystem.new()
	ctx.ai = AISystem.new(ctx, ai_service)
	ctx.experiments = ExperimentSystem.new()
	ctx.chronicle = InventionChronicle.new()
	ctx.chronicle.load_catalog()
	ctx.work = WorkSystem.new()
	ctx.nav = NavigationService.new()
	ctx.terrain = WorldAccess.new(world)
	if not _register_modules():
		return false
	return true


## Alpha 1.1: die vorhandenen Systeme als Module anmelden. Reihenfolge = Abhängigkeiten der Module.
## Zusätzliche Module (Tests, spätere Versionen) über `extra`; sie werden mit angemeldet und geordnet.
func _register_modules(extra: Array = []) -> bool:
	modules = ModuleRegistry.new()
	if ctx != null:
		ctx.modules = modules
	for m in [CoreModule.new(), ZonesModule.new(), TimeModule.new(), ClimateModule.new(), ActorsModule.new(), ActionsModule.new(), ToolUseModule.new(), LifeModule.new(),
			PerceptionModule.new(), TechPerceptionModule.new(), SettlementModule.new(), DecisionModule.new(), SocialModule.new(),
			GodModule.new(), TechnologyModule.new(), WorkModule.new(), CommunicationModule.new(), FoodModule.new(),
			ExplorationModule.new(), SkyAwarenessModule.new(), WaterModule.new(), EarthworksModule.new(), PlantsModule.new(), FishModule.new(), LifeTreeModule.new(), AnimalsModule.new(), FireModule.new(), FarmModule.new(), CommunityModule.new(), CeramicsModule.new(), MetallurgyModule.new(), SocietyModule.new(), WritingModule.new(), BoatsModule.new(), ArchipelagoModule.new(), MechanicsModule.new()] + extra:
		modules.register(m)
	if not modules.errors.is_empty() or not modules.resolve():
		errors.append_array(modules.errors)
		return false
	modules.setup_all(self, ctx)
	return true


## Meldet ein weiteres Modul an (vor new_game/Laden). false + errors bei Fehler in den Abhängigkeiten.
func add_module(m: SimModule) -> bool:
	if game_ready:
		errors.append("Module können nur vor Spielbeginn angemeldet werden.")
		return false
	if not modules.register(m) or not modules.resolve():
		errors.append_array(modules.errors)
		return false
	m.setup(self, ctx)
	return true


## Gelände, Baum, Pflanzen und Navigation aus Kartenvorlage + Startwert aufbauen (für Neu UND Laden
## identisch). map_id "" = Standardvorlage („lichtung“ = Welt von v0.6.x). false + errors, wenn die
## Vorlage fehlt oder ungültig ist – dann wird nichts erzeugt.
## template: bereits geladene Vorlage (Tests mit Vorlagen im Speicher); sonst wird map_id geladen.
## Alpha 1.4: Blocktyp einer Zelle im ERZEUGTEN Gelände (vor jeder Änderung); −1 = unbekannt.
func base_type_at(c: Vector3i) -> int:
	var d := world.data
	if d == null or not d.in_bounds(c.x, c.y, c.z):
		return -1
	if not base_cells.is_empty():
		return base_cells[c.x + d.size.x * (c.y + d.size.y * c.z)]
	return d.profile_type(c.x, c.y, c.z)


func build_world(world_seed: int, map_id: String = "", template: MapTemplate = null) -> bool:
	var t := template if template != null else MapTemplate.load_id(map_id if map_id != "" else MapTemplate.DEFAULT_ID)
	var mcfg := t.world_cfg(world_cfg) if t.errors.is_empty() else {}
	var terr: Array = t.errors.duplicate()
	if terr.is_empty():
		terr.append_array(t.check_cfg(mcfg))
	if terr.is_empty():
		terr.append_array(ctx.day_night.check_profile(t.climate_profile, DayNightSystem.template_overrides(t.climate, t.latitude_deg)))   # Alpha 1.3 (E1)
	if terr.is_empty():
		var ct = t.climate.get("temperature", {})
		terr.append_array(ClimateModel.check(ct) if typeof(ct) == TYPE_DICTIONARY else ["Kartenvorlage '%s': climate.temperature muss ein Objekt sein." % t.id])
		var co = t.climate.get("organisms", {})
		terr.append_array(ClimateModule.check_organisms(co) if typeof(co) == TYPE_DICTIONARY else ["Kartenvorlage '%s': climate.organisms muss ein Objekt sein." % t.id])
		var ch = t.climate.get("hydrology", {})
		terr.append_array(HydrologySystem.check(ch) if typeof(ch) == TYPE_DICTIONARY else ["Kartenvorlage '%s': climate.hydrology muss ein Objekt sein." % t.id])
		var ctd = t.climate.get("tides", {})
		terr.append_array(TideSystem.check(ctd) if typeof(ctd) == TYPE_DICTIONARY else ["Kartenvorlage '%s': climate.tides muss ein Objekt sein." % t.id])
		var base_td = db.config("climate").get("tides", {})
		terr.append_array(TideSystem.check(base_td) if typeof(base_td) == TYPE_DICTIONARY else ["climate.json: tides muss ein Objekt sein."])
		var cw = t.climate.get("weather", {})
		terr.append_array(WeatherSystem.check(cw) if typeof(cw) == TYPE_DICTIONARY else ["Kartenvorlage '%s': climate.weather muss ein Objekt sein." % t.id])
	if not terr.is_empty():
		errors.append_array(terr)
		return false
	map = t
	world.apply_map_cfg(mcfg)
	ctx.rng_streams.reset(world_seed)
	world.generate(world_seed)
	if world.streamer != null:
		# AP5: gestreamte Welt – keine dichte Kopie; der Spielstand vergleicht je Speicher-Chunk mit der
		# Generatorausgabe, das Grundgelände wird über das Säulenprofil geprüft (RegionStore).
		base_cells = PackedByteArray()
		base_hash = world.data.profile_hash()
	else:
		base_cells = world.data.to_dense()
		base_hash = world.data.hash_sha256()
	for c in objects_root.get_children():
		c.queue_free()
	var r := WorldObjects.spawn(objects_root, sim, db, world, world.cfg, extra_food_spots(world_seed))
	world_object_ids = r["entity_ids"]
	_plants_cache = r["plants"]
	plant_nodes.clear()
	tree_info = r["tree_info"]
	tree_model = r["tree_model"]
	tree_node = r["tree_node"]
	var cs := world.data.cell_size
	footprint = WorldObjects.tree_footprint(tree_model, tree_node.position, cs)
	ctx.nav.setup(world, ctx.cfg, footprint)
	ctx.shade_cols = WorldObjects.crown_shade(tree_model, tree_node.position, cs)
	world.interest_provider = _stream_points
	if not world.terrain_changed.is_connected(_on_terrain_changed):
		world.terrain_changed.connect(_on_terrain_changed)
	tree_info["footprint_cols"] = footprint.size()
	tree_info["shade_cols"] = ctx.shade_cols.size()
	modules.world_built_all()      # Alpha 1.2 (AP8): kartengebundener Modulzustand (Erkundungswissen)
	return true


## Alpha 1.3: Temperatur, Wetter, Mond und Sternbild in einer Zeile für die Übersicht ("" ohne Jahreszeiten).
func sky_summary() -> String:
	if not ctx.day_night.seasons:
		return ""
	var parts: Array = []
	if ctx.climate != null and ctx.climate.enabled:
		parts.append("%.0f °C" % ctx.climate.base_air_c())
		parts.append(str(ctx.climate.weather_text()))
	parts.append(ctx.day_night.sky_text(ctx.now()))
	if ctx.climate != null and ctx.climate.tide_text() != "":
		parts.append(ctx.climate.tide_text())
	return " · ".join(parts)


## Interessenpunkte der Akteure für das Chunk-Streaming (AP3a): lebende Wesen, aufsteigend nach ID.
func _stream_points() -> Array:
	var pts: Array = []
	if world.streamer == null:
		return pts
	var r := float(world.streamer.p["actor_radius_m"])
	var ids := ctx.creatures.keys()
	ids.sort()
	for id in ids:
		var cr: Creature = ctx.creatures[id]
		if cr.alive:
			pts.append(ChunkStreamer.point(cr.position, r))
	return pts


func _on_terrain_changed(cell: Vector3i) -> void:
	ctx.nav.on_terrain_changed(cell)


## Zusätzliche Nahrungsstandorte im Ring um den Baum (deterministisch aus dem Weltstartwert),
## damit der erste Beobachtungszeitraum genug erreichbare Nahrung hat.
func extra_food_spots(world_seed: int) -> Array:
	var fc: Dictionary = ctx.c("food")
	var want := int(fc.get("extra_sources", 20))
	var ring: Array = fc.get("extra_ring_m", [5.0, 13.0])
	var ter := ctx.terrain
	var tc: Vector3i = world.generated["tree_cell"]
	var cs := ter.cell_size()
	var size := ter.size_cells()
	var grass := ter.type_id("grass")
	var used := {}
	for s in world.generated["plant_spots"]:
		used[Vector2i(s["cell"].x, s["cell"].z)] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 9001
	var spots: Array = []
	var tries := 0
	while spots.size() < want and tries < want * 60:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(float(ring[0]), float(ring[1])) / cs
		var x := int(tc.x + cos(a) * r)
		var z := int(tc.z + sin(a) * r)
		if x < 1 or z < 1 or x >= size.x - 1 or z >= size.z - 1 or used.has(Vector2i(x, z)):
			continue
		var h := ter.generated_height(x, z)
		if ter.type_at(Vector3i(x, h - 1, z)) != grass:
			continue
		used[Vector2i(x, z)] = true
		var kind := "bush" if spots.size() % 3 != 2 else ("mushroom_red" if spots.size() % 2 == 0 else "mushroom_brown")
		spots.append({"cell": Vector3i(x, h, z), "kind": kind, "seed": rng.randi(), "extra_food": true})
	return spots


## Alpha 1.6 (D21): Startzahl aus dem Neues-Spiel-Dialog für das nächste new_game (-1 = life_tree.json → start_population).
var start_choice := -1


## Alpha 1.17: das nächste new_game beginnt ohne Wesen (Insel, die erst besiedelt wird).
var start_empty := false

## Alpha 1.17 (W4): Uhrzeit, zu der das nächste new_game beginnt (Sekunden Simulationszeit). Eine später begonnene Insel einer Welt startet
## zur gemeinsamen Weltzeit; 0 = wie bisher.
var start_time_s := 0.0


## Neues Spiel: Welt bauen, Nahrung anlegen, genau initial_population Wesen erzeugen (Alpha 1.5.1: im Profil „kreislauf“
## höchstens so viele, wie die gemessene Tragfähigkeit der Karte trägt – PopulationSpawner.start_count; Alpha 1.6, D21:
## im Profil „kreislauf“ höchstens life_tree.json → start_population, mehr nur durch Nachwuchs).
## map_id: Kartenvorlage aus data/maps ("" = Standard).
func new_game(world_seed: int, map_id: String = "", template: MapTemplate = null) -> Dictionary:
	if start_time_s > 0.0:
		sim.clock.sim_time_s = start_time_s
		start_time_s = 0.0
	if not build_world(world_seed, map_id, template):
		return {"ok": false, "message": "Kartenvorlage nicht ladbar: " + "; ".join(errors)}
	_create_food_sources(world_seed)
	modules.new_game_all()     # Alpha 1.5: Ökosystem (Pflanzen an die Nahrungsquellen binden, Bodenraster)
	var count := int(sim.settings.get("initial_population", 50))
	# Alpha 1.5.1 (Plan F9): Startbevölkerung kleiner Karten an die gemessene Tragfähigkeit koppeln (nur „kreislauf“)
	var cap := PopulationSpawner.start_count(count, map.id, map.ecology_profile, ctx.ecology_cfg("carrying"))
	if int(cap["capacity"]) >= 0:
		ctx.log_event("carrying_capacity", [], {"map": map.id, "capacity": cap["capacity"], "supply_kj": cap["supply_kj"], "need_kj": cap["need_kj"], "requested": count, "count": cap["count"]})
		count = int(cap["count"])
	# Alpha 1.6 (Entscheidung D21): im Profil „kreislauf“ beginnt ein Spiel mit wenigen Wesen; mehr nur durch Nachwuchs
	var ltc: Dictionary = db.config("life_tree")
	# Ausnahme: ausdrücklich feste Bevölkerung (sim.settings.fixed_population, z. B. Leistungs- und Gründungsprüfungen mit 50 Wesen)
	# Wahl im Neues-Spiel-Dialog (start_choice, 1 … population_limit) ersetzt den Standardwert; sie kann nur senken,
	# nie die Tragfähigkeitsgrenze oder initial_population überschreiten.
	var start_n := int(ltc.get("start_population", 0))
	var chosen := start_choice > 0
	if chosen:
		start_n = clampi(start_choice, 1, int(ltc.get("population_limit", 50)))
	if map.ecology_profile == EcologySystem.CYCLE and not bool(sim.settings.get("fixed_population", false)) \
			and start_n > 0 and count > start_n:
		ctx.log_event("start_population", [], {"map": map.id, "requested": count, "count": start_n, "limit": int(ltc.get("population_limit", 50)), "reason": "D21", "chosen": chosen})
		count = start_n
	start_choice = -1
	if start_empty:
		start_empty = false
		count = 0
	var center: Vector3 = tree_node.position
	var sr := PopulationSpawner.spawn(ctx, count, world_seed + int(ctx.c("population").get("seed_offset", 5000)), center)
	if not sr["ok"]:
		errors.append(sr["message"])
		return sr
	next_refill_t = ctx.now() + float(ctx.c("food").get("refill_interval_s", 60.0))
	game_ready = true
	ctx.log_event("new_game", [], {"seed": world_seed, "map": map.id, "creatures": count, "food_sources": ctx.foods.size(), "food_kg": ctx.ledger.initial_kg})
	return sr


## Testwerkstatt (Prompt 6): eigene Welt mit 2 Testwesen und ausdrücklicher Testausrüstung.
func new_workshop(world_seed: int, behavior: bool = false) -> Dictionary:
	var r := TestWorkshop.setup(self, world_seed, behavior)
	if r.get("ok", false):
		ctx.log_event("new_game", [], {"seed": world_seed, "creatures": ctx.creatures.size(), "mode": "testwerkstatt"})
	else:
		errors.append(str(r.get("message", "")))
	return r


## Prompt 6B: Testszene „Werkzeugkette“ (ein Testwesen, Material, Lager, Baustelle, Testofen).
func new_work_scene(world_seed: int, behavior: bool = false) -> Dictionary:
	var r := WorkChainScene.setup(self, world_seed, behavior)
	if r.get("ok", false):
		ctx.log_event("new_game", [], {"seed": world_seed, "creatures": ctx.creatures.size(), "mode": "werkzeugkette"})
	else:
		errors.append(str(r.get("message", "")))
	return r


func _create_food_sources(world_seed: int) -> void:
	var fc: Dictionary = ctx.c("food")
	var kinds: Dictionary = fc.get("kinds", {})
	food_rng.seed = world_seed + 4242
	ctx.ledger.initial_kg = 0.0
	for pl in _plants_from_objects():
		var excel_plant: String = pl["excel_id"]
		if not kinds.has(excel_plant):
			continue
		var k: Dictionary = kinds[excel_plant]
		var food := db.get_def("food", str(k["excel_food_id"]))
		var f := FoodSource.new()
		f.kind = excel_plant
		f.food_id = str(k["excel_food_id"])
		f.display_name = "%s (%s)" % [str(food.get("name", f.food_id)), str(db.get_def("plants", excel_plant).get("name", excel_plant))]
		f.position = pl["position"]
		var rng_kg: Array = k.get("edible_kg", [0.6, 1.0])
		f.initial_kg = snappedf(food_rng.randf_range(float(rng_kg[0]), float(rng_kg[1])), 0.001)
		f.amount_kg = f.initial_kg
		f.energy_j_per_kg = float(food.get("nutrition", 10.0)) * float(fc.get("energy_j_per_kg_per_nutrition_point", 3000.0))
		f.nutrients_g_per_kg = (1.0 - float(food.get("water_content", 0.5))) * float(fc.get("nutrient_g_per_kg_dry_matter", 100.0))
		f.plant_seed = int(pl["spot"]["seed"])
		f.plant_kind = str(pl["kind"])
		sim.add_entity(f, "food_source")
		ctx.foods[f.id] = f
		plant_nodes[f.id] = pl["node"]
		ctx.ledger.initial_kg += f.initial_kg


var _plants_cache: Array = []

func _plants_from_objects() -> Array:
	return _plants_cache


## Bricht Referenzzyklen (LifeContext ↔ ActionExecutor) auf, damit nach Szenenwechsel bzw.
## erneutem Laden nichts im Speicher zurückbleibt.
func dispose() -> void:
	game_ready = false
	if world != null and is_instance_valid(world) and world.terrain_changed.is_connected(_on_terrain_changed):
		world.terrain_changed.disconnect(_on_terrain_changed)
	if ctx.executor != null:
		ctx.executor.running.clear()
		ctx.executor.reservations.clear()
		ctx.executor.history.clear()
		ctx.executor.ctx = null
	ctx.executor = null
	if ctx.interventions != null:
		ctx.interventions.ctx = null
	ctx.interventions = null
	if ctx.ai != null:
		ctx.ai.shutdown("Welt beendet (Neustart, Laden oder Verlassen)")
	ctx.ai = null
	# Navigation und ihre Cluster verweisen aufeinander (seit Alpha 1.2, große Karten): ohne das Lösen blieben beide
	# beim Beenden übrig („resources still in use at exit“).
	if ctx.nav != null:
		ctx.nav.hier.clear()
	ctx.creatures.clear()
	ctx.foreign_bodies.clear()
	ctx.foods.clear()
	ctx.items.clear()
	ctx.material_pieces.clear()
	ctx.assemblies.clear()
	ctx.heaters.clear()
	ctx.storages.clear()
	ctx.structures.clear()
	workshop = {}
	ctx.experiments = null
	ctx.work = null
	modules.dispose_all()
	ctx.terrain = null
	ctx._hash.clear()
	plant_nodes.clear()
	_plants_cache = []


# ── Takt ──────────────────────────────────────────

## Zeitraffer (Alpha 1.3, AP10): rechnet bis zu `count` unveränderte Simulationsschritte von je `dt` nacheinander.
## Jeder Schritt ist derselbe feste Schritt wie bei 1× – der Zeitraffer vergrößert nie den Zeitschritt, deshalb
## bleiben alle Bilanzen und der ganze Ablauf genau wie ohne Zeitraffer (Prompt 13 §9). Ist das Rechenbudget
## (Millisekunden, < 0 = ohne Grenze) aufgebraucht, hört die Schleife auf: das Spiel wird dann langsamer als
## gewünscht, nie ungenauer. Rückgabe: Anzahl der gerechneten Schritte (mindestens 1, in der Pause 0).
func step_many(dt: float, count: int, budget_ms: float = -1.0) -> int:
	if not game_ready or sim.clock.paused:
		step(dt)
		return 0
	var t0 := Time.get_ticks_usec()
	var n := 0
	for i in maxi(1, count):
		step(dt)
		n += 1
		if budget_ms >= 0.0 and float(Time.get_ticks_usec() - t0) / 1000.0 >= budget_ms:
			break
	return n


func step(dt: float) -> void:
	if not game_ready:
		return
	var t0 := Time.get_ticks_usec()
	var sdt := sim.step(dt)
	if sdt <= 0.0:
		modules.tick_paused_all()   # Pause: nur Netzwerk der KI, keine neuen Anfragen, nichts anwenden
		return
	stepping = true
	var ids := ctx.creatures.keys()
	ids.sort()
	modules.tick_all(sdt, ids, ctx.creatures)
	world.stream_sim_tick(sdt)   # AP3a: Chunk-Spalten um die Akteure laden (Lesen ist auch ungeladen gleich)
	stepping = false
	var us := Time.get_ticks_usec() - t0
	perf["ticks"] += 1
	perf["last_tick_us"] = us
	perf["sum_us"] += us
	perf["max_us"] = maxi(int(perf["max_us"]), us)
	var win: Array = perf["window"]
	win.append(us)
	if win.size() > 120:
		win.pop_front()


## Testoption (nur sichtbar per Schalter): füllt jede Quelle bis höchstens zur Startmenge auf.
func refill_test(kg: float) -> float:
	var total := 0.0
	for fid in ctx.foods:
		var f: FoodSource = ctx.foods[fid]
		var add := minf(kg, f.initial_kg - f.amount_kg)
		if add > 0.0:
			f.amount_kg += add
			f.refilled_kg += add
			total += add
	ctx.ledger.refill_kg += total
	ctx.log_event("test_refill", [], {"kg": total, "note": "TESTOPTION – im normalen Spiel aus"}, "warning")
	return total


# ── Zusammenfassungen und Prüfungen ───────────────

func population_summary() -> Dictionary:
	var alive := 0
	var dead := 0
	var away := 0
	var hunger := 0.0
	var states := {}
	for id in ctx.creatures:
		var cr: Creature = ctx.creatures[id]
		if cr.alive:
			alive += 1
			hunger += cr.metabolism.hunger()
			states[cr.behavior_state] = int(states.get(cr.behavior_state, 0)) + 1
		elif cr.death.has("verreist") and not bool(cr.death.get("verschollen", false)):          # Alpha 1.17: mit dem Boot unterwegs oder auf einer anderen Insel
			away += 1
		else:
			dead += 1
	var food := 0.0
	var food_free := 0.0
	var nonempty := 0
	for fid in ctx.foods:
		var f: FoodSource = ctx.foods[fid]
		food += f.amount_kg
		food_free += f.available_kg()
		if f.amount_kg > 1e-6:
			nonempty += 1
	var ground_items := 0
	for iid in ctx.items:
		if ctx.items[iid].carrier_id == 0:
			ground_items += 1
	return {"alive": alive, "dead": dead, "away": away, "avg_hunger": hunger / maxf(alive, 1), "states": states, "food_kg": food, "food_free_kg": food_free,
		"food_sources": ctx.foods.size(), "food_sources_nonempty": nonempty, "items": ctx.items.size(), "ground_items": ground_items,
		"time_s": ctx.now(), "clock": ctx.day_night.clock_text(ctx.now()), "phase": ctx.day_night.phase_name(ctx.now()),
		"light": ctx.day_night.light(ctx.now()), "date": ctx.day_night.date_text(ctx.now()), "sky": sky_summary(), "running_actions": ctx.executor.running.size(), "reservations": ctx.executor.reservations.size()}


## Vollständige Konsistenzprüfung. Leere Liste = in Ordnung.
func audit() -> Array:
	var p: Array = ctx.executor.audit()
	var err := ctx.ledger.balance_error(ctx)
	if absf(err) > 1e-6:
		p.append("Nahrungsbilanz weicht um %s kg ab" % str(err))
	for id in ctx.creatures:
		var cr: Creature = ctx.creatures[id]
		var eb := cr.metabolism.energy_balance_error()
		if absf(eb) > 1e-3 * maxf(1.0, cr.metabolism.energy_capacity_j):
			p.append("Wesen #%d: Energiebilanz weicht um %.4f J ab" % [id, eb])
		if cr.metabolism.energy_j < -1e-9 or cr.metabolism.nutrients_g < -1e-9:
			p.append("Wesen #%d: negativer Speicher" % id)
		if not is_finite(cr.position.x) or not is_finite(cr.position.y) or not is_finite(cr.position.z):
			p.append("Wesen #%d: ungültige Position" % id)
		if cr.carried_item_id != 0:
			if not ctx.items.has(cr.carried_item_id):
				p.append("Wesen #%d trägt fehlenden Gegenstand #%d" % [id, cr.carried_item_id])
			elif ctx.items[cr.carried_item_id].carrier_id != id:
				p.append("Wesen #%d: Trägerverweis inkonsistent" % id)
			if not cr.alive:
				p.append("Totes Wesen #%d trägt noch etwas" % id)
		if not sim.registry.has_id(id):
			p.append("Wesen #%d nicht registriert" % id)
		for q in cr.memory.audit() + cr.beliefs.audit():
			p.append("Wesen #%d: %s" % [id, q])
		if cr.memory.entries.size() > int(ctx.m("memory").get("capacity", 64)) or cr.beliefs.items.size() > int(ctx.m("beliefs").get("capacity", 32)) + 1 \
				or cr.relations.rel.size() > int(ctx.m("relationships").get("capacity", 24)):
			p.append("Wesen #%d: Geistesspeicher über Kapazität" % id)
	p.append_array(modules.audit_all())   # Technik (Gegenstände), Lager/Bauwerke, Arbeitsketten
	for iid in ctx.items:
		var it: FoodItem = ctx.items[iid]
		if it.reserved_by != 0 and not ctx.executor.reservations.has(it.reserved_by):
			p.append("Gegenstand #%d: Reservierung %d ohne Besitzer" % [iid, it.reserved_by])
		if it.mass_kg < -1e-12:
			p.append("Gegenstand #%d: negative Masse" % iid)
		if it.carrier_id != 0:
			var c := ctx.creature(it.carrier_id)
			if not PackAnimal.holds(ctx, it.carrier_id, int(iid)) and (c == null or c.carried_item_id != iid):      # Alpha 1.11: Last am Tier
				p.append("Gegenstand #%d: Träger #%d hält ihn nicht" % [iid, it.carrier_id])
	return p


# ── Entwicklermodus (Testeingriffe, klar gekennzeichnet) ──────

func dev_body_change(id: int, op: String, side: String = "r", material_id: String = "wood") -> Dictionary:
	var cr := ctx.creature(id)
	if cr == null:
		return {"ok": false, "message": "Kein Wesen #%d." % id}
	if not cr.alive:
		return {"ok": false, "message": "Wesen #%d ist tot." % id}
	var r: Dictionary
	match op:
		"remove_forearm":
			r = cr.plan.remove_forearm(side)
			if r.get("ok", false):
				ctx.publish({"type": "injury_visible", "actor": 0, "target": cr.id, "position": cr.position,
					"consequences": {"sichtbar": "Unterarm fehlt", "ursache_sichtbar": false}}, "warning")
		"attach_prosthesis":
			r = cr.plan.attach_prosthesis(side, material_id, sim.materials)
		"injure_leg":
			var pid := "leg_%s_upper" % side if cr.plan.is_present("leg_%s_lower" % side) == false else "leg_%s_lower" % side
			if not cr.plan.is_present(pid):
				return {"ok": false, "message": "Bein %s nicht vorhanden." % side}
			r = cr.health.damage_part(cr.plan, pid, float(ctx.c("health").get("leg_injury_damage", 0.6)), "Entwicklermodus", ctx.now(), true)
			if r.get("ok", false):
				BodyInlay.drop_broken(ctx, cr, r.get("broken", []))
				ctx.publish({"type": "injury_visible", "actor": 0, "target": cr.id, "position": cr.position,
					"consequences": {"teil": pid, "sichtbar": "verletztes Bein", "ursache_sichtbar": false}}, "warning")
				r["message"] = "%s Schaden jetzt %.0f %%%s" % [pid, float(r["damage"]) * 100, " – Teil verloren" if not r["removed"].is_empty() else ""]
		"remove_leaf":
			r = cr.plan.remove_leaf()
		"add_leaf":
			r = cr.plan.add_leaf()
		"kill":
			cr.die("Entwicklermodus: getötet", ctx)
			return {"ok": true, "message": "Wesen #%d getötet (Testeingriff)." % id}
		_:
			return {"ok": false, "message": "Unbekannter Eingriff '%s'." % op}
	if not r.get("ok", false):
		return r
	after_body_change(cr, "Entwicklermodus: %s %s" % [op, side])
	ctx.log_event("dev_body_change", [id], {"op": op, "side": side, "material": material_id, "result": str(r.get("message", r.get("id", "")))}, "warning")
	if not r.has("message"):
		r["message"] = "%s ausgeführt." % op
	return r


## Nach jeder Körperänderung: Fähigkeiten/Masse neu, laufende Handlung prüfen, ggf. Gegenstand ablegen.
func after_body_change(cr: Creature, reason: String) -> void:
	cr.refresh_body(ctx)
	if cr.carried_item_id != 0 and float(cr.caps.get("grasp", 0.0)) <= 0.0:
		if ctx.executor.running.has(cr.id):
			ctx.executor.cancel(cr.id, "body_changed", "Körperänderung: " + reason)
		var it: FoodItem = ctx.items.get(cr.carried_item_id, null)
		if it != null:
			it.carrier_id = 0
			it.position = cr.position + Vector3(0, 0.05, 0)
			ctx.log_event("item_dropped", [cr.id, it.id], {"reason": "Greiffähigkeit verloren"}, "warning")
		cr.carried_item_id = 0
	if cr.held_object_id != 0:
		# Prompt 6B: auch die haltende Seite bzw. die zweite Hand beim Tragen mit beiden Händen prüfen
		var gs: Dictionary = cr.caps.get("grasp_by_side", {})
		var lost := float(cr.caps.get("grasp", 0.0)) <= 0.0
		if cr.hold_mode == "two" and ToolUseSystem.grasp_hands(cr) < 2:
			lost = true
		elif cr.hold_mode != "two" and cr.hold_side != "" and float(gs.get(cr.hold_side, 0.0)) <= 0.0:
			lost = true
		if lost:
			if ctx.executor.running.has(cr.id):
				ctx.executor.cancel(cr.id, "body_changed", "Körperänderung: " + reason)
			ToolUseSystem.release(ctx, cr, "Greiffähigkeit verloren")
	if ctx.executor.running.has(cr.id):
		var a: GameAction = ctx.executor.running[cr.id]
		var v := ctx.executor.validator.check_capabilities(a, cr)
		if not v.ok:
			ctx.executor.cancel(cr.id, "body_changed", v.message)
	if not cr.caps.get("can_walk", false):
		cr.behavior_reason = "Gehen nicht möglich: " + str(cr.caps.get("walk_reason", ""))
