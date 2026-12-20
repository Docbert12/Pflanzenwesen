extends SceneTree
## Alpha 1.5 AP9: Rechenzeit des Ökosystems – alles auf einmal je Stunde gegen Abschnitte und Fernsimulation.
## godot --headless --path . -s res://tools/oekologie_last.gd -- [pflanzen=3000] [karte_m=128] [csv=/tmp/oeko_last.csv]

func _initialize() -> void:
	_run.call_deferred()


func _model(n: int, size_m: float, db: DefinitionDB, near_all: int) -> EcologySystem:
	var e := EcologySystem.new()
	var cfg := EcologySystem.load_config()
	# gemessen wird das Rechnen der vorhandenen Pflanzen: ohne Keimung und Ausläufer bleibt ihre Zahl gleich
	for fid in cfg["forms"]:
		var fm: Dictionary = cfg["forms"][fid]
		if fm.has("seed"):
			fm["seed"]["germ_per_bioday"] = 0.0
		if fm.has("runner"):
			fm["runner"]["per_bioday"] = 0.0
	for sid in cfg["species"]:
		if (cfg["species"][sid] as Dictionary).has("runner"):
			cfg["species"][sid]["runner"]["per_bioday"] = 0.0
		if (cfg["species"][sid] as Dictionary).has("seed"):
			cfg["species"][sid]["seed"]["germ_per_bioday"] = 0.0
	e.setup(cfg, EcologySystem.CYCLE, size_m, size_m, 25.0, 365.0 / 32.0)
	for sid in cfg["species"]:
		e.species(str(sid), db.get_def("plants", str(sid)))
	for fid in ["N001", "N002", "N004", "N005"]:
		e.set_food_water(fid, float(db.get_def("food", fid).get("water_content", 0.0)))
	e.env_light = func(t: float) -> float: return maxf(0.0, sin(TAU * (fmod(t / 600.0, 1.0) - 0.25)))
	e.env_season = func(_t: float) -> int: return 1
	e.env_season_frac = func(_t: float) -> float: return 0.5
	e.env_air_c = func(_p: Vector3) -> float: return 18.0
	e.env_soil_c = func() -> float: return 14.0
	e.env_moist = func(_p: Vector3) -> float: return 0.7
	e.env_wind = func() -> Vector2: return Vector2(2, 0)
	if near_all == 1:
		e.env_near_points = func() -> Array: return [Vector3(size_m * 0.5, 0, size_m * 0.5)]
		e.p["near_radius_m"] = size_m
	elif near_all == 0:
		e.env_near_points = func() -> Array: return []
	e.init_soil(Callable())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var kinds := ["P011", "P011", "P011", "P012", "P013", "P007"]
	for i in n:
		var pos := Vector3(rng.randf() * size_m, 0, rng.randf() * size_m)
		e.add_plant(kinds[i % kinds.size()], pos, Vector2i(-1, -1), rng, null, "reif", 1)
	e.begin_balance({})
	return e


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 3000
	var size_m := float(a[1]) if a.size() > 1 else 128.0
	var csv_path := str(a[2]) if a.size() > 2 else "/tmp/oeko_last.csv"
	var db := DefinitionDB.new()
	db.load_all()
	var led := ResourceLedger.new()
	# (1) alles auf einmal (ein Schritt aller Pflanzen je Stunde, wie bis AP8)
	var e0 := _model(n, size_m, db, 1)
	var once: Array = []
	for h in 3:
		var t0 := Time.get_ticks_usec()
		e0.step_plants(float(h + 1) * 25.0, 1.0, {}, led)
		once.append((Time.get_ticks_usec() - t0) / 1000.0)
	# (2) Abschnitte, alles nah; (3) Abschnitte, alles fern
	var rows: Array = []
	for mode in [1, 0]:
		var e := _model(n, size_m, db, mode)
		e.done_slot = 0
		e._update_near()
		var sph := e.slots_per_h
		for s in sph * 13:
			var t1 := Time.get_ticks_usec()
			e.run_due((float(e.done_slot + 1) + 0.001) * e.slot_seconds(), {}, led)
			if s >= sph:
				rows.append([mode, s - sph, (Time.get_ticks_usec() - t1) / 1000.0])
	var f := FileAccess.open(csv_path, FileAccess.WRITE)
	f.store_line("modus;abschnitt;ms")
	for v in once:
		f.store_line("einmal;0;%s" % str(v))
	for r in rows:
		f.store_line("%s;%d;%s" % ["nah" if int(r[0]) == 1 else "fern", int(r[1]), str(r[2])])
	f.close()
	var sph2 := float(EcologySystem.load_config().get("slots_per_hour", 12))
	var sums := {"nah": [0.0, 0.0], "fern": [0.0, 0.0]}
	for r in rows:
		var k := "nah" if int(r[0]) == 1 else "fern"
		sums[k][0] = float(sums[k][0]) + float(r[2])
		sums[k][1] = maxf(float(sums[k][1]), float(r[2]))
	print("Pflanzen %d, Karte %.0f m: alles auf einmal Ø %.1f ms je Stunde; Abschnitte nah: Ø %.2f ms, höchstens %.2f ms je Abschnitt (%.1f ms je Stunde); fern: Ø %.2f ms, höchstens %.2f ms (%.1f ms je Stunde)" % [
		n, size_m, (once[1] + once[2]) / 2.0, float(sums["nah"][0]) / (12.0 * sph2), float(sums["nah"][1]), float(sums["nah"][0]) / 12.0,
		float(sums["fern"][0]) / (12.0 * sph2), float(sums["fern"][1]), float(sums["fern"][0]) / 12.0])
	quit(0)
