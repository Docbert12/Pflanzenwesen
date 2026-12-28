class_name WritingKit
extends RefCounted
## Alpha 1.16: Göttermenü „Schreibplatz hinstellen“ – alles, was Wesen zum Schreiben, Zählen und Buchbinden brauchen, an einem Platz:
## zwei Holztafeln, zwei weiche Tontafeln, eine Kalksteinplatte, Feuersteinstichel, Schreibrohr, Tintenkuchen, vier Blätter Papier, ein Kerbholz,
## Schnur und ein Lagerplatz als Archiv. Die Dinge entstehen wie jedes platzierte Material (Masse im Protokoll der Eingriffe).
## Ein Geschenk, keine Entdeckung: Zeichen, Schrift und Inhalt müssen die Wesen selbst hervorbringen.

const R_COLS := 3
const LIST := "2 gelochte Holztafeln, 2 weiche Tontafeln, 1 Kalksteinplatte, Feuersteinstichel, Schreibrohr, Tinte (30 g), 4 Blätter Papier, Kerbholz, Schnur, Lagerplatz „Archiv“"


static func check(ctx: LifeContext, pos: Vector3) -> Dictionary:
	if ctx.writing == null:
		return {"ok": false, "reason": "Schrift gibt es auf dieser Karte nicht"}
	var c := ctx.nav.world_to_col(pos)
	if not ctx.nav.in_bounds(c):
		return {"ok": false, "reason": "außerhalb der Karte"}
	var g := ctx.nav.ground[c.x + ctx.nav.w * c.y]
	for dz in range(-R_COLS, R_COLS + 1):
		for dx in range(-R_COLS, R_COLS + 1):
			var q := c + Vector2i(dx, dz)
			if not ctx.nav.in_bounds(q) or not ctx.nav.is_walkable(q) or absi(ctx.nav.ground[q.x + ctx.nav.w * q.y] - g) > (0 if maxi(absi(dx), absi(dz)) <= 2 else 1) or ctx.nav.water_depth(q) > 0.0:
				return {"ok": false, "reason": "der Platz ist nicht eben und frei (%.1f × %.1f m nötig)" % [(2 * R_COLS + 1) * ctx.nav.cell, (2 * R_COLS + 1) * ctx.nav.cell]}
	for sid in ctx.storages:
		if ctx.distance_xz((ctx.storages[sid] as StoragePlace).position, pos) < 1.5:
			return {"ok": false, "reason": "hier ist schon ein Lagerplatz"}
	return {"ok": true}


## Stellt alles auf. Rückgabe {"ok", "message", "storage", "kg": {Material: kg}, "pieces": [IDs]}
static func place(ctx: LifeContext, pos: Vector3, origin: String) -> Dictionary:
	var ck := check(ctx, pos)
	if not ck["ok"]:
		return {"ok": false, "message": str(ck["reason"])}
	var cen := Vector3(pos.x, ctx.nav.stand_y(ctx.nav.world_to_col(pos), pos.y), pos.z)
	var ids: Array = []
	for i in 2:
		var bd := FoundryKit._new(ctx, "wood", "block", Vector3(0.36, 0.015, 0.22), cen + Vector3(-0.6, 0, -0.3 + 0.35 * i), origin, "Holztafel")
		bd.lithic["holes"] = 1
		ids.append(bd.id)
		if ctx.kilns != null:
			ids.append(FoundryKit._clay(ctx, 0.9, cen + Vector3(-0.15, 0, -0.3 + 0.35 * i), "ziegel", "ziegel", origin).id)
	ids.append(FoundryKit._new(ctx, "limestone", "block", Vector3(0.34, 0.05, 0.24), cen + Vector3(0.3, 0, -0.3), origin, "Kalksteinplatte").id)
	var burin := FoundryKit._new(ctx, "flint", "flake", Vector3(0.06, 0.008, 0.03), cen + Vector3(0.3, 0, 0.1), origin, "Stichel")
	burin.lithic = {"kind": "flake", "edges": [{"name": "links", "len_m": 0.05, "angle_deg": 30.0, "retouch": 0, "faces": []}], "tip_deg": 30.0}
	ids.append(burin.id)
	ids.append(FoundryKit._new(ctx, "wood", "rod", Vector3(0.18, 0.008, 0.008), cen + Vector3(0.55, 0, 0.1), origin, "Schreibrohr").id)
	var ink := FoundryKit._new(ctx, "ink", "lump", Vector3(0.034, 0.034, 0.034), cen + Vector3(0.7, 0, 0.1), origin, "Tinte")
	ink.mass_kg = 0.03
	FoundryKit._energy(ctx, ink, ctx.sim.thermal.ambient_temperature_k)
	ink.rescale_to_mass()
	ink.lithic = {"kind": "ink", "color": "schwarz", "adhesion": 0.9, "pigment_kg": 0.022, "binder_kg": 0.008}
	ids.append(ink.id)
	var gsm := 100.0
	for k in 4:
		var sh := FoundryKit._new(ctx, "paper", "mat", Vector3(0.28, 0.2, gsm / 1000.0 / 600.0), cen + Vector3(0.55 + 0.06 * k, 0, -0.35 + 0.05 * k), origin, "Papierblatt")
		sh.mass_kg = 0.28 * 0.2 * gsm / 1000.0
		FoundryKit._energy(ctx, sh, ctx.sim.thermal.ambient_temperature_k)
		sh.lithic = {"kind": "paper", "wet": 0.0, "gsm": gsm, "quality": 0.7, "press": 1.0}
		ids.append(sh.id)
	ids.append(FoundryKit._new(ctx, "wood", "rod", Vector3(0.6, 0.03, 0.03), cen + Vector3(-0.6, 0, 0.75), origin, "Stab").id)
	var cord := FoundryKit._new(ctx, "plant_fiber", "cord", Vector3(0.8, 0.004, 0.004), cen + Vector3(0.1, 0, 0.6), origin, "Schnur")
	cord.lithic = {"kind": "cord", "break_n": 60.0, "length_m": 0.8, "diameter_m": 0.004}
	ids.append(cord.id)
	var sp := StorageSystem.create(ctx, cen + Vector3(0.75, 0, 0.75), Vector2(1.0, 0.8), "Archiv", origin, 0)
	var kg := {}
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp != null:
			kg[mp.material_id] = float(kg.get(mp.material_id, 0.0)) + mp.mass_kg
	ConstructionSystem.sync_positions(ctx)
	return {"ok": true, "message": "Schreibplatz steht: %s" % LIST, "storage": sp.id, "kg": kg, "pieces": ids}
