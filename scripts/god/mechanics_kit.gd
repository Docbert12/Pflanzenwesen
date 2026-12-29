class_name MechanicsKit
extends RefCounted
## Alpha 1.18: Göttermenü „Karren hinstellen“ und „Fahrstuhl hinstellen“ – fertige Geräte aus denselben Bauteilen, die Wesen selbst machen.
## Zum Ausprobieren, ohne auf den Bau zu warten. Die Dinge entstehen wie jedes platzierte Material (Masse im Protokoll der Eingriffe).
## Ein Geschenk, keine Entdeckung: Chronik und Wissen der Wesen bleiben unberührt, bis sie selbst etwas damit tun.

const CART_LIST := "Karren mit zwei Scheibenrädern (28 cm), Achse und Holmen; dazu 0,1 kg Fett zum Schmieren und zwei Stäbe für eine Rampe"
const LIFT_LIST := "Seilaufzug: zwei Pfosten, Ausleger, zwei Seilrollen, Seil in passender Länge, Plattform"
const SEARCH_M := 14.0


static func cart_spot(ctx: LifeContext, pos: Vector3) -> Dictionary:
	if ctx.mechanics == null or ctx.mechanics.cfg.is_empty():
		return {"ok": false, "reason": "Karren gibt es auf dieser Karte nicht"}
	var c := ctx.nav.world_to_col(pos)
	if not ctx.nav.in_bounds(c):
		return {"ok": false, "reason": "außerhalb der Karte"}
	var g := ctx.nav.ground[c.x + ctx.nav.w * c.y]
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var q := c + Vector2i(dx, dz)
			if not ctx.nav.in_bounds(q) or not ctx.nav.is_walkable(q) or ctx.nav.water_depth(q) > 0.0 or ctx.nav.ground[q.x + ctx.nav.w * q.y] != g:
				return {"ok": false, "reason": "der Platz ist nicht eben, trocken und frei (1,5 × 1,5 m nötig)"}
	for id in ctx.mechanics.carts:
		if ctx.distance_xz(ctx.mechanics.pos3(ctx.mechanics.carts[id]), pos) < 1.2:
			return {"ok": false, "reason": "hier steht schon ein Karren"}
	return {"ok": true}


static func place_cart(ctx: LifeContext, pos: Vector3, origin: String) -> Dictionary:
	var ck := cart_spot(ctx, pos)
	if not ck["ok"]:
		return {"ok": false, "message": str(ck["reason"])}
	var ids: Array = []
	var wheels: Array = []
	for i in 2:
		var w := FoundryKit._new(ctx, "wood", "rod", Vector3(0.07, 0.28, 0.28), pos, origin, "Scheibenrad")
		w.lithic = {"kind": "worked", "bore_m": 0.038, "holes": 1}
		wheels.append(w.id)
	var axle := FoundryKit._new(ctx, "wood", "rod", Vector3(0.65, 0.034, 0.034), pos, origin, "Achse")
	var poles: Array = []
	for i in 2:
		poles.append(FoundryKit._new(ctx, "wood", "rod", Vector3(1.5, 0.032, 0.032), pos, origin, "Holm").id)
	var cord := FoundryKit._new(ctx, "plant_fiber", "cord", Vector3(3.0, 0.007, 0.007), pos, origin, "Schnur")
	cord.lithic = {"kind": "cord", "break_n": 300.0, "length_m": 3.0, "diameter_m": 0.007}
	ids = wheels + [axle.id] + poles + [cord.id]
	var r: Dictionary = ctx.mechanics.build_cart(null, wheels, [axle.id], poles, [cord.id])
	if not r["ok"]:
		for id in ids:
			ConstructionSystem.remove_piece(ctx, int(id))
		return {"ok": false, "message": str(r["message"])}
	var cid := int(r["id"])
	(ctx.assemblies[cid] as Assembly).origin = origin
	var c: Dictionary = ctx.mechanics.carts[cid]
	c["pos"] = [pos.x, pos.z]
	c["y"] = ctx.nav.ground_y(ctx.nav.world_to_col(pos))
	ctx.mechanics._place(cid)
	ids.append(FoundryKit._new(ctx, "fat", "lump", Vector3(0.06, 0.06, 0.06), pos + Vector3(0.6, 0, 0.3), origin, "Fett").id)
	for i in 2:
		ids.append(FoundryKit._new(ctx, "wood", "rod", Vector3(1.4, 0.05, 0.05), pos + Vector3(-0.6, 0, 0.12 * float(i)), origin, "Stab").id)
	ConstructionSystem.sync_positions(ctx)
	return {"ok": true, "message": "Karren steht da: %s" % CART_LIST, "cart": cid, "kg": _kg(ctx, ids), "pieces": ids}


