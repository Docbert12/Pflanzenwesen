class_name CargoTransfer
extends RefCounted
## Alpha 1.17 (Plan W6): Dinge und Wesen verlassen eine Insel und kommen auf einer anderen an.
## Auspacken und Einpacken arbeiten mit denselben Datensätzen wie der Spielstand. Auf der neuen Insel bekommt alles neue Nummern.
## Was ein Wesen über Dinge, Orte und Wesen der alten Insel weiß, ist an deren Nummern gebunden: Es bleibt mit dem Wesen verbunden, ruht aber
## („parked“) und gilt wieder, wenn es zurückkehrt. Was nicht an Nummern gebunden ist – Körper, Können, Verfahren, Persönlichkeit, Zeichen –,
## reist mit. Verweise auf Wesen anderer Inseln in reisendem Wissen stehen als fremde Kennung (negativ, mit Inselnummer).
## Bilanzen: Nahrung, Stoffe und Wärme werden auf der alten Insel als Ausfuhr, auf der neuen als Einfuhr gebucht.

const FOREIGN := 100000000          # fremde Kennung = −(Insel × FOREIGN + Nummer)

## Technisches Wissen, das nicht an Nummern einer Insel hängt und deshalb mitreist. Alles andere ruht (auch künftige Schlüssel).
const KEEP_TECH := ["procedures", "practice", "stats", "needs", "day_count", "signs", "hunt_tries", "hunt_kills", "care_procedures", "provision_budget",
	"husbandry_budget", "metal_budget", "ceramics_budget", "writing_budget", "society_budget", "next_experiment_t", "failed_plans", "next_hyp_id",
	"fiber_counts", "budget", "boat_try_day", "trip_day", "islands", "sea", "migrated_from_format"]
## Geistesdaten, die ruhen (der Rest reist mit: Persönlichkeit, Aussehensgewohnheit).
const PARK_MIND := ["memory", "relations", "learning", "goal_state", "decision", "social", "interventions_seen", "suggestions", "ai", "beliefs"]
const PARK_TOP := ["food_memory", "unreachable", "goal", "explore_attempts", "last_result"]


static func foreign_id(nr: int, id: int) -> int:
	return -(nr * FOREIGN + id) if id > 0 else id


## Kennung aus Sicht der Insel nr: eigene fremde Kennungen werden wieder zur Nummer, alle anderen bleiben.
static func local_id(nr: int, id: int) -> int:
	return -id % FOREIGN if id < 0 and -id / FOREIGN == nr else id


static func foreign_nr(id: int) -> int:
	return -id / FOREIGN if id < 0 else 0


# ── Dinge ─────────────────────────────────────────

## Warum sich ein Ding nicht verschiffen lässt ("" = geht).
static func refuse(ctx: LifeContext, id: int) -> String:
	var pids: Array = []
	if ctx.assemblies.has(id):
		pids = (ctx.assemblies[id] as Assembly).part_ids
		if ctx.ladders.has(id):
			return "steht noch"
	elif ctx.material_pieces.has(id):
		pids = [id]
	elif ctx.items.has(id):
		return ""
	else:
		return "gibt es nicht"
	for pid in pids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(pid), null)
		if mp == null:
			return "Teil fehlt"
		if mp.structure_id != 0 or mp.storage_id != 0:
			return "ist verbaut oder liegt in einem Lager"
		if ctx.farm != null and float(ctx.farm.water_in.get(int(pid), 0.0)) > 1e-6:
			return "es ist noch Wasser darin"
		if ctx.ferment != null and ctx.ferment.batches.has(int(pid)):
			return "es gärt noch etwas darin"
		if ctx.kilns != null and ctx.kilns.extract.vessels.has(int(pid)):
			return "es ist noch ein Auszug darin"
		if not ConstructionSystem.contents_of(ctx, int(pid)).is_empty():
			return "es ist noch etwas darin"
	return ""


