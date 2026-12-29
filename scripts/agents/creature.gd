class_name Creature
extends Actor
## Ein lebendes Pflanzenwesen (Simulationsdaten, keine Nodes).
## Körper: base_genes/plan_seed = grundlegende (vererbbare) Konfiguration; plan = aktuell
## vorhandene Teile inkl. Prothesen (Status present/removed/replaced); health = Verletzungszustand;
## caps = daraus abgeleitete Fähigkeiten (BodyCapabilities).
## Alpha 1.9: Körper, Bewegung, Stoffwechsel, Gesundheit und Handlungsfelder stehen in der gemeinsamen
## Akteursbasis `Actor` (auch für Tiere); hier bleiben Gene, Halten/Tragen und der Geist.

var base_genes: Dictionary = {}
var plan_seed: int = 0
var carried_item_id: int = 0
var held_object_id: int = 0          # Gegenstand/Werkzeug in der Greifhand (Prompt 6; Stück oder Verbund)
var hold_mode: String = ""          # Prompt 6B: "" | "one" (eine Hand) | "two" (beide Hände, schweres Stück tragen)
var hold_side: String = ""          # Prompt 6B: Hand, die den Gegenstand hält ("l"/"r"; bei "two" die führende Hand)
var food_memory: Dictionary = {}     # id -> {pos, available_kg, seen_t, kind}
var unreachable: Dictionary = {}     # id -> bis Zeitpunkt
var no_way: Dictionary = {}          # Alpha 1.10 (Plan F15): Vorhaben (Optionsname) -> bis Zeitpunkt, solange der Weg dorthin versperrt ist
var food_walk: Dictionary = {}       # Alpha 1.6: letzter Gang zu Nahrung {"id", "pos", "t"} (BasicBehavior.walk_in_vain, nicht im Spielstand)
var visible_food: Array = []
var sight_eye := Vector3.INF         # Alpha 1.5.1: gemerkte Sichtstrahlen von genau dieser Augenlage (nicht im Spielstand)
var sight_rev: int = -1
var sight_radius: float = -1.0
var sight_far: Dictionary = {}       # Ziel (Nahrungsquelle) -> frei?
var sight_item: Dictionary = {}      # Lage einer Portion -> im Umkreis und frei?
var visible_creatures: Array = []    # letzte Wahrnehmung anderer Wesen [{id, d, alive, carrying}]
var explore_attempts: int = 0
var worn_kg: float = 0.0             # Alpha 1.19: Gewicht der getragenen Hülle oder des Kettenhemds (WireCraft.worn_tick; nicht gespeichert)
var foreign_kg: float = 0.0          # Alpha 1.7 (D22): Masse eingebauter Fremdteile (Prothesen, Einlagen), in mass_kg enthalten
var drag_kg: float = 0.0             # Alpha 1.14 (D23): Anteil der Last eines festgehaltenen Wesens (SacrificeSystem, nicht gespeichert)
var looks: Dictionary = {}           # Alpha 1.7 (D22): welches Aussehen es gewohnt ist, Selbstbild (AppearanceSystem); leer = nichts Auffälliges
var look_cache: Dictionary = {}      # eigenes sichtbares Aussehen, gemerkt je body_version (nicht im Spielstand)
var look_version: int = -1

