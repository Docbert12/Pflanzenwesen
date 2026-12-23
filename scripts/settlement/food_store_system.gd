class_name FoodStoreSystem
extends RefCounted
## Alpha 1.5.1 (Plan F6, docs/ecology.md Abschnitt 13): Nahrung sammeln und lagern – vorgezogener Teil von 1.11/1.12.
## Ein Vorratsplatz ist ein Lager aus Prompt 6B (StoragePlace) mit kind = "nahrung"; sein Inhalt sind Portionen (FoodItem),
## die am Boden im Bereich liegen. Ein- und Auslagern nur durch Tragen (pick_up, deposit_food), kein Zusammenführen.
## Im Sommer und Herbst tragen Wesen haltbare Nahrung (Körner, Knollen) in den Vorrat, bis er für den Winter reicht;
## hungrige Wesen ohne bekannte Nahrung gehen zu einem bekannten Vorrat und essen daraus.
## Verderb: jede Portion am Boden (im Vorrat oder nicht) verliert je Biotag den Anteil spoil_per_bioday ihrer Nahrung;
## das Verdorbene steht in der Nahrungsbilanz als „verdorben“. Alles nur im Ökosystem-Profil „kreislauf“.

const KIND := "nahrung"


static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.ecology_cfg("stores")


static func active(ctx: LifeContext) -> bool:
	return ctx.ecology != null and ctx.ecology.enabled() and not cfg(ctx).is_empty()


static func stores(ctx: LifeContext) -> Array:
	var out: Array = []
	for sid in SaveManager.sorted_keys(ctx.storages):
		var s: StoragePlace = ctx.storages[sid]
		if s.kind == KIND:
			out.append(s)
	return out


static func used(ctx: LifeContext, s: StoragePlace) -> Dictionary:
	var kg := 0.0
	var kj := 0.0
	var n := 0
	for iid in s.contents:
		var it: FoodItem = ctx.items.get(int(iid), null)
		if it == null or it.carrier_id != 0:
			continue
		kg += it.mass_kg
		kj += it.mass_kg * it.energy_j_per_kg / 1000.0
		n += 1
	return {"kg": kg, "kj": kj, "count": n}


static func stock_kj(ctx: LifeContext) -> float:
	var kj := 0.0
	for s in stores(ctx):
		kj += float(used(ctx, s)["kj"])
	return kj


static func spoil_rate(ctx: LifeContext, food_id: String) -> float:
	var r: Dictionary = cfg(ctx).get("spoil_per_bioday", {})
	return float(r.get(food_id, r.get("default", 0.03)))


## Vorrat, in dem eine Portion liegt, oder null.
static func store_of(ctx: LifeContext, iid: int) -> StoragePlace:
	for sid in ctx.storages:
		var s: StoragePlace = ctx.storages[sid]
		if s.kind == KIND and iid in s.contents:
			return s
	return null


## Alpha 1.9: Kleine Portionen zusammenlegen. Eine Wildgetreidepflanze gibt nur ein paar Gramm Körner; im Vorrat lagen dadurch über tausend winzige
## Portionen, und wer daraus aß, holte jede einzeln. Jetzt werden sie zu vollen Bissen (höchstens food.bite_kg):
##   - beim Einlagern alle Portionen unter rest_frac eines Bissens (into = null),
##   - beim Aufnehmen aus dem Vorrat die Handvoll des Wesens (into = seine Portion).
## Masse, Energie und Nährstoffe bleiben genau erhalten; nur gleiche Nahrung im gleichen Zustand (FoodItem.can_join). Rückgabe: aufgelöste Portionen.
static func join_small(ctx: LifeContext, s: StoragePlace, into: FoodItem = null) -> int:
	var bite := float(ctx.c("food").get("bite_kg", 0.1))
	var lim := bite * float(cfg(ctx).get("rest_frac", 0.0))
	if s == null or lim <= 0.0:
		return 0
	var open := {}          # Nahrung → Portion, die aufgefüllt wird
	if into != null:
		open[into.food_id] = into
	var gone: Array = []
	for iid in s.contents:
		var it: FoodItem = ctx.items.get(int(iid), null)
		if it == null or it == into or it.carrier_id != 0 or it.reserved_by != 0 or it.mass_kg >= lim:
			continue
		var t: FoodItem = open.get(it.food_id, null)
		if t != null and t.mass_kg + it.mass_kg <= bite + 1e-12 and t.can_join(it):
			t.join(it)
			gone.append(int(iid))
		elif into == null:
			open[it.food_id] = it
	for iid in gone:
		s.contents.erase(iid)
		ctx.items.erase(iid)
		ctx.sim.remove_object(iid)
	if not gone.is_empty():
		s.add_history(ctx.now(), "%d kleine Portionen zusammengelegt" % gone.size() if into == null else "Handvoll aus %d kleinen Portionen" % (gone.size() + 1))
	return gone.size()


