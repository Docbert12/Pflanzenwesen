class_name AnimalBehavior
extends RefCounted
## Alpha 1.9 (Plan T9/T10, Prompt 8 §7–8): der eine Entscheider eines Tieres. Kein Sprachmodell, kein globales Wissen:
## nur was das Tier in seiner Sichtweite wahrnimmt und was es sich gemerkt hat (Futterplätze, Gefahr durch Individuen).
## Reihenfolge: Flucht > Fressen (Weiden, Nahrungsquellen, Aas) > Jagen (Fleisch-/Allesfresser) > Paarung > Ruhen/Umherziehen.
## Ausführung nur über den gemeinsamen ActionExecutor (move_to, graze, feed, bite, wait). Der Grund steht in behavior_reason.

static func tick(a: Animal, ctx: LifeContext, sys: AnimalSystem) -> void:
	var b := sys.bcfg()
	var now := ctx.now()
	if now >= a.next_perception_t:
		_perceive(a, ctx, sys, b)
		a.next_perception_t = now + float(b.get("perception_s", 1.0))
	if now < a.next_decision_t:
		return
	a.next_decision_t = now + float(b.get("decision_s", 1.5))
	a.stats["decisions"] = int(a.stats.get("decisions", 0)) + 1
	_decide(a, ctx, sys, b)


# ── Wahrnehmung ──────────────────────────────────

static func _perceive(a: Animal, ctx: LifeContext, sys: AnimalSystem, b: Dictionary) -> void:
	var sight := float(sys.species(a.species_id).get("sight_m", b.get("sight_m", 14.0)))
	a.visible = []
	var dt_p := float(b.get("perception_s", 1.0))
	for cid in ctx.nearby_creatures(a.position, sight):
		var cr: Creature = ctx.creatures[cid]
		if cr.alive and _line_ok(ctx, a.position, cr.position):
			var dc := ctx.distance_xz(a.position, cr.position)
			a.visible.append({"id": cid, "kind": "creature", "d": dc, "mass": cr.mass_kg})
			AnimalRelation.habituate(ctx, a, cid, dc, dt_p)      # Alpha 1.11: Gewöhnung an friedliche Nähe
	for oid in sys.nearby_animals(a.position, sight):
		if oid == a.id:
			continue
		var o: Animal = ctx.animals[oid]
		if o.alive and _line_ok(ctx, a.position, o.position):
			a.visible.append({"id": oid, "kind": "animal", "species": o.species_id, "diet": str(sys.species(o.species_id).get("diet", "")),
				"d": ctx.distance_xz(a.position, o.position), "mass": o.mass_kg})
	# Gefahr vergessen (Halbwertszeit), Speicher begrenzt
	var decay := float(b.get("threat_decay_s", 600.0))
	for k in a.known.keys():
		var e: Dictionary = a.known[k]
		e["threat"] = float(e.get("threat", 0.0)) * pow(0.5, float(b.get("perception_s", 1.0)) / decay)
		# Alpha 1.11: Vertrautheit, Vertrauen und Folgen vergehen langsam; der Eintrag bleibt, solange etwas davon da ist
		if AnimalRelation.decay(ctx, e, dt_p):
			a.known.erase(k)


## Sichtlinie: ein einfacher Strahl über die Bodenhöhe (wie Wahrnehmung der Wesen, ohne Durch-Wände-Sehen).
static func _line_ok(ctx: LifeContext, p0: Vector3, p1: Vector3) -> bool:
	if ctx.nav == null:
		return true
	var d := Vector2(p1.x - p0.x, p1.z - p0.z)
	var L := d.length()
	if L < 1.0:
		return true
	var steps := int(L / 1.0)
	var eye := maxf(p0.y, p1.y) + 0.8
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var q := Vector3(p0.x + d.x * t, 0.0, p0.z + d.y * t)
		if ctx.nav.ground_y(ctx.nav.world_to_col(q)) > eye:
			return false
	return true


# ── Entscheidung ─────────────────────────────────

