class_name BoatKit
extends RefCounted
## Alpha 1.17: Göttermenü „Boot hinstellen“ – ein fertiges Floß mit Mast und Tuch im nächsten Wasser, dazu zwei Paddel am Ufer. Zum Ausprobieren von
## Fahrten und (in einer Inselwelt) Überfahrten, ohne auf den Bau zu warten. Die Dinge entstehen wie jedes platzierte Material (Masse im Protokoll
## der Eingriffe). Ein Geschenk, keine Entdeckung: einsteigen, paddeln und hinausfahren müssen die Wesen selbst wollen.

const LIST := "Floß aus 7 Stämmen (1,9 m) mit Mast und Tuch (0,9 m²), 2 Paddel, Schnur"
const SEARCH_M := 45.0


## Nächstes Ufer mit tiefem Wasser davor: {"ok", "land", "water"} oder {"ok": false, "reason"}.
static func spot(ctx: LifeContext, pos: Vector3) -> Dictionary:
	if ctx.boats == null:
		return {"ok": false, "reason": "Boote gibt es auf dieser Karte nicht"}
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
			if d >= bd or d > SEARCH_M or not nav.in_bounds(q) or nav.water_depth(q) < 0.45:
				continue
			# freies Wasser: 3 m in mindestens eine Richtung ebenso tief
			var free := false
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var ok := true
				for k in [2, 4, 6]:
					var w: Vector2i = q + o * int(k)
					ok = ok and nav.in_bounds(w) and nav.water_depth(w) >= 0.35
				free = free or ok
			if not free:
				continue
			var land: Vector2i = ctx.boats._land_near(nav.col_center(q), 3.0)
			if land.x < 0:
				continue
			bd = d
			best = {"ok": true, "land": nav.col_center(land), "water": nav.col_center(q)}
	return best if not best.is_empty() else {"ok": false, "reason": "kein tiefes Wasser mit Ufer in %.0f m Umkreis" % SEARCH_M}


static func place(ctx: LifeContext, pos: Vector3, origin: String) -> Dictionary:
	var s := spot(ctx, pos)
	if not s["ok"]:
		return {"ok": false, "message": str(s["reason"])}
	var bs: BoatSystem = ctx.boats
	var w: Vector3 = s["water"]
	var land: Vector3 = s["land"]
	var ids: Array = []
	var logs: Array = []
	for i in 7:
		logs.append(FoundryKit._new(ctx, "wood", "rod", Vector3(1.9, 0.16, 0.16), w, origin, "Stamm").id)
	var cords: Array = []
	for i in 2:
		var cd := FoundryKit._new(ctx, "plant_fiber", "cord", Vector3(4.0, 0.007, 0.007), w, origin, "Schnur")
		cd.lithic = {"kind": "cord", "break_n": 300.0, "length_m": 4.0, "diameter_m": 0.007}
		cords.append(cd)
	var r := bs.build_raft(null, logs, [cords[0].id])
	if not r["ok"]:
		for id in logs + cords.map(func(c): return c.id):
			ConstructionSystem.remove_piece(ctx, int(id))
		return {"ok": false, "message": str(r["message"])}
	var id := int(r["id"])
	(ctx.assemblies[id] as Assembly).origin = origin
	if not bs.boats.has(id):
		bs.launch(null, id)
	var mast := FoundryKit._new(ctx, "wood", "rod", Vector3(1.8, 0.04, 0.04), w, origin, "Mast")
	var cloth := FoundryKit._new(ctx, "plant_fiber", "mat", Vector3(1.0, 0.9, 0.0012), w, origin, "Tuch")
	cloth.lithic = {"kind": "textile", "area_m2": 0.9}
	var rg := bs.rig(null, id, mast.id, cloth.id, cords[1].id)
	id = int(rg.get("id", id))
	for i in 2:
		ids.append(FoundryKit._new(ctx, "wood", "block", Vector3(0.6, 0.02, 0.1), land + Vector3(0.3 * i, 0, 0), origin, "Paddel").id)
	ids.append_array(logs)
	ids.append_array([mast.id, cloth.id] + cords.map(func(c): return c.id))
	if bs.boats.has(id):
		bs._place(id)
	ConstructionSystem.sync_positions(ctx)
	var kg := {}
	for pid in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(pid), null)
		if mp != null:
			kg[mp.material_id] = float(kg.get(mp.material_id, 0.0)) + mp.mass_kg
	return {"ok": true, "message": "Boot steht im Wasser: %s" % LIST, "boat": id, "kg": kg, "pieces": ids, "pos": land}
