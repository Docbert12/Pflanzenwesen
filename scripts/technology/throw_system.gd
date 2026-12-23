class_name ThrowSystem
extends RefCounted
## Alpha 1.8 (Roadmap Muss 4): Werfen von Stein, Stock und Speer – Flugbahn und Wucht aus der vorhandenen Physik.
## Abwurf: derselbe Schwung wie beim Schlagen (ToolUseSystem.swing): Arm mit ω_max um die Schulter, Energie begrenzt
##   durch die Körperarbeit. Abwurfgeschwindigkeit v = √(2 · E ÷ Masse) des geworfenen Gegenstands (Schwerpunkt).
## Zielen: der flachere der beiden Abwurfwinkel, der das Ziel trifft (Wurfparabel ohne Luftwiderstand; ist das Ziel
##   außer Reichweite, wird mit 45° geworfen). Streuung: Winkel- und Richtungsfehler aus der Übung des Wesens.
## Flug: Wurfparabel in Schritten; trifft sie vorher Gelände (Voxel) oder ein Ziel (Wesen oder Gegenstand in
##   hit_radius_m), endet sie dort. Wucht beim Aufprall = ½ m v² (Energie bleibt bis auf den Höhenunterschied erhalten).
## Ein Speer (Verbund mit einem Kopf, dessen Spitze stechen kann) überträgt einen größeren Anteil der Wucht als
## Schaden (spear_factor); ein Stein trifft stumpf. Werte: technology.json → throw.

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.tc("throw")


## Abwurfgeschwindigkeit [m/s] des gehaltenen Gegenstands.
static func release_speed(ctx: LifeContext, cr: Creature) -> Dictionary:
	var top := cr.held_object_id
	if top == 0:
		return {"ok": false, "message": "nichts in der Hand"}
	var sw := ToolUseSystem.swing(ctx, cr, top)
	if not sw["ok"]:
		return {"ok": false, "message": str(sw["message"])}
	var m := ConstructionSystem.mass_of(ctx, top)
	var e := float(sw["energy_j"]) * float(cfg(ctx).get("throw_efficiency", 0.8))
	var v := sqrt(2.0 * e / maxf(1e-6, m))
	return {"ok": true, "v": minf(v, float(cfg(ctx).get("max_speed_m_s", 25.0))), "mass_kg": m, "energy_j": e}


## Flacher Abwurfwinkel [rad] für Ziel in horizontaler Entfernung x und Höhe y bei v (auch abwärts, negativ);
## NAN = außer Reichweite.
static func aim_angle(v: float, x: float, y: float, g: float) -> float:
	var v2 := v * v
	var disc := v2 * v2 - g * (g * x * x + 2.0 * y * v2)
	if disc < 0.0 or x <= 1e-6:
		return NAN
	return atan((v2 - sqrt(disc)) / (g * x))


## Reichweite auf ebenem Boden bei 45° [m].
static func max_range(v: float, g: float) -> float:
	return v * v / g


## Wurf ausführen. target: Zielpunkt; target_id: Wesen oder Gegenstand (0 = Punkt). Rückgabe {"ok", "hit", "land",
## "impact_j", "flight_s", "message", ...}. Der Gegenstand liegt danach am Landepunkt (nicht mehr gehalten).
static func throw(ctx: LifeContext, cr: Creature, target: Vector3, target_id: int = 0, rng: RandomNumberGenerator = null) -> Dictionary:
	var rs := release_speed(ctx, cr)
	if not rs["ok"]:
		return {"ok": false, "message": str(rs["message"])}
	return launch(ctx, cr, cr.held_object_id, float(rs["v"]), float(rs["mass_kg"]), target, target_id, rng, "throw_count", "Wurf")


