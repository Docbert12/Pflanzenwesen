class_name BoatBehavior
extends RefCounted
## Alpha 1.17: Boote im einen Entscheider der Wesen – Optionen, kein Freischalter.
##   build_boat  – Stämme (Treibholz) und Schnur am Wasser zusammentragen und zu einem Floß binden
##   hollow_boat – einen dicken Stamm am Wasser mit einer hackenden Schneide aushöhlen, in Abschnitten über Tage
##   rig_boat    – Stange, Tuch und Schnur, die beim Boot liegen, zu einem Segel machen
##   boat_trip   – einsteigen und hinfahren: zu einem Nahrungsort, den es zu Fuß nicht erreicht, oder ein Stück aufs Wasser hinaus (Neugier)
##   aboard      – an Bord: weiterfahren, am Ziel aussteigen, bei Hunger oder Dunkelheit zurück ans nächste Land
## Wer an Bord ist, hat nur diese Optionen: übers Wasser geht niemand.

static func dcfg(ctx: LifeContext) -> Dictionary:
	return ctx.boats.cfg.get("decision", {}) if ctx.boats != null else {}


static func _day(ctx: LifeContext) -> int:
	return ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0


## Wasser mit genug Tiefe höchstens r m neben einer Stelle.
static func water_near(ctx: LifeContext, p: Vector3, r: float, depth: float) -> bool:
	var nav := ctx.nav
	var c0 := nav.world_to_col(p)
	var n := int(ceilf(r / nav.cell))
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var q := c0 + Vector2i(dx, dz)
			if nav.in_bounds(q) and Vector2(dx, dz).length() * nav.cell <= r and nav.water_depth(q) >= depth:
				return true
	return false


## Bauplatz: die nächste trockene Stelle höchstens r m um p, von der aus ein Boot ins Wasser rutschen kann. {} = keine.
static func shore_near(ctx: LifeContext, p: Vector3, r: float) -> Dictionary:
	var nav := ctx.nav
	var c0 := nav.world_to_col(p)
	var n := int(ceilf(r / nav.cell))
	var reach := float(ctx.boats.cfg.get("hull", {}).get("launch_reach_m", 3.0)) - 1.0
	var best := {}
	var bd := INF
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var d := Vector2(dx, dz).length() * nav.cell
			var q := c0 + Vector2i(dx, dz)
			if d > r or d >= bd or not nav.in_bounds(q) or not nav.is_walkable(q) or nav.water_depth(q) > 0.02:
				continue
			if water_near(ctx, nav.col_center(q), reach, 0.2):
				bd = d
				best = {"pos": nav.col_center(q)}
	return best


## Kann das Wesen das Stück mit leeren Händen aufheben?
static func _liftable(cr: Creature, ctx: LifeContext, mp: MaterialPiece) -> bool:
	return mp.mass_kg <= ToolUseSystem.carry_limit_two_kg(cr, ctx)


static func _logs(cr: Creature, ctx: LifeContext, r: float) -> Array:
	var hc: Dictionary = ctx.boats.cfg.get("hull", {})
	var out: Array = []
	var near := MetalBehavior.near_pieces(cr, ctx, r)
	for p in near:
		var mp := p as MaterialPiece
		if mp.material_id == "wood" and mp.shape == "rod" and mp.dims_m.x >= float(hc.get("log_min_len_m", 0.8)) and mp.dims_m.y >= 0.055 and mp.storage_id == 0 \
				and not bool(mp.lithic.get("canoe", false)) and HeavyWork.way_for(ctx, cr, mp, near)["ok"]:          # Alpha 1.18: was zu schwer zum Ziehen ist, geht auf Rollen
			out.append(mp)
	return out


## Wie viele Stämme braucht ein Floß für dieses Wesen? Rechnung mit den vorhandenen Stämmen, dickste zuerst. [] = reicht nicht.
static func raft_for(cr: Creature, ctx: LifeContext, logs: Array) -> Array:
	var bs: BoatSystem = ctx.boats
	var hc: Dictionary = bs.cfg.get("hull", {})
	var list := logs.duplicate()
	list.sort_custom(func(a, b): return a.dims_m.y > b.dims_m.y or a.dims_m.y == b.dims_m.y and a.id < b.id)
	var use: Array = []
	for mp in list:
		if not use.is_empty() and absf(mp.dims_m.x - use[0].dims_m.x) > maxf(mp.dims_m.x, use[0].dims_m.x) * float(hc.get("log_len_tol", 0.45)) * 0.9:
			continue
		use.append(mp)
		if use.size() > int(hc.get("max_logs", 14)):
			return []
		if use.size() >= int(hc.get("min_logs", 3)):
			var h := BoatPhysics.raft(use.map(func(q): return {"l": q.dims_m.x, "d": q.dims_m.y, "vol": q.shape_volume_m3(), "kg": q.mass_kg}), 0.2)
			if BoatPhysics.float_state(h, cr.mass_kg * 1.15, 1000.0, bs.cfg)["ok"]:
				return use
	return []


