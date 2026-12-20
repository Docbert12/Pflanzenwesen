extends SceneTree
## Entwicklerwerkzeug (Alpha 1.5, AP10): Bildschirmfoto der Lebenssimulation auf der „Lichtung im Jahreslauf“ im
## Herbst des ersten Jahres – Pflanzen in Stufen und Phasen, Ökosystem-Übersicht mit Pflanzeninspektor.
## Die Simulation läuft vorher mit Schritten von 2 s bis zum gewünschten Tag (Wesen ohne eigenes Verhalten).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_ecology_ui.gd -- [tag=17.5]
## Ausgabe: user://screenshot_oekologie.png

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var day := float(a[0]) if a.size() > 0 else 17.2
	root.size = Vector2i(1600, 900)
	LivingWorld.pending = {"mode": "new", "map": "lichtung_jahreslauf"}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture_oekologie.json"
	root.add_child(lw)
	for i in 30:
		await physics_frame
	var life := lw.life
	var ctx := life.ctx
	for id in ctx.creatures:
		ctx.creatures[id].behavior_enabled = false
	get_root().get_tree().paused = false
	var t_end := day * ctx.day_night.day_length_s
	while ctx.now() < t_end:
		life.step(2.0)
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	# Kamera auf eine Stelle mit vielen Pflanzen: Rasterzelle mit den meisten Datensätzen im Umkreis
	var best := Vector3.ZERO
	var bn := -1
	for id in pm.eco.plants:
		var pl: Plant = pm.eco.plants[id]
		var n := 0
		for id2 in pm.eco.plants:
			if (pm.eco.plants[id2] as Plant).position.distance_to(pl.position) < 4.0:
				n += 1
		if n > bn:
			bn = n
			best = pl.position
	var cs := ctx.terrain.cell_size()
	var y := float(ctx.terrain.surface_height(int(best.x / cs), int(best.z / cs))) * cs
	lw.camera.target = Vector3(best.x, y + 0.3, best.z)
	lw.camera.distance = 7.5
	lw.camera.pitch = -0.6
	lw.camera.yaw = 0.9
	lw.camera._apply()
	lw.plant_views.refresh(lw.camera.target)
	# Inspektor: ein Strauch in der Nähe, sonst irgendeine Pflanze
	var pick := 0
	var pd := INF
	for id in pm.eco.plants:
		var pl2: Plant = pm.eco.plants[id]
		var d := pl2.position.distance_to(best)
		if (pl2.species == "P007" or pl2.species == "P008") and d < pd:
			pd = d
			pick = id
	# für das Bild: Liste der Wesen, Ereignisse und Mauszeiger-Hinweis aus (die Wesen haben ohne Verhalten nicht gegessen)
	lw._population.visible = false
	if lw._block_tip != null:
		lw._block_tip.visible = false
	lw._events.visible = false
	lw._eco_panel.plant_id = pick
	lw._eco_panel.visible = true
	lw._eco_panel.refresh(life, true)
	root.warp_mouse(Vector2(800, 30))      # Zeiger über der Leiste: kein Hinweis am Mauszeiger
	for i in 20:
		await process_frame
	lw._block_tip.visible = false
	lw._eco_panel.refresh(life, true)
	for i in 3:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("user://screenshot_oekologie.png")
	print("gespeichert, Tag %.1f, Pflanzen %d, Ansicht %s" % [ctx.now() / ctx.day_night.day_length_s, pm.eco.plants.size(), str(lw.plant_views.refresh(lw.camera.target))])
	quit(0)
