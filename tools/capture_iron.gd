extends SceneTree
## Alpha 1.19: Bilder vom Eisen aus der Spielszene. Die Schmiede ist ein Geschenk aus dem Göttermenü, eine Luppe liegt daneben; die Arbeitskette „schmieden“
## führt das Wesen mit seinen gewöhnlichen Handlungen aus (Blasebalg, Zange, Amboss, Wasser, Anlassen).
## xvfb-run … godot --rendering-driver opengl3 --path . -s res://tools/capture_iron.gd -- <blasen.png> <amboss.png> <abschrecken.png> <werkzeuge.png>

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
	var hidden: Array = []          # Pflanzen im Umkreis nur für das Bild ausblenden, damit man die Arbeit sieht
	if lw.plant_views != null and lw.plant_views.eco() != null:
		for pid in lw.plant_views.eco().plants:
			var n: Node3D = lw.plant_views.nodes.get(pid, lw.plant_views.spot_nodes.get(pid, null))
			if n != null and is_instance_valid(n) and n.visible and lw.life.ctx.distance_xz(n.global_position, target) < 3.2:
				n.visible = false
				hidden.append(n)
	for i in 3:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(path)
	for n2 in hidden:
		n2.visible = true


func _free_yaw(ctx: LifeContext, target: Vector3, dist: float, pitch: float, prefer: float) -> float:
	for k in 24:
		var yaw := prefer + (0.26 * float((k + 1) / 2) * (1 if k % 2 == 0 else -1))
		var cam := target + Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch)) * dist
		var to := target - cam
		var hit := ctx.terrain.raycast(cam, to, to.length())
		if not ctx.terrain.is_solid_at(cam) and (not hit["hit"] or float(hit["distance"]) >= to.length() - 0.3):
			return yaw
	return prefer


