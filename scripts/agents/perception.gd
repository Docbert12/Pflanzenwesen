class_name Perception
extends RefCounted
## Einfache Wahrnehmung (kein episodisches Gedächtnis):
## - Reichweite: perception.radius_m (Excel: Wahrnehmung 10 m) × Fähigkeit „perception“ (Kopf).
## - Sichtprüfung: Voxel-Strahl von Augenhöhe zum Ziel; feste Zelle dazwischen → nicht sichtbar.
## - Merkliste: Ziel-ID → Position, gesehene verfügbare Menge, Zeitpunkt; verfällt nach memory_s.
## - Ein Wesen kennt nur, was es gesehen hat – nie automatisch alle Quellen der Karte.
## - Ereignisse (Prompt 4): broadcast() verteilt einen Weltfakt als Observation nur an Wesen in
##   Reichweite mit Sichtlinie; Beteiligte nehmen ihre eigene Beteiligung immer wahr (Qualität 1).

static func scan(cr: Creature, ctx: LifeContext) -> void:
	var pc: Dictionary = ctx.c("perception")
	var radius := float(pc.get("radius_m", 10.0)) * float(cr.caps.get("perception", 1.0))
	# Alpha 1.10: nachts sieht man weniger weit – nur auf Karten mit Jahreslauf; im Licht eines Feuers wieder voll
	if ctx.climate != null and ctx.climate.enabled and ctx.fire != null and ctx.day_night.light(ctx.now()) < 0.05:
		var nf := float(ctx.fire.cfg.get("night_perception_factor", 0.6))
		radius *= lerpf(nf, 1.0, ctx.fire.light_at(cr.position))
	var eye := cr.position + Vector3(0, float(pc.get("eye_height_m", 0.75)), 0)
	var now := ctx.now()
	cr.visible_food.clear()
	# Alpha 1.5.1 (Leistung, dasselbe Ergebnis): Steht das Wesen noch an derselben Stelle und hat sich das Gelände nicht
	# geändert, gilt jeder Strahl vom letzten Blick weiter. Portionen im Vorrat liegen zu hunderten am selben Ort – ein Strahl.
	var rev := ctx.terrain.revision()
	if cr.sight_eye != eye or cr.sight_rev != rev or cr.sight_radius != radius:
		cr.sight_eye = eye
		cr.sight_rev = rev
		cr.sight_radius = radius
		cr.sight_far.clear()
		cr.sight_item.clear()
	for fid in food_candidates(ctx, eye, radius, int(pc.get("max_food_seen", 40))):
		var f: FoodSource = ctx.foods[fid]
		var fp := f.position + Vector3(0, 0.3, 0)
		var free = cr.sight_far.get(fp)
		if free == null:
			free = _line_of_sight(ctx, eye, fp, eye.distance_to(fp))
			cr.sight_far[fp] = free
		if not free:
			continue
		cr.visible_food.append(fid)
		if f.amount_kg <= 1e-6:
			cr.food_memory.erase(fid)      # gesehen: leer
			continue
		cr.food_memory[fid] = {"pos": [f.position.x, f.position.y, f.position.z], "available_kg": f.available_kg(), "seen_t": now, "kind": f.kind}
	for iid in ctx.items:
		var it: FoodItem = ctx.items[iid]
		if it.carrier_id != 0:
			continue
		var ip := it.position
		var see = cr.sight_item.get(ip)
		if see == null:
			var dist2 := eye.distance_to(ip)
			see = dist2 <= radius and _line_of_sight(ctx, eye, ip + Vector3(0, 0.1, 0), dist2)
			cr.sight_item[ip] = see
		if see:
			cr.visible_food.append(iid)
			var m = cr.food_memory.get(iid)
			if m != null and m["kind"] == "item" and m["pos"][0] == ip.x and m["pos"][1] == ip.y and m["pos"][2] == ip.z:
				m["available_kg"] = it.mass_kg      # bekannt und unbewegt: nur Menge und Zeit nachführen
				m["seen_t"] = now
			else:
				cr.food_memory[iid] = {"pos": [ip.x, ip.y, ip.z], "available_kg": it.mass_kg, "seen_t": now, "kind": "item"}
	# Sichtbare andere Wesen (nächste 8): Position, ob sie sichtbar etwas tragen; Vertrautheit wächst leicht
	cr.visible_creatures.clear()
	var vis: Array = []
	for oid in ctx.nearby_creatures(cr.position, radius):
		if oid == cr.id:
			continue
		var o: Creature = ctx.creatures[oid]
		var d := ctx.distance_xz(cr.position, o.position)
		if d > radius:
			continue
		vis.append({"id": oid, "d": d})
	vis.sort_custom(func(a, b): return a["d"] < b["d"])
	for v in vis.slice(0, 8):
		var o2: Creature = ctx.creatures[v["id"]]
		var tp := o2.position + Vector3(0, 0.5, 0)
		if not _line_of_sight(ctx, eye, tp, eye.distance_to(tp)):
			continue
		cr.visible_creatures.append({"id": o2.id, "d": v["d"], "alive": o2.alive, "carrying": o2.carried_item_id != 0})
		if o2.alive and ctx.mind_cfg.size() > 0:
			cr.relations.ensure(cr, o2, now, ctx.mind_cfg)
			cr.relations.touch(o2.id, 0.003, now, ctx.mind_cfg)
	var mem_s := float(pc.get("memory_s", 120.0))
	for k in cr.food_memory.keys():
		if now - float(cr.food_memory[k]["seen_t"]) > mem_s or (not ctx.foods.has(k) and not ctx.items.has(k)):
			cr.food_memory.erase(k)
	for k in cr.unreachable.keys():
		if now > float(cr.unreachable[k]):
			cr.unreachable.erase(k)
	AppearanceSystem.update(cr, ctx)          # Alpha 1.7 (D22): wer sieht ungewohnt aus?