static func _cords(cr: Creature, ctx: LifeContext, r: float, need_kg: float) -> Array:
	var out: Array = []
	var kg := 0.0
	for p in MetalBehavior.near_pieces(cr, ctx, r):
		var mp := p as MaterialPiece
		if mp.material_id in ["plant_fiber", "sinew"] and mp.shape in ["cord", "bundle"] and not mp.lithic.has("soak_t") and mp.storage_id == 0:
			out.append(mp)
			kg += mp.mass_kg
			if kg >= need_kg:
				return out
	return []


static func options(cr: Creature, ctx: LifeContext, free: float, hungry: bool, food_u: float) -> Array:
	var bs: BoatSystem = ctx.boats
	if bs == null or bs.cfg.is_empty() or cr.tech.is_empty() or cr.tech.has("sea"):          # wer eine Überfahrt vorhat, macht keine Ausflüge
		return []
	var out: Array = []
	var dc := dcfg(ctx)
	var pers := cr.personality
	# Fahrt zu Nahrung, die zu Fuß nicht zu erreichen ist – auch wenn es hungrig ist
	var best := {}
	for id in bs.boats:
		var b: Dictionary = bs.boats[id]
		var p := bs.pos3(b)
		if ctx.distance_xz(cr.position, p) > float(dc.get("radius_m", 9.0)) or not (b["crew"] as Array).is_empty() or bs.seats(int(id)) < 1:
			continue
		if not (int(b["by"]) == cr.id or cr.tech["objects"].has(int(id)) or cr.relations.trust(int(b["by"])) >= 0.4):
			continue
		best = {"id": int(id), "pos": p}
		break
	if not best.is_empty():
		var over := unreachable_food(cr, ctx)
		if not over.is_empty():
			var u := maxf(food_u * 0.9, float(dc.get("trip_weight", 0.22)) * free)
			out.append({"id": "boat_trip", "goal": "food", "u": u, "parts": {"nahrung_drüben": u}, "boat": best["id"], "to": over})
		elif not hungry and free > 0.0 and int(cr.tech.get("trip_day", -9)) + int(dc.get("trip_day_gap", 1)) <= _day(ctx) and (ctx.writing == null or ctx.writing.light_at(cr.position) > 0.4):
			var sp := excursion(cr, ctx, best["id"])
			if not sp.is_empty():
				var u2 := float(dc.get("trip_weight", 0.22)) * free * (0.2 + 0.8 * pers.v("neugier")) * (1.2 - 0.7 * pers.v("vorsicht"))
				out.append({"id": "boat_trip", "goal": "learn", "u": u2, "parts": {"ausfahrt": u2}, "boat": best["id"], "to": sp})
		if not hungry and free > 0.0:
			var rg := rig_option(cr, ctx, best["id"], free)
			if not rg.is_empty():
				out.append(rg)
		return out
	if hungry or free <= 0.0 or int(cr.tech.get("boat_try_day", -1)) == _day(ctx):
		return out
	var ho := hollow_option(cr, ctx, free)
	if not ho.is_empty():
		out.append(ho)
	# Floß bauen: Stämme, Schnur und Wasser beisammen
	var r := float(dc.get("radius_m", 9.0))
	var logs := _logs(cr, ctx, r)
	if logs.size() < int(bs.cfg.get("hull", {}).get("min_logs", 3)):
		return out
	if int(cr.tech["stats"].get("successes", 0)) < int(dc.get("min_experience", 2)) and not WorkSystem.knows_procedure(cr, "verbinden:lashing", "versucht"):
		return out
	var use := raft_for(cr, ctx, logs)
	if use.is_empty():
		return out
	var cords := _cords(cr, ctx, r, float(bs.cfg.get("hull", {}).get("cord_kg_per_log", 0.012)) * float(use.size()))
	if cords.is_empty():
		return out
	var hub := shore_near(ctx, use[0].position, r)
	if hub.is_empty():
		return out
	var u3 := float(dc.get("build_weight", 0.2)) * free * (0.3 + 0.4 * pers.v("neugier") + 0.4 * pers.v("beharrlichkeit"))
	out.append({"id": "build_boat", "goal": "work", "u": u3, "parts": {"floß": u3}, "logs": use.map(func(q): return q.id), "cords": cords.map(func(q): return q.id), "hub": hub["pos"]})
	return out


