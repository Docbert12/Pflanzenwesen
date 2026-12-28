class_name TestFinds
extends TestAnimals
## Alpha 1.10 (Plan B15): Lesesteine, Feuersteinknollen, tote Äste, Äste brechen, Treibholz. N1–N6.

func run_all(p_only: String = "") -> Array:
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_n01_start, _n02_branch, _n03_behavior, _n04_driftwood, _n05_save]:
		if p_only != "" and not str(f.get_method()).contains(p_only):
			continue
		f.call()
		print("  Fundstücke-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		sc.cleanup()
	return results


func _nc(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Fundstücke] " + name, "ok": ok, "detail": detail})


func _finds(life: LifeSimulation, prefix: String) -> Array:
	var out: Array = []
	for id in SaveManager.sorted_keys(life.ctx.material_pieces):
		if (life.ctx.material_pieces[id] as MaterialPiece).origin.begins_with(prefix):
			out.append(life.ctx.material_pieces[id])
	return out


func _n01_start() -> void:
	var a := _env()
	a.new_game(4711, "lichtung_jahreslauf")
	var b := _env()
	b.new_game(4711, "lichtung_jahreslauf")
	var c := _env()
	c.new_game(4711, "lichtung")
	var st := _finds(a, "natur:lesestein").filter(func(p): return p.material_id == "stone")
	var fl := _finds(a, "natur:lesestein").filter(func(p): return p.material_id == "flint")
	var br := _finds(a, "natur:totholz")
	var same := true
	var fa := _finds(a, "natur:")
	var fb := _finds(b, "natur:")
	for i in fa.size():
		same = same and i < fb.size() and fa[i].mass_kg == fb[i].mass_kg and fa[i].position == fb[i].position
	var bad := 0
	for p in fa:
		var col := a.ctx.nav.world_to_col(p.position)
		if not a.ctx.nav.is_walkable(col) and p.material_id != "wood" or a.ctx.nav.water_depth(col) > 0.0:
			bad += 1
	_nc("N1 Ein neues Spiel im Jahreslauf hat %d Lesesteine, %d Feuersteinknollen und %d tote Äste; gleicher Startwert = gleiche Plätze; keiner liegt im Wasser; Prüfung ohne Befund" % [st.size(), fl.size(), br.size()],
		st.size() >= 5 and fl.size() >= 3 and br.size() >= 1 and same and fa.size() == fb.size() and bad == 0 and a.audit().is_empty(), "%s %s" % [str(bad), str(a.audit()).left(200)])
	_nc("N1 „Lichtung“ (Profil statisch) bleibt ohne Fundstücke", _finds(c, "natur:").is_empty())


func _n02_branch() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(SaveManager.sorted_keys(ctx.creatures)[0])]
	var pls := NatureFinds.woody_plants(ctx, cr.position, 200.0, 3)
	if pls.is_empty():
		_nc("N2 Strauch gefunden", false)
		return
	var pl: Plant = pls[0]
	cr.position = _free_spot(life, pl.position, 0.9)
	var w0 := pl.wood
	var m0: Dictionary = life.modules.get_module("ecology.plants").metrics()
	var r := ctx.executor.request(cr.id, "fiber_work", 0, null, {"op": "branch", "plant": pl.id})
	_run(life, 10.0)
	var br := _finds(life, "ast:")
	var m1: Dictionary = life.modules.get_module("ecology.plants").metrics()
	var ok: bool = (r["result"] as ActionResult).ok and br.size() == 1
	_nc("N2 Ast brechen: %s" % (str(cr.last_result.get("message", ""))), ok, (r["result"] as ActionResult).message)
	if not ok:
		return
	var b: MaterialPiece = br[0]
	_nc("N2 Der Ast (%.0f g) fehlt dem Strauch; Bilanz von Trockenmasse und Stickstoff bleibt geschlossen; höchstens ein Fünftel des Holzes; dicker als %.0f mm bricht kein Wesen mit den Händen" % [b.mass_kg * 1000.0, NatureFinds.breakable_d(ctx, cr, b.dims_m.x) * 1000.0],
		absf(w0 - pl.wood - b.mass_kg) < 0.02 * b.mass_kg + 1e-3 and b.mass_kg <= w0 * 0.2 + 1e-9 and b.dims_m.y <= NatureFinds.breakable_d(ctx, cr, b.dims_m.x) + 1e-9
		and absf(float(m1.get("bilanzfehler_tm_kg", 1.0)) - float(m0.get("bilanzfehler_tm_kg", 0.0))) < 1e-9 and absf(float(m1.get("bilanzfehler_n_kg", 1.0))) < 1e-9 and life.audit().is_empty(), "Holz %.3f → %.3f, %s" % [w0, pl.wood, str(life.audit()).left(200)])


