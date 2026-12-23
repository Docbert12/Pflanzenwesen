extends SceneTree
## Alpha 1.15 (AP6): Bilder eines Stollens aus der Spielszene – von außen und mit der Schnittansicht (Taste X). GESTELLT für das Bild: Der
## Gang ist an einer Stelle mit gewachsenem Erz vorab ausgehoben, Wesen und Werkzeug sind hingestellt; Gelände, Erz und Ansicht sind echt.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_mine.gd -- <aussen.png> <schnitt.png> [karte]

func _initialize() -> void:
	_run.call_deferred()


func _clean(lw: LivingWorld) -> void:
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	for l3 in lw.find_children("*", "Label3D", true, false):
		(l3 as Label3D).visible = false


func _shot(lw: LivingWorld, target: Vector3, dist: float, yaw: float, pitch: float, path: String, labels: Array = []) -> void:
	var cam := lw.camera
	cam.target = target
	cam.distance = dist
	cam.yaw = yaw
	cam.pitch = pitch
	cam._apply()
	for i in 30:
		lw._process(0.05)
		await process_frame
	_clean(lw)
	var made: Array = []
	for e in labels:
		var lb := Label3D.new()
		lb.text = str(e[0])
		lb.font_size = 40
		lb.outline_size = 14
		lb.pixel_size = 0.0022
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lw.add_child(lb)
		lb.global_position = e[1]
		made.append(lb)
	for i in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(path)
	for lb in made:
		lb.queue_free()


