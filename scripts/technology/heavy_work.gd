class_name HeavyWork
extends RefCounted
## Alpha 1.12 (Roadmap: Hebel und Schlitten, Prompt 12 §11 vorgezogen; Plan S16–S17).
## Hebel: ein gehaltener Holzstab und ein Stein als Drehpunkt. Hebelgesetz F_Kraft × Kraftarm = F_Last × Lastarm.
##   Ein Wesen drückt mit push_n_per_kg × Körpermasse (Annahme). Der Stab muss das Biegemoment am Drehpunkt aushalten
##   (M = F_Last × Lastarm ≤ σ × π d³ / 32). Jeder Hub schiebt die Last um shift_m.
## Schlitten: Verbund aus Kufen (mindestens zwei Holzstäbe ≥ runner_min_len_m, gebunden). Ziehen braucht μ × m × g;
##   ohne Schlitten gleitet ein Stein mit μ_Boden, auf Kufen mit μ_Kufe, auf Schnee mit μ_Schnee (Annahmen).
##   Das Wesen zieht mit pull_n_per_kg × Körpermasse; ist das zu wenig, bewegt sich nichts.
## Alpha 1.18 (M2): Rollen – mindestens drei ähnlich dicke runde Stäbe unter der Last. Statt zu gleiten rollt sie (MechanicsPhysics.roller_force);
##   dafür muss immer wieder ein Stab von hinten nach vorn getragen werden (kostet Zeit), und eine Stufe hinauf geht es nicht.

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


static func rcfg(ctx: LifeContext) -> Dictionary:
	return ctx.mechanics.cfg.get("rolling", {}) if ctx.mechanics != null else {}


## Aus diesen Stücken die Rollen für eine Last: runde Holzstäbe, dick genug, untereinander ähnlich dick (dünne und dicke rollen verschieden weit),
## und lang genug, um quer unter der Last zu liegen. [] = reicht nicht.
static func rollers_from(ctx: LifeContext, load_id: int, pieces: Array) -> Array:
	var rc := rcfg(ctx)
	if rc.is_empty():
		return []
	var c: Array = []
	for p in pieces:
		var mp := p as MaterialPiece
		if mp.id != load_id and mp.shape == "rod" and mp.material_id == "wood" and mp.assembly_id == 0 and mp.structure_id == 0 and mp.storage_id == 0 and mp.carrier_id == 0 \
				and mp.dims_m.y >= float(rc.get("roller_min_d_m", 0.04)) and mp.dims_m.x >= float(rc.get("roller_min_len_m", 0.3)) and mp.damage < 1.0:
			c.append(mp)
	c.sort_custom(func(a, b): return a.dims_m.y > b.dims_m.y or a.dims_m.y == b.dims_m.y and a.id < b.id)
	var n := int(rc.get("min_rollers", 3))
	for i in range(0, c.size() - n + 1):
		if c[i].dims_m.y - c[i + n - 1].dims_m.y <= c[i].dims_m.y * float(rc.get("roller_max_spread", 0.35)):
			var out: Array = []
			for k in range(i, mini(c.size(), i + int(rc.get("max_rollers", 6)))):
				if c[i].dims_m.y - c[k].dims_m.y <= c[i].dims_m.y * float(rc.get("roller_max_spread", 0.35)):
					out.append(c[k].id)
			return out
	return []


static func roller_force_n(ctx: LifeContext, load: MaterialPiece, roller_ids: Array) -> float:
	var kg := 0.0
	var d := INF
	for id in roller_ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp == null:
			return INF
		kg += mp.mass_kg
		d = minf(d, mp.dims_m.y)
	return MechanicsPhysics.roller_force(load.mass_kg, kg, d, float(rcfg(ctx).get("delta_wood_m", 0.0008)), ctx.mechanics.ground_delta(load.position))


## Wie bekommt dieses Wesen eine Last von der Stelle? {"ok", "mode": "ziehen" | "rollen", "force", "rollers"} – Rollen erst, wenn es sonst nicht geht.
static func way_for(ctx: LifeContext, cr: Creature, load: MaterialPiece, near: Array) -> Dictionary:
	var f := drag_force(ctx, load.mass_kg, 0)
	var pn := pull_n(ctx, cr)
	if f <= pn:
		return {"ok": true, "mode": "ziehen", "force": f, "rollers": []}
	var rs := rollers_from(ctx, load.id, near)
	if rs.is_empty():
		return {"ok": false, "mode": "", "force": f, "rollers": []}
	var fr := roller_force_n(ctx, load, rs)
	return {"ok": fr <= pn, "mode": "rollen", "force": fr, "rollers": rs}


## Wie oft muss auf diesem Weg eine Rolle umgelegt werden? Die Last läuft doppelt so weit wie die Rolle.
static func resets(ctx: LifeContext, load_id: int, n_rollers: int, dist_m: float) -> int:
	var mp: MaterialPiece = ctx.material_pieces.get(load_id, null)
	if mp == null or n_rollers < 2:
		return 0
	return int(ceilf(dist_m / maxf(0.05, 2.0 * mp.dims_m.x / float(n_rollers - 1))))


