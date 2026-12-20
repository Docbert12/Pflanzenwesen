extends SceneTree
## Entwicklerwerkzeug (Alpha 1.4, AP9): Bildschirmfoto der Lebenssimulation mit offenem Göttermenü nach
## Blockeingriffen – eine kleine Grube (Block entfernen) und eine kleine Mauer aus Sand (Block setzen) neben einem
## Wesen. Mit Grafik ausführen (xvfb), nicht --headless.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_god_blocks.gd
## Ausgabe: user://screenshot_goetter_bloecke.png

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1600, 900)
	LivingWorld.pending = {"mode": "new"}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture_goetter.json"
	root.add_child(lw)
	for i in 60 * 6:
		await physics_frame
	var ctx := lw.life.ctx
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[ids[0]]
	for id in ids:
		ctx.creatures[id].behavior_enabled = false
	lw.select(cr.id)
	lw.toggle_god_menu()
	var gi: InterventionSystem = ctx.interventions
	var cs := ctx.terrain.cell_size()
	var c0 := ctx.terrain.world_to_cell(cr.position)
	var done := 0
	# Grube: 2 × 2 Spalten, je 2 Blöcke tief, 1,5 m vor dem Wesen; Mauer: 4 Spalten Sand, 2 hoch, daneben
	for dz in 2:
		for dx in 2:
			for k in 2:
				var p := Vector3((c0.x + 3 + dx + 0.5) * cs, 0.0, (c0.z + dz + 0.5) * cs)
				if gi.execute({"kind": "remove_block", "position": p})["ok"]:
					done += 1
	for dz in range(-1, 3):
		for k in 2:
			var q := Vector3((c0.x + 6 + 0.5) * cs, 0.0, (c0.z + dz + 0.5) * cs)
			if gi.execute({"kind": "place_block", "position": q, "block_type": "sand"})["ok"]:
				done += 1
	lw._god.set_kind("place_block")
	lw._god._target_mode.select(1)
	lw._god.set_picked_position(Vector3((c0.x + 6 + 0.5) * cs, 0.0, (c0.z + 3 + 0.5) * cs))
	lw._god._only_sel.button_pressed = false
	lw._god.refresh_events()
	lw._god.refresh_preview()
	lw._god._status.text = "Ausgeführt: %d Blockeingriffe (Grube 2 × 2 × 2, Mauer aus Sand 4 × 2). Liste der Eingriffe: %d." % [done, gi.history.size()]
	lw.camera.target = cr.position + Vector3(1.2, 0.3, 0.4)
	lw.camera.distance = 6.0
	lw.camera.pitch = -0.55
	lw.camera._apply()
	for i in 20:
		await physics_frame
	for i in 3:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("user://screenshot_goetter_bloecke.png")
	print("gespeichert: %d Eingriffe" % done)
	quit(0)