static func _decide(a: Animal, ctx: LifeContext, sys: AnimalSystem, b: Dictionary) -> void:
	var sp := sys.species(a.species_id)
	var eats: Dictionary = sp.get("eats", {})
	var running: GameAction = ctx.executor.running.get(a.id, null)
	# 1) Flucht
	var threat := _threat(a, ctx, sys, b, sp)
	if not threat.is_empty():
		var away := Vector2(a.position.x - float(threat["x"]), a.position.z - float(threat["z"]))
		if away.length() < 0.01:
			away = Vector2(cos(a.heading), sin(a.heading))
		var tgt := _flee_target(a, ctx, b, away.normalized())
		a.goal = {"type": "flee", "id": int(threat["id"]), "fast": true, "since": ctx.now()}
		a.behavior_state = "Flucht"
		a.behavior_reason = str(threat["why"])
		if tgt == Vector3.INF:
			a.behavior_reason += "; kein Ausweg"
		elif running == null or running.type != "move_to" or a.goal.get("issued_t", -99.0) < ctx.now() - 2.0:
			_move(a, ctx, tgt, true)
			a.goal["issued_t"] = ctx.now()
		return
	if a.goal.get("type", "") == "flee":
		a.goal = {}
	# Alpha 1.11: einem Wesen folgen (Signal „folgen“, nur gelernt und zahm); Last und Geschirr kommen mit
	if a.goal.get("type", "") == "follow":
		if _follow_step(a, ctx, sys, running):
			return
		a.goal = {}
	# laufende Fress- oder Bisshandlung nicht unterbrechen
	if running != null and running.type in ["graze", "feed", "bite"]:
		return
	var hunger := a.metabolism.hunger()
	# 2) Jagd fortsetzen
	if a.goal.get("type", "") == "hunt":
		if _hunt_step(a, ctx, sys, b):
			return
		a.goal = {}
	# 3) Fressen
	if hunger >= float(b.get("hunger_eat", 0.35)):
		if _eat_step(a, ctx, sys, b, eats, running):
			return
		if bool(eats.get("meat", false)) and hunger >= float(b.get("hunger_hunt", 0.45)) and _start_hunt(a, ctx, sys, b, eats):
			return
		if _leave_step(a, ctx, sys, hunger, running):
			return
	# 4) Paarung
	if sys.can_mate(a) and _mate_step(a, ctx, sys, b, running):
		return
	# 5) Ruhen oder Umherziehen im Revier
	if running != null:
		return
	if a.rng.randf() < 0.5:
		a.goal = {"type": "rest"}
		a.behavior_state = "Ruhen"
		a.behavior_reason = "satt genug (Hunger %.0f %%), keine Gefahr" % (hunger * 100.0)
		ctx.executor.request(a.id, "wait", 0, null, {"duration_s": float(b.get("rest_s", 20.0)) * (0.5 + a.rng.randf())})
	else:
		var r := float(b.get("wander_m", 10.0))
		var tgt := a.position + Vector3(a.rng.randf_range(-r, r), 0, a.rng.randf_range(-r, r))
		var terr := float(b.get("territory_m", 30.0))
		if ctx.distance_xz(tgt, a.home) > terr:
			tgt = a.home + (tgt - a.home).normalized() * terr * 0.7
		a.goal = {"type": "wander"}
		a.behavior_state = "Umherziehen"
		a.behavior_reason = "im Revier (Mitte %.0f m entfernt)" % ctx.distance_xz(a.position, a.home)
		_move(a, ctx, tgt, false)


## Wohin fliehen? Weg von der Gefahr, sonst schräg daran vorbei: die erste begehbare Stelle, zu der es nicht gerade erst keinen Weg fand
## (vorher lief ein Tier am Ufer viermal je Sekunde gegen dieselbe Stelle im Wasser an und blieb stehen). Vector3.INF = kein Ausweg.
static func _flee_target(a: Animal, ctx: LifeContext, b: Dictionary, away: Vector2) -> Vector3:
	var r := float(b.get("wander_m", 10.0))
	for f in [1.0, 0.6, 0.35]:
		for ang in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
			var d := away.rotated(ang) * r * float(f)
			var p := a.position + Vector3(d.x, 0, d.y)
			var c := ctx.nav.world_to_col(p)
			if ctx.nav.in_bounds(c) and ctx.nav.is_walkable(c) and not no_way_to(a, p, ctx, b):
				return p
	return Vector3.INF


