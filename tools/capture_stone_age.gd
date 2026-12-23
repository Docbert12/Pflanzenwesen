extends SceneTree
## Alpha 1.8: Bilder zur Steinzeit aus der Spielszene (Karte „Lichtung im Jahreslauf“). Die Szene ist gestellt: Stücke liegen bereit, Handlungen werden
## gezielt ausgelöst. Pflanzen im Umkreis von 3 m sind nur für das Bild ausgeblendet.
## xvfb-run … godot --rendering-driver opengl3 --path . -s res://tools/capture_stone_age.gd -- <schlagen.png> <erzeugnisse.png> <leiter.png> <bemalt.png>

func _initialize() -> void:
	_run.call_deferred()


func _shot(lw: LivingWorld, target: Vector3, dist: float, yaw: float, pitch: float, path: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cam := lw.camera
	cam.target = target
	cam.distance = dist
	cam.yaw = yaw
	cam.pitch = pitch
	cam._apply()
	for i in 24:
		lw._process(0.05)
		await process_frame
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	for l3 in lw.find_children("*", "Label3D", true, false):
		(l3 as Label3D).visible = false
	var hidden: Array = []
	if lw.plant_views != null and lw.plant_views.eco() != null:
		for pid in lw.plant_views.eco().plants:
			var n: Node3D = lw.plant_views.nodes.get(pid, lw.plant_views.spot_nodes.get(pid, null))
			if n != null and is_instance_valid(n) and n.visible and lw.life.ctx.distance_xz(n.global_position, target) < 3.0:
				n.visible = false
				hidden.append(n)
	for i in 3:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(path)
	for n2 in hidden:
		n2.visible = true
	print("BILD ", path)


func _free_yaw(ctx: LifeContext, target: Vector3, dist: float, pitch: float, prefer: float) -> float:
	for k in 24:
		var yaw := prefer + (0.26 * float((k + 1) / 2) * (1 if k % 2 == 0 else -1))
		var cam := target + Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch)) * dist
		var to := target - cam
		var hit := ctx.terrain.raycast(cam, to, to.length())
		if not ctx.terrain.is_solid_at(cam) and (not hit["hit"] or float(hit["distance"]) >= to.length() - 0.3):
			return yaw
	return prefer


func _piece(ctx: LifeContext, mat: String, shape: String, dims: Vector3, pos: Vector3) -> MaterialPiece:
	var mp := MaterialPiece.make(ctx.sim.materials, mat, shape, dims, 293.15, [])
	mp.position = Vector3(pos.x, ctx.nav.ground_y(ctx.nav.world_to_col(pos)), pos.z)
	ConstructionSystem.add_piece(ctx, mp)
	return mp


func _cord(ctx: LifeContext, at: Vector3) -> MaterialPiece:
	var f := _piece(ctx, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), at)
	f.lithic = {"kind": "fiber", "quality": 0.5}
	FiberSystem.twist_cord(ctx, f, 0.004, 0.8)
	f.lithic["break_n"] = 200.0
	return f


func _woven(ctx: LifeContext, kind: String, n: int, at: Vector3) -> void:
	var bundles: Array = []
	for k in n:
		var bd := _piece(ctx, "plant_fiber", "bundle", Vector3(0.3, 0.03, 0.03), at)
		bd.lithic = {"kind": "fiber", "quality": 0.55}
		bundles.append(bd)
	print(FiberSystem.weave(ctx, bundles, kind, Vector3(at.x, ctx.nav.ground_y(ctx.nav.world_to_col(at)), at.z))["message"])


