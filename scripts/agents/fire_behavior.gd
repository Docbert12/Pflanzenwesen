class_name FireBehavior
extends RefCounted
## Alpha 1.10 (Roadmap Muss 3, 4, 7): Feuer im Entscheider der Wesen – Optionen, kein zweiter Entscheider.
##   warm_at_fire – kalt (wirksame Temperatur unter cold_c) und ein Feuer in Sicht → sich daneben setzen
##   cook         – trägt eine rohe Portion, ein Feuer in der Nähe → hinlegen zum Garen (danach wie jede Portion aufheben)
##   feed_fire    – ein kleines Feuer in der Nähe und Brennstoff in der Hand → nachlegen
##   take_fire    – ein Feuer fern der Heimat (Lebensbaum) und ein Holzstab in der Hand → Fackel entzünden; mit Fackel heim und
##                  an der Feuerstelle ablegen (Glut tragen, Feuerstelle); mit freien Händen einen brennenden Ast aufheben (Plan B21)
##   flee_fire    – ein Vegetationsfeuer kommt nahe → abbrechen, was gerade läuft, und weglaufen (Plan B20)
##   watch_fire   – neugierig aus sicherem Abstand zusehen (so lernen Wesen Feuer in der Natur kennen)
## Alle Optionen gibt es nur, wenn ein Feuer brennt oder das Wesen eine Fackel trägt (Karte „Lichtung“ unverändert).

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.fire.cfg.get("behavior", {}) if ctx.fire != null else {}


static func _nearest_fire(cr: Creature, ctx: LifeContext, r: float) -> Dictionary:
	var best := {}
	for id in ctx.fire.burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null or mp.carrier_id != 0 or mp.assembly_id != 0:
			continue
		var d := ctx.distance_xz(cr.position, mp.position)
		if d <= r and (best.is_empty() or d < float(best["d"])):
			best = {"id": id, "d": d, "pos": mp.position}
	return best


# ── Gefahr (Plan B20) ────────────────────────────

## Vegetationsfeuer im Umkreis r: {d: Abstand zum Rand der nächsten brennenden Zelle, away: Richtung weg davon}; leer = keine Gefahr.
static func danger(pos: Vector3, ctx: LifeContext, r: float) -> Dictionary:
	var fs: FireSystem = ctx.fire
	if fs == null or fs.cells.is_empty() or ctx.ecology == null:
		return {}
	var best := INF
	var sum := Vector2.ZERO
	for c in fs.cells:
		var d := fs.cell_gap(int(c), pos)
		if d > r:
			continue
		best = minf(best, d)
		var cp := fs.cell_center(int(c))
		var v := Vector2(pos.x - cp.x, pos.z - cp.z)
		sum += v / maxf(0.25, v.length_squared())
	if best == INF:
		return {}
	return {"d": best, "away": sum.normalized() if sum.length() > 1e-4 else Vector2(1, 0)}


## Vor den Flammen wird jede laufende Handlung abgebrochen (vom Entscheider gerufen); wer schon flieht, läuft weiter.
static func alarm(cr: Creature, ctx: LifeContext) -> void:
	var run: GameAction = ctx.executor.running.get(cr.id, null)
	if run == null:
		return
	var dg := danger(cr.position, ctx, float(cfg(ctx).get("flee_m", 2.5)))
	if dg.is_empty() or (str(cr.decision.get("chosen", "")) == "flee_fire" and run.type == "move_to" and ctx.now() - float(cr.decision.get("t", 0.0)) < 3.0):
		return
	ctx.executor.cancel(cr.id, "fire_alarm", "Feuer in %.1f m" % float(dg["d"]))