## Nächste Gefahr: Jäger, die diese Art jagen, in Fluchtweite; Wesen sehr nah (je nach Mut); wer angegriffen hat.
static func _threat(a: Animal, ctx: LifeContext, sys: AnimalSystem, b: Dictionary, sp: Dictionary) -> Dictionary:
	# Alpha 1.10 (Plan B20): vor einem Vegetationsfeuer flieht jedes Tier
	if ctx.fire != null and not ctx.fire.cells.is_empty():
		var dg := FireBehavior.danger(a.position, ctx, float(b.get("flee_fire_m", 6.0)))
		if not dg.is_empty():
			return {"id": 0, "x": a.position.x - (dg["away"] as Vector2).x, "z": a.position.z - (dg["away"] as Vector2).y, "why": "Feuer in %.1f m" % float(dg["d"])}
	var best := {}
	var best_d := 1e9
	var my_diet := str(sp.get("diet", ""))
	for v in a.visible:
		var d := float(v["d"])
		var why := ""
		if v["kind"] == "animal":
			var osp := sys.species(str(v["species"]))
			var hunts: Array = osp.get("eats", {}).get("hunts", [])
			if my_diet in hunts and float(v["mass"]) >= a.mass_kg / maxf(0.1, float(osp.get("eats", {}).get("hunt_max_mass_frac", 1.0))) * 0.5 \
					and d <= float(b.get("flee_m", 8.0)) * (1.2 - 0.4 * a.boldness):
				why = "Jäger %s (#%d) in %.1f m" % [str(osp.get("name", v["species"])), int(v["id"]), d]
		else:
			var thr := float(a.known.get(int(v["id"]), {}).get("threat", 0.0))
			# Alpha 1.11: Vertrauen verkürzt den Fluchtabstand vor genau diesem Wesen (zahm: kaum Flucht, solange es nicht angreift)
			var ff := AnimalRelation.flee_factor(ctx, a, int(v["id"]))
			if not bool(sp.get("eats", {}).get("hunts", []).has("creature")) and (d <= float(b.get("flee_creature_m", 4.0)) * (1.3 - 0.6 * a.boldness) * ff or (thr > 0.3 and d <= float(b.get("flee_m", 8.0)))):
				why = "Pflanzenwesen #%d in %.1f m%s" % [int(v["id"]), d, (" (hat angegriffen)" if thr > 0.3 else "")]
		if why != "" and d < best_d:
			var p = ctx.position_of(int(v["id"]))
			if p != null:
				best = {"id": int(v["id"]), "x": p.x, "z": p.z, "why": why}
				best_d = d
	return best


## Alpha 1.11: Folgen – das Tier hält Abstand keep_m zum Wesen; endet nach signal_s ohne neues Signal, wenn das Wesen
## zu weit weg ist (lose_m) oder das Tier nicht (mehr) folgt. Hunger geht vor (dann frisst es zuerst).
static func _follow_step(a: Animal, ctx: LifeContext, sys: AnimalSystem, running: GameAction) -> bool:
	var fc: Dictionary = AnimalRelation.cfg(ctx).get("follow", {})
	var lid := int(a.goal.get("id", 0))
	var cr: Creature = ctx.creatures.get(lid, null)
	if cr == null or not cr.alive or not AnimalRelation.follows(ctx, a, lid):
		return false
	if ctx.now() - float(a.goal.get("since", 0.0)) > float(fc.get("signal_s", 30.0)):
		return false
	var d := ctx.distance_xz(a.position, cr.position)
	if d > float(fc.get("lose_m", 25.0)):
		return false
	if a.metabolism.hunger() >= float(sys.bcfg().get("hunger_critical", 0.8)):
		return false
	a.behavior_state = "Folgt"
	a.behavior_reason = "folgt Pflanzenwesen #%d (%.1f m; %s)" % [lid, d, AnimalRelation.describe(ctx, a, lid)]
	if d > float(fc.get("keep_m", 2.0)):
		if running == null or running.type != "move_to" or float(a.goal.get("issued_t", -99.0)) < ctx.now() - 1.5:
			var save_goal := a.goal.duplicate()
			_move(a, ctx, cr.position, d > 6.0, float(fc.get("keep_m", 2.0)) * 0.8)
			a.goal = save_goal
			a.goal["issued_t"] = ctx.now()
	elif running != null and running.type == "move_to":
		ctx.executor.cancel(a.id, "arrived", "angekommen beim Wesen")
	return true