## Ein Ding von der Insel nehmen. Rückgabe {"t": "stück"|"verbund"|"nahrung", "d", "parts", "docs"} (alte Nummern).
static func take(ctx: LifeContext, id: int) -> Dictionary:
	if ctx.items.has(id):
		var it: FoodItem = ctx.items[id]
		it.carrier_id = 0
		it.reserved_by = 0
		ctx.ledger.exported_kg += it.mass_kg
		var fd := it.to_dict()
		FoodStoreSystem.forget_item(ctx, id)
		ctx.items.erase(id)
		ctx.sim.remove_object(id)
		return {"t": "nahrung", "id": id, "d": fd}
	var out := {"t": "stück", "id": id, "parts": [], "docs": []}
	var pids: Array = [id]
	if ctx.assemblies.has(id):
		var a: Assembly = ctx.assemblies[id]
		a.carrier_id = 0
		out["t"] = "verbund"
		out["d"] = a.to_dict()
		pids = a.part_ids.duplicate()
	var seen := {}
	for pid in pids:
		var mp: MaterialPiece = ctx.material_pieces[int(pid)]
		mp.carrier_id = 0
		mp.reserved_by = 0
		if ctx.writing != null and mp.assembly_id == (id if out["t"] == "verbund" else 0) and ctx.writing.docs.by_piece.has(mp.id):
			var did := int(ctx.writing.docs.by_piece[mp.id])
			if not seen.has(did):
				seen[did] = true
				(out["docs"] as Array).append(_take_doc(ctx, did, pids))
		ctx.sim.thermal.environment_energy_j += mp.thermal_energy_j          # Wärme bleibt in der Bilanz dieser Insel
		(out["parts"] as Array).append(mp.to_dict())
		ConstructionSystem.remove_piece(ctx, mp.id)
	if out["t"] == "verbund":
		ctx.assemblies.erase(id)
		ctx.sim.registry.unregister(id)
	return out


## Aufzeichnung eines verschifften Trägers: eine vollständige Abschrift des Datensatzes mit ihrem Zeichensystem; auf der Insel gilt der Träger
## als fort (die Aufzeichnung selbst bleibt dort als „nicht mehr da“ bekannt).
static func _take_doc(ctx: LifeContext, did: int, pids: Array) -> Dictionary:
	var w = ctx.writing
	var doc: Dictionary = (w.docs.docs[did] as Dictionary).duplicate(true)
	var out := {"doc": doc, "system": (w.symbols.systems.get(int(doc["sys"]), {}) as Dictionary).duplicate(true)}
	for k in (w.docs.docs[did]["carriers"] as Array).size():
		var pid := int(w.docs.docs[did]["carriers"][k]["piece"])
		if pid in pids:
			w.docs.by_piece.erase(pid)
			w.docs.docs[did]["carriers"][k]["piece"] = 0
			w.docs.docs[did]["carriers"][k]["gone"] = "über das Meer"
	var left := false
	for c in w.docs.docs[did]["carriers"]:
		if int(c["piece"]) != 0:
			left = true
	if not left and float(w.docs.docs[did].get("lost_t", -1.0)) < 0.0:
		w.docs.docs[did]["lost_t"] = ctx.now()
	return out


