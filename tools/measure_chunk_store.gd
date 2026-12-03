extends SceneTree
## Alpha 1.2 AP1 (M1a, M1b): Messung der Speicher-Chunks. Vergleicht das dichte Feld von Alpha 1.1 mit
## Speicher-Chunks 8³, 16³ und 32³: Speicherbedarf (Pool, homogene Chunks, kompakte Form) und Zugriffszeiten
## (Zufallszugriff get_cell, set_cell, Spaltenoberkante aller Spalten, Quader-Kopie für den Netzbau, Prüfsumme).
##   godot --headless --path . -s res://tools/measure_chunk_store.gd -- [--gross]
## Ohne --gross: Karte „Lichtung“ (64 × 32 × 64). Mit --gross zusätzlich ein Gelände 288 × 96 × 288 Zellen
## (144 × 48 m, Größe der geplanten Standardkarte) aus demselben Generator mit höherem Grundniveau.
## Nur Messung, ändert nichts. Bericht: Konsole und user://chunk_store_report.txt.

const SHIFTS := [Vector3i(3, 3, 3), Vector3i(4, 4, 4), Vector3i(5, 5, 5)]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var gross := OS.get_cmdline_user_args().has("--gross")
	var db := DefinitionDB.new()
	db.load_all()
	var sim := Simulation.new()
	root.add_child(sim)
	sim.initialize()
	sim.set_physics_process(false)
	var pal := VoxelPalette.new()
	pal.load_config(db.config("voxel_palette"), sim.materials)
	var lines: Array = []
	lines.append("Messung Speicher-Chunks (Alpha 1.2 AP1), %s, Godot %s, %d Kerne" % [Time.get_datetime_string_from_system(true), Engine.get_version_info()["string"], OS.get_processor_count()])
	var cfgs: Array = [["Lichtung 64×32×64", db.config("world").duplicate(true)]]
	if gross:
		var g: Dictionary = db.config("world").duplicate(true)
		g["size_cells"] = [288, 96, 288]
		g["base_height_cells"] = 40
		g["water_level_cells"] = 38
		g["stone_above_cells"] = 48
		g["lake"] = {"center": [200, 180], "radius_cells": 22, "floor_cells": 32}
		g["start_area"] = {"center": [90, 100], "radius_cells": 9}
		g["hill_amplitude_cells"] = 16
		cfgs.append(["Gelände 288×96×288 (144 × 48 m)", g])
	for c in cfgs:
		var t0 := Time.get_ticks_usec()
		var gen := WorldGenerator.generate(c[1], pal, 12345)
		var gen_ms := (Time.get_ticks_usec() - t0) / 1000.0
		var base: VoxelData = gen["data"]
		var dense := base.to_dense()
		lines.append("")
		lines.append("== %s: %d Zellen, Erzeugung (16³) %.0f ms, Prüfsumme %s" % [c[0], dense.size(), gen_ms, base.hash_sha256().substr(0, 16)])
		lines.append(_measure_dense(base.size, dense, pal.solid))
		for sh in SHIFTS:
			var d := VoxelData.new(base.size, base.cell_size, sh)
			d.from_dense(dense)
			lines.append(_measure_store(d, pal.solid, dense))
	var txt := "\n".join(lines)
	print(txt)
	var f := FileAccess.open("user://chunk_store_report.txt", FileAccess.WRITE)
	if f:
		f.store_string(txt + "\n")
	quit(0)


func _rand_cells(size: Vector3i, n: int) -> PackedInt32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var out := PackedInt32Array()
	for i in n:
		out.append(rng.randi_range(0, size.x - 1))
		out.append(rng.randi_range(0, size.y - 1))
		out.append(rng.randi_range(0, size.z - 1))
	return out


func _measure_dense(size: Vector3i, cells: PackedByteArray, solid: PackedByteArray) -> String:
	var pts := _rand_cells(size, 200000)
	var t0 := Time.get_ticks_usec()
	var s := 0
	for i in range(0, pts.size(), 3):
		var x := pts[i]
		var y := pts[i + 1]
		var z := pts[i + 2]
		if x >= 0 and y >= 0 and z >= 0 and x < size.x and y < size.y and z < size.z:
			s += cells[x + size.x * (y + size.y * z)]
	var get_ns := (Time.get_ticks_usec() - t0) * 1000.0 / 200000.0
	t0 = Time.get_ticks_usec()
	for z in size.z:
		for x in size.x:
			for y in range(size.y - 1, -1, -1):
				if solid[cells[x + size.x * (y + size.y * z)]] == 1:
					s += y
					break
	var top_ms := (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(cells)
	hc.finish()
	var hash_ms := (Time.get_ticks_usec() - t0) / 1000.0
	return "  dicht (Alpha 1.1): Speicher %d kB | get_cell %.0f ns | Spaltenoberkante alle Spalten %.1f ms | Prüfsumme %.1f ms (%d)" % [cells.size() / 1024, get_ns, top_ms, hash_ms, s % 7]


func _measure_store(d: VoxelData, solid: PackedByteArray, ref: PackedByteArray) -> String:
	var size := d.size
	var pts := _rand_cells(size, 200000)
	var t0 := Time.get_ticks_usec()
	var s := 0
	for i in range(0, pts.size(), 3):
		s += d.get_cell(pts[i], pts[i + 1], pts[i + 2])
	var get_ns := (Time.get_ticks_usec() - t0) * 1000.0 / 200000.0
	t0 = Time.get_ticks_usec()
	for z in size.z:
		for x in size.x:
			s += d.column_top(x, z, solid)
	var top_ms := (Time.get_ticks_usec() - t0) / 1000.0
	# Quader-Kopie wie der Netzbau (Darstellungs-Chunks 16 × 32 × 16)
	var rd := Vector3i(16, 32, 16)
	t0 = Time.get_ticks_usec()
	var nbox := 0
	for cz in range(0, size.z, rd.z):
		for cy in range(0, size.y, rd.y):
			for cx in range(0, size.x, rd.x):
				s += d.copy_box(Vector3i(cx, cy, cz), rd).size()
				nbox += 1
	var box_ms := (Time.get_ticks_usec() - t0) / 1000.0 / maxf(1.0, float(nbox))
	t0 = Time.get_ticks_usec()
	var h := d.hash_sha256()
	var hash_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var e := d.duplicate_data()
	t0 = Time.get_ticks_usec()
	for i in range(0, 30000, 3):
		e.set_cell(pts[i], pts[i + 1], pts[i + 2], 4)
	var set_ns := (Time.get_ticks_usec() - t0) * 1000.0 / 10000.0
	var st := d.memory_stats(true)
	var same := d.to_dense() == ref
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(ref)
	var same_hash := hc.finish().hex_encode() == h
	return "  Chunks %d³: Pool %d kB + Index %d kB (%d Chunks, %d homogen = %.0f %%) | kompakt %d kB | get_cell %.0f ns | set_cell %.0f ns | Spaltenoberkante %.1f ms | Quader 16×32×16 %.2f ms | Prüfsumme %.1f ms | gleich: %s" % [
		d.chunk_dims.x, int(st["pool"]) / 1024, int(st["index"]) / 1024, int(st["chunks"]), int(st["uniform"]),
		100.0 * float(st["uniform"]) / maxf(1.0, float(st["chunks"])), int(st["packed"]) / 1024, get_ns, set_ns, top_ms, box_ms, hash_ms,
		"ja" if same and same_hash else "NEIN"]
