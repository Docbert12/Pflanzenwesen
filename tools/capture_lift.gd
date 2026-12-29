extends SceneTree
## Alpha 1.18: Bild von Seilaufzug und Winde aus der Spielszene. GESTELLT für das Bild: die Wand ist aufgeschüttet, Teile und Wesen sind hingelegt;
## gebaut und gefahren wird mit Bausystem und Mechaniksystem des Spiels (Kräfte, Höhen und Formen sind echt).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_lift.gd -- <bild.png> [karte]

var ctx: LifeContext


func _initialize() -> void:
	_run.call_deferred()


func _mk(mat: String, shape: String, dims: Vector3, pos: Vector3, label: String, l: Dictionary = {}) -> MaterialPiece:
	var mp: MaterialPiece = ConstructionSystem.new_piece(ctx, mat, shape, dims, 293.15, pos, "bild", label, true)["piece"]
	if not l.is_empty():
		mp.lithic = l
	return mp


func _build(kind: String, shaft: Vector2i, rim: Vector2i, rope_m: float) -> int:
	var ms: MechanicsSystem = ctx.mechanics
	var st := ms.site_for(shaft, rim)
	if not st["ok"]:
		print("BAUPLATZ ", st)
		return 0
	var p: Vector3 = st["pos"]
	var s := BuildingSystem.create_site(ctx, kind, p, float(st["heading"]), 0, "bild")
	for i in s.slots.size():
		var mp: MaterialPiece = null
		match BuildingSystem.role_of(ctx, s, i):
			"pfosten_hoch":
				mp = _mk("wood", "rod", Vector3(1.42, 0.055, 0.055), p, "Stab")
			"ausleger":
				mp = _mk("wood", "rod", Vector3(1.45, 0.06, 0.06), p, "Stab")
			"rolle":
				mp = _mk("wood", "rod", Vector3(0.04, 0.12, 0.12), p, "Rolle", {"kind": "worked", "bore_m": 0.02, "holes": 1})
			"trommel":
				mp = _mk("wood", "rod", Vector3(0.4, 0.09, 0.09), p, "Stab")
			"kurbel":
				mp = _mk("wood", "rod", Vector3(0.6, 0.03, 0.03), p, "Stab")
			"hubseil":
				mp = _mk("plant_fiber", "cord", Vector3(rope_m, 0.008, 0.008), p, "Seil", {"kind": "cord", "quality": 0.6, "twist": 0.7, "break_n": 400.0, "length_m": rope_m, "diameter_m": 0.008})
			"plattform":
				mp = _mk("wood", "block", Vector3(0.44, 0.03, 0.44), p, "Brett")
		var chk := StructureSystem.check_part(ctx, s, mp.id, i)
		if not chk.ok:
			print("TEIL ", chk.message)
			return 0
		StructureSystem.place(ctx, s, i, mp, 0)
		while BuildingSystem.next_joint(ctx, s) >= 0:
			BuildingSystem.bind(ctx, s, BuildingSystem.next_joint(ctx, s), _mk("sinew", "cord", Vector3(0.5, 0.012, 0.012), p, "Schnur", {"kind": "cord", "length_m": 1.0, "break_n": 300.0}).id, 0)
	print("HEBEWERK ", kind, " ", ms.lift_spec(s.id)["why"])
	return s.id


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
	ctx = lw.life.ctx
	var ms: MechanicsSystem = ctx.mechanics
	var nav := ctx.nav
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for id in ids:
		(ctx.creatures[id] as Creature).behavior_enabled = false
		ctx.executor.cancel(int(id), "bild", "Bild")
	ctx.exploration = null
	# flacher Fleck nahe dem Start; dort eine Wand von sechs Zellen (3 m) aufschütten
	var c0 := nav.world_to_col((ctx.creatures[ids[0]] as Creature).position)
	var best := Vector2i(-1, -1)
	var bv := INF
	for z in range(10, nav.d - 10, 2):
		for x in range(14, nav.w - 14, 2):
			var g := nav.ground[x + nav.w * z]
			var off := 0
			for dz in range(-5, 6):
				for k in range(-9, 8):
					var q := Vector2i(x + k, z + dz)
					off += 50 if not nav.is_walkable(q) or nav.water_depth(q) > 0.0 else absi(nav.ground[q.x + nav.w * q.y] - g)
				if off > 80:
					break
			var v := float(off) + Vector2(Vector2i(x, z) - c0).length() * 0.05
			if off <= 80 and v < bv:
				bv = v
				best = Vector2i(x, z)
	if best.x < 0:
		print("KEIN PLATZ")
		quit(1)
		return
	var g1 := nav.ground[best.x + nav.w * best.y]
	for dz in range(-5, 6):
		for k in range(-9, 8):
			var q := best + Vector2i(k, dz)
			var want := g1 + (6 if k >= 0 else 0)
			var t := ctx.world.data.get_cell(q.x, nav.ground[q.x + nav.w * q.y] - 1, q.y)
			for y in range(mini(want, nav.ground[q.x + nav.w * q.y]) - 1, maxi(want, nav.ground[q.x + nav.w * q.y]) + 1):
				ctx.world.set_voxel(Vector3i(q.x, y, q.y), t if y < want else 0)
				nav.on_terrain_changed(Vector3i(q.x, y, q.y))
	var at := func(dx: int, dz: int) -> Vector3: return nav.col_center(best + Vector2i(dx, dz))
	var cr: Creature = ctx.creatures[ids[0]]
	var cr2: Creature = ctx.creatures[ids[1]]
	var cr3: Creature = ctx.creatures[ids[2]]
	var lid := _build("aufzug", best + Vector2i(-1, 1), best + Vector2i(0, 1), 12.0)
	var wid := _build("winde", best + Vector2i(-1, -2), best + Vector2i(0, -2), 8.0)
	# ein Wesen fährt mit dem Aufzug hinauf
	cr.position = at.call(-3, 1)
	print("WEG ", (ctx.executor.request(cr.id, "move_to", 0, at.call(3, 1), {"arrive_radius_m": 0.3, "timeout_s": 300.0})["result"] as ActionResult).message)
	var n := 0
	while n < 8000 and (int(ms.lifts[lid]["rider"]) != cr.id or float(ms.lifts[lid]["y"]) < nav.ground_y(best + Vector2i(-1, 1)) + 1.35):
		lw.life.step(1.0 / 60.0)
		n += 1
	print("NACH ", n / 60, " s: Plattform ", ms.lifts[lid], " Kräfte ", ms.ride_forces(ms.lift_spec(lid), cr, cr.mass_kg))
	# die Winde hebt Steine
	ms.lifts[wid]["y"] = nav.ground_y(best + Vector2i(-1, -2))
	cr3.position = at.call(-1, -2)
	for k in 3:
		print("  geladen ", ms.stow_lift(cr3, wid, _mk("malachite" if k == 1 else "stone", "block", Vector3(0.13, 0.1, 0.13), cr3.position, "Stein").id)["message"])
	cr2.position = StructureSystem.slot_world(ctx.structures[wid], 5) + Vector3(0.1, 0, 0.45)
	cr2.position.y = nav.ground_y(best)
	print("KURBEL ", (ctx.executor.request(cr2.id, "crank_lift", wid, null, {"up": true})["result"] as ActionResult).message)
	n = 0
	while n < 8000 and float(ms.lifts[wid]["y"]) < nav.ground_y(best) - 1.1:
		ms.crank(cr2, wid, true, 1.0 / 60.0)
		n += 1
	cr2.heading = PI
	cr.heading = PI * 0.5
	cr3.position = at.call(-3, -1)
	cr3.heading = PI * 0.5
	print("PRÜFUNG ", ms.audit())
	ctx.rebuild_spatial_hash()
	var cam := lw.camera
	cam.target = at.call(-1, 0)
	cam.target.y = nav.ground_y(best + Vector2i(-1, 0)) + 2.15
	cam.distance = 4.6
	cam.yaw = -0.72
	cam.pitch = -0.1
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
