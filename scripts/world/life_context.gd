class_name LifeContext
extends RefCounted
## Gemeinsamer Zugriff der Lebenssysteme auf Welt und Entitäten (keine eigene Logik,
## keine Node-Referenzen außer der VoxelWorld). Alle Entitäten sind zusätzlich im
## EntityRegistry der Simulation registriert (eine ID-Vergabe für alles).

var sim: Simulation
var db: DefinitionDB
var cfg: Dictionary                 # data/config/life.json
var mind_cfg: Dictionary            # data/config/mind.json
var social: SocialInteractionSystem
var interventions: InterventionSystem
var comm: CommunicationSystem         # Gespräche (Prompt 5)
var ai: AISystem                      # Modellanbindung dieser Welt (Prompt 5); arbeitet auch ausgeschaltet
var world: VoxelWorld
var terrain: WorldAccess              # Alpha 1.1: einziger Geländezugriff außerhalb der Welt-Schicht
var rng_streams := RngStreams.new()   # Alpha 1.1: Zufallsströme je Modul (neue Module)
var perceived_actor_id: int = 0       # Wesen, das in diesem Simulationsbild gerade wahrgenommen hat (0 = keines)
var nav: NavigationService
var exploration                       # Alpha 1.2 (AP8): ExplorationModule (Erkundungswissen); untypisiert gegen Typzyklen
var zones                             # Alpha 1.2 (AP9): ZonesModule (Simulationszonen A/B/C); untypisiert gegen Typzyklen
var climate                           # Alpha 1.3 (AP4): ClimateModule (Temperatur an jedem Ort); untypisiert gegen Typzyklen
var earthworks                        # Alpha 1.4 (AP3): EarthworksSystem (Abbau, Schüttgut, Funde); untypisiert gegen Typzyklen
var ecology                           # Alpha 1.5 (AP8): EcologySystem (Profil, Pflanzen); untypisiert gegen Typzyklen
var fish                              # Alpha 1.5.1 (AP2): FishSystem (Fische je Gewässer); untypisiert gegen Typzyklen
var fish_module                       # Alpha 1.5.1 (AP2): FishModule (Fang → Portion)
var foreign_bodies: Dictionary = {}   # Alpha 1.7 (D22): IDs der Wesen mit Fremdteilen (Creature.refresh_body); leer = niemand
var life_trees                        # Alpha 1.6: LifeTreeModule (Lebensbäume, Nachwuchs, Abstammung); untypisiert gegen Typzyklen
var day_night: DayNightSystem
var executor: ActionExecutor
var ledger: ResourceLedger
var creatures: Dictionary = {}      # id -> Creature
var animals: Dictionary = {}        # Alpha 1.9: id -> Animal (Modul ecology.animals; leer ohne Tiere)
var animals_sys = null              # Alpha 1.9: AnimalSystem (ctx.animals_sys), null ohne Modul
var fire = null                     # Alpha 1.10: FireSystem (ctx.fire), null ohne Modul
var farm = null                     # Alpha 1.11: FarmSystem (ctx.farm), null ohne Modul
var community = null                # Alpha 1.12: CommunityModule (Projekte, Ansprüche, Tausch), null ohne Modul
var projects = null                 # Alpha 1.12: ProjectSystem
var kilns = null                    # Alpha 1.13: KilnSystem (Brennstellen, Ton- und Kalkbuch), null ohne Modul
var writing = null                  # Alpha 1.16: WritingSystem (Zeichen, Aufzeichnungen, Sammlungen, Maße, Papier), null ohne Modul
var boats = null                    # Alpha 1.17: BoatSystem (ctx.boats), null ohne Modul
var mechanics = null                # Alpha 1.18: MechanicsSystem (ctx.mechanics), null ohne Modul
var archipelago = null              # Alpha 1.17: Archipelago (Inselwelt), null in einem Einzelspiel
var sky_sense = null                # Alpha 1.16: SkyAwarenessModule (was jedes Wesen vom Himmel gesehen hat), für das Kerbholz
var metallurgy = null               # Alpha 1.15: SmeltSystem (Verhüttung, Mischen, Weichglühen, Buch), null ohne Modul
var claims = null                   # Alpha 1.12: OwnershipClaims
var trades = null                   # Alpha 1.12: TradeSystem
var society = null                  # Alpha 1.14: SocietyModule (Gemeinschaften, Regeln, Konflikte, Fürsorge), null ohne Modul
var ferment = null                  # Alpha 1.11 (D19): FermentSystem (Gären, Salz, Bienen, Öl) – ctx.ferment, null ohne Modul
var modules = null                  # Alpha 1.11: Modulregister (für Handlungen, die ein Modul brauchen)
var thermal: ThermalSystem:         # Alpha 1.10: Abkürzung auf die Wärmebilanz der Simulation
	get:
		return sim.thermal if sim != null else null
