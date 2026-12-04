extends SceneTree
## Alpha 1.2 (AP6): Wegsuche quer über eine Karte messen – feine Suche (Knotenlimit wie im Spiel und
## ohne Limit) gegen hierarchische Suche (kalt = Cluster erst bauen, warm = zwischengespeichert).
## godot --headless --path . -s res://tools/measure_navigation.gd -- [--map=weite_landschaft] [--seed=777] [--pairs=6] [--ohne-optimum]
## Bericht: user://navigation_report.txt

var lines: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _p(s: String) -> void:
	print(s)
	lines.append(s)


func _run() -> void:
	var map_id := "weite_landschaft"
	var seed_v := 777
	var pairs := 6
	var optimum := true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			map_id = a.substr(6)
		elif a.begins_with("--seed="):
			seed_v = int(a.substr(7))
		elif a.begins_with("--pairs="):
			pairs = int(a.substr(8))
		elif a == "--ohne-optimum":
			optimum = false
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
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs, AIService.disabled())
	var t0 := Time.get_ticks_usec()
	var r := life.new_game(seed_v, map_id)
	if not r.get("ok", false):
		print("Fehler: ", r)
		quit(1)
		return
	var nav := life.ctx.nav
	_p("Wegsuche – Karte %s, Startwert %d, %d × %d Spalten à %.2f m (neues Spiel %.1f s)" % [map_id, seed_v, nav.w, nav.d, nav.cell, (Time.get_ticks_usec() - t0) / 1e6])
	_p("hierarchisch: %s, Cluster %d × %d Spalten, lokale Grenze %d Spalten, Knotenlimit fein %d, Portalknoten-Limit %d" % [str(nav.hierarchical), nav.cluster_cols, nav.cluster_cols, nav.local_search_cols, nav.max_expansions, nav.max_abstract])
	nav.set_hierarchical(true)
	var pts := _pick_points(nav, pairs * 2)
	var sums := {"cold": 0.0, "warm": 0.0, "n": 0}
	for i in range(0, pts.size() - 1, 2):
		var a: Vector2i = pts[i]
		var b: Vector2i = pts[i + 1]
		var tf := Time.get_ticks_usec()
		var flat := nav._find_path_flat(a, b, 0.0)
		var ms_flat := (Time.get_ticks_usec() - tf) / 1000.0
		nav.invalidate_all()
		var tc := Time.get_ticks_usec()
		var hc := nav.find_path(a, b, 0.0)
		var ms_cold := (Time.get_ticks_usec() - tc) / 1000.0
		var tw := Time.get_ticks_usec()
		var hw := nav.find_path(a, b, 0.0)
		var ms_warm := (Time.get_ticks_usec() - tw) / 1000.0
		var valid := nav.check_path(a, hw["path"]) if hw["ok"] else "-"
		var line := "%s → %s (Luftlinie %.0f m): fein (Limit %d) %s in %.1f ms; hierarchisch kalt %s %.1f ms, warm %.1f ms, %d Schritte, Kosten %.1f, Prüfung %s" % [
			str(a), str(b), Vector2(a).distance_to(Vector2(b)) * nav.cell, nav.max_expansions, str(flat["code"]), ms_flat,
			str(hc["code"]), ms_cold, ms_warm, (hw["path"] as Array).size(), nav.path_cost(a, hw["path"]) if hw["ok"] else 0.0, "ok" if valid == "" else valid]
		if optimum and hw["ok"]:
			var to := Time.get_ticks_usec()
			var opt := nav._astar(a, b, 0.0, nav.size_classes["mittel"], Rect2i(0, 0, nav.w, nav.d), 1 << 30)
			var ms_opt := (Time.get_ticks_usec() - to) / 1000.0
			if opt["ok"]:
				line += "; Optimum (fein ohne Limit, %.0f ms, %d Knoten) %.1f → Verhältnis %.3f" % [ms_opt, int(opt["expansions"]), nav.path_cost(a, opt["path"]), nav.path_cost(a, hw["path"]) / maxf(0.001, nav.path_cost(a, opt["path"]))]
		_p(line)
		if hw["ok"]:
			sums["cold"] += ms_cold
			sums["warm"] += ms_warm
			sums["n"] += 1
	var nc: NavClusters = nav.hier.get("mittel")
	if int(sums["n"]) > 0:
		_p("Mittel über %d gefundene Wege: kalt %.1f ms, warm %.1f ms" % [int(sums["n"]), sums["cold"] / sums["n"], sums["warm"] / sums["n"]])
	if nc != null:
		_p("Cluster: %s" % str(nc.stats))
	_p("Statistik Wegsuche: %s" % str(nav.stats))
	var f := FileAccess.open("user://navigation_report.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(lines) + "\n")
	life.dispose()
	quit(0)


## Begehbare Punkte, möglichst weit auseinander: Paare aus gegenüberliegenden Bereichen der Karte.
func _pick_points(nav: NavigationService, n: int) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var tries := 0
	while out.size() < n and tries < 100000:
		tries += 1
		var a := Vector2i(rng.randi_range(0, nav.w - 1), rng.randi_range(0, nav.d - 1))
		if not nav.is_walkable(a):
			continue
		if out.size() % 2 == 1:
			var prev: Vector2i = out[out.size() - 1]
			if Vector2(prev).distance_to(Vector2(a)) < 0.6 * nav.w:
				continue
		out.append(a)
	return out