## Wohin? Stellen rundum in flee_dist_m (und kürzer), die am weitesten von brennenden Zellen liegen; der Weg dorthin soll nicht durch Flammen führen.
static func _refuge(cr: Creature, ctx: LifeContext) -> Array:
	var fs: FireSystem = ctx.fire
	var c := cfg(ctx)
	var fd := float(c.get("flee_dist_m", 8.0))
	var out: Array = []
	for k in 16:
		var a := TAU * float(k) / 16.0
		for f in [1.0, 0.6]:
			var p := cr.position + Vector3(cos(a), 0, sin(a)) * fd * float(f)
			var col := ctx.nav.world_to_col(p)
			if not ctx.nav.in_bounds(col) or not ctx.nav.is_walkable(col):
				continue
			var free := 12.0
			for cell in fs.cells:
				free = minf(free, fs.cell_gap(int(cell), p))
			var through := 0.0
			var n := int(fd * float(f))
			for i in range(1, n + 1):
				if fs.cells.has(ctx.ecology.cell_of(cr.position + (p - cr.position) * float(i) / float(n))):
					through += 1.0
			out.append([-(free - 3.0 * through) + 0.02 * fd * float(f) + 0.001 * float(k), p])
	out.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	return out.slice(0, 5).map(func(x): return x[1])


## Nächstes Feuer in der Natur (brennende Zelle oder brennendes Stück fern der Feuerstelle): {pos, d}.
static func _wild_fire(cr: Creature, ctx: LifeContext, r: float) -> Dictionary:
	var fs: FireSystem = ctx.fire
	var best := {}
	for c in fs.cells:
		var cp := fs.cell_center(int(c))
		var d := ctx.distance_xz(cr.position, cp)
		if d <= r and (best.is_empty() or d < float(best["d"])):
			best = {"pos": cp, "d": d}
	var hr := float(cfg(ctx).get("home_r_m", 6.0))
	for id in fs.burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null or not mp.is_free():
			continue
		var d2 := ctx.distance_xz(cr.position, mp.position)
		if d2 <= r and (best.is_empty() or d2 < float(best["d"])) and ctx.distance_xz(mp.position, home(ctx)) > hr:
			best = {"pos": mp.position, "d": d2}
	return best


static func _fire_at_home(ctx: LifeContext) -> bool:
	var h := home(ctx)
	var r := float(cfg(ctx).get("home_r_m", 6.0))
	for id in ctx.fire.burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp != null and mp.is_free() and ctx.distance_xz(mp.position, h) <= r:
			return true
	return false


## Brennender Ast am Boden, den man am kalten Ende fassen kann: fern der Feuerstelle, nicht mehr in den Flammen des Bewuchses.
static func _burning_branch(cr: Creature, ctx: LifeContext, r: float) -> int:
	var fs: FireSystem = ctx.fire
	var best := 0
	var bd := r
	for id in fs.burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null or not mp.is_free() or not ToolUseSystem.is_torch(ctx, mp) or fs.cells.has(ctx.ecology.cell_of(mp.position) if ctx.ecology != null else -1):
			continue
		var d := ctx.distance_xz(cr.position, mp.position)
		if d < bd and ctx.distance_xz(mp.position, home(ctx)) > float(cfg(ctx).get("home_r_m", 6.0)) and ToolUseSystem.check_torch(ctx, cr, int(id)).ok:
			best = int(id)
			bd = d
	return best


## Feuerstelle: erste begehbare, trockene Spalte auf einem Ring um den Lebensbaum (hearth_offset_m … +2 m; feste
## Reihenfolge der Winkel) – sonst stünde sie unter Umständen im Stamm oder im Wasser.
static func home(ctx: LifeContext) -> Vector3:
	var c := ctx.tree_center()
	var r0 := float(ctx.fire.cfg.get("behavior", {}).get("hearth_offset_m", 3.0))
	for ring in 3:
		for k in 8:
			var a := float(k) * TAU / 8.0
			var p := c + Vector3(cos(a), 0, sin(a)) * (r0 + float(ring))
			var col := ctx.nav.world_to_col(p)
			if ctx.nav.in_bounds(col) and ctx.nav.is_walkable(col) and ctx.terrain.water_depth_m(col.x, col.y) <= 0.0:
				return Vector3(p.x, ctx.nav.ground_y(col), p.z)
	return c + Vector3(r0, 0, 0)