func _iron(ctx: LifeContext, kg: float, c: float, pos: Vector3, kind: String) -> MaterialPiece:
	var mp: MaterialPiece = ForgeKit._lump(ctx, "iron", kg, pos, "bild", "Eisen")
	AlloySystem.rebind(ctx, mp, {"fe": 1.0 - c, "c": c})
	IronCraft.finish(ctx, mp, kind)
	mp.position = pos
	return mp


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": "lichtung_jahreslauf", "start_population": 3}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture.json"
	root.add_child(lw)
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	var life := lw.life
	var ctx := life.ctx
	life.sim.clock.sim_time_s = ctx.day_night.calendar.time_at(9, 0.36)          # Vormittag im Sommer: Licht zum Zusehen
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for id in ids:
		(ctx.creatures[id] as Creature).behavior_enabled = false
	var c0: Vector2i = ctx.nav.world_to_col(ctx.tree_center())
	var plants: Array = life.modules.get_module("ecology.plants").eco.plants.values()
	var spot := Vector3.ZERO
	var best := 1.0e9
	for r in range(6, 60, 2):
		for k in 32:
			var q := c0 + Vector2i(roundi(cos(TAU * k / 32.0) * r), roundi(sin(TAU * k / 32.0) * r))
			if not (ctx.nav.in_bounds(q) and ctx.nav.is_walkable(q)) or not ForgeKit.check(ctx, ctx.nav.col_center(q))["ok"]:
				continue
			var pc: Vector3 = ctx.nav.col_center(q)
			var n := 0.02 * r
			for pl in plants:
				if ctx.distance_xz(pl.position, pc) < 2.8:
					n += 1.0
			for fid in ctx.foods:
				if ctx.distance_xz(ctx.foods[fid].position, pc) < 2.8:
					n += 1.0
			if n < best:
				best = n
				spot = pc
	print("PLATZ ", spot, " ", ctx.interventions.execute({"kind": "gift_forge", "position": spot})["message"])
	for k in 4:
		var w: MaterialPiece = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.5, 0.06, 0.06), 293.15, spot + Vector3(-1.9, 0.02, 0.1 * k - 1.9), "bild", "Holz", true)["piece"]
		if k == 0:
			ctx.fire.ignite_piece(w, "Bild", 0)
	var cr: Creature = ctx.creatures[ids[0]]
	cr.position = ctx.nav.near_ground(spot + Vector3(0.0, 0, 1.9), spot)
	var cr2: Creature = ctx.creatures[ids[1]]
	cr2.position = ctx.nav.near_ground(spot + Vector3(-1.4, 0, 2.3), spot)
	cr2.heading = PI * 0.75
	(ctx.creatures[ids[2]] as Creature).position = ctx.nav.near_ground(spot + Vector3(3.5, 0, 3.4), spot)
	var bl: MaterialPiece = ForgeKit._lump(ctx, "iron_ore", 0.3, spot + Vector3(0.0, 0, 1.4), "bild", "Eisenerz")
	LimeSystem._convert(ctx, bl, "bloom", "Luppe", 293.15)
	bl.lithic["ore"] = {"m": "iron_ore", "min": 0.0, "ox": 0.0, "met": 0.9, "gan": 0.1}
	bl.lithic["c"] = 0.004
	ctx.rebuild_spatial_hash()
	cr.personality.values["neugier"] = 0.95
	cr.personality.values["beharrlichkeit"] = 0.9
	if cr.tech.is_empty():
		cr.tech = ProceduralKnowledge.default_tech()
	for i in 40:
		life.step(0.05)
	var su := IronWork.setup_forge(cr, ctx)
	var st := ctx.work.start(cr, "schmieden", ctx.work.plan("schmieden", cr, ctx, {"iron": su}), "Bild", false, ctx, "Bild")
	var wc: WorkChain = st["chain"]
	print("KETTE ", su)
	var pitch := -0.42
	var yaw := _free_yaw(ctx, spot + Vector3(0.7, 0.35, 0.6), 2.7, pitch, 0.5)
	var done := {}
	for i in 60000:
		cr.metabolism.energy_j = cr.metabolism.energy_capacity_j
		cr.metabolism.nutrients_g = cr.metabolism.nutrient_capacity_g
		for c2 in [cr2, ctx.creatures[ids[2]]]:
			(c2 as Creature).metabolism.energy_j = (c2 as Creature).metabolism.energy_capacity_j
		life.step(0.05)
		if not wc.is_open():
			break
		var op := str(wc.current_step().get("op", ""))
		var act: GameAction = ctx.executor.running.get(cr.id, null)
		var shot := ""
		if act != null and op == "i_heat" and act.type == "blow_air" and act.elapsed_s > 5.0 and bl.temperature_k() > 1150.0:
			shot = "blow"
		elif act != null and op == "i_strike" and act.type == "deform_material" and int(act.state.get("strikes_done", 0)) >= 2 and bl.temperature_k() > 1200.0:
			shot = "strike"
		elif act != null and act.type == "quench" and act.elapsed_s > 1.0:
			shot = "quench"
		if shot != "" and not done.has(shot):
			done[shot] = true
			print("BILD ", shot, " t=", ctx.now())
			var tg := spot + (Vector3(0.7, 0.35, 0.3) if shot == "blow" else Vector3(1.0, 0.3, 1.0))
			await _shot(lw, tg, 2.7 if shot == "blow" else 2.0, yaw, pitch, a[["blow", "strike", "quench"].find(shot)])
	print("FERTIG ", ctx.now(), " ", wc.status, " ", wc.result)
	for e in wc.log.slice(-6):
		print("  ", e["t"], " ", str(e["text"]).left(200))
	# Werkzeuge nebeneinander
	var row := spot + Vector3(-1.3, 0, 0.2)
	var kinds := [["messer", 0.06, 0.006], ["beil", 0.18, 0.006], ["pickel", 0.3, 0.004], ["sichel", 0.09, 0.006], ["hammer", 0.32, 0.0], ["ziehstein", 0.12, 0.009], ["nagel", 0.012, 0.0]]
	for id in ctx.material_pieces:          # Holz und Kohle vor der Reihe wegräumen (nur für das Bild)
		var q: MaterialPiece = ctx.material_pieces[id]
		if q.is_free() and ctx.distance_xz(q.position, row) < 1.1:
			q.position += Vector3(-2.5, 0, 0)
	for k in kinds.size():
		var y := ctx.nav.stand_y(ctx.nav.world_to_col(row), row.y)
		var t := _iron(ctx, float(kinds[k][1]), float(kinds[k][2]), Vector3(row.x - 0.25 + 0.22 * float(k % 3), y, row.z - 0.12 + 0.12 * float(k / 3)), str(kinds[k][0]))
		print("STÜCK ", t.label, " ", t.dims_m)
	var wr: MaterialPiece = ForgeKit._lump(ctx, "copper", 0.05, Vector3(row.x + 0.2, ctx.nav.stand_y(ctx.nav.world_to_col(row), row.y), row.z + 0.14), "bild", "Kupfer")
	WireCraft._as_wire(wr, 0.0015)
	life.sim.clock.sim_time_s = ctx.day_night.calendar.time_at(int(ctx.day_night.calendar.day_index(ctx.now())) + 1 if ctx.day_night.calendar.has_method("day_index") else 14, 0.45)
	for c3 in [cr, cr2]:
		(c3 as Creature).position = ctx.nav.near_ground(spot + Vector3(2.5, 0, 2.6), spot)
	life.step(0.05)
	await _shot(lw, row + Vector3(0.0, 0.02, 0.02), 0.95, yaw, -0.95, a[3])
	quit()
