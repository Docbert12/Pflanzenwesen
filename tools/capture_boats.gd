extends SceneTree
## Alpha 1.17: Bild der Boote aus der Spielszene. GESTELLT für das Bild: Stämme, Schnur, Tuch und Wesen sind hingelegt; gebaut, ausgehöhlt,
## besegelt und bestiegen wird mit dem Bootssystem des Spiels (Tiefgang, Lage und Formen sind echt).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_boats.gd -- <bild.png> [karte]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": a[1] if a.size() > 1 else "insel", "start_population": 3}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture.json"
	root.add_child(lw)
	RenderingServer.render_loop_enabled = false
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	var ctx := lw.life.ctx
	var bs: BoatSystem = ctx.boats
	var nav := ctx.nav
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for id in ids:
		(ctx.creatures[id] as Creature).behavior_enabled = false
	# flaches Ufer mit offenem Wasser davor, möglichst nah am Startplatz
	var c0 := nav.world_to_col((ctx.creatures[ids[0]] as Creature).position)
	var best := {}
	var bv := INF
	for z in range(6, nav.d - 6, 2):
		for x in range(6, nav.w - 6, 2):
			var c := Vector2i(x, z)
			if not nav.is_walkable(c) or nav.water_depth(c) > 0.0:
				continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var ok := true
				var sd := Vector2i(-o.y, o.x)
				for k in [5, 9, 14, 20, 26]:
					for w in [-9, -5, 0, 5, 9]:
						var q: Vector2i = c + o * int(k) + sd * int(w)
						if not nav.in_bounds(q) or nav.water_depth(q) < 0.25:
							ok = false
					if not ok:
						break
				for k2 in [-2, -5, -8]:
					for w2 in [-4, 0, 4]:
						var q2: Vector2i = c + o * int(k2) + sd * int(w2)
						if not ok or not nav.in_bounds(q2) or not nav.is_walkable(q2) or absf(nav.ground_y(q2) - nav.ground_y(c)) > 1.1:
							ok = false
				if ok:
					var v := Vector2(c - c0).length()
					if v < bv:
						bv = v
						best = {"c": c, "o": o}
	if best.is_empty():
		print("KEIN UFER")
		quit(1)
		return
	var land := nav.col_center(best["c"])
	var d := Vector2(best["o"])
	var side := Vector2(-d.y, d.x)
	var at := func(out: float, along: float) -> Vector3:
		var p := Vector3(land.x + d.x * out + side.x * along, 0, land.z + d.y * out + side.y * along)
		var c := nav.world_to_col(p)
		p.y = nav.ground_y(c)
		return p
	var mk := func(mat: String, shape: String, dims: Vector3, pos: Vector3, label: String) -> MaterialPiece:
		return ConstructionSystem.new_piece(ctx, mat, shape, dims, 293.15, pos, "bild", label, true)["piece"]
	print("UFER ", best, " Abstand ", bv * nav.cell)
	var cr: Creature = ctx.creatures[ids[0]]
	var cr2: Creature = ctx.creatures[ids[1]]
	var cr3: Creature = ctx.creatures[ids[2]]
	var beach: Vector3 = at.call(0.0, 0.0)
	# Floß mit Segel
	cr.position = beach
	var logs: Array = []
	for i in 7:
		logs.append(mk.call("wood", "rod", Vector3(1.9, 0.15, 0.15), beach, "Stamm").id)
	var fib: MaterialPiece = mk.call("plant_fiber", "bundle", Vector3(0.7, 0.18, 0.18), beach, "Fasern")
	var rb := bs.build_raft(cr, logs, [fib.id])
	print("FLOSS ", rb)
	var rid := int(rb["id"])
	if not bs.boats.has(rid):
		var w0: Vector3 = at.call(4.0, 0.0)
		(ctx.assemblies[rid] as Assembly).position = w0
		print("  zu Wasser: ", bs.launch(cr, rid))
	var mast: MaterialPiece = mk.call("wood", "rod", Vector3(1.7, 0.045, 0.045), beach, "Mast")
	var cloth: MaterialPiece = mk.call("plant_fiber", "mat", Vector3(1.4, 1.0, 0.004), beach, "Matte")
	cloth.lithic = {"kind": "mat", "area_m2": 1.4}
	var cord: MaterialPiece = mk.call("plant_fiber", "cord", Vector3(3.0, 0.008, 0.008), beach, "Schnur")
	cord.lithic = {"kind": "cord", "eff": 0.7}
	print("SEGEL ", bs.rig(cr, rid, mast.id, cloth.id, cord.id))
	# Einbaum
	var trunk: MaterialPiece = mk.call("wood", "rod", Vector3(1.9, 0.3, 0.3), beach, "Stamm")
	var axe: MaterialPiece = mk.call("flint", "block", Vector3(0.12, 0.04, 0.08), beach, "Faustkeil")
	axe.lithic = {"kind": "core_tool", "edges": [{"name": "links", "len_m": 0.1, "angle_deg": 50.0, "retouch": 6, "faces": ["A", "B"]}], "tip_deg": 45.0}
	cr2.position = beach
	cr2.held_object_id = axe.id
	ConstructionSystem.set_carrier(ctx, axe.id, cr2.id)
	var n := 0
	var h := {"ok": true, "done": false}
	while h["ok"] and not h.get("done", false) and n < 3000:
		h = bs.hollow_step(cr2, trunk.id, 10.0)
		n += 1
		axe.lithic["edges"][0]["angle_deg"] = 50.0
	print("EINBAUM ", h, " nach ", n * 10, " s Arbeit")
	ConstructionSystem.set_carrier(ctx, axe.id, 0)
	cr2.held_object_id = 0
	axe.position = at.call(-0.6, 1.2)
	if not bs.boats.has(trunk.id):
		trunk.position = at.call(4.0, 0.0)
		print("  zu Wasser: ", bs.launch(cr2, trunk.id))
	# hinaus aufs Wasser
	var put := func(id: int, who: Creature, out: float, along: float, head: float) -> void:
		var land_c := bs._land_near(bs.pos3(bs.boats[id]), 1.8)
		who.position = nav.col_center(land_c) if land_c.x >= 0 else bs.pos3(bs.boats[id])
		print("  an Bord: ", bs.board(who, id))
		var p: Vector3 = at.call(out, along)
		bs.boats[id]["pos"] = [p.x, p.z]
		bs.boats[id]["heading"] = head
		bs._place(id)
	var hd := atan2(d.x, d.y)
	put.call(rid, cr, 5.6, -1.9, hd + 0.7)
	put.call(trunk.id, cr2, 3.9, 1.6, hd - 1.0)
	cr.heading = hd + 0.7
	cr2.heading = hd - 1.0
	var pad: MaterialPiece = mk.call("wood", "block", Vector3(0.7, 0.02, 0.11), beach, "Paddel")
	cr2.held_object_id = pad.id
	ConstructionSystem.set_carrier(ctx, pad.id, cr2.id)
	# am Strand: Treibholz und Fasern für das nächste Floß
	for i in 4:
		mk.call("wood", "rod", Vector3(1.5, 0.12, 0.12), at.call(-0.9 - 0.32 * i, -0.4 + 0.12 * i), "Treibholz")
	mk.call("plant_fiber", "bundle", Vector3(0.4, 0.12, 0.12), at.call(-1.1, 1.0), "Fasern")
	cr3.position = at.call(-0.9, 1.7)
	cr3.heading = hd
	for id4 in ids.slice(3):
		(ctx.creatures[id4] as Creature).position = at.call(-9.0, 0.0)
	print("ZUSTAND Floß ", bs.state_of(rid), " Einbaum ", bs.state_of(trunk.id), " Prüfung ", bs.audit())
	ctx.rebuild_spatial_hash()
	var cam := lw.camera
	cam.target = at.call(2.9, 0.0) + Vector3(0, 0.5, 0)
	cam.target.y = nav.ground_y(best["c"]) + 0.35
	cam.distance = 6.6
	cam.yaw = atan2(-d.x, -d.y) + 0.55
	cam.pitch = -0.46
	cam._apply()
	for i in 40:
		lw._process(0.05)
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	for l3 in lw.find_children("*", "Label3D", true, false):
		(l3 as Label3D).visible = false
	for i in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(a[0])
	print("FERTIG")
	quit()