# ── Geist (Prompt 4) – strikt getrennt vom Weltzustand ──
var personality := Personality.new()
var memory := MemoryStore.new()
var beliefs := BeliefStore.new()
var relations := RelationshipStore.new()
var learning := {"pending": [], "pending_other": [], "base_window_t": 0.0, "base_hit": false, "running_credited": 0}
var goal_state := {}                 # GoalManager: aktuelles Ziel mit Bindung
var decision := {}                   # letzte Entscheidung mit Bewertungsbeiträgen (Erklärung)
var social := {"inbox": [], "pending_request": {}, "target_cooldown": {}, "next_request_t": 0.0, "next_approach_t": 0.0, "holding_for_sharing": false}
var interventions_seen: Array = []   # eigene Interpretationen wahrgenommener Eingriffe
var suggestions: Array = []          # externe Zielvorschläge (vorbereitet für Ollama), begrenzt
var mind_since_t: float = 0.0        # ab hier ist die eigene Vergangenheit bekannt (Migration: Ladezeit)
var next_learning_t: float = 0.0
# ── Modellanbindung und Gespräche (Prompt 5) – Pläne, Hörensagen, Wartezeiten; KEINE offenen Verbindungen ──
var ai: Dictionary = Creature.default_ai()
# ── Praktisches Wissen (Prompt 6): bekannte Gegenstände, Verfahren, Hypothesen, Unterricht ──
var tech: Dictionary = ProceduralKnowledge.default_tech()


static func default_ai() -> Dictionary:
	return {"next_request_t": 0.0, "fail_streak": 0, "plan": {}, "plan_seq": 0, "plan_history": [], "failed_sigs": {}, "notes": [],
		"hearsay": [], "next_hearsay_id": 1, "empty_seen": {}, "talk": {"next_t": 0.0, "pair": {}}, "last": {},
		"notable_t": -1.0e9, "notable_mem": 0, "notable_asked": -1, "interpreted": {}}


func actor_kind() -> String:
	return "creature"


## Fest je Wesen (aus dem Körper-Startwert): darf dieses Wesen überhaupt Modellvorschläge erhalten?
## Alpha 1.15: Körperhöhe [m] aus dem Bauplan (Gänge brauchen so viel lichte Höhe).
func body_height_m() -> float:
	return float(plan.genes.get("height_m", 0.85)) if plan != null else 0.85


func ai_eligible(share: float) -> bool:
	var h := hash(plan_seed * 7919 + 13) % 1000
	return float(h) / 1000.0 < share


## Fähigkeiten, Masse und Speicherkapazität nach Körperänderung neu ableiten.
func refresh_body(ctx: LifeContext) -> void:
	caps = BodyCapabilities.compute(plan, health, ctx.cfg)
	if growth < 1.0:
		# Alpha 1.6: altersabhängige Fähigkeiten eines Jungwesens
		for k in ["locomotion", "grasp"]:
			if caps.has(k):
				caps[k] = float(caps[k]) * growth
	mass_kg = plan.total_mass(ctx.sim.materials)
	foreign_kg = plan.foreign_mass(ctx.sim.materials)
	refresh_look(ctx)
	metabolism.update_capacity(living_kg(), ctx.cfg)
	# Alpha 1.7: Wirkungen der vererbten Merkmale (bei der Startbevölkerung alle 1)
	metabolism.basal_factor = Genome.basal_factor(base_genes)
	metabolism.upkeep_factor = Genome.upkeep_factor(base_genes)
	health.toughness = Genome.toughness(base_genes)
	body_version += 1


## Was am Körper zu sehen ist, ohne zum lebenden Gewebe zu gehören: Fremdteile (1.7), Bemalung (1.8), getragene Hülle (1.9).
## foreign_bodies merkt, wer überhaupt etwas davon trägt – alle anderen kosten bei der Wahrnehmung nichts.
func refresh_look(ctx: LifeContext) -> void:
	plan.paint = paint_color()
	plan.wrap = AnimalCraft.worn_color(ctx, self)
	if foreign_kg > 0.0 or plan.paint != "" or plan.wrap != "":
		ctx.foreign_bodies[id] = true
	elif ctx.foreign_bodies.has(id):
		ctx.foreign_bodies.erase(id)


## Alpha 1.8: Farbe der Bemalung (die mit der größten aufgetragenen Menge); "" = unbemalt.
func paint_color() -> String:
	var best := ""
	var kg := 0.0
	var pl: Dictionary = social.get("paint", {})
	for col in pl:
		if float(pl[col]) > kg:
			kg = float(pl[col])
			best = str(col)
	return best