## Ein Ding auf die Insel legen. ids: alte → neue Nummer (wird ergänzt). Rückgabe: neue Nummer (0 = Fehler).
static func put(ctx: LifeContext, e: Dictionary, pos: Vector3, ids: Dictionary, from_nr: int) -> int:
	if str(e["t"]) == "nahrung":
		var it := FoodItem.from_dict(e["d"])
		it.id = 0
		it.carrier_id = 0
		it.reserved_by = 0
		it.source_id = 0
		it.position = pos
		if ctx.sim.add_entity(it, "food_item") < 0:
			return 0
		ctx.items[it.id] = it
		ctx.ledger.imported_kg += it.mass_kg
		ids[int(e["id"])] = it.id
		return it.id
	var new_parts: Array = []
	for pd in e["parts"]:
		var mp := MaterialPiece.from_dict(pd, ctx.sim.materials)
		var old := mp.id
		mp.id = 0
		mp.assembly_id = 0
		mp.carrier_id = 0
		mp.container_id = 0
		mp.structure_id = 0
		mp.storage_id = 0
		mp.reserved_by = 0
		mp.position = pos
		mp.parent_ids = []
		if ctx.sim.add_object(mp) < 0:
			return 0
		ctx.material_pieces[mp.id] = mp
		ctx.sim.thermal.environment_energy_j -= mp.thermal_energy_j
		mp.lithic.erase("doc")
		mp.add_history(ctx.now(), "über das Meer von Insel %d gekommen" % from_nr)
		ids[old] = mp.id
		new_parts.append(mp)
	var top: int = new_parts[0].id if not new_parts.is_empty() else 0
	if str(e["t"]) == "verbund":
		var a := Assembly.from_dict(e["d"])
		a.id = 0
		a.carrier_id = 0
		a.container_id = 0
		a.position = pos
		a.created_by = foreign_id(from_nr, a.created_by)
		a.part_ids = a.part_ids.map(func(p): return int(ids.get(int(p), 0)))
		var off := {}
		for k in a.offsets:
			off[int(ids.get(int(k), 0))] = a.offsets[k]
		a.offsets = off
		for c in a.connections:
			for f in ["a", "b", "binding_id"]:
				c[f] = int(ids.get(int(c.get(f, 0)), 0))
		a.grip_part_id = int(ids.get(a.grip_part_id, 0))
		a.head_part_id = int(ids.get(a.head_part_id, 0))
		if ctx.sim.add_entity(a, "assembly") < 0:
			return 0
		ctx.assemblies[a.id] = a
		ids[int(e["d"]["id"])] = a.id
		for mp in new_parts:
			mp.assembly_id = a.id
		top = a.id
	for dd in e.get("docs", []):
		_put_doc(ctx, dd, ids, from_nr)
	return top


static func _put_doc(ctx: LifeContext, dd: Dictionary, ids: Dictionary, from_nr: int) -> void:
	if ctx.writing == null:
		return
	var w = ctx.writing
	var doc: Dictionary = (dd["doc"] as Dictionary).duplicate(true)
	var sys := system_here(ctx, dd["system"], from_nr)
	var id: int = w.docs.next_id
	w.docs.next_id += 1
	doc["id"] = id
	doc["sys"] = sys
	doc["author"] = foreign_id(from_nr, int(doc["author"]))
	doc["version_of"] = 0
	doc["merged_into"] = 0
	doc["lost_t"] = -1.0
	doc["over_sea"] = from_nr
	for c in doc["carriers"]:
		var np := int(ids.get(int(c["piece"]), 0))
		c["piece"] = np
		if np != 0:
			w.docs.by_piece[np] = id
			(ctx.material_pieces[np] as MaterialPiece).lithic["doc"] = id
	for s in doc["sections"]:
		s["carrier"] = int(s["carrier"])
		s["at"] = int(s["at"])
		s["author"] = foreign_id(from_nr, int(s["author"]))
		s["tokens"] = (s["tokens"] as Array).map(func(v): return int(v))
	w.docs.docs[id] = doc


## Zeichensystem einer anderen Insel auf dieser: einmal übernommen, dann erweitert (Kennung „uid“ = Herkunftsinsel:Nummer).
static func system_here(ctx: LifeContext, s: Dictionary, from_nr: int) -> int:
	if s.is_empty() or ctx.writing == null:
		return 0
	var sy = ctx.writing.symbols
	var uid := str(s.get("uid", "%d:%d" % [from_nr, int(s["id"])]))
	var here: int = ctx.archipelago.nr if ctx.archipelago != null else 0
	var own := uid.split(":")
	var id := int(own[1]) if int(own[0]) == here and sy.systems.has(int(own[1])) else 0
	if id == 0:
		for k in sy.systems:
			if str(sy.systems[k].get("uid", "")) == uid:
				id = int(k)
				break
	if id == 0:
		id = sy.create(foreign_id(from_nr, int(s["founder"])), float(s["t"]), str(s["name"]))
		sy.systems[id]["uid"] = uid
	var signs: Dictionary = sy.systems[id]["signs"]
	for sid in s["signs"]:
		var k2 := int(sid)
		if not signs.has(k2):
			var g: Dictionary = (s["signs"][sid] as Dictionary).duplicate(true)
			g["form"] = int(g["form"])
			g["by"] = foreign_id(from_nr, int(g["by"]))
			signs[k2] = g
			sy.systems[id]["next_sign"] = maxi(int(sy.systems[id]["next_sign"]), k2 + 1)
	return id


