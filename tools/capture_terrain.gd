extends SceneTree
## Bildschirmfoto einer Grabstelle (Alpha 1.4, AP3): startet eine Karte, hebt neben dem Startplatz eine Grube
## über das Erdarbeiten-System aus (echte Mengen: Haufen, Funde), stellt Wesen mit Werkzeug an den Rand und
## lässt sie graben. Für Bilder und Sichtkontrolle – kein Test.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_terrain.gd -- \
##     [--map=huegelland] [--side=96] [--secs=3] [--pit=3] [--depth=4] [--distance=9] [--pitch=-0.65] [--yaw=0.7] [--name=grabstelle]
##     [--scene=bau]  zusätzlich: aus dem Abraum einen Wall setzen (echte Mengen), ein Wesen trägt eine Ladung, eines stampft


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return def


func _run() -> void:
	root.size = Vector2i(1600, 900)
	var map_id := _arg("map", "huegelland")
	var mt := MapTemplate.load_id(map_id)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": map_id, "seed": int(_arg("seed", str(mt.default_seed)))}
	if _arg("side", "") != "":
		LivingWorld.pending["template"] = mt.with_cell_size(mt.cell_size_m, float(_arg("side", "96")))
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture_terrain.json"
	root.add_child(lw)
	for i in int(float(_arg("secs", "3")) * 60.0):
		await physics_frame
	var life := lw.life
	var ctx := life.ctx
	var ta := ctx.terrain
	var ew: EarthworksSystem = ctx.earthworks
	var cs := ta.cell_size()
	# trockene, ebene Stelle nahe der Mitte der Wesen
	var mid := Vector3.ZERO
	var n := 0
	for id in ctx.creatures:
		mid += (ctx.creatures[id] as Creature).position
		n += 1
	mid /= float(maxi(n, 1))
	var c0 := ta.world_to_cell(mid)
	var half := int(_arg("pit", "3")) / 2
	var site := Vector3i(-1, -1, -1)
	for ring in range(2, 60):
		for dz in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if site.x >= 0 or maxi(absi(dx), absi(dz)) != ring:
					continue
				var x := c0.x + dx
				var z := c0.z + dz
				if not ta.column_in_bounds(x - half - 12, z - half - 3) or not ta.column_in_bounds(x + half + 3, z + half + 3):
					continue
				var h := ta.surface_height(x, z)
				var ok := h * cs > float(ta.water_level_cells()) * cs + 2.5
				for ez in range(-half - 2, half + 6):
					for ex in range(-half - 11, half + 4):
						ok = ok and absi(ta.surface_height(x + ex, z + ez) - h) <= 1 and ta.water_depth_m(x + ex, z + ez) <= 0.0
				if ok:
					site = Vector3i(x, h, z)
	if site.x < 0:
		printerr("ERROR: keine geeignete Stelle gefunden")
		quit(2)
		return
	# Pflanzen an der Stelle stören den Abbau (sie stünden auf der Zelle) – die Grube rückt nicht, die Zelle bleibt stehen
	var depth := int(_arg("depth", "4"))
	var drop := Vector3((site.x - half - 9 + 0.5) * cs, ta.surface_y_m(site.x - half - 9, site.z), (site.z + 0.5) * cs)
	var dug := 0
	for layer in depth:
		for ez in range(-half, half + 1):
			for ex in range(-half, half + 1):
				var x := site.x + ex
				var z := site.z + ez
				# Stufen: eine Seite der Grube bleibt als Treppe stehen
				if ex == half and layer >= 1 or ex == half - 1 and layer >= 3:
					continue
				var top := ta.surface_height(x, z) - 1
				if top < site.y - 1 - layer:
					continue
				var r := ew.excavate(Vector3i(x, top, z), drop, 0, "bild")
				if r["ok"]:
					dug += 1
	var bau := _arg("scene", "") == "bau"
	var wall_cells: Array = []
	var next_wall := Vector3i(-1, -1, -1)
	var soil_heap: MaterialPiece = null
	if bau:
		# Wall aus dem Abraum: zwei Zellen hoch, hinter der Grube (z-Seite), so lang das Material reicht
		for id in ctx.material_pieces:
			var hp: MaterialPiece = ctx.material_pieces[id]
			if hp.shape == "heap" and hp.material_id == "soil":
				soil_heap = hp
		var wz := site.z + half + 3
		for level in 2:
			for ex in range(-half - 1, half + 3):
				var wx := site.x + ex
				var wc := Vector3i(wx, ta.surface_height(wx, wz), wz)
				if soil_heap == null or not ctx.material_pieces.has(soil_heap.id):
					continue
				if level == 1 and ex == half + 2:
					next_wall = wc     # diese Zelle stampft gleich ein Wesen
					continue
				var pr := ew.place(wc, soil_heap, 0, "bild")
				if pr["ok"]:
					wall_cells.append(wc)
	# drei Wesen an den Rand, mit Werkzeug, graben lassen
	var T := ctx.sim.thermal.ambient_temperature_k
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	# die übrigen Wesen treten zur Seite, damit die Grube zu sehen ist
	var away := 0
	for i in range(3, ids.size()):
		var other: Creature = ctx.creatures[ids[i]]
		if ctx.distance_xz(other.position, Vector3((site.x + 0.5) * cs, 0, (site.z + 0.5) * cs)) < 6.0:
			other.behavior_enabled = false
			ctx.executor.cancel(other.id, "bild", "Bild")
			var ax: int = clampi(site.x + 14 + away % 5, 2, ta.size_cells().x - 3)
			var az: int = clampi(site.z - 10 + (away / 5) * 2, 2, ta.size_cells().z - 3)
			other.position = Vector3((ax + 0.5) * cs, ta.surface_y_m(ax, az), (az + 0.5) * cs)
			away += 1
	var spots := [Vector3i(-half - 1, 0, -1), Vector3i(-1, 0, -half - 1), Vector3i(-1, 0, half + 1)]
	var tools := [["wood", "rod", Vector3(0.45, 0.025, 0.025)], ["stone", "lump", Vector3(0.07, 0.07, 0.07)], ["wood", "rod", Vector3(0.45, 0.025, 0.025)]]
	for i in mini(3, ids.size()):
		var cr: Creature = ctx.creatures[ids[i]]
		cr.behavior_enabled = false
		ctx.executor.cancel(cr.id, "bild", "Bild")
		var sx: int = site.x + spots[i].x
		var sz: int = site.z + spots[i].z
		cr.position = Vector3((sx + 0.5) * cs, ta.surface_y_m(sx, sz), (sz + 0.5) * cs)
		var tp: Dictionary = ConstructionSystem.new_piece(ctx, tools[i][0], tools[i][1], tools[i][2], T, cr.position + Vector3(0.15, 0, 0.1), "bild", "Werkzeug")
		ctx.executor.request(cr.id, "equip_tool", int(tp["id"]))
	ctx.rebuild_spatial_hash()
	for i in 150:
		await physics_frame
	if bau and soil_heap != null and ctx.material_pieces.has(soil_heap.id) and ids.size() >= 3:
		# Wesen 1 stampft die nächste Zelle des Walls, Wesen 3 holt eine Ladung vom Haufen
		var builder: Creature = ctx.creatures[ids[0]]
		var carrier: Creature = ctx.creatures[ids[2]]
		var hr := soil_heap.dims_m.x * 0.5
		var hx := ta.world_to_cell(soil_heap.position + Vector3(hr + 0.3, 0, 0))
		builder.position = Vector3((next_wall.x + 0.5) * cs, ta.surface_y_m(next_wall.x, next_wall.z - 1), (next_wall.z - 1 + 0.5) * cs)
		carrier.position = Vector3((hx.x + 0.5) * cs, ta.surface_y_m(hx.x, hx.z), (hx.z + 0.5) * cs)
		ctx.rebuild_spatial_hash()
		ctx.executor.cancel(carrier.id, "bild", "Bild")
		ctx.executor.request(carrier.id, "drop")
		for i in 90:
			await physics_frame
		# der Wall steht weit vom Haufen: für das Bild liegt ein zweiter Haufen an der Baustelle (abgeladene Ladungen)
		var site_heap := ew.add_bulk(builder.position + Vector3(-0.9, 0, -0.6), "soil", 0.0, T)
		var moved := 0.0
		while site_heap == null or site_heap.mass_kg < 400.0:
			var lp := ew.take_load(soil_heap, 50.0)
			if lp == null:
				break
			moved += lp.mass_kg
			site_heap = ew.dump_piece(lp, builder.position + Vector3(-0.9, 0, -0.6))
		var rqb: Dictionary = ctx.executor.request(builder.id, "compact", site_heap.id, ta.cell_center(next_wall), {"cell": [next_wall.x, next_wall.y, next_wall.z]})
		var rqc: Dictionary = ctx.executor.request(carrier.id, "take_bulk", soil_heap.id)
		print("Wesen %d stampft %s: %s %s | Wesen %d nimmt Ladung: %s %s" % [builder.id, str(next_wall), str(rqb["result"].ok), rqb["result"].message, carrier.id, str(rqc["result"].ok), rqc["result"].message])
		for i in 120:
			await physics_frame
		var cl: MaterialPiece = ctx.material_pieces.get(carrier.held_object_id, null)
		print("Wall: %d Zellen gesetzt (%.0f kg), Ladung in der Hand: %s" % [wall_cells.size(), float(ew.totals["kg_placed"]), ("%.2f kg" % cl.mass_kg) if cl != null else "keine"])
	for i in (0 if bau else mini(3, ids.size())):
		var cr: Creature = ctx.creatures[ids[i]]
		# jedes Wesen gräbt die oberste Zelle der Nachbarspalte am Grubenrand (nicht in die Tiefe der Grube)
		var tx: int = site.x + spots[i].x + (1 if spots[i].z != 0 else 0)
		var tz: int = site.z + spots[i].z + (1 if spots[i].x != 0 and spots[i].z != 0 and absi(spots[i].x) > absi(spots[i].z) else 0)
		var cell := Vector3i(tx, ta.surface_height(tx, tz) - 1, tz)
		var rq: Dictionary = ctx.executor.request(cr.id, "dig", 0, ta.cell_center(cell), {"cell": [cell.x, cell.y, cell.z]})
		print("Wesen %d gräbt %s: %s %s" % [cr.id, str(cell), str(rq["result"].ok), rq["result"].message])
	lw.camera.target = Vector3((site.x + 0.5) * cs, site.y * cs - 0.5, (site.z + (2.0 if bau else 0.5)) * cs)
	lw.camera.pitch = float(_arg("pitch", "-0.65"))
	lw.camera.yaw = float(_arg("yaw", "0.7"))
	lw.camera.distance = float(_arg("distance", "9"))
	lw.camera._apply()
	if ctx.day_night != null and ctx.day_night.calendar != null:
		life.sim.clock.sim_time_s = ctx.day_night.calendar.time_at(int(_arg("day", "10")), float(_arg("tod", "0.42")))
	for i in int(float(_arg("work", "2.4")) * 60.0):
		await physics_frame
	for i in 4:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	var path := "user://screenshot_%s.png" % _arg("name", "grabstelle")
	img.save_png(path)
	print("gespeichert: ", ProjectSettings.globalize_path(path))
	var heaps: Array = []
	var finds: Array = []
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.shape == "heap":
			heaps.append("%s %.0f kg (%.2f m³, Ø %.2f m)" % [p.material().display_name, p.mass_kg, p.heap_volume_m3(), p.dims_m.x])
		elif EarthworksSystem.find_kind_of(p) != "":
			finds.append("%s %.2f kg" % [p.label, p.mass_kg])
	print("Grube: %d Zellen abgebaut (%.0f kg) an Zelle %s" % [dug, float(ew.totals["kg_dug"]), str(site)])
	var lg := ew.ledger()
	print("Bilanz: abgebaut %.1f kg − verbaut %.1f kg = Haufen %.1f kg + Ladungen %.2f kg + Funde %.2f kg (Abweichung %.6f kg)" % [lg["dug_kg"], lg["placed_kg"], lg["heaps_kg"], lg["loads_kg"], lg["finds_kg"],
		absf(float(lg["dug_kg"]) - float(lg["placed_kg"]) - float(lg["heaps_kg"]) - float(lg["loads_kg"]) - float(lg["finds_kg"]))])
	print("Haufen: ", "; ".join(heaps))
	print("Funde: ", "; ".join(finds) if not finds.is_empty() else "keine")
	quit(0)