static func options(cr: Creature, ctx: LifeContext, food_u: float, free: float) -> Array:
	var out: Array = []
	var fs: FireSystem = ctx.fire
	var c := cfg(ctx)
	var held_burning: bool = cr.held_object_id != 0 and fs.is_burning(cr.held_object_id)
	if not fs.active() and not held_burning:
		return out
	var flee_m := float(c.get("flee_m", 2.5))
	var dg := danger(cr.position, ctx, flee_m)
	if not dg.is_empty():
		var pf := {"gefahr": float(c.get("flee_weight", 4.0)) * (1.0 - 0.4 * float(dg["d"]) / flee_m)}
		return [{"id": "flee_fire", "goal": "safety", "u": float(pf["gefahr"]), "parts": pf, "danger": dg}]
	var vis := float(fs.cfg.get("fire_visibility_m", 25.0))
	var near := _nearest_fire(cr, ctx, vis)
	var air: float = ctx.climate.air_c(cr.position) if ctx.climate != null else 15.0
	var body: float = air + fs.warmth_k(cr.position)
	# Fackel heimtragen
	if held_burning:
		var hd := ctx.distance_xz(cr.position, home(ctx))
		var parts := {"glut_tragen": float(c.get("carry_weight", 0.9))}
		out.append({"id": "carry_fire", "goal": "fire", "u": float(parts["glut_tragen"]), "parts": parts, "home_d": hd})
		return out
	# Zusehen (Neugier), solange es neu ist
	var watched := float(cr.tech.get("fire", {}).get("watch_s", 0.0))
	var wmax := float(c.get("watch_max_s", 60.0))
	if watched < wmax:
		var wild := _wild_fire(cr, ctx, vis)
		if not wild.is_empty():
			var pw := {"neugier": float(c.get("watch_weight", 0.45)) * cr.personality.v("neugier") * free * (1.0 - watched / wmax), "weg": -minf(0.2, 0.01 * maxf(0.0, float(wild["d"]) - float(c.get("watch_dist_m", 5.0))))}
			var uw := float(pw["neugier"]) + float(pw["weg"])
			if uw > 0.0:
				out.append({"id": "watch_fire", "goal": "fire", "u": uw, "parts": pw, "fire": wild})
	# einen brennenden Ast aufheben und heimtragen, wenn an der Feuerstelle noch nichts brennt
	if cr.held_object_id == 0 and cr.carried_item_id == 0 and not _fire_at_home(ctx):
		var bb := _burning_branch(cr, ctx, float(c.get("take_search_m", 12.0)))
		if bb != 0:
			var pb := {"glut_holen": float(c.get("take_weight", 0.6)) * free * (0.5 + 0.5 * cr.personality.v("neugier")), "weg": -minf(0.2, 0.01 * ctx.distance_xz(cr.position, (ctx.material_pieces[bb] as MaterialPiece).position))}
			out.append({"id": "take_fire", "goal": "fire", "u": float(pb["glut_holen"]) + float(pb["weg"]), "parts": pb, "fire": {"id": bb, "pos": (ctx.material_pieces[bb] as MaterialPiece).position}, "branch": bb})
	if near.is_empty():
		return out
	var cold := clampf((float(c.get("cold_c", 8.0)) - body) / 10.0, 0.0, 1.0)
	if cold > 0.0 and float(near["d"]) > 1.6:
		var parts2 := {"wärme": float(c.get("warm_weight", 0.8)) * cold, "weg": -minf(0.3, 0.015 * float(near["d"]))}
		out.append({"id": "warm_at_fire", "goal": "fire", "u": float(parts2["wärme"]) + float(parts2["weg"]), "parts": parts2, "fire": near})
	if cr.carried_item_id != 0 and ctx.items.has(cr.carried_item_id):
		var it: FoodItem = ctx.items[cr.carried_item_id]
		if it.cooked < 0.5 and float(near["d"]) <= float(c.get("cook_search_m", 12.0)) and food_u < float(c.get("cook_max_food_u", 0.6)):
			var parts3 := {"garen": float(c.get("cook_weight", 0.5)) * free}
			out.append({"id": "cook", "goal": "fire", "u": float(parts3["garen"]), "parts": parts3, "fire": near})
	var held: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
	if held != null and not FireSystem.fuel(held).is_empty() and float(near["d"]) <= float(c.get("feed_search_m", 6.0)):
		var fuel_kg := 0.0
		for id in fs.burning:
			var mp: MaterialPiece = ctx.material_pieces.get(id, null)
			if mp != null and mp.position.distance_to(near["pos"]) < 0.6:
				fuel_kg += mp.mass_kg
		if fuel_kg < float(c.get("fuel_low_kg", 0.4)):
			var far_home := ctx.distance_xz(near["pos"], home(ctx)) > float(c.get("home_r_m", 6.0))
			if far_home and held.shape == "rod" and held.dims_m.x >= float(c.get("torch_min_len_m", 0.3)) and not ctx.life_trees == null:
				var parts4 := {"glut_holen": float(c.get("take_weight", 0.6)) * free}
				out.append({"id": "take_fire", "goal": "fire", "u": float(parts4["glut_holen"]), "parts": parts4, "fire": near})
			else:
				var parts5 := {"feuer_erhalten": float(c.get("feed_weight", 0.6)) * (1.0 - fuel_kg / float(c.get("fuel_low_kg", 0.4)))}
				out.append({"id": "feed_fire", "goal": "fire", "u": float(parts5["feuer_erhalten"]), "parts": parts5, "fire": near})
	return out


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var c := cfg(ctx)
	match str(o["id"]):
		"flee_fire":
			for p in _refuge(cr, ctx):
				var rf := ctx.executor.request(cr.id, "move_to", 0, p, {"arrive_radius_m": 0.8, "preempt": true})
				if (rf["result"] as ActionResult).ok:
					return {"ok": true, "state": "flieht", "reason": "Flieht vor dem Feuer (%.1f m)" % float(o["danger"]["d"])}
			return {"ok": false, "state": "", "reason": "vor dem Feuer kein Ausweg"}
		"watch_fire":
			var wf: Dictionary = o["fire"]
			var wp: Vector3 = wf["pos"]
			var wd := float(c.get("watch_dist_m", 5.0))
			if float(wf["d"]) > wd + 1.5:
				var dir := Vector2(cr.position.x - wp.x, cr.position.z - wp.z).normalized()
				var rw := ctx.executor.request(cr.id, "move_to", 0, wp + Vector3(dir.x, 0, dir.y) * wd, {"arrive_radius_m": 1.0})
				return {"ok": (rw["result"] as ActionResult).ok, "state": "geht_zum_feuer", "reason": "Neugierig: will das Feuer sehen"}
			cr.heading = atan2(wp.x - cr.position.x, wp.z - cr.position.z)
			var ws := float(c.get("watch_s", 4.0))
			var kn: Dictionary = cr.tech.get("fire", {})
			kn["watch_s"] = float(kn.get("watch_s", 0.0)) + ws
			cr.tech["fire"] = kn
			return BasicBehavior.wait(cr, ctx, ws, "sieht_feuer_zu", "Sieht dem Feuer zu (%.0f m)" % float(wf["d"]))
		"carry_fire":
			var hp := home(ctx)
			if ctx.distance_xz(cr.position, hp) > 0.8:
				var r := ctx.executor.request(cr.id, "move_to", 0, hp, {"arrive_radius_m": 0.5})
				return {"ok": (r["result"] as ActionResult).ok, "state": "trägt_glut", "reason": "Trägt die Fackel zur Feuerstelle (%.0f m)" % ctx.distance_xz(cr.position, hp)}
			var pid := cr.held_object_id
			ToolUseSystem.release_at(ctx, cr, hp, "an der Feuerstelle abgelegt")
			ctx.fire.book["hearths"] = int(ctx.fire.book.get("hearths", 0)) + 1
			ctx.publish({"type": "hearth_made", "actor": cr.id, "target": pid, "position": hp, "consequences": {"piece": pid}, "visibility_m": 8.0})
			return {"ok": true, "state": "feuerstelle", "reason": "Fackel an der Feuerstelle abgelegt"}
		"warm_at_fire":
			var f: Dictionary = o["fire"]
			var p: Vector3 = f["pos"]
			var away := Vector2(cr.position.x - p.x, cr.position.z - p.z)
			if away.length() < 0.01:
				away = Vector2(1, 0)
			var tgt := p + Vector3(away.normalized().x, 0, away.normalized().y) * float(c.get("warm_dist_m", 1.2))
			var r2 := ctx.executor.request(cr.id, "move_to", 0, tgt, {"arrive_radius_m": 0.3})
			return {"ok": (r2["result"] as ActionResult).ok, "state": "wärmt_sich", "reason": "Kalt: setzt sich ans Feuer"}
		"cook":
			var f2: Dictionary = o["fire"]
			var p2: Vector3 = f2["pos"]
			if ctx.distance_xz(cr.position, p2) > 0.9:
				var r3 := ctx.executor.request(cr.id, "move_to", 0, p2, {"arrive_radius_m": 0.7})
				return {"ok": (r3["result"] as ActionResult).ok, "state": "geht_zum_feuer", "reason": "Will die Portion am Feuer garen"}
			var r4 := ctx.executor.request(cr.id, "drop", 0)
			if (r4["result"] as ActionResult).ok and ctx.items.has(int(o.get("item", 0))):
				pass
			return {"ok": (r4["result"] as ActionResult).ok, "state": "gart", "reason": "Legt die Portion ans Feuer zum Garen"}
		"feed_fire":
			var f3: Dictionary = o["fire"]
			if ctx.distance_xz(cr.position, f3["pos"]) > 1.1:
				var r5 := ctx.executor.request(cr.id, "move_to", 0, f3["pos"], {"arrive_radius_m": 0.9})
				return {"ok": (r5["result"] as ActionResult).ok, "state": "geht_zum_feuer", "reason": "Will Brennstoff nachlegen"}
			var r6 := ctx.executor.request(cr.id, "fire", int(f3["id"]), null, {"op": "feed"})
			return {"ok": (r6["result"] as ActionResult).ok, "state": "legt_nach", "reason": "Legt Brennstoff nach"}
		"take_fire":
			var f4: Dictionary = o["fire"]
			if ctx.distance_xz(cr.position, f4["pos"]) > 0.9:
				var r7 := ctx.executor.request(cr.id, "move_to", 0, f4["pos"], {"arrive_radius_m": 0.7})
				return {"ok": (r7["result"] as ActionResult).ok, "state": "geht_zum_feuer", "reason": "Will einen brennenden Ast holen" if o.has("branch") else "Will eine Fackel entzünden"}
			if o.has("branch"):
				var r9 := ctx.executor.request(cr.id, "equip_tool", int(o["branch"]), null, {"torch": true})
				return {"ok": (r9["result"] as ActionResult).ok, "state": "nimmt_glut", "reason": "Hebt einen brennenden Ast am kalten Ende auf" if (r9["result"] as ActionResult).ok else (r9["result"] as ActionResult).message}
			var r8 := ctx.executor.request(cr.id, "fire", int(f4["id"]), null, {"op": "light"})
			return {"ok": (r8["result"] as ActionResult).ok, "state": "entzündet_fackel", "reason": "Entzündet den Stab am Feuer"}
	return {"ok": false, "state": "", "reason": "unbekannt"}
