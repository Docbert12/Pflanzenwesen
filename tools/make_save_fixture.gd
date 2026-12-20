extends SceneTree
## Erzeugt einen ECHTEN Spielstand mit dem aktuellen Code (Neues Spiel, 50 Wesen, kurze Laufzeit)
## als Prüfling für spätere Migrationstests. Wird VOR einer Formatänderung ausgeführt, damit der
## Prüfling wirklich vom alten Programmstand stammt.
## godot --headless --path . -s res://tools/make_save_fixture.gd -- <ziel.json> [sekunden] [--mit-material] [--map=ID]
## --map=ID: Kartenvorlage aus data/maps (Vorgabe: Standardvorlage „lichtung“), mit deren Startwert.
## --mit-material: legt nach 10 s über das vorhandene Göttermenü je ein Stein-, Holz- und Kupferstück ab
## (normaler Spielweg), damit der Prüfling auch Materialstücke enthält.
## --mit-erdarbeit (ab Alpha 1.4): nach 10 s zwei Blockeingriffe über das Göttermenü und ein Wesen mit Grabstock,
## das einen Erdwall beginnt (Option „Erdwall“) – der Prüfling enthält dann geändertes Gelände, Haufen und eine
## laufende Arbeitskette mit Schritten „dig“/„compact“ (nur auf Karten mit terrain_work wirksam).

func _initialize() -> void:
	create_timer(900.0, true, false, true).timeout.connect(func(): printerr("ABBRUCH: Zeitlimit"); quit(3))
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://saves/fixture.json"
	var secs := float(args[1]) if args.size() > 1 else 90.0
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
	var life := LifeSimulation.new()
	if not life.setup(sim, db, world, objs):
		printerr(life.errors)
		quit(1)
		return
	var map_id := ""
	for a in args:
		if str(a).begins_with("--map="):
			map_id = str(a).substr(6)
	var r: Dictionary
	if map_id == "":
		r = life.new_game(int(db.config("world").get("seed", 12345)))
	else:
		var mt := MapTemplate.load_id(map_id)
		r = life.new_game(mt.default_seed, map_id)
	if not r.get("ok", false):
		printerr(r)
		quit(1)
		return
	var dt := 1.0 / 60.0
	var with_material := "--mit-material" in args
	var with_earth := "--mit-erdarbeit" in args
	for i in int(secs / dt):
		life.step(dt)
		if with_earth and i == int(10.0 / dt):
			var eids: Array = life.ctx.creatures.keys()
			eids.sort()
			var cr: Creature = life.ctx.creatures[eids[3]]
			var p := cr.position + Vector3(1.5, 0.0, 0.5)
			print("Göttermenü: ", life.ctx.interventions.execute({"kind": "remove_block", "position": p})["message"])
			print("Göttermenü: ", life.ctx.interventions.execute({"kind": "place_block", "position": p + Vector3(0.5, 0, 0), "block_type": "clay"})["message"])
			var wc: Creature = life.ctx.creatures[eids[5]]
			var rp: Dictionary = ConstructionSystem.new_piece(life.ctx, "wood", "rod", Vector3(0.6, 0.035, 0.035), life.ctx.sim.thermal.ambient_temperature_k, wc.position + Vector3(0.15, 0, 0.1), "prüfling", "Grabstock")
			ProceduralKnowledge.see_object(life.ctx, wc, (rp["piece"] as MaterialPiece).id, 0.2)
			wc.personality.values["beharrlichkeit"] = 0.9
			var er: Dictionary = life.ctx.work.execute_option(wc, {"id": "work:start", "need": {"goal": "erdwall", "opts": {}, "why": "Prüfling"}}, life.ctx)
			print("Erdwall: ", er.get("reason", er))
		if with_material and i == int(10.0 / dt):
			var ids: Array = life.ctx.creatures.keys()
			ids.sort()
			var k := 0
			for mat in ["stone", "wood", "copper"]:
				var gr := life.ctx.interventions.execute({"kind": "place_material", "target_id": int(ids[k]), "material_id": mat, "size_m": 0.08})
				print("Göttermenü: ", gr["message"])
				k += 7
	var s := SaveManager.save(life, out)
	print(s["message"])
	print("Format ", SaveSchema.FORMAT_VERSION, " | Definitionen ", SaveSchema.definitions_fingerprint()["hash"], " | Version ", ProjectSettings.get_setting("application/config/version"))
	life.dispose()
	quit(0 if s["ok"] else 1)
