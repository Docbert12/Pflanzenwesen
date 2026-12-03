extends SceneTree
## Probe des Generators landschaft_v1 (Alpha 1.2, AP2): erzeugt eine Karte aus einer Vorlage im Speicher,
## misst die Zeit, zählt Biome, Pflanzen, Wasser und schreibt optional ein Übersichtsbild (PNG, Biomfarben).
## godot --headless --path . -s res://tools/probe_landscape.gd -- [--size=96,24,96] [--cell=0.5] [--seed=12345] [--png=user://landschaft.png]

const COLORS := {"Wald": Color("#2e7d32"), "Wiese": Color("#9ccc65"), "Berg": Color("#9e9e9e"), "Seeufer": Color("#d7ccc8"), "Pilzwald": Color("#6d4c41")}

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var size_m := Vector3(96, 24, 96)
	var cell := 0.5
	var seed_v := 12345
	var png := ""
	var biomes := {"Wald": 0.35, "Wiese": 0.3, "Berg": 0.1, "Seeufer": 0.1, "Pilzwald": 0.15}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			var s := a.substr(7).split(",")
			size_m = Vector3(float(s[0]), float(s[1]), float(s[2]))
		elif a.begins_with("--cell="):
			cell = float(a.substr(7))
		elif a.begins_with("--seed="):
			seed_v = int(a.substr(7))
		elif a.begins_with("--png="):
			png = a.substr(6)
	var t := MapTemplate.new()
	t.id = "probe"
	t.raw = {"schema_version": 1, "id": "probe", "cell_size_m": cell, "size_m": [size_m.x, size_m.y, size_m.z], "seed": seed_v,
		"generator": "landschaft_v1", "generator_version": 1, "biomes": biomes,
		"start_area": {"biome": "Wiese", "near_water": true, "radius_m": 4.5}, "generator_params": {}}
	t._read()
	if not t.errors.is_empty():
		print("FEHLER ", t.errors)
		quit(1)
		return
	var db := DefinitionDB.new()
	db.load_all()
	var sim := Simulation.new()
	root.add_child(sim)
	sim.initialize()
	sim.set_physics_process(false)
	var pal := VoxelPalette.new()
	pal.load_config(db.config("voxel_palette"), sim.materials)
	var cfg := t.world_cfg(db.config("world"))
	print("Prüfung Vorlage: ", t.check_cfg(cfg))
	var t0 := Time.get_ticks_usec()
	var g := WorldGenerator.generate(cfg, pal, seed_v)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var d: VoxelData = g["data"]
	var water: PackedFloat64Array = g["water"]
	var wet := 0
	var vol := 0.0
	for w in water:
		if w > 0.0:
			wet += 1
		vol += w
	var h: PackedInt32Array = g["heights"]
	var lo := 1 << 30
	var hi := 0
	for v in h:
		lo = mini(lo, v)
		hi = maxi(hi, v)
	var kinds := {}
	for s in g["plant_spots"]:
		kinds[s["kind"]] = int(kinds.get(s["kind"], 0)) + 1
	print("Größe %s Zellen à %.2f m; Erzeugung %.0f ms; Höhen %d…%d Zellen; Wasserspalten %d (%.1f %%), %.1f m³" % [str(d.size), cell, ms, lo, hi, wet, 100.0 * wet / water.size(), vol])
	print("Biome: ", LandscapeGenerator.biome_shares(g))
	print("Start: ", g["start"], " Baum ", g["tree_cell"])
	print("Pflanzen %d: %s" % [g["plant_spots"].size(), str(kinds)])
	print("Speicher: ", d.memory_stats())
	print("Prüfsumme ", d.hash_sha256().substr(0, 16))
	if png != "":
		var img := Image.create(d.size.x, d.size.z, false, Image.FORMAT_RGB8)
		var names: Array = g["biome_names"]
		var b: PackedByteArray = g["biomes"]
		for z in d.size.z:
			for x in d.size.x:
				var k := x + d.size.x * z
				var c: Color = COLORS.get(names[b[k]] if b[k] < names.size() else "", Color.MAGENTA)
				c = c.darkened(clampf(0.5 - float(h[k]) / d.size.y, 0.0, 0.5))
				if water[k] > 0.0:
					c = Color("#1e88e5").darkened(0.2 if water[k] > cell * cell * cell * 1.5 else 0.0)
				img.set_pixel(x, z, c)
		var st: Dictionary = g["start"]
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				img.set_pixel(clampi(int(st["x"]) + dx, 0, d.size.x - 1), clampi(int(st["z"]) + dz, 0, d.size.z - 1), Color.RED)
		img.resize(d.size.x * 3, d.size.z * 3, Image.INTERPOLATE_NEAREST)
		img.save_png(png)
		print("Bild: ", ProjectSettings.globalize_path(png))
	quit(0)