var foods: Dictionary = {}          # id -> FoodSource
var items: Dictionary = {}          # id -> FoodItem
var shade_cols: Dictionary = {}     # Vector2i -> true (unter Baumkrone)
var dev_mode: bool = false
var _hash: Dictionary = {}          # Raster 1 m → Wesen-IDs (Nachbarsuche, je Takt neu)
var refill_enabled: bool = false    # sichtbare Testoption, im normalen Spiel aus
var material_pieces: Dictionary = {}   # id -> MaterialPiece (Göttereingriffe, Testwerkstatt, Bruch, Guss)
var assemblies: Dictionary = {}        # id -> Assembly (zusammengesetzte Gegenstände, Prompt 6)
var heaters: Dictionary = {}           # id -> TestHeater (nur Testausrüstung)
var experiments: ExperimentSystem      # Versuche, Verfahrenswissen-Verbuchung (Prompt 6)
var chronicle: InventionChronicle      # Alpha 1.8: Erfindungs-Chronik (Spielerwissen)
var ladders: Dictionary = {}           # Alpha 1.8: aufgestellte Leitern (Verbund-ID → {low, high, pos})
var storages: Dictionary = {}          # id -> StoragePlace (Prompt 6B: reale Lagerplätze)
var structures: Dictionary = {}        # id -> Structure (Prompt 6B: Baustellen/Einzelbauwerke)
var work: WorkSystem                   # Arbeitsketten aus eigenem Bedarf (Prompt 6B)
var tech_cfg: Dictionary = {}          # data/config/technology.json
var last_observers: Array = []          # Diagnose: Beobachter des zuletzt verteilten Ereignisses
var observation_stats: Dictionary = {}  # Zähler: verteilte Ereignisse, Sichtprüfungen, Beobachtungen
var food_grid: Dictionary = {}          # Alpha 1.5.1: Raster 4 m → IDs der Nahrungsquellen (Quellen stehen fest; Wahrnehmung)
var food_grid_n: int = -1               # Anzahl der Quellen beim letzten Aufbau (−1 = nie gebaut)
var food_grid_t: float = -1.0e9         # Zeitpunkt des letzten Aufbaus


func now() -> float:
	return sim.clock.sim_time_s


func c(section: String) -> Dictionary:
	return cfg.get(section, {})


func m(section: String) -> Dictionary:
	return mind_cfg.get(section, {})


func tc(section: String) -> Dictionary:
	return tech_cfg.get(section, {})


## Protokolliert ein Ereignis (Weltfakt) und verteilt es als Beobachtung an die Wesen, die es
## tatsächlich wahrnehmen können (Perception.broadcast). Rückgabe: Ereignis-Sequenznummer.
## ev: {"type", "actor", "target", "position": Vector3, "consequences": {}, "visibility_m"}
func publish(ev: Dictionary, severity: String = "info") -> int:
	var ids: Array = []
	for k in ["actor", "target"]:
		if int(ev.get(k, 0)) != 0:
			ids.append(int(ev[k]))
	var p: Vector3 = ev.get("position", Vector3.ZERO)
	var data: Dictionary = ev.get("consequences", {}).duplicate()
	data["pos"] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
	var entry := sim.event_log.add(str(ev["type"]), ids, data, severity)
	ev["seq"] = int(entry["seq"])
	ev["t"] = now()
	if chronicle != null:
		chronicle.on_event(self, ev)
	Perception.broadcast(self, ev)
	return ev["seq"]


## Routineereignisse (Start/Erfolg einer Handlung, Reservierungen) erscheinen nicht im gemeinsamen,
## begrenzten Ereignisprotokoll, sonst verdrängen 50 Wesen alle anderen Einträge in Sekunden.
## Alle Handlungsergebnisse stehen vollständig im begrenzten ActionExecutor.history.
const ROUTINE_EVENTS := ["action_started", "action_succeeded", "reservation_created", "reservation_released", "item_removed"]
var log_routine: bool = false