## Portion aus einem Vorrat entfernt (aufgenommen, gegessen, verdorben): Inhalt nachführen.
static func forget_item(ctx: LifeContext, iid: int) -> void:
	for sid in ctx.storages:
		var s: StoragePlace = ctx.storages[sid]
		if s.kind == KIND and iid in s.contents:
			s.contents.erase(iid)
			s.add_history(ctx.now(), "Portion #%d entnommen" % iid)


## Vorratsplatz anlegen (durch ein Wesen): begehbarer, trockener Platz im Abstand place_ring_m vom Lebensbaum.
static func create_store(ctx: LifeContext, cr: Creature, center: Vector3) -> StoragePlace:
	var c := cfg(ctx)
	var ring: Array = c.get("place_ring_m", [3.0, 6.0])
	var size := float(c.get("size_m", 2.0))
	var rng: RandomNumberGenerator = ctx.rng_streams.stream("settlement.food")
	for t in 24:
		var a := rng.randf() * TAU
		var r := rng.randf_range(float(ring[0]), float(ring[1]))
		var p := center + Vector3(cos(a) * r, 0, sin(a) * r)
		var col := ctx.nav.world_to_col(p)
		if not ctx.nav.in_bounds(col) or not ctx.nav.is_walkable(col) or ctx.terrain.water_depth_m(col.x, col.y) > 0.0:
			continue
		var too_close := false
		for s0 in stores(ctx):
			if ctx.distance_xz((s0 as StoragePlace).position, p) < size * 1.5:
				too_close = true
		if too_close:
			continue
		var s := StorageSystem.create(ctx, Vector3(p.x, ctx.nav.ground_y(col), p.z), Vector2(size, size), "Vorrat", "wesen", cr.id)
		s.kind = KIND
		s.capacity_kg = float(c.get("capacity_kg", 120.0))
		return s
	return null


static func slot_of(s: StoragePlace, k: int) -> Vector3:
	var n := 6
	var step := minf(s.size_m.x, s.size_m.y) / float(n)
	var i := k % (n * n)
	return s.position + Vector3((float(i % n) - (n - 1) * 0.5) * step, 0.0, (float(i / n) - (n - 1) * 0.5) * step)


## Bekannte Vorratsplätze eines Wesens (gesehen, Lagerwissen in cr.tech["objects"]).
static func known_stores(cr: Creature, ctx: LifeContext) -> Array:
	var out: Array = []
	var objs: Dictionary = cr.tech.get("objects", {})
	for s in stores(ctx):
		if objs.has(s.id) and bool((objs[s.id] as Dictionary).get("vorrat", false)):
			out.append(s)
	return out