# ── Wesen ─────────────────────────────────────────

## Datensatz eines Wesens für die Reise: Was es am Leib trägt, wird getrennt übergeben (held, worn: Einträge aus take()). Das Wesen selbst
## bleibt auf der Insel als „verreist“ geführt: ohne Körper, seine Nummer bleibt vergeben.
static func take_creature(ctx: LifeContext, cr: Creature, from_nr: int) -> Dictionary:
	var out := {"held": {}, "worn": {}, "carried": {}, "id": cr.id}
	if ctx.executor.running.has(cr.id):
		ctx.executor.cancel(cr.id, "departed", "verreist")
	if cr.held_object_id != 0:
		var h := cr.held_object_id
		cr.held_object_id = 0
		cr.hold_mode = ""
		cr.hold_side = ""
		if refuse(ctx, h) == "":
			out["held"] = take(ctx, h)
		else:
			ConstructionSystem.set_carrier(ctx, h, 0)
	if cr.carried_item_id != 0:
		var c := cr.carried_item_id
		cr.carried_item_id = 0
		out["carried"] = take(ctx, c)
	var worn := int(cr.tech.get("worn", 0))
	if worn != 0 and ctx.assemblies.has(worn):
		out["worn"] = take(ctx, worn)
	cr.tech.erase("worn")
	cr.tech.erase("aboard")
	cr.tech.erase("trip")
	out["d"] = cr.to_dict()
	# was es an Zeichen kennt, braucht sein Zeichensystem
	out["systems"] = {}
	if ctx.writing != null:
		for sid in cr.tech.get("signs", {}):
			if ctx.writing.symbols.systems.has(int(sid)):
				out["systems"][str(sid)] = (ctx.writing.symbols.systems[int(sid)] as Dictionary).duplicate(true)
	return out


## Wesen auf dieser Insel absetzen. e: Eintrag aus take_creature nach der Überfahrt. Rückgabe das Wesen oder null.
static func put_creature(ctx: LifeContext, e: Dictionary, pos: Vector3, from_nr: int, to_nr: int, ids: Dictionary) -> Creature:
	var d: Dictionary = (e["d"] as Dictionary).duplicate(true)
	var sysmap := {}
	for k in e.get("systems", {}):
		sysmap[int(k)] = system_here(ctx, e["systems"][k], from_nr)
	switch_island(d, from_nr, to_nr, sysmap)
	var isl: Dictionary = d["mind"]["tech"]["islands"]
	var back := int((isl["ids"] as Dictionary).get(str(to_nr), 0))
	var old: Creature = ctx.creatures.get(back, null) if back != 0 else null
	if old != null and not old.death.has("verreist"):
		back = 0          # diese Nummer lebt hier noch – darf nicht vorkommen, dann lieber eine neue
		old = null
	d["id"] = back if old != null else 0
	d["position"] = [pos.x, pos.y, pos.z]
	d["alive"] = true
	d["death"] = {}
	var r := Creature.from_dict(d, ctx.sim.materials)
	if not r["ok"]:
		return null
	var cr: Creature = r["creature"]
	if old != null:
		ctx.sim.registry.unregister(old.id)
		ctx.creatures.erase(old.id)
	else:
		cr.id = 0
	if ctx.sim.add_entity(cr, "creature") < 0:
		return null
	ctx.creatures[cr.id] = cr
	(cr.tech["islands"]["ids"] as Dictionary)[str(to_nr)] = cr.id
	ids[int(e["id"])] = cr.id
	var saved := cr.metabolism.to_dict()
	cr.refresh_body(ctx)
	cr.metabolism = Metabolism.from_dict(saved)
	cr.behavior_state = "angekommen"
	cr.behavior_reason = "Vom Meer gekommen."
	cr.next_perception_t = ctx.now() + 0.05
	cr.next_decision_t = ctx.now() + 0.3
	if old == null:
		cr.mind_since_t = ctx.now()
		cr.learning["base_window_t"] = ctx.now()
	if ctx.life_trees != null and not ctx.life_trees.lineage.records.has(cr.id):
		ctx.life_trees.lineage.add_child(cr.id, cr.display_name, 0, 0, ctx.now(), "mit dem Boot von Insel %d gekommen" % from_nr, [])
	return cr