## Masse des lebenden Gewebes (ohne Fremdteile): Grundumsatz, Speicher und Kraft hängen nur daran.
func living_kg() -> float:
	return mass_kg - foreign_kg


func speed_m_s(ctx: LifeContext) -> float:
	if not alive or not caps.get("can_walk", false):
		return 0.0
	var lc: Dictionary = ctx.c("locomotion")
	var m: Dictionary = ctx.c("metabolism")
	var s := float(lc.get("base_speed_m_s", 1.0)) * float(caps.get("locomotion", 0.0))
	if base_genes.has("basal_factor"):
		s *= Genome.speed_factor(base_genes)        # Alpha 1.7: sparsamer Stoffwechsel ist langsamer
	if foreign_kg > 0.0:
		s *= living_kg() / mass_kg                  # Alpha 1.7 (D22): dieselbe Kraft bewegt mehr Masse
	if worn_kg > 0.0:
		s *= mass_kg / (mass_kg + worn_kg)          # Alpha 1.19: ein Kettenhemd ist schwer
	if drag_kg > 0.0:
		s *= mass_kg / (mass_kg + drag_kg)          # Alpha 1.14 (D23): zieht ein festgehaltenes Wesen hinter sich her
	if pull_id != 0:
		s *= pull_factor                            # Alpha 1.18: zieht einen Karren
	if metabolism.energy_fraction() < float(m.get("weakness_energy_fraction", 0.15)):
		s *= float(m.get("weakness_speed_factor", 0.6))
	return s


func on_action_finished(a: GameAction, ctx: LifeContext) -> void:
	LearningSystem.on_own_action(self, a, ctx)
	# Fehlschlagserie (Anlass für eine Modellanfrage); Erfolg beim Essen/Aufnehmen setzt zurück
	if a.status == ActionDefinition.STATUS_FAILED:
		ai["fail_streak"] = int(ai.get("fail_streak", 0)) + 1
	elif a.status == ActionDefinition.STATUS_SUCCEEDED and a.type in ["eat", "pick_up", "harvest_part"]:
		ai["fail_streak"] = 0
	PlanManager.on_action_finished(self, a, ctx)
	if ctx.experiments != null:
		ctx.experiments.on_action_finished(self, a, ctx)
	if ctx.work != null:
		ctx.work.on_action_finished(self, a, ctx)
	last_result = {"type": a.type, "status": a.status, "code": a.result_code, "message": a.result_message, "t": ctx.now(), "target": a.target_id}
	next_decision_t = minf(next_decision_t, ctx.now() + 0.1)
	if a.type == "move_to" and goal.get("type", "") == "food":
		if a.status == ActionDefinition.STATUS_SUCCEEDED:
			next_perception_t = ctx.now()   # erneute Prüfung bei Ankunft
		elif a.status == ActionDefinition.STATUS_FAILED:
			var fid: int = goal.get("id", 0)
			if fid != 0:
				unreachable[fid] = ctx.now() + float(ctx.c("perception").get("unreachable_blacklist_s", 60.0))
	if a.type in ["move_to", "equip_tool"] and a.status == ActionDefinition.STATUS_FAILED:
		_note_no_way(a, ctx)
		_note_beyond(a, ctx)
	if a.status != ActionDefinition.STATUS_SUCCEEDED and a.type in ["pick_up", "eat", "harvest_part"] and a.result_code in ["unavailable", "target_lost", "out_of_reach"]:
		if a.target_id != 0 and a.target_id != carried_item_id:
			food_memory.erase(a.target_id)


const NO_WAY_CODES := ["unreachable", "search_limit", "path_blocked", "target_not_reached", "out_of_world", "blocked"]          # „blocked“: kein Platz zum Greifen (equip_tool)
const NO_WAY_FREE := ["", "rest", "wait", "explore", "seek_food", "search_food", "follow_plan", "flee_animal", "flee_fire"]      # eigener Umgang mit versperrten Wegen


