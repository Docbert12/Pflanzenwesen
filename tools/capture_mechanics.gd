extends SceneTree
## Alpha 1.18: Bild der Mechanik aus der Spielszene. GESTELLT für das Bild: Teile, Tier und Wesen sind hingelegt; Karren, Rampe und Gespann entstehen
## mit dem Mechaniksystem des Spiels (Kräfte, Lage und Formen sind echt).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_mechanics.gd -- <bild.png> [karren] [karte]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": a[2] if a.size() > 2 else "insel", "start_population": 3}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture.json"
	root.add_child(lw)
	RenderingServer.render_loop_enabled = false
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	var ctx := lw.life.ctx
	var ms: MechanicsSystem = ctx.mechanics
	var nav := ctx.nav
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for id in ids:
		(ctx.creatures[id] as Creature).behavior_enabled = false
		ctx.executor.cancel(int(id), "bild", "Bild")
	# eine Stelle mit genau einer Stufe: 14 Spalten eben, dann eine Zelle höher und wieder eben
	var c0 := nav.world_to_col((ctx.creatures[ids[0]] as Creature).position)
	var best := Vector2i(-1, -1)
	var bv := INF
	for z in range(6, nav.d - 6, 2):
		for x in range(16, nav.w - 14, 2):
			var g := nav.ground[x + nav.w * z]
			var off := 0
			for dz in range(-3, 4):
				for k in range(-12, 9):
					var q := Vector2i(x + k, z + dz)
					if not nav.is_walkable(q) or nav.water_depth(q) > 0.0:
						off += 50
					else:
						off += absi(nav.ground[q.x + nav.w * q.y] - g - (1 if k >= 0 else 0))
				if off > 60:
					break
			var v := float(off) + Vector2(Vector2i(x, z) - c0).length() * 0.05
			if off <= 60 and v < bv:
				bv = v
				best = Vector2i(x, z)
	if best.x >= 0:          # die wenigen Unebenheiten dieses Streifens glätten (gestellt)
		var g1 := nav.ground[best.x + nav.w * best.y]
		for dz in range(-3, 4):
			for k in range(-12, 9):
				var q := best + Vector2i(k, dz)
				var want := g1 + (1 if k >= 0 else 0)
				var t := ctx.world.data.get_cell(q.x, nav.ground[q.x + nav.w * q.y] - 1, q.y)
				for y in range(mini(want, nav.ground[q.x + nav.w * q.y]) - 1, maxi(want, nav.ground[q.x + nav.w * q.y]) + 1):
					ctx.world.set_voxel(Vector3i(q.x, y, q.y), t if y < want else 0)
					nav.on_terrain_changed(Vector3i(q.x, y, q.y))
	if best.x < 0:
		print("KEINE STUFE")
		quit(1)
		return
	var low := best + Vector2i(-1, 0)
	var at := func(dx: float, dz: float) -> Vector3:
		var p := nav.col_center(best) + Vector3(dx, 0, dz)
		p.y = nav.ground_y(nav.world_to_col(p))
		return p
	var mk := func(mat: String, shape: String, dims: Vector3, pos: Vector3, label: String) -> MaterialPiece:
		return ConstructionSystem.new_piece(ctx, mat, shape, dims, 293.15, pos, "bild", label, true)["piece"]
	print("STUFE ", best, " Abstand ", bv * nav.cell)
	var cr: Creature = ctx.creatures[ids[0]]
	var cr2: Creature = ctx.creatures[ids[1]]
	var cr3: Creature = ctx.creatures[ids[2]]
	var cart := func(p: Vector3, d: float) -> int:
		var ws: Array = []
		for k in 2:
			var w: MaterialPiece = mk.call("wood", "rod", Vector3(0.06, d, d), p, "Rad")
			w.lithic = {"kind": "worked", "bore_m": 0.044, "holes": 1}
			ws.append(w.id)
		var ax: MaterialPiece = mk.call("wood", "rod", Vector3(0.62, 0.04, 0.04), p, "Stab")
		var p1: MaterialPiece = mk.call("wood", "rod", Vector3(1.45, 0.035, 0.035), p, "Stab")
		var p2: MaterialPiece = mk.call("wood", "rod", Vector3(1.45, 0.035, 0.035), p, "Stab")
		var cd: MaterialPiece = mk.call("plant_fiber", "bundle", Vector3(0.5, 0.1, 0.1), p, "Fasern")
		var r := ms.build_cart(cr, ws, [ax.id], [p1.id, p2.id], [cd.id])
		print("KARREN ", r)
		var id := int(r["id"])
		ms.carts[id]["pos"] = [p.x, p.z]
		ms.carts[id]["y"] = p.y
		return id
	# Karren 1: ein Wesen zieht ihn über die Rampe
	var r1: MaterialPiece = mk.call("wood", "rod", Vector3(1.9, 0.07, 0.07), at.call(-1.0, 0.0), "Stab")
	var r2: MaterialPiece = mk.call("wood", "rod", Vector3(1.9, 0.07, 0.07), at.call(-1.0, 0.0), "Stab")
	cr.position = at.call(-1.0, 0.0)
	print("RAMPE ", ms.place_ramp(cr, [r1.id, r2.id], low, best))
	var id1: int = cart.call(at.call(-1.8, 0.0), 0.28)
	(ms.carts[id1]["load"] as Array).append((mk.call("stone", "block", Vector3(0.16, 0.14, 0.15), at.call(-1.8, 0), "Stein") as MaterialPiece).id)
	cr.position = at.call(-0.9, 0.0)
	print("GESPANN ", ms.hitch(cr, id1))
	ctx.exploration = null          # gestellt: das Wesen kennt die Gegend
	print("WEG ", (ctx.executor.request(cr.id, "move_to", 0, at.call(3.0, 0.0), {"arrive_radius_m": 0.3, "timeout_s": 200.0})["result"] as ActionResult).message)
	var n := 0
	while n < 3000 and float(ms.carts[id1]["y"]) < nav.ground_y(low) + 0.27:
		lw.life.step(1.0 / 60.0)
		n += 1
	print("WESEN ", cr.position, " Faktor ", cr.pull_factor, " Ergebnis ", cr.last_result, " läuft ", ctx.executor.running.has(cr.id), " zieht ", cr.pull_id)
	print("NACH ", n / 60, " s: Karren ", ms.carts[id1]["pos"], " Neigung ", ms.carts[id1]["pitch"], " Kraft ", ms.force_n(id1, float(ms.carts[id1]["pitch"])), " N, Zugkraft ", ms.pull_of(cr.id))
	ctx.executor.cancel(cr.id, "bild", "Bild")
	# Karren 2: ein Tier mit Geschirr, beladen mit Holz und Steinen, ein Wesen führt es
	ctx.animals_sys.enabled = true
	var an: Animal = ctx.animals_sys.make_animal("grasfresser", 1, 1.0, {"size_factor": 1.0, "speed_factor": 1.0}, at.call(-2.7, -1.0), "f", 777, 1.0)
	an.behavior_enabled = false
	var id2: int = cart.call(at.call(-4.2, -1.0), 0.32)
	for k in 3:
		(ms.carts[id2]["load"] as Array).append((mk.call("stone", "block", Vector3(0.16, 0.14, 0.15), at.call(-4.2, -1.0), "Stein") as MaterialPiece).id)
	(ms.carts[id2]["load"] as Array).append((mk.call("copper", "ingot", Vector3(0.12, 0.05, 0.06), at.call(-4.2, -1.0), "Barren") as MaterialPiece).id)
	var hides: Array = []
	for k in 2:
		var hd: MaterialPiece = mk.call("hide", "mat", Vector3(0.5, 0.4, 0.004), at.call(-2.7, -1.0), "Haut")
		hd.lithic = {"kind": "tierisch", "part": "hide", "raw": false, "clean": true}
		hides.append(hd.id)
	var gc: MaterialPiece = mk.call("sinew", "bundle", Vector3(0.3, 0.01, 0.01), at.call(-2.7, -1.0), "Schnur")
	gc.lithic = {"kind": "cord", "length_m": 2.0, "break_n": 900.0}
	var gr := PackAnimal.build_gear(ctx, cr2.id, hides, gc.id, true)
	for k in 200:
		AnimalRelation.positive(ctx, an, cr2.id, "feed", 1.0)
	AnimalRelation.rel(an, cr2.id)["follow"] = 0.8
	cr2.position = at.call(-3.4, -0.6)
	ToolUseSystem.hold(ctx, cr2, int(gr["id"]), "two")
	an.position = at.call(-3.1, -1.0)
	print("GESCHIRR ", PackAnimal.attach(ctx, cr2, an))
	print("TIERGESPANN ", ms.hitch(cr2, id2, an.id), " Last ", ms.load_kg(ms.carts[id2]), " kg, Zugkraft ", ms.pull_of(an.id))
	ctx.executor.request(an.id, "move_to", 0, at.call(-1.7, -1.0), {"arrive_radius_m": 0.2, "timeout_s": 100.0})
	for k in 90:
		lw.life.step(1.0 / 60.0)
	ctx.executor.cancel(an.id, "bild", "Bild")
	cr2.position = an.position + Vector3(0.75, 0, 0.35)
	cr2.heading = PI * 0.5
	# vorn: ein loses Rad, eine Scheibe, ein angehackter Stamm
	var w3: MaterialPiece = mk.call("wood", "rod", Vector3(0.06, 0.26, 0.26), at.call(-1.9, 1.0), "Rad")
	w3.lithic = {"kind": "worked", "bore_m": 0.044, "holes": 1}
	mk.call("wood", "rod", Vector3(0.06, 0.26, 0.26), at.call(-1.5, 1.2), "Holzscheibe")
	mk.call("wood", "rod", Vector3(1.0, 0.26, 0.26), at.call(-3.2, 1.0), "Stamm")
	cr3.position = at.call(-2.4, 1.1)
	cr3.heading = PI * 0.6
	print("PRÜFUNG ", ms.audit())
	ctx.rebuild_spatial_hash()
	var cam := lw.camera
	cam.target = at.call(-1.3, -0.1) + Vector3(0, 0.45, 0)
	cam.distance = 3.3
	cam.yaw = 0.12
	cam.pitch = -0.3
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
