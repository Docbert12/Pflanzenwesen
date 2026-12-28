class_name FireBehavior
extends RefCounted
## Alpha 1.10 (Roadmap Muss 3, 4, 7): Feuer im Entscheider der Wesen – Optionen, kein zweiter Entscheider.
##   warm_at_fire – kalt (wirksame Temperatur unter cold_c) und ein Feuer in Sicht → sich daneben setzen
##   cook         – trägt eine rohe Portion, ein Feuer in der Nähe → hinlegen zum Garen (danach wie jede Portion aufheben)
##   feed_fire    – ein kleines Feuer in der Nähe und Brennstoff in der Hand → nachlegen
##   take_fire    – ein Feuer fern der Heimat (Lebensbaum) und ein Holzstab in der Hand → Fackel entzünden; mit Fackel heim und
##                  an der Feuerstelle ablegen (Glut tragen, Feuerstelle)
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
	var vis := float(fs.cfg.get("fire_visibility_m", 25.0))
	var near := _nearest_fire(cr, ctx, vis)
	var air: float = ctx.climate.air_c(cr.position) if ctx.climate != null else 15.0
	var body: float = air + fs.warmth_k(cr.position)
	# Fackel heimtragen
	if held_burning:
		# Alpha 1.15: wer gerade den Ofen anzündet (Arbeitskette „verhuetten“), trägt die Fackel dorthin, nicht heim
		var wch: WorkChain = ctx.work.active(cr) if ctx.work != null else null
		if wch != null and wch.goal == "verhuetten":
			return out
		var hd := ctx.distance_xz(cr.position, home(ctx))
		var parts := {"glut_tragen": float(c.get("carry_weight", 0.9))}
		out.append({"id": "carry_fire", "goal": "fire", "u": float(parts["glut_tragen"]), "parts": parts, "home_d": hd})
		return out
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
	if held != null and not FireSystem.fuel(held).is_empty() and not WritingSystem.kept(ctx, cr, held.id) and float(near["d"]) <= float(c.get("feed_search_m", 6.0)):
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
		"carry_fire":
			var hp := home(ctx)
			if ctx.distance_xz(cr.position, hp) > 0.8:
				var r := ctx.executor.request(cr.id, "move_to", 0, hp, {"arrive_radius_m": 0.5})
				return {"ok": (r["result"] as ActionResult).ok, "state": "trägt_glut", "reason": "Trägt die Fackel zur Feuerstelle (%.0f m)" % ctx.distance_xz(cr.position, hp)}
			var pid := cr.held_object_id
			ToolUseSystem.release_at(ctx, cr, hp, "an der Feuerstelle abgelegt")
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
				return {"ok": (r7["result"] as ActionResult).ok, "state": "geht_zum_feuer", "reason": "Will eine Fackel entzünden"}
			var r8 := ctx.executor.request(cr.id, "fire", int(f4["id"]), null, {"op": "light"})
			return {"ok": (r8["result"] as ActionResult).ok, "state": "entzündet_fackel", "reason": "Entzündet den Stab am Feuer"}
	return {"ok": false, "state": "", "reason": "unbekannt"}