static func _move(a: Animal, ctx: LifeContext, tgt: Vector3, fast: bool, arrive: float = 0.3) -> Dictionary:
	var col := ctx.nav.world_to_col(tgt)
	if not ctx.nav.in_bounds(col):
		tgt = Vector3(clampf(tgt.x, 0.5, ctx.nav.w * ctx.terrain.cell_size() - 0.5), tgt.y, clampf(tgt.z, 0.5, ctx.nav.d * ctx.terrain.cell_size() - 0.5))
	a.goal["fast"] = fast
	return ctx.executor.request(a.id, "move_to", 0, tgt, {"arrive_radius_m": arrive, "preempt": true})


# ── Stellen ohne Weg (Alpha 1.9) ─────────────────

const NO_WAY_CODES := ["unreachable", "search_limit", "path_blocked", "target_not_reached", "out_of_world"]


## Zu dieser Stelle gab es keinen Weg: für no_way_s Sekunden nicht mehr versuchen (auch nichts im Umkreis no_way_radius_m).
static func note_no_way(a: Animal, pos: Vector3, ctx: LifeContext, sys: AnimalSystem) -> void:
	var b := sys.bcfg()
	var now := ctx.now()
	var near := float(b.get("no_way_radius_m", 2.0)) * 0.5
	for i in range(a.no_way.size() - 1, -1, -1):
		var e: Array = a.no_way[i]
		if float(e[2]) <= now or Vector2(float(e[0]) - pos.x, float(e[1]) - pos.z).length() < near:
			a.no_way.remove_at(i)
	a.no_way.append([snappedf(pos.x, 0.01), snappedf(pos.z, 0.01), snappedf(now + float(b.get("no_way_s", 150.0)), 0.01)])
	while a.no_way.size() > int(b.get("no_way_max", 16)):
		a.no_way.pop_front()
	# ein gemerkter Futterplatz, zu dem kein Weg mehr führt, ist keiner mehr
	for i in range(a.food_places.size() - 1, -1, -1):
		var p: Array = a.food_places[i]["pos"]
		if Vector2(float(p[0]) - pos.x, float(p[2]) - pos.z).length() < near:
			a.food_places.remove_at(i)


static func no_way_to(a: Animal, pos: Vector3, ctx: LifeContext, b: Dictionary) -> bool:
	if a.no_way.is_empty():
		return false
	var now := ctx.now()
	var r := float(b.get("no_way_radius_m", 2.0))
	for e in a.no_way:
		if now < float(e[2]) and Vector2(float(e[0]) - pos.x, float(e[1]) - pos.z).length_squared() <= r * r:
			return true
	return false


# ── Fressen ──────────────────────────────────────

