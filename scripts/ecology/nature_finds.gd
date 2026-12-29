class_name NatureFinds
extends RefCounted
## Alpha 1.10 (Plan B15): was in der Natur herumliegt – Lesesteine, einzelne Feuersteinknollen, tote Äste unter Sträuchern, an der Küste Treibholz.
## Bis 1.9 gab es im normalen Spiel weder Holz noch Steine als Stücke: Feuer, Werkzeuge, Leitern und Bauten konnten nur mit Geschenken des
## Spielers entstehen. Die Stücke sind gewöhnliche Weltobjekte; niemand bekommt sie geschenkt oder weiß von selbst, wozu sie taugen.
##   Start (nur Profil „kreislauf“, nur neue Spiele): Steine und Äste an festen Plätzen aus dem Startwert der Welt.
##   Später: Äste brechen Wesen selbst von Sträuchern (break_branch; Holz und Stickstoff werden dem Strauch abgebucht, wie bei Fasern);
##   Treibholz spült das Meer an (äußerer Zufluss, gezählt), höchstens drift_max Stämme liegen zugleich.
## Mengen und Größen sind Annahmen (ecology.json → finds, unverified).

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.ecology_cfg("finds")


static func active(ctx: LifeContext) -> bool:
	return ctx.ecology != null and ctx.ecology.enabled() and not cfg(ctx).is_empty()


## Neues Spiel: Lesesteine und tote Äste auslegen. Rückgabe Zählung.
static func spawn_start(ctx: LifeContext, world_seed: int, geology: bool) -> Dictionary:
	var out := {"stone": 0, "flint": 0, "branch": 0, "kg": 0.0}
	if not active(ctx):
		return out
	var c := cfg(ctx)
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 7919 + 1010
	var nav := ctx.nav
	var area := float(nav.w * nav.d) * nav.cell * nav.cell
	var n := clampi(int(roundf(area / 100.0 * float(c.get("stones_per_100m2", 0.5)))), int(c.get("stones_min", 14)), int(c.get("stones_max", 60)))
	var near := float(c.get("near_radius_m", 45.0))
	var center := ctx.tree_center()
	var weights: Dictionary = c.get("ground_weight", {})
	var wmax := 0.01
	for k in weights:
		wmax = maxf(wmax, float(weights[k]))
	var flints := 0
	var tries := 0
	while int(out["stone"]) + int(out["flint"]) < n and tries < n * 60:
		tries += 1
		# die Hälfte im weiteren Umkreis des Lebensbaums, der Rest über die ganze Karte
		var p := Vector3.ZERO
		if tries % 2 == 0:
			var r := near * sqrt(rng.randf())
			var a := rng.randf() * TAU
			p = center + Vector3(cos(a) * r, 0, sin(a) * r)
		else:
			p = Vector3(rng.randf() * nav.w * nav.cell, 0, rng.randf() * nav.d * nav.cell)
		var col := nav.world_to_col(p)
		if not nav.in_bounds(col) or not nav.is_walkable(col) or nav.water_depth(col) > 0.0:
			continue
		var ground := ctx.terrain.material_at(Vector3i(col.x, nav.ground[col.x + nav.w * col.y] - 1, col.y))
		if rng.randf() * wmax > float(weights.get(ground, weights.get("default", 0.5))):
			continue
		var kg := clampf(float(c.get("stone_median_kg", 0.45)) * exp(rng.randfn(0.0, float(c.get("stone_sigma", 0.8)))), float(c.get("stone_min_kg", 0.08)), float(c.get("stone_max_kg", 8.0)))
		var flint := rng.randf() < float(c.get("flint_share_geology" if geology else "flint_share", 0.08)) or flints < int(c.get("flint_min", 3)) and int(out["stone"]) >= n / 3 * (flints + 1)
		var mat := "flint" if flint else "stone"
		if flint:
			kg = clampf(kg, 0.25, 1.6)
			flints += 1
		var d := pow(6.0 * kg / ctx.sim.materials.get_material(mat).density / PI, 1.0 / 3.0)
		var mp := _piece(ctx, mat, "lump", Vector3(d, d, d), nav.col_center(col) + Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15)), "natur:lesestein", "Feuersteinknolle" if flint else "Lesestein")
		if mp != null:
			out[mat] = int(out[mat]) + 1
			out["kg"] = float(out["kg"]) + mp.mass_kg
	# tote Äste unter Sträuchern
	var ids: Array = ctx.ecology.plants.keys()
	ids.sort()
	for id in ids:
		var pl: Plant = ctx.ecology.plants[id]
		if pl.wood < float(c.get("branch_min_wood_kg", 0.3)) or int(out["branch"]) >= int(c.get("branches_max", 40)) or rng.randf() > float(c.get("branch_chance", 0.6)):
			continue
		var a2 := rng.randf() * TAU
		var p2 := pl.position + Vector3(cos(a2), 0, sin(a2)) * rng.randf_range(0.4, 1.1)
		var c2 := nav.world_to_col(p2)
		if not nav.in_bounds(c2) or nav.water_depth(c2) > 0.0:
			continue
		p2.y = nav.ground_y(c2)
		var bl := rng.randf_range(0.45, 1.1)
		var bd := rng.randf_range(0.014, 0.032)
		var b := _piece(ctx, "wood", "rod", Vector3(bl, bd, bd), p2, "natur:totholz", "Toter Ast")
		if b != null:
			out["branch"] = int(out["branch"]) + 1
			out["kg"] = float(out["kg"]) + b.mass_kg
	ctx.log_event("nature_finds", [], {"stones": out["stone"], "flints": out["flint"], "branches": out["branch"], "kg": snappedf(float(out["kg"]), 0.01)})
	return out


