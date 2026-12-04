extends SceneTree
## Alpha 1.2 AP3b (M1a, M6a/b): Messung der Darstellungs-Chunks auf einer Landschaft in der Größe der geplanten
## Standardkarte (144 × 48 × 144 m bei 0,5 m = 288 × 96 × 288 Zellen, Generator landschaft_v1).
## Je Chunkmaß: Netzauftrag (Felder, Hintergrund) je Chunk Ø/max, Übergabe im Hauptthread (Netz + Kollision)
## Ø/max, Flächen je Chunk, leere Chunks, Chunks und Gesamtzeit für den Sichtbereich (48 m), dazu die Wanduhrzeit
## für den Sichtbereich mit dem WorkerThreadPool (4 Aufträge) gegen einen Thread.
##   godot --headless --path . -s res://tools/measure_render_chunks.gd -- [--klein]
## --klein: 96 × 24 × 96 m (schneller). Nur Messung, ändert nichts. Bericht: Konsole und user://render_chunk_report.txt.

const DIMS := [Vector3i(16, 16, 16), Vector3i(16, 32, 16), Vector3i(32, 16, 32), Vector3i(32, 32, 32)]
const RADIUS_M := 48.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var klein := OS.get_cmdline_user_args().has("--klein")
	var db := DefinitionDB.new()
	db.load_all()
	var sim := Simulation.new()
	root.add_child(sim)
	sim.initialize()
	sim.set_physics_process(false)
	var pal := VoxelPalette.new()
	pal.load_config(db.config("voxel_palette"), sim.materials)
	var size_m := Vector3(96, 24, 96) if klein else Vector3(144, 48, 144)
	var t := MapTemplate.new()
	t.id = "messung"
	t.raw = {"schema_version": 1, "id": "messung", "cell_size_m": 0.5, "size_m": [size_m.x, size_m.y, size_m.z], "seed": 12345,
		"generator": "landschaft_v1", "generator_version": 1,
		"biomes": {"Wald": 0.35, "Wiese": 0.3, "Berg": 0.1, "Seeufer": 0.1, "Pilzwald": 0.15},
		"start_area": {"biome": "Wiese", "near_water": true, "radius_m": 4.5}, "generator_params": {}}
	t._read()
	var cfg := t.world_cfg(db.config("world"))
	var t0 := Time.get_ticks_msec()
	var gen := LandscapeGenerator.generate(cfg, pal, 12345)
	var data: VoxelData = gen["data"]
	var lines: Array = []
	lines.append("Messung Darstellungs-Chunks (Alpha 1.2 AP3b), %s, Godot %s, %d Kerne" % [Time.get_datetime_string_from_system(true), Engine.get_version_info()["string"], OS.get_processor_count()])
	lines.append("Landschaft %d × %d × %d m (%d × %d × %d Zellen à 0,5 m), Erzeugung %d ms, Sichtbereich %.0f m um das Startgebiet" % [size_m.x, size_m.y, size_m.z, data.size.x, data.size.y, data.size.z, Time.get_ticks_msec() - t0, RADIUS_M])
	var tc: Vector3i = gen["tree_cell"]
	var center := Vector2(data.cell_center(tc).x, data.cell_center(tc).z)
	lines.append("| Chunkmaß | Zellen | Chunks gesamt | im Sichtbereich | leer | Schnappschuss Ø/max ms (Hauptthread) | Auftrag Ø ms | Auftrag max ms | Übergabe Ø ms | Übergabe max ms | Flächen Ø | Sichtbereich 1 Thread ms | Sichtbereich Pool (4) ms |")
	lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for d in DIMS:
		var dims: Vector3i = d
		var nx := int(ceil(float(data.size.x) / dims.x))
		var ny := int(ceil(float(data.size.y) / dims.y))
		var nz := int(ceil(float(data.size.z) / dims.z))
		var keys: Array = []
		for cz in nz:
			for cx in nx:
				var x0 := float(cx * dims.x) * data.cell_size
				var z0 := float(cz * dims.z) * data.cell_size
				var dx := maxf(0.0, maxf(x0 - center.x, center.x - (x0 + dims.x * data.cell_size)))
				var dz := maxf(0.0, maxf(z0 - center.y, center.y - (z0 + dims.z * data.cell_size)))
				if sqrt(dx * dx + dz * dz) > RADIUS_M:
					continue
				for cy in ny:
					keys.append(Vector3i(cx, cy, cz))
		var jobs: Array = []
		var chs: Array = []
		var snap_ms := 0.0
		var snap_max := 0.0
		for k in keys:
			var ch := VoxelChunk.new()
			ch.setup(k, dims)
			chs.append(ch)
			var s0 := Time.get_ticks_usec()
			jobs.append(ch.make_job(data, pal))
			var sd := (Time.get_ticks_usec() - s0) / 1000.0
			snap_ms += sd
			snap_max = maxf(snap_max, sd)
		# ein Thread: Aufträge nacheinander, dazu Übergabe
		var job_ms := 0.0
		var job_max := 0.0
		var com_ms := 0.0
		var com_max := 0.0
		var faces := 0
		var empty := 0
		var ts := Time.get_ticks_usec()
		for i in jobs.size():
			var a := Time.get_ticks_usec()
			var arr := VoxelChunk.run_job(jobs[i])
			var b := Time.get_ticks_usec()
			chs[i].apply_job_result(arr)
			var c := Time.get_ticks_usec()
			job_ms += (b - a) / 1000.0
			job_max = maxf(job_max, (b - a) / 1000.0)
			com_ms += (c - b) / 1000.0
			com_max = maxf(com_max, (c - b) / 1000.0)
			faces += int(arr["faces"])
			if int(arr["faces"]) == 0:
				empty += 1
		var single_ms := (Time.get_ticks_usec() - ts) / 1000.0
		# Pool: höchstens 4 Aufträge gleichzeitig, Übergabe im Hauptthread
		var tp := Time.get_ticks_usec()
		var next := 0
		var running: Array = []
		while next < jobs.size() or not running.is_empty():
			while next < jobs.size() and running.size() < 4:
				var out := {}
				var job: Dictionary = jobs[next]
				var task := WorkerThreadPool.add_task(func(): out["arrays"] = VoxelChunk.run_job(job))
				running.append([task, out, next])
				next += 1
			var still: Array = []
			for r in running:
				if WorkerThreadPool.is_task_completed(int(r[0])):
					WorkerThreadPool.wait_for_task_completion(int(r[0]))
					chs[int(r[2])].apply_job_result(r[1]["arrays"])
				else:
					still.append(r)
			running = still
			if not running.is_empty():
				OS.delay_usec(100)
		var pool_ms := (Time.get_ticks_usec() - tp) / 1000.0
		var n := maxi(1, jobs.size())
		lines.append("| %d × %d × %d | %d | %d | %d | %d | %.2f / %.2f | %.2f | %.2f | %.2f | %.2f | %d | %.0f | %.0f |" % [dims.x, dims.y, dims.z, dims.x * dims.y * dims.z, nx * ny * nz, jobs.size(), empty,
			snap_ms / maxi(1, jobs.size()), snap_max, job_ms / n, job_max, com_ms / n, com_max, faces / n, single_ms, pool_ms])
		for ch in chs:
			ch.free()
	lines.append("Auftrag = Netzfelder im Hintergrund (kein Hauptthread). Übergabe = ArrayMesh + Kollisionsform im Hauptthread; das Budget je Bild (max_commits_per_frame) begrenzt die Übergaben.")
	var txt := "\n".join(lines)
	print(txt)
	var f := FileAccess.open("user://render_chunk_report.txt", FileAccess.WRITE)
	if f != null:
		f.store_string(txt + "\n")
	sim.queue_free()
	quit(0)