static func _eat_step(a: Animal, ctx: LifeContext, sys: AnimalSystem, b: Dictionary, eats: Dictionary, running: GameAction) -> bool:
	var reach := 1.0
	# a) Aas oder Kadaver der eigenen Beute
	if bool(eats.get("carrion", false)):
		var cbest := 0
		var cd := 1e9
		for cid in sys.carcasses:
			var c: Carcass = sys.carcasses[cid]
			var d := ctx.distance_xz(a.position, c.position)
			if d <= float(b.get("sight_m", 14.0)) and sys.edible_kg(c) > 0.01 and d < cd and (d <= reach or not no_way_to(a, c.position, ctx, b)):
				cbest = cid
				cd = d
		if cbest != 0:
			return _approach_and(a, ctx, sys, b, cbest, (sys.carcasses[cbest] as Carcass).position, cd, "feed", "Aas/Kadaver #%d (%.1f kg essbar)" % [cbest, sys.edible_kg(sys.carcasses[cbest])])
	# b) Nahrungsquellen der Art (Früchte, Knollen, Körner, Pilze)
	var foods: Array = eats.get("foods", [])
	if not foods.is_empty():
		var fbest := 0
		var fd := 1e9
		for fid in ctx.foods:
			var f: FoodSource = ctx.foods[fid]
			if not f.food_id in foods or f.available_kg() < 0.01:
				continue
			var d := ctx.distance_xz(a.position, f.position)
			if d <= float(b.get("sight_m", 14.0)) and d < fd and (d <= reach or not no_way_to(a, f.position, ctx, b)):
				fbest = fid
				fd = d
		if fbest != 0:
			return _approach_and(a, ctx, sys, b, fbest, (ctx.foods[fbest] as FoodSource).position, fd, "feed", "Nahrung %s (#%d)" % [(ctx.foods[fbest] as FoodSource).food_id, fbest])
	# Plan T31: sehr hungrig – nicht mehr von Pflanze zu Pflanze laufen, sondern fressen, was da liegt
	if a.metabolism.hunger() >= float(b.get("hunger_litter_first", 0.75)) and _litter_step(a, ctx, sys, b, running):
		return true
	# c) Blätter abweiden (Formen der Art)
	var forms: Array = eats.get("graze_forms", [])
	if not forms.is_empty() and ctx.ecology != null and ctx.ecology.enabled():
		var pbest := 0
		var pd := 1e9
		for pid in ctx.ecology.plants_near(a.position, float(b.get("sight_m", 14.0))):
			var pl: Plant = ctx.ecology.plants[pid]
			if not str(ctx.ecology.species(pl.species).get("form", "")) in forms or pl.leaf < 0.01:
				continue
			var d := ctx.distance_xz(a.position, pl.position)
			if d < pd and (d <= reach or not no_way_to(a, pl.position, ctx, b)):
				pbest = pid
				pd = d
		if pbest != 0:
			var pl2: Plant = ctx.ecology.plants[pbest]
			return _approach_and(a, ctx, sys, b, pbest, pl2.position, pd, "graze", "Blätter von %s (%.0f g)" % [pl2.species, pl2.leaf * 1000.0])
	# Plan T34: Wer schon Schaden nimmt und nichts Grünes sieht, zieht fort, statt alte Futterplätze abzulaufen und dort zu verhungern
	if a.health.starvation >= float(sys.mig().get("leave_starvation", 0.05)) and _leave_step(a, ctx, sys, a.metabolism.hunger(), running):
		return true
	# c2) Plan T31: nichts Grünes in Sicht – dürres Gras und Laub
	if _litter_step(a, ctx, sys, b, running):
		return true
	# d) Erinnerter Futterplatz
	if not a.food_places.is_empty():
		var fp: Dictionary = a.food_places[a.food_places.size() - 1]
		var p: Array = fp["pos"]
		var pos := Vector3(float(p[0]), float(p[1]), float(p[2]))
		if ctx.distance_xz(a.position, pos) > 2.0:
			a.goal = {"type": "search", "pos": p}
			a.behavior_state = "Futter suchen"
			a.behavior_reason = "hungrig (%.0f %%), erinnerter Futterplatz in %.0f m" % [a.metabolism.hunger() * 100.0, ctx.distance_xz(a.position, pos)]
			_move(a, ctx, pos, false, 1.0)
			return true
		a.food_places.pop_back()
	return false


