extends SceneTree
## Entwicklerwerkzeug (Alpha 1.3): schreibt Jahreslauf-Werte (Tageslicht, Temperatur, Mond) und den Sternenhimmel
## einer Welt als JSON – Grundlage für Diagramme und Sternkarten in der Doku.
## godot --headless --path . -s res://tools/export_sky_data.gd -- [--seed=12345] [--lat=50] [--out=user://himmel.json]

func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return def


func _run() -> void:
	var db := DefinitionDB.new()
	db.load_all()
	var dn := DayNightSystem.new()
	dn.setup(db.config("life"))
	dn.setup_climate(db.config("climate"))
	dn.world_seed = int(_arg("seed", "12345"))
	dn.apply_profile("jahreslauf", {"sky": {"latitude_deg": float(_arg("lat", "50"))}})
	var m := ClimateModel.new()
	m.setup(db.config("climate").get("temperature", {}))
	var cal := dn.calendar
	var days: Array = []
	for d in cal.days_per_year():
		var yf := (float(d) + 0.5) / float(cal.days_per_year())
		var tmin := 999.0
		var tmax := -999.0
		for i in 48:
			var v := m.air_base_c(dn.sky, yf, float(i) / 48.0)
			tmin = minf(tmin, v)
			tmax = maxf(tmax, v)
		var t := cal.time_at(d, 0.0)
		days.append({"day": d + 1, "season": cal.season_name(cal.time_at(d, 0.5)), "daylight_h": dn.sky.day_length_h(yf), "light_sum": dn.sky.daily_light(yf) * PI,
			"t_mean": m.day_mean_c(dn.sky, yf), "t_min": tmin, "t_max": tmax, "water_c": m.water_c(dn.sky, yf), "moon": dn.moon_phase_name(t), "moon_illum": dn.moon_illumination(t)})
	var out := {"latitude_deg": dn.sky.latitude_deg, "axial_tilt_deg": dn.sky.axial_tilt_deg, "seed": dn.world_seed, "days": days,
		"stars": dn.stars.stars, "constellations": dn.stars.constellations, "pole_star": dn.stars.pole_star}
	var f := FileAccess.open(_arg("out", "user://himmel.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "", true, true))
	f.close()
	print("geschrieben: ", ProjectSettings.globalize_path(_arg("out", "user://himmel.json")))
	quit(0)