## Dicker Stamm dicht am Wasser und eine Schneide zum Hacken (in der Hand oder in der Nähe).
static func hollow_option(cr: Creature, ctx: LifeContext, free: float) -> Dictionary:
	var bs: BoatSystem = ctx.boats
	var hc: Dictionary = bs.cfg.get("hollow", {})
	var dc := dcfg(ctx)
	var trunk: MaterialPiece = null
	var tool := 0
	var near := MetalBehavior.near_pieces(cr, ctx, float(dc.get("radius_m", 9.0)))
	for p in near:
		var mp := p as MaterialPiece
		if mp.material_id == "wood" and mp.shape == "rod" and mp.dims_m.y >= float(hc.get("min_d_m", 0.15)) and mp.dims_m.x >= float(hc.get("min_len_m", 1.0)) and mp.storage_id == 0 and not bool(mp.lithic.get("canoe", false)):
			if trunk == null and (float(mp.lithic.get("hollow_m3", 0.0)) > 0.0 or carries(mp, cr, ctx)) and water_near(ctx, mp.position, float(bs.cfg.get("hull", {}).get("launch_reach_m", 3.0)) - 0.5, 0.25):
				trunk = mp
		elif tool == 0 and mp.id != cr.held_object_id and LithicForm.can(mp, "hacken", ctx) and _liftable(cr, ctx, mp):
			tool = mp.id
	if trunk == null:
		return {}
	var in_hand := bs.hollow_tool(cr)
	if not in_hand.is_empty() and bool(in_hand["chop"]):
		tool = cr.held_object_id
	if tool == 0:
		return {}
	var begun := float(trunk.lithic.get("hollow_m3", 0.0)) > 0.0
	var u := float(dc.get("build_weight", 0.2)) * free * (0.2 + 0.3 * cr.personality.v("neugier") + 0.5 * cr.personality.v("beharrlichkeit")) * (1.3 if begun else 0.9)
	return {"id": "hollow_boat", "goal": "work", "u": u, "parts": {"einbaum": u}, "log": trunk.id, "tool": tool}


## Trüge dieser Stamm, ausgehöhlt, das Wesen? (Überschlag wie bei einem Floß: das Wesen sieht, wie dick er ist)
static func carries(mp: MaterialPiece, cr: Creature, ctx: LifeContext) -> bool:
	var bs: BoatSystem = ctx.boats
	var left := maxf(0.1 * mp.mass_kg, mp.mass_kg - bs.hollow_goal(mp) * mp.material().density)
	return bool(BoatPhysics.float_state(BoatPhysics.dugout(mp.dims_m.x, mp.dims_m.y, left, 0.0), cr.mass_kg * 1.1, 1000.0, bs.cfg)["ok"])


## Stange, Tuch und Schnur beim Boot: {} = nicht alles da oder schon ein Segel gesetzt.
static func rig_option(cr: Creature, ctx: LifeContext, id: int, free: float) -> Dictionary:
	var bs: BoatSystem = ctx.boats
	var sc: Dictionary = bs.cfg.get("sail", {})
	if float(bs.hull(id).get("sail_m2", 0.0)) > 0.0:
		return {}
	var mast := 0
	var cloth := 0
	var cord := 0
	for p in MetalBehavior.near_pieces(cr, ctx, 6.0):
		var mp := p as MaterialPiece
		if mp.storage_id != 0 or not _liftable(cr, ctx, mp) and cr.held_object_id != mp.id:
			continue
		var kind := str(mp.lithic.get("kind", ""))
		if mast == 0 and mp.shape == "rod" and mp.material_id == "wood" and mp.dims_m.x >= float(sc.get("mast_min_len_m", 0.8)) and mp.dims_m.y >= 0.015:
			mast = mp.id
		elif cloth == 0 and (kind in ["textile", "mat"] or mp.material_id == "hide") and float(mp.lithic.get("area_m2", mp.dims_m.x * mp.dims_m.y)) >= float(sc.get("min_area_m2", 0.15)):
			cloth = mp.id
		elif cord == 0 and kind == "cord":
			cord = mp.id
	if mast == 0 or cloth == 0 or cord == 0:
		return {}
	var u := float(dcfg(ctx).get("rig_weight", 0.16)) * free * (0.2 + 0.8 * cr.personality.v("neugier"))
	return {"id": "rig_boat", "goal": "work", "u": u, "parts": {"segel": u}, "boat": id, "mast": mast, "cloth": cloth, "cord": cord}


