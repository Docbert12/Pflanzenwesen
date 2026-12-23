class_name HeavyWork
extends RefCounted
## Alpha 1.12 (Roadmap: Hebel und Schlitten, Prompt 12 §11 vorgezogen; Plan S16–S17).
## Hebel: ein gehaltener Holzstab und ein Stein als Drehpunkt. Hebelgesetz F_Kraft × Kraftarm = F_Last × Lastarm.
##   Ein Wesen drückt mit push_n_per_kg × Körpermasse (Annahme). Der Stab muss das Biegemoment am Drehpunkt aushalten
##   (M = F_Last × Lastarm ≤ σ × π d³ / 32). Jeder Hub schiebt die Last um shift_m.
## Schlitten: Verbund aus Kufen (mindestens zwei Holzstäbe ≥ runner_min_len_m, gebunden). Ziehen braucht μ × m × g;
##   ohne Schlitten gleitet ein Stein mit μ_Boden, auf Kufen mit μ_Kufe, auf Schnee mit μ_Schnee (Annahmen).
##   Das Wesen zieht mit pull_n_per_kg × Körpermasse; ist das zu wenig, bewegt sich nichts.

static func lcfg(ctx: LifeContext, sec: String) -> Dictionary:
	return BuildingSystem.scfg(ctx).get(sec, {})


static func push_n(ctx: LifeContext, cr: Creature) -> float:
	return float(lcfg(ctx, "lever").get("push_n_per_kg", 6.0)) * cr.mass_kg * clampf(float(cr.caps.get("grasp", 1.0)), 0.0, 1.0)


static func pull_n(ctx: LifeContext, cr: Creature) -> float:
	return float(lcfg(ctx, "sled").get("pull_n_per_kg", 6.0)) * cr.mass_kg * clampf(float(cr.caps.get("locomotion", 1.0)), 0.0, 1.0)


## Kraft am Kraftarm für eine Last (kg) bei Lastarm a und Kraftarm b (m): F = m g a / b.
static func lever_force(load_kg: float, load_arm_m: float, effort_arm_m: float) -> float:
	return load_kg * 9.81 * load_arm_m / maxf(1e-6, effort_arm_m)


## Hebelhub: Stab in der Hand (rod), Drehpunkt (Stein in Reichweite), Last (Stück). fulcrum_frac = Lastarm ÷ Stablänge.
static func lever_lift(ctx: LifeContext, cr: Creature, load_id: int, fulcrum_id: int, fulcrum_frac: float, toward: Vector3) -> Dictionary:
	var lc := lcfg(ctx, "lever")
	var rod: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
	if rod == null or rod.shape != "rod" or rod.material_id != "wood":
		return {"ok": false, "message": "kein Holzstab als Hebel in der Hand"}
	var load: MaterialPiece = ctx.material_pieces.get(load_id, null)
	var fulc: MaterialPiece = ctx.material_pieces.get(fulcrum_id, null)
	if load == null or load.carrier_id != 0 or load.structure_id != 0:
		return {"ok": false, "message": "keine freie Last"}
	if fulc == null or fulc.material_id != "stone" or fulc.mass_kg < 0.3:
		return {"ok": false, "message": "kein Stein als Drehpunkt (mindestens 0,3 kg)"}
	if ctx.distance_xz(cr.position, load.position) > rod.dims_m.x + 0.5 or ctx.distance_xz(fulc.position, load.position) > rod.dims_m.x:
		return {"ok": false, "message": "Last oder Drehpunkt nicht in Reichweite des Hebels"}
	var L := rod.dims_m.x
	var a := clampf(fulcrum_frac, 0.05, 0.5) * L
	var b := L - a
	var f := lever_force(load.mass_kg, a, b)
	var d := minf(rod.dims_m.y, rod.dims_m.z)
	var m_max := float(lc.get("wood_bend_pa", 4.0e7)) * PI * pow(d, 3.0) / 32.0
	var m_load := load.mass_kg * 9.81 * a
	var info := {"F_N": f, "push_N": push_n(ctx, cr), "lastarm_m": a, "kraftarm_m": b, "moment_Nm": m_load, "moment_max_Nm": m_max}
	if m_load > m_max:
		info.merge({"ok": false, "message": "der Stab bricht fast: Biegemoment %.0f N·m > %.0f N·m (Stab %.0f mm)" % [m_load, m_max, d * 1000.0], "code": "rod_too_weak"})
		return info
	if f > push_n(ctx, cr):
		info.merge({"ok": false, "message": "zu schwer: am Kraftarm %.0f N nötig, das Wesen drückt %.0f N" % [f, push_n(ctx, cr)], "code": "too_heavy"})
		return info
	var dir := Vector3(toward.x - load.position.x, 0, toward.z - load.position.z)
	var step := minf(float(lc.get("shift_m", 0.2)), dir.length())
	if step > 0.0:
		var np := load.position + dir.normalized() * step
		var col := ctx.nav.world_to_col(np)
		if ctx.nav.in_bounds(col):
			np.y = ctx.nav.stand_y(col, load.position.y) + load.dims_m.y * 0.5
		load.position = np
	cr.tech["practice"] = _inc(cr.tech.get("practice", {}), "hebel")
	ctx.publish({"type": "lever_used", "actor": cr.id, "target": load.id, "position": load.position,
		"consequences": {"load_kg": snappedf(load.mass_kg, 0.01), "force_n": snappedf(f, 0.1), "ratio": snappedf(b / a, 0.01)}, "visibility_m": 8.0})
	info.merge({"ok": true, "work_j": f * step * b / a, "message": "Hebel: %.0f kg mit %.0f N bewegt (Übersetzung %.1f : 1), %.2f m" % [load.mass_kg, f, b / a, step]})
	return info


