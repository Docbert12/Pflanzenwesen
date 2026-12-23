extends SceneTree
## Alpha 1.5 AP12 (Abnahme A8): Rechenzeit des Ökosystems im echten Spiel auf einer großen Karte – mit Wesen, Takt 1/60 s.
## godot --headless --path . -s res://tools/oekologie_grosse_karte.gd -- [karte=tal_256] [wesen=50] [spielstunden=3] [vorlauf_tage=0]
## Vorlauf: so viele Spieltage nur Welt, Klima und Pflanzen in Schritten von 2 s (ohne Wesenverhalten), damit Gräser und
## Kräuter sich vorher ausbreiten; danach wird mit Wesen im normalen Takt gemessen.
## Ausgabe: Pflanzen (nah/fern), Ökosystem je Takt Ø/Maximum, ganzer Simulationstakt Ø/99 %/Maximum, Bilanz, Prüfung.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var map_id := str(a[0]) if a.size() > 0 else "tal_256"
	var pop := int(a[1]) if a.size() > 1 else 50
	var hours := float(a[2]) if a.size() > 2 else 3.0
	var pre_days := float(a[3]) if a.size() > 3 else 0.0
	var db := DefinitionDB.new()
	db.load_all()
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	root.add_child(sim)
	root.add_child(world)
	root.add_child(objs)
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	sim.settings["initial_population"] = pop
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs)
	var t_new := Time.get_ticks_msec()
	life.sim.settings["fixed_population"] = true      # Alpha 1.6 (D21): Messung mit 50 Wesen wie bisher
	var r := life.new_game(int(db.config("world").get("seed", 12345)), map_id)
	if not r.get("ok", false):
		print("FEHLER ", r)
		quit(1)
		return
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	var e := pm.eco
	var dn: DayNightSystem = life.ctx.day_night
	print("Karte %s (%.0f × %.0f m), Profil %s, Wesen %d, Pflanzen %d, Raster %d × %d, neues Spiel %d ms" % [map_id, e.map_w_m, e.map_d_m, e.profile, life.ctx.creatures.size(), e.plants.size(), e.gw, e.gh, Time.get_ticks_msec() - t_new])
	if pre_days > 0.0:
		var keep := {}
		for id in life.ctx.creatures:
			keep[id] = life.ctx.creatures[id].behavior_enabled
			life.ctx.creatures[id].behavior_enabled = false
		var t_pre := Time.get_ticks_msec()
		while life.ctx.now() < pre_days * dn.day_length_s:
			life.step(2.0)
		for id in keep:
			life.ctx.creatures[id].behavior_enabled = keep[id]
		print("Vorlauf %.1f Spieltage in %.1f s: Pflanzen %d (lebend %d), gekeimt %d, Ausläufer %d" % [pre_days, (Time.get_ticks_msec() - t_pre) / 1000.0, e.plants.size(), e.living_count(), int(e.book["germinated"]), int(e.book["runners"])])
	life.modules.reset_timing()
	var dt := 1.0 / 60.0
	var steps := int(round(hours * dn.day_length_s / 24.0 / dt))
	var eco_us: Array = []
	var all_us: Array = []
	var t_end_wall := Time.get_ticks_msec()
	for i in steps:
		var t0 := Time.get_ticks_usec()
		life.step(dt)
		all_us.append(Time.get_ticks_usec() - t0)
	var rep: Dictionary = life.modules.timing_report()["modules"]
	var er: Dictionary = rep.get("ecology.plants", {})
	all_us.sort()
	var sum := 0.0
	for u in all_us:
		sum += float(u)
	var near := 0
	for id in e.plants:
		if e.is_near((e.plants[id] as Plant).position):
			near += 1
	var b := e.balance(life.ctx.foods)
	var alive := 0
	for id in life.ctx.creatures:
		if life.ctx.creatures[id].alive:
			alive += 1
	print("Gemessen %.1f Spielstunden (%d Takte) in %.1f s: Pflanzen %d (nah %d, fern %d), Wesen lebend %d" % [hours, steps, (Time.get_ticks_msec() - t_end_wall) / 1000.0, e.plants.size(), near, e.plants.size() - near, alive])
	print("Ökosystem je Takt: Ø %.3f ms, max %.2f ms (Messzeit, %d Aufrufe); Anteil %.1f %%" % [float(er.get("avg_ms", 0.0)), float(er.get("max_ms", 0.0)), int(er.get("calls", 0)), 100.0 * float(er.get("share", 0.0))])
	print("Simulationstakt gesamt: Ø %.2f ms, 99 %% %.2f ms, max %.2f ms" % [sum / maxf(1.0, all_us.size()) / 1000.0, float(all_us[int(all_us.size() * 0.99)]) / 1000.0, float(all_us[-1]) / 1000.0])
	var top: Array = []
	for mid in rep:
		if typeof(rep[mid]) == TYPE_DICTIONARY and (rep[mid] as Dictionary).has("avg_ms"):
			top.append([float(rep[mid]["avg_ms"]), str(mid), float(rep[mid]["max_ms"])])
	top.sort()
	top.reverse()
	var parts: Array = []
	for i in mini(6, top.size()):
		parts.append("%s %.3f (max %.1f)" % [top[i][1], top[i][0], top[i][2]])
	print("Module Ø ms je Takt: " + " · ".join(parts))
	print("Bilanz Trockenmasse %s kg, Stickstoff %s kg; Prüfung %s" % [str(b["dm_err"]), str(b["n_err"]), str(life.modules.audit_all())])
	life.dispose()
	quit(0)