## Etwas zum Paddeln oder Staken in der Nähe: ein flaches Holz oder eine lange Stange. 0 = nichts (dann mit den Händen).
static func paddle_near(cr: Creature, ctx: LifeContext, r: float) -> int:
	var pc: Dictionary = ctx.boats.cfg.get("paddle", {})
	var pole := 0
	for p in MetalBehavior.near_pieces(cr, ctx, r):
		var mp := p as MaterialPiece
		if mp.material_id != "wood" or mp.storage_id != 0 or not (mp.id == cr.held_object_id or _liftable(cr, ctx, mp)):
			continue
		if minf(mp.dims_m.y, mp.dims_m.z) < 0.05 and maxf(mp.dims_m.y, mp.dims_m.z) >= float(pc.get("blade_min_w_m", 0.07)):
			return mp.id
		if pole == 0 and mp.shape == "rod" and mp.dims_m.x >= float(pc.get("pole_min_len_m", 1.0)):
			pole = mp.id
	return pole


## Nahrungsort, den das Wesen kennt, aber zu Fuß nicht erreicht: [x, z] einer Wasserstelle davor.
static func unreachable_food(cr: Creature, ctx: LifeContext) -> Array:
	for fid in cr.unreachable:
		var f: FoodSource = ctx.foods.get(int(fid), null)
		var fm: Dictionary = cr.food_memory.get(int(fid), {})
		if f == null or fm.is_empty():
			continue
		var p: Vector3 = f.position
		if water_near(ctx, p, 6.0, 0.15):
			return [p.x, p.z]
	return []


## Ausfahrt aus Neugier: ein Punkt auf dem Wasser in 6 bis 40 m Entfernung.
static func excursion(cr: Creature, ctx: LifeContext, id: int) -> Array:
	var bs: BoatSystem = ctx.boats
	var p := bs.pos3(bs.boats[id])
	var need := float(bs.state_of(id, cr.mass_kg).get("draught_m", 0.2)) + 0.1
	for _k in 24:
		var a := cr.rng.randf() * TAU
		var d := cr.rng.randf_range(6.0, 40.0)
		var q := p + Vector3(cos(a) * d, 0, sin(a) * d)
		var c := ctx.nav.world_to_col(q)
		if ctx.nav.in_bounds(c) and ctx.nav.water_depth(c) >= need:
			return [q.x, q.z]
	return []


## Optionen an Bord (ersetzen alle anderen).
static func aboard(cr: Creature, ctx: LifeContext) -> Array:
	var bs: BoatSystem = ctx.boats
	var id := bs.boat_of(cr)
	if not bs.boats.has(id):
		cr.tech.erase("aboard")
		return []
	var over := SeaBehavior.aboard(cr, ctx)
	if not over.is_empty():
		return [over]
	var trip: Dictionary = cr.tech.get("trip", {})
	if not trip.is_empty() and not bool(trip.get("there", false)):
		return [{"id": "aboard", "goal": "travel", "u": 1.0, "parts": {"fahrt": 1.0}, "do": "sail", "to": trip["to"], "boat": id}]
	return [{"id": "aboard", "goal": "travel", "u": 1.0, "parts": {"an_land": 1.0}, "do": "land", "boat": id}]


