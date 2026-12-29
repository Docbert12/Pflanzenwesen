class_name FireBehavior
extends RefCounted
## Alpha 1.10 (Roadmap Muss 3, 4, 7): Feuer im Entscheider der Wesen – Optionen, kein zweiter Entscheider.
##   warm_at_fire – kalt (wirksame Temperatur unter cold_c) und ein Feuer in Sicht → sich daneben setzen
##   cook         – trägt eine rohe Portion, ein Feuer in der Nähe → hinlegen zum Garen (danach wie jede Portion aufheben)
##   feed_fire    – ein kleines Feuer in der Nähe und Brennstoff in der Hand → nachlegen
##   take_fire    – ein Feuer fern der Heimat (Lebensbaum) und ein Holzstab in der Hand → Fackel entzünden; mit Fackel heim und
##                  an der Feuerstelle ablegen (Glut tragen, Feuerstelle); mit freien Händen einen brennenden Ast aufheben (Plan B21)
##   fetch_fuel   – das Feuer an der Feuerstelle wird klein → bekanntes loses Holz holen (vor allem, wenn es kalt ist)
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
		if d <= r and (best.is_empty() or d < float(best["d"])) and _safe(mp.position, ctx):
			best = {"id": id, "d": d, "pos": mp.position}
	return best


## Kein brennender Bewuchs so nah, dass man dort gleich wieder fliehen müsste.
static func _safe(pos: Vector3, ctx: LifeContext) -> bool:
	var m := float(cfg(ctx).get("flee_m", 2.5)) + 0.5
	for c in ctx.fire.cells:
		if ctx.fire.cell_gap(int(c), pos) < m:
			return false
	return true


# ── Gefahr (Plan B20) ────────────────────────────

## Feuer, das hier gefährlich ist: ein Vegetationsfeuer im Umkreis r oder die Flamme eines Stücks, in der man steht.
## {d: Abstand [m], away: Richtung weg davon, piece: nur ein brennendes Stück}; leer = keine Gefahr.
static func danger(pos: Vector3, ctx: LifeContext, r: float) -> Dictionary:
	var fs: FireSystem = ctx.fire
	if fs == null or (fs.cells.is_empty() and fs.burning.is_empty()):
		return {}
	var best := INF
	var sum := Vector2.ZERO
	if ctx.ecology != null:
		for c in fs.cells:
			var d := fs.cell_gap(int(c), pos)
			if d > r:
				continue
			best = minf(best, d)
			var cp := fs.cell_center(int(c))
			var v := Vector2(pos.x - cp.x, pos.z - cp.z)
			sum += v / maxf(0.25, v.length_squared())
	var only_piece := best == INF
	var fr := float(fs.cfg.get("flame_radius_m", 0.35)) + 0.1
	for id in fs.burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null or mp.carrier_id != 0 or mp.position.distance_to(pos) > fr or not fs.scorches(mp):
			continue
		best = 0.0
		var v2 := Vector2(pos.x - mp.position.x, pos.z - mp.position.z)
		sum += v2 / maxf(0.01, v2.length_squared())
	if best == INF:
		return {}
	return {"d": best, "away": sum.normalized() if sum.length() > 1e-4 else Vector2(1, 0), "piece": only_piece}


## Hantiert das Wesen gerade selbst mit dem brennenden Stück (Ast greifen, nachlegen, Fackel entzünden)? Dann ist dessen Flamme kein Grund zur Flucht.
static func _handling(cr: Creature, ctx: LifeContext) -> bool:
	return str(cr.decision.get("chosen", "")) in ["take_fire", "feed_fire", "cook"] and ctx.now() - float(cr.decision.get("t", -99.0)) < 6.0


