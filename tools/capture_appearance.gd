extends SceneTree
## Alpha 1.7 (D22): Bilder zum Anderssein aus der Spielszene. GESTELLT für das Bild: Plätze und Charaktere sind gesetzt, der Einbau kommt
## aus dem Göttermenü; welche Haltung jeder Betrachter entwickelt, rechnet das Spiel.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_appearance.gd -- <ziel_szene.png> <ziel_menue.png>

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


## Ebener, trockener Platz mit möglichst wenig Pflanzen in 3 m Umkreis und freier Sicht nach vorn (+z, dort steht die Kamera).
func _open_spot(life: LifeSimulation) -> Vector3:
	var ctx := life.ctx
	var plants: Array = life.modules.get_module("ecology.plants").eco.plants.values()
	var best := Vector3.ZERO
	var bs := INF
	var size := ctx.terrain.size_cells()
	var cs := ctx.terrain.cell_size()
	for gx in range(8, size.x - 8, 2):
		for gz in range(8, size.z - 12, 2):
			var p := Vector3(gx * cs, 0, gz * cs)
			var h := ctx.terrain.surface_height(gx, gz)
			var bad := 0.0
			for dx in range(-5, 6):
				for dz in range(-5, 10):
					var hh := ctx.terrain.surface_height(gx + dx, gz + dz)
					bad += 2.0 * absf(hh - h)
					if not ctx.nav.is_walkable(Vector2i(gx + dx, gz + dz)) or life.world.water.depth_m(gx + dx + size.x * (gz + dz)) > 0.01:
						bad += 6.0
			for pl in plants:
				var d := Vector2(pl.position.x - p.x, pl.position.z - p.z - 1.6).length()
				if d < 3.0:
					bad += 2.5
			if bad < bs:
				bs = bad
				best = p
	return best


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": "lichtung_jahreslauf", "start_population": 5}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture.json"
	root.add_child(lw)
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	var life := lw.life
	var ctx := life.ctx
	var sc := MindScenarios.new(life.db)
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for id in ids:
		ctx.creatures[id].behavior_enabled = false
	var x: Creature = ctx.creatures[ids[0]]
	var spot := _open_spot(life)
	print("Platz: ", spot)
	sc.place(life, x, spot)
	var chars := [[0.9, 0.2], [0.2, 0.9], [0.8, 0.25], [0.25, 0.85], [0.75, 0.3]]
	var others: Array = []
	for i in range(1, ids.size()):
		var o: Creature = ctx.creatures[ids[i]]
		o.personality.values["neugier"] = chars[(i - 1) % 5][0]
		o.personality.values["vorsicht"] = chars[(i - 1) % 5][1]
		var ang: float = [-1.35, -0.72, 0.72, 1.35][i - 1]
		var p := x.position + Vector3(sin(ang), 0, -cos(ang)) * 1.45
		sc.place(life, o, p)
		others.append(o)
	for i in 60 * 3:
		life.step(DT)
	for part in [["brust", "copper"], ["stirn", "stone"], ["arm_l", "copper"], ["arm_r", "copper"]]:
		print(ctx.interventions.execute({"kind": "build_in", "target_id": x.id, "slot": part[0], "material_id": part[1]})["message"])
	for i in 60 * 50:
		life.step(DT)
	x.heading = 0.0
	for o in others:
		var g: Dictionary = o.relations.rel.get(x.id, {}).get("regard", {})
		print("#%d %s" % [o.id, AppearanceSystem.text(g, ctx.m("appearance")) if not g.is_empty() else "keine Haltung"])
		if not g.is_empty() and str(g["cat"]) != "":
			ctx.executor.request(o.id, "show_regard", x.id, null, {"haltung": g["cat"], "stärke": absf(float(g["r"])), "an": g["why"]})
	for i in 66:
		life.step(DT)
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	var cam := lw.camera
	cam.target = x.position + Vector3(0, 0.6, -0.2)
	cam.distance = 2.6
	cam.yaw = 0.0
	cam.pitch = -0.22
	cam._apply()
	for n in lw.plant_views.nodes.values() + lw.plant_views.spot_nodes.values():
		var q: Vector3 = (n as Node3D).global_position - x.position      # Pflanzen zwischen Kamera und Wesen für das Bild ausblenden
		if absf(q.x) < 2.6 and q.z > -0.6 and q.z < 3.6:
			(n as Node3D).visible = false
	for i in 14:          # Bewegung bis zur vollen Geste (Animationszeit, ohne die Simulation weiterzudrehen)
		lw._process(0.09)
	lw.set_process(false)
	for i in others.size():        # Beschriftungen auseinanderziehen
		var lb: Label3D = lw.social_labels.get(others[i].id, null)
		if lb != null:
			lb.position.y += 0.28 if i in [1, 2] else -0.12
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(str(a[0]) if a.size() > 0 else "user://alpha17_anderssein.png")
	# Göttermenü mit Vorschau
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = true
	lw.set_process(true)
	lw.select(others[0].id)
	lw.toggle_god_menu()
	lw._god.set_kind("build_in")
	lw._god._target_mode.select(0)
	lw._god._slot.select(1)
	lw._god._inlay_mat.select(1)
	lw._god.refresh_preview()
	for i in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(str(a[1]) if a.size() > 1 else "user://alpha17_goettermenue_einbau.png")
	print("gespeichert")
	quit(0)