static func _req(cr: Creature, ctx: LifeContext, type: String, target: int, params: Dictionary, state: String, why: String) -> Dictionary:
	var r := ctx.executor.request(cr.id, type, target, null, params)
	var ok: bool = (r["result"] as ActionResult).ok
	return {"ok": ok, "state": state, "reason": why if ok else "%s – geht nicht: %s" % [why, (r["result"] as ActionResult).message]}


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var bs: BoatSystem = ctx.boats
	match str(o["id"]):
		"build_boat":
			var hub: Vector3 = o["hub"]
			for nid in (o["logs"] as Array) + (o["cords"] as Array):
				var np = ctx.position_of(int(nid))
				if np == null:
					return {"ok": false, "state": "", "reason": "ein Teil ist weg"}
				if ctx.distance_xz(np, hub) <= 1.8 and cr.held_object_id != int(nid):
					continue
				if cr.held_object_id == int(nid):
					if ctx.distance_xz(cr.position, hub) > 1.2:
						return WritingBehavior._go(cr, ctx, hub, "trägt einen Stamm ans Wasser")
					return _req(cr, ctx, "drop", 0, {}, "legt_ab", "legt ein Teil am Wasser ab")
				if ctx.distance_xz(cr.position, np) > 0.9:
					return WritingBehavior._go(cr, ctx, np, "holt einen Stamm für ein Floß")
				if _liftable(cr, ctx, ctx.material_pieces[int(nid)]):
					return WritingBehavior._lift(cr, ctx, int(nid), "nimmt ein Teil für ein Floß auf")
				if cr.held_object_id != 0:
					return _req(cr, ctx, "drop", 0, {}, "legt_ab", "legt ab, was es in der Hand hat")
				var lg: MaterialPiece = ctx.material_pieces[int(nid)]
				var near := MetalBehavior.near_pieces(cr, ctx, 12.0).filter(func(q): return not q.id in (o["logs"] as Array))
				var wy := HeavyWork.way_for(ctx, cr, lg, near)
				if str(wy["mode"]) == "rollen":          # Alpha 1.18: erst die Rollen an den Stamm legen
					for rid in wy["rollers"]:
						var rp = ctx.position_of(int(rid))
						if cr.held_object_id == int(rid):
							if ctx.distance_xz(cr.position, np) > 1.0:
								return WritingBehavior._go(cr, ctx, np, "bringt eine Rolle zum Stamm")
							return _req(cr, ctx, "drop", 0, {}, "legt_ab", "legt eine Rolle an den Stamm")
						if ctx.distance_xz(rp, np) > 1.5:
							return WritingBehavior._go(cr, ctx, rp, "holt eine Rolle für den Stamm") if ctx.distance_xz(cr.position, rp) > 0.9 else WritingBehavior._lift(cr, ctx, int(rid), "nimmt einen runden Stab als Rolle")
					return _req(cr, ctx, "drag", int(nid), {"toward": hub, "dist_m": minf(1.5, ctx.distance_xz(np, hub)), "rollers": wy["rollers"]}, "rollt", "rollt einen schweren Stamm ans Wasser")
				return _req(cr, ctx, "drag", int(nid), {"toward": hub, "dist_m": minf(2.0, ctx.distance_xz(np, hub))}, "zieht", "zieht einen Stamm ans Wasser")
			if ctx.distance_xz(cr.position, hub) > 1.2:
				return WritingBehavior._go(cr, ctx, hub, "geht zum Bauplatz am Wasser")
			var br := _req(cr, ctx, "build_raft", int(o["logs"][0]), {"logs": o["logs"], "cords": o["cords"]}, "bindet", "bindet Stämme zu einem Floß")
			if br["ok"]:
				cr.tech["boat_try_day"] = _day(ctx)
			return br
		"hollow_boat":
			var h := WritingBehavior._hold(cr, ctx, int(o["tool"]), "holt eine Schneide zum Hacken")
			if not h.is_empty():
				return h
			var lp = ctx.position_of(int(o["log"]))
			if lp == null:
				return {"ok": false, "state": "", "reason": "der Stamm ist weg"}
			if ctx.distance_xz(cr.position, lp) > 1.2:
				return WritingBehavior._go(cr, ctx, lp, "geht zu dem dicken Stamm")
			return _req(cr, ctx, "hollow_log", int(o["log"]), {}, "höhlt_aus", "höhlt einen Stamm aus")
		"rig_boat":
			var rid := int(o["boat"])
			if not bs.boats.has(rid):
				return {"ok": false, "state": "", "reason": "das Boot ist weg"}
			var rb := bs.pos3(bs.boats[rid])
			for k in ["mast", "cloth", "cord"]:
				var kp = ctx.position_of(int(o[k]))
				if kp == null:
					return {"ok": false, "state": "", "reason": "ein Teil ist weg"}
				if cr.held_object_id == int(o[k]):
					if ctx.distance_xz(cr.position, rb) > 2.2:
						var lc := bs._land_near(rb, 6.0)
						return WritingBehavior._go(cr, ctx, ctx.nav.col_center(lc) if lc.x >= 0 else rb, "trägt ein Teil zum Boot")
					return _req(cr, ctx, "drop", 0, {}, "legt_ab", "legt ein Teil am Boot ab")
				if ctx.distance_xz(kp, rb) <= 3.4:
					continue
				if ctx.distance_xz(cr.position, kp) > 0.9:
					return WritingBehavior._go(cr, ctx, kp, "holt ein Teil für das Segel")
				return WritingBehavior._lift(cr, ctx, int(o[k]), "nimmt ein Teil für das Segel")
			if ctx.distance_xz(cr.position, rb) > 2.4:
				var lc2 := bs._land_near(rb, 6.0)
				return WritingBehavior._go(cr, ctx, ctx.nav.col_center(lc2) if lc2.x >= 0 else rb, "geht zum Boot")
			return _req(cr, ctx, "rig_sail", rid, {"mast": o["mast"], "cloth": o["cloth"], "cord": o["cord"]}, "setzt_segel", "setzt ein Segel")
		"boat_trip":
			var id := int(o["boat"])
			if not bs.boats.has(id):
				return {"ok": false, "state": "", "reason": "das Boot ist weg"}
			var bp := bs.pos3(bs.boats[id])
			var pad := paddle_near(cr, ctx, 6.0)
			if pad != 0 and cr.held_object_id != pad:
				var pp: Vector3 = ctx.position_of(pad)
				var ph := WritingBehavior._go(cr, ctx, pp, "holt etwas zum Paddeln") if ctx.distance_xz(cr.position, pp) > 0.9 else WritingBehavior._lift(cr, ctx, pad, "nimmt etwas zum Paddeln")
				if ph["ok"]:
					return ph
			if not bs.can_board(cr, id)["ok"]:
				var c := bs._land_near(bp, 6.0)
				if c.x < 0 or ctx.distance_xz(cr.position, ctx.nav.col_center(c)) < 0.4:
					return {"ok": false, "state": "", "reason": "kommt nicht an das Boot"}
				return WritingBehavior._go(cr, ctx, ctx.nav.col_center(c), "geht zum Boot")
			cr.tech["trip"] = {"to": o["to"], "from": [cr.position.x, cr.position.z], "there": false, "t": ctx.now(), "why": str(o["goal"])}
			cr.tech["trip_day"] = _day(ctx)
			return _req(cr, ctx, "board_boat", id, {}, "steigt_ein", "steigt ins Boot")
		"aboard":
			if str(o["do"]) in ["sea", "wait"]:
				return SeaBehavior.execute(cr, o, ctx)
			var bid := int(o["boat"])
			var trip: Dictionary = cr.tech.get("trip", {})
			if str(o["do"]) == "sail":
				var at := bs.pos3(bs.boats[bid])
				if Vector2(float(o["to"][0]) - at.x, float(o["to"][1]) - at.z).length() < 6.0 and bs._land_near(at, 1.8).x >= 0 or Vector2(float(o["to"][0]) - at.x, float(o["to"][1]) - at.z).length() < 2.5:
					trip["there"] = true
					cr.tech["trip"] = trip
				else:
					var sr := _req(cr, ctx, "sail_boat", bid, {"pos": o["to"]}, "fährt", "fährt mit dem Boot")
					trip["tries"] = int(trip.get("tries", 0)) + 1
					if not sr["ok"] or int(trip["tries"]) > 2:
						trip["there"] = true
					cr.tech["trip"] = trip
					return sr
			# an Land: hier aussteigen oder, wenn hier keines ist, zurück zum Ausgangsort
			if bs._land_near(bs.pos3(bs.boats[bid]), 1.8).x >= 0:
				cr.tech.erase("trip")
				return _req(cr, ctx, "leave_boat", 0, {}, "steigt_aus", "steigt aus")
			var home: Array = trip.get("from", [bs.pos3(bs.boats[bid]).x, bs.pos3(bs.boats[bid]).z])
			return _req(cr, ctx, "sail_boat", bid, {"pos": home}, "fährt", "fährt zurück ans Land")
	return {"ok": false, "state": "", "reason": "unbekannt"}
