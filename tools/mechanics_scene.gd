extends SceneTree
## Alpha 1.18: Beobachtungsszenen mit dem vollen Entscheider der Wesen (kein gezieltes Auslösen; nur Ort, Dinge und Sättigung sind gestellt).
##   aufzug – ein Schacht von 3 m, an dem ein Wesen zweimal gescheitert ist; Stäbe, ein Ast, Klingen und Fasern liegen herum. Entsteht ein Aufzug?
##   fuhre  – Karren, Lager, schwere Steine hinter einer Stufe, zwei Stäbe. Bringt jemand die Steine ins Lager?
## godot --headless --path . -s res://tools/mechanics_scene.gd -- <aufzug|fuhre> [sekunden=1500] [dt=0.05] [spielstand.json]
## Mit Spielstand: gespeichert wird am Ende bzw. bei „fuhre“, sobald der beladene Karren auf der Rampe ist (für tools/capture_save.gd).

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arg := OS.get_cmdline_user_args()
	var what := str(arg[0]) if arg.size() > 0 else "aufzug"
	var max_s := float(arg[1]) if arg.size() > 1 else 1500.0
	var dt := float(arg[2]) if arg.size() > 2 else 0.05
	var path := str(arg[3]) if arg.size() > 3 else ""
	var t := TestMechanics.new()
	t.db = DefinitionDB.new()
	t.db.load_all()
	t.sc = MindScenarios.new(t.db)
	var e := t._track(30, 9, -1, "weite_landschaft", 2) if what == "aufzug" else t._track(40, 9, 16, "weite_landschaft", 2)
	var ctx: LifeContext = e["ctx"]
	var ms: MechanicsSystem = e["ms"]
	var nav := ctx.nav
	var crs: Array = [e["a"], e["b"]]
	for cr in crs:
		cr.personality.values["neugier"] = 0.8 if what == "aufzug" else 0.35
		cr.personality.values["beharrlichkeit"] = 0.85
		cr.personality.values["hilfsbereitschaft"] = 0.8
	if what == "aufzug":
		_lift_things(t, e)
	else:
		_haul_things(t, e)
	for cr in crs:
		ExperimentSystem.perceive_objects(cr, ctx)
	if what == "aufzug":
		for k in 2:
			t._walk(e, crs[0], nav.col_center((e["c0"] as Vector2i) + Vector2i(14, 0)))
		print("VERGEBLICH ", (crs[0] as Creature).tech.get("beyond", {}))
	for cr in crs:
		cr.behavior_enabled = true
	var t0 := ctx.now()
	var last := {}
	var ps := ""
	var done := ""
	var saved := false
	var seen := {}
	while ctx.now() - t0 < max_s and done == "":
		(e["life"] as LifeSimulation).step(dt if ms.carts.is_empty() or (ms.carts[ms.carts.keys()[0]]["team"] as Array).is_empty() else 1.0 / 60.0)
		for cr in crs:
			t._feed(cr)
			var m: Metabolism = cr.metabolism
			m.start_nutrients_g += m.nutrient_capacity_g - m.nutrients_g
			m.nutrients_g = m.nutrient_capacity_g
			var s := "%s | %s" % [str(cr.decision.get("chosen", "")), str(cr.decision.get("reason", ""))]
			if s != str(last.get(cr.id, "")):
				last[cr.id] = s
				if not str(cr.decision.get("chosen", "")) in ["explore", "rest", ""] and not str(cr.decision.get("chosen", "")).begins_with("tech:"):
					print("%5.0f s #%d %s" % [ctx.now() - t0, cr.id, s.left(170)])
		var p2 := ""
		for pid in ctx.projects.projects:
			var pj: Dictionary = ctx.projects.projects[pid]
			var st: Structure = ctx.projects.structure_of(pj)
			p2 += "%s %s %d von %d Teilen, fehlt %s; " % [str(pj["goal"]), str(pj["status"]), st.filled() if st != null else 0, st.slots.size() if st != null else 0, str((pj["missing"] as Dictionary).keys())]
		if p2 != ps:
			ps = p2
			print("%5.0f s PROJEKT %s" % [ctx.now() - t0, ps])
		if what == "aufzug":
			for oid in ctx.material_pieces:
				var q: MaterialPiece = ctx.material_pieces[oid]
				if q.shape == "mat" and not seen.has(oid):
					seen[oid] = true
					var pj2: Dictionary = ctx.projects.projects[ctx.projects.projects.keys()[0]]
					var s2: Structure = ctx.projects.structure_of(pj2)
					print("%5.0f s MATTE #%d %.2f m² bei %.1f m, frei %s, Prüfung „%s“, Aufgaben %s, bekannt bei %s" % [ctx.now() - t0, oid, MechanicsSystem.deck_m2(q), ctx.distance_xz(q.position, s2.position), str(q.is_free()),
						BuildingSystem.check_part(ctx, s2, 6, int(oid)).message, str(ctx.projects.open_tasks(pj2).map(func(x): return x["key"])), str(crs.filter(func(c): return c.tech["objects"].has(oid)).map(func(c): return c.id))])
		if what == "aufzug" and not ms.lifts.is_empty():
			var sp := ms.lift_spec(int(ms.lifts.keys()[0]))
			if sp.get("ok", false):
				done = "Aufzug fertig nach %.0f s: %s" % [ctx.now() - t0, str(sp["why"])]
		elif what == "fuhre":
			var c: Dictionary = ms.carts[ms.carts.keys()[0]]
			if path != "" and not saved and not (c["load"] as Array).is_empty() and absf(float(c.get("pitch", 0.0))) > 0.05 and not (c["team"] as Array).is_empty():
				saved = true
				print("%5.0f s GESPEICHERT %s" % [ctx.now() - t0, str(SaveManager.save(e["life"], path).get("message", ""))])
			var n := 0
			for sid in ctx.storages:
				n += (ctx.storages[sid] as StoragePlace).contents.size()
			if n >= 5 and (c["load"] as Array).is_empty():
				done = "%d Steine im Lager nach %.0f s, %d Rampe(n), Karren rollte %.0f m" % [n, ctx.now() - t0, ms.ramps.size(), float(c["m"])]
	print("ERGEBNIS ", done if done != "" else "nicht fertig nach %.0f s" % max_s)
	print("CHRONIK ", ctx.chronicle.entries.map(func(x): return "%s (#%d)" % [x["invention"], int(x["creature"])]))
	print("BEFUND ", (e["life"] as LifeSimulation).audit())
	if path != "" and not saved:
		print("GESPEICHERT ", SaveManager.save(e["life"], path).get("message", ""))
	quit()


