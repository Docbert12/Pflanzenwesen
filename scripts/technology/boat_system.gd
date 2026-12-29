class_name BoatSystem
extends RefCounted
## Alpha 1.17: Boote einer Welt (ctx.boats). Ein Boot ist ein Verbund aus wirklichen Stücken: Floß = Stämme (Rolle „stamm“) mit Schnüren,
## Einbaum = ausgehöhlter Stamm; dazu nach Wahl Mast, Segel, Schot, Kielbrett. Erkannt wird es an den Teilen, nie an einem Namen.
## Zustand je Boot: Lage auf dem Wasser, Kurs, Fahrt, Besatzung, Ladung, Weg. Wesen an Bord bewegen sich mit dem Boot; sie gehen nicht übers Wasser.
## Fahren kostet Muskelarbeit (Handlung sail_boat) oder nutzt den Wind des Wetters (1.3). Kein Boot fährt, wo das Wasser flacher ist als sein Tiefgang.
## Kein Wesen schwimmt: Wer über Bord geht, weil das Boot voll läuft, steht im nächsten seichten Wasser oder am Ufer (siehe swamp).

var ctx: LifeContext
var cfg: Dictionary = {}
var boats: Dictionary = {}          # Verbund- oder Stück-ID → Zustand
var stats := {"built": 0, "hollowed": 0, "trips": 0, "distance_m": 0.0, "swamped": 0, "left_map": 0, "arrived": 0}


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not boats.is_empty() or int(stats["built"]) > 0 or int(stats["hollowed"]) > 0


func _c(sec: String) -> Dictionary:
	return cfg.get(sec, {})


func rho_at(pos: Vector3) -> float:
	return float(_c("water").get("rho_sea" if _is_sea(pos) else "rho_fresh", 1000.0))


func _is_sea(pos: Vector3) -> bool:
	var m: PackedByteArray = ctx.world.sea_mask
	var c := ctx.nav.world_to_col(pos)
	return not m.is_empty() and ctx.nav.in_bounds(c) and m[c.x + ctx.nav.w * c.y] == 1


func wind_m_s() -> float:
	return float(ctx.climate.weather.wind_m_s) if ctx.climate != null and ctx.climate.enabled else 0.0


## Richtung, aus der der Wind kommt, als Einheitsvektor (x, z) in der Karte.
func wind_from() -> Vector2:
	return -ctx.climate.weather.blows_to() if ctx.climate != null and ctx.climate.enabled else Vector2(0, -1)


func surface_y(pos: Vector3) -> float:
	var c := ctx.nav.world_to_col(pos)
	if not ctx.nav.in_bounds(c):
		return ctx.world.sea_level_m
	return ctx.nav.ground_y(c) + maxf(0.0, ctx.nav.water_depth(c))


# ── Rumpf ─────────────────────────────────────────

func _parts(id: int) -> Array:
	return ConstructionSystem.parts_of(ctx, id) if ctx.assemblies.has(id) else ([ctx.material_pieces[id]] if ctx.material_pieces.has(id) else [])


## Rumpf aus den Teilen: Floß (≥ min_logs Stämme, gebunden) oder Einbaum (Stück mit Hohlraum). {} = kein Boot.
func hull(id: int) -> Dictionary:
	var logs: Array = []
	var extra := 0.0
	var canoe: MaterialPiece = null
	var keel := 0.0
	var sail := 0.0
	var mast := false
	for p in _parts(id):
		var mp := p as MaterialPiece
		if mp.role == "stamm":
			logs.append({"l": mp.dims_m.x, "d": mp.dims_m.y, "vol": mp.shape_volume_m3(), "kg": mp.mass_kg})
		elif float(mp.lithic.get("hollow_m3", 0.0)) > 0.0 and bool(mp.lithic.get("canoe", false)):
			canoe = mp
		else:
			extra += mp.mass_kg
			match mp.role:
				"kiel":
					keel += mp.dims_m.x * mp.dims_m.z
				"segel":
					sail += float(mp.lithic.get("area_m2", mp.dims_m.x * mp.dims_m.y))
				"mast":
					mast = true
	var h: Dictionary = {}
	if canoe != null:
		h = BoatPhysics.dugout(canoe.dims_m.x, canoe.dims_m.y, canoe.mass_kg, extra)
	elif logs.size() >= int(_c("hull").get("min_logs", 3)):
		h = BoatPhysics.raft(logs, extra)
	else:
		return {}
	h["keel_m2"] = keel
	h["sail_m2"] = sail if mast else 0.0
	return h


func load_kg(b: Dictionary) -> float:
	var kg := 0.0
	for cid in b["crew"]:
		var cr: Creature = ctx.creatures.get(int(cid), null)
		if cr != null:
			kg += cr.mass_kg + (ConstructionSystem.mass_of(ctx, cr.held_object_id) if cr.held_object_id != 0 else 0.0)
	for oid in b["load"]:
		kg += ConstructionSystem.mass_of(ctx, int(oid)) if ConstructionSystem.is_object(ctx, int(oid)) else (float((ctx.items[int(oid)] as FoodItem).mass_kg) if ctx.items.has(int(oid)) else 0.0)
	return kg


func state_of(id: int, plus_kg: float = 0.0) -> Dictionary:
	var h := hull(id)
	if h.is_empty():
		return {"ok": false, "why": "kein Boot"}
	var b: Dictionary = boats.get(id, {})
	var pos := pos3(b) if not b.is_empty() else (ctx.position_of(id) as Vector3)
	var wave := float(_c("hull").get("wave_m_per_ms", 0.012)) * wind_m_s() if _is_sea(pos) else 0.0
	return BoatPhysics.float_state(h, (load_kg(b) if not b.is_empty() else 0.0) + plus_kg, rho_at(pos), cfg, wave)


