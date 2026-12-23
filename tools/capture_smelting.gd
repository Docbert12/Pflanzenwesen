extends SceneTree
## Alpha 1.15 (AP7): Bilder vom Verhütten aus der Spielszene. Die Gießerei ist ein Geschenk aus dem Göttermenü, das Wesen steht davor und ist neugierig; alles Weitere
## entscheidet und tut es selbst (Arbeitskette „Erz verhütten und gießen“).
## xvfb-run … godot --rendering-driver opengl3 --path . -s res://tools/capture_smelting.gd -- <zerschlagen.png> <blasen.png> <giessen.png> <fertig.png>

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
	# Pflanzen im Umkreis von 3 m für das Bild ausblenden (nur Darstellung), damit man die Arbeit sieht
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


func _free_yaw(ctx: LifeContext, target: Vector3, dist: float, pitch: float, prefer: float) -> float:
	for k in 24:
		var yaw := prefer + (0.26 * float((k + 1) / 2) * (1 if k % 2 == 0 else -1))
		var cam := target + Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch)) * dist
		var to := target - cam
		var hit := ctx.terrain.raycast(cam, to, to.length())
		if not ctx.terrain.is_solid_at(cam) and (not hit["hit"] or float(hit["distance"]) >= to.length() - 0.3):
			return yaw
	return prefer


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
	var c0: Vector2i = ctx.nav.world_to_col(ctx.tree_center())
	# Platz mit den wenigsten Pflanzen, damit man die Arbeit sieht
	var plants: Array = life.modules.get_module("ecology.plants").eco.plants.values()
	var spot := Vector3.ZERO
	var best := 1.0e9
	for r in range(6, 60, 2):
		for k in 32:
			var q := c0 + Vector2i(roundi(cos(TAU * k / 32.0) * r), roundi(sin(TAU * k / 32.0) * r))
			if not (ctx.nav.in_bounds(q) and ctx.nav.is_walkable(q)) or not FoundryKit.check(ctx, ctx.nav.col_center(q))["ok"]:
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
	print("PFLANZEN um den Platz: ", best)
	print("PLATZ ", spot, " ", ctx.interventions.execute({"kind": "gift_foundry", "position": spot})["message"])
	# kleines Lagerfeuer für die Glut
	for k in 4:
		var w: MaterialPiece = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.5, 0.06, 0.06), 293.15, spot + Vector3(-1.9, 0.02, 0.1 * k - 0.2), "bild", "Holz", true)["piece"]
		if k == 0:
			ctx.fire.ignite_piece(w, "Bild", 0)
	var cr: Creature = ctx.creatures[ids[0]]
	cr.position = ctx.nav.near_ground(spot + Vector3(1.2, 0, 1.9), spot)
	var cr2: Creature = ctx.creatures[ids[1]]
	cr2.position = ctx.nav.near_ground(spot + Vector3(-0.6, 0, 2.6), spot)
	cr2.heading = PI
	ctx.rebuild_spatial_hash()
	for id in ctx.material_pieces:
		var d := ctx.distance_xz((ctx.material_pieces[id] as MaterialPiece).position, cr.position)
		if d < 5.0:
			ProceduralKnowledge.see_object(ctx, cr, int(id), d)
	cr.personality.values["neugier"] = 0.95
	cr.personality.values["beharrlichkeit"] = 0.9
	cr.behavior_enabled = true
	var pitch := -0.42
	var yaw := _free_yaw(ctx, spot + Vector3(0.3, 0.35, 0.3), 2.7, pitch, 0.6)
	var done := {}
	for i in 90000:
		cr.metabolism.energy_j = cr.metabolism.energy_capacity_j
		cr.metabolism.nutrients_g = cr.metabolism.nutrient_capacity_g
		cr2.metabolism.energy_j = cr2.metabolism.energy_capacity_j
		life.step(0.05)
		if i % 1200 == 0:
			var wx: WorkChain = ctx.work.active(cr)
			print("t=%.0f (%d ms) %s | %s" % [ctx.now(), Time.get_ticks_msec(), (str(wx.current_step().get("op", "")) + " " + wx.status + " " + str(wx.log[-1]["text"]).left(120)) if wx != null else "keine Kette", str(cr.decision.get("chosen", ""))])
		var w2: WorkChain = ctx.work.active(cr)
		var act: GameAction = ctx.executor.running.get(cr.id, null)
		if w2 == null or w2.goal != "verhuetten":
			if not ctx.work.of_creature(cr.id).is_empty() and not done.has("ende") and (ctx.work.of_creature(cr.id)[0] as WorkChain).goal == "verhuetten":
				done["ende"] = true
				for e in (ctx.work.of_creature(cr.id)[0] as WorkChain).log.slice(-8):
					print("KETTE ", e["t"], " ", str(e["text"]).left(260))
				if not done.has("cast"):
					break
			if done.has("cast"):
				break
			continue
		var op := str(w2.current_step().get("op", ""))
		var shot := ""
		if op == "crush" and act != null and act.type == "deform_material" and act.elapsed_s > 4.0:
			shot = "crush"
		elif op == "blow" and act != null and act.type == "blow_air" and float(w2.current_step().get("blown_s", 0.0)) >= 180.0 and act.elapsed_s > 5.0:
			shot = "blow"
		elif op == "cast" and act != null and act.type == "pour_into_mold" and act.elapsed_s > 1.0:
			shot = "cast"
		if shot != "" and not done.has(shot):
			done[shot] = true
			print("BILD ", shot, " t=", ctx.now())
			await _shot(lw, spot + Vector3(0.3, 0.35, 0.3), 2.7, yaw, pitch, a[["crush", "blow", "cast"].find(shot)])
	print("FERTIG ", ctx.now(), " ", ctx.chronicle.entries.map(func(e): return e["invention"]))
	var tool: MaterialPiece = null
	for id in ctx.material_pieces:
		var q2: MaterialPiece = ctx.material_pieces[id]
		if str(q2.lithic.get("tool", "")) == "meissel" and q2.shape != "mold":
			tool = q2
	if tool != null:
		await _shot(lw, tool.position + Vector3(0, 0.05, 0), 1.0, yaw, -0.6, a[3])
	quit()