func _n03_behavior() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(SaveManager.sorted_keys(ctx.creatures)[0])]
	for p in _finds(life, "natur:totholz"):
		ConstructionSystem.remove_piece(ctx, p.id)
	var pls := NatureFinds.woody_plants(ctx, cr.position, 200.0, 1)
	if pls.is_empty():
		_nc("N3 Strauch gefunden", false)
		return
	cr.position = _free_spot(life, (pls[0] as Plant).position + Vector3(3.0, 0, 0), 1.0)
	var u0 := 0.0
	var o0 := GatherBehavior.options(cr, ctx, 1.0, false)
	if not o0.is_empty():
		u0 = float(o0[0]["u"])
	ProblemSolver.note_need(cr, "stab", 0.8, "Testaufbau", ctx)
	var o1 := GatherBehavior.options(cr, ctx, 1.0, false)
	var hungry := GatherBehavior.options(cr, ctx, 1.0, true)
	var steps := 0
	while steps < 6 and _finds(life, "ast:").is_empty() and not GatherBehavior.options(cr, ctx, 1.0, false).is_empty():
		GatherBehavior.execute(cr, GatherBehavior.options(cr, ctx, 1.0, false)[0], ctx)
		var t := 0.0
		while ctx.executor.running.has(cr.id) and t < 60.0:
			_run(life, 1.0)
			t += 1.0
		steps += 1
	var got := _finds(life, "ast:").size()
	_nc("N3 Fehlt ein Stab, geht ein Wesen von sich aus zu einem Strauch und bricht einen Ast (Nutzen %.2f statt %.2f aus Neugier); hungrig nicht; am selben Tag kein zweites Mal" % [float(o1[0]["u"]) if not o1.is_empty() else 0.0, u0],
		not o1.is_empty() and float(o1[0]["u"]) > u0 * 2.0 and hungry.is_empty() and got == 1 and GatherBehavior.options(cr, ctx, 1.0, false).is_empty(), "%d Schritte, %d Äste" % [steps, got])


func _n04_driftwood() -> void:
	var life := _env()
	life.new_game(7117, "insel")
	var ctx := life.ctx
	life.step(DT)
	var ids: Array = []
	for day in range(1, 41):
		var id := NatureFinds.driftwood(ctx, 7117, day)
		if id != 0:
			ids.append(id)
	var on_beach := true
	var kg := 0.0
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces[id]
		kg += mp.mass_kg
		on_beach = on_beach and NatureFinds._beach(ctx, ctx.nav.world_to_col(mp.position)) and mp.dims_m.y >= 0.07
	_nc("N4 Treibholz auf der Insel: %d Stämme in 40 Tagen (Grenze %d zugleich), alle am Strand, %.1f kg als Zufluss gezählt" % [ids.size(), int(NatureFinds.cfg(ctx)["drift_max"]), kg],
		ids.size() == int(NatureFinds.cfg(ctx)["drift_max"]) and on_beach and absf(float(ctx.ecology.book["driftwood_kg"]) - kg) < 1e-9 and life.audit().is_empty(), str(life.audit()).left(200))
	var land := _env()
	land.new_game(4711, "lichtung_jahreslauf")
	_nc("N4 Ohne Meer kein Treibholz", NatureFinds.driftwood(land.ctx, 4711, 3) == 0 or land.ctx.world.sea_mask.is_empty())


func _n05_save() -> void:
	var life := _env()
	life.new_game(7117, "insel")
	_run(life, 3.0)
	NatureFinds.driftwood(life.ctx, 7117, 5)
	NatureFinds.driftwood(life.ctx, 7117, 6)
	NatureFinds.driftwood(life.ctx, 7117, 7)
	var path := "user://saves/_test_funde.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var s: Dictionary = SaveManager.save(life, path)
	var l2 := _env()
	var r: Dictionary = SaveManager.load_into(l2, path)
	var pm = life.modules.get_module("ecology.plants")
	var pm2 = l2.modules.get_module("ecology.plants")
	_nc("N5 Speichern und Laden: gleiche Fundstücke, gleiche Buchung, der heutige Tag wird nicht noch einmal geprüft", s["ok"] and r["ok"] and _finds(life, "natur:").size() == _finds(l2, "natur:").size()
		and life.ctx.ecology.book.get("driftwood_kg", 0.0) == l2.ctx.ecology.book.get("driftwood_kg", 0.0) and pm._drift_day == pm2._drift_day and pm._drift_day >= 0 and l2.audit().is_empty(), str(r.get("message", "")) + str(l2.audit()).left(200))
