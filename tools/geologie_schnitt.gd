extends SceneTree
## Schnittbild durch den Untergrund einer Karte (Alpha 1.4, AP2): eine senkrechte Scheibe entlang x (bei festem z)
## als PNG – jede Zelle ein Farbfeld in der Farbe ihres Blocktyps, Wasser bis zum Wasserspiegel, Funde als Punkte.
## Dazu eine Textdatei mit den Farben (für die Legende). Misst und zeichnet – stellt nichts ein.
## godot --headless --path . -s res://tools/geologie_schnitt.gd -- [--map=insel] [--seed=N] [--z=ZELLE] [--x0=0] [--x1=-1] [--scale=4] [--ymin=ZELLE] [--name=schnitt]
## Ausgabe: user://schnitt_<name>.png und user://schnitt_<name>.txt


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
	var tpl := MapTemplate.load_id(_arg("map", "insel"))
	if not tpl.errors.is_empty():
		print("FEHLER: ", "; ".join(tpl.errors))
		quit(2)
		return
	var seed := int(_arg("seed", str(tpl.default_seed)))
	var palette := VoxelPalette.new()
	var mats := MaterialRegistry.new()
	mats.load_directory("res://data/materials")
	palette.load_config(db.config("voxel_palette"), mats)
	var gen := LandscapeGenerator.generate(tpl.world_cfg(db.config("world")), palette, seed)
	var data: VoxelData = gen["data"]
	var pl: Dictionary = gen["plan"]
	var size := data.size
	var z := clampi(int(_arg("z", str(size.z / 2))), 0, size.z - 1)
	var x0 := clampi(int(_arg("x0", "0")), 0, size.x - 1)
	var x1 := int(_arg("x1", "-1"))
	x1 = size.x if x1 < 0 else clampi(x1, x0 + 1, size.x)
	var sc := maxi(1, int(_arg("scale", "4")))
	var heights: PackedInt32Array = gen["heights"]
	var water: PackedFloat64Array = gen["water"]
	var wl: int = pl["wl"]
	var ymax := wl + 2
	var ymin := size.y
	for x in range(x0, x1):
		ymax = maxi(ymax, heights[x + size.x * z] + 2)
		ymin = mini(ymin, heights[x + size.x * z])
	ymin = maxi(0, mini(ymin, wl) - 14)
	if _arg("ymin", "") != "":
		ymin = clampi(int(_arg("ymin", "0")), 0, ymax - 1)   # z. B. --ymin=0: bis zum Grundgestein
	ymax = mini(size.y, ymax)
	var img := Image.create((x1 - x0) * sc, (ymax - ymin) * sc, false, Image.FORMAT_RGB8)
	var sky := Color("#CFE6F7")
	var sea := Color("#3A7BD5")
	img.fill(sky)
	var fcfg: Dictionary = (pl["geo"] as Dictionary).get("finds", {})
	var find_col := {"flint": Color("#2B2B33"), "fossil": Color("#7A5C3E"), "malachite": Color("#1FA36B"), "native_copper": Color("#C86A2A"), "ochre": Color("#D9A21B"), "tin_ore": Color("#4A4A4A"), "gold": Color("#FFD400")}
	var used := {}
	var found := {}
	for x in range(x0, x1):
		var k := x + size.x * z
		var h := heights[k]
		var placer := GeologyModel.is_placer(data.geo[k]) if data.has_geology() else false
		for y in range(ymin, ymax):
			var col := sky
			if y < h:
				var t := data.get_cell(x, y, z)
				col = palette.colors[t]
				used[t] = true
			elif water[k] > 0.0 and y < (wl if h < wl else h + int(round(water[k] / (data.cell_size * data.cell_size * data.cell_size)))):
				col = sea
			img.fill_rect(Rect2i((x - x0) * sc, (ymax - 1 - y) * sc, sc, sc), col)
			if y < h and not fcfg.is_empty():
				var f := GeologyModel.find_at(fcfg, seed, x, y, z, str(palette.types[data.get_cell(x, y, z)].get("key", "")), placer)
				if f != "":
					found[f] = int(found.get(f, 0)) + 1
					var q := maxi(1, sc / 2)
					img.fill_rect(Rect2i((x - x0) * sc + (sc - q) / 2, (ymax - 1 - y) * sc + (sc - q) / 2, q, q), find_col.get(f, Color.BLACK))
	var name := _arg("name", "schnitt")
	img.save_png("user://schnitt_%s.png" % name)
	var lines: Array = []
	lines.append("map=%s seed=%d z=%d x0=%d x1=%d ymin=%d ymax=%d scale=%d cell_m=%s wl=%d" % [tpl.id, seed, z, x0, x1, ymin, ymax, sc, str(data.cell_size), wl])
	var ids: Array = used.keys()
	ids.sort()
	for t in ids:
		lines.append("block;%s;#%s" % [str(palette.types[t].get("name", "?")), palette.colors[t].to_html(false)])
	lines.append("block;Wasser;#%s" % sea.to_html(false))
	var kinds := GeologyModel.find_kinds()
	for f in found:
		lines.append("find;%s;#%s;%d" % [str(kinds[f].get("name", f)), (find_col.get(f, Color.BLACK) as Color).to_html(false), found[f]])
	var fa := FileAccess.open("user://schnitt_%s.txt" % name, FileAccess.WRITE)
	fa.store_string("\n".join(lines) + "\n")
	print("\n".join(lines))
	quit(0)