## Alpha 1.5.1: Nahrungsquellen im Umkreis (Abstand vom Auge zur Quelle ≤ radius) in derselben Reihenfolge wie ctx.foods
## (aufsteigende ID). Raster 4 m, weil Quellen fest stehen; neu gebaut, wenn Quellen dazukommen, sonst alle 60 s.
## Aufmerksamkeit: sind es mehr als max_seen, zählen nur die nächsten max_seen (perception.max_food_seen) – auf großen
## Beständen (Wildbestand, Alpha 1.5.1) prüft ein Wesen also nicht hunderte Quellen je Blick.
static func food_candidates(ctx: LifeContext, eye: Vector3, radius: float, max_seen: int = 40) -> Array:
	var cell := 4.0
	if ctx.food_grid_n != ctx.foods.size() or ctx.now() - ctx.food_grid_t > 60.0:
		ctx.food_grid.clear()
		for fid in ctx.foods:
			var fp: Vector3 = (ctx.foods[fid] as FoodSource).position
			var k := Vector2i(int(floor(fp.x / cell)), int(floor(fp.z / cell)))
			if not ctx.food_grid.has(k):
				ctx.food_grid[k] = []
			(ctx.food_grid[k] as Array).append(fid)
		ctx.food_grid_n = ctx.foods.size()
		ctx.food_grid_t = ctx.now()
	var x0 := int(floor((eye.x - radius) / cell))
	var x1 := int(floor((eye.x + radius) / cell))
	var z0 := int(floor((eye.z - radius) / cell))
	var z1 := int(floor((eye.z + radius) / cell))
	var ids: Array = []
	var ds := PackedFloat64Array()
	for gz in range(z0, z1 + 1):
		for gx in range(x0, x1 + 1):
			var b = ctx.food_grid.get(Vector2i(gx, gz), null)
			if b == null:
				continue
			for fid in b:
				var f: FoodSource = ctx.foods.get(fid, null)
				if f == null:
					continue
				var d := eye.distance_to(f.position + Vector3(0, 0.3, 0))
				if d <= radius:
					ids.append(fid)
					ds.append(d)
	if ids.size() <= max_seen or max_seen <= 0:
		ids.sort()
		return ids
	# die nächsten max_seen: alle näher als der Abstand auf Platz max_seen, bei Gleichstand die kleineren IDs
	# (native Sortierung statt Vergleichsfunktion – auf der Lichtung im Jahreslauf rund 400 Quellen je Blick)
	var sorted := ds.duplicate()
	sorted.sort()
	var cut := sorted[max_seen - 1]
	var out: Array = []
	var tie: Array = []
	for i in ids.size():
		if ds[i] < cut:
			out.append(ids[i])
		elif ds[i] == cut:
			tie.append(ids[i])
	tie.sort()
	out.append_array(tie.slice(0, max_seen - out.size()))
	out.sort()
	return out