## Alpha 1.10 (Plan F15): Zum Ziel eines Vorhabens führt kein Weg. Es ruht no_way_s Sekunden, sonst entschiede sich das Wesen im nächsten
## Augenblick wieder dafür (Fund: 36 vergebliche Wege zu einem Strauch am Steilufer in fünf Sekunden). Ein Strauch oder eine andere Pflanze, zu
## der kein Weg führt, gilt einen halben Tag als unerreichbar. Nur im Ökosystem-Profil „kreislauf“ („Lichtung“ bleibt, wie sie ist).
func _note_no_way(a: GameAction, ctx: LifeContext) -> void:
	if ctx.ecology == null or not ctx.ecology.enabled() or not a.result_code in NO_WAY_CODES:
		return
	var o := str(decision.get("chosen", ""))
	if o in NO_WAY_FREE or o.begins_with("tech:") or o.begins_with("work:"):
		return
	var pc: Dictionary = ctx.c("perception")
	no_way[o] = snappedf(ctx.now() + float(pc.get("no_way_s", 45.0)), 0.01)
	if goal.get("type", "") == "plant" and int(goal.get("id", 0)) != 0:
		unreachable[int(goal["id"])] = ctx.now() + float(pc.get("no_way_plant_s", 300.0))


## Alpha 1.18 (Plan M10): Das Ziel lag mehr als einen Meter höher oder tiefer, und kein Weg führt hin. Das Wesen merkt sich den Ort (einen, der
## häufigste zählt) – daraus kann der Wunsch nach einem Aufzug werden. Nur im Ökosystem-Profil „kreislauf“.
func _note_beyond(a: GameAction, ctx: LifeContext) -> void:
	if ctx.mechanics == null or ctx.ecology == null or not ctx.ecology.enabled() or tech.is_empty() or a.target_pos == null or not a.result_code in NO_WAY_CODES:
		return
	var p: Vector3 = a.target_pos
	var col := ctx.nav.world_to_col(p)
	if not ctx.nav.in_bounds(col) or not ctx.nav.is_walkable(col) or absf(ctx.nav.ground_y(col) - position.y) < 1.0:
		return
	var b: Dictionary = tech.get("beyond", {})
	if not b.is_empty() and Vector2(float(b["pos"][0]) - p.x, float(b["pos"][2]) - p.z).length() <= 8.0:
		b["n"] = int(b["n"]) + 1
		b["t"] = snappedf(ctx.now(), 0.1)
	elif b.is_empty() or int(b["n"]) < 2 or ctx.now() - float(b["t"]) > 1200.0:
		b = {"pos": [snappedf(p.x, 0.01), snappedf(ctx.nav.ground_y(col), 0.01), snappedf(p.z, 0.01)], "n": 1, "t": snappedf(ctx.now(), 0.1)}
	tech["beyond"] = b


