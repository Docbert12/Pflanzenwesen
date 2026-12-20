extends SceneTree
## Entwicklerwerkzeug (Alpha 1.4, AP10): Bildschirmfoto der Lebenssimulation mit dem Hinweis am Mauszeiger (Block
## unter dem Zeiger) und den Balken für den Arbeitsfortschritt. Ein Wesen gräbt mit einem Grabstock an einer Zelle;
## der Mauszeiger steht auf dieser Zelle. Mit Grafik ausführen (xvfb), nicht --headless.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_block_ui.gd
## Ausgabe: user://screenshot_oberflaeche.png

func _initialize() -> void:
	_run.call_deferred()


func life_flat(ctx: LifeContext, col: Vector2i) -> bool:
	var g := ctx.nav.ground[col.x + ctx.nav.w * col.y]
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var c := col + Vector2i(dx, dz)
			if not ctx.nav.in_bounds(c) or ctx.nav.ground[c.x + ctx.nav.w * c.y] != g:
				return false
	return true


func _run() -> void:
	root.size = Vector2i(1600, 900)
	LivingWorld.pending = {"mode": "new"}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture_oberflaeche.json"
	root.add_child(lw)
	for i in 60 * 5:
		await physics_frame
	var ctx := lw.life.ctx
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for id in ids:
		ctx.creatures[id].behavior_enabled = false
	var cr: Creature = ctx.creatures[ids[0]]
	var ta := ctx.terrain
	var cs := ta.cell_size()
	# freie, ebene Stelle: keine Nahrungsquelle im Umkreis von 3 m, kein anderes Wesen im Umkreis von 2 m
	var best := cr.position
	for r in range(4, 40):
		var found := false
		for k in 16:
			var ang := TAU * float(k) / 16.0
			var p := cr.position + Vector3(cos(ang), 0, sin(ang)) * float(r) * 0.5
			var col := ctx.nav.world_to_col(p)
			if not ctx.nav.in_bounds(col) or not ctx.nav.is_walkable(col):
				continue
			var ok := true
			for fid in ctx.foods:
				ok = ok and ctx.distance_xz(p, ctx.foods[fid].position) > 3.0
			for oid in ctx.creatures:
				ok = ok and (oid == cr.id or ctx.distance_xz(p, ctx.creatures[oid].position) > 2.0)
			if ok and life_flat(ctx, col):
				best = ctx.nav.col_center(col)
				found = true
				break
		if found:
			break
	cr.position = best
	ctx.rebuild_spatial_hash()
	var c0 := ta.world_to_cell(cr.position)
	# Grabstock in die Hand, eine Zelle vor dem Wesen angraben; eine zweite Zelle teilweise verdichten
	var rp: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.6, 0.035, 0.035), ctx.sim.thermal.ambient_temperature_k, cr.position, "bild", "Grabstock")
	ToolUseSystem.hold(ctx, cr, (rp["piece"] as MaterialPiece).id)
	var dig_c := Vector3i(c0.x + 1, ta.surface_height(c0.x + 1, c0.z) - 1, c0.z)
	var ew: EarthworksSystem = ctx.earthworks
	ew.apply_work(dig_c, ew.required_j(ta.type_at(dig_c)) * 0.45, cr.id, cr.position)
	var heap := ew.add_bulk(cr.position + Vector3(-0.6, 0, 0.4), "soil", 300.0, ctx.sim.thermal.ambient_temperature_k, 1.0)
	var bc := Vector3i(c0.x - 1, ta.surface_height(c0.x - 1, c0.z + 2), c0.z + 2)
	ew.apply_build(bc, heap.id, ew.required_build_j(lw.life.world.palette.id_of("soil")) * 0.7, cr.id)
	lw.select(cr.id)
	lw.camera.target = cr.position + Vector3(0.1, 0.3, 0.3)
	lw.camera.distance = 3.4
	lw.camera.pitch = -0.7
	lw.camera._apply()
	for i in 10:
		await physics_frame
	var sp := lw.camera.unproject_position(ta.cell_center(dig_c) + Vector3(0, cs * 0.5, 0))
	root.warp_mouse(sp)
	for i in 30:
		await process_frame
	lw._refresh_block_tip()
	lw._refresh_work_marks()
	if not lw._block_tip.visible:
		# Kein Mauszeiger unter xvfb: Hinweis so setzen, wie er beim Zeigen auf diese Stelle erscheint
		var o := lw.camera.project_ray_origin(sp)
		var d := lw.camera.project_ray_normal(sp)
		lw._block_tip.text = lw.block_tip_text(o, d)
		lw._block_tip.visible = true
		for i in 2:
			await process_frame
		lw._block_tip.position = Vector2(minf(sp.x + 16.0, 1600.0 - lw._block_tip.size.x - 8.0), sp.y + 18.0)
	for i in 3:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("user://screenshot_oberflaeche.png")
	print("gespeichert: ", lw._block_tip.text)
	quit(0)
