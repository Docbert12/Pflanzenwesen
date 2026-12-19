extends SceneTree
## Bestandsaufnahme der Geologie einer Karte (Alpha 1.4, AP2): erzeugt die Welt aus Vorlage und Startwert und
## zählt Gestein, Deckschichten, Tonlinsen, Erzbänder und Funde. Misst – stellt nichts ein.
## godot --headless --path . -s res://tools/observe_geology.gd -- [--map=insel] [--seed=N] [--finds=1] [--version=N] [--out=user://geologie_report.txt]
## --finds=0: Funde nicht zählen (schneller).


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return def


func _run() -> void:
	var map_id := _arg("map", "insel")
	var db := DefinitionDB.new()
	db.load_all()
	var tpl := MapTemplate.load_id(map_id)
	if not tpl.errors.is_empty():
		print("FEHLER: ", "; ".join(tpl.errors))
		quit(2)
		return
	if _arg("version", "") != "":
		tpl.use_generator_version(int(_arg("version", "0")))   # z. B. --version=1: die Karte ohne Geologie (wie Alpha 1.3)
	var seed := int(_arg("seed", str(tpl.default_seed)))
	var palette := VoxelPalette.new()
	var mats := MaterialRegistry.new()
	mats.load_directory("res://data/materials")
	palette.load_config(db.config("voxel_palette"), mats)
	var cfg := tpl.world_cfg(db.config("world"))
	var t0 := Time.get_ticks_msec()
	var gen := LandscapeGenerator.generate(cfg, palette, seed)
	var ms := Time.get_ticks_msec() - t0
	var data: VoxelData = gen["data"]
	var pl: Dictionary = gen["plan"]
	var size := data.size
	var lines: Array = []
	lines.append("Geologie der Karte „%s“ (%s), Startwert %d, Generator %s Version %d, Profil „%s“" % [tpl.name, map_id, seed, tpl.generator, tpl.generator_version, tpl.geology_profile])
	lines.append("Größe %d × %d × %d Zellen (%.0f × %.0f m), erzeugt in %d ms" % [size.x, size.y, size.z, size.x * data.cell_size, size.z * data.cell_size, ms])
	var cols := size.x * size.z
	var n := {"limestone": 0, "lens": 0, "ore": 0, "placer": 0, "sand_top": 0, "ore_top": 0, "limestone_top": 0, "land": 0, "water": 0}
	var water: PackedFloat64Array = gen["water"]
	for k in cols:
		var w := data.geo[k] if data.has_geology() else 0
		var d := GeologyModel.describe(w)
		if d["rock"] == "limestone": n["limestone"] += 1
		if int(d["lens_t"]) > 0: n["lens"] += 1
		if int(d["ore_t"]) > 0: n["ore"] += 1
		if d["placer"]: n["placer"] += 1
		if d["top"] == "sand": n["sand_top"] += 1
		if d["top"] == "ore_rock": n["ore_top"] += 1
		if d["top"] == "limestone": n["limestone_top"] += 1
		if water[k] > 0.0: n["water"] += 1
		else: n["land"] += 1
	lines.append("Spalten: %d, davon Land %d, unter Wasser %d" % [cols, n["land"], n["water"]])
	for key in ["limestone", "sand_top", "lens", "ore", "placer", "limestone_top", "ore_top"]:
		lines.append("  %-14s %7d Spalten = %5.1f %%" % [key, n[key], 100.0 * float(n[key]) / float(cols)])
	var by_type := {}
	var finds := {}
	var count_finds := _arg("finds", "1") == "1"
	var fcfg: Dictionary = (pl["geo"] as Dictionary).get("finds", {})
	var heights: PackedInt32Array = gen["heights"]
	for z in size.z:
		for x in size.x:
			var k := x + size.x * z
			var placer := GeologyModel.is_placer(data.geo[k]) if data.has_geology() else false
			for y in heights[k]:
				var t := data.get_cell(x, y, z)
				by_type[t] = int(by_type.get(t, 0)) + 1
				if count_finds and not fcfg.is_empty():
					var f := GeologyModel.find_at(fcfg, seed, x, y, z, str(palette.types[t].get("key", "")), placer)
					if f != "":
						finds[f] = int(finds.get(f, 0)) + 1
	var total := 0
	for t in by_type:
		total += int(by_type[t])
	lines.append("Zellen (fest): %d" % total)
	var ids: Array = by_type.keys()
	ids.sort()
	for t in ids:
		lines.append("  %-22s %9d = %5.2f %%" % [str(palette.types[t].get("name", "?")), by_type[t], 100.0 * float(by_type[t]) / float(total)])
	if count_finds:
		lines.append("Funde (Einschlüsse, je Zelle höchstens einer):")
		var kinds := GeologyModel.find_kinds()
		var fk: Array = finds.keys()
		fk.sort()
		for f in fk:
			lines.append("  %-22s %7d" % [str(kinds[f].get("name", f)), finds[f]])
		if fk.is_empty():
			lines.append("  keine")
	lines.append("Prüfsumme der Zellen: %s" % data.hash_sha256().substr(0, 16))
	var text := "\n".join(lines)
	print(text)
	var f := FileAccess.open(_arg("out", "user://geologie_report.txt"), FileAccess.WRITE)
	if f != null:
		f.store_string(text + "\n")
	quit(0)