## Tod: Verhalten und Handlungen enden, Reservierungen frei, Getragenes wird abgelegt,
## der Körper bleibt als Weltzustand erhalten (kein Recycling).
func die(cause: String, ctx: LifeContext) -> void:
	if not alive:
		return
	ctx.executor.cancel(id, "actor_died", "Wesen ist gestorben (%s)." % cause)
	alive = false
	if ctx.ai != null:
		ctx.ai.on_death(self)
	ctx.executor.release_all_for(id, "Tod")
	Locomotion.stop(self)
	var dropped := 0
	if carried_item_id != 0 and ctx.items.has(carried_item_id):
		var it: FoodItem = ctx.items[carried_item_id]
		it.carrier_id = 0
		it.position = position + Vector3(0, 0.05, 0)
		dropped = it.id
	carried_item_id = 0
	var dropped_obj := 0
	if ctx.experiments != null:
		ctx.experiments.abort(self, "Wesen gestorben", ctx)
	if ctx.work != null:
		ctx.work.abort(self, "Wesen gestorben", ctx)
	if held_object_id != 0:
		dropped_obj = ToolUseSystem.release(ctx, self, "Tod")
	death = {"t": ctx.now(), "cause": cause, "position": [position.x, position.y, position.z], "dropped_item": dropped, "dropped_object": dropped_obj,
		"energy_j": metabolism.energy_j, "nutrients_g": metabolism.nutrients_g}
	behavior_state = "tot"
	behavior_reason = "Gestorben bei t=%.1f s: %s" % [ctx.now(), cause]
	ctx.publish({"type": "death", "actor": id, "position": position, "consequences": {"liegt_still": true},
		"visibility_m": float(ctx.m("observation").get("gesture_visibility_m", 10.0))}, "warning")
	ctx.log_event("creature_died", [id], death, "warning")


func to_dict() -> Dictionary:
	return {"id": id, "display_name": display_name, "plan": plan.to_dict(), "base_genes": base_genes.duplicate(true), "plan_seed": plan_seed,
		"health": health.to_dict(), "metabolism": metabolism.to_dict(), "position": [position.x, position.y, position.z], "heading": heading,
		"alive": alive, "death": death.duplicate(true), "carried_item_id": carried_item_id, "held_object_id": held_object_id, "hold_mode": hold_mode, "hold_side": hold_side, "food_memory": food_memory.duplicate(true),
		"unreachable": unreachable.duplicate(), "behavior_state": behavior_state, "behavior_reason": behavior_reason, "goal": goal.duplicate(),
		"last_result": last_result.duplicate(true), "rng_state": str(rng.state), "rng_seed": str(rng.seed),
		"next_decision_t": next_decision_t, "next_perception_t": next_perception_t, "explore_attempts": explore_attempts, "behavior_enabled": behavior_enabled, "stats": stats.duplicate(),
		"mind": {"personality": personality.to_dict(), "memory": memory.to_dict(), "beliefs": beliefs.to_dict(), "relations": relations.to_dict(),
			"learning": learning.duplicate(true), "goal_state": goal_state.duplicate(true), "decision": decision.duplicate(true),
			"social": _social_to_dict(), "interventions_seen": interventions_seen.duplicate(true), "suggestions": suggestions.duplicate(true),
			"mind_since_t": mind_since_t, "next_learning_t": next_learning_t, "ai": _ai_to_dict(),
			"tech": ProceduralKnowledge.to_save(tech)}.merged({"looks": looks.duplicate(true)} if not looks.is_empty() else {})}.merged({"growth": growth} if growth < 1.0 else {}).merged({"no_way": no_way.duplicate()} if not no_way.is_empty() else {})


## Speicherbare Modell-/Gesprächsdaten. Offene Anfragen werden NICHT gespeichert (beim Laden ungültig).
func _ai_to_dict() -> Dictionary:
	var d := ai.duplicate(true)
	var es := {}
	for k in ai["empty_seen"]:
		es[str(k)] = ai["empty_seen"][k]
	d["empty_seen"] = es
	var pair := {}
	for k in ai["talk"]["pair"]:
		pair[str(k)] = ai["talk"]["pair"][k]
	d["talk"] = {"next_t": ai["talk"]["next_t"], "pair": pair}
	var last: Dictionary = d.get("last", {})
	if str(last.get("status", "")) in ["wartet", "läuft", "wiederholt"]:
		last["status"] = "offen beim Speichern (wird beim Laden verworfen)"
	return d