## Plan T31: dürres Gras und Laub (Streu) fressen, wo das Tier steht, sonst eine Bodenzelle weiter.
static func _litter_step(a: Animal, ctx: LifeContext, sys: AnimalSystem, b: Dictionary, running: GameAction) -> bool:
	if a.metabolism.hunger() < float(b.get("hunger_litter", 0.5)) or not sys.eats_litter(a.species_id) or ctx.ecology == null or not ctx.ecology.enabled():
		return false
	var lm := float(b.get("litter_min_kg_m2", 0.05))
	if ctx.ecology.litter_free(ctx.ecology.cell_of(a.position), lm) > 0.02:
		a.goal = {"type": "graze", "id": 0}
		a.target_id = 0
		a.behavior_state = "Weiden"
		a.behavior_reason = "hungrig (%.0f %%): dürres Gras und Laub" % (a.metabolism.hunger() * 100.0)
		return (ctx.executor.request(a.id, "graze", 0, null, {"litter": true, "preempt": true})["result"] as ActionResult).ok
	var g: float = ctx.ecology.grid_m
	for o in [Vector2(g, 0), Vector2(-g, 0), Vector2(0, g), Vector2(0, -g)]:
		var lp := a.position + Vector3(o.x, 0, o.y)
		var lc := ctx.nav.world_to_col(lp)
		if ctx.nav.in_bounds(lc) and ctx.nav.is_walkable(lc) and ctx.ecology.litter_free(ctx.ecology.cell_of(lp), lm) > 0.02 and not no_way_to(a, lp, ctx, b):
			a.goal = {"type": "approach_graze", "id": 0}
			a.behavior_state = "Annäherung"
			a.behavior_reason = "hungrig (%.0f %%): sucht dürres Futter" % (a.metabolism.hunger() * 100.0)
			if running == null or running.type != "move_to":
				_move(a, ctx, lp, false, 0.6)
			return true
	# Alpha 1.11 (Plan T34): ringsum ist alles abgefressen – die nächste Stelle in Sichtweite, an der sich das Fressen lohnt; das Revier wandert mit
	if running != null and running.type == "move_to" and a.goal.get("type", "") == "approach_graze":
		return true          # schon unterwegs
	var best := Vector3.INF
	var bd := float(b.get("sight_m", 14.0))
	var n := int(bd / g)
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var d := Vector2(dx, dz).length() * g
			if d >= bd or d <= g:
				continue
			var q := a.position + Vector3(float(dx) * g, 0, float(dz) * g)
			var qc := ctx.nav.world_to_col(q)
			if ctx.nav.in_bounds(qc) and ctx.nav.is_walkable(qc) and ctx.ecology.litter_free(ctx.ecology.cell_of(q), lm) > float(b.get("litter_walk_kg", 0.1)) and not no_way_to(a, q, ctx, b):
				bd = d
				best = q
	if best == Vector3.INF:
		return false
	a.goal = {"type": "approach_graze", "id": 0}
	a.behavior_state = "Annäherung"
	a.behavior_reason = "hungrig (%.0f %%): ringsum abgefressen, zieht %.0f m weiter" % [a.metabolism.hunger() * 100.0, bd]
	a.home = a.home.lerp(best, 0.5)
	_move(a, ctx, best, false, 0.6)
	return true


## Plan T32: sehr hungrig und nichts zu fressen in Sicht – über den Kartenrand fortziehen, wo die Landschaft weitergeht.
static func _leave_step(a: Animal, ctx: LifeContext, sys: AnimalSystem, hunger: float, running: GameAction) -> bool:
	var mc := sys.mig()
	if not bool(mc.get("enabled", false)) or hunger < float(mc.get("leave_hunger", 0.9)) or not sys.may_leave(a):
		return false
	var edge := sys.nearest_edge(a.position, float(mc.get("leave_max_m", 160.0)))
	if edge == Vector3.INF or no_way_to(a, edge, ctx, sys.bcfg()):
		return false
	a.behavior_state = "Fortziehen"
	a.behavior_reason = "hungrig (%.0f %%), nichts zu fressen in Sicht: zieht über den Kartenrand fort" % (hunger * 100.0)
	if ctx.distance_xz(a.position, edge) <= 1.2:
		sys.leave(a, "Hunger")
		return true
	if a.goal.get("type", "") != "leave" or running == null or running.type != "move_to":
		a.goal = {"type": "leave", "pos": [snappedf(edge.x, 0.01), snappedf(edge.y, 0.01), snappedf(edge.z, 0.01)]}
		_move(a, ctx, edge, false, 0.8)
	return true