## Leerer Geist, wie ihn ein Neuankömmling über die Insel hat.
static func _fresh() -> Dictionary:
	var c := Creature.new()
	return {"food_memory": {}, "unreachable": {}, "goal": {}, "explore_attempts": 0, "last_result": {},
		"mind": {"memory": c.memory.to_dict(), "relations": c.relations.to_dict(), "learning": c.learning.duplicate(true), "goal_state": {}, "decision": {},
			"social": c._social_to_dict(), "interventions_seen": [], "suggestions": [], "ai": c._ai_to_dict()}}


## Wissen einer Insel ruhen lassen und das der anderen hervorholen (auf dem Datensatz des Wesens, ohne Spielzustand).
static func switch_island(d: Dictionary, from_nr: int, to_nr: int, sysmap: Dictionary = {}) -> void:
	var mind: Dictionary = d["mind"]
	var tech: Dictionary = mind["tech"]
	var isl: Dictionary = tech.get("islands", {})
	if isl.is_empty():
		isl = {"home": from_nr, "ids": {}, "parked": {}, "known": {}}
	(isl["ids"] as Dictionary)[str(from_nr)] = int(d["id"])
	var fresh := _fresh()
	var park := {"top": {}, "mind": {}, "tech": {}, "beliefs": {}}
	for k in PARK_TOP:
		if d.has(k):
			park["top"][k] = d[k]
	for k in PARK_MIND:
		if k != "beliefs" and mind.has(k):
			park["mind"][k] = mind[k]
	# Überzeugungen über Nahrungsarten und Göttergaben gelten überall; solche über Orte und Wesen ruhen
	var keep_b := {}
	var bel: Dictionary = mind.get("beliefs", {})
	for key in bel.get("items", {}):
		if str(bel["items"][key].get("kind", "")) in ["helper", "food_place"] or str(key).begins_with("food_place"):
			park["beliefs"][key] = bel["items"][key]
		else:
			keep_b[key] = bel["items"][key]
	for k in tech.keys():
		if not k in KEEP_TECH:
			park["tech"][k] = tech[k]
			tech.erase(k)
	var back: Dictionary = (isl["parked"] as Dictionary).get(str(to_nr), {})
	(isl["parked"] as Dictionary).erase(str(to_nr))
	(isl["parked"] as Dictionary)[str(from_nr)] = park
	for k in PARK_TOP:
		if back.has("top") and back["top"].has(k):
			d[k] = back["top"][k]
		elif fresh.has(k):
			d[k] = fresh[k]
		else:
			d.erase(k)
	for k in PARK_MIND:
		if k == "beliefs":
			continue
		if back.has("mind") and back["mind"].has(k):
			mind[k] = back["mind"][k]
		elif (fresh["mind"] as Dictionary).has(k):
			mind[k] = fresh["mind"][k]
	for key in back.get("beliefs", {}):
		keep_b[key] = back["beliefs"][key]
	if mind.has("beliefs"):
		mind["beliefs"]["items"] = keep_b
	var defaults := ProceduralKnowledge.default_tech()
	for k in defaults:
		if not k in KEEP_TECH:
			tech[k] = defaults[k]
	for k in back.get("tech", {}):
		tech[k] = back["tech"][k]
	tech["experiment_id"] = 0
	# Verweise auf Wesen in mitreisendem Wissen
	for key in tech.get("procedures", {}):
		var p: Dictionary = tech["procedures"][key]
		for f in [["observed", "by"], ["heard", "origins"]]:
			if p.has(f[0]) and (p[f[0]] as Dictionary).has(f[1]):
				p[f[0]][f[1]] = (p[f[0]][f[1]] as Array).map(func(v): return local_id(to_nr, foreign_id(from_nr, int(v))))
		p["experiments"] = []
	if tech.has("signs"):
		var sg := {}
		for sid in tech["signs"]:
			var n := int(sysmap.get(int(sid), 0))
			if n != 0:
				sg[str(n)] = tech["signs"][sid]
		tech["signs"] = sg
	tech["islands"] = isl