## Ist schon jemand unterwegs, Glut zu holen (trägt eine Fackel, oder ist näher an diesem Ast und hat dasselbe vor)?
static func _fetched(cr: Creature, ctx: LifeContext, branch: int) -> bool:
	for id in ctx.fire.burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp != null and mp.carrier_id != 0 and mp.carrier_id != cr.id:
			return true
	var p: Vector3 = (ctx.material_pieces[branch] as MaterialPiece).position
	var d := ctx.distance_xz(cr.position, p)
	for v in cr.visible_creatures:
		var o := ctx.creature(int(v["id"]))
		if o != null and o.alive and str(o.decision.get("chosen", "")) == "take_fire" and ctx.now() - float(o.decision.get("t", -99.0)) < 10.0 and ctx.distance_xz(o.position, p) < d:
			return true
	return false


## Vor den Flammen wird jede laufende Handlung abgebrochen (vom Entscheider gerufen); wer schon flieht, läuft weiter, und wer nur an einem
## brennenden Stück vorbeigeht, auch.
static func alarm(cr: Creature, ctx: LifeContext) -> void:
	var run: GameAction = ctx.executor.running.get(cr.id, null)
	if run == null:
		return
	var dg := danger(cr.position, ctx, float(cfg(ctx).get("flee_m", 2.5)))
	if dg.is_empty() or (bool(dg["piece"]) and (run.type == "move_to" or _handling(cr, ctx))):
		return
	if str(cr.decision.get("chosen", "")) == "flee_fire" and run.type == "move_to" and ctx.now() - float(cr.decision.get("t", 0.0)) < 3.0:
		return
	ctx.executor.cancel(cr.id, "fire_alarm", "Feuer in %.1f m" % float(dg["d"]))


## Wohin? Stellen rundum, die am weitesten von allen Flammen liegen; der Weg dorthin soll nicht durch Flammen führen, ausgebrannter Boden ist
## sicher. Vor einem einzelnen brennenden Stück genügen zwei Meter.
static func _refuge(cr: Creature, ctx: LifeContext, only_piece: bool) -> Array:
	var fs: FireSystem = ctx.fire
	var c := cfg(ctx)
	var fd := 2.0 if only_piece else float(c.get("flee_dist_m", 8.0))
	var hot: Array = []
	for id in fs.burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp != null and mp.carrier_id == 0 and ctx.distance_xz(mp.position, cr.position) < fd + 2.0:
			hot.append(mp.position)
	var out: Array = []
	for k in 16:
		var a := TAU * float(k) / 16.0
		for f in [1.0, 0.6, 0.3]:
			var p := cr.position + Vector3(cos(a), 0, sin(a)) * fd * float(f)
			var col := ctx.nav.world_to_col(p)
			if not ctx.nav.in_bounds(col) or not ctx.nav.is_walkable(col):
				continue
			var free := 6.0
			var through := 0.0
			if not fs.cells.is_empty():
				for cell in fs.cells:
					free = minf(free, fs.cell_gap(int(cell), p))
				if fs.burnt.has(ctx.ecology.cell_of(p)):
					free = maxf(free, minf(4.0, 2.0 * free + 1.0)) if free > 0.0 else free
				var n := maxi(1, int(fd * float(f)))
				for i in range(1, n + 1):
					if fs.cells.has(ctx.ecology.cell_of(cr.position + (p - cr.position) * float(i) / float(n))):
						through += 1.0
			for hp in hot:
				free = minf(free, ctx.distance_xz(hp, p) - 0.4)
			out.append([-(free - 1.5 * through) + 0.02 * fd * float(f) + 0.001 * float(k), p])
	out.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	return out.slice(0, 8).map(func(x): return x[1])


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
	return not _hearth(ctx).is_empty()


## Das Feuer an der Feuerstelle {id, pos} (das nächste an ihrem Platz), leer = dort brennt nichts.
static func _hearth(ctx: LifeContext) -> Dictionary:
	var h := home(ctx)
	var bd := float(cfg(ctx).get("home_r_m", 6.0))
	var best := {}
	for id in ctx.fire.burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null or not mp.is_free():
			continue
		var d := ctx.distance_xz(mp.position, h)
		if d <= bd:
			best = {"id": id, "pos": mp.position}
			bd = d
	return best