## Hingehen; in Reichweite die Fresshandlung starten.
static func _approach_and(a: Animal, ctx: LifeContext, sys: AnimalSystem, b: Dictionary, tid: int, pos: Vector3, d: float, act: String, why: String) -> bool:
	a.target_id = tid
	if d <= 1.0:
		a.goal = {"type": act, "id": tid}
		a.behavior_state = "Weiden" if act == "graze" else "Fressen"
		a.behavior_reason = "hungrig (%.0f %%): %s" % [a.metabolism.hunger() * 100.0, why]
		var r: Dictionary
		if act == "graze":
			r = ctx.executor.request(a.id, "graze", 0, null, {"plant": tid, "preempt": true})
		else:
			r = ctx.executor.request(a.id, "feed", tid, null, {"preempt": true})
		if (r["result"] as ActionResult).ok:
			_remember_place(a, pos, act, sys)
			return true
		a.behavior_reason += " – abgewiesen: %s" % (r["result"] as ActionResult).message
		return false
	a.goal = {"type": "approach_" + act, "id": tid}
	a.behavior_state = "Annäherung"
	a.behavior_reason = "hungrig (%.0f %%): %s in %.1f m" % [a.metabolism.hunger() * 100.0, why, d]
	var running: GameAction = ctx.executor.running.get(a.id, null)
	if running == null or running.type != "move_to" or (running.target_pos as Vector3).distance_to(pos) > 0.5:
		_move(a, ctx, pos, false, 0.8)
	return true


static func _remember_place(a: Animal, pos: Vector3, kind: String, sys: AnimalSystem) -> void:
	for i in range(a.food_places.size() - 1, -1, -1):
		var p: Array = a.food_places[i]["pos"]
		if Vector2(float(p[0]) - pos.x, float(p[2]) - pos.z).length() < 3.0:
			a.food_places.remove_at(i)
	a.food_places.append({"pos": [snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01)], "kind": kind})
	while a.food_places.size() > int(sys.bcfg().get("memory_places", 8)):
		a.food_places.pop_front()


# ── Jagd (Plan T10) ──────────────────────────────

static func _start_hunt(a: Animal, ctx: LifeContext, sys: AnimalSystem, b: Dictionary, eats: Dictionary) -> bool:
	var hunts: Array = eats.get("hunts", [])
	var maxm := a.mass_kg * float(eats.get("hunt_max_mass_frac", 0.6))
	var best := 0
	var bd := 1e9
	var best_animal := false
	for v in a.visible:
		var ok := false
		var is_animal := str(v["kind"]) == "animal"
		if v["kind"] == "animal":
			ok = str(v.get("diet", "")) in hunts and str(v.get("species", "")) != a.species_id
		else:
			ok = "creature" in hunts and not avoids_creatures(a, ctx)
		if not ok or float(v["mass"]) > maxm:
			continue
		var prey_pos = ctx.position_of(int(v["id"]))
		if prey_pos == null or no_way_to(a, prey_pos, ctx, b):
			continue
		# Plan T21: Tiere (Fleisch) vor Pflanzenwesen, darunter die nächste Beute
		if (is_animal and not best_animal) or (is_animal == best_animal and float(v["d"]) < bd):
			best = int(v["id"])
			bd = float(v["d"])
			best_animal = is_animal
	if best == 0:
		return false
	a.goal = {"type": "hunt", "id": best, "since": ctx.now(), "fast": true}
	a.chase_since_t = ctx.now()
	a.target_id = best
	return _hunt_step(a, ctx, sys, b)


