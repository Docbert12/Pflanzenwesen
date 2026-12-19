extends SceneTree
## Entwicklerwerkzeug (Alpha 1.3): Bildschirmfoto der Spielszene auf einer Karte im Jahreslauf – zeigt die
## Kopfzeile mit Datum, Uhrzeit, Temperatur, Wetter, Wind und Mond. Mit Grafik ausführen, nicht --headless:
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_sky.gd -- [--map=lichtung_jahreslauf] [--secs=20] [--advance=0] [--name=himmel]
## --advance=SEKUNDEN: rechnet die Simulation vor der Aufnahme so viele Sekunden ohne Darstellung weiter (z. B. 345 → 21 Uhr).

func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return def


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var map_id := _arg("map", "lichtung_jahreslauf")
	var secs := float(_arg("secs", "20"))
	var mt := MapTemplate.load_id(map_id)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": map_id, "seed": mt.default_seed}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture_sky.json"
	root.add_child(lw)
	for i in int(secs * 60.0):
		await physics_frame
	var adv := float(_arg("advance", "0"))
	if adv > 0.0 and lw.life != null:
		for i in int(adv * 60.0):
			lw.life.step(1.0 / 60.0)
		for i in 30:
			await physics_frame
	for i in 4:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	var path := "user://screenshot_%s.png" % _arg("name", "himmel")
	img.save_png(path)
	print("gespeichert: ", ProjectSettings.globalize_path(path))
	if lw.life != null:
		var ctx := lw.life.ctx
		print("Kopfzeile: ", ctx.day_night.date_text(ctx.now()), " · ", ctx.day_night.clock_text(ctx.now()), " · ", ctx.climate.weather_text(), " · ", ctx.day_night.sky_text(ctx.now()))
	quit(0)