## Plätze an Bord nach der Länge.
func seats(id: int) -> int:
	var h := hull(id)
	return maxi(1, int(floorf(float(h.get("l", 0.0)) / float(_c("crew").get("deck_m_per_creature", 0.45)) + 1e-6))) if not h.is_empty() else 0


func pos3(b: Dictionary) -> Vector3:
	return Vector3(float(b["pos"][0]), float(b["y"]), float(b["pos"][1]))


func boat_of(cr: Creature) -> int:
	return int(cr.tech.get("aboard", 0))


# ── Bauen ─────────────────────────────────────────

## Floß binden: Stämme nebeneinander, Schnur oder Fasern an beiden Enden. Liegt Wasser in Reichweite, schwimmt es danach dort.
func build_raft(cr: Creature, log_ids: Array, cord_ids: Array) -> Dictionary:
	var hc := _c("hull")
	var logs: Array = []
	for id in log_ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp == null or mp.shape != "rod" or not mp.material_id in ["wood"] or mp.assembly_id != 0:
			return {"ok": false, "message": "#%d ist kein freier Stamm" % int(id)}
		if mp.dims_m.x < float(hc.get("log_min_len_m", 0.8)) or mp.dims_m.y < float(hc.get("log_min_d_m", 0.035)):
			return {"ok": false, "message": "#%d ist zu kurz oder zu dünn für ein Floß" % int(id)}
		logs.append(mp)
	if logs.size() < int(hc.get("min_logs", 3)) or logs.size() > int(hc.get("max_logs", 14)):
		return {"ok": false, "message": "ein Floß braucht %d bis %d Stämme" % [int(hc.get("min_logs", 3)), int(hc.get("max_logs", 14))]}
	var lmin := INF
	var lmax := 0.0
	for mp in logs:
		lmin = minf(lmin, mp.dims_m.x)
		lmax = maxf(lmax, mp.dims_m.x)
	if lmax - lmin > lmax * float(hc.get("log_len_tol", 0.45)):
		return {"ok": false, "message": "die Stämme sind zu verschieden lang"}
	var ckg := 0.0
	var cords: Array = []
	for id in cord_ids:
		var cd: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if cd == null or cd.assembly_id != 0 or not cd.material_id in ["plant_fiber", "sinew"]:
			return {"ok": false, "message": "#%d ist keine Schnur" % int(id)}
		ckg += cd.mass_kg
		cords.append(cd)
	var need := float(hc.get("cord_kg_per_log", 0.012)) * float(logs.size())
	if ckg < need:
		return {"ok": false, "message": "zu wenig Schnur (%.0f g, nötig %.0f g)" % [ckg * 1000.0, need * 1000.0]}
	var a := _assembly(cr, logs[0].position, "Floß")
	if a == null:
		return {"ok": false, "message": "Verbund konnte nicht registriert werden"}
	for mp in logs:
		ConstructionSystem._attach(ctx, a, mp, "stamm", 0.0)
		mp.carrier_id = 0
	for cd in cords:
		ConstructionSystem._attach(ctx, a, cd, "binding", 0.0)
		cd.carrier_id = 0
	a.grip_part_id = int(logs[0].id)
	for i in range(1, logs.size()):
		a.connections.append({"id": i, "a": int(logs[i - 1].id), "b": int(logs[i].id), "method": "lashing", "binding_id": int(cords[0].id), "capacity_j": 0.0, "quality": 1.0,
			"fit": 1.0, "skill": 1.0, "fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	a.add_history(ctx.now(), "Floß aus %d Stämmen gebunden" % logs.size())
	stats["built"] = int(stats["built"]) + 1
	ConstructionSystem.sync_positions(ctx)
	var lr := launch(cr, a.id)
	ctx.publish({"type": "raft_built", "actor": cr.id if cr != null else 0, "target": a.id, "position": a.position, "consequences": {"assembly": a.id, "logs": logs.size(), "afloat": lr["ok"]}, "visibility_m": 8.0})
	return {"ok": true, "id": a.id, "afloat": lr["ok"], "message": "Floß aus %d Stämmen%s" % [logs.size(), ", es schwimmt" if lr["ok"] else " (%s)" % str(lr["message"])]}


func _assembly(cr: Creature, pos: Vector3, label: String) -> Assembly:
	var a := Assembly.new()
	a.label = label
	a.origin = "gebaut:#%d" % cr.id if cr != null else "test_equipment"
	a.created_by = cr.id if cr != null else 0
	a.created_t = ctx.now()
	a.position = pos
	if ctx.sim.add_entity(a, "assembly") < 0:
		return null
	ctx.assemblies[a.id] = a
	return a


## Holz, das für einen Einbaum aus dem Stamm muss [m³]: oben abflachen und innen aushöhlen; Wand und Boden bleiben als Anteil des Durchmessers.
func hollow_goal(mp: MaterialPiece) -> float:
	var d := mp.dims_m.y
	var w := float(_c("hollow").get("wall_frac", 0.16)) * d
	return maxf(0.0, (mp.dims_m.x - 2.0 * w) * (d - 2.0 * w) * (d * 0.75 - w) * 0.82) + PI * 0.25 * d * d * mp.dims_m.x * 0.2


## Schneide in der Hand (bei einem Verbund der Kopf) und wie schnell sie Holz löst: Hacken mit schwerer Kante, sonst nur Schaben.
func hollow_tool(cr: Creature) -> Dictionary:
	var hc := _c("hollow")
	var tool: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
	var f := 1.0
	if ctx.assemblies.has(cr.held_object_id):
		var a: Assembly = ctx.assemblies[cr.held_object_id]
		tool = ctx.material_pieces.get(a.head_part_id, null)
		f = float(hc.get("handle_factor", 1.5))
	if tool == null:
		return {}
	for fn in LithicForm.functions(tool, ctx):
		if str(fn["function"]) == "hacken":
			var deg := float((tool.lithic["edges"][int(fn["edge"])] as Dictionary)["angle_deg"])
			return {"piece": tool, "s": clampf(1.0 - (deg - 35.0) / 80.0, 0.3, 1.0), "factor": f * float(hc.get("chop_factor", 700.0)), "chop": true}
	if AbrasionSystem.engrave_sharpness(tool, ctx) <= 0.0:
		return {}
	return {"piece": tool, "s": -1.0, "factor": float(hc.get("scrape_factor", 150.0)), "chop": false}


## Stamm aushöhlen: ein Zeitschritt. Holz geht als Späne ab (Abtragsgesetz der 1.8, Hiebe statt Schaben). Der Fortschritt bleibt im Stamm
## und lässt sich fortsetzen. Rückgabe {"ok", "done", "progress", "message"}.
func hollow_step(cr: Creature, log_id: int, dt: float) -> Dictionary:
	var hc := _c("hollow")
	var mp: MaterialPiece = ctx.material_pieces.get(log_id, null)
	if mp == null or mp.shape != "rod" or mp.material_id != "wood" or mp.assembly_id != 0 or mp.carrier_id != 0:
		return {"ok": false, "message": "kein freier Stamm"}
	if bool(mp.lithic.get("canoe", false)):
		return {"ok": false, "message": "ist schon ein Einbaum"}
	if mp.dims_m.y < float(hc.get("min_d_m", 0.15)) or mp.dims_m.x < float(hc.get("min_len_m", 1.0)):
		return {"ok": false, "message": "der Stamm ist zu dünn oder zu kurz (%.2f m, %.0f cm)" % [mp.dims_m.x, mp.dims_m.y * 100.0]}
	var tl := hollow_tool(cr)
	if tl.is_empty() or (tl["piece"] as MaterialPiece).id == log_id:
		return {"ok": false, "message": "keine Schneide in der Hand"}
	var goal := hollow_goal(mp)
	var r := AbrasionSystem.engrave(ctx, tl["piece"], mp, dt, float(hc.get("force_n", 60.0)), cr.id, float(tl["s"]), float(tl["factor"]))
	if not r["ok"]:
		return r
	var got := float(mp.lithic.get("hollow_m3", 0.0)) + float(r["v_m3"])
	mp.lithic["hollow_m3"] = got
	if got < goal:
		return {"ok": true, "done": false, "progress": got / goal, "message": "höhlt den Stamm aus"}
	mp.lithic["canoe"] = true
	mp.label = "Einbaum"
	mp.visual_version += 1
	stats["hollowed"] = int(stats["hollowed"]) + 1
	var lr := launch(cr, log_id)
	ctx.publish({"type": "dugout_made", "actor": cr.id, "target": log_id, "position": mp.position, "consequences": {"kg": snappedf(mp.mass_kg, 0.01), "afloat": lr["ok"]}, "visibility_m": 8.0})
	return {"ok": true, "done": true, "progress": 1.0, "message": "Einbaum %.2f m, %.1f kg%s" % [mp.dims_m.x, mp.mass_kg, ", er schwimmt" if lr["ok"] else ""]}


## Mast und Segel setzen (Schot = Schnur), oder ein Kielbrett anbringen.
func rig(cr: Creature, id: int, mast_id: int, cloth_id: int, cord_id: int) -> Dictionary:
	var sc := _c("sail")
	var mast: MaterialPiece = ctx.material_pieces.get(mast_id, null)
	var cloth: MaterialPiece = ctx.material_pieces.get(cloth_id, null)
	var cord: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	if hull(id).is_empty():
		return {"ok": false, "message": "kein Boot"}
	if mast == null or mast.shape != "rod" or mast.assembly_id != 0 or mast.dims_m.x < float(sc.get("mast_min_len_m", 0.8)):
		return {"ok": false, "message": "kein Mast (Stab ab %.1f m)" % float(sc.get("mast_min_len_m", 0.8))}
	if cloth == null or cloth.assembly_id != 0 or not (str(cloth.lithic.get("kind", "")) in ["textile", "mat"] or cloth.material_id == "hide"):
		return {"ok": false, "message": "kein Tuch (gewebt, geflochten oder Haut)"}
	var area := float(cloth.lithic.get("area_m2", cloth.dims_m.x * cloth.dims_m.y))
	if area < float(sc.get("min_area_m2", 0.15)):
		return {"ok": false, "message": "das Tuch ist zu klein (%.2f m²)" % area}
	if cord == null or cord.assembly_id != 0 or str(cord.lithic.get("kind", "")) != "cord":
		return {"ok": false, "message": "keine Schnur für die Schot"}
	var a := _as_assembly(cr, id)
	for e in [[mast, "mast"], [cloth, "segel"], [cord, "schot"]]:
		(e[0] as MaterialPiece).carrier_id = 0
		ConstructionSystem._attach(ctx, a, e[0], str(e[1]), 0.0)
	cloth.lithic["area_m2"] = area
	a.visual_version += 1
	a.add_history(ctx.now(), "Segel gesetzt (%.2f m²)" % area)
	ctx.publish({"type": "sail_rigged", "actor": cr.id if cr != null else 0, "target": a.id, "position": a.position, "consequences": {"assembly": a.id, "area_m2": snappedf(area, 0.001)}, "visibility_m": 10.0})
	return {"ok": true, "id": a.id, "message": "Segel mit %.2f m² gesetzt" % area}


func fit_keel(cr: Creature, id: int, board_id: int, cord_id: int) -> Dictionary:
	var bd: MaterialPiece = ctx.material_pieces.get(board_id, null)
	var cord: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	if hull(id).is_empty() or bd == null or bd.shape != "block" or bd.assembly_id != 0 or bd.dims_m.x * bd.dims_m.z < 0.03:
		return {"ok": false, "message": "kein Brett für einen Kiel (mindestens 300 cm²)"}
	if cord == null or cord.assembly_id != 0:
		return {"ok": false, "message": "keine Schnur"}
	var a := _as_assembly(cr, id)
	ConstructionSystem._attach(ctx, a, bd, "kiel", 0.0)
	ConstructionSystem._attach(ctx, a, cord, "binding", 0.0)
	a.visual_version += 1
	return {"ok": true, "id": a.id, "message": "Kielbrett %.0f cm²" % (bd.dims_m.x * bd.dims_m.z * 1.0e4)}


## Ein Einbaum ist zuerst ein einzelnes Stück; mit Mast oder Kiel wird er zum Verbund (die Nummer des Boots wechselt mit).
func _as_assembly(cr: Creature, id: int) -> Assembly:
	if ctx.assemblies.has(id):
		return ctx.assemblies[id]
	var mp: MaterialPiece = ctx.material_pieces[id]
	var a := _assembly(cr, mp.position, "Einbaum")
	ConstructionSystem._attach(ctx, a, mp, "rumpf", 0.0)
	a.grip_part_id = mp.id
	if boats.has(id):
		var b: Dictionary = boats[id]
		boats.erase(id)
		boats[a.id] = b
		for cid in b["crew"]:
			(ctx.creatures[int(cid)] as Creature).tech["aboard"] = a.id
	return a


# ── Zu Wasser, an Bord ────────────────────────────

## Nächste Wasserstelle, die für den Tiefgang reicht. Boote schieben sich über höchstens launch_reach_m; schwerere liegen fest (Schlitten, 1.12).
func launch(cr: Creature, id: int) -> Dictionary:
	var h := hull(id)
	if h.is_empty():
		return {"ok": false, "message": "kein Boot"}
	if boats.has(id):
		return {"ok": true, "message": "schwimmt schon"}
	var from: Vector3 = ctx.position_of(id)
	var st := BoatPhysics.float_state(h, 0.0, rho_at(from), cfg)
	if not st["ok"]:
		return {"ok": false, "message": str(st["why"])}
	var nav := ctx.nav
	var c0 := nav.world_to_col(from)
	var r := int(ceilf(float(_c("hull").get("launch_reach_m", 3.0)) / nav.cell))
	var best := Vector2i(-1, -1)
	var bd := INF
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := c0 + Vector2i(dx, dz)
			if not nav.in_bounds(q) or nav.water_depth(q) < float(st["draught_m"]) + float(_c("nav").get("clearance_m", 0.03)):
				continue
			var d := Vector2(dx, dz).length() * nav.cell
			if d < bd and d <= float(_c("hull").get("launch_reach_m", 3.0)):
				bd = d
				best = q
	if best.x < 0:
		return {"ok": false, "message": "kein tiefes Wasser in %.0f m Umkreis" % float(_c("hull").get("launch_reach_m", 3.0))}
	var p := nav.col_center(best)
	boats[id] = {"pos": [p.x, p.z], "y": surface_y(p), "heading": 0.0, "v": 0.0, "crew": [], "load": [], "path": [], "i": 0, "by": cr.id if cr != null else 0, "t": ctx.now()}
	_place(id)
	return {"ok": true, "message": "schwimmt"}


## Teile, Ladung und Besatzung an die Lage des Boots binden.
func _place(id: int) -> void:
	var b: Dictionary = boats[id]
	var st := state_of(id)
	var p := Vector3(float(b["pos"][0]), 0.0, float(b["pos"][1]))
	b["y"] = surface_y(p)
	var deck := float(b["y"]) - float(st.get("draught_m", 0.0)) + float(hull(id).get("h", 0.1)) * (0.35 if str(hull(id).get("kind", "")) == "einbaum" else 1.0)
	p.y = float(b["y"]) - float(st.get("draught_m", 0.0))
	if ctx.assemblies.has(id):
		(ctx.assemblies[id] as Assembly).position = p
	for mp in _parts(id):
		(mp as MaterialPiece).position = p
	var f := Vector2(sin(float(b["heading"])), cos(float(b["heading"])))
	var L := float(hull(id).get("l", 1.0))
	var n := (b["crew"] as Array).size()
	for k in n:
		var cr: Creature = ctx.creatures.get(int(b["crew"][k]), null)
		if cr == null:
			continue
		var off := (float(k) + 0.5) / float(n) - 0.5
		cr.position = Vector3(p.x + f.x * off * L * 0.8, deck, p.z + f.y * off * L * 0.8)
		if absf(float(b["v"])) > 0.01:
			cr.heading = float(b["heading"])
	for oid in b["load"]:
		var q := Vector3(p.x, deck, p.z)
		if ctx.material_pieces.has(int(oid)):
			(ctx.material_pieces[int(oid)] as MaterialPiece).position = q
		elif ctx.assemblies.has(int(oid)):
			(ctx.assemblies[int(oid)] as Assembly).position = q
		elif ctx.items.has(int(oid)):
			(ctx.items[int(oid)] as FoodItem).position = q


func can_board(cr: Creature, id: int) -> Dictionary:
	if not boats.has(id):
		return {"ok": false, "message": "das Boot liegt nicht im Wasser"}
	if boat_of(cr) != 0:
		return {"ok": false, "message": "ist schon an Bord"}
	var b: Dictionary = boats[id]
	if ctx.distance_xz(cr.position, pos3(b)) > float(_c("crew").get("board_reach_m", 1.8)):
		return {"ok": false, "message": "das Boot ist zu weit weg"}
	if (b["crew"] as Array).size() >= seats(id):
		return {"ok": false, "message": "kein Platz mehr an Bord"}
	var st := state_of(id, cr.mass_kg + (ConstructionSystem.mass_of(ctx, cr.held_object_id) if cr.held_object_id != 0 else 0.0))
	if not st["ok"]:
		return {"ok": false, "message": "trägt %d Wesen nicht (%s)" % [(b["crew"] as Array).size() + 1, str(st["why"])]}
	return {"ok": true, "message": ""}


func board(cr: Creature, id: int) -> Dictionary:
	var r := can_board(cr, id)
	if not r["ok"]:
		return r
	Locomotion.stop(cr)
	(boats[id]["crew"] as Array).append(cr.id)
	cr.tech["aboard"] = id
	_place(id)
	ctx.publish({"type": "boat_boarded", "actor": cr.id, "target": id, "position": cr.position, "consequences": {"crew": (boats[id]["crew"] as Array).size()}, "visibility_m": 10.0})
	return {"ok": true, "message": "ist an Bord"}


## Von Bord: nur, wo in Reichweite begehbarer Boden ist.
func leave(cr: Creature) -> Dictionary:
	var id := boat_of(cr)
	if id == 0 or not boats.has(id):
		cr.tech.erase("aboard")
		return {"ok": true, "message": "war nicht an Bord"}
	var c := _land_near(pos3(boats[id]), float(_c("crew").get("board_reach_m", 1.8)))
	if c.x < 0:
		return {"ok": false, "message": "kein Land in Reichweite"}
	(boats[id]["crew"] as Array).erase(cr.id)
	cr.tech.erase("aboard")
	cr.position = ctx.nav.col_center(c)
	_place(id)
	ctx.publish({"type": "boat_left", "actor": cr.id, "target": id, "position": cr.position, "consequences": {}, "visibility_m": 10.0})
	return {"ok": true, "message": "geht an Land"}


func _land_near(p: Vector3, r: float) -> Vector2i:
	var nav := ctx.nav
	var c0 := nav.world_to_col(p)
	var n := int(ceilf(r / nav.cell))
	var best := Vector2i(-1, -1)
	var bd := INF
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var q := c0 + Vector2i(dx, dz)
			var d := Vector2(dx, dz).length() * nav.cell
			if d <= r and d < bd and nav.in_bounds(q) and nav.is_walkable(q):
				bd = d
				best = q
	return best


## Gehaltenes Stück oder getragene Portion an Bord legen bzw. von Bord nehmen.
func stow(cr: Creature, id: int) -> Dictionary:
	if not boats.has(id) or (boat_of(cr) != id and ctx.distance_xz(cr.position, pos3(boats[id])) > float(_c("crew").get("board_reach_m", 1.8))):
		return {"ok": false, "message": "das Boot ist nicht in Reichweite"}
	var oid := cr.held_object_id if cr.held_object_id != 0 else cr.carried_item_id
	if oid == 0:
		return {"ok": false, "message": "nichts zum Verladen in der Hand"}
	var kg := ConstructionSystem.mass_of(ctx, oid) if cr.held_object_id != 0 else float((ctx.items[oid] as FoodItem).mass_kg)
	var plus := 0.0 if boat_of(cr) == id else kg
	if not state_of(id, plus)["ok"]:
		return {"ok": false, "message": "das Boot trägt das nicht mehr"}
	if cr.held_object_id != 0:
		ToolUseSystem.release_at(ctx, cr, pos3(boats[id]), "verladen")
	else:
		var it: FoodItem = ctx.items[oid]
		it.carrier_id = 0
		cr.carried_item_id = 0
	if not oid in boats[id]["load"]:
		(boats[id]["load"] as Array).append(oid)
	_place(id)
	return {"ok": true, "message": "verladen (%.1f kg)" % kg}


func unload(id: int, oid: int, to: Vector3) -> bool:
	if not boats.has(id) or not oid in boats[id]["load"]:
		return false
	(boats[id]["load"] as Array).erase(oid)
	if ctx.material_pieces.has(oid):
		(ctx.material_pieces[oid] as MaterialPiece).position = to
	elif ctx.assemblies.has(oid):
		(ctx.assemblies[oid] as Assembly).position = to
	elif ctx.items.has(oid):
		(ctx.items[oid] as FoodItem).position = to
	ConstructionSystem.sync_positions(ctx)
	return true


# ── Fahren ────────────────────────────────────────

## Aus dem Göttermenü (Boot oder Stück)?
func gifted(id: int) -> bool:
	var asm: Assembly = ctx.assemblies.get(id, null)
	var mp: MaterialPiece = ctx.material_pieces.get(id, null)
	return (asm != null and asm.origin.begins_with("eingriff:")) or (mp != null and mp.origin.begins_with("eingriff:"))


## Flach und breit genug für ein Paddelblatt?
func _is_blade(mp: MaterialPiece) -> bool:
	return mp.material_id in ["wood", "bone"] and minf(mp.dims_m.y, mp.dims_m.z) < 0.05 and maxf(mp.dims_m.y, mp.dims_m.z) >= float(_c("paddle").get("blade_min_w_m", 0.07))


## Paddelblatt in der Hand (0 = keines).
func blade_in_hand(cr: Creature) -> int:
	for p in (_parts(cr.held_object_id) if cr.held_object_id != 0 else []):
		if _is_blade(p):
			return (p as MaterialPiece).id
	return 0


## Leistung und Wirkungsgrad eines Wesens am Paddel (Blatt), an der Stange (flaches Wasser) oder mit den Händen.
func paddle_power(cr: Creature, depth: float) -> float:
	var pc := _c("paddle")
	var eff := float(pc.get("eff_hand", 0.1))
	for p in (_parts(cr.held_object_id) if cr.held_object_id != 0 else []):
		var mp := p as MaterialPiece
		if _is_blade(mp):
			eff = maxf(eff, float(pc.get("eff_blade", 0.45)))
		elif mp.shape == "rod" and mp.dims_m.x >= float(pc.get("pole_min_len_m", 1.0)) and depth <= float(pc.get("pole_depth_m", 1.0)):
			eff = maxf(eff, float(pc.get("eff_pole", 0.55)))
	return float(pc.get("w_per_kg", 1.8)) * cr.mass_kg * clampf(float(cr.caps.get("grasp", 1.0)), 0.0, 1.0) * eff


## Fahrt über Grund [m/s] in Richtung dir (Einheitsvektor) beim Wind des Wetters. Paddel und Segel zugleich: Leistungen addieren sich.
func speed_to(id: int, dir: Vector2, paddlers: Array) -> Dictionary:
	var b: Dictionary = boats[id]
	var c := ctx.nav.world_to_col(pos3(b))
	return speed_with(id, dir, paddlers, wind_from(), wind_m_s(), ctx.nav.water_depth(c) if ctx.nav.in_bounds(c) else 50.0)


## Dieselbe Rechnung für beliebigen Wind (Überfahrt auf offener See, Alpha 1.17 W6).
func speed_with(id: int, dir: Vector2, paddlers: Array, p_wind_from: Vector2, wind: float, depth: float) -> Dictionary:
	var h := hull(id)
	var st := state_of(id)
	if h.is_empty() or not st["ok"]:
		return {"v": 0.0, "by": "", "why": str(st.get("why", "kein Boot"))}
	var rho := rho_at(pos3(boats[id]))
	var k := BoatPhysics.drag_k(h, float(st["draught_m"]), rho, cfg)
	var pw := 0.0
	for cr in paddlers:
		pw += paddle_power(cr, depth)
	var v := BoatPhysics.paddle_speed(pw, k)
	var by := "paddel" if pw > 0.0 else ""
	if float(h.get("sail_m2", 0.0)) > 0.0 and wind > 0.3:
		var g := absf(dir.angle_to(p_wind_from))
		var vs := BoatPhysics.course_speed(h, float(st["draught_m"]), float(h["sail_m2"]), float(h["keel_m2"]), wind, g, rho, cfg)
		if vs > 0.0:
			var both := pow(pow(vs, 3.0) + pow(v, 3.0), 1.0 / 3.0)
			by = "segel" if vs >= v else "paddel und segel"
			v = both
	return {"v": v, "by": by, "why": ""}


func paddlers_of(id: int) -> Array:
	var out: Array = []
	for cid in boats[id]["crew"]:
		var cr: Creature = ctx.creatures.get(int(cid), null)
		if cr != null and cr.alive:
			out.append(cr)
	return out


## Ein Zeitschritt Fahrt entlang des Wegs. Rückgabe {"ok", "arrived", "moved_m", "message"}.
func sail_step(id: int, dt: float) -> Dictionary:
	var b: Dictionary = boats.get(id, {})
	if b.is_empty():
		return {"ok": false, "message": "das Boot ist weg"}
	var st := state_of(id)
	if not st["ok"]:
		swamp(id, str(st["why"]))
		return {"ok": false, "message": str(st["why"])}
	var path: Array = b["path"]
	if int(b["i"]) >= path.size():
		b["v"] = 0.0
		return {"ok": true, "arrived": true, "moved_m": 0.0, "message": "angekommen"}
	var tgt := Vector2(float(path[int(b["i"])][0]), float(path[int(b["i"])][1]))
	var p := Vector2(float(b["pos"][0]), float(b["pos"][1]))
	var to := tgt - p
	if to.length() < 0.3:
		b["i"] = int(b["i"]) + 1
		return {"ok": true, "arrived": int(b["i"]) >= path.size(), "moved_m": 0.0, "message": ""}
	var dir := to.normalized()
	var sp := speed_to(id, dir, paddlers_of(id))
	var h := hull(id)
	var m := float(h["kg"]) + load_kg(b)
	# Anlauf: die Fahrt nähert sich dem Gleichgewicht mit der Zeitkonstante m / (2·K·v)
	var kk := BoatPhysics.drag_k(h, float(st["draught_m"]), rho_at(pos3(b)), cfg)
	var tau := m / maxf(1e-6, 2.0 * kk * maxf(0.1, float(sp["v"])))
	b["v"] = float(b["v"]) + (float(sp["v"]) - float(b["v"])) * clampf(dt / maxf(dt, tau), 0.0, 1.0)
	var step := minf(float(b["v"]) * dt, to.length())
	var q := p + dir * step
	var col := ctx.nav.world_to_col(Vector3(q.x, 0, q.y))
	if ctx.nav.in_bounds(col) and ctx.nav.water_depth(col) < float(st["draught_m"]):
		b["v"] = 0.0
		return {"ok": false, "message": "läuft auf Grund"}
	b["pos"] = [q.x, q.y]
	b["heading"] = atan2(dir.x, dir.y)
	stats["distance_m"] = float(stats["distance_m"]) + step
	_place(id)
	return {"ok": true, "arrived": false, "moved_m": step, "message": str(sp["by"])}


## Das Boot läuft voll: Besatzung kommt an das nächste Ufer (sie wäre sonst verloren – kein Wesen schwimmt), Ladung treibt ab (bleibt liegen).
func swamp(id: int, why: String) -> void:
	if not boats.has(id):
		return
	var b: Dictionary = boats[id]
	var p := pos3(b)
	for cid in (b["crew"] as Array).duplicate():
		var cr: Creature = ctx.creatures.get(int(cid), null)
		if cr == null:
			continue
		cr.tech.erase("aboard")
		var c := _land_near(p, 60.0)
		if c.x >= 0:
			cr.position = ctx.nav.col_center(c)
	stats["swamped"] = int(stats["swamped"]) + 1
	boats.erase(id)
	ctx.publish({"type": "boat_swamped", "actor": 0, "target": id, "position": p, "consequences": {"why": why}, "visibility_m": 20.0}, "warning")


# ── Wasserwege ────────────────────────────────────

func _deep(gc: Vector2i, per: int, need: float) -> bool:
	var nav := ctx.nav
	for o in [Vector2i(0, 0), Vector2i(per - 1, 0), Vector2i(0, per - 1), Vector2i(per - 1, per - 1), Vector2i(per / 2, per / 2)]:
		var q := Vector2i(gc.x * per + o.x, gc.y * per + o.y)
		if not nav.in_bounds(q) or nav.water_depth(q) < need:
			return false
	return true


## Ist das Wasser auf der geraden Strecke überall tief genug?
func line_deep(a: Vector2, b: Vector2, need: float) -> bool:
	var nav := ctx.nav
	var n := maxi(1, int(ceilf(a.distance_to(b) / (nav.cell * 0.5))))
	for i in range(0, n + 1):
		var q := a.lerp(b, float(i) / float(n))
		var c := nav.world_to_col(Vector3(q.x, 0, q.y))
		if not nav.in_bounds(c) or nav.water_depth(c) < need:
			return false
	return true


## Nächste Stelle mit genug Tiefe höchstens r m um p (die Stelle, an der ein Boot dort anlegt). (−1, −1) = keine.
func mooring(p: Vector3, need: float, r: float) -> Vector2i:
	var nav := ctx.nav
	var c0 := nav.world_to_col(p)
	var n := int(ceilf(r / nav.cell))
	var best := Vector2i(-1, -1)
	var bd := INF
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var d := Vector2(dx, dz).length() * nav.cell
			var q := c0 + Vector2i(dx, dz)
			if d <= r and d < bd and nav.in_bounds(q) and nav.water_depth(q) >= need:
				bd = d
				best = q
	return best


## Rasterfeld, das von p aus gerade erreichbar ist (−1 = keines).
func _anchor(p: Vector2, per: int, need: float, gw: int, gh: int) -> int:
	var m := float(per) * ctx.nav.cell
	var g0 := Vector2i(int(p.x / m), int(p.y / m))
	var best := -1
	var bd := INF
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var g := g0 + Vector2i(dx, dz)
			if g.x < 0 or g.y < 0 or g.x >= gw or g.y >= gh or not _deep(g, per, need):
				continue
			var c := Vector2((float(g.x) + 0.5) * m, (float(g.y) + 0.5) * m)
			var d := c.distance_to(p)
			if d < bd and line_deep(p, c, need):
				bd = d
				best = g.x + g.y * gw
	return best


## Wasserweg (A* auf einem Raster von 1 m, über 60 m Entfernung 2 m). to = Ziel, auch an Land: das Boot fährt an die nächste Stelle, die tief
## genug ist (moor_m Umkreis). Rückgabe {"ok", "path": [[x, z], …], "length_m", "end": [x, z]}.
func find_path(id: int, to: Vector3) -> Dictionary:
	var b: Dictionary = boats.get(id, {})
	if b.is_empty():
		return {"ok": false, "message": "das Boot liegt nicht im Wasser"}
	var nc := _c("nav")
	var nav := ctx.nav
	var need := float(state_of(id).get("draught_m", 0.1)) + float(nc.get("clearance_m", 0.03))
	var p := Vector2(float(b["pos"][0]), float(b["pos"][1]))
	var mc := mooring(to, need, float(nc.get("moor_m", 4.0)))
	if mc.x < 0:
		return {"ok": false, "message": "kein Wasserweg dorthin"}
	var mp := nav.col_center(mc)
	var e := Vector2(mp.x, mp.z)
	if line_deep(p, e, need):
		return {"ok": true, "path": [[e.x, e.y]], "length_m": p.distance_to(e), "end": [e.x, e.y]}
	var per := maxi(1, int(roundf(float(nc.get("grid_m", 1.0)) / nav.cell))) * (2 if p.distance_to(e) > float(nc.get("far_m", 60.0)) else 1)
	var gw := nav.w / per
	var gh := nav.d / per
	var m := float(per) * nav.cell
	var s := _anchor(p, per, need, gw, gh)
	var t := _anchor(e, per, need, gw, gh)
	if s < 0 or t < 0:
		return {"ok": false, "message": "kein Wasserweg dorthin"}
	var tc := Vector2i(t % gw, t / gw)
	var heap: Array = [[0.0, s]]
	var g := {s: 0.0}
	var from := {}
	var done := {}
	while not heap.is_empty() and done.size() < int(nc.get("max_nodes", 40000)):
		var cur: int = _heap_pop(heap)
		if done.has(cur):
			continue
		done[cur] = true
		if cur == t:
			break
		var cc := Vector2i(cur % gw, cur / gw)
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var q: Vector2i = cc + o
			if q.x < 0 or q.y < 0 or q.x >= gw or q.y >= gh:
				continue
			var qi := q.x + q.y * gw
			if done.has(qi) or not _deep(q, per, need):
				continue
			if o.x != 0 and o.y != 0 and (not _deep(cc + Vector2i(o.x, 0), per, need) or not _deep(cc + Vector2i(0, o.y), per, need)):
				continue
			var ng: float = float(g[cur]) + Vector2(o).length()
			if ng < float(g.get(qi, INF)):
				g[qi] = ng
				from[qi] = cur
				_heap_push(heap, [ng + Vector2(q - tc).length(), qi])
	if not done.has(t):
		return {"ok": false, "message": "kein Wasserweg dorthin"}
	var pts: Array = [e]
	var w := t
	while from.has(w):
		pts.push_front(Vector2((float(w % gw) + 0.5) * m, (float(w / gw) + 0.5) * m))
		w = from[w]
	pts.push_front(Vector2((float(s % gw) + 0.5) * m, (float(s / gw) + 0.5) * m))
	# Abkürzen: so weit geradeaus wie möglich
	var out: Array = []
	var at := p
	var length := 0.0
	var i := 0
	while i < pts.size():
		var k := mini(pts.size() - 1, i + 24)
		while k > i and not line_deep(at, pts[k], need):
			k -= 1
		length += at.distance_to(pts[k])
		at = pts[k]
		out.append([at.x, at.y])
		i = k + 1
	return {"ok": true, "path": out, "length_m": length, "end": [e.x, e.y]}


static func _heap_push(h: Array, e: Array) -> void:
	h.append(e)
	var i := h.size() - 1
	while i > 0:
		var pi := (i - 1) / 2
		if float(h[pi][0]) <= float(h[i][0]):
			break
		var t = h[pi]
		h[pi] = h[i]
		h[i] = t
		i = pi


static func _heap_pop(h: Array) -> int:
	var top: int = h[0][1]
	var last = h.pop_back()
	if h.is_empty():
		return top
	h[0] = last
	var i := 0
	while true:
		var l := i * 2 + 1
		if l >= h.size():
			break
		if l + 1 < h.size() and float(h[l + 1][0]) < float(h[l][0]):
			l += 1
		if float(h[i][0]) <= float(h[l][0]):
			break
		var t = h[l]
		h[l] = h[i]
		h[i] = t
		i = l
	return top


## Boot, in dem ein Gegenstand als Ladung liegt (0 = in keinem).
func load_of(oid: int) -> int:
	for id in boats:
		if oid in (boats[id]["load"] as Array):
			return int(id)
	return 0


## Ladung, die jemand herausgenommen hat oder die es nicht mehr gibt (gegessen, verdorben), gehört nicht mehr zum Boot.
func _prune(b: Dictionary) -> void:
	for oid in (b["load"] as Array).duplicate():
		var o := int(oid)
		var there: bool = ctx.items.has(o) and (ctx.items[o] as FoodItem).carrier_id == 0 or ConstructionSystem.is_object(ctx, o) and ConstructionSystem.carrier_of(ctx, o) == 0
		if not there:
			(b["load"] as Array).erase(oid)


# ── Takt, Speichern, Prüfung ──────────────────────

func tick(_dt: float) -> void:
	for id in boats.keys():
		if hull(int(id)).is_empty():
			swamp(int(id), "das Boot ist auseinandergegangen")
			continue
		var b: Dictionary = boats[id]
		_prune(b)
		for cid in (b["crew"] as Array).duplicate():
			var cr: Creature = ctx.creatures.get(int(cid), null)
			if cr == null or not cr.alive:
				(b["crew"] as Array).erase(cid)
		# der Wasserspiegel trägt das Boot (Gezeiten, Regen)
		var y := surface_y(pos3(b))
		if absf(y - float(b["y"])) > 0.005:
			_place(int(id))


func audit() -> Array:
	var out: Array = []
	for id in boats:
		var b: Dictionary = boats[id]
		if hull(int(id)).is_empty():
			out.append("Boot #%d hat keinen Rumpf" % int(id))
		for cid in b["crew"]:
			var cr: Creature = ctx.creatures.get(int(cid), null)
			if cr == null or int(cr.tech.get("aboard", 0)) != int(id):
				out.append("Boot #%d: Wesen #%d ist nicht an Bord" % [int(id), int(cid)])
		var seen := {}
		for oid in b["load"]:
			if seen.has(int(oid)):
				out.append("Boot #%d: Ladung #%d steht doppelt" % [int(id), int(oid)])
			seen[int(oid)] = true
	for cid in ctx.creatures:
		var a := int((ctx.creatures[cid] as Creature).tech.get("aboard", 0)) if not (ctx.creatures[cid] as Creature).tech.is_empty() else 0
		if a != 0 and (not boats.has(a) or not int(cid) in boats[a]["crew"]):
			out.append("Wesen #%d meint, auf Boot #%d zu sein" % [int(cid), a])
	return out


func to_dict() -> Dictionary:
	var bs := {}
	for id in SaveManager.sorted_keys(boats):
		bs[str(int(id))] = (boats[id] as Dictionary).duplicate(true)
	return {"boats": bs, "stats": stats.duplicate()}


func from_dict(d: Dictionary) -> void:
	boats.clear()
	for k in d.get("boats", {}):
		var b: Dictionary = (d["boats"][k] as Dictionary).duplicate(true)
		b["crew"] = (b["crew"] as Array).map(func(v): return int(v))
		b["load"] = (b["load"] as Array).map(func(v): return int(v))
		b["i"] = int(b["i"])
		b["by"] = int(b["by"])
		boats[int(k)] = b
	for k in d.get("stats", {}):
		stats[k] = float(d["stats"][k]) if k == "distance_m" else int(d["stats"][k])
