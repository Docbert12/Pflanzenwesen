class_name FoundryKit
extends RefCounted
## Alpha 1.15 (Plan V27): Göttermenü „Gießerei hinstellen“ – alles, was Wesen zum Verhütten brauchen, an einem Platz: Töpferofen mit Blasebalg,
## gebrannter Tiegel mit Deckel, zweiteilige Form (Meißel), Malachit, Zinnstein, Holzkohle, Sand, Klopfstein und Brennholz. Die Dinge entstehen wie jedes platzierte Material
## (Masse im Protokoll der Eingriffe); der Ton wird über die Tonbuchung getrocknet und gebrannt, damit die Bilanz geschlossen bleibt.
## Ein Geschenk, keine Entdeckung: Chronik und Wissen der Wesen bleiben unberührt, bis sie selbst etwas damit tun.

const R_COLS := 4      # Umkreis in Spalten, der frei sein muss (innen eben, außen höchstens eine Stufe)
const LIST := "Töpferofen mit Blasebalg, Tiegel mit Deckel, zweiteilige Form (Meißel), 1 kg Malachit, 0,15 kg Zinnstein, 0,4 kg Holzkohle, Sand, Klopfstein, 10 Hölzer"


static func check(ctx: LifeContext, pos: Vector3) -> Dictionary:
	if ctx.kilns == null or ctx.metallurgy == null:
		return {"ok": false, "reason": "Öfen und Metallurgie gibt es auf dieser Karte nicht"}
	var c := ctx.nav.world_to_col(pos)
	var g := ctx.nav.ground[c.x + ctx.nav.w * c.y] if ctx.nav.in_bounds(c) else 0
	for dz in range(-R_COLS, R_COLS + 1):
		for dx in range(-R_COLS, R_COLS + 1):
			var q := c + Vector2i(dx, dz)
			var step := absi(ctx.nav.ground[q.x + ctx.nav.w * q.y] - g) if ctx.nav.in_bounds(q) else 99
			if not ctx.nav.in_bounds(q) or not ctx.nav.is_walkable(q) or step > (0 if maxi(absi(dx), absi(dz)) <= 2 else 1) or ctx.nav.water_depth(q) > 0.0:
				return {"ok": false, "reason": "der Platz ist nicht eben und frei (%.1f × %.1f m nötig)" % [(2 * R_COLS + 1) * ctx.nav.cell, (2 * R_COLS + 1) * ctx.nav.cell]}
	for id in ctx.kilns.kilns:
		if ctx.distance_xz(ctx.kilns.center(int(id)), pos) < 3.0:
			return {"ok": false, "reason": "hier steht schon eine Brennstelle"}
	return {"ok": true}


## Stellt alles auf. Rückgabe {"ok", "message", "kiln", "kg": {Material: kg}, "pieces": [IDs]}
static func place(ctx: LifeContext, pos: Vector3, origin: String) -> Dictionary:
	var ck := check(ctx, pos)
	if not ck["ok"]:
		return {"ok": false, "message": str(ck["reason"])}
	var ids: Array = []
	var cen := Vector3(pos.x, ctx.nav.stand_y(ctx.nav.world_to_col(pos), pos.y), pos.z)
	# Ofen: sechs Wände, zwei Rostziegel (Bauplan „toepferofen“)
	var s := BuildingSystem.create_site(ctx, "toepferofen", cen, 0.0, 0, origin)
	for i in 8:
		var wall := i < 6
		var p := _clay(ctx, 1.0 if wall else 1.2, cen + Vector3(-1.0, 0, 0.5), "ofenwand" if wall else "ziegel", "kugel" if wall else "ziegel", origin)
		_dry(ctx, p, 0.03)
		StructureSystem.place(ctx, s, i, p, 0)
		ids.append(p.id)
	ctx.kilns.sync_structures()
	var kid := 0
	for k in ctx.kilns.kilns:
		if int(ctx.kilns.kilns[k]["structure_id"]) == s.id:
			kid = int(k)
	if kid == 0:
		return {"ok": false, "message": "der Ofen ließ sich nicht aufbauen"}
	# Tiegel, Deckel, Form
	var side := cen + Vector3(1.4, 0, 0.8)
	var cup := _fired(ctx, "tiegel", "wulst", 1.25, side, origin)
	var lid := _fired(ctx, "deckel", "platte", 0.3, side + Vector3(0.0, 0, -0.35), origin)
	var h1 := _fired(ctx, "formhaelfte", "platte", 0.6, side + Vector3(-0.35, 0, 0.5), origin, "meissel")
	var h2 := _fired(ctx, "formhaelfte", "platte", 0.6, side + Vector3(-0.35, 0, 0.5), origin, "meissel")
	MetalCraft.join_mold(ctx, null, h1.id, h2.id)
	# Blasebalg neben den Ofen
	var hide := _new(ctx, "hide", "mat", Vector3(0.6, 0.6, 0.004), cen + Vector3(1.05, 0, -0.1), origin, "Haut")
	hide.lithic = {"part": "hide"}
	var du := _fired(ctx, "duese", "wulst", 0.15, hide.position, origin)
	var cord := _new(ctx, "plant_fiber", "cord", Vector3(1.0, 0.004, 0.004), hide.position, origin, "Schnur")
	cord.lithic = {"kind": "cord", "break_n": 60.0, "length_m": 1.0, "diameter_m": 0.004}
	ClaySystem.make_bellows(ctx, null, hide.id, du.id, cord.id)
	ids.append_array([cup.id, lid.id, h1.id, h2.id, hide.id, du.id, cord.id])
	# Erz, Holzkohle, Sand, Klopfstein, Holz
	for e in [["malachite", "lump", 0.5, Vector3(0.45, 0, 0.0), "Malachit"], ["malachite", "lump", 0.5, Vector3(0.45, 0, 0.2), "Malachit"], ["tin_ore", "lump", 0.15, Vector3(0.45, 0, 0.4), "Zinnstein"],
			["charcoal", "lump", 0.4, Vector3(0.15, 0, 0.45), "Holzkohle"], ["sand", "lump", 0.15, Vector3(-0.1, 0, 0.3), "Sand"], ["stone", "lump", 0.75, Vector3(0.25, 0, -0.35), "Klopfstein"]]:
		var m := ctx.sim.materials.get_material(str(e[0]))
		var d := pow(6.0 * float(e[2]) / m.density / PI, 1.0 / 3.0)
		var p2 := _new(ctx, str(e[0]), str(e[1]), Vector3(d, d, d), side + e[3], origin, str(e[4]))
		ids.append(p2.id)
	for k2 in 10:
		ids.append(_new(ctx, "wood", "rod", Vector3(0.6 if k2 > 0 else 0.75, 0.055 if k2 > 0 else 0.03, 0.055 if k2 > 0 else 0.03), cen + Vector3(-1.2 + 0.09 * k2, 0, 1.5), origin, "Holz").id)
	var kg := {}
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp != null:
			kg[mp.material_id] = float(kg.get(mp.material_id, 0.0)) + mp.mass_kg
	ConstructionSystem.sync_positions(ctx)
	return {"ok": true, "message": "Gießerei steht: %s" % LIST, "kiln": kid, "kg": kg, "pieces": ids}