## Option „Vorrat anlegen“: satt, Sommer/Herbst, Vorrat unter dem Ziel, eine haltbare Nahrung bekannt.
static func option_store(cr: Creature, ctx: LifeContext, hunger: float, free: float) -> Dictionary:
	var c := cfg(ctx)
	var carrying: FoodItem = ctx.items.get(cr.carried_item_id, null) if cr.carried_item_id != 0 else null
	if carrying != null:
		if int(cr.social.get("store_item", 0)) != carrying.id:
			return {}
		# begonnenes Einlagern zu Ende führen
		return {"id": "store_food", "goal": "store_food", "u": float(c.get("finish_weight", 0.7)), "parts": {"vorrat": float(c.get("finish_weight", 0.7))}}
	if hunger >= float(c.get("max_hunger", 0.4)) or float(cr.caps.get("grasp", 0.0)) <= 0.0:
		return {}
	var season: int = ctx.day_night.calendar.season_index(ctx.now()) if ctx.day_night.seasons else 1
	var in_season := false
	for se in c.get("seasons", [1, 2]):
		if int(se) == season:
			in_season = true
	if not in_season:
		return {}
	var alive := 0
	for id in ctx.creatures:
		if (ctx.creatures[id] as Creature).alive:
			alive += 1
	var target := float(c.get("target_kj_per_creature", 2000.0)) * float(alive)
	var stock := stock_kj(ctx)
	if stock >= target:
		return {}
	var src := durable_source(cr, ctx)
	if src == 0:
		return {}
	var w := float(c.get("weight", 0.5)) * free * (1.0 - stock / maxf(1.0, target)) * (0.5 + 0.5 * cr.personality.v("vorsicht"))
	return {"id": "store_food", "goal": "store_food", "u": w, "parts": {"vorrat": w}, "source": src}


## Nächste bekannte haltbare Nahrungsquelle (Verderb ≤ max_spoil_per_bioday), 0 = keine.
static func durable_source(cr: Creature, ctx: LifeContext) -> int:
	var maxs := float(cfg(ctx).get("max_spoil_per_bioday", 0.01))
	var best := 0
	var bd := INF
	for fid in cr.food_memory:
		if cr.unreachable.has(fid) or not ctx.foods.has(fid):
			continue
		var f: FoodSource = ctx.foods[fid]
		if f.available_kg() <= 1e-6 or spoil_rate(ctx, f.food_id) > maxs:
			continue
		var d := ctx.distance_xz(cr.position, f.position)
		if d < bd:
			bd = d
			best = fid
	return best


static func execute_store(cr: Creature, o: Dictionary, ctx: LifeContext, center: Vector3) -> Dictionary:
	var carrying: FoodItem = ctx.items.get(cr.carried_item_id, null) if cr.carried_item_id != 0 else null
	cr.goal = {"type": "store_food"}
	if carrying != null:
		var s := _target_store(cr, ctx, center, carrying.mass_kg)
		if s == null:
			cr.social.erase("store_item")
			return {"ok": false, "state": "", "reason": "kein Vorratsplatz mit Platz"}
		if StorageSystem.inside(s, cr.position, 0.4):
			var r := ctx.executor.request(cr.id, "deposit_food", s.id)
			if r["result"].ok:
				return {"ok": true, "state": "lagert_ein", "reason": "legt %.2f kg in den Vorrat #%d" % [carrying.mass_kg, s.id]}
			cr.social.erase("store_item")
			return {"ok": false, "state": "", "reason": r["result"].message}
		var r2 := ctx.executor.request(cr.id, "move_to", 0, s.position, {"arrive_radius_m": 0.5})
		if r2["result"].ok:
			return {"ok": true, "state": "traegt_zum_vorrat", "reason": "trägt Nahrung zum Vorrat #%d (%.1f m)" % [s.id, ctx.distance_xz(cr.position, s.position)]}
		return {"ok": false, "state": "", "reason": r2["result"].message}
	var src := int(o.get("source", 0))
	if src == 0 or not ctx.foods.has(src):
		return {"ok": false, "state": "", "reason": "keine haltbare Nahrung bekannt"}
	var f: FoodSource = ctx.foods[src]
	var reach := float(ctx.c("food").get("reach_m", 1.1))
	if ctx.distance_xz(cr.position, f.position) <= reach:
		var r3 := ctx.executor.request(cr.id, "pick_up", src)
		if r3["result"].ok:
			cr.social["store_intent"] = true
			return {"ok": true, "state": "sammelt", "reason": "nimmt %s für den Vorrat auf" % f.display_name}
		BasicBehavior.mark_unusable(cr, ctx, src, r3["result"])
		return {"ok": false, "state": "", "reason": r3["result"].message}
	if BasicBehavior.walk_in_vain(cr, ctx, src, ctx.distance_xz(cr.position, f.position)):
		return {"ok": false, "state": "", "reason": "Nahrung #%d von hier nicht erreichbar" % src}
	var r4 := ctx.executor.request(cr.id, "move_to", 0, f.position, {"arrive_radius_m": reach * 0.8})
	if r4["result"].ok:
		return {"ok": true, "state": "geht_sammeln", "reason": "geht zu %s, um für den Vorrat zu sammeln" % f.display_name}
	BasicBehavior.mark_unusable(cr, ctx, src, r4["result"])
	return {"ok": false, "state": "", "reason": r4["result"].message}


