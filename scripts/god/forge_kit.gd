class_name ForgeKit
extends RefCounted
## Alpha 1.19 (Plan I20): Göttermenü „Schmiede hinstellen“ – alles für Eisen an einem Platz: Rennofen mit Blasebalg, Ambossstein, Eisenzange, Klopfstein,
## Wassergefäß, reiches Eisenerz, Holzkohle, Brennholz und ein Stiel. Aufgestellt wie die Gießerei (FoundryKit): Massen im Protokoll der Eingriffe, der Ton über die
## Tonbuchung, das Wasser über die Wasserbuchung. Ein Geschenk, keine Entdeckung.

const LIST := "Rennofen mit Blasebalg, Ambossstein, Eisenzange, Klopfstein, Tongefäß mit Wasser, 1,2 kg gewaschenes Eisenerz, 3 kg Holzkohle, Stiel, 10 Hölzer"


static func check(ctx: LifeContext, pos: Vector3) -> Dictionary:
	return FoundryKit.check(ctx, pos)


## Stellt alles auf. Rückgabe {"ok", "message", "kiln", "kg": {Material: kg}, "pieces": [IDs]}
static func place(ctx: LifeContext, pos: Vector3, origin: String) -> Dictionary:
	var ck := check(ctx, pos)
	if not ck["ok"]:
		return {"ok": false, "message": str(ck["reason"])}
	var ids: Array = []
	var cen := Vector3(pos.x, ctx.nav.stand_y(ctx.nav.world_to_col(pos), pos.y), pos.z)
	var s := BuildingSystem.create_site(ctx, "rennofen", cen, 0.0, 0, origin)
	for i in s.slots.size():
		var p := FoundryKit._clay(ctx, 1.2, cen + Vector3(-1.0, 0, 0.5), "ofenwand", "kugel", origin)
		FoundryKit._dry(ctx, p, 0.03)
		StructureSystem.place(ctx, s, i, p, 0)
		ids.append(p.id)
	ctx.kilns.sync_structures()
	var kid := 0
	for k in ctx.kilns.kilns:
		if int(ctx.kilns.kilns[k]["structure_id"]) == s.id:
			kid = int(k)
	if kid == 0:
		return {"ok": false, "message": "der Rennofen ließ sich nicht aufbauen"}
	# Blasebalg neben den Ofen
	var hide := FoundryKit._new(ctx, "hide", "mat", Vector3(0.6, 0.6, 0.004), cen + Vector3(1.05, 0, -0.1), origin, "Haut")
	hide.lithic = {"part": "hide"}
	var du := FoundryKit._fired(ctx, "duese", "wulst", 0.15, hide.position, origin)
	var cord := _cord(ctx, 1.0, hide.position, origin)
	ClaySystem.make_bellows(ctx, null, hide.id, du.id, cord.id)
	ids.append_array([hide.id, du.id, cord.id])
	# Amboss, Zange, Klopfstein, Wasser
	var side := cen + Vector3(1.2, 0, 1.2)
	var anvil := FoundryKit._new(ctx, "stone", "block", Vector3(0.3, 0.22, 0.26), side, origin, "Ambossstein")
	var z1 := FoundryKit._new(ctx, "iron", "rod", Vector3(0.36, 0.009, 0.009), side + Vector3(-0.35, 0, 0.35), origin, "Zangenschenkel")
	var z2 := FoundryKit._new(ctx, "iron", "rod", Vector3(0.36, 0.009, 0.009), side + Vector3(-0.35, 0, 0.35), origin, "Zangenschenkel")
	var zc := _cord(ctx, 0.5, z1.position, origin)
	var tongs := IronCraft.make_tongs(ctx, null, z1.id, z2.id, zc.id)
	var ham := _lump(ctx, "stone", 0.65, side + Vector3(-0.3, 0, 0.0), origin, "Klopfstein")
	var pot := FoundryKit._fired(ctx, "gefaess", "wulst", 1.0, side + Vector3(0.45, 0, 0.25), origin)
	ids.append_array([anvil.id, z1.id, z2.id, zc.id, ham.id, pot.id])
	if ctx.farm != null:
		var l := minf(2.5, ctx.farm.capacity_l(pot.id) * 0.9)
		ctx.farm.water_in[pot.id] = l
		ctx.farm.book["water_taken_l"] = float(ctx.farm.book["water_taken_l"]) + l
	# Erz, Holzkohle, Holz
	for i2 in 2:
		var ore := _lump(ctx, "iron_ore", 0.6, cen + Vector3(-0.35 + 0.35 * i2, 0, 1.15), origin, "Eisenerz")
		OreSystem.set_ore(ore, "iron_ore", 0.88)
		ore.lithic["grain_mm"] = 10.0
		ids.append(ore.id)
	for i3 in 6:
		ids.append(_lump(ctx, "charcoal", 0.5, cen + Vector3(-1.15 + 0.22 * (i3 % 3), 0, 0.9 + 0.22 * (i3 / 3)), origin, "Holzkohle").id)
	ids.append(FoundryKit._new(ctx, "wood", "rod", Vector3(0.75, 0.03, 0.03), cen + Vector3(-1.3, 0, 1.6), origin, "Stiel").id)
	for i4 in 10:
		ids.append(FoundryKit._new(ctx, "wood", "rod", Vector3(0.6, 0.055, 0.055), cen + Vector3(-1.2 + 0.09 * i4, 0, 1.75), origin, "Holz").id)
	var kg := {}
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp != null:
			kg[mp.material_id] = float(kg.get(mp.material_id, 0.0)) + mp.mass_kg
	ConstructionSystem.sync_positions(ctx)
	return {"ok": bool(tongs.get("ok", false)), "message": "Schmiede steht: %s" % LIST if tongs.get("ok", false) else str(tongs.get("message", "")), "kiln": kid, "kg": kg, "pieces": ids}


static func _cord(ctx: LifeContext, len_m: float, pos: Vector3, origin: String) -> MaterialPiece:
	var c := FoundryKit._new(ctx, "plant_fiber", "cord", Vector3(len_m, 0.004, 0.004), pos, origin, "Schnur")
	c.lithic = {"kind": "cord", "break_n": 60.0, "length_m": len_m, "diameter_m": 0.004}
	return c


static func _lump(ctx: LifeContext, mat: String, kg: float, pos: Vector3, origin: String, label: String) -> MaterialPiece:
	var m := ctx.sim.materials.get_material(mat)
	var d := pow(6.0 * kg / m.density / PI, 1.0 / 3.0)
	return FoundryKit._new(ctx, mat, "lump", Vector3(d, d, d), pos, origin, label)