static func _piece(ctx: LifeContext, mat: String, shape: String, dims: Vector3, pos: Vector3, origin: String, label: String) -> MaterialPiece:
	var t: float = ctx.climate.base_air_c() + 273.15 if ctx.climate != null and ctx.climate.enabled else ctx.sim.thermal.ambient_temperature_k
	var r := ConstructionSystem.new_piece(ctx, mat, shape, dims, t, pos, origin, label)
	return r.get("piece", null)


## Holzpflanzen mit genug Holz im Umkreis, nächste zuerst.
static func woody_plants(ctx: LifeContext, pos: Vector3, radius: float, n: int) -> Array:
	var c := cfg(ctx)
	var found: Array = []
	for id in ctx.ecology.plants:
		var pl: Plant = ctx.ecology.plants[id]
		if not pl.alive() or pl.wood < float(c.get("branch_min_wood_kg", 0.3)):
			continue
		var d := ctx.distance_xz(pos, pl.position)
		if d <= radius:
			found.append([snappedf(d, 0.001), pl.id])
	found.sort()
	return found.slice(0, n).map(func(e): return ctx.ecology.plants[int(e[1])])


## Dickster Ast [m], den ein Wesen mit bloßen Händen abbricht: Biegebruch eines Rundstabs, F·L = σ·π·d³/32, Hebel = halbe Astlänge.
static func breakable_d(ctx: LifeContext, cr: Creature, length_m: float) -> float:
	var c := cfg(ctx)
	var f := float(c.get("break_n_per_kg", 9.0)) * cr.mass_kg * clampf(float(cr.caps.get("grasp", 1.0)), 0.0, 1.0)
	return pow(32.0 * f * length_m * 0.5 / (PI * float(c.get("wood_bend_pa", 6.0e7))), 1.0 / 3.0)


## Ein Ast weniger am Strauch: Holz (höchstens frac davon) und sein Stickstoff werden der Pflanze abgebucht. d_max = dickster Ast [m].
static func _branch(ctx: LifeContext, pl: Plant, pos: Vector3, d_max: float, frac: float) -> Dictionary:
	if pl == null or not active(ctx):
		return {"ok": false, "message": "keine Pflanze"}
	var c := cfg(ctx)
	if pl.wood < float(c.get("branch_min_wood_kg", 0.3)):
		return {"ok": false, "message": "der Strauch hat zu wenig Holz (%.2f kg)" % pl.wood}
	var m := ctx.sim.materials.get_material("wood")
	var L := _branch_len(c, pl)
	var kg := minf(PI * 0.25 * d_max * d_max * L * m.density, pl.wood * frac)
	if kg < 0.02:
		return {"ok": false, "message": "nur dünne Zweige"}
	var d := sqrt(4.0 * kg / (PI * L * m.density))
	var sp: Dictionary = ctx.ecology.species(pl.species)
	var nfrac := float(sp.get("n_frac", {}).get("wood", 0.0))
	pl.wood -= kg
	pl.n -= kg * nfrac
	ctx.ecology.book["exported_dm"] += kg
	ctx.ecology.book["n_exported"] += kg * nfrac
	ctx.ecology.book["wood_dm"] = float(ctx.ecology.book.get("wood_dm", 0.0)) + kg
	var mp := _piece(ctx, "wood", "rod", Vector3(L, d, d), pos, "ast:%s#%d" % [pl.species, pl.id], "Ast")
	if mp == null:
		return {"ok": false, "message": "Ast konnte nicht angelegt werden"}
	return {"ok": true, "piece_id": mp.id, "kg": kg, "message": "Ast %.2f m, %.0f mm dick" % [L, d * 1000.0]}