## Nächste Kante (mindestens 1 m hoch), an der ein Aufzug stehen kann.
static func lift_spot(ctx: LifeContext, pos: Vector3) -> Dictionary:
	if ctx.mechanics == null or ctx.mechanics.cfg.is_empty():
		return {"ok": false, "reason": "Aufzüge gibt es auf dieser Karte nicht"}
	var nav := ctx.nav
	var c0 := nav.world_to_col(pos)
	if not nav.in_bounds(c0):
		return {"ok": false, "reason": "außerhalb der Karte"}
	var n := int(SEARCH_M / nav.cell)
	var best := {}
	var bd := INF
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var d := Vector2(dx, dz).length() * nav.cell
			var q := c0 + Vector2i(dx, dz)
			if d >= bd or d > SEARCH_M or not nav.in_bounds(q) or not nav.is_walkable(q) or nav.water_depth(q) > 0.0:
				continue
			for o in DigPlanner.DIRS:
				var r: Vector2i = q + o
				if not nav.in_bounds(r) or nav.ground_y(r) - nav.ground_y(q) < 2.0 * nav.cell - 0.01:
					continue
				var st: Dictionary = ctx.mechanics.site_for(q, r)
				if st["ok"]:
					bd = d
					best = st
					break
	return best if not best.is_empty() else {"ok": false, "reason": "keine Kante von mindestens einem Meter mit ebenem Rand in %.0f m Umkreis" % SEARCH_M}


static func place_lift(ctx: LifeContext, pos: Vector3, origin: String) -> Dictionary:
	var st := lift_spot(ctx, pos)
	if not st["ok"]:
		return {"ok": false, "message": str(st["reason"])}
	var s := BuildingSystem.create_site(ctx, "aufzug", st["pos"], float(st["heading"]), 0, origin)
	var rim := StructureSystem.slot_world(s, 0)
	var need: float = ctx.mechanics.rope_need_m(s) + 0.5
	var ids: Array = []
	for i in s.slots.size():
		var mp: MaterialPiece = null
		match BuildingSystem.role_of(ctx, s, i):
			"pfosten_hoch":
				mp = FoundryKit._new(ctx, "wood", "rod", Vector3(1.6, 0.06, 0.06), rim, origin, "Pfosten")
			"ausleger":
				mp = FoundryKit._new(ctx, "wood", "rod", Vector3(1.4, 0.06, 0.06), rim, origin, "Ausleger")
			"rolle":
				mp = FoundryKit._new(ctx, "wood", "rod", Vector3(0.04, 0.1, 0.1), rim, origin, "Seilrolle")
				mp.lithic = {"kind": "worked", "bore_m": 0.02, "holes": 1}
			"hubseil":
				mp = FoundryKit._new(ctx, "plant_fiber", "cord", Vector3(need, 0.009, 0.009), rim, origin, "Seil")
				mp.lithic = {"kind": "cord", "quality": 0.7, "twist": 0.7, "break_n": 600.0, "length_m": snappedf(need, 0.0001), "diameter_m": 0.009}
			"plattform":
				mp = FoundryKit._new(ctx, "wood", "block", Vector3(0.42, 0.03, 0.42), rim, origin, "Plattform")
		var chk := StructureSystem.check_part(ctx, s, mp.id, i)
		if chk.ok:
			StructureSystem.place(ctx, s, i, mp, 0)
			ids.append(mp.id)
			while BuildingSystem.next_joint(ctx, s) >= 0:
				var cd := FoundryKit._new(ctx, "plant_fiber", "cord", Vector3(2.0, 0.007, 0.007), rim, origin, "Schnur")
				cd.lithic = {"kind": "cord", "break_n": 300.0, "length_m": 2.0, "diameter_m": 0.007}
				var b := BuildingSystem.bind(ctx, s, BuildingSystem.next_joint(ctx, s), cd.id, 0)
				if ctx.material_pieces.has(cd.id):
					ids.append(cd.id)
				if not b["ok"]:
					return {"ok": false, "message": str(b["message"])}
		else:
			return {"ok": false, "message": chk.message}
	ConstructionSystem.sync_positions(ctx)
	var sp: Dictionary = ctx.mechanics.lift_spec(s.id)
	return {"ok": bool(sp.get("ok", false)), "message": "Aufzug steht (%.1f m tief): %s" % [float(sp.get("depth", 0.0)), LIFT_LIST], "structure": s.id, "depth": float(sp.get("depth", 0.0)), "kg": _kg(ctx, ids), "pieces": ids, "pos": rim}


static func _kg(ctx: LifeContext, ids: Array) -> Dictionary:
	var kg := {}
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp != null:
			kg[mp.material_id] = float(kg.get(mp.material_id, 0.0)) + mp.mass_kg
	return kg