## Ziehen: Last (Stück) – auf einem Schlitten liegend, auf Rollen oder direkt – ein Stück in Richtung des Ziels (Weg je Aufruf dist_m).
static func drag(ctx: LifeContext, cr: Creature, load_id: int, sled_id: int, toward: Vector3, dist_m: float, roller_ids: Array = []) -> Dictionary:
	var load: MaterialPiece = ctx.material_pieces.get(load_id, null)
	if load == null or load.carrier_id != 0 or load.structure_id != 0:
		return {"ok": false, "message": "keine freie Last"}
	if sled_id != 0 and not is_sled(ctx, sled_id):
		return {"ok": false, "message": "#%d ist kein Schlitten (mindestens zwei gebundene Kufen)" % sled_id}
	if ctx.distance_xz(cr.position, load.position) > 1.6:
		return {"ok": false, "message": "Last nicht in Reichweite"}
	var rolls := not roller_ids.is_empty()
	if rolls:
		var rp: Array = []
		for id in roller_ids:
			var rm: MaterialPiece = ctx.material_pieces.get(int(id), null)
			if rm == null or ctx.distance_xz(rm.position, load.position) > maxf(1.6, load.dims_m.x * 0.5 + 0.8):
				return {"ok": false, "code": "no_rollers", "message": "Rolle #%d liegt nicht bei der Last" % int(id)}
			rp.append(rm)
		roller_ids = rollers_from(ctx, load_id, rp)
		if roller_ids.is_empty():
			return {"ok": false, "code": "no_rollers", "message": "zu wenige oder zu verschiedene Rollen"}
	var f := roller_force_n(ctx, load, roller_ids) if rolls else drag_force(ctx, load.mass_kg, sled_id)
	var pn := pull_n(ctx, cr)
	if f > pn:
		return {"ok": false, "code": "too_heavy", "F_N": f, "pull_N": pn, "message": "zu schwer zum Ziehen: %.0f N nötig, Zugkraft %.0f N (%s)" % [f, pn, "auf Rollen" if rolls else "μ %.2f" % mu(ctx, sled_id != 0)]}
	var dir := Vector3(toward.x - load.position.x, 0, toward.z - load.position.z)
	var step := minf(dist_m, dir.length())
	var np := load.position + dir.normalized() * step if step > 0.0 else load.position
	var col := ctx.nav.world_to_col(np)
	if not ctx.nav.in_bounds(col) or not ctx.nav.is_walkable(col):
		return {"ok": false, "message": "der Weg ist versperrt"}
	if rolls:
		var c0 := ctx.nav.world_to_col(load.position)
		if ctx.nav.ground[c0.x + ctx.nav.w * c0.y] != ctx.nav.ground[col.x + ctx.nav.w * col.y]:
			return {"ok": false, "code": "step", "message": "auf Rollen geht es keine Stufe hinauf oder hinunter"}
	np.y = ctx.nav.stand_y(col, load.position.y) + load.dims_m.y * 0.5
	load.position = np
	if rolls:
		var rd := (ctx.material_pieces[int(roller_ids[0])] as MaterialPiece).dims_m.y
		load.position.y += rd
		var u := dir.normalized() if step > 0.0 else Vector3(1, 0, 0)
		for k in roller_ids.size():
			var rm2: MaterialPiece = ctx.material_pieces[int(roller_ids[k])]
			var q := np + u * load.dims_m.x * (float(k) / float(maxi(1, roller_ids.size() - 1)) - 0.5) * 0.9
			q.y = ctx.nav.stand_y(ctx.nav.world_to_col(q), np.y) + rd * 0.5 if ctx.nav.in_bounds(ctx.nav.world_to_col(q)) else np.y
			rm2.position = q
		ctx.mechanics.stats["rolled_m"] = float(ctx.mechanics.stats["rolled_m"]) + step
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
	if rolls:
		cr.tech["practice"] = _inc(cr.tech["practice"], "rollen")
		if int(cr.tech["practice"]["rollen"]) == 1:
			ctx.publish({"type": "rollers_used", "actor": cr.id, "target": load_id, "position": load.position, "consequences": {"load_kg": snappedf(load.mass_kg, 0.1), "force_n": snappedf(f, 0.1), "rollers": roller_ids.size()}, "visibility_m": 8.0})
		return {"ok": true, "F_N": f, "pull_N": pn, "work_j": f * step, "moved_m": step, "message": "%.0f kg auf %d Rollen %.1f m bewegt (%.0f N statt %.0f N)" % [load.mass_kg, roller_ids.size(), step, f, drag_force(ctx, load.mass_kg, 0)]}
	return {"ok": true, "F_N": f, "pull_N": pn, "work_j": f * step, "moved_m": step, "message": "%.0f kg %s %.1f m gezogen (%.0f N, μ %.2f)" % [load.mass_kg, "auf dem Schlitten" if sled_id != 0 else "über den Boden", step, f, mu(ctx, sled_id != 0)]}