## Alpha 1.9: Flug eines Geschosses mit Abwurfgeschwindigkeit v (Wurf aus der Hand oder Pfeil vom Bogen, BowSystem).
## Übung je practice_key; das Geschoss liegt danach am Landepunkt (gehaltenes wird losgelassen).
static func launch(ctx: LifeContext, cr: Creature, top: int, v: float, m: float, target: Vector3, target_id: int, rng: RandomNumberGenerator, practice_key: String, how: String) -> Dictionary:
	var c := cfg(ctx)
	if rng == null:
		rng = ctx.rng_streams.stream("throw")
	var g := 9.81
	var start := cr.position + Vector3(0, float(c.get("release_height_m", 0.6)), 0)
	var d := target - start
	var dxz := Vector2(d.x, d.z)
	var dist := dxz.length()
	var ang := aim_angle(v, dist, d.y, g)
	var in_range := not is_nan(ang)
	if not in_range:
		ang = deg_to_rad(45.0)
	var practice := int(cr.tech.get(practice_key, 0))
	var err_deg := float(c.get("angle_error_deg", 6.0)) / sqrt(1.0 + float(practice) * float(c.get("practice_gain", 0.3)))
	ang += deg_to_rad(rng.randfn(0.0, err_deg))
	var head := atan2(dxz.y, dxz.x) + deg_to_rad(rng.randfn(0.0, err_deg))
	cr.tech[practice_key] = practice + 1
	var dir := Vector3(cos(head) * cos(ang), sin(ang), sin(head) * cos(ang))
	var vel := dir * v
	var pos := start
	var t := 0.0
	var dt := float(c.get("step_s", 0.01))
	var hit := 0
	var land := start
	var hr := float(c.get("hit_radius_m", 0.35))
	while t < float(c.get("max_flight_s", 6.0)):
		var np := pos + vel * dt
		vel.y -= g * dt
		t += dt
		# Ziel getroffen?
		var tid := _hit_test(ctx, cr, np, hr, target_id)
		if tid != 0:
			hit = tid
			land = np
			break
		# Gelände: unter die Bodenoberfläche
		var col := ctx.nav.world_to_col(np)
		if not ctx.nav.in_bounds(col):
			land = np
			break
		var gy := ctx.nav.ground_y(col)
		if np.y <= gy:
			land = Vector3(np.x, gy, np.z)
			break
		pos = np
		land = np
	var v_imp := vel.length()
	var e_imp := 0.5 * m * v_imp * v_imp
	var land_g := Vector3(land.x, ctx.nav.ground_y(ctx.nav.world_to_col(land)) if ctx.nav.in_bounds(ctx.nav.world_to_col(land)) else land.y, land.z)
	if top == cr.held_object_id:
		ToolUseSystem.release_at(ctx, cr, land_g, "geworfen")
	else:
		ConstructionSystem.set_carrier(ctx, top, 0)
		var pobj = ctx.material_pieces.get(top, ctx.assemblies.get(top, null))
		if pobj != null:
			pobj.position = land_g
		ConstructionSystem.sync_positions(ctx)
	var pointed := _is_spear(ctx, top)
	var res := {"ok": true, "hit": hit, "land": land, "impact_j": e_imp, "flight_s": t, "release_m_s": v, "angle_deg": rad_to_deg(ang), "in_range": in_range, "spear": pointed, "object": top}
	if hit != 0 and ctx.creatures.has(hit):
		var victim: Creature = ctx.creatures[hit]
		if victim.alive:
			var dmg := e_imp * float(c.get("damage_per_j", 0.01)) * (float(c.get("spear_factor", 3.0)) if pointed else 1.0)
			var part := "torso" if victim.plan.is_present("torso") else str(victim.plan.parts.keys()[0])
			var dr: Dictionary = victim.health.damage_part(victim.plan, part, dmg, "%s von #%d" % [how, cr.id], ctx.now(), true)      # D22: eine Einlage fängt ab
			BodyInlay.drop_broken(ctx, victim, dr.get("broken", []))
			victim.refresh_body(ctx)
			res["damage"] = dmg - float(dr.get("absorbed", 0.0))
	elif hit != 0 and not ctx.animals.is_empty() and ctx.animals.has(hit):
		# Alpha 1.9: Wurf auf ein Tier – dasselbe Schadensmodell, Verteidigung der Stufe dämpft (AnimalEncounter.hurt)
		var dmg2 := e_imp * float(c.get("damage_per_j", 0.01)) * (float(c.get("spear_factor", 3.0)) if pointed else 1.0)
		res["damage"] = AnimalEncounter.hurt(ctx, ctx.animals[hit], cr, dmg2, how)
		var pd := ExtractSystem.poison_hit(ctx, ctx.animals[hit], top, cr)     # Alpha 1.13 (D19): Pfeilgift
		if pd > 0.0:
			res["poison_damage"] = pd
	ctx.publish({"type": "object_thrown", "actor": cr.id, "target": hit, "position": land,
		"consequences": {"object": top, "hit": hit, "impact_j": snappedf(e_imp, 0.01), "flight_s": snappedf(t, 0.01), "distance_m": snappedf(Vector2(land.x - start.x, land.z - start.z).length(), 0.01)},
		"visibility_m": 12.0}, "warning" if hit != 0 and ctx.creatures.has(hit) else "info")
	res["message"] = "%s nach %.2f s, %.1f m weit, Wucht %.2f J%s" % ["Treffer" if hit != 0 else "gelandet", t, Vector2(land.x - start.x, land.z - start.z).length(), e_imp, (" (Speer)" if pointed else "")]
	return res


static func _hit_test(ctx: LifeContext, thrower: Creature, p: Vector3, r: float, target_id: int) -> int:
	if target_id != 0:
		var tp = ctx.position_of(target_id)
		if tp != null:
			var h := 0.8 if ctx.creatures.has(target_id) else 0.3
			if not ctx.animals.is_empty() and ctx.animals.has(target_id):
				h = AnimalBody.height_m((ctx.animals[target_id] as Animal).plan)
			if Vector2(p.x - tp.x, p.z - tp.z).length() <= r and p.y >= tp.y - 0.05 and p.y <= tp.y + h:
				return target_id
		return 0
	for id in ctx.creatures:
		if id == thrower.id:
			continue
		var c: Creature = ctx.creatures[id]
		if Vector2(p.x - c.position.x, p.z - c.position.z).length() <= r and p.y >= c.position.y and p.y <= c.position.y + 0.8:
			return id
	if ctx.animals_sys != null and not ctx.animals.is_empty():
		for aid in ctx.animals_sys.nearby_animals(p, r + 0.5):
			var an: Animal = ctx.animals[aid]
			if Vector2(p.x - an.position.x, p.z - an.position.z).length() <= r + 0.15 and p.y >= an.position.y and p.y <= an.position.y + AnimalBody.height_m(an.plan):
				return aid
	return 0


## Speer: ein Verbund, dessen Kopf (oder ein Teil) eine Spitze hat, die stechen kann – Geometrie, kein Name.
static func _is_spear(ctx: LifeContext, top: int) -> bool:
	for p in ConstructionSystem.parts_of(ctx, top):
		if LithicForm.can(p, "stechen", ctx):
			return true
	return false