func log_event(type: String, ids: Array, data: Dictionary, severity: String = "info") -> void:
	if not log_routine and type in ROUTINE_EVENTS:
		return
	sim.event_log.add(type, ids, data, severity)


## Position einer Entität (Wesen, Nahrungsquelle, Gegenstand) oder null.
func position_of(id: int):
	if creatures.has(id):
		return creatures[id].position
	if not animals.is_empty() and animals.has(id):
		return animals[id].position
	if foods.has(id):
		return foods[id].position
	if items.has(id):
		var it: FoodItem = items[id]
		if it.carrier_id != 0 and creatures.has(it.carrier_id):
			return creatures[it.carrier_id].position
		return it.position
	if material_pieces.has(id):
		return material_pieces[id].position
	if assemblies.has(id):
		return assemblies[id].position
	if heaters.has(id):
		return heaters[id].position
	if storages.has(id):
		return storages[id].position
	if structures.has(id):
		return structures[id].position
	# Alpha 1.9: Kadaver (Ziel von Zerlegen und Fressen)
	if animals_sys != null and animals_sys.carcasses.has(id):
		return animals_sys.carcasses[id].position
	return null


func creature(id: int) -> Creature:
	return creatures.get(id, null)


## Alpha 1.9: Akteur (Pflanzenwesen oder Tier) zur ID, sonst null.
func actor(id: int) -> Actor:
	var c: Actor = creatures.get(id, null)
	if c == null and not animals.is_empty():
		c = animals.get(id, null)
	return c


func animal(id: int) -> Animal:
	return animals.get(id, null)


## Neuen Gegenstand (Nahrungsportion) anlegen und registrieren.
## Alpha 1.5.1: Mitte des Lebensbaums am Boden (Ort für Vorräte; ohne Welt der Nullpunkt).
func tree_center() -> Vector3:
	if world != null and world.generated.has("tree_cell"):
		var tc: Vector3i = world.generated["tree_cell"]
		var cs := terrain.cell_size()
		return Vector3((float(tc.x) + 0.5) * cs, float(tc.y) * cs, (float(tc.z) + 0.5) * cs)
	return Vector3.ZERO


## Alpha 1.5.1: Abschnitt der Ökosystem-Konfiguration (data/config/ecology.json), z. B. "fish" oder "stores".
func ecology_cfg(section: String) -> Dictionary:
	return db.config("ecology").get(section, {}) if db != null else {}


func create_item(food_props: Dictionary, mass_kg: float, carrier_id: int, pos: Vector3, source_id: int) -> FoodItem:
	var it := FoodItem.new()
	it.food_id = str(food_props.get("food_id", ""))
	it.kind = str(food_props.get("kind", ""))
	it.energy_j_per_kg = float(food_props.get("energy_j_per_kg", 0.0))
	it.nutrients_g_per_kg = float(food_props.get("nutrients_g_per_kg", 0.0))
	it.mass_kg = mass_kg
	it.carrier_id = carrier_id
	it.position = pos
	it.source_id = source_id
	sim.add_entity(it, "food_item")
	items[it.id] = it
	return it


func remove_item(id: int, reason: String) -> void:
	if not items.has(id):
		return
	FoodStoreSystem.forget_item(self, id)     # Alpha 1.5.1: Vorrat führt die Portion nicht mehr
	items.erase(id)
	sim.remove_object(id)
	log_event("item_removed", [id], {"reason": reason})


func distance_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Räumliches Raster der lebenden Wesen (1-m-Zellen), einmal je Takt neu aufgebaut.
func rebuild_spatial_hash() -> void:
	_hash.clear()
	for id in creatures:
		var cr: Creature = creatures[id]
		if not cr.alive and (cr.death.has("im_baum") or cr.death.has("verreist")):       # Alpha 1.14 (D23): vom Lebensbaum aufgenommen; Alpha 1.17: über das Meer – kein Körper mehr auf dieser Insel
			continue
		var k := Vector2i(floori(cr.position.x), floori(cr.position.z))
		if not _hash.has(k):
			_hash[k] = []
		_hash[k].append(id)


func nearby_creatures(pos: Vector3, r: float) -> Array:
	var res: Array = []
	var k := Vector2i(floori(pos.x), floori(pos.z))
	var n := ceili(r)
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var cell = _hash.get(k + Vector2i(dx, dz), null)
			if cell != null:
				res.append_array(cell)
	return res