func _lift_things(t: TestMechanics, e: Dictionary) -> void:
	t._shaft(e, 14, 6)
	(e["a"] as Creature).position = t._col(e, 11)
	(e["b"] as Creature).position = t._col(e, 10) + Vector3(0, 0, 0.8)
	var at: Vector3 = t._col(e, 10) + Vector3(0, 0, -0.8)
	for i in 3:
		t._piece(e["life"], "wood", "rod", Vector3(1.6, 0.05, 0.05), at + Vector3(0.0, 0, 0.12 * float(i)), "Stab")
	t._piece(e["life"], "wood", "rod", Vector3(0.9, 0.09, 0.09), at + Vector3(0.5, 0, 0), "Ast")
	for i in 4:
		t._hand_axe(e, at + Vector3(-0.4, 0, 0.12 * float(i)))
	for i in 18:
		var f := t._piece(e["life"], "plant_fiber", "bundle", Vector3(0.4, 0.014, 0.014), at + Vector3(0.12 * float(i % 6), 0, -0.15 - 0.12 * float(i / 6)), "Fasern")
		f.lithic = {"kind": "fiber", "quality": 0.6, "length_m": 0.4}


func _haul_things(t: TestMechanics, e: Dictionary) -> void:
	StorageSystem.create(e["ctx"], t._col(e, 2), Vector2(1.4, 1.4), "Lager", "test_equipment", 0)
	t._cart(e, 0.28, 0.034, t._col(e, 5))
	var stones: Array = []
	for i in 5:
		stones.append(t._stone(e, 0.11, t._col(e, 26) + Vector3(0.35 * float(i % 3), 0, 0.4 * float(i / 3))))
	for i in 2:
		stones.append(t._piece(e["life"], "wood", "rod", Vector3(1.4, 0.05, 0.05), t._col(e, 12) + Vector3(0, 0, 0.3 * float(i)), "Stab"))
	t._knows(e, e["a"], stones)
