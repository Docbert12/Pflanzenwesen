class_name AnimalEncounter
extends RefCounted
## Alpha 1.9 (Roadmap Muss 7, Plan T15): Pflanzenwesen und Tiere. Optionen für den DecisionSystem der Wesen – kein
## zweiter Entscheider – und ihre Umsetzung in Handlungen:
##   flee_animal  – Gefahr wahrgenommen (ein Tier, das Wesen jagt, in Gefahrenweite; oder eines, das angegriffen hat) → weglaufen
##   hunt_animal  – hungrig, ein Tier passender Größe in Sicht, etwas Werfbares oder Spitzes in der Hand → nähern, werfen
##                  (Wurf aus 1.8) oder in Reichweite zustoßen (Handlung attack_animal)
##   butcher      – ein Kadaver in Sicht und eine Schneide in der Hand (Funktion „schneiden“ aus der Geometrie) → zerlegen
## Die Optionen gibt es nur, wenn Tiere aktiv sind (Karte „Lichtung“ unverändert). Werte: animals.json → creatures.

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.animals_sys.cfg.get("creatures", {}) if ctx.animals_sys != null else {}


static func active(ctx: LifeContext) -> bool:
	return ctx.animals_sys != null and ctx.animals_sys.enabled


## Schaden an einem Tier durch ein Wesen (Wurf, Stoß): Verteidigung der Stufe dämpft, das Tier merkt sich den Angreifer.
static func hurt(ctx: LifeContext, an: Animal, cr: Creature, dmg: float, how: String) -> float:
	if not an.alive:
		return 0.0
	var d := dmg / maxf(0.5, float(an.stage_def(ctx).get("defense", 5.0)) / 10.0)
	an.health.damage_part(an.plan, "torso", d, "%s von Pflanzenwesen #%d" % [how, cr.id], ctx.now())
	an.refresh_body(ctx)
	# Alpha 1.11: bedrohlicher Kontakt – Gefahr steigt, Vertrauen und gelerntes Folgen sinken (AnimalRelation)
	AnimalRelation.negative(ctx, an, cr.id, "throw" if how == "Wurf" or how == "Pfeil" else "attack")
	an.next_decision_t = ctx.now()
	if an.health.is_dead():
		ctx.animals_sys.on_death(an, "erlegt von Pflanzenwesen #%d (%s)" % [cr.id, how])
		cr.tech["hunt_kills"] = int(cr.tech.get("hunt_kills", 0)) + 1
	return d


## Wesen wurde gebissen: Gefahr merken (Wissen des Wesens, gespeichert in tech).
static func note_attack(ctx: LifeContext, cr: Creature, an: Animal) -> void:
	var th: Dictionary = cr.tech.get("threats", {})
	th[str(an.id)] = {"t": snappedf(ctx.now(), 0.1), "species": an.species_id, "pos": [snappedf(cr.position.x, 0.1), snappedf(cr.position.z, 0.1)]}      # Alpha 1.16: wo – daraus kann eine Warnung werden
	cr.tech["threats"] = th
	cr.next_decision_t = ctx.now()


## Nächste Gefahr für ein Wesen oder {}.
static func threat(cr: Creature, ctx: LifeContext) -> Dictionary:
	if not active(ctx):
		return {}
	var c := cfg(ctx)
	var sys: AnimalSystem = ctx.animals_sys
	var dm := float(c.get("danger_m", 8.0))
	var th: Dictionary = cr.tech.get("threats", {})
	var best := {}
	for aid in sys.nearby_animals(cr.position, float(c.get("sight_m", 14.0))):
		var an: Animal = ctx.animals[aid]
		var d := ctx.distance_xz(cr.position, an.position)
		var hunts: Array = sys.species(an.species_id).get("eats", {}).get("hunts", [])
		var attacked := th.has(str(aid)) and ctx.now() - float(th[str(aid)].get("t", -1e9)) < float(c.get("threat_memory_s", 600.0))
		var why := ""
		if attacked and d <= dm * 1.5:
			why = "%s #%d hat mich angegriffen (%.1f m)" % [str(sys.species(an.species_id).get("name", an.species_id)), aid, d]
		elif "creature" in hunts and d <= dm * (1.0 + 0.5 * cr.personality.v("vorsicht")) and an.mass_kg >= cr.mass_kg * float(c.get("danger_mass_frac", 0.5)):
			why = "Jäger %s #%d in %.1f m" % [str(sys.species(an.species_id).get("name", an.species_id)), aid, d]
		if why != "" and (best.is_empty() or d < float(best["d"])):
			if AnimalBehavior._line_ok(ctx, cr.position, an.position):
				best = {"id": aid, "d": d, "why": why, "pos": an.position}
	return best