static func _line_of_sight(ctx: LifeContext, from: Vector3, to: Vector3, dist: float) -> bool:
	var hit := ctx.terrain.raycast(from, to - from, dist)
	return not hit["hit"] or float(hit["distance"]) >= dist - 0.35


## Verteilt ein Ereignis an alle Wesen, die es wahrnehmen können. Effizienz: nur Kandidaten aus dem
## räumlichen Raster im Sichtbarkeitsradius, je Kandidat höchstens ein Voxel-Strahl.
static func broadcast(ctx: LifeContext, ev: Dictionary) -> void:
	var oc: Dictionary = ctx.m("observation")
	var pos: Vector3 = ev.get("position", Vector3.ZERO)
	var vis := float(ev.get("visibility_m", oc.get("gesture_visibility_m", 10.0)))
	var qmin := float(oc.get("quality_min", 0.15))
	var radius_base := float(ctx.c("perception").get("radius_m", 10.0))
	var eye_h := float(ctx.c("perception").get("eye_height_m", 0.75))
	var actor := int(ev.get("actor", 0))
	var target := int(ev.get("target", 0))
	var stats: Dictionary = ctx.observation_stats
	stats["events"] = int(stats.get("events", 0)) + 1
	var seen_by: Array = []     # Alpha 1.12: wer das Ereignis wahrgenommen hat (Projekte, Ansprüche)
	ctx.last_observers.clear()       # Diagnose: nur die Beobachter dieses Ereignisses (bis Alpha 1.5 wuchs die Liste ohne Grenze)
	for oid in ctx.nearby_creatures(pos, vis):
		var cr: Creature = ctx.creatures[oid]
		if not cr.alive:
			continue
		var q := 0.0
		if oid == actor or oid == target:
			q = float(oc.get("self_quality", 1.0))
		elif bool(ev.get("audible", false)):
			# Alpha 1.8: Klang – gehört ohne Sichtlinie, Reichweite = Hörweite des Ereignisses (visibility_m)
			var dist_a := cr.position.distance_to(pos)
			if dist_a > vis:
				continue
			q = clampf(1.0 - 0.7 * dist_a / maxf(vis, 0.1), 0.0, 1.0)
		else:
			var reach := minf(vis, radius_base * float(cr.caps.get("perception", 1.0)))
			var eye := cr.position + Vector3(0, eye_h, 0)
			var tp := pos + Vector3(0, 0.4, 0)
			var dist := eye.distance_to(tp)
			if dist > reach:
				continue
			stats["raycasts"] = int(stats.get("raycasts", 0)) + 1
			if not _line_of_sight(ctx, eye, tp, dist):
				continue
			q = clampf((1.0 - 0.6 * dist / maxf(reach, 0.1)) * float(cr.caps.get("perception", 1.0)), 0.0, 1.0)
		if q < qmin:
			continue
		var o := Observation.new()
		o.observer_id = oid
		o.t = ctx.now()
		o.event_type = str(ev["type"])
		o.actor_id = actor
		o.target_id = target
		o.participants = [actor, target].filter(func(x): return x != 0)
		o.position = pos
		o.consequences = ev.get("consequences", {}).duplicate(true)
		o.quality = q
		o.event_seq = int(ev.get("seq", 0))
		stats["observations"] = int(stats.get("observations", 0)) + 1
		ctx.last_observers.append({"id": oid, "q": snappedf(q, 0.01)})
		seen_by.append(oid)
		LearningSystem.on_observation(cr, o, ctx)
		ProblemSolver.on_observation(cr, o, ctx)
	if ctx.community != null and not seen_by.is_empty():
		ctx.community.on_event(ev, seen_by)
	if ctx.society != null and not seen_by.is_empty():
		ctx.society.on_event(ev, seen_by)
	if ctx.metallurgy != null and not seen_by.is_empty():
		MetalLore.on_event(ctx, ev, seen_by)   # Alpha 1.15: Verfahrenswissen aus Gesehenem
	if ctx.writing != null and not seen_by.is_empty():
		ctx.writing.on_event(ev, seen_by)      # Alpha 1.16: wer das Schreiben gesehen hat, kennt den Autor