## Brennstoff an einem Feuer [kg]: alles Brennbare, das dort lose liegt, auch wenn es noch nicht brennt.
static func _fuel_at(pos: Vector3, ctx: LifeContext) -> float:
	var kg := 0.0
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.position.distance_to(pos) < 0.6 and mp.is_free() and not FireSystem.fuel(mp).is_empty():
			kg += mp.mass_kg
	return kg


## Rohes Holz aus der Natur (Ast, Treibholz), nichts Bearbeitetes.
static func _raw_wood(mp: MaterialPiece) -> bool:
	return mp.material_id == "wood" and mp.lithic.is_empty() and (mp.origin.begins_with("natur:") or mp.origin.begins_with("ast:"))


## Loses rohes Holz, das dieses Wesen kennt (keine Werkstücke, nichts Verbautes, nichts, was schon am Feuer liegt): nächstes zuerst, 0 = keins.
static func _known_wood(cr: Creature, ctx: LifeContext, fire_pos: Vector3, r: float) -> int:
	var best := 0
	var bd := r
	for k in cr.tech.get("objects", {}):
		var mp: MaterialPiece = ctx.material_pieces.get(int(k), null)
		if mp == null or not mp.is_free() or ctx.fire.is_burning(mp.id) or not _raw_wood(mp) or WritingSystem.kept(ctx, cr, mp.id):
			continue
		var d := ctx.distance_xz(cr.position, mp.position)
		if d < bd and mp.position.distance_to(fire_pos) >= 0.6 and ToolUseSystem.check_grasp(ctx, cr, mp.id).ok:
			best = mp.id
			bd = d
	return best