static func _new(ctx: LifeContext, mat: String, shape: String, dims: Vector3, pos: Vector3, origin: String, label: String) -> MaterialPiece:
	var p := Vector3(pos.x, ctx.nav.stand_y(ctx.nav.world_to_col(pos), pos.y), pos.z)
	var r := ConstructionSystem.new_piece(ctx, mat, shape, dims, ctx.sim.thermal.ambient_temperature_k, p, origin, label)
	return r.get("piece", null)


static func _energy(ctx: LifeContext, mp: MaterialPiece, t_k: float) -> void:
	var e := mp.mass_kg * mp.material().enthalpy_from_temperature(t_k, 0.0)
	ctx.sim.thermal.environment_energy_j += mp.thermal_energy_j - e
	mp.thermal_energy_j = e


## Trocknen über die Tonbuchung.
static func _dry(ctx: LifeContext, mp: MaterialPiece, w: float) -> void:
	var dry := float(mp.lithic["dry_kg"])
	var dw := (w - float(mp.lithic["water"])) * dry
	ctx.kilns.book["water_added_l" if dw > 0.0 else "evaporated_l"] = float(ctx.kilns.book["water_added_l" if dw > 0.0 else "evaporated_l"]) + absf(dw)
	mp.lithic["water"] = w
	ClaySystem.set_mass(ctx, mp, dry * (1.0 + w))


static func _clay(ctx: LifeContext, dry_kg: float, pos: Vector3, product: String, technique: String, origin: String, cast: String = "") -> MaterialPiece:
	var start_w := float(ClaySystem.ccfg(ctx).get("clay", {}).get("start_water", 0.10))
	var kg := dry_kg * (1.0 + start_w)
	var a := pow(kg / 1600.0 * 6.0 / PI, 1.0 / 3.0)
	var mp := _new(ctx, "clay", "lump", Vector3(a, a, a), pos, origin, "Ton")
	mp.mass_kg = kg
	_energy(ctx, mp, ctx.sim.thermal.ambient_temperature_k)
	ClaySystem.ensure_body(ctx, mp)
	_dry(ctx, mp, float(ClaySystem.ccfg(ctx).get("clay", {}).get("plastic_opt", 0.22)))
	ClaySystem.form(ctx, null, mp.id, product, technique, 0, cast)
	mp.origin = origin   # fertiges Gerät als Geschenk, nicht aus geschenktem Ton geformt (Chronik nennt es)
	return mp


static func _fired(ctx: LifeContext, product: String, technique: String, dry_kg: float, pos: Vector3, origin: String, cast: String = "") -> MaterialPiece:
	var mp := _clay(ctx, dry_kg, pos, product, technique, origin, cast)
	_dry(ctx, mp, 0.0)
	_energy(ctx, mp, 1100.0)
	for i in 600:
		ClaySystem.fire_step(ctx, mp, 1100.0, 10.0)
		if float(mp.lithic.get("fired", 0.0)) >= 1.0:
			break
	_energy(ctx, mp, ctx.sim.thermal.ambient_temperature_k)
	return mp