## Nach einem Aufnehmen mit Vorratsabsicht: die getragene Portion ist fürs Einlagern bestimmt.
static func after_pick_up(cr: Creature) -> void:
	if cr.social.get("store_intent", false) and cr.carried_item_id != 0:
		cr.social["store_item"] = cr.carried_item_id
	cr.social.erase("store_intent")
	# Alpha 1.6: Aufnehmen für das Wurzelbeet (TreeFeeding)
	if cr.social.get("tree_intent", false) and cr.carried_item_id != 0:
		cr.social["tree_item"] = cr.carried_item_id
	cr.social.erase("tree_intent")


static func _target_store(cr: Creature, ctx: LifeContext, center: Vector3, kg: float) -> StoragePlace:
	var best: StoragePlace = null
	var bd := INF
	for s in stores(ctx):
		if float(used(ctx, s)["kg"]) + kg > s.capacity_kg:
			continue
		var d := ctx.distance_xz(cr.position, s.position)
		if d < bd:
			bd = d
			best = s
	if best == null and stores(ctx).size() < int(cfg(ctx).get("max_stores", 4)):
		best = create_store(ctx, cr, center)
	return best


## Option „aus dem Vorrat essen“: hungrig, keine bekannte Nahrung, ein bekannter Vorrat mit Inhalt.
static func option_fetch(cr: Creature, ctx: LifeContext, food_u: float, surv: float) -> Dictionary:
	# Aus dem Vorrat gegessen wird im Winter und Frühling (Plan B3) – sonst nur in Not (kritischer Hunger)
	if surv <= 0.0:
		var season: int = ctx.day_night.calendar.season_index(ctx.now()) if ctx.day_night.seasons else 3
		var ok := false
		for se in cfg(ctx).get("eat_seasons", [3, 0]):
			if int(se) == season:
				ok = true
		if not ok:
			return {}
	var best: StoragePlace = null
	var bd := INF
	for s in known_stores(cr, ctx):
		if int(used(ctx, s)["count"]) <= 0:
			continue
		var d := ctx.distance_xz(cr.position, s.position)
		if d < bd:
			bd = d
			best = s
	if best == null:
		return {}
	var dc: Dictionary = ctx.m("decision")
	var parts := {"bedarf": food_u * float(cfg(ctx).get("fetch_weight", 0.9)), "überleben": surv * 0.9, "vorrat": 0.05,
		"weg": -minf(float(dc.get("walk_cost_max", 0.3)), float(dc.get("walk_cost_per_m", 0.015)) * bd)}
	var u := 0.0
	for k in parts:
		u += float(parts[k])
	return {"id": "fetch_store", "goal": "food", "u": u, "parts": parts, "store": best.id}