## Plan T21: Der Jäger hat in ein Pflanzenwesen gebissen – Pflanzengewebe, kein Fleisch. Nach taste_bites Bissen meidet er
## Wesen als Beute für taste_memory_days Spieltage (eigene Erfahrung dieses Tiers, im Spielstand).
static func taste_creature(a: Animal, ctx: LifeContext, sys: AnimalSystem) -> void:
	var b := sys.bcfg()
	a.taste["bites"] = float(a.taste.get("bites", 0.0)) + 1.0
	if float(a.taste["bites"]) >= float(b.get("taste_bites", 2)):
		a.taste["until_t"] = ctx.now() + float(b.get("taste_memory_days", 8.0)) * float(ctx.c("day_night").get("day_length_s", 600.0))
		a.taste["bites"] = 0.0
		ctx.log_event("animal_taste", [a.id], {"species": a.species_id, "until_t": snappedf(float(a.taste["until_t"]), 0.1)})


static func avoids_creatures(a: Animal, ctx: LifeContext) -> bool:
	return ctx.now() < float(a.taste.get("until_t", -1.0))


static func _hunt_step(a: Animal, ctx: LifeContext, sys: AnimalSystem, b: Dictionary) -> bool:
	var tid := int(a.goal.get("id", 0))
	var prey: Actor = ctx.actor(tid)
	if prey == null or not prey.alive:
		a.behavior_reason = "Beute #%d nicht mehr da" % tid
		return false
	if prey is Creature and avoids_creatures(a, ctx):
		a.behavior_reason = "lässt von Pflanzenwesen #%d ab: kein Fleisch" % tid
		return false
	var d := ctx.distance_xz(a.position, prey.position)
	var seen := false
	for v in a.visible:
		if int(v["id"]) == tid:
			seen = true
	if not seen and d > 2.0:
		a.behavior_reason = "Beute #%d aus den Augen verloren" % tid
		return false
	if ctx.now() - a.chase_since_t > float(b.get("chase_max_s", 25.0)):
		a.behavior_reason = "Verfolgung abgebrochen (länger als %.0f s)" % float(b.get("chase_max_s", 25.0))
		a.repro["ready_t"] = float(a.repro.get("ready_t", 0.0))
		return false
	a.behavior_state = "Jagd"
	a.behavior_reason = "hungrig (%.0f %%): Beute #%d in %.1f m" % [a.metabolism.hunger() * 100.0, tid, d]
	if d <= float(b.get("attack_range_m", 1.0)):
		ctx.executor.request(a.id, "bite", tid, null, {"preempt": true})
	else:
		_move(a, ctx, prey.position, true, 0.6)
	return true


# ── Paarung ─────────────────────────────────────

static func _mate_step(a: Animal, ctx: LifeContext, sys: AnimalSystem, b: Dictionary, running: GameAction) -> bool:
	var want := "m" if a.sex == "f" else "f"
	var best: Animal = null
	var bd := 1e9
	for v in a.visible:
		if v["kind"] != "animal" or str(v["species"]) != a.species_id:
			continue
		var o: Animal = ctx.animals.get(int(v["id"]), null)
		if o != null and o.sex == want and sys.can_mate(o) and float(v["d"]) < bd and (float(v["d"]) <= 1.2 or not no_way_to(a, o.position, ctx, b)):
			best = o
			bd = float(v["d"])
	if best == null:
		return false
	if bd <= 1.2:
		var r := sys.mate(a if a.sex == "f" else best, best if a.sex == "f" else a)
		a.behavior_state = "Paarung"
		a.behavior_reason = str(r["message"])
		return true
	a.goal = {"type": "mate", "id": best.id}
	a.behavior_state = "Partner suchen"
	a.behavior_reason = "bereit zur Paarung, Partner #%d in %.1f m" % [best.id, bd]
	if running == null or running.type != "move_to":
		_move(a, ctx, best.position, false, 1.0)
	return true