static func ai_from_dict(src: Dictionary) -> Dictionary:
	var a := Creature.default_ai()
	if src.is_empty():
		return a
	for k in ["next_request_t", "notable_t"]:
		a[k] = float(src.get(k, a[k]))
	for k in ["fail_streak", "plan_seq", "next_hearsay_id", "notable_mem", "notable_asked"]:
		a[k] = int(src.get(k, a[k]))
	a["plan"] = src.get("plan", {}).duplicate(true)
	a["plan_history"] = src.get("plan_history", []).duplicate(true)
	a["notes"] = src.get("notes", []).duplicate(true)
	a["interpreted"] = src.get("interpreted", {}).duplicate(true)
	for k in src.get("failed_sigs", {}):
		a["failed_sigs"][str(k)] = float(src["failed_sigs"][k])
	for k in src.get("empty_seen", {}):
		a["empty_seen"][int(k)] = float(src["empty_seen"][k])
	var t: Dictionary = src.get("talk", {})
	a["talk"]["next_t"] = float(t.get("next_t", 0.0))
	for k in t.get("pair", {}):
		a["talk"]["pair"][int(k)] = float(t["pair"][k])
	for c in src.get("hearsay", []):
		var x: Dictionary = c.duplicate(true)
		for f in ["id", "speaker", "independent", "retold", "utterance"]:
			x[f] = int(x.get(f, 0))
		var ch: Array = []
		for v in x.get("chain", []):
			ch.append(int(v))
		x["chain"] = ch
		x["origin"]["creature"] = int(x["origin"]["creature"])
		x["subject"]["id"] = int(x["subject"].get("id", 0))
		a["hearsay"].append(x)
	var last: Dictionary = src.get("last", {}).duplicate(true)
	if str(last.get("status", "")).begins_with("offen beim Speichern"):
		last["status"] = "beim Laden verworfen"
		last["why"] = "Offene Anfragen gelten nach dem Laden nicht mehr; bei Bedarf wird neu gefragt."
	a["last"] = last
	var p: Dictionary = a["plan"]
	if not p.is_empty():
		p["request_id"] = int(p.get("request_id", 0))
		p["i"] = int(p.get("i", 0))
		p["id"] = int(p.get("id", 0))
		p["running"] = {}
		p["step_started_t"] = -1.0
		for s in p.get("steps", []):
			s["target"] = int(s["target"])
			if s["status"] == "läuft":
				s["status"] = "offen"
	return a


func _social_to_dict() -> Dictionary:
	var d := social.duplicate(true)
	var tc := {}
	for k in social["target_cooldown"]:
		tc[str(k)] = social["target_cooldown"][k]
	d["target_cooldown"] = tc
	return d


