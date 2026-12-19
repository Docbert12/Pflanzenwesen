extends SceneTree
## Entwicklerwerkzeug (Alpha 1.3): Bildschirmfoto der Spielszene auf einer Karte im Jahreslauf – zeigt die
## Kopfzeile mit Datum, Uhrzeit, Temperatur, Wetter, Wind und Mond. Mit Grafik ausführen, nicht --headless:
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_sky.gd -- [--map=lichtung_jahreslauf] [--secs=20] [--advance=0] [--name=himmel]
## --advance=SEKUNDEN: rechnet die Simulation vor der Aufnahme so viele Sekunden ohne Darstellung weiter (z. B. 345 → 21 Uhr).
## --day=N --tod=0…1: stellt die Uhr für die Aufnahme auf Spieltag N (0 = erster) und Tageszeit (nur für Bilder – die Welt wird dabei nicht weitergerechnet).
## --lapse=2|5|10: schaltet vor den letzten Bildern den Zeitraffer ein (Kopfzeile zeigt gewünschtes und erreichtes Tempo).
## --cell=0.25 [--side=48]: dieselbe Karte mit anderer Blockgröße (und Seitenlänge in Metern), nur im Speicher (nur Generator landschaft_v1).
## --target=X,Z: Kamera auf diesen Ort der Karte richten (Meter), Standard ist der Lebensbaum.
## --weather=klar|heiter|bewoelkt|regen|gewitter: stellt für die Aufnahme diese Wetterlage ein. --pitch= --yaw= --distance=: Kamera.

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
	if _arg("cell", "") != "":
		var mt2 := mt.with_cell_size(float(_arg("cell", "0.5")), float(_arg("side", "-1")))
		if not mt2.errors.is_empty():
			printerr("ERROR: ", "; ".join(mt2.errors))
			quit(2)
			return
		LivingWorld.pending["template"] = mt2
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
	if lw.life != null:
		var c := lw.life.ctx
		if _arg("day", "") != "":
			lw.life.sim.clock.sim_time_s = c.day_night.calendar.time_at(int(_arg("day", "0")), float(_arg("tod", "0.5")))
		var wk := _arg("weather", "")
		if wk != "" and c.climate != null and c.climate.enabled:
			var ws: WeatherSystem = c.climate.weather
			ws.kind = wk
			ws.until_t = c.now() + 100000.0
			ws.cloud = float(ws.p["kinds"][wk]["cloud"])
			ws.rain_mm_h = float(ws.p["kinds"][wk]["rain_mm_h"])
			ws.wind_m_s = float(ws.p["kinds"][wk]["wind_m_s"])
		if _arg("target", "") != "":
			var tp := _arg("target", "").split(",")
			if tp.size() == 2:
				var tc := c.terrain.world_to_cell(Vector3(float(tp[0]), 0.0, float(tp[1])))
				lw.camera.target = Vector3(float(tp[0]), c.terrain.surface_y_m(tc.x, tc.z) + 0.5, float(tp[1]))
		if _arg("pitch", "") != "":
			lw.camera.pitch = float(_arg("pitch", "-0.5"))
		if _arg("yaw", "") != "":
			lw.camera.yaw = float(_arg("yaw", "0.6"))
		if _arg("distance", "") != "":
			lw.camera.distance = float(_arg("distance", "20"))
		lw.camera._apply()
		var lapse := int(_arg("lapse", "1"))
		while lapse > 1 and lw.time_lapse != lapse and LivingWorld.TIME_LAPSE_STEPS.has(lapse):
			lw.cycle_time_lapse()
		for i in (240 if lapse > 1 else 90):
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
