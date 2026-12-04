extends SceneTree
## Alpha 1.2 AP11 (M5, W4, W17): Blockgrößenvergleich 0,50 m gegen 0,25 m bei gleicher physischer Kartengröße.
## Beide Welten entstehen aus derselben Vorlage (Standard: „Weite Landschaft“, Generator landschaft_v1, gleicher
## Startwert); nur `cell_size_m` (und auf Wunsch die Größe) wird im Speicher überschrieben – keine Datei in data/maps.
## Gemessen je Blockgröße (ohne Grafikkarte, Simulationsseite und Hauptthread-Kosten der Darstellung):
##   neues Spiel (Gelände, Profil, Sichtbereich, Navigation, 50 Wesen), Speicher (Zellspeicher, Profil, Prozess),
##   Netz + Kollision im Sichtbereich (Hauptthread am Stück und WorkerThreadPool mit Budget), Wasser je Schritt,
##   Wegsuche, Takt der Simulation mit 50 Wesen (Ø, 99 %, längster, je Modul), Bewegung der Wesen, Spielstand.
## Bildzeiten (Grafikkarte) misst die Messszene beim Nutzer (Startbildschirm → „Leistungsprobe“).
##   godot --headless --path . -s res://tools/measure_block_size.gd -- [--size=144] [--secs=30] [--cells=0.5,0.25] [--map=weite_landschaft]
## Bericht: Konsole und user://block_size_report.txt. Nur Messung – ändert nichts am Spiel.

const DT := 1.0 / 60.0


func _initialize() -> void:
	create_timer(3300.0, true, false, true).timeout.connect(func(): printerr("ABBRUCH: Zeitlimit"); quit(3))
	_run.call_deferred()


func _run() -> void:
	var size_m := -1.0
	var secs := 30.0
	var cells: Array = [0.5, 0.25]
	var map_id := "weite_landschaft"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			size_m = float(a.substr(7))
		elif a.begins_with("--secs="):
			secs = float(a.substr(7))
		elif a.begins_with("--cells="):
			cells = []
			for s in a.substr(8).split(","):
				cells.append(float(s))
		elif a.begins_with("--map="):
			map_id = a.substr(6)
	var base := MapTemplate.load_id(map_id)
	if not base.errors.is_empty():
		printerr(base.errors)
		quit(1)
		return
	var lines: Array = []
	lines.append("Pflanzenwesen – Blockgrößenvergleich (Alpha 1.2, AP11)")
	lines.append("Version %s · Godot %s · %s · %s · %d Prozessorkerne · %s" % [str(ProjectSettings.get_setting("application/config/version")), Engine.get_version_info()["string"], OS.get_name(),
		Time.get_datetime_string_from_system(), OS.get_processor_count(), "ohne Grafik (headless)" if DisplayServer.get_name() == "headless" else "mit Grafik: " + RenderingServer.get_video_adapter_name()])
	var rows: Array = []
	for cs in cells:
		var r := measure(base, float(cs), size_m, secs)
		rows.append(r)
		lines.append("")
		lines.append_array(r["lines"])
		print("\n".join(r["lines"]))
	if rows.size() >= 2:
		lines.append("")
		lines.append("Vergleich (Faktor = %.2f m gegen %.2f m):" % [float(rows[1]["cell"]), float(rows[0]["cell"])])
		lines.append("| Größe | %.2f m | %.2f m | Faktor |" % [float(rows[0]["cell"]), float(rows[1]["cell"])])
		lines.append("|---|---|---|---|")
		for key in rows[0]["vals"]:
			var a: float = float(rows[0]["vals"][key])
			var b: float = float(rows[1]["vals"].get(key, 0.0))
			lines.append("| %s | %s | %s | %s |" % [key, _fmt(a), _fmt(b), ("%.1f×" % (b / a)) if absf(a) > 1e-9 else "–"])
	var text := "\n".join(lines)
	print(text)
	var f := FileAccess.open("user://block_size_report.txt", FileAccess.WRITE)
	if f:
		f.store_string(text + "\n")
		f.close()
	print("\nBericht: ", ProjectSettings.globalize_path("user://block_size_report.txt"))
	quit(0)


static func _fmt(v: float) -> String:
	return ("%.0f" % v) if absf(v) >= 100.0 else ("%.2f" % v)


## Vorlage mit anderer Blockgröße (und ggf. Größe) im Speicher.
static func variant(base: MapTemplate, cell: float, size_m: float) -> MapTemplate:
	var raw: Dictionary = base.raw.duplicate(true)
	raw["id"] = "%s_%s" % [base.id, str(cell).replace(".", "_")]
	raw["listed"] = false
	raw["cell_size_m"] = cell
	if size_m > 0.0:
		raw["size_m"] = [size_m, float(base.size_m.y), size_m]
	var t := MapTemplate.new()
	t.id = str(raw["id"])
	t.raw = raw
	t._read()
	return t