static func execute_fetch(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var s: StoragePlace = ctx.storages.get(int(o.get("store", 0)), null)
	if s == null:
		return {"ok": false, "state": "", "reason": "Vorrat nicht mehr vorhanden"}
	cr.goal = {"type": "food", "id": 0}
	if StorageSystem.inside(s, cr.position, 0.6):
		# im Vorrat: nächste Portion aufnehmen bzw. essen (Wahrnehmung kennt sie)
		var best := 0
		var bd := INF
		for iid in s.contents:
			var it: FoodItem = ctx.items.get(int(iid), null)
			if it == null or it.carrier_id != 0 or it.reserved_by != 0:
				continue
			var d := ctx.distance_xz(cr.position, it.position)
			if d < bd:
				bd = d
				best = int(iid)
		if best == 0:
			return {"ok": false, "state": "", "reason": "Vorrat leer"}
		var it2: FoodItem = ctx.items[best]
		cr.food_memory[best] = {"pos": [it2.position.x, it2.position.y, it2.position.z], "available_kg": it2.mass_kg, "seen_t": ctx.now(), "kind": "item"}
		return BasicBehavior.pursue_food(cr, ctx, "eat")
	var r := ctx.executor.request(cr.id, "move_to", 0, s.position, {"arrive_radius_m": 0.6})
	if r["result"].ok:
		return {"ok": true, "state": "geht_zum_vorrat", "reason": "geht zum Vorrat #%d (%.1f m)" % [s.id, ctx.distance_xz(cr.position, s.position)]}
	return {"ok": false, "state": "", "reason": r["result"].message}


## Verderb aller Portionen am Boden je Spielstunde (bio Biotage). Rückgabe: verdorbene Masse.
static func spoil(ctx: LifeContext, bio: float) -> float:
	var total := 0.0
	var gone: Array = []
	for iid in ctx.items:
		var it: FoodItem = ctx.items[iid]
		if it.carrier_id != 0 or it.reserved_by != 0:
			continue
		var rate := spoil_rate(ctx, it.food_id)
		if rate <= 0.0:
			continue
		if it.cooked > 0.0 and ctx.fire != null:
			rate *= 1.0 - float(ctx.fire.cfg.get("cooked_spoil_factor", 0.5)) * it.cooked     # Alpha 1.10: gegart hält länger
		if it.dried > 0.0 or it.smoked > 0.0 or it.rendered > 0.0 or it.salt > 0.0 or it.acid > 0.0 or it.alcohol > 0.0:
			rate *= it.preserve_factor(ctx.db.config("agriculture").get("preserve", {}))       # Alpha 1.11: haltbar gemacht
		var loss := it.mass_kg * (1.0 - exp(-rate * bio))
		if it.mass_kg - loss < float(cfg(ctx).get("min_item_kg", 0.002)):
			loss = it.mass_kg
		it.mass_kg -= loss
		total += loss
		if it.mass_kg <= 1e-12:
			gone.append(iid)
	ctx.ledger.spoiled_kg += total
	for iid in gone:
		forget_item(ctx, int(iid))
		ctx.remove_item(int(iid), "verdorben")
	return total


static func audit(ctx: LifeContext) -> Array:
	var p: Array = []
	var seen := {}
	for s in stores(ctx):
		var sp: StoragePlace = s
		for iid in sp.contents:
			if seen.has(iid):
				p.append("Portion #%d liegt in zwei Vorräten" % iid)
			seen[iid] = sp.id
			var it: FoodItem = ctx.items.get(int(iid), null)
			if it == null:
				p.append("Vorrat #%d: Portion #%d fehlt" % [sp.id, iid])
			elif it.carrier_id == 0 and not StorageSystem.inside(sp, it.position, 0.05):
				p.append("Vorrat #%d: Portion #%d liegt außerhalb des Bereichs" % [sp.id, iid])
		if float(used(ctx, sp)["kg"]) > sp.capacity_kg + 1e-6:
			p.append("Vorrat #%d über Kapazität" % sp.id)
	return p