static func _branch_len(c: Dictionary, pl: Plant) -> float:
	return clampf(float(c.get("branch_len_per_kg_root", 0.95)) * pow(pl.wood, 1.0 / 3.0), 0.35, 1.2)


## Ast von einem Strauch brechen (so dick, wie das Wesen ihn mit den Händen bricht).
static func break_branch(ctx: LifeContext, cr: Creature, pl: Plant, pos: Vector3) -> Dictionary:
	if pl == null or not active(ctx):
		return {"ok": false, "message": "keine Pflanze"}
	var c := cfg(ctx)
	var r := _branch(ctx, pl, pos, minf(breakable_d(ctx, cr, _branch_len(c, pl)), float(c.get("branch_d_max_m", 0.03))), float(c.get("branch_frac", 0.2)))
	if r["ok"]:
		ctx.publish({"type": "branch_broken", "actor": cr.id, "target": 0, "position": pos, "consequences": {"piece": r["piece_id"], "kg": snappedf(float(r["kg"]), 0.001), "species": pl.species}, "visibility_m": 6.0, "audible": true})
	return r


## Ein Ast fällt von selbst (vom Blitz getroffener Strauch, Plan B18). Liegt am Boden neben dem Strauch.
static func fallen_branch(ctx: LifeContext, pl: Plant, pos: Vector3, frac: float) -> Dictionary:
	var col := ctx.nav.world_to_col(pos)
	if ctx.nav.in_bounds(col):
		pos.y = ctx.nav.ground_y(col)
	return _branch(ctx, pl, pos, 0.08, frac)


## Treibholz (nur Karten mit Meer): höchstens ein Stamm je Spieltag, Ort und Größe aus Startwert und Tag. last_day = zuletzt geprüfter Tag.
static func driftwood(ctx: LifeContext, world_seed: int, day: int) -> int:
	var c := cfg(ctx)
	var lying := 0
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.origin == "natur:treibholz" and mp.is_free() and mp.history.is_empty():
			lying += 1
	if lying >= int(c.get("drift_max", 8)):
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 104729 + day * 7907 + 17
	if rng.randf() > float(c.get("drift_per_day", 0.6)):
		return 0
	var nav := ctx.nav
	for _k in 400:
		var col := Vector2i(rng.randi_range(1, nav.w - 2), rng.randi_range(1, nav.d - 2))
		if not nav.is_walkable(col) or nav.water_depth(col) > 0.05 or not _beach(ctx, col):
			continue
		var L := rng.randf_range(0.9, 1.9)
		var d := rng.randf_range(0.07, 0.14)
		var mp2 := _piece(ctx, "wood", "rod", Vector3(L, d, d), nav.col_center(col), "natur:treibholz", "Treibholz")
		if mp2 == null:
			return 0
		ctx.ecology.book["driftwood_kg"] = float(ctx.ecology.book.get("driftwood_kg", 0.0)) + mp2.mass_kg
		ctx.log_event("driftwood", [], {"piece": mp2.id, "kg": snappedf(mp2.mass_kg, 0.01), "day": day})
		return mp2.id
	return 0


## Strand: höchstens zwei Stufen über dem mittleren Meeresspiegel und Meer im Umkreis von vier Spalten.
static func _beach(ctx: LifeContext, col: Vector2i) -> bool:
	var mask: PackedByteArray = ctx.world.sea_mask
	if mask.is_empty():
		return false
	var nav := ctx.nav
	if absf(nav.ground_y(col) - ctx.world.sea_level_m) > nav.cell * 2.0:
		return false
	for o in [Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
		var q: Vector2i = col + o
		if nav.in_bounds(q) and mask[q.x + nav.w * q.y] == 1:
			return true
	return false
