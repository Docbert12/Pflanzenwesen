class_name Animal
extends Actor
## Alpha 1.9 (Roadmap Muss 1–7, Prompt 8 §7–10): ein Wildtier. Körper, Stoffwechsel, Gesundheit, Bewegung und
## Handlungen aus der gemeinsamen Akteursbasis `Actor`; Entscheider ist `AnimalBehavior` (genau einer je Tier).
## Kein Geist wie bei den Wesen: begrenzte Erinnerung an Futterplätze und an Individuen (Gefahr), Verhaltenstendenz
## (Mut), Fortpflanzungszustand, Stufe mit Fortschritt aus tatsächlich gefressener Menge.

var species_id: String = ""          # Spielart (data/config/animals.json → species)
var sex: String = "f"                # "f" | "m"
var born_t: float = 0.0
var stage: int = 0                   # Index in species.stages
var stage_progress := {"plant_kg": 0.0, "meat_kg": 0.0}
var genes: Dictionary = {}           # size_factor, speed_factor (vererbbar, MutationSystem)
var boldness: float = 0.5            # Verhaltenstendenz 0..1 (Flucht früh … spät)
var size: float = 1.0                # Körpergröße relativ zur Stufe (Jungtier < 1, wächst mit Energie)
var food_places: Array = []          # [{pos: [x,y,z], t, kind}] höchstens memory_places
var known: Dictionary = {}           # id -> {threat 0..1, t} (relevante Individuen, höchstens memory_individuals)
var taste: Dictionary = {}           # Plan T21: Erfahrung mit Pflanzenwesen als Beute {"bites", "until_t"} – kein Fleisch
var no_way: Array = []               # Stellen, zu denen es zuletzt keinen Weg fand [[x, z, gilt bis t]] (höchstens no_way_max)
var repro := {"pregnant_until": -1.0, "father": 0, "ready_t": 0.0, "births": 0, "litter": 0}
var parents: Array = []
var generation: int = 0
var home := Vector3.ZERO             # Mitte des Reviers
var target_id: int = 0               # Beute/Partner/Kadaver, auf den das Verhalten gerade zielt
var chase_since_t: float = -1.0
var book := {"eaten_kg": 0.0, "eaten_plant_kg": 0.0, "eaten_meat_kg": 0.0, "grown_kg": 0.0, "born_kg": 0.0, "dung_kg": 0.0, "birth_j": 0.0, "growth_j": 0.0}
var herd_id: int = 0                 # Alpha 1.9 (Plan T14): Mitglied einer Herde in der Fernsimulation (0 = Einzeltier)
var herd_offset := Vector3.ZERO      # Lage relativ zur Herdenmitte (für die Rückkehr als Einzeltier)
var visible: Array = []              # letzte Wahrnehmung [{id, kind, d, species}] (nur Diagnose/Inspektor)
var mcfg: Dictionary = {}            # Stoffwechselwerte der Art (nicht gespeichert, aus animals.json)
var carry: Dictionary = {}           # Alpha 1.11: {"gear": Verbund-ID des Geschirrs, "load": [IDs]} (leer = trägt nichts)


func actor_kind() -> String:
	return "animal"


## Alpha 1.15: Höhe über dem Boden [m] – ob ein Tier in einen Gang passt.
func body_height_m() -> float:
	return AnimalBody.height_m(plan) * 1.15 if plan != null else 0.5


func species_def(ctx: LifeContext) -> Dictionary:
	return ctx.animals_sys.species(species_id) if ctx.animals_sys != null else {}


func stage_def(ctx: LifeContext) -> Dictionary:
	var st: Array = species_def(ctx).get("stages", [])
	return st[clampi(stage, 0, st.size() - 1)] if not st.is_empty() else {}


func refresh_body(ctx: LifeContext) -> void:
	caps = AnimalBody.capabilities(plan, health)
	if growth < 1.0:
		caps["locomotion"] = float(caps.get("locomotion", 0.0)) * (0.5 + 0.5 * growth)
	mass_kg = plan.total_mass(ctx.sim.materials)
	metabolism.update_capacity(mass_kg, {"metabolism": mcfg})
	body_version += 1


func speed_m_s(ctx: LifeContext) -> float:
	if not alive or not caps.get("can_walk", false):
		return 0.0
	var sd := stage_def(ctx)
	var s := float(sd.get("speed_m_s", 1.0)) * float(caps.get("locomotion", 0.0)) * float(genes.get("speed_factor", 1.0))
	if goal.get("fast", false):
		s *= float(species_def(ctx).get("behavior", {}).get("sprint_factor", 1.6))
	if metabolism.energy_fraction() < 0.1:
		s *= 0.6
	# Alpha 1.11: Last verlangsamt (bis carrying.slow_at_full bei voller Tragfähigkeit)
	if not carry.is_empty() and ctx.animals_sys != null:
		s *= PackAnimal.speed_factor(ctx, self)
	if pull_id != 0:
		s *= pull_factor          # Alpha 1.18: zieht einen Karren
	return s


func on_action_finished(a: GameAction, ctx: LifeContext) -> void:
	last_result = {"type": a.type, "status": a.status, "code": a.result_code, "message": a.result_message, "t": ctx.now(), "target": a.target_id}
	next_decision_t = minf(next_decision_t, ctx.now() + 0.2)
	if ctx.animals_sys != null:
		ctx.animals_sys.on_action_finished(self, a)


func die(cause: String, ctx: LifeContext) -> void:
	if not alive:
		return
	if ctx.animals_sys != null:
		ctx.animals_sys.on_death(self, cause)