func measure(base: MapTemplate, cell: float, size_m: float, secs: float) -> Dictionary:
	var out: Array = []
	var vals := {}
	var tmpl := variant(base, cell, size_m)
	if not tmpl.errors.is_empty():
		out.append("Blockgröße %.2f m: Vorlage ungültig: %s" % [cell, str(tmpl.errors)])
		return {"cell": cell, "lines": out, "vals": vals}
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
	world.set_process(false)
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs, AIService.disabled())
	var mem0 := Performance.get_monitor(Performance.MEMORY_STATIC)
	var t0 := Time.get_ticks_usec()
	var r := life.new_game(base.default_seed, "", tmpl)
	var t_new := (Time.get_ticks_usec() - t0) / 1000.0
	var mem1 := Performance.get_monitor(Performance.MEMORY_STATIC)
	out.append("── Blockgröße %.2f m: %s" % [cell, MapPreview.info_text(tmpl)])
	if not r.get("ok", false):
		out.append("  Neues Spiel FEHLGESCHLAGEN: %s" % str(r.get("message", life.errors)))
		life.dispose()
		for n in [sim, world, objs]:
			(n as Node).free()
		return {"cell": cell, "lines": out, "vals": vals}
	var data: VoxelData = world.data
	var ms := data.memory_stats()
	out.append("  Zellen %d × %d × %d = %.1f Mio. (dicht %.1f MB); neues Spiel %.0f ms, %d Wesen" % [data.size.x, data.size.y, data.size.z, data.size.x * data.size.y * data.size.z / 1e6,
		data.size.x * data.size.y * data.size.z / 1048576.0, t_new, life.ctx.creatures.size()])
	out.append("  Zellspeicher: Pool %.1f MB, Index %.1f MB, Profil %.1f MB, Speicher-Chunks %d (homogen %d, dicht %d, ungeladen %d); Prozess +%.0f MB" % [int(ms["pool"]) / 1048576.0,
		int(ms["index"]) / 1048576.0, int(ms["profile"]) / 1048576.0, int(ms["chunks"]), int(ms["uniform"]), int(ms["dense"]), int(ms["unloaded"]), (mem1 - mem0) / 1048576.0])
	vals["Zellen (Mio.)"] = data.size.x * data.size.y * data.size.z / 1e6
	vals["neues Spiel ms"] = t_new
	vals["Zellspeicher MB (Pool+Index+Profil)"] = (int(ms["pool"]) + int(ms["index"]) + int(ms["profile"])) / 1048576.0
	vals["Prozess nach neuem Spiel MB"] = (mem1 - mem0) / 1048576.0
	# Darstellung im Sichtbereich um den Lebensbaum: am Stück im Hauptthread, dann mit Pool und Budget
	var tc: Vector3i = world.generated["tree_cell"]
	var pts := [ChunkStreamer.point(data.cell_center(tc), float(world.render_p["render_radius_m"]))]
	world.mark_all_dirty()
	t0 = Time.get_ticks_usec()
	var n := world.flush_rebuilds()
	var t_mesh := (Time.get_ticks_usec() - t0) / 1000.0
	var faces := 0
	for ch in world.chunks.values():
		faces += int((ch as VoxelChunk).last_faces) if "last_faces" in ch else 0
	out.append("  Sichtbereich %.0f m: %d Darstellungs-Chunks à %s Zellen; Netz + Kollision am Stück (Hauptthread) %.0f ms, Ø %.2f ms je Chunk%s" % [float(world.render_p["render_radius_m"]),
		n, str(world.chunk_dims), t_mesh, t_mesh / maxf(n, 1), (", %d Flächen" % faces) if faces > 0 else ""])
	vals["Darstellungs-Chunks im Sichtbereich"] = n
	vals["Netz+Kollision Sichtbereich am Stück ms"] = t_mesh
	var rs0 := world.render_summary()
	world.mark_all_dirty()
	t0 = Time.get_ticks_usec()
	var rounds := world.finish_render(pts)
	var t_pool := (Time.get_ticks_usec() - t0) / 1000.0
	var rs1 := world.render_summary()
	var jobs := int(rs1["completed"]) - int(rs0["completed"])
	out.append("  mit WorkerThreadPool und Budget: %d Bilder (Runden) bis fertig, %.0f ms Wanduhr; Auftrag Ø %.2f ms, längster Auftrag %.2f ms, längste Übergabe %.2f ms" % [rounds, t_pool,
		(float(rs1["job_ms"]) - float(rs0["job_ms"])) / maxf(jobs, 1), float(rs1["max_job_ms"]), float(rs1["max_commit_ms"])])
	vals["Bilder bis Sichtbereich fertig (Budget)"] = rounds
	vals["Auftrag Netz Ø ms"] = (float(rs1["job_ms"]) - float(rs0["job_ms"])) / maxf(jobs, 1)
	vals["längste Übergabe ms (Hauptthread)"] = float(rs1["max_commit_ms"])
	# Wasser
	t0 = Time.get_ticks_usec()
	for i in 50:
		world.water.step(0.1)
	var t_w := (Time.get_ticks_usec() - t0) / 1000.0 / 50.0
	out.append("  Wasser: Ø %.2f ms je Schritt (%d Spalten, %.1f m³)" % [t_w, data.size.x * data.size.z, world.water.total()])
	vals["Wasser je Schritt ms"] = t_w
	# Wegsuche: Paare im Umkreis von 40 m um den Lebensbaum
	var nav := life.ctx.nav
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var rad := int(40.0 / cell)
	var walk: Array = []
	var tries := 0
	while walk.size() < 40 and tries < 20000:
		tries += 1
		var col := Vector2i(clampi(tc.x + rng.randi_range(-rad, rad), 0, data.size.x - 1), clampi(tc.z + rng.randi_range(-rad, rad), 0, data.size.z - 1))
		if nav.is_walkable(col):
			walk.append(col)
	var found := 0
	var worst := 0
	t0 = Time.get_ticks_usec()
	for i in range(0, walk.size() - 1, 2):
		var t1 := Time.get_ticks_usec()
		if nav.find_path(walk[i], walk[i + 1]).get("ok", false):
			found += 1
		worst = maxi(worst, Time.get_ticks_usec() - t1)
	var pairs := walk.size() / 2
	var t_nav := (Time.get_ticks_usec() - t0) / 1000.0
	out.append("  Wegsuche (≤ 40 m um den Lebensbaum): %d Strecken, %d gefunden, Ø %.1f ms, längste %.1f ms" % [pairs, found, t_nav / maxf(pairs, 1), worst / 1000.0])
	vals["Wegsuche Ø ms"] = t_nav / maxf(pairs, 1)
	# Simulation
	var start_pos := {}
	for c in life.ctx.creatures.values():
		start_pos[(c as Creature).id] = (c as Creature).position
	life.modules.reset_timing()
	life.perf = {"ticks": 0, "last_tick_us": 0, "sum_us": 0, "max_us": 0, "window": []}
	var ticks: Array = []
	var w0 := Time.get_ticks_msec()
	for i in int(secs / DT):
		life.step(DT)
		ticks.append(int(life.perf["last_tick_us"]))
	var wall := (Time.get_ticks_msec() - w0) / 1000.0
	ticks.sort()
	var avg := float(life.perf["sum_us"]) / maxf(float(life.perf["ticks"]), 1.0) / 1000.0
	var p99 := float(ticks[int(ticks.size() * 0.99)]) / 1000.0
	var moved := 0
	var dist := 0.0
	for c in life.ctx.creatures.values():
		var cr: Creature = c
		var d := (cr.position - (start_pos.get(cr.id, cr.position) as Vector3)).length()
		dist += d
		if d > 2.0:
			moved += 1
	var ps := life.population_summary()
	out.append("  Simulation %.0f s mit %d Wesen: %.1f s Rechenzeit; Takt Ø %.2f ms · 99 %% %.2f ms · längster %.1f ms; %d Wesen > 2 m bewegt (Ø %.1f m); %d lebend; Prüfung %s" % [secs,
		life.ctx.creatures.size(), wall, avg, p99, float(life.perf["max_us"]) / 1000.0, moved, dist / maxf(life.ctx.creatures.size(), 1), int(ps["alive"]), "ohne Befund" if life.audit().is_empty() else str(life.audit().slice(0, 2))])
	vals["Takt Ø ms"] = avg
	vals["Takt 99 % ms"] = p99
	vals["Wesen > 2 m bewegt"] = moved
	var rep := life.modules.timing_report()
	var mods: Dictionary = rep["modules"]
	var keys: Array = mods.keys()
	keys.sort_custom(func(a, b): return float(mods[a]["avg_ms"]) > float(mods[b]["avg_ms"]))
	var top: Array = []
	for mid in keys.slice(0, 5):
		top.append("%s Ø %.2f / max %.1f ms" % [mid, float(mods[mid]["avg_ms"]), float(mods[mid]["max_ms"])])
	out.append("  teuerste Module: " + "; ".join(top))
	# Spielstand
	var path := "user://saves/_block_size.json"
	t0 = Time.get_ticks_usec()
	var sv := SaveManager.save(life, path)
	var t_save := (Time.get_ticks_usec() - t0) / 1000.0
	var bytes := FileAccess.get_file_as_bytes(path).size()
	out.append("  Spielstand %.0f kB, Speichern %.0f ms – %s" % [bytes / 1024.0, t_save, "in Ordnung" if sv["ok"] else "FEHLER"])
	vals["Spielstand kB"] = bytes / 1024.0
	for ext in ["", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ext))
	out.append("  Arbeitsspeicher (statisch) danach %.0f MB" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0))
	life.dispose()
	for nd in [sim, world, objs]:
		(nd as Node).free()
	return {"cell": cell, "lines": out, "vals": vals}