static func _held_throwable(cr: Creature, ctx: LifeContext) -> bool:
	if cr.held_object_id == 0:
		return false
	var m := ConstructionSystem.mass_of(ctx, cr.held_object_id)
	return m >= 0.05 and m <= ToolUseSystem.swing_limit_kg(cr, ctx)


static func _held_can(cr: Creature, ctx: LifeContext, function: String) -> bool:
	if cr.held_object_id == 0:
		return false
	for p in ConstructionSystem.parts_of(ctx, cr.held_object_id):
		if LithicForm.can(p, function, ctx):
			return true
	return false


## Erwartete Jagderfolgsrate aus eigener Erfahrung (Laplace) – kein Wissen über das Tier.
static func hunt_rate(cr: Creature) -> float:
	var tries := int(cr.tech.get("hunt_tries", 0))
	var kills := int(cr.tech.get("hunt_kills", 0))
	return (float(kills) + 1.0) / (float(tries) + 3.0)


## Optionen für den DecisionSystem (leer, wenn keine Tiere).
static func options(cr: Creature, ctx: LifeContext, food_u: float, surv: float, hungry: bool) -> Array:
	var out: Array = []
	if not active(ctx):
		return out
	var c := cfg(ctx)
	var sys: AnimalSystem = ctx.animals_sys
	var t := threat(cr, ctx)
	if not t.is_empty():
		var s := clampf(1.0 - float(t["d"]) / (float(c.get("danger_m", 8.0)) * 1.5), 0.1, 1.0)
		var parts := {"gefahr": float(c.get("flee_weight", 3.0)) * s * (0.7 + 0.6 * cr.personality.v("vorsicht"))}
		out.append({"id": "flee_animal", "goal": "safety", "u": float(parts["gefahr"]), "parts": parts, "threat": t})
	# Zerlegen: Kadaver in Sicht und eine Schneide in der Hand
	if _held_can(cr, ctx, "schneiden"):
		var best := 0
		var bd := 1e9
		for cid in sys.carcasses:
			var cc: Carcass = sys.carcasses[cid]
			var d := ctx.distance_xz(cr.position, cc.position)
			if not cc.butchered and d <= float(c.get("sight_m", 14.0)) and cc.remaining_kg() > 0.2 and d < bd:
				best = cid
				bd = d
		if best != 0:
			var parts2 := {"nutzen": float(c.get("butcher_weight", 0.6)) * (0.5 + food_u), "weg": -minf(0.3, 0.015 * bd)}
			out.append({"id": "butcher", "goal": "work", "u": float(parts2["nutzen"]) + float(parts2["weg"]), "parts": parts2, "carcass": best})
	# Jagd: hungrig, Werfbares/Spitzes in der Hand, passendes Tier in Sicht
	if hungry and t.is_empty() and (_held_throwable(cr, ctx) or _held_can(cr, ctx, "stechen")):
		var prey := 0
		var pd := 1e9
		for aid in sys.nearby_animals(cr.position, float(c.get("sight_m", 14.0))):
			var an: Animal = ctx.animals[aid]
			if an.mass_kg > cr.mass_kg * float(c.get("hunt_max_mass_frac", 1.0)):
				continue
			if "creature" in sys.species(an.species_id).get("eats", {}).get("hunts", []):
				continue
			var d := ctx.distance_xz(cr.position, an.position)
			if d < pd and AnimalBehavior._line_ok(ctx, cr.position, an.position):
				prey = aid
				pd = d
		if prey != 0:
			var parts3 := {"bedarf": food_u * float(c.get("hunt_weight", 0.7)) * (0.3 + hunt_rate(cr)), "überleben": surv * 0.5,
				"weg": -minf(0.3, 0.015 * pd)}
			var u3 := 0.0
			for k in parts3:
				u3 += float(parts3[k])
			out.append({"id": "hunt_animal", "goal": "food", "u": u3, "parts": parts3, "prey": prey})
	return out


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var c := cfg(ctx)
	match str(o["id"]):
		"flee_animal":
			var t: Dictionary = o["threat"]
			var p: Vector3 = t["pos"]
			var away := Vector2(cr.position.x - p.x, cr.position.z - p.z)
			if away.length() < 0.01:
				away = Vector2(1, 0)
			# weg vom Tier; ist das Ziel versperrt (Baum, Wasser, Hang, Kartenrand), erst kürzer, dann schräg weg (±35°, ±70°),
			# zuletzt quer (±100°)
			var fd := float(c.get("flee_dist_m", 10.0))
			var last_msg := ""
			for ang in [0.0, 35.0, -35.0, 70.0, -70.0, 100.0, -100.0]:
				for dist_f in [1.0, 0.6, 0.35]:
					var dir: Vector2 = away.normalized().rotated(deg_to_rad(float(ang)))
					var tgt: Vector3 = cr.position + Vector3(dir.x, 0, dir.y) * fd * float(dist_f)
					var r := ctx.executor.request(cr.id, "move_to", 0, tgt, {"arrive_radius_m": 1.0, "preempt": true})
					if (r["result"] as ActionResult).ok:
						return {"ok": true, "state": "flieht", "reason": "Flucht: %s%s" % [str(t["why"]), (" (schräg weg, %+.0f°)" % ang) if ang != 0.0 else ""]}
					last_msg = (r["result"] as ActionResult).message
			return {"ok": false, "state": "", "reason": "Flucht versperrt: %s" % last_msg}
		"butcher":
			var cid := int(o["carcass"])
			var cc: Carcass = ctx.animals_sys.carcasses.get(cid, null)
			if cc == null:
				return {"ok": false, "state": "", "reason": "Kadaver weg"}
			if ctx.distance_xz(cr.position, cc.position) > 1.2:
				var r2 := ctx.executor.request(cr.id, "move_to", 0, cc.position, {"arrive_radius_m": 0.8})
				return {"ok": (r2["result"] as ActionResult).ok, "state": "geht_zum_kadaver", "reason": "Geht zum Kadaver #%d, um ihn zu zerlegen" % cid}
			var r3 := ctx.executor.request(cr.id, "butcher", cid)
			return {"ok": (r3["result"] as ActionResult).ok, "state": "zerlegt", "reason": "Zerlegt Kadaver #%d mit der Schneide" % cid if (r3["result"] as ActionResult).ok else (r3["result"] as ActionResult).message}
		"hunt_animal":
			var an: Animal = ctx.animals.get(int(o["prey"]), null)
			if an == null or not an.alive:
				return {"ok": false, "state": "", "reason": "Beute weg"}
			var d := ctx.distance_xz(cr.position, an.position)
			if d <= float(c.get("melee_m", 1.1)) and _held_can(cr, ctx, "stechen"):
				var r4 := ctx.executor.request(cr.id, "attack_animal", an.id)
				return {"ok": (r4["result"] as ActionResult).ok, "state": "jagt", "reason": "Stößt nach Tier #%d" % an.id}
			if _held_throwable(cr, ctx):
				var rs: Dictionary = ThrowSystem.release_speed(ctx, cr)
				var rng_m := ThrowSystem.max_range(float(rs.get("v", 0.0)), 9.81) * float(c.get("throw_range_frac", 0.6)) if rs.get("ok", false) else 0.0
				if d <= rng_m:
					var r5 := ctx.executor.request(cr.id, "throw", an.id, an.position + Vector3(0, AnimalBody.height_m(an.plan) * 0.7, 0))
					if (r5["result"] as ActionResult).ok:
						cr.tech["hunt_tries"] = int(cr.tech.get("hunt_tries", 0)) + 1
					return {"ok": (r5["result"] as ActionResult).ok, "state": "jagt", "reason": "Wirft nach Tier #%d (%.1f m)" % [an.id, d] if (r5["result"] as ActionResult).ok else (r5["result"] as ActionResult).message}
			var r6 := ctx.executor.request(cr.id, "move_to", 0, an.position, {"arrive_radius_m": 0.9})
			return {"ok": (r6["result"] as ActionResult).ok, "state": "pirscht", "reason": "Nähert sich Tier #%d (%.1f m)" % [an.id, d]}
	return {"ok": false, "state": "", "reason": "unbekannt"}
