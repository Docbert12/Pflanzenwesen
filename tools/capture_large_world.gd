extends SceneTree
## Alpha 1.2 (AP10): Bildschirmfotos der großen Welt (Fernsicht, Übersichtskarte, Entwickleransicht).
## Mit Grafik ausführen, nicht --headless:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_large_world.gd -- [--map=weite_landschaft]
## Bilder: user://screenshot_gross_*.png. Software-Rendering (xvfb) – Bildzeiten hier sagen nichts über Grafikkarten.

func _initialize() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 4:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	var path := "user://screenshot_gross_%s.png" % name
	img.save_png(path)
	print("gespeichert: ", ProjectSettings.globalize_path(path))


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var map_id := "weite_landschaft"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			map_id = a.substr(6)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": map_id, "seed": 12345}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture_gross.json"
	root.add_child(lw)
	for i in 60 * 6:
		await physics_frame
	# 1. Blick über die Landschaft: nah genau, fern als Höhenfeld, Dunst am Horizont
	var cam := lw.camera
	cam.distance = 70.0
	cam.pitch = -0.32
	cam.yaw = 0.7
	cam._apply()
	for i in 90:
		await process_frame
	var frames: Array = []
	for i in 60:
		var t0 := Time.get_ticks_usec()
		await process_frame
		frames.append((Time.get_ticks_usec() - t0) / 1000.0)
	var s := 0.0
	for f in frames:
		s += f
	print("Bildzeit Ø %.1f ms über 60 Bilder (Software-Rendering, nicht aussagekräftig für Grafikkarten)" % (s / frames.size()))
	print("Fernsicht: ", lw.world.far.summary() if lw.world.far != null else "keine")
	print("Welt: ", WorldInfo.chunk_text(lw.life))
	await _shot("1_fernsicht")
	# 2. Übersichtskarte (Spielmodus)
	lw.toggle_map()
	lw._refresh_ui()
	await _shot("2_karte")
	# 3. Entwickleransicht der Karte (ausgewähltes Wesen: Erkundungswissen)
	lw.select(lw.life.ctx.creatures.keys()[0])
	lw.life.ctx.dev_mode = true
	lw._refresh_ui()
	await _shot("3_karte_entwickler")
	lw.life.ctx.dev_mode = false
	lw.toggle_map()
	# 4. Sprung über die Karte an den Rand: neue Gegend lädt, Fernsicht dahinter
	var data := lw.world.data
	var p := lw._map.map_to_world(Vector2(lw._map.img_size.x * 0.85, lw._map.img_size.y * 0.2))
	lw._on_map_point(p)
	cam.distance = 45.0
	cam._apply()
	for i in 240:
		await process_frame
	await _shot("4_sprung_rand")
	print("Welt nach dem Sprung: ", WorldInfo.chunk_text(lw.life), " · ", data.size)
	quit(0)
