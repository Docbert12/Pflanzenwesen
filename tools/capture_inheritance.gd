extends SceneTree
## Alpha 1.7 (Plan V11): Bild der sichtbaren Merkmale – je Merkmal der kleinste und größte Wert neben dem Grundbauplan des Baums.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_inheritance.gd -- <ziel.png>
## Die Varianten sind für das Bild gesetzt (keine beobachteten Mutationen); Darstellung wie im Spiel (CreatureView).

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://alpha17_merkmale.png"
	for a in OS.get_cmdline_user_args():
		out = str(a)
	root.size = Vector2i(1600, 900)
	var db := DefinitionDB.new()
	db.load_all()
	var sim := Simulation.new()
	root.add_child(sim)
	sim.initialize()
	sim.set_physics_process(false)
	var scene := Node3D.new()
	root.add_child(scene)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#e9eef0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.55
	scene.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 0.5
	scene.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.95
	scene.add_child(cam)
	cam.position = Vector3(0, 1.17, 8)
	cam.current = true
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var vox := float(db.config("world").get("voxel_sizes_m", {}).get("creature", 0.02))
	var base := CreatureGenerator.make_genes(int(db.config("world").get("seed", 12345)) * 13 + 707, db)
	var cells: Array = [["Grundbauplan", base]]
	var defs := TraitDefinition.load_all(db)
	for c in TestInheritance.VISIBLE_CASES:
		for v in c[2]:
			var txt := str(v).replace(".", ",") if not str(v).begins_with("#") else ("hell" if v == c[2][0] else "dunkel")
			cells.append(["%s %s" % [str(defs[c[0]]["name"]), txt], TestInheritance.variant(base, str(c[1]), v)])
	var per_row := 8
	for i in cells.size():
		var row := i / per_row
		var x := (float(i % per_row) - (per_row - 1) * 0.5) * 0.645
		var y := 1.36 if row == 0 else 0.02
		var cv := CreatureGenerator.build_view(Genome.build_plan(cells[i][1], 5, db), sim.materials, vox)
		cv.position = Vector3(x, y, 0)
		cv.rotation.y = 0.35
		scene.add_child(cv)
		var l := Label.new()
		l.text = str(cells[i][0])
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", Color("#1b2a2f"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(196, 28)
		var px := cam.unproject_position(Vector3(x, y, 0))
		l.position = Vector2(px.x - 98, px.y + 14)
		layer.add_child(l)
	for i in 12:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(out)
	print("gespeichert: ", ProjectSettings.globalize_path(out))
	quit(0)