static func _inc(d: Dictionary, k: String) -> Dictionary:
	d[k] = int(d.get(k, 0)) + 1
	return d


## Ist der Verbund ein Schlitten (mindestens min_runners gebundene Holzstäbe ≥ runner_min_len_m)?
static func is_sled(ctx: LifeContext, id: int) -> bool:
	var a: Assembly = ctx.assemblies.get(id, null)
	if a == null:
		return false
	var sc := lcfg(ctx, "sled")
	var n := 0
	for pid in a.part_ids:
		var p: MaterialPiece = ctx.material_pieces.get(pid, null)
		if p != null and p.shape == "rod" and p.material_id == "wood" and p.dims_m.x >= float(sc.get("runner_min_len_m", 0.8)):
			n += 1
	return n >= int(sc.get("min_runners", 2)) and not a.connections.is_empty()


## Reibbeiwert unter einer Last: Schnee, Kufen oder Boden.
static func mu(ctx: LifeContext, on_sled: bool) -> float:
	var sc := lcfg(ctx, "sled")
	var snow: bool = ctx.climate != null and ctx.climate.enabled and ctx.climate.hydro != null and float(ctx.climate.hydro.snow_mm) > 5.0
	if snow:
		return float(sc.get("mu_snow", 0.06))
	return float(sc.get("mu_runner", 0.35)) if on_sled else float(sc.get("mu_ground", 0.6))


## Zugkraft für eine Last (kg) auf Schlitten (sled_id ≠ 0, dessen Masse mitgezogen wird) oder direkt am Boden.
static func drag_force(ctx: LifeContext, load_kg: float, sled_id: int) -> float:
	var m := load_kg + (ConstructionSystem.mass_of(ctx, sled_id) if sled_id != 0 else 0.0)
	return mu(ctx, sled_id != 0) * m * 9.81


## Ziehen: Last (Stück) – auf einem Schlitten liegend oder direkt – ein Stück in Richtung des Ziels (Weg je Aufruf dist_m).
static func drag(ctx: LifeContext, cr: Creature, load_id: int, sled_id: int, toward: Vector3, dist_m: float) -> Dictionary:
	var load: MaterialPiece = ctx.material_pieces.get(load_id, null)
	if load == null or load.carrier_id != 0 or load.structure_id != 0:
		return {"ok": false, "message": "keine freie Last"}
	if sled_id != 0 and not is_sled(ctx, sled_id):
		return {"ok": false, "message": "#%d ist kein Schlitten (mindestens zwei gebundene Kufen)" % sled_id}
	if ctx.distance_xz(cr.position, load.position) > 1.6:
		return {"ok": false, "message": "Last nicht in Reichweite"}
	var f := drag_force(ctx, load.mass_kg, sled_id)
	var pn := pull_n(ctx, cr)
	if f > pn:
		return {"ok": false, "code": "too_heavy", "F_N": f, "pull_N": pn, "message": "zu schwer zum Ziehen: %.0f N nötig, Zugkraft %.0f N (μ %.2f)" % [f, pn, mu(ctx, sled_id != 0)]}
	var dir := Vector3(toward.x - load.position.x, 0, toward.z - load.position.z)
	var step := minf(dist_m, dir.length())
	var np := load.position + dir.normalized() * step if step > 0.0 else load.position
	var col := ctx.nav.world_to_col(np)
	if not ctx.nav.in_bounds(col) or not ctx.nav.is_walkable(col):
		return {"ok": false, "message": "der Weg ist versperrt"}
	np.y = ctx.nav.stand_y(col, load.position.y) + load.dims_m.y * 0.5
	load.position = np
	if sled_id != 0:
		var a: Assembly = ctx.assemblies[sled_id]
		a.position = np - Vector3(0, load.dims_m.y * 0.5, 0)
		ConstructionSystem.sync_positions(ctx)
	var behind := np - dir.normalized() * -0.9 if step > 0.0 else cr.position
	var bc := ctx.nav.world_to_col(behind)
	if ctx.nav.in_bounds(bc) and ctx.nav.is_walkable(bc):
		cr.position = Vector3(behind.x, ctx.nav.stand_y(bc, cr.position.y), behind.z)
		cr.tick_moved_m += step
	cr.tech["practice"] = _inc(cr.tech.get("practice", {}), "ziehen")
	return {"ok": true, "F_N": f, "pull_N": pn, "work_j": f * step, "moved_m": step, "message": "%.0f kg %s %.1f m gezogen (%.0f N, μ %.2f)" % [load.mass_kg, "auf dem Schlitten" if sled_id != 0 else "über den Boden", step, f, mu(ctx, sled_id != 0)]}