## Ebener Platz (5 × 5 Spalten) mit wenigen Pflanzen, mindestens r0 Spalten vom Baum.
func _spot(ctx: LifeContext, plants: Array, r0: int, not_near: Array) -> Vector3:
	var c0: Vector2i = ctx.nav.world_to_col(ctx.tree_center())
	var best := 1.0e9
	var out := Vector3.ZERO
	for r in range(r0, 50, 2):
		for k in 32:
			var q := c0 + Vector2i(roundi(cos(TAU * k / 32.0) * r), roundi(sin(TAU * k / 32.0) * r))
			if not ctx.nav.in_bounds(q) or not ctx.nav.is_walkable(q):
				continue
			var g := int(ctx.nav.ground[q.x + ctx.nav.w * q.y])
			var ok := true
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					var c := q + Vector2i(dx, dz)
					if not ctx.nav.in_bounds(c) or not ctx.nav.is_walkable(c) or int(ctx.nav.ground[c.x + ctx.nav.w * c.y]) != g:
						ok = false
			if not ok:
				continue
			var p: Vector3 = ctx.nav.col_center(q)
			if not_near.any(func(x): return ctx.distance_xz(x, p) < 5.0):
				continue
			var n := 0.02 * r
			for pl in plants:
				if ctx.distance_xz(pl.position, p) < 2.5:
					n += 1.0
			if n < best:
				best = n
				out = p
	return out


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": "lichtung_jahreslauf", "start_population": 4}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture.json"
	root.add_child(lw)
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	var life := lw.life
	var ctx := life.ctx
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for id in ids:
		(ctx.creatures[id] as Creature).behavior_enabled = false
		ctx.executor.cancel(int(id), "bild", "Bild")
	var plants: Array = life.modules.get_module("ecology.plants").eco.plants.values()
	# 1 Abschlagen
	var s1 := _spot(ctx, plants, 8, [])
	var cr: Creature = ctx.creatures[int(ids[0])]
	cr.position = s1
	cr.heading = 0.0
	var ham := _piece(ctx, "stone", "lump", Vector3(0.09, 0.08, 0.08), s1)
	ToolUseSystem.hold(ctx, cr, ham.id, "one")
	var core := _piece(ctx, "flint", "lump", Vector3(0.12, 0.10, 0.10), s1 + Vector3(0.0, 0, 0.5))
	KnappingSystem.ensure_core(ctx, core)
	ctx.rebuild_spatial_hash()
	var shots := 0
	var next_shot := 0.3
	for round in 7:
		for i2 in (core.lithic["edges"] as Array).size():
			core.lithic["edges"][i2]["angle_deg"] = minf(float(core.lithic["edges"][i2]["angle_deg"]), 78.0)
		var req := ctx.executor.request(cr.id, "knap", core.id, Vector3.ZERO, {"mode": "strike", "edge": round % (core.lithic["edges"] as Array).size(), "depth_m": 0.006, "strikes": 1})
		var t := 0.0
		while ctx.executor.running.has(cr.id) and t < 8.0:
			life.step(0.05)
			t += 0.05
			if round == 6 and t > next_shot and shots < 4:
				var tg := s1 + Vector3(0.0, 0.3, 0.3)
				await _shot(lw, tg, 1.4, _free_yaw(ctx, tg, 1.4, -0.3, 1.0), -0.3, a[0].replace(".png", "_%d.png" % shots))
				shots += 1
				next_shot += 0.25
		print("Schlag ", round, " ", req["result"].ok, " ", str(req["result"].message))
	# 2 Erzeugnisse
	var s2 := _spot(ctx, plants, 8, [s1])
	var big := _piece(ctx, "flint", "lump", Vector3(0.14, 0.12, 0.12), s2 + Vector3(-0.8, 0, 0.0))
	KnappingSystem.ensure_core(ctx, big)
	for k in 6:
		for i3 in (big.lithic["edges"] as Array).size():
			big.lithic["edges"][i3]["angle_deg"] = 70.0
		var fr := KnappingSystem.strike(ctx, big, k % (big.lithic["edges"] as Array).size(), 0.008, 10.0)
		var fl: MaterialPiece = ctx.material_pieces.get(int(fr.get("flake_id", 0)), null)
		if fl != null:
			fl.position = s2 + Vector3(-0.55 + 0.13 * float(k % 3), 0, -0.1 + 0.18 * float(k / 3))
	_cord(ctx, s2 + Vector3(0.05, 0, -0.25))
	_cord(ctx, s2 + Vector3(0.05, 0, -0.15))
	_woven(ctx, "basket", 4, s2 + Vector3(0.15, 0, 0.15))
	_woven(ctx, "mat", 1, s2 + Vector3(0.75, 0, 0.1))
	var spear := _piece(ctx, "wood", "rod", Vector3(1.4, 0.03, 0.03), s2 + Vector3(-0.1, 0, 0.75))
	spear.label = "Speer"
	life.step(0.05)
	var t2 := s2 + Vector3(0.1, 0.05, 0.2)
	await _shot(lw, t2, 1.9, _free_yaw(ctx, t2, 1.9, -0.8, 0.0), -0.8, a[1])
	# 3 Leiter im Schacht
	var s3 := _spot(ctx, plants, 8, [s1, s2])
	var nav := ctx.nav
	var top := nav.world_to_col(s3)
	var shaft := top + Vector2i(1, 0)
	for off in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1)]:
		var c: Vector2i = top + off
		var g0 := int(nav.ground[c.x + nav.w * c.y])
		for dy in 3:
			var cell := Vector3i(c.x, g0 - 1 - dy, c.y)
			ctx.world.set_voxel(cell, 0)
			nav.on_terrain_changed(cell)
	var at := nav.col_center(top)
	var rails := [_piece(ctx, "wood", "rod", Vector3(2.0, 0.035, 0.035), at), _piece(ctx, "wood", "rod", Vector3(2.0, 0.035, 0.035), at)]
	var rungs: Array = []
	for k in 6:
		rungs.append(_piece(ctx, "wood", "rod", Vector3(0.35, 0.025, 0.025), at))
	var cr2: Creature = ctx.creatures[int(ids[1])]
	cr2.position = at
	var lr := LadderSystem.build(ctx, cr2.id, rails.map(func(x): return x.id), rungs.map(func(x): return x.id), [_cord(ctx, at).id, _cord(ctx, at).id])
	ToolUseSystem.hold(ctx, cr2, int(lr["id"]), "two")
	print("Leiter: ", LadderSystem.place(ctx, cr2, int(lr["id"]), shaft, top))
	cr2.position = nav.col_center(shaft)
	ctx.rebuild_spatial_hash()
	ctx.executor.request(cr2.id, "move_to", 0, nav.col_center(top), {"arrive_radius_m": 0.15})
	var y0 := cr2.position.y
	for i4 in 1200:
		life.step(0.05)
		if cr2.position.y > y0 + 0.75 or not ctx.executor.running.has(cr2.id):
			break
	var t3 := nav.col_center(shaft) + Vector3(0.1, 1.0, 0.1)
	await _shot(lw, t3, 3.0, _free_yaw(ctx, t3, 3.0, -0.75, 0.9), -0.75, a[2])
	# 4 Bemalt, ein anderer staunt
	var s4 := _spot(ctx, plants, 8, [s1, s2, s3])
	var c3: Creature = ctx.creatures[int(ids[2])]
	var c4: Creature = ctx.creatures[int(ids[3])]
	c3.position = s4
	c4.position = s4 + Vector3(0.9, 0, 0.3)
	ctx.rebuild_spatial_hash()
	var ochre := _piece(ctx, "clay", "lump", Vector3(0.08, 0.08, 0.08), s4 + Vector3(0.3, 0, 0.3))
	ochre.origin = "find:ochre"
	var slab := _piece(ctx, "stone", "lump", Vector3(0.14, 0.10, 0.14), s4 + Vector3(0.35, 0, 0.55))
	for k in 160:
		AbrasionSystem.work(ctx, "grind", slab, ochre, 1.0, 20.0)
	for id in ctx.material_pieces.keys():
		var pw: MaterialPiece = ctx.material_pieces[id]
		if str(pw.lithic.get("kind", "")) == "pigment":
			print(ExpressionSystem.paint(ctx, c3, pw, null, c3, 0.001)["message"])
			break
	c3.heading = 0.3
	c4.heading = -1.6
	print(ctx.executor.request(c4.id, "show_regard", c3.id, null, {"haltung": AppearanceSystem.ADMIRE, "stärke": 0.8, "an": ["Bemalung"]})["result"].message)
	for i5 in 24:
		life.step(0.05)
	var t4 := s4 + Vector3(0.45, 0.4, 0.15)
	await _shot(lw, t4, 1.9, _free_yaw(ctx, t4, 1.9, -0.25, 0.4), -0.25, a[3])
	# 5 Chronik (Taste J) mit den Einträgen der Szene
	if a.size() > 4 and DisplayServer.get_name() != "headless":
		for ev in [["flake_struck", {"core": big.id, "flake": 0}]]:
			ctx.chronicle.on_event(ctx, {"type": ev[0], "actor": cr.id, "consequences": ev[1]})
		for l in lw.find_children("*", "CanvasLayer", true, false):
			(l as CanvasLayer).visible = true
		lw.toggle_chronicle()
		for i6 in 10:
			lw._process(0.05)
			await process_frame
		root.get_viewport().get_texture().get_image().save_png(a[4])
		print("BILD ", a[4])
	print("FERTIG")
	quit()
