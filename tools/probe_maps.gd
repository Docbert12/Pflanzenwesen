extends SceneTree
## Kartenvorlagen vermessen (Alpha 1.2, AP4): Kennzahlen, Vorschau (PNG), optional ein neues Spiel mit Zeitmessung.
## godot --headless --path . -s res://tools/probe_maps.gd -- [--maps=weite_landschaft,waldtal] [--spiel] [--secs=10] [--png=user://karten]
## Ohne --maps: alle Vorlagen (auch nicht gelistete).

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ids: Array = []
	var game := false
	var secs := 0.0
	var png_dir := "user://karten"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--maps="):
			ids = Array(a.substr(7).split(","))
		elif a == "--spiel":
			game = true
		elif a.begins_with("--secs="):
			secs = float(a.substr(7))
		elif a.begins_with("--png="):
			png_dir = a.substr(6)
	if ids.is_empty():
		for t in MapTemplate.list_all(true):
			ids.append((t as MapTemplate).id)
	DirAccess.make_dir_recursive_absolute(png_dir)
	var db := DefinitionDB.new()
	db.load_all()
	for id in ids:
		var t := MapTemplate.load_id(str(id))
		print("── %s: %s" % [t.id, t.name])
		if not t.errors.is_empty():
			print("FEHLER ", t.errors)
			continue
		print("  ", MapPreview.info_text(t))
		var inf := MapPreview.info(t)
		print("  Speicher-Chunks %d (Spalten %d), auf Chunkgrenzen: %s" % [inf["chunks"], inf["chunk_columns"], str(inf["chunk_aligned"])])
		var r := MapPreview.render(t, db.config("world"))
		if not r["ok"]:
			print("  Vorschau FEHLER ", r["errors"])
			continue
		print("  Vorschau %.0f ms (%d × %d Bildpunkte, Schritt %d): %s; Start %s gefunden=%s" % [r["ms"], r["image"].get_width(), r["image"].get_height(), r["step"], MapPreview.shares_text(r), str(r["start"]), str(r["start_found"])])
		var img: Image = r["image"]
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		img.save_png("%s/%s.png" % [png_dir, t.id])
		if not game:
			continue
		var sim := Simulation.new()
		var world := VoxelWorld.new()
		var objs := Node3D.new()
		root.add_child(sim)
		sim.initialize()
		sim.set_physics_process(false)
		world.set_physics_process(false)
		var life := LifeSimulation.new()
		life.setup(sim, db, world, objs, AIService.disabled())
		var t0 := Time.get_ticks_usec()
		var gr := life.new_game(t.default_seed, t.id)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		print("  Neues Spiel: ok=%s, %.0f ms, %d Wesen, %d Nahrungsquellen, Baum %s, gestreamt=%s %s" % [str(gr.get("ok", false)), ms, life.ctx.creatures.size(), life.ctx.foods.size(), str(life.tree_node.position) if life.tree_node else "-", str(world.streamer != null), str(life.errors)])
		print("  Speicher: ", world.data.memory_stats())
		if secs > 0.0 and gr.get("ok", false):
			var t1 := Time.get_ticks_usec()
			var steps := int(round(secs * 60.0))
			for i in steps:
				life.step(1.0 / 60.0)
			var alive := 0
			for c in life.ctx.creatures.values():
				if (c as Creature).alive:
					alive += 1
			print("  %.0f s simuliert in %.0f ms (Ø %.2f ms je Takt), %d leben" % [secs, (Time.get_ticks_usec() - t1) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0 / steps, alive])
		life.dispose()
		sim.queue_free()
		world.free()
		objs.free()
	print("Bilder: ", ProjectSettings.globalize_path(png_dir))
	quit(0)