## Brennender Ast am Boden, den man am kalten Ende fassen kann: fern der Feuerstelle, nicht mehr in den Flammen des Bewuchses.
static func _burning_branch(cr: Creature, ctx: LifeContext, r: float) -> int:
	var fs: FireSystem = ctx.fire
	var best := 0
	var bd := r
	for id in fs.burning:
		var mp: MaterialPiece = ctx.material_pieces.get(id, null)
		if mp == null or not mp.is_free() or not ToolUseSystem.is_torch(ctx, mp) or not _safe(mp.position, ctx):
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
	if not dg.is_empty() and not (bool(dg["piece"]) and _handling(cr, ctx)):
		var pf := {"gefahr": float(c.get("flee_weight", 4.0)) * (1.0 - 0.4 * float(dg["d"]) / flee_m)}
		return [{"id": "flee_fire", "goal": "safety", "u": float(pf["gefahr"]), "parts": pf, "danger": dg}]
	var vis := float(fs.cfg.get("fire_visibility_m", 25.0))
	var near := _nearest_fire(cr, ctx, vis)
	var air: float = ctx.climate.air_c(cr.position) if ctx.climate != null else 15.0
	var body: float = air + fs.warmth_k(cr.position)
	# Fackel heimtragen
	if held_burning:
		# Alpha 1.15: wer gerade den Ofen anzündet (Arbeitskette „verhuetten“), trägt die Fackel dorthin, nicht heim
		var wch: WorkChain = ctx.work.active(cr) if ctx.work != null else null
		if wch != null and wch.goal in WorkSystem.FIRE_GOALS:
			return out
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
		if bb != 0 and not _fetched(cr, ctx, bb):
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
	# Feuer an der Feuerstelle erhalten: Holz nachlegen, das man in der Hand hat, oder bekanntes loses Holz holen, wenn es kalt ist oder jemand neugierig ist
	var hearth := _hearth(ctx)
	if not hearth.is_empty():
		hearth["d"] = ctx.distance_xz(cr.position, hearth["pos"])
		var low := float(c.get("fuel_low_kg", 0.4))
		var there := _fuel_at(hearth["pos"], ctx)
		var reach := float(c.get("feed_search_m", 6.0))
		var urge := minf(1.0, 1.5 * (1.0 - there / low))          # unter einem Drittel des Vorrats voll: wer friert, holt erst Holz und setzt sich dann
		if there < low and float(hearth["d"]) <= reach and (held != null and _raw_wood(held) and not WritingSystem.kept(ctx, cr, held.id)):          # Werkzeug, Körbe, Speere und bekannte Aufzeichnungen (1.16) kommen nicht ins Feuer
			var parts5 := {"feuer_erhalten": float(c.get("feed_weight", 0.6)) * urge * maxf(0.5, cold)}
			out.append({"id": "feed_fire", "goal": "fire", "u": float(parts5["feuer_erhalten"]), "parts": parts5, "fire": hearth})
		elif there < low and float(hearth["d"]) <= reach and cr.held_object_id == 0 and cr.carried_item_id == 0:
			var want := maxf(cold, 0.4 * cr.personality.v("neugier"))
			var wd := _known_wood(cr, ctx, hearth["pos"], float(c.get("fuel_search_m", 15.0)))
			if wd != 0:
				var pg := {"brennholz": float(c.get("feed_weight", 0.6)) * urge * free * want, "weg": -minf(0.2, 0.01 * ctx.distance_xz(cr.position, (ctx.material_pieces[wd] as MaterialPiece).position))}
				if float(pg["brennholz"]) + float(pg["weg"]) > 0.0:
					out.append({"id": "fetch_fuel", "goal": "fire", "u": float(pg["brennholz"]) + float(pg["weg"]), "parts": pg, "fire": hearth, "wood": wd})
			elif cold > 0.3:
				ProblemSolver.note_need(cr, "stab", 0.6 * cold, "Brennholz für die Feuerstelle", ctx)
	# eine Fackel am Feuer in der Natur entzünden
	elif held != null and held.shape == "rod" and held.dims_m.x >= float(c.get("torch_min_len_m", 0.3)) and not FireSystem.fuel(held).is_empty() and not WritingSystem.kept(ctx, cr, held.id) and float(near["d"]) <= float(c.get("feed_search_m", 6.0)) and ctx.life_trees != null \
			and ctx.distance_xz(near["pos"], home(ctx)) > float(c.get("home_r_m", 6.0)):
		var parts4 := {"glut_holen": float(c.get("take_weight", 0.6)) * free}
		out.append({"id": "take_fire", "goal": "fire", "u": float(parts4["glut_holen"]), "parts": parts4, "fire": near})
	return out


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var c := cfg(ctx)
	match str(o["id"]):
		"flee_fire":
			for p in _refuge(cr, ctx, bool(o["danger"]["piece"])):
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
				var kw: Dictionary = cr.tech.get("fire", {})
				kw["watch_s"] = float(kw.get("watch_s", 0.0)) + 1.0
				cr.tech["fire"] = kw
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
		"fetch_fuel":
			var wm: MaterialPiece = ctx.material_pieces.get(int(o["wood"]), null)
			if wm == null:
				return {"ok": false, "state": "", "reason": "das Holz ist weg"}
			if ctx.distance_xz(cr.position, wm.position) > 0.9:
				var ra := ctx.executor.request(cr.id, "move_to", 0, wm.position, {"arrive_radius_m": 0.7})
				return {"ok": (ra["result"] as ActionResult).ok, "state": "holt_brennholz", "reason": "Holt Brennholz für die Feuerstelle"}
			var rb := ctx.executor.request(cr.id, "equip_tool", wm.id)
			return {"ok": (rb["result"] as ActionResult).ok, "state": "holt_brennholz", "reason": "Hebt Brennholz auf" if (rb["result"] as ActionResult).ok else (rb["result"] as ActionResult).message}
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