## Kameraneigung, bei der die Kamera frei steht und das Ziel sieht.
func _free_pitch(ctx: LifeContext, target: Vector3, dist: float, yaw: float) -> float:
	for p in [-0.3, -0.4, -0.5, -0.6, -0.7, -0.8, -0.95, -1.1]:
		var cam := target + Vector3(sin(yaw) * cos(p), -sin(p), cos(yaw) * cos(p)) * dist
		var to := target - cam
		var hit := ctx.terrain.raycast(cam, to, to.length())
		if not ctx.terrain.is_solid_at(cam) and (not hit["hit"] or float(hit["distance"]) >= to.length() - 0.6):
			return p
	return -1.2


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": a[2] if a.size() > 2 else "huegelland", "start_population": 4}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture.json"
	root.add_child(lw)
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	var life := lw.life
	var ctx := life.ctx
	var nav := ctx.nav
	var ta := ctx.terrain
	var ore: int = ctx.world.palette.id_of("ore_rock")
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for id in ids:
		(ctx.creatures[id] as Creature).behavior_enabled = false
	# Stelle suchen: Hang, in den ein waagerechter Gang durch gewachsenes Erz führt
	var c0 := nav.world_to_col((ctx.creatures[ids[0]] as Creature).position)
	var best := {}
	for z in range(maxi(8, c0.y - 90), mini(nav.d - 9, c0.y + 90)):
		for x in range(maxi(8, c0.x - 90), mini(nav.w - 9, c0.x + 90)):
			var c := Vector2i(x, z)
			var g := nav.ground[x + nav.w * z]
			if g < 6 or not nav.is_walkable(c):
				continue
			for d in DigPlanner.DIRS:
				if nav.ground[(x + d.x * 3) + nav.w * (z + d.y * 3)] < g + 4 or absi(nav.ground[(x - d.x * 2) + nav.w * (z - d.y * 2)] - g) > 1:
					continue
				var n := 0
				var ok := true
				for k in range(1, 9):
					var q: Vector2i = c + d * k
					if k >= 2 and nav.ground[q.x + nav.w * q.y] < g + 3:
						ok = false
						break
					for y in [g, g + 1]:
						for sd in [Vector2i.ZERO, Vector2i(-d.y, d.x), Vector2i(d.y, -d.x)]:
							if ta.type_at(Vector3i(q.x + sd.x, y, q.y + sd.y)) == ore:
								n += 1
				if ok and n > int(best.get("n", 3)):
					best = {"n": n, "c": c, "d": d, "g": g}
	print("STELLE ", best)
	if best.is_empty():
		quit(1)
		return
	var cc: Vector2i = best["c"]
	var dd: Vector2i = best["d"]
	var gg: int = best["g"]
	var len := 7
	for k in range(1, len + 1):
		var q2 := cc + dd * k
		for y in [gg, gg + 1]:
			ta.set_material(Vector3i(q2.x, y, q2.y), 0, "bild")
	# eine Nische seitlich am Erz
	var side := Vector2i(-dd.y, dd.x)
	for y in [gg, gg + 1]:
		var nq := cc + dd * 5 + side
		ta.set_material(Vector3i(nq.x, y, nq.y), 0, "bild")
	var at := func(k: float, s: float = 0.0) -> Vector3:
		return Vector3((cc.x + 0.5 + dd.x * k + side.x * s) * nav.cell, gg * nav.cell, (cc.y + 0.5 + dd.y * k + side.y * s) * nav.cell)
	var mk := func(mat: String, shape: String, dims: Vector3, pos: Vector3) -> MaterialPiece:
		return ConstructionSystem.new_piece(ctx, mat, shape, dims, 293.15, pos, "bild", mat, true)["piece"]
	var cr: Creature = ctx.creatures[ids[0]]
	cr.position = at.call(float(len) - 0.9)
	cr.heading = atan2(float(dd.x), float(dd.y))
	var head: MaterialPiece = mk.call("bronze", "ingot", Vector3(0.2, 0.012, 0.017), cr.position)
	head.lithic = {"kind": "metallkopf", "tool": "pickel", "edges": [], "tip_deg": 30.0, "socket": true}
	var rod: MaterialPiece = mk.call("wood", "rod", Vector3(0.45, 0.025, 0.025), cr.position)
	var hf := MetalCraft.haft(ctx, cr, head.id, rod.id)
	ToolUseSystem.hold(ctx, cr, int(hf["id"]), "one")
	var cr2: Creature = ctx.creatures[ids[1]]
	cr2.position = at.call(2.2)
	cr2.heading = atan2(-float(dd.x), -float(dd.y))
	ctx.earthworks.add_bulk(at.call(5.0, 0.9), "ore_rock", 60.0, 293.15, 0.1)
	for k in 3:
		var f: MaterialPiece = mk.call("malachite", "lump", Vector3(0.12, 0.1, 0.11), at.call(4.4 + 0.3 * k, 0.15 * (k % 2)))
		f.label = "Malachit"
	for k2 in [2, 4]:
		var pr: MaterialPiece = mk.call("wood", "rod", Vector3(1.0, 0.07, 0.07), at.call(float(k2)))
		ctx.earthworks.stability.add_prop(pr, Vector3i((cc + dd * k2).x, gg, (cc + dd * k2).y))
	for id in ids.slice(2):
		var c3: Creature = ctx.creatures[id]
		c3.position = nav.near_ground(at.call(-0.6, 1.7 if id == ids[2] else -1.9), at.call(0.0))
		c3.heading = atan2(float(dd.x), float(dd.y))
	ctx.executor.request(cr.id, "dig", 0, ta.cell_center(Vector3i((cc + dd * (len + 1)).x, gg + 1, (cc + dd * (len + 1)).y)), {"cell": [(cc + dd * (len + 1)).x, gg + 1, (cc + dd * (len + 1)).y]})
	for i in 24:
		life.step(1.0 / 60.0)
	ctx.rebuild_spatial_hash()
	for i in 30:
		lw._process(0.05)
		await process_frame
	var yaw_out := atan2(-float(dd.x), -float(dd.y))
	var tgt: Vector3 = at.call(0.6) + Vector3(0, 0.7, 0)
	await _shot(lw, tgt, 4.4, yaw_out + 0.1, _free_pitch(ctx, tgt, 4.4, yaw_out + 0.1), a[0])
	lw.selected_id = cr.id
	lw.toggle_section()
	await _shot(lw, at.call(4.2) + Vector3(0, 0.3, 0), 4.6, yaw_out + 0.3, -0.92, a[1])
	print("BILDER fertig")
	quit()