static func from_dict(d: Dictionary, materials: MaterialRegistry) -> Dictionary:
	var pr := BodyPlan.from_dict(d["plan"], materials)
	if not pr["ok"]:
		return {"ok": false, "errors": pr["errors"]}
	var c := Creature.new()
	c.id = int(d["id"])
	c.display_name = str(d["display_name"])
	c.plan = pr["plan"]
	c.base_genes = Genome.normalize(d.get("base_genes", {}).duplicate(true))
	c.plan_seed = int(d.get("plan_seed", 0))
	c.health = Health.from_dict(d.get("health", {}))
	c.metabolism = Metabolism.from_dict(d["metabolism"])
	c.position = Vector3(d["position"][0], d["position"][1], d["position"][2])
	c.heading = float(d.get("heading", 0.0))
	c.alive = bool(d.get("alive", true))
	c.death = d.get("death", {}).duplicate(true)
	c.carried_item_id = int(d.get("carried_item_id", 0))
	c.held_object_id = int(d.get("held_object_id", 0))
	c.hold_mode = str(d.get("hold_mode", "one" if c.held_object_id != 0 else ""))
	c.hold_side = str(d.get("hold_side", ""))
	for k in d.get("food_memory", {}):
		c.food_memory[int(k)] = d["food_memory"][k].duplicate(true)
	for k in d.get("unreachable", {}):
		c.unreachable[int(k)] = float(d["unreachable"][k])
	for k in d.get("no_way", {}):
		c.no_way[str(k)] = float(d["no_way"][k])
	c.behavior_state = str(d.get("behavior_state", ""))
	c.behavior_reason = str(d.get("behavior_reason", ""))
	c.goal = d.get("goal", {}).duplicate()
	if c.goal.has("id"):
		c.goal["id"] = int(c.goal["id"])
	c.last_result = d.get("last_result", {}).duplicate(true)
	c.rng.seed = int(str(d.get("rng_seed", "0")))
	c.rng.state = int(str(d.get("rng_state", "0")))
	c.next_decision_t = float(d.get("next_decision_t", 0.0))
	c.next_perception_t = float(d.get("next_perception_t", 0.0))
	c.explore_attempts = int(d.get("explore_attempts", 0))
	c.behavior_enabled = bool(d.get("behavior_enabled", true))
	c.growth = float(d.get("growth", 1.0))
	for k in d.get("stats", {}):
		c.stats[k] = d["stats"][k]
	var md: Dictionary = d.get("mind", {})
	if md.is_empty():
		return {"ok": false, "errors": ["Geistesdaten fehlen (Format 1 muss vorher migriert werden)."]}
	c.personality = Personality.from_dict(md["personality"])
	c.memory = MemoryStore.from_dict(md.get("memory", {}))
	c.beliefs = BeliefStore.from_dict(md.get("beliefs", {}))
	c.relations = RelationshipStore.from_dict(md.get("relations", {}))
	var ld: Dictionary = md.get("learning", {})
	c.learning = {"pending": ld.get("pending", []).duplicate(true), "pending_other": ld.get("pending_other", []).duplicate(true),
		"base_window_t": float(ld.get("base_window_t", 0.0)), "base_hit": bool(ld.get("base_hit", false)), "running_credited": int(ld.get("running_credited", 0))}
	for pq in c.learning["pending_other"]:
		pq["actor"] = int(pq["actor"])
	c.goal_state = md.get("goal_state", {}).duplicate(true)
	if c.goal_state.has("target"):
		c.goal_state["target"] = int(c.goal_state["target"])
	c.decision = md.get("decision", {}).duplicate(true)
	var sd: Dictionary = md.get("social", {})
	c.social = {"inbox": [], "pending_request": {}, "target_cooldown": {}, "next_request_t": float(sd.get("next_request_t", 0.0)),
		"next_approach_t": float(sd.get("next_approach_t", 0.0)), "holding_for_sharing": bool(sd.get("holding_for_sharing", false))}
	for r in sd.get("inbox", []):
		c.social["inbox"].append({"from": int(r["from"]), "t": float(r["t"]), "req": int(r.get("req", 0))})
	var preq: Dictionary = sd.get("pending_request", {})
	if not preq.is_empty():
		c.social["pending_request"] = {"to": int(preq["to"]), "t": float(preq["t"])}
	for k in sd.get("target_cooldown", {}):
		c.social["target_cooldown"][int(k)] = float(sd["target_cooldown"][k])
	if sd.has("paint"):
		c.social["paint"] = (sd["paint"] as Dictionary).duplicate()      # Alpha 1.8: Bemalung (ging beim Laden verloren)
	c.interventions_seen = md.get("interventions_seen", []).duplicate(true)
	c.suggestions = md.get("suggestions", []).duplicate(true)
	c.mind_since_t = float(md.get("mind_since_t", 0.0))
	c.next_learning_t = float(md.get("next_learning_t", 0.0))
	c.ai = Creature.ai_from_dict(md.get("ai", {}))
	c.tech = ProceduralKnowledge.from_save(md.get("tech", {}))
	c.looks = (md.get("looks", {}) as Dictionary).duplicate(true)
	if c.looks.has("self"):
		for ck in ["bewundert", "gemieden"]:
			c.looks["self"][ck] = int(c.looks["self"].get(ck, 0))
	return {"ok": true, "creature": c}