func to_dict() -> Dictionary:
	return {"id": id, "name": display_name, "species": species_id, "sex": sex, "born_t": born_t, "stage": stage,
		"stage_progress": stage_progress.duplicate(), "genes": genes.duplicate(), "boldness": boldness, "size": size, "growth": growth,
		"plan": plan.to_dict(), "health": health.to_dict(), "metabolism": metabolism.to_dict(),
		"position": [position.x, position.y, position.z], "heading": heading, "alive": alive, "death": death.duplicate(true),
		"food_places": food_places.duplicate(true), "known": _int_keys_out(known), "repro": repro.duplicate(),
		"parents": parents.duplicate(), "generation": generation, "home": [home.x, home.y, home.z],
		"behavior_state": behavior_state, "behavior_reason": behavior_reason, "goal": goal.duplicate(true),
		"target_id": target_id, "chase_since_t": chase_since_t, "book": book.duplicate(), "stats": stats.duplicate(),
		"rng": str(rng.state), "rng_seed": str(rng.seed), "next_decision_t": next_decision_t, "next_perception_t": next_perception_t}.merged(
			{"herd": herd_id, "herd_offset": [herd_offset.x, herd_offset.y, herd_offset.z]} if herd_id != 0 else {}).merged(
			{"carry": carry.duplicate(true)} if not carry.is_empty() else {}).merged(
			{"taste": taste.duplicate()} if not taste.is_empty() else {}).merged(
			{"no_way": no_way.duplicate(true)} if not no_way.is_empty() else {})


static func _int_keys_out(d: Dictionary) -> Dictionary:
	var o := {}
	for k in d:
		o[str(k)] = d[k].duplicate() if d[k] is Dictionary else d[k]
	return o


static func from_dict(d: Dictionary, materials: MaterialRegistry) -> Dictionary:
	var a := Animal.new()
	var errs: Array = []
	a.id = int(d.get("id", 0))
	a.display_name = str(d.get("name", ""))
	a.species_id = str(d.get("species", ""))
	a.sex = str(d.get("sex", "f"))
	a.born_t = float(d.get("born_t", 0.0))
	a.stage = int(d.get("stage", 0))
	for k in d.get("stage_progress", {}):
		a.stage_progress[k] = float(d["stage_progress"][k])
	a.genes = d.get("genes", {}).duplicate()
	a.boldness = float(d.get("boldness", 0.5))
	a.size = float(d.get("size", 1.0))
	a.growth = float(d.get("growth", 1.0))
	var pr := BodyPlan.from_dict(d.get("plan", {}), materials)
	if not pr.get("ok", false):
		errs.append("Körperplan: %s" % str(pr.get("errors", [])))
	else:
		a.plan = pr["plan"]
	a.health = Health.from_dict(d.get("health", {}))
	a.metabolism = Metabolism.from_dict(d.get("metabolism", {"energy_j": 0.0, "energy_capacity_j": 1.0, "nutrients_g": 0.0, "nutrient_capacity_g": 1.0}))
	var p: Array = d.get("position", [0, 0, 0])
	a.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
	a.heading = float(d.get("heading", 0.0))
	a.alive = bool(d.get("alive", true))
	a.death = d.get("death", {}).duplicate(true)
	a.food_places = d.get("food_places", []).duplicate(true)
	for k in d.get("known", {}):
		a.known[int(k)] = d["known"][k].duplicate() if d["known"][k] is Dictionary else d["known"][k]
	for k in d.get("repro", {}):
		a.repro[k] = d["repro"][k]
	a.repro["father"] = int(a.repro.get("father", 0))
	a.repro["births"] = int(a.repro.get("births", 0))
	a.repro["litter"] = int(a.repro.get("litter", 0))
	for v in d.get("parents", []):
		a.parents.append(int(v))
	a.generation = int(d.get("generation", 0))
	if d.has("carry"):
		var cd: Dictionary = d["carry"]
		a.carry = {"gear": int(cd.get("gear", 0)), "load": []}
		for v in cd.get("load", []):
			(a.carry["load"] as Array).append(int(v))
	var h: Array = d.get("home", [0, 0, 0])
	a.home = Vector3(float(h[0]), float(h[1]), float(h[2]))
	a.behavior_state = str(d.get("behavior_state", "neu"))
	a.behavior_reason = str(d.get("behavior_reason", ""))
	a.goal = d.get("goal", {}).duplicate(true)
	a.target_id = int(d.get("target_id", 0))
	for k in d.get("taste", {}):
		a.taste[k] = float(d["taste"][k])
	for e in d.get("no_way", []):
		a.no_way.append([float(e[0]), float(e[1]), float(e[2])])
	a.chase_since_t = float(d.get("chase_since_t", -1.0))
	for k in d.get("book", {}):
		a.book[k] = float(d["book"][k])
	for k in d.get("stats", {}):
		a.stats[k] = d["stats"][k]
	a.rng.seed = int(str(d.get("rng_seed", "0")))
	a.rng.state = int(str(d.get("rng", "0")))
	a.next_decision_t = float(d.get("next_decision_t", 0.0))
	a.next_perception_t = float(d.get("next_perception_t", 0.0))
	a.herd_id = int(d.get("herd", 0))
	var ho: Array = d.get("herd_offset", [0, 0, 0])
	a.herd_offset = Vector3(float(ho[0]), float(ho[1]), float(ho[2]))
	return {"ok": errs.is_empty(), "errors": errs, "animal": a}
