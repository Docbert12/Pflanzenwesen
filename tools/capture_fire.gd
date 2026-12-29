extends SceneTree
## Alpha 1.10 (Plan B16): Bilder vom Feuer aus der Spielszene (Karte „Lichtung im Jahreslauf“). GESTELLT für das Bild: Holz liegt bereit, Uhrzeit und Orte
## sind gesetzt; Verbrennung, Flammenhöhe, Licht und Rauch kommen aus FireSystem und FireViews.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_fire.gd -- <nacht.png> <buschfeuer.png> <blitzfeuer.png>

var ctx: LifeContext


func _initialize() -> void:
	_run.call_deferred()


func _piece(mat: String, shape: String, dims: Vector3, pos: Vector3, label: String) -> MaterialPiece:
	var mp: MaterialPiece = ConstructionSystem.new_piece(ctx, mat, shape, dims, 288.0, Vector3(pos.x, ctx.nav.ground_y(ctx.nav.world_to_col(pos)), pos.z), "bild", label, true)["piece"]
	return mp


## Uhrzeit setzen: ein Spieltag hat 600 s und beginnt um 7:12 Uhr.
func _clock(hour: float, days: int) -> void:
	ctx.sim.clock.sim_time_s = floorf(ctx.now() / 600.0) * 600.0 + 600.0 * float(days) + 600.0 * (hour - 7.2) / 24.0


