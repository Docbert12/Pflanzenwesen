extends SceneTree
## Alpha 1.7 (D22): Was Wesen von selbst aus dem Anderssein machen – Beobachtungslauf mit Messwerten, keine Prüfung.
## godot --headless --path . -s res://tools/beobachte_anderssein.gd -- [karte=lichtung_jahreslauf] [tage=8] [einbau_tag=-1] [material=copper] [wesen=0] [csv=""] [seed=0]
## einbau_tag ≥ 0: an diesem Spieltag baut das Göttermenü einem Wesen ein Teil an die Brust. wesen > 0: feste Bevölkerung.
## Je halben Spieltag: Wesen, Haltungen (Bewunderung/Abscheu, gerichtete Paare), gezeigte Gesten, Hunger, mittlerer Abstand.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var map_id := str(a[0]) if a.size() > 0 else "lichtung_jahreslauf"
	var days := float(a[1]) if a.size() > 1 else 8.0
	var bday := float(a[2]) if a.size() > 2 else -1.0
	var mat := str(a[3]) if a.size() > 3 else "copper"
	var pop := int(a[4]) if a.size() > 4 else 0
	var csv_path := str(a[5]) if a.size() > 5 else ""
	var seed_v := int(a[6]) if a.size() > 6 else 0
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
	if pop > 0:
		sim.settings["fixed_population"] = true
		sim.settings["initial_population"] = pop
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs)
	life.new_game(seed_v if seed_v != 0 else int(db.config("world").get("seed", 12345)), map_id)
	var ctx := life.ctx
	var day_s := ctx.day_night.day_length_s
	var count := {"difference_noticed": 0, "regard_shown": 0, "feels_different": 0}
	var shown := {"bewunderung": 0, "abscheu": 0, "staunen": 0}
	var last_seq := 0
	var built := false
	var next := 0.0
	var csv: FileAccess = FileAccess.open(csv_path, FileAccess.WRITE) if csv_path != "" else null
	if csv != null:
		csv.store_line("tag;wesen;bewunderung;abscheu;bemerkt;gezeigt_plus;gezeigt_minus;hunger;traeger_plus;traeger_minus;traeger_selbstbild")
	var bearer: Creature = null
	while ctx.now() < days * day_s:
		life.step(1.0 / 60.0)
		if bday >= 0.0 and not built and ctx.now() >= bday * day_s:
			built = true
			var ids: Array = ctx.creatures.keys()
			ids.sort()
			for id in ids:
				if ctx.creatures[id].alive:
					bearer = ctx.creatures[id]
					break
			print("Tag %.2f Göttermenü: %s" % [ctx.now() / day_s, str(ctx.interventions.execute({"kind": "build_in", "target_id": bearer.id, "slot": "brust", "material_id": mat})["message"])])
		for e in sim.event_log.recent(200):
			if int(e["seq"]) <= last_seq:
				continue
			last_seq = int(e["seq"])
			var ty := str(e["type"])
			if count.has(ty):
				count[ty] += 1
			if ty == "regard_shown":
				shown[str(e["data"]["haltung"])] += 1
			if ty in ["difference_noticed", "regard_changed", "feels_different", "regard_shown"] and count["regard_shown"] + count["difference_noticed"] < 60:
				print("  Tag %.2f %s %s %s" % [ctx.now() / day_s, ty, str(e["ids"]), JSON.stringify(e["data"])])
		if ctx.now() >= next:
			next += 0.5 * day_s
			var alive := 0
			var plus := 0
			var minus := 0
			var bp := 0
			var bm := 0
			var hunger := 0.0
			for id in ctx.creatures:
				var cr: Creature = ctx.creatures[id]
				if not cr.alive:
					continue
				alive += 1
				hunger += cr.metabolism.hunger()
				for o in cr.relations.rel:
					var g: Dictionary = cr.relations.rel[o].get("regard", {})
					if g.is_empty() or str(g["cat"]) == "":
						continue
					var up := str(g["cat"]) == AppearanceSystem.ADMIRE
					plus += int(up)
					minus += int(not up)
					if bearer != null and int(o) == bearer.id:
						bp += int(up)
						bm += int(not up)
			print("Tag %5.2f Wesen %d Bewunderung %d Abscheu %d | bemerkt %d, gestaunt %d, gezeigt +%d/−%d, selbst anders %d | Hunger %.2f%s" % [ctx.now() / day_s, alive, plus, minus,
				count["difference_noticed"], shown["staunen"], shown["bewunderung"], shown["abscheu"], count["feels_different"], hunger / maxf(1.0, alive),
				" | Träger: %d bewundern, %d meiden, Selbstbild %+.2f" % [bp, bm, AppearanceSystem.esteem(bearer)] if bearer != null else ""])
			if csv != null:
				csv.store_line(";".join([ctx.now() / day_s, alive, plus, minus, count["difference_noticed"], shown["bewunderung"], shown["abscheu"], snappedf(hunger / maxf(1.0, alive), 0.001), bp, bm,
					AppearanceSystem.esteem(bearer) if bearer != null else 0.0].map(func(x): return str(x))))
				csv.flush()
	print("Prüfung %s" % str(life.modules.audit_all()))
	life.dispose()
	quit(0)