func _shot(lw: LivingWorld, target: Vector3, dist: float, yaw: float, pitch: float, path: String, clear_m: float) -> void:
	var cam := lw.camera
	cam.target = target
	cam.distance = dist
	cam.yaw = yaw
	cam.pitch = pitch
	cam._apply()
	for i in 40:
		lw._process(0.05)
		await process_frame
	# Pflanzen am Motiv (clear_m) und vor der Linse ausblenden
	var eye := cam.get_viewport().get_camera_3d().global_position
	for pid in lw.plant_views.eco().plants:
		var n: Node3D = lw.plant_views.nodes.get(pid, lw.plant_views.spot_nodes.get(pid, null))
		if n != null and is_instance_valid(n) and (ctx.distance_xz(n.global_position, target) < clear_m or (clear_m < 0.0 and n.global_position.distance_to(eye) < dist * 0.8)):
			n.visible = false
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	for l3 in lw.find_children("*", "Label3D", true, false):
		(l3 as Label3D).visible = false
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
	print("BILD ", path, " Feuer ", lw.fire_views.fires.map(func(c): return "%s %.1f kW, Flamme %.2f m" % [c["key"], float(c["q_w"]) / 1000.0, float(c["len_m"])]))


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": "lichtung_jahreslauf", "start_population": 4}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture.json"
	root.add_child(lw)
	RenderingServer.render_loop_enabled = false
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	ctx = lw.life.ctx
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for id in ids:
		(ctx.creatures[id] as Creature).behavior_enabled = false
		ctx.executor.cancel(int(id), "bild", "Bild")
	# ebener Platz nahe dem Baum
	var c0 := ctx.nav.world_to_col(ctx.tree_center())
	var spot := Vector3.INF
	for r in range(7, 40):
		for k in 48:
			var q := c0 + Vector2i(roundi(cos(TAU * k / 48.0) * r), roundi(sin(TAU * k / 48.0) * r))
			if spot != Vector3.INF or not ctx.nav.in_bounds(q) or not ctx.nav.is_walkable(q):
				continue
			var flat := true
			for dz in range(-4, 5):
				for dx in range(-4, 5):
					var c := q + Vector2i(dx, dz)
					flat = flat and ctx.nav.in_bounds(c) and ctx.nav.is_walkable(c) and ctx.nav.ground[c.x + ctx.nav.w * c.y] == ctx.nav.ground[q.x + ctx.nav.w * q.y]
			if flat:
				spot = ctx.nav.col_center(q)
	print("PLATZ ", spot)
	_clock(21.5, 0)          # Abend, 21:30 Uhr
	for i in 7:
		var mp := _piece("wood", "rod", Vector3(0.55, 0.05, 0.05), spot + Vector3(0.09 * float(i % 3) - 0.09, 0, 0.09 * float(i) - 0.27), "Ast")
		mp.position.y += 0.045 * float(i / 3)
		ctx.fire.ignite_piece(mp, "Bild")
	for i in 5:
		_piece("wood", "rod", Vector3(0.6, 0.04, 0.04), spot + Vector3(1.0, 0, -0.5 + 0.08 * float(i)), "Ast")
	var w1: Creature = ctx.creatures[ids[0]]
	var w2: Creature = ctx.creatures[ids[1]]
	var w3: Creature = ctx.creatures[ids[2]]
	w1.position = spot + Vector3(-0.95, 0, 0.35)
	w1.heading = atan2(0.95, -0.35)
	w2.position = spot + Vector3(0.55, 0, 1.05)
	w2.heading = atan2(-0.55, -1.05)
	w3.position = spot + Vector3(-0.35, 0, -1.25)
	w3.heading = atan2(0.35, 1.25) + 0.5
	var torch := _piece("wood", "rod", Vector3(0.55, 0.035, 0.035), w3.position, "Fackel")
	ctx.fire.ignite_piece(torch, "Bild")
	ToolUseSystem.hold(ctx, w3, torch.id, "one")
	ctx.rebuild_spatial_hash()
	for i in 20:
		ctx.fire.tick(0.25)
	await _shot(lw, spot + Vector3(0, 0.45, 0), 3.3, 1.75, -0.24, a[0], 3.2)
	if a.size() > 1:
		# Buschfeuer nach langer Trockenheit am Nachmittag
		_clock(13.0, 12)
		ctx.fire.hours_since_rain = 90.0
		ctx.climate.weather.wind_m_s = 5.0
		var far := spot + Vector3(9.0, 0, 5.0)
		var lit := 0
		for k in 14:
			var p := far + Vector3(2.0 * float(k % 5) - 4.0, 0, 2.0 * float(k / 5) - 2.0)
			if ctx.fire.ignite_cell(p, "Bild"):
				lit += 1
		print("ZELLEN ", lit, " Trockenheit ", ctx.fire.dryness())
		for i in 12:
			ctx.fire.tick(0.25)
		await _shot(lw, far + Vector3(0, 0.6, 0), 11.0, 0.9, -0.3, a[1], 0.0)
	if a.size() > 2:
		# Nach einem Gewitter flammt die Glut in einem getroffenen Strauch auf (Plan B18); zwei Wesen sehen zu, eines trägt einen brennenden Ast heim
		for id in ctx.fire.burning.keys():
			ctx.fire.burning.erase(id)
		ctx.fire.cells.clear()
		if w3.held_object_id != 0:
			ToolUseSystem.release(ctx, w3, "Bild")
		_clock(16.6, 1)
		ctx.climate.weather.kind = "heiter"
		ctx.climate.weather.rain_mm_h = 0.0
		ctx.climate.weather.until_t = ctx.now() + 5000.0
		ctx.climate.hydro.soil_mm.fill(0.6 * float(ctx.climate.hydro.p["soil_capacity_mm"]))
		var pl: Plant = null
		for q in NatureFinds.woody_plants(ctx, spot, 40.0, 40):
			var cq := ctx.nav.world_to_col((q as Plant).position)
			var open := 0
			for k in 16:
				var c2 := cq + Vector2i(roundi(cos(TAU * k / 16.0) * 9.0), roundi(sin(TAU * k / 16.0) * 9.0))
				open += int(ctx.nav.in_bounds(c2) and ctx.nav.is_walkable(c2) and absf(ctx.nav.ground_y(c2) - ctx.nav.ground_y(cq)) <= 0.5)
			if open >= 11 and not ctx.fire.under_water(ctx.fire.cell_center(ctx.ecology.cell_of((q as Plant).position))):
				pl = q
				break
		if pl == null:
			print("KEIN STRAUCH")
			quit()
			return
		ctx.fire.hours_since_rain = 0.0
		ctx.fire.cfg["smolder_p"] = 1.0
		print("BLITZ ", ctx.fire.on_lightning(pl.position)["message"], " Strauch ", pl.species, " ", pl.wood)
		ctx.fire.hours_since_rain = 30.0
		for i in 16:
			ctx.fire.tick(0.25)
		var cc: Vector3 = ctx.fire.cell_center(ctx.ecology.cell_of(pl.position))
		var dirs := [Vector2(3.0, 1.2), Vector2(3.2, -0.4), Vector2(1.7, 2.6)]
		for k in 3:
			var w: Creature = [w1, w2, w3][k]
			w.position = cc + Vector3((dirs[k] as Vector2).x, 0, (dirs[k] as Vector2).y)
			w.position.y = ctx.nav.ground_y(ctx.nav.world_to_col(w.position))
			w.heading = atan2(cc.x - w.position.x, cc.z - w.position.z)
		w3.heading += 2.2
		for id in ctx.fire.burning.keys():
			if ctx.material_pieces.has(id) and (ctx.material_pieces[id] as MaterialPiece).origin.begins_with("ast:"):
				ToolUseSystem.hold(ctx, w3, int(id), "one")
				break
		ctx.rebuild_spatial_hash()
		ctx.fire.tick(0.25)
		await _shot(lw, cc + Vector3(1.2, 0.4, 0.8), 6.0, 0.6, -0.42, a[2], -1.0)
	quit()
