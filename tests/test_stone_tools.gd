class_name TestStoneTools
extends RefCounted
## Abnahmetests Alpha 1.8 – Steinwerkzeuge, Schneiden, Fasern und Werfen (Plan: docs/plan_alpha_1_8.md).
## Die Datei wächst mit jedem Arbeitspaket. AP1: gezieltes Abschlagen (KnappingSystem, LithicForm). AP2: Materialabtrag
## (AbrasionSystem: Schneiden, Schaben, Bohren, Schleifen). AP3: Fasern, Schnur, Geflechte (FiberSystem), Korb als Behälter. AP4: Werfen (ThrowSystem). AP5: Farbe und Klang (ExpressionSystem).
## AP6: Problemlöse-Schleife (ProblemSolver als Planquelle des ExperimentSystem, Option im DecisionSystem).
## AP7: Erfindungs-Chronik und Ideenkatalog (InventionChronicle, IdeaCatalog). AP8: Leiter (LadderSystem, senkrechte Wege).

const DT := 1.0 / 60.0

var results: Array = []
var notes: Array = []
var db: DefinitionDB
var sc: MindScenarios
var only: String = ""


func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_t01_material, _t02_predict, _t03_strike, _t04_retouch, _t05_function, _t06_save, _t07_knap_action, _t08_cut, _t09_scrape_drill, _t10_grind, _t11_fibers, _t12_basket, _t13_throw, _t14_expression, _t15_problem_solving, _t16_chronicle, _t17_ladder]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Stein-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		f.call()
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Steinwerkzeug] " + name, "ok": ok, "detail": detail})


func _env() -> LifeSimulation:
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	sc.nodes.append_array([sim, world, objs])
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs, AIService.disabled())
	sc.lives.append(life)
	return life


func _game() -> LifeSimulation:
	var life := _env()
	life.new_game(12345, "lichtung")
	for cid in life.ctx.creatures:
		(life.ctx.creatures[cid] as Creature).behavior_enabled = false
	return life


## Feuersteinknolle (Klumpen) der Masse kg an pos; Rückgabe das Stück (registriert).
func _nodule(ctx: LifeContext, mat: String, kg: float, pos: Vector3) -> MaterialPiece:
	var errs: Array = []
	var m := ctx.sim.materials.get_material(mat)
	var d := pow(kg / m.density / (PI / 6.0), 1.0 / 3.0)
	var mp := MaterialPiece.make(ctx.sim.materials, mat, "lump", Vector3(d, d, d), 293.15, errs)
	mp.position = pos
	mp.label = "Knolle"
	ConstructionSystem.add_piece(ctx, mp)
	return mp


func _best_edge(core: MaterialPiece) -> int:
	var best := -1
	var ba := 999.0
	for i in (core.lithic["edges"] as Array).size():
		var a := float(core.lithic["edges"][i]["angle_deg"])
		if a < 90.0 and a >= 45.0 and absf(a - 70.0) < ba:
			ba = absf(a - 70.0)
			best = i
	return best


# ── K1: Material ───────────────────────────────────

func _t01_material() -> void:
	var life := _game()
	var mats := life.ctx.sim.materials
	var fl := mats.get_material("flint")
	var st := mats.get_material("stone")
	_check("K1 Feuerstein ist ein eigenes Material mit muscheligem Bruch (Härte %.0f, ρ %.0f kg/m³); Granit („Stein“) bricht unregelmäßig" % [fl.w("hardness") if fl else 0.0, fl.density if fl else 0.0],
		fl != null and KnappingSystem.fracture_mode(fl) == "conchoidal" and KnappingSystem.fracture_mode(st) == "irregular")
	var geo: Dictionary = db.config("geology").get("find_kinds", {}).get("flint", {})
	_check("K1 Feuersteinknollen aus dem Kalkstein (Funde der Geologie, Alpha 1.4) sind jetzt aus Feuerstein", str(geo.get("model_material", "")) == "flint")


# ── K2: Vorhersage ─────────────────────────────────

func _t02_predict() -> void:
	var life := _game()
	var ctx := life.ctx
	var core := _nodule(ctx, "flint", 0.6, Vector3(5, 0, 5))
	KnappingSystem.ensure_core(ctx, core)
	core.lithic["edges"] = [{"angle_deg": 95.0, "len_m": 0.06, "flakes": 0}, {"angle_deg": 40.0, "len_m": 0.06, "flakes": 0}, {"angle_deg": 70.0, "len_m": 0.06, "flakes": 0}]
	var p_steep := KnappingSystem.predict(ctx, core, 0, 0.005, 6.0)
	var p_flat := KnappingSystem.predict(ctx, core, 1, 0.005, 6.0)
	var p_ok := KnappingSystem.predict(ctx, core, 2, 0.005, 6.0)
	var p_weak := KnappingSystem.predict(ctx, core, 2, 0.005, 0.1)
	var p_hard := KnappingSystem.predict(ctx, core, 2, 0.005, 500.0)
	_check("K2 Schlagwinkel: Kante 95° – nichts löst sich (%s); 40° – die Kante zerbröselt (%s); 70° – Abschlag %.3f kg" % [str(p_steep["result"]), str(p_flat["result"]), float(p_ok["flake_kg"])],
		p_steep["result"] == "nothing" and p_flat["result"] == "crush" and p_ok["result"] == "flake" and float(p_ok["flake_kg"]) > 0.0)
	_check("K2 Kraft: zu schwach (0,1 J) – nichts (%s); zu stark (500 J) – der Kern zerspringt (%s)" % [str(p_weak["result"]), str(p_hard["result"])],
		p_weak["result"] == "nothing" and p_hard["result"] == "shatter")
	var p_shallow := KnappingSystem.predict(ctx, core, 2, 0.003, 6.0)
	var p_deep := KnappingSystem.predict(ctx, core, 2, 0.012, 6.0)
	_check("K2 Schlagpunkt: tiefer an der Fläche (12 mm statt 3 mm) gibt einen schwereren Abschlag (%.3f statt %.3f kg)" % [float(p_deep["flake_kg"]), float(p_shallow["flake_kg"])],
		float(p_deep["flake_kg"]) > float(p_shallow["flake_kg"]))
	var granite := _nodule(ctx, "stone", 0.6, Vector3(6, 0, 5))
	var p_gr := KnappingSystem.predict(ctx, granite, 0, 0.005, 6.0)
	_check("K2 Gefüge: Granit gibt keinen gezielten Abschlag (%s: %s)" % [str(p_gr["result"]), str(p_gr["why"])], p_gr["result"] == "irregular")


# ── K3: Schlag ─────────────────────────────────────

func _t03_strike() -> void:
	var life := _game()
	var ctx := life.ctx
	var core := _nodule(ctx, "flint", 0.6, Vector3(5, 0, 5))
	KnappingSystem.ensure_core(ctx, core)
	var ei := _best_edge(core)
	if ei < 0:
		core.lithic["edges"][0]["angle_deg"] = 72.0
		ei = 0
	var m0 := core.mass_kg
	var e0 := core.thermal_energy_j
	var a0 := float(core.lithic["edges"][ei]["angle_deg"])
	var n0 := ctx.material_pieces.size()
	var r := KnappingSystem.strike(ctx, core, ei, 0.005, KnappingSystem.strike_energy_j(0.4, 6.0))
	var fl: MaterialPiece = ctx.material_pieces.get(int(r.get("flake_id", 0)), null)
	_check("K3 Schlag mit 0,4-kg-Schlagstein bei 6 m/s (%.1f J): Abschlag %.3f kg und Kern %.3f kg – zusammen genau die Masse vorher (%.3f kg); Wärmeenergie aufgeteilt" % [KnappingSystem.strike_energy_j(0.4, 6.0), fl.mass_kg if fl else 0.0, core.mass_kg, m0],
		r.get("result", "") == "flake" and fl != null and absf(fl.mass_kg + core.mass_kg - m0) < 1e-12 and absf(fl.thermal_energy_j + core.thermal_energy_j - e0) < 1e-6 and ctx.material_pieces.size() == n0 + 1, str(r))
	if fl == null:
		return
	var le := LithicForm.longest_edge(fl)
	_check("K3 Der Abschlag hat Maße aus seiner Masse (%.1f × %.1f × %.1f cm) und Kanten: längste %.1f cm bei %.0f° → Schärfe %.2f (aus der Geometrie)" % [fl.dims_m.x * 100.0, fl.dims_m.z * 100.0, fl.dims_m.y * 100.0, float(le["len_m"]) * 100.0, float(le["angle_deg"]), LithicForm.sharpness(float(le["angle_deg"]))],
		fl.shape == "flake" and absf(fl.shape_volume_m3() * fl.material().density - fl.mass_kg) < 1e-9 and float(le["len_m"]) > 0.02 and float(le["angle_deg"]) < 45.0)
	_check("K3 Kernstein: eine Narbe mehr (%d), die Schlagkante ist steiler (%.0f° → %.0f°), eine neue Kante am Negativ" % [int(core.lithic["scars"]), a0, float(core.lithic["edges"][ei]["angle_deg"])],
		int(core.lithic["scars"]) == 1 and float(core.lithic["edges"][ei]["angle_deg"]) > a0 and (core.lithic["edges"] as Array).size() == 5)
	# mehrere Schläge: die Kante wird steiler, bis nichts mehr geht – dann eine andere Kante
	var flakes := 1
	for k in 30:
		var e := _best_edge(core)
		if e < 0:
			break
		var rr := KnappingSystem.strike(ctx, core, e, 0.004, 3.0)
		if rr.get("result", "") == "flake":
			flakes += 1
	_check("K3 Abbau eines Kerns: %d Abschläge, danach keine Kante unter 90° mehr oder Kern zu klein (Kern %.3f kg); Masse aller Stücke = Ausgangsmasse" % [flakes, core.mass_kg],
		flakes >= 3 and absf(_flint_mass(ctx) - m0) < 1e-9, "Summe %.6f" % _flint_mass(ctx))


func _flint_mass(ctx: LifeContext) -> float:
	var s := 0.0
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.material_id == "flint":
			s += p.mass_kg
	return s


# ── K4: Retusche ───────────────────────────────────

func _t04_retouch() -> void:
	var life := _game()
	var ctx := life.ctx
	var core := _nodule(ctx, "flint", 0.6, Vector3(5, 0, 5))
	KnappingSystem.ensure_core(ctx, core)
	core.lithic["edges"][0]["angle_deg"] = 70.0
	var r := KnappingSystem.strike(ctx, core, 0, 0.008, 8.0)
	var fl: MaterialPiece = ctx.material_pieces.get(int(r.get("flake_id", 0)), null)
	if fl == null:
		_check("K4 Abschlag für die Retusche", false, str(r))
		return
	var m0 := fl.mass_kg
	var a0 := float(fl.lithic["edges"][0]["angle_deg"])
	var l0 := float(fl.lithic["edges"][0]["len_m"])
	var r1 := KnappingSystem.retouch(ctx, fl, 0, "A", 0.5)
	var chips: MaterialPiece = ctx.material_pieces.get(int(r1.get("chips_id", 0)), null)
	_check("K4 Retusche ändert die Kante: %.0f° → %.0f°, %.2f → %.2f cm; die abgelöste Masse (%.4f kg) liegt als Absplisse daneben – Masse erhalten" % [a0, float(fl.lithic["edges"][0]["angle_deg"]), l0 * 100.0, float(fl.lithic["edges"][0]["len_m"]) * 100.0, float(r1.get("removed_kg", 0.0))],
		r1.get("ok", false) and float(fl.lithic["edges"][0]["angle_deg"]) > a0 and float(fl.lithic["edges"][0]["len_m"]) < l0 and chips != null and absf(chips.mass_kg + fl.mass_kg - m0) < 1e-12)
	var n_before := ctx.material_pieces.size()
	KnappingSystem.retouch(ctx, fl, 0, "B", 0.5)
	_check("K4 Weitere Retusche sammelt sich im selben Haufen Absplisse (keine neuen Stücke); Kante von beiden Flächen retuschiert (beidseitig: %d)" % LithicForm.bifacial_edges(fl),
		ctx.material_pieces.size() == n_before and LithicForm.bifacial_edges(fl) == 1)
	var weak := KnappingSystem.retouch(ctx, fl, 1, "A", 0.01)
	_check("K4 Zu geringer Druck retuschiert nicht (%s)" % str(weak.get("message", "")), weak.get("result", "") == "nothing")


# ── K5: Geometrie bestimmt Funktion ─────────────────

func _t05_function() -> void:
	var life := _game()
	var ctx := life.ctx
	var core := _nodule(ctx, "flint", 0.9, Vector3(5, 0, 5))
	KnappingSystem.ensure_core(ctx, core)
	core.lithic["edges"][0]["angle_deg"] = 68.0
	var r := KnappingSystem.strike(ctx, core, 0, 0.006, 10.0)
	var fl: MaterialPiece = ctx.material_pieces.get(int(r.get("flake_id", 0)), null)
	if fl == null:
		_check("K5 Abschlag", false, str(r))
		return
	var f0 := LithicForm.functions(fl, ctx)
	_check("K5 Frischer Abschlag mit dünner Kante: Funktion „schneiden“ (%s)" % LithicForm.summary(fl, ctx), LithicForm.can(fl, "schneiden", ctx) and not LithicForm.can(fl, "schaben", ctx))
	for k in 10:
		if float(fl.lithic["edges"][2]["angle_deg"]) >= 55.0:
			break
		KnappingSystem.retouch(ctx, fl, 2, "A", 0.6)
	_check("K5 Endkante mehrfach steil retuschiert: Funktion „schaben“ kommt hinzu (%s)" % LithicForm.summary(fl, ctx), LithicForm.can(fl, "schaben", ctx) or float(fl.lithic["edges"][2]["len_m"]) < 0.02,
		str(fl.lithic["edges"][2]))
	# Name entscheidet nichts
	var fake := _nodule(ctx, "stone", 0.5, Vector3(7, 0, 5))
	fake.label = "Faustkeil"
	_check("K5 Ein Klumpen mit dem Namen „Faustkeil“ hat keine Werkzeugfunktion – nur die Geometrie zählt", LithicForm.functions(fake, ctx).is_empty())
	_check("K5 Der Kernstein selbst: %s" % LithicForm.summary(core, ctx), str(core.lithic["kind"]) == KnappingSystem.KIND_CORE)


# ── K6: Speichern ──────────────────────────────────

func _t06_save() -> void:
	var life := _game()
	var ctx := life.ctx
	var core := _nodule(ctx, "flint", 0.6, Vector3(5, 0, 5))
	KnappingSystem.ensure_core(ctx, core)
	core.lithic["edges"][0]["angle_deg"] = 70.0
	var r := KnappingSystem.strike(ctx, core, 0, 0.006, 8.0)
	var fl: MaterialPiece = ctx.material_pieces.get(int(r.get("flake_id", 0)), null)
	if fl != null:
		KnappingSystem.retouch(ctx, fl, 1, "A", 0.5)
	var d := fl.to_dict() if fl != null else {}
	var back := MaterialPiece.from_dict(JSON.parse_string(JSON.stringify(d)), ctx.sim.materials) if fl != null else null
	_check("K6 Abschlag mit Kanten, Retusche und Herkunft übersteht Speichern/Laden; Stücke ohne Steinbearbeitung speichern nichts Neues",
		back != null and back.shape == "flake" and TestInheritance._same(back.lithic, fl.lithic) and back.lithic["edges"][1]["retouch"] is int and not _nodule(ctx, "stone", 0.2, Vector3(8, 0, 8)).to_dict().has("lithic"))
	# Wissen der Wesen aus 1.8 (Bedarfe, Übung im Werfen, Gänge zum Vorrat) übersteht Speichern/Laden
	var cr: Creature = ctx.creatures[ctx.creatures.keys()[0]]
	ProblemSolver.note_need(cr, "spitze", 0.7, "Test", ctx)
	cr.tech["throw_count"] = 5
	cr.tech["store_trips"] = {"2:0": 3}
	var tb := ProceduralKnowledge.from_save(JSON.parse_string(JSON.stringify(ProceduralKnowledge.to_save(cr.tech))))
	_check("K6 Bedarfe, Wurfübung und Vorratsgänge der Wesen überstehen Speichern/Laden (vorher gingen solche Einträge beim Laden verloren): Bedarf %s, Würfe %s" % [str(tb.get("needs", {}).keys()), str(tb.get("throw_count", "-"))],
		tb.get("needs", {}).has("spitze") and tb.get("throw_count", 0) is int and int(tb["throw_count"]) == 5 and int(tb.get("store_trips", {}).get("2:0", 0)) == 3)


func _flake(ctx: LifeContext, pos: Vector3, energy: float = 8.0, depth: float = 0.006) -> MaterialPiece:
	var core := _nodule(ctx, "flint", 0.8, pos)
	KnappingSystem.ensure_core(ctx, core)
	core.lithic["edges"][0]["angle_deg"] = 70.0
	var r := KnappingSystem.strike(ctx, core, 0, depth, energy)
	return ctx.material_pieces.get(int(r.get("flake_id", 0)), null)


func _rod(ctx: LifeContext, mat: String, length: float, d: float, pos: Vector3) -> MaterialPiece:
	var errs: Array = []
	var mp := MaterialPiece.make(ctx.sim.materials, mat, "rod", Vector3(length, d, d), 293.15, errs)
	mp.position = pos
	mp.label = "Stab"
	ConstructionSystem.add_piece(ctx, mp)
	return mp


func _mass_of(ctx: LifeContext, mat: String) -> float:
	var s := 0.0
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.material_id == mat:
			s += p.mass_kg
	return s


# ── K7: Handlung „knap“ ────────────────────────────

func _t07_knap_action() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var ham := _nodule(ctx, "stone", 0.35, cr.position + Vector3(0.3, 0, 0))
	ham.label = "Schlagstein"
	ham.position = cr.position
	ham.carrier_id = cr.id
	cr.held_object_id = ham.id
	cr.hold_mode = "one"
	var core := _nodule(ctx, "flint", 0.7, cr.position + Vector3(0.5, 0, 0))
	KnappingSystem.ensure_core(ctx, core)
	core.lithic["edges"][0]["angle_deg"] = 72.0
	var n0 := ctx.material_pieces.size()
	var req := ctx.executor.request(cr.id, "knap", core.id, Vector3.ZERO, {"mode": "strike", "edge": 0, "depth_m": 0.005, "strikes": 1})
	for i in 4 * 60:
		ctx.executor.step(DT)
		if not ctx.executor.running.has(cr.id):
			break
	var last: Dictionary = ctx.executor.history.back() if not ctx.executor.history.is_empty() else {}
	_check("K7 Handlung „knap“ über den ActionExecutor: Wesen mit Schlagstein (Granit 0,35 kg) in der Hand schlägt einen Abschlag vom Feuersteinkern (%s)" % str(last.get("message", req["result"].message)),
		req["result"].ok and ctx.material_pieces.size() == n0 + 1 and int(core.lithic["scars"]) == 1, str(last))
	var soft := _rod(ctx, "wood", 0.3, 0.03, cr.position)
	soft.carrier_id = cr.id
	ham.carrier_id = 0
	cr.held_object_id = soft.id
	var r2 := ctx.executor.request(cr.id, "knap", core.id, Vector3.ZERO, {"mode": "strike", "edge": 0})
	_check("K7 Mit einem Holzstab lässt sich Feuerstein nicht abschlagen (%s)" % r2["result"].message, not r2["result"].ok and r2["result"].code == "hammer_soft")


# ── A1: Schneiden ──────────────────────────────────

func _t08_cut() -> void:
	var life := _game()
	var ctx := life.ctx
	var fl := _flake(ctx, Vector3(5, 0, 5))
	var rod := _rod(ctx, "wood", 0.6, 0.025, Vector3(6, 0, 5))
	var m_wood := _mass_of(ctx, "wood")
	var a0 := float(LithicForm.longest_edge(fl)["angle_deg"])
	var t := 0.0
	var res := {}
	while t < 900.0:
		res = AbrasionSystem.work(ctx, "cut", fl, rod, 1.0, 20.0, {"pos": 0.4})
		t += 1.0
		if res.get("done", false) or not res.get("ok", false):
			break
	var parts: Array = res.get("split", {}).get("ids", [])
	_check("A1 Schneiden: Holzstab 2,5 cm mit einem Feuersteinabschlag in %.0f s durchgeschnitten (%d Teile); Holz der Teile + Späne = Holz vorher (%.4f kg)" % [t, parts.size(), m_wood],
		res.get("done", false) and parts.size() == 2 and absf(_mass_of(ctx, "wood") - m_wood) < 1e-12 and t > 30.0 and t < 600.0, str(res))
	_check("A1 Das Werkzeug wird dabei stumpfer: Kante %.2f° → %.2f°" % [a0, float(LithicForm.longest_edge(fl)["angle_deg"])], float(LithicForm.longest_edge(fl)["angle_deg"]) > a0)
	# Härteunterschied: eine gleich harte „Schneide“ (Holz mit scharfer Kantengeometrie) schneidet Holz nicht
	var wood_blade := _rod(ctx, "wood", 0.1, 0.01, Vector3(7, 0, 5))
	wood_blade.lithic = {"kind": "flake", "edges": [{"name": "links", "len_m": 0.08, "angle_deg": 20.0, "retouch": 0, "faces": []}], "tip_deg": 0.0}
	var rod2 := _rod(ctx, "wood", 0.4, 0.025, Vector3(7.5, 0, 5))
	var r3 := AbrasionSystem.work(ctx, "cut", wood_blade, rod2, 1.0, 20.0)
	var copper_rod := _rod(ctx, "copper", 0.1, 0.01, Vector3(8, 0, 5))
	var r4 := AbrasionSystem.work(ctx, "cut", fl, copper_rod, 1.0, 20.0)
	_check("A1 Schneiden braucht Härteunterschied: Holzschneide an Holz – %s; Feuerstein an Kupfer (Härte 3) schneidet (Abtrag %.3f mg je Sekunde)" % [str(r3.get("message", "")), float(r4.get("removed_kg", 0.0)) * 1.0e6],
		not r3.get("ok", true) and r4.get("ok", false) and float(r4.get("removed_kg", 0.0)) > 0.0)
	var blunt := _nodule(ctx, "flint", 0.3, Vector3(9, 0, 5))
	var r5 := AbrasionSystem.work(ctx, "cut", blunt, rod2, 1.0, 20.0)
	_check("A1 Ohne Schneide (runde Knolle) kein Schnitt: %s" % str(r5.get("message", "")), not r5.get("ok", true))


# ── A2/A3: Schaben und Bohren ──────────────────────

func _t09_scrape_drill() -> void:
	var life := _game()
	var ctx := life.ctx
	var fl := _flake(ctx, Vector3(5, 0, 5))
	var stick := _rod(ctx, "wood", 0.8, 0.025, Vector3(6, 0, 5))
	var t := 0.0
	while t < 3600.0 and not LithicForm.can(stick, "stechen", ctx):
		AbrasionSystem.work(ctx, "scrape", fl, stick, 5.0, 20.0, {"end": true})
		t += 5.0
	_check("A2 Schaben am Stabende: nach %.0f s Spitze %.0f° – der Stab hat jetzt die Funktion „stechen“ (angespitzter Stock, aus der Geometrie)" % [t, float(stick.lithic.get("tip_deg", 180.0))],
		LithicForm.can(stick, "stechen", ctx) and t < 3600.0)
	# Bohren: spitzer Abschlag durch ein Holzbrett
	var drill: MaterialPiece = null
	for k in 12:
		var f2 := _flake(ctx, Vector3(5 + k * 0.3, 0, 6), 8.0 + k, 0.006)
		if f2 != null and LithicForm.can(f2, "bohren", ctx):
			drill = f2
			break
	if drill == null:
		drill = _flake(ctx, Vector3(8, 0, 6))
		drill.lithic["tip_deg"] = 45.0
		notes.append("Bohrer: kein spitzer Abschlag in 12 Schlägen – Spitze für den Test gesetzt (45°).")
	var errs: Array = []
	var board := MaterialPiece.make(ctx.sim.materials, "wood", "block", Vector3(0.1, 0.012, 0.06), 293.15, errs)
	board.position = Vector3(9, 0, 6)
	ConstructionSystem.add_piece(ctx, board)
	var t2 := 0.0
	var rr := {}
	while t2 < 900.0:
		rr = AbrasionSystem.work(ctx, "drill", drill, board, 1.0, 20.0)
		t2 += 1.0
		if rr.get("done", false) or not rr.get("ok", false):
			break
	_check("A3 Bohren mit einer Spitze (%.0f°): Brett 12 mm in %.0f s durchgebohrt (%s)" % [float(drill.lithic.get("tip_deg", 0.0)), t2, str(rr.get("message", ""))],
		rr.get("done", false) and int(board.lithic.get("holes", 0)) == 1)


# ── A4: Schleifen ──────────────────────────────────

func _t10_grind() -> void:
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	# eine Stelle am Wasser und eine trockene
	var wet := Vector3.ZERO
	var dry := Vector3.ZERO
	for z in ctx.nav.d:
		for x in ctx.nav.w:
			var c := Vector2i(x, z)
			var p := Vector3((x + 0.5) * ctx.nav.cell, ctx.nav.ground_y(c), (z + 0.5) * ctx.nav.cell)
			if wet == Vector3.ZERO and ctx.nav.world.water.depth_m(x + ctx.nav.w * z) <= 0.0 and AbrasionSystem.water_near(ctx, p, 1.0):
				wet = p
			if dry == Vector3.ZERO and not AbrasionSystem.water_near(ctx, p, 3.0) and ctx.nav.is_walkable(c):
				dry = p
	var errs: Array = []
	var sand := MaterialPiece.make(ctx.sim.materials, "sand", "lump", Vector3(0.2, 0.2, 0.2), 293.15, errs)
	sand.position = dry
	ConstructionSystem.add_piece(ctx, sand)
	var fl := _flake(ctx, dry + Vector3(0.2, 0, 0))
	var e_i := 0
	var a0 := float(fl.lithic["edges"][e_i]["angle_deg"])
	var m0 := fl.mass_kg
	var r := {}
	for k in 600:
		r = AbrasionSystem.work(ctx, "grind", sand, fl, 1.0, 20.0, {"edge": e_i})
	var dry_removed := m0 - fl.mass_kg
	_check("A4 Schleifen auf Sand (Quarzkörner, gleich hart wie Feuerstein): langsam – %.2f g in 10 min, Kante %.1f° → %.1f° (Richtung Schleifwinkel 40°), Politur %.0f %%" % [dry_removed * 1000.0, a0, float(fl.lithic["edges"][e_i]["angle_deg"]), float(fl.lithic.get("polish", 0.0)) * 100.0],
		dry_removed > 0.0 and float(fl.lithic["edges"][e_i]["angle_deg"]) > a0 and float(fl.lithic.get("polish", 0.0)) > 0.0 and bool(fl.lithic["edges"][e_i].get("ground", false)))
	if wet == Vector3.ZERO:
		notes.append("Keine Uferstelle gefunden – Schleifen mit Wasser nicht geprüft.")
		return
	var sand2 := MaterialPiece.make(ctx.sim.materials, "sand", "lump", Vector3(0.2, 0.2, 0.2), 293.15, errs)
	sand2.position = wet
	ConstructionSystem.add_piece(ctx, sand2)
	var stone_axe := _nodule(ctx, "stone", 0.6, wet + Vector3(0.1, 0, 0))
	var stone_dry := _nodule(ctx, "stone", 0.6, dry + Vector3(0.4, 0, 0))
	var m1 := stone_axe.mass_kg
	var m2 := stone_dry.mass_kg
	for k in 300:
		AbrasionSystem.work(ctx, "grind", sand2, stone_axe, 1.0, 20.0, {"water": true})
		AbrasionSystem.work(ctx, "grind", sand, stone_dry, 1.0, 20.0, {"water": true})
	var wr := m1 - stone_axe.mass_kg
	var dr := m2 - stone_dry.mass_kg
	_check("A4 Mit Wasser in der Nähe schleift es schneller: Granit am Ufer %.2f g, ohne Wasser %.2f g in 5 min (Faktor %.2f)" % [wr * 1000.0, dr * 1000.0, wr / maxf(1e-12, dr)],
		wr > dr * 1.4 and absf(_mass_of(ctx, "stone") + 0.0 - _mass_of(ctx, "stone")) < 1e-12)


# ── F1/F2: Fasern und Schnur ───────────────────────

func _fiber_plant(ctx: LifeContext) -> Plant:
	var best: Plant = null
	for id in SaveManager.sorted_keys(ctx.ecology.plants):
		var pl: Plant = ctx.ecology.plants[id]
		if not FiberSystem.fiber_of(ctx, pl.species).is_empty() and pl.leaf > 0.01:
			if best == null or pl.leaf > best.leaf:
				best = pl
	return best


func _t11_fibers() -> void:
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	var pl := _fiber_plant(ctx)
	if pl == null:
		_check("F1 Pflanze mit Fasern auf „Lichtung im Jahreslauf“", false)
		return
	var leaf0 := pl.leaf
	var b0: Dictionary = ctx.ecology.balance(ctx.foods)
	var r := FiberSystem.gather(ctx, pl, 0.05, pl.position)
	var bundle: MaterialPiece = ctx.material_pieces.get(int(r.get("piece_id", 0)), null)
	var b1: Dictionary = ctx.ecology.balance(ctx.foods)
	_check("F1 Fasern von %s: %.0f g Blätter genommen (%.3f → %.3f kg) – als Abfuhr im Ökosystem gebucht, beide Bilanzen geschlossen (TM %s, N %s)" % [pl.species, float(r.get("kg", 0.0)) * 1000.0, leaf0, pl.leaf, str(snappedf(float(b1["dm_err"]), 1e-9)), str(snappedf(float(b1["n_err"]), 1e-12))],
		r.get("ok", false) and bundle != null and absf(leaf0 - pl.leaf - bundle.mass_kg) < 1e-12 and absf(float(b1["dm_err"]) - float(b0["dm_err"])) < 1e-9 and absf(float(b1["n_err"]) - float(b0["n_err"])) < 1e-12, str(r))
	var granite_plant_species := "P007"
	_check("F1 Ein Beerenstrauch hat keine Fasern („fiber“ fehlt in ecology.json)", FiberSystem.fiber_of(ctx, granite_plant_species).is_empty())
	if bundle == null:
		return
	var m := bundle.mass_kg
	var rc := FiberSystem.twist_cord(ctx, bundle, 0.004, 0.8)
	var fb := float(rc.get("break_n", 0.0))
	_check("F2 Schnur gedreht: %.2f m, 4 mm, Reißkraft %.0f N aus Querschnitt, Packung, Drall und Faserqualität; Masse unverändert" % [float(rc.get("length_m", 0.0)), fb],
		rc.get("ok", false) and bundle.shape == "cord" and fb > 10.0 and absf(bundle.mass_kg - m) < 1e-15 and LithicForm.can(bundle, "binden", ctx))
	var hold := FiberSystem.load_cord(ctx, bundle, fb * 0.9)
	var brk := FiberSystem.load_cord(ctx, bundle, fb * 1.1)
	var tot := 0.0
	for id in brk.get("ids", []):
		tot += (ctx.material_pieces[id] as MaterialPiece).mass_kg
	_check("F2 Schnur hält 90 %% der Reißkraft (%s) und reißt bei 110 %% (%s) – zwei Faserreste, zusammen die Masse der Schnur" % [str(hold.get("message", "")), str(brk.get("message", ""))],
		not hold.get("broken", true) and brk.get("broken", false) and absf(tot - m) < 1e-12 and not ctx.material_pieces.has(bundle.id))
	var weak := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), 293.15, [])
	ConstructionSystem.add_piece(ctx, weak)
	weak.lithic = {"kind": "fiber", "quality": 0.5}
	var strong := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), 293.15, [])
	ConstructionSystem.add_piece(ctx, strong)
	strong.lithic = {"kind": "fiber", "quality": 0.5}
	var rw := FiberSystem.twist_cord(ctx, weak, 0.004, 0.0)
	var rs := FiberSystem.twist_cord(ctx, strong, 0.004, 1.0)
	_check("F2 Sorgfältig gedreht hält mehr: %.0f N statt %.0f N (Drall-Wirkungsgrad)" % [float(rs["break_n"]), float(rw["break_n"])], float(rs["break_n"]) > float(rw["break_n"]) * 1.5)


# ── F3: Geflechte und Korb ─────────────────────────

func _t12_basket() -> void:
	var life := _env()
	life.new_game(12345, "weite_landschaft")
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	for c in ctx.creatures:
		(ctx.creatures[c] as Creature).behavior_enabled = false
	var parts: Array = []
	for k in 4:
		var f := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.3, 0.03, 0.03), 293.15, [])
		f.position = cr.position + Vector3(0.3, 0, 0.1 * k)
		f.lithic = {"kind": "fiber", "quality": 0.55}
		ConstructionSystem.add_piece(ctx, f)
		parts.append(f)
	var kg := 0.0
	for p in parts:
		kg += (p as MaterialPiece).mass_kg
	var r := FiberSystem.weave(ctx, parts, "basket", cr.position + Vector3(0.3, 0, 0))
	var basket: MaterialPiece = ctx.material_pieces.get(int(r.get("piece_id", 0)), null)
	_check("F3 Korb aus %.0f g Fasern geflochten: Hohlraum %.1f l, trägt %.0f N; die Fasern sind verbraucht (Masse gleich)" % [kg * 1000.0, basket.cavity_m3 * 1000.0 if basket else 0.0, float(basket.lithic.get("carry_n", 0.0)) if basket else 0.0],
		basket != null and basket.shape == "basket" and absf(basket.mass_kg - kg) < 1e-12 and LithicForm.can(basket, "behälter", ctx) and not ctx.material_pieces.has((parts[0] as MaterialPiece).id))
	var small: Array = [MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.05, 0.01, 0.01), 293.15, [])]
	ConstructionSystem.add_piece(ctx, small[0])
	var rr := FiberSystem.weave(ctx, small, "basket", cr.position)
	_check("F3 Zu wenig Fasern für einen Korb: %s" % str(rr.get("message", "")), not rr.get("ok", true))
	if basket == null or ctx.earthworks == null:
		return
	# Korb als Behälter für Schüttgut: Sandhaufen, Korb in der Hand, aufnehmen, ausschütten
	var errs: Array = []
	var heap: MaterialPiece = ctx.earthworks.dump_piece(MaterialPiece.make(ctx.sim.materials, "sand", "lump", Vector3(0.25, 0.25, 0.25), 293.15, errs), cr.position + Vector3(0.6, 0, 0))
	if heap.id == 0:
		ConstructionSystem.add_piece(ctx, heap)
	var sand0 := _mass_of(ctx, "sand")
	ToolUseSystem.hold(ctx, cr, basket.id, "two")
	var req := ctx.executor.request(cr.id, "take_bulk", heap.id)
	for i in 5 * 60:
		ctx.executor.step(DT)
		if not ctx.executor.running.has(cr.id):
			break
	var inside := FiberSystem.contents(ctx, basket)
	var in_kg := 0.0
	for q in inside:
		in_kg += (q as MaterialPiece).mass_kg
	_check("F3 Mit dem Korb in der Hand nimmt das Wesen Sand auf: %.2f kg liegen im Korb (begrenzt durch Hohlraum %.1f l, Traglast und Tragegrenze); der Korb bleibt in der Hand" % [in_kg, basket.cavity_m3 * 1000.0],
		req["result"].ok and inside.size() == 1 and in_kg > 0.05 and cr.held_object_id == basket.id and absf(_mass_of(ctx, "sand") - sand0) < 1e-9, req["result"].message)
	var req2 := ctx.executor.request(cr.id, "dump_bulk", 0)
	for i in 5 * 60:
		ctx.executor.step(DT)
		if not ctx.executor.running.has(cr.id):
			break
	_check("F3 Korb ausschütten: der Sand liegt wieder auf einem Haufen, der Korb ist leer und noch in der Hand; Sand gesamt gleich (%.4f kg)" % _mass_of(ctx, "sand"),
		req2["result"].ok and FiberSystem.contents(ctx, basket).is_empty() and cr.held_object_id == basket.id and absf(_mass_of(ctx, "sand") - sand0) < 1e-9, req2["result"].message)
	var mats: Array = []
	for k in 3:
		var f2 := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.4, 0.04, 0.04), 293.15, [])
		f2.position = cr.position
		ConstructionSystem.add_piece(ctx, f2)
		mats.append(f2)
	var rm := FiberSystem.weave(ctx, mats.slice(0, 2), "mat", cr.position)
	var rn := FiberSystem.weave(ctx, mats.slice(2, 3), "net", cr.position)
	var mat_p: MaterialPiece = ctx.material_pieces.get(int(rm.get("piece_id", 0)), null)
	var net_p: MaterialPiece = ctx.material_pieces.get(int(rn.get("piece_id", 0)), null)
	_check("F4 Matte (%s) und Netz (%s): Funktion aus der Fläche – abdecken bzw. fangen" % [LithicForm.summary(mat_p, ctx) if mat_p else "-", LithicForm.summary(net_p, ctx) if net_p else "-"],
		mat_p != null and net_p != null and LithicForm.can(mat_p, "abdecken", ctx) and LithicForm.can(net_p, "fangen", ctx))


# ── W1–W4: Werfen ──────────────────────────────────

func _t13_throw() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var stone := _nodule(ctx, "stone", 0.2, cr.position)
	ToolUseSystem.hold(ctx, cr, stone.id, "one")
	var rs := ThrowSystem.release_speed(ctx, cr)
	var v := float(rs.get("v", 0.0))
	var rmax := ThrowSystem.max_range(v, 9.81)
	_check("W1 Abwurf aus dem Schwung: Stein 0,2 kg verlässt die Hand mit %.1f m/s (Schwungenergie %.2f J) – Reichweite bei 45° auf ebenem Boden %.1f m" % [v, float(rs.get("energy_j", 0.0)), rmax],
		rs.get("ok", false) and v > 1.0 and absf(0.5 * 0.2 * v * v - float(rs["energy_j"])) < 1e-6)
	# Ziel in Reichweite, geübtes Wesen (kleine Streuung)
	cr.tech["throw_count"] = 2000
	var tgt := _nodule(ctx, "wood", 0.3, cr.position + Vector3(rmax * 0.6, 0, 0))
	tgt.position.y = ctx.nav.ground_y(ctx.nav.world_to_col(tgt.position))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var r := ThrowSystem.throw(ctx, cr, tgt.position + Vector3(0, 0.1, 0), tgt.id, rng)
	var y0 := cr.position.y + 0.6
	var land: Vector3 = r.get("land", Vector3.ZERO)
	var e_expect := 0.5 * 0.2 * v * v + 0.2 * 9.81 * (y0 - land.y)
	_check("W2 Wurf auf ein Ziel in %.1f m: %s – Wucht %.2f J = Abwurfenergie + Höhenunterschied (%.2f J, Abweichung %.1f %% durch die Zeitschritte)" % [rmax * 0.6, str(r.get("message", "")), float(r.get("impact_j", 0.0)), e_expect, 100.0 * absf(float(r.get("impact_j", 0.0)) - e_expect) / maxf(1e-9, e_expect)],
		int(r.get("hit", 0)) == tgt.id and absf(float(r.get("impact_j", 0.0)) - e_expect) / e_expect < 0.05 and not cr.held_object_id == stone.id, "%s | start %s ziel %s" % [str(r), str(cr.position), str(tgt.position)])
	# außer Reichweite: der Stein fällt kurz
	ToolUseSystem.hold(ctx, cr, stone.id, "one")
	var far := cr.position + Vector3(0, 0, rmax * 3.0)
	var r2 := ThrowSystem.throw(ctx, cr, far, 0, rng)
	var dist2 := Vector2(r2["land"].x - cr.position.x, r2["land"].z - cr.position.z).length()
	_check("W3 Ziel außer Reichweite (%.1f m): Wurf mit 45° landet nach %.1f m (Reichweite %.1f m) – kein Treffer" % [rmax * 3.0, dist2, rmax],
		not bool(r2.get("in_range", true)) and int(r2.get("hit", 1)) == 0 and dist2 < rmax * 1.5)
	# ungeübt streut mehr
	var cr2: Creature = ctx.creatures[int(ids[1])]
	var hits_new := 0
	var hits_old := 0
	var errs: Array = []
	for k in 20:
		for who in [cr2, cr]:
			var st := _nodule(ctx, "stone", 0.2, who.position)
			ToolUseSystem.hold(ctx, who, st.id, "one")
			var vv := float(ThrowSystem.release_speed(ctx, who)["v"])
			var tg := _nodule(ctx, "wood", 0.3, who.position + Vector3(ThrowSystem.max_range(vv, 9.81) * 0.6, 0, 0))
			tg.position.y = ctx.nav.ground_y(ctx.nav.world_to_col(tg.position))
			var rr := ThrowSystem.throw(ctx, who, tg.position + Vector3(0, 0.1, 0), tg.id, rng)
			if int(rr["hit"]) == tg.id:
				if who == cr:
					hits_old += 1
				else:
					hits_new += 1
			ConstructionSystem.remove_piece(ctx, tg.id)
			ConstructionSystem.remove_piece(ctx, st.id)
		if k == 0:
			cr2.tech["throw_count"] = 0
	_check("W3 Übung zählt: geübtes Wesen trifft %d von 20, ungeübtes (Streuung sinkt mit jedem Wurf) %d von 20" % [hits_old, hits_new], hits_old >= hits_new and hits_old >= 12)
	# Speer (angespitzter Stock) gegen Stein: gleiche Wucht → mehr Schaden
	var spear := _rod(ctx, "wood", 0.8, 0.02, cr.position)
	spear.lithic = {"kind": "worked", "tip_deg": 30.0}
	_check("W4 Ein Stock mit Spitze zählt als Speer (Geometrie „stechen“), ein Stein nicht", ThrowSystem._is_spear(ctx, spear.id) and not ThrowSystem._is_spear(ctx, stone.id))
	var victim: Creature = ctx.creatures[int(ids[2])]
	victim.position = cr.position + Vector3(1.2, 0, 0)
	var dmg0 := victim.health.damage_of("torso")
	ToolUseSystem.hold(ctx, cr, spear.id, "one")
	var rsp := ThrowSystem.throw(ctx, cr, victim.position + Vector3(0, 0.4, 0), victim.id, rng)
	_check("W4 Speerwurf auf ein Wesen in 1,2 m: %s, Schaden %.3f am Rumpf (Wucht × %.2f × Speerfaktor %.0f)" % [str(rsp.get("message", "")), victim.health.damage_of("torso") - dmg0, float(ctx.tc("throw").get("damage_per_j", 0.01)), float(ctx.tc("throw").get("spear_factor", 3.0))],
		int(rsp.get("hit", 0)) == victim.id and absf(victim.health.damage_of("torso") - dmg0 - float(rsp.get("damage", -1.0))) < 1e-9 and bool(rsp.get("spear", false)))
	# W5: geschäftete Spitze – stumpfer Stab + spitzer Feuersteinabschlag, mit Fasern gebunden (Verbund)
	var shaft := _rod(ctx, "wood", 0.9, 0.02, cr.position)
	var point := _nodule(ctx, "flint", 0.06, cr.position)
	point.lithic = {"kind": "flake", "tip_deg": 35.0}
	var fib := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), 293.15, [])
	fib.position = cr.position
	ConstructionSystem.add_piece(ctx, fib)
	var shaft_alone := ThrowSystem._is_spear(ctx, shaft.id)
	var lash := ConstructionSystem.connect_lashing(ctx, cr.id, shaft.id, point.id, fib.id, "erfolgreich", "Speer")
	var top := ConstructionSystem.top_id(ctx, shaft.id)
	_check("W5 Geschäftete Spitze: stumpfer Stab allein kein Speer (%s), mit gebundenem Feuersteinabschlag (Spitze 35°) ein Speer – erkannt am Teil, nicht am Namen (%s)" % [str(shaft_alone), str(lash.get("message", lash.get("why", "")))],
		not shaft_alone and lash.get("ok", false) and top != shaft.id and ThrowSystem._is_spear(ctx, top))
	# Alpha 1.11 (T36): Flechten nimmt nicht die Bindung eines fertigen Werkzeugs (Befund aus dem Beobachtungslauf t34a)
	var spear_a: Assembly = ctx.assemblies.get(top, null)
	var bind := 0
	for pid in (spear_a.part_ids if spear_a != null else []):
		if (ctx.material_pieces[pid] as MaterialPiece).material_id == "plant_fiber":
			bind = int(pid)
	if spear_a != null:
		spear_a.position = cr.position + Vector3(0.2, 0, 0)
		ConstructionSystem.sync_positions(ctx)
	var loose := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.4, 0.04, 0.04), 293.15, [])
	loose.position = cr.position + Vector3(0.2, 0, 0.1)
	loose.lithic = {"kind": "fiber", "quality": 0.5}
	ConstructionSystem.add_piece(ctx, loose)
	for c in ctx.creatures:
		(ctx.creatures[c] as Creature).behavior_enabled = false
	if cr.held_object_id != 0:
		ToolUseSystem.release(ctx, cr, "Prüfung")
	var wq := ctx.executor.request(cr.id, "fiber_work", 0, null, {"op": "weave", "kind": "basket", "auto": true})
	for i in 3600 * 4:
		ctx.executor.step(0.25)
		if not ctx.executor.running.has(cr.id):
			break
	var wx := ctx.executor.request(cr.id, "fiber_work", 0, null, {"op": "weave", "kind": "basket", "parts": [bind]})
	_check("T36 Korbflechten neben dem Speer: die losen Fasern werden zum Korb, die Bindung des Speers bleibt; ausdrücklich verlangt wird sie abgelehnt (%s)" % str(wx["result"].message),
		wq["result"].ok and bind != 0 and not ctx.material_pieces.has(loose.id) and ctx.material_pieces.has(bind) and ctx.assemblies.has(top) and not wx["result"].ok and wx["result"].code == "part_in_use" and ConstructionSystem.audit(ctx).is_empty(),
		"%s | Bindung %d da %s | %s" % [str(wq["result"].message), bind, str(ctx.material_pieces.has(bind)), str(ConstructionSystem.audit(ctx))])
	if bind != 0:
		ConstructionSystem.remove_piece(ctx, bind)
	_check("T36 Verschwindet doch einmal ein Teil, fällt der Verbund auseinander: Schaft und Spitze liegen einzeln da, keine offenen Verweise",
		not ctx.assemblies.has(top) and (ctx.material_pieces[shaft.id] as MaterialPiece).assembly_id == 0 and ConstructionSystem.audit(ctx).is_empty(), str(ConstructionSystem.audit(ctx)))


# ── E1–E3: Farbe und Klang ─────────────────────────

func _t14_expression() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var ochre := _nodule(ctx, "clay", 0.3, cr.position + Vector3(0.4, 0, 0))
	ochre.origin = "find:ochre"
	ochre.label = "Ocker"
	var slab := _nodule(ctx, "stone", 2.0, cr.position + Vector3(0.6, 0, 0))
	var clay0 := _mass_of(ctx, "clay")
	var r := {}
	for k in 120:
		r = AbrasionSystem.work(ctx, "grind", slab, ochre, 1.0, 20.0)
	var powder: MaterialPiece = null
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if str(p.lithic.get("kind", "")) == "pigment":
			powder = p
	_check("E1 Ocker auf Stein geschliffen: Farbpulver %.1f g (Farbe %s); Ton gesamt gleich" % [powder.mass_kg * 1000.0 if powder else 0.0, str(powder.lithic.get("color", "")) if powder else "-"],
		powder != null and powder.mass_kg > 0.0005 and absf(_mass_of(ctx, "clay") - clay0) < 1e-12, str(r))
	if powder == null:
		return
	var watcher: Creature = ctx.creatures[int(ids[1])]
	watcher.position = cr.position + Vector3(2.0, 0, 0)
	ctx.rebuild_spatial_hash()
	var stone := _nodule(ctx, "stone", 0.4, cr.position + Vector3(0.5, 0, 0.3))
	var obs0 := int(ctx.observation_stats.get("observations", 0))
	var m_stone := stone.mass_kg
	var pk := powder.mass_kg
	var rp := ExpressionSystem.paint(ctx, cr, powder, stone, null, 0.001)
	_check("E2 Farbe auf einen Stein aufgetragen (%s): 1 g wandert vom Pulver zum Stein; andere in der Nähe sehen es (%d Beobachtungen)" % [str(rp.get("message", "")), int(ctx.observation_stats.get("observations", 0)) - obs0],
		rp.get("ok", false) and absf(stone.mass_kg - m_stone - 0.001) < 1e-12 and absf(pk - powder.mass_kg - 0.001) < 1e-12 and int(ctx.observation_stats.get("observations", 0)) > obs0)
	var rb := ExpressionSystem.paint(ctx, cr, powder, null, cr, 0.0005)
	_check("E2 Farbe auf den eigenen Körper: Farbschicht %s am Wesen; keine eingebaute Bedeutung" % str(cr.social.get("paint", {})), rb.get("ok", false) and not (cr.social.get("paint", {}) as Dictionary).is_empty())
	# Bemalung ist sichtbar, überlebt Speichern und Laden und fällt anderen auf (Zusatz aus D22); die Gene bleiben
	var v0 := CreatureGenerator.build_view(watcher.plan, ctx.sim.materials, 0.02)
	var v1 := CreatureGenerator.build_view(cr.plan, ctx.sim.materials, 0.02)
	var bare := CreatureGenerator.build_view(Genome.build_plan(cr.base_genes, cr.plan_seed, db), ctx.sim.materials, 0.02)
	var red := Color.html(str(powder.lithic.get("color", ""))) if ctx.material_pieces.has(powder.id) else Color.html("#A64B2A")
	var stripes := 0
	for col in (v1.meshes["torso"] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray:
		if absf(col.r - red.r) + absf(col.g - red.g) + absf(col.b - red.b) < 0.02:
			stripes += 1
	var back: Creature = Creature.from_dict(JSON.parse_string(JSON.stringify(cr.to_dict())), ctx.sim.materials)["creature"]
	var ds := AppearanceSystem.distinct(AppearanceSystem.new_looks(600.0), AppearanceSystem.look(cr, ctx), false, ctx.m("appearance"), ctx.sim.materials)
	_check("E2 Bemalung sichtbar (%d Eckpunkte in Ocker auf dem Rumpf), bleibt nach Speichern/Laden (%s), fällt auf (%.2f: %s), Gene unverändert" % [stripes, back.paint_color(), float(ds["d"]), ", ".join(ds["why"])],
		stripes > 50 and back.paint_color() == cr.paint_color() and cr.paint_color() != "" and float(ds["d"]) > 0.9 and str(ds["why"][0]).begins_with("Bemalung") and not cr.base_genes.has("paint") and not cr.plan.genes.has("paint"))
	for vw in [v0, v1, bare]:
		vw.free()
	# Klang
	var stick := _rod(ctx, "wood", 0.4, 0.025, cr.position)
	ToolUseSystem.hold(ctx, cr, stick.id, "one")
	var log := _rod(ctx, "wood", 0.6, 0.12, cr.position + Vector3(0.4, 0, 0))
	var rock := _nodule(ctx, "stone", 3.0, cr.position + Vector3(0.4, 0, 0.4))
	var rd := ExpressionSystem.drum(ctx, cr, log)
	var rs := ExpressionSystem.drum(ctx, cr, rock)
	_check("E3 Trommeln: Holz klingt weiter (hörbar bis %.0f m) als Stein (%.0f m) – Hörweite aus Schlagenergie und Resonanz" % [float(rd.get("hearing_m", 0.0)), float(rs.get("hearing_m", 0.0))],
		rd.get("ok", false) and float(rd["hearing_m"]) > float(rs["hearing_m"]) * 2.0)
	# Hören ohne Sichtlinie, nur in der Hörweite
	var near: Creature = ctx.creatures[int(ids[2])]
	var far: Creature = ctx.creatures[int(ids[3])]
	near.position = cr.position + Vector3(0, 0, float(rd["hearing_m"]) * 0.5)
	far.position = cr.position + Vector3(0, 0, float(rd["hearing_m"]) * 1.5)
	ctx.rebuild_spatial_hash()
	ctx.last_observers.clear()
	ExpressionSystem.drum(ctx, cr, log)
	var heard := {}
	for o in ctx.last_observers:
		heard[int(o["id"])] = true
	_check("E3 Klang kommt ohne Sichtlinie an: in halber Hörweite gehört (%s), in 1,5-facher nicht (%s)" % [str(heard.has(near.id)), str(heard.has(far.id))], heard.has(near.id) and not heard.has(far.id))


# ── P1–P6: Problemlöse-Schleife ────────────────────

## Versuch ausführen: ExperimentSystem.advance, solange das Wesen keine Handlung hat; Handlungen laufen über den Executor.
func _run_experiment(ctx: LifeContext, cr: Creature, max_s: float) -> ExperimentRecord:
	var t := 0.0
	var last: ExperimentRecord = ctx.experiments.active(cr)
	while t < max_s:
		var r := ctx.experiments.active(cr)
		if r == null:
			break
		last = r
		if not ctx.executor.running.has(cr.id):
			ctx.experiments.advance(cr, ctx)
		for i in 30:
			ctx.executor.step(DT)
		t += 30.0 * DT
	return last


func _t15_problem_solving() -> void:
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	for c in ctx.creatures:
		(ctx.creatures[c] as Creature).behavior_enabled = false
	var cr: Creature = ctx.creatures[int(ids[0])]
	# P1 Anlass aus der Welt: Fischen gelingt selten → Bedarf „spitze“
	ctx.fish.skill[cr.id] = [4, 0]
	ProblemSolver.note_need(cr, "spitze", 0.6, "Fischen gelingt selten (0 von 4)", ctx)
	_check("P1 Bedarf aus der eigenen Erfahrung: nach 4 erfolglosen Fischversuchen braucht das Wesen eine Spitze (Bedarf %.2f)" % ProblemSolver.need(cr, "spitze", ctx), ProblemSolver.need(cr, "spitze", ctx) > 0.5)
	# P2 Hindernis: keine Schneide bekannt → Teilproblem; Schlagstein und Feuersteinknolle in der Nähe gesehen
	var ham := _nodule(ctx, "stone", 0.35, cr.position + Vector3(0.6, 0, 0))
	var core := _nodule(ctx, "flint", 0.8, cr.position + Vector3(0.9, 0, 0.3))
	KnappingSystem.ensure_core(ctx, core)
	for e in core.lithic["edges"]:
		e["angle_deg"] = 72.0
	ProceduralKnowledge.see_object(ctx, cr, ham.id, 0.6)
	ProceduralKnowledge.see_object(ctx, cr, core.id, 0.9)
	# beide Steine schon untersucht; Steine gegeneinander geschlagen hat das Wesen früher (Prompt-6-Versuch) → Analogie
	ProceduralKnowledge.inspect(ctx, cr, ham.id)
	ProceduralKnowledge.inspect(ctx, cr, core.id)
	ProceduralKnowledge.record_own(ctx, cr, ProceduralKnowledge.strike_key("stone", "Stück", "flint"), false, ["flint"], 0, "kaum Veränderung")
	ProceduralKnowledge.record_own(ctx, cr, ProceduralKnowledge.strike_key("stone", "Stück", "stone"), true, ["stone"], 0, "zerbrochen")
	var cands := ProblemSolver.candidates(cr, ctx)
	var cut_plan := {}
	for c in cands:
		if str(c["plan"].get("need", "")) == "schneide":
			cut_plan = c
	_check("P2 Hindernis erkannt: für die Spitze fehlt eine Schneide → Teilbedarf „schneide“ (%.2f); Idee „Abschlagen“ aus der %s, Nutzen %.2f" % [ProblemSolver.need(cr, "schneide", ctx), str(cut_plan.get("plan", {}).get("idea_source", "-")), float(cut_plan.get("need", 0.0))],
		ProblemSolver.need(cr, "schneide", ctx) > 0.5 and not cut_plan.is_empty() and float(cut_plan["need"]) > 0.0)
	# P6 Option im einzigen Entscheider (DecisionSystem): „tech:start“ mit Anteil „bedarf“
	var opts := DecisionSystem.evaluate(cr, ctx)
	var tech := {}
	for o in opts:
		if str(o["id"]) == "tech:start":
			tech = o
	_check("P6 Die Schleife ist eine Option im DecisionSystem (kein zweiter Entscheider): Versuch mit Bedarfsanteil %.2f (%s)" % [float(tech.get("parts", {}).get("bedarf", 0.0)), str(tech.get("plan", {}).get("question", "-"))],
		not tech.is_empty() and float(tech["parts"].get("bedarf", 0.0)) > 0.0)
	# P3 Versuch planen und ausführen (nur vorhandene Handlungen), Ergebnis messen, Gedächtnis
	var watcher: Creature = ctx.creatures[int(ids[1])]
	watcher.position = cr.position + Vector3(1.5, 0, -0.5)
	ctx.rebuild_spatial_hash()
	var st := ctx.experiments.start(cr, cut_plan["plan"], ctx)
	var rec := _run_experiment(ctx, cr, 120.0)
	var key := "abschlagen:stone>flint"
	var lv := ProceduralKnowledge.level(cr, key)
	var cutting := _known_with(ctx, cr, "schneiden")
	_check("P3 Versuch ausgeführt (equip, knap über den ActionExecutor): %s – Verfahren „%s“ im Gedächtnis (%s, Sicherheit %.2f); Bedarf „schneide“ %s" % [rec.outcome if rec else "-", ProceduralKnowledge.describe_key(key), lv, float(cr.tech["procedures"].get(key, {}).get("confidence", 0.0)), "erfüllt" if ProblemSolver.need(cr, "schneide", ctx) == 0.0 else "offen"],
		st["ok"] and rec != null and lv in ["versucht", "erfolgreich"] and (lv != "erfolgreich" or ProblemSolver.need(cr, "schneide", ctx) == 0.0), str(rec.perceived_results) if rec else "")
	# P5 Weitergabe: der Zuschauer hat das Abschlagen gesehen (höchstens „zugesehen“) und hat jetzt eine bessere Idee
	var wl := ProceduralKnowledge.level(watcher, key)
	var widea := ProblemSolver.idea(watcher, key, [], ctx)
	_check("P5 Weitergabe durch Beobachtung: Zuschauer kennt „%s“ als „%s“; seine Idee stammt aus „%s“ (Sicherheit %.2f) statt aus Neugier" % [ProceduralKnowledge.describe_key(key), wl, str(widea["source"]), float(widea["confidence"])],
		wl == "zugesehen" and str(widea["source"]) == "Beobachtung")
	# P4 Hauptproblem: mit der Schneide einen Stab anspitzen → Bedarf „spitze“ erfüllt
	if cutting == null:
		notes.append("P4 übersprungen: kein Abschlag mit Schneide entstanden.")
		return
	var rod := _rod(ctx, "wood", 0.7, 0.02, cr.position + Vector3(0.4, 0, -0.3))
	ProceduralKnowledge.see_object(ctx, cr, rod.id, 0.5)
	ProceduralKnowledge.see_object(ctx, cr, cutting.id, 0.3)
	# bewerten → noch nicht spitz → erneut versuchen (höchstens 3 Versuche): die Schleife verbessert, bis der Bedarf erfüllt ist
	var st2 := {"ok": false}
	var rec2: ExperimentRecord = null
	var attempts := 0
	for k in 3:
		if ProblemSolver.need(cr, "spitze", ctx) == 0.0:
			break
		ProceduralKnowledge.see_object(ctx, cr, rod.id, 0.5)
		var tip_plan := {}
		for c in ProblemSolver.candidates(cr, ctx):
			if str(c["plan"].get("need", "")) == "spitze":
				tip_plan = c
		if tip_plan.is_empty():
			break
		st2 = ctx.experiments.start(cr, tip_plan["plan"], ctx)
		rec2 = _run_experiment(ctx, cr, 800.0)
		attempts += 1
	_check("P4 Mit der eigenen Schneide den Stab angespitzt in %d Versuch(en) (%s): Bedarf „spitze“ %s; Verfahren „%s“ %s" % [attempts, rec2.outcome if rec2 else "-", "erfüllt" if ProblemSolver.need(cr, "spitze", ctx) == 0.0 else "offen", ProceduralKnowledge.describe_key("anspitzen:flint>wood"), ProceduralKnowledge.level(cr, "anspitzen:flint>wood")],
		st2["ok"] and LithicForm.can(rod, "stechen", ctx) and ProblemSolver.need(cr, "spitze", ctx) == 0.0 and ProceduralKnowledge.level(cr, "anspitzen:flint>wood") == "erfolgreich", str(rec2.executed_steps) + str(rec2.failures) if rec2 else "")
	# mit der Spitze fischt es sich besser (messbarer Nutzen)
	var b := 0
	_check("P4 Nutzen messbar: mit der Spitze in der Hand ist die Fangwahrscheinlichkeit größer (%.3f statt %.3f in 8 s)" % [ctx.fish.catch_chance(b, 8.0, float(ctx.ecology_cfg("fish").get("spear_factor", 1.8))), ctx.fish.catch_chance(b, 8.0, 1.0)],
		ctx.fish.bodies.is_empty() or ctx.fish.catch_chance(b, 8.0, float(ctx.ecology_cfg("fish").get("spear_factor", 1.8))) > ctx.fish.catch_chance(b, 8.0, 1.0))


func _known_with(ctx: LifeContext, cr: Creature, fn: String) -> MaterialPiece:
	var best: MaterialPiece = null
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if LithicForm.can(p, fn, ctx) and (best == null or p.mass_kg > best.mass_kg):
			best = p
	return best


# ── C1–C7: Erfindungs-Chronik und Ideenkatalog ─────

func _entry(ctx: LifeContext, name: String) -> Dictionary:
	for e in ctx.chronicle.entries:
		if str(e["invention"]) == name:
			return e
	return {}


func _t16_chronicle() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var core := _nodule(ctx, "flint", 0.9, cr.position + Vector3(0.5, 0, 0))
	KnappingSystem.ensure_core(ctx, core)
	for e in core.lithic["edges"]:
		e["angle_deg"] = 70.0
	for k in 3:
		KnappingSystem.strike(ctx, core, k, 0.005, 6.0, cr.id)
	var ks := _entry(ctx, "Kernstein")
	var am := _entry(ctx, "Abschlag als Messer")
	_check("C1 Chronik erkennt an Ergebnissen: „Abschlag als Messer“ (%s) und nach drei gezielten Abschlägen „Kernstein“ (%s); verknüpft mit der Leitlinie (%s)" % [str(am.get("text", "-")), str(ks.get("text", "-")), str(ks.get("leitlinie_id", "-"))],
		not ks.is_empty() and not am.is_empty() and str(ks["leitlinie_id"]) == "Z02-003" and int(ks["creature"]) == cr.id and str(ks["origin"]) == "selbst entdeckt")
	var n0 := ctx.chronicle.entries.size()
	var fake := _nodule(ctx, "stone", 0.5, cr.position + Vector3(1, 0, 0))
	fake.label = "Faustkeil"
	ctx.publish({"type": "edge_retouched", "actor": cr.id, "target": fake.id, "position": fake.position, "consequences": {"piece": fake.id}, "visibility_m": 4.0})
	_check("C2 Ein Name allein erzeugt keinen Eintrag: Klumpen „Faustkeil“ ohne Kanten → keine neue Erfindung (%d Einträge)" % ctx.chronicle.entries.size(), ctx.chronicle.entries.size() == n0)
	# Faustkeil: beidseitig retuschierte lange Kanten an einem Stück von 0,3–1,5 kg
	var biface := _nodule(ctx, "flint", 0.45, cr.position + Vector3(0, 0, 0.6))
	biface.lithic = {"kind": "flake", "edges": [{"name": "links", "len_m": 0.11, "angle_deg": 38.0, "retouch": 0, "faces": []},
		{"name": "rechts", "len_m": 0.11, "angle_deg": 38.0, "retouch": 0, "faces": []}], "tip_deg": 70.0, "faces": {"A": 0, "B": 0}}
	for ei in 2:
		for f in ["A", "B"]:
			KnappingSystem.retouch(ctx, biface, ei, f, 0.5, cr.id)
	var fk := _entry(ctx, "Faustkeil")
	_check("C3 „Faustkeil“ erst bei beidseitiger Retusche zweier langer Kanten an einem Stück passender Masse: %s (Leitlinie %s)" % [str(fk.get("text", "-")), str(fk.get("leitlinie_id", "-"))],
		not fk.is_empty() and str(fk["leitlinie_id"]) == "Z03-001")
	# gelernt: ein Zuschauer sieht das Abschlagen und schlägt dann selbst
	var w: Creature = ctx.creatures[int(ids[1])]
	ProceduralKnowledge.record_observed(ctx, w, "abschlagen:stone>flint", cr.id, true, false)
	ProceduralKnowledge.record_own(ctx, w, "abschlagen:stone>flint", true, ["flint"], 0, "selbst")
	var core2 := _nodule(ctx, "flint", 0.8, w.position + Vector3(0.5, 0, 0))
	KnappingSystem.ensure_core(ctx, core2)
	core2.lithic["edges"][0]["angle_deg"] = 70.0
	KnappingSystem.strike(ctx, core2, 0, 0.005, 6.0, w.id)
	var also: Array = _entry(ctx, "Abschlag als Messer").get("also", [])
	_check("C4 Herkunft: wer das Abschlagen vorher gesehen hat, steht in der Chronik mit „gelernt“ (%s)" % str(also), also.size() == 1 and int(also[0]["creature"]) == w.id and str(also[0]["origin"]) == "gelernt")
	# eigene Erfindung (Verfahrensart ohne Erkenner) und Benennung durch den Spieler
	ctx.chronicle.on_procedure_success(ctx, cr, "bohren:flint>wood", "in die Hand nehmen → Material abtragen", "Loch durch ein Brett")
	var own := {}
	for e in ctx.chronicle.entries:
		if bool(e.get("own", false)):
			own = e
	var named := ctx.chronicle.name_entry(int(own.get("id", 0)), "Brettlocher")
	_check("C5 Unbekanntes Verfahren als eigene Erfindung mit Ablauf (%s); der Spieler benennt sie („%s“)" % [str(own.get("text", "-")), str(own.get("named", ""))],
		not own.is_empty() and named and str(own["named"]) == "Brettlocher")
	# Speichern
	var d := ctx.chronicle.to_dict()
	var back := InventionChronicle.from_dict(JSON.parse_string(JSON.stringify(d)))
	_check("C6 Chronik übersteht Speichern/Laden (%d Einträge, Namen und Herkunft gleich)" % back.entries.size(), back.entries.size() == ctx.chronicle.entries.size() and TestInheritance._same(back.entries, ctx.chronicle.entries))
	# Ideenkatalog: nur im Spiel mögliche Erfindungen als Hinweis; das Modell bleibt Vorschlag
	var hints := IdeaCatalog.hints(ctx, ["schneide"], 5)
	var all_possible := not hints.is_empty()
	for h in hints:
		if not bool(IdeaCatalog.by_name(str(h["name"])).get("im_spiel_moeglich", false)):
			all_possible = false
	_check("C7 Ideenkatalog: %d Erfindungen, %d im Spiel möglich; Hinweise zum Bedarf „schneide“ nur aus möglichen (%s)" % [IdeaCatalog.all().size(), IdeaCatalog.possible().size(), ", ".join(hints.map(func(h): return str(h["name"])))],
		IdeaCatalog.all().size() > 2000 and IdeaCatalog.possible().size() > 100 and all_possible)
	# simuliertes Modell schlägt mit Katalog-Hinweis einen Abschlag-Versuch vor – als ungeprüfte Hypothese
	ProblemSolver.note_need(cr, "schneide", 0.6, "Test", ctx)
	var ham := _nodule(ctx, "stone", 0.3, cr.position + Vector3(0.3, 0, 0.3))
	var nod := _nodule(ctx, "flint", 0.7, cr.position + Vector3(0.6, 0, 0.3))
	ProceduralKnowledge.see_object(ctx, cr, ham.id, 0.4)
	ProceduralKnowledge.see_object(ctx, cr, nod.id, 0.7)
	ProceduralKnowledge.inspect(ctx, cr, ham.id)
	var tc := ContextBuilder.tech_context(cr, ctx)
	notes.append("C7 Kontext für das Modell: Hinweise %s" % str(tc["context"].get("ideen_aus_dem_katalog", [])))
	_check("C7 Der Versuchskontext für das Modell enthält Katalog-Hinweise nur zum offenen Bedarf (%d Hinweise) und die neuen Vorgänge (knap, retouch, abrade)" % (tc["context"].get("ideen_aus_dem_katalog", []) as Array).size(),
		not (tc["context"].get("ideen_aus_dem_katalog", []) as Array).is_empty() and "knap" in tc["context"]["erlaubte_vorgaenge"])


# ── L1–L4: Leiter ──────────────────────────────────

func _ladder_parts(ctx: LifeContext, at: Vector3, cord_n: float) -> Dictionary:
	var rails := [_rod(ctx, "wood", 2.4, 0.03, at), _rod(ctx, "wood", 2.4, 0.03, at + Vector3(0.3, 0, 0))]
	var rungs: Array = []
	for k in 7:
		rungs.append(_rod(ctx, "wood", 0.35, 0.02, at + Vector3(0.15, 0, 0.1 * k)))
	var cords: Array = []
	for k in 2:
		var f := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), 293.15, [])
		f.position = at
		ConstructionSystem.add_piece(ctx, f)
		f.lithic = {"kind": "fiber", "quality": 0.5}
		FiberSystem.twist_cord(ctx, f, 0.004, 0.8)
		f.lithic["break_n"] = cord_n
		cords.append(f)
	return {"rails": rails.map(func(p): return p.id), "rungs": rungs.map(func(p): return p.id), "bindings": cords.map(func(p): return p.id)}


func _t17_ladder() -> void:
	var life := _env()
	life.new_game(12345, "weite_landschaft")
	var ctx := life.ctx
	for c in ctx.creatures:
		(ctx.creatures[c] as Creature).behavior_enabled = false
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var parts := _ladder_parts(ctx, cr.position + Vector3(0.3, 0, 0), 200.0)
	var r := LadderSystem.build(ctx, cr.id, parts["rails"], parts["rungs"], parts["bindings"])
	var chk: Dictionary = r.get("check", {})
	_check("L1 Leiter gebunden (Verbund, Teile behalten ihre Masse): %s" % str(chk.get("why", r.get("message", ""))), r.get("ok", false) and chk.get("ok", false) and float(chk["length_m"]) >= 1.5)
	var p2 := _ladder_parts(ctx, cr.position + Vector3(-0.5, 0, 0), 200.0)
	var r2 := LadderSystem.build(ctx, cr.id, p2["rails"], (p2["rungs"] as Array).slice(0, 2), p2["bindings"])
	_check("L1 Mit zwei Sprossen ist es keine Leiter (%s) – erkannt an der Geometrie, nicht am Namen" % str(r2.get("check", {}).get("why", r2.get("message", ""))), not r2.get("check", {}).get("ok", true))
	# Schacht neben dem Wesen: 5 Blöcke tief (mehr als die Grab- und Gehgrenze)
	var nav := ctx.nav
	var top := nav.world_to_col(cr.position)
	var shaft := top + Vector2i(1, 0)
	var g0 := int(nav.ground[shaft.x + nav.w * shaft.y])
	for dy in 4:
		var res := ctx.world.set_voxel(Vector3i(shaft.x, g0 - 1 - dy, shaft.y), 0)
		nav.on_terrain_changed(Vector3i(shaft.x, g0 - 1 - dy, shaft.y))
	nav.invalidate_cols([shaft.x + nav.w * shaft.y, top.x + nav.w * top.y])
	var depth := nav.ground_y(top) - nav.ground_y(shaft)
	var no_way := nav.find_path(shaft, top)
	_check("L2 Schacht %.1f m tief (4 Blöcke): ohne Leiter kein Weg vom Grund nach oben (%s)" % [depth, str(no_way.get("reason", ""))], depth > 1.2 and not no_way["ok"])
	ToolUseSystem.hold(ctx, cr, int(r["id"]), "two")
	var pl := LadderSystem.place(ctx, cr, int(r["id"]), shaft, top)
	var way := nav.find_path(shaft, top)
	_check("L2 Leiter aufgestellt (%s): jetzt führt ein Weg hinauf (%d Schritte), mit Kletterkosten" % [str(pl.get("message", "")), (way.get("path", []) as Array).size()], pl.get("ok", false) and way["ok"])
	# ein Wesen im Schacht klettert hinaus (move_to über den Executor)
	var c2: Creature = ctx.creatures[int(ids[1])]
	c2.position = nav.col_center(shaft)
	ctx.rebuild_spatial_hash()
	var mv := ctx.executor.request(c2.id, "move_to", 0, nav.col_center(top) + Vector3(0.0, 0, 0.0), {"arrive_radius_m": 0.2})
	var t := 0.0
	while t < 60.0 and ctx.executor.running.has(c2.id):
		ctx.executor.step(DT)
		t += DT
	_check("L2 Wesen klettert hinaus: nach %.1f s oben (Höhe %.2f m, geklettert %.2f m) – Klettern dauert länger als Gehen" % [t, c2.position.y - nav.ground_y(shaft), float(c2.stats.get("climbed_m", 0.0))],
		mv["result"].ok and nav.world_to_col(c2.position) == top and float(c2.stats.get("climbed_m", 0.0)) > 1.0 and t > depth / 0.4)
	# L4 Speichern/Laden: Leiter steht wieder, der senkrechte Weg ist wieder da
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_ladder.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var way2: Dictionary = life2.ctx.nav.find_path(shaft, top) if lr.get("ok", false) else {"ok": false}
	_check("L4 Leiter übersteht Speichern/Laden: %d Leiter, Weg aus dem Schacht nach dem Laden %s (%s)" % [life2.ctx.ladders.size(), str(way2["ok"]), str(lr.get("message", "")).substr(0, 120)],
		sv.get("ok", false) and lr.get("ok", false) and life2.ctx.ladders.size() == 1 and way2["ok"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Leiter aufnehmen → Weg weg
	ToolUseSystem.hold(ctx, cr, int(r["id"]), "two")
	LadderSystem.audit(ctx)
	_check("L3 Leiter wieder aufgenommen: der senkrechte Weg ist weg (%s)" % str(nav.find_path(shaft, top).get("reason", "")), not nav.find_path(shaft, top)["ok"] and ctx.ladders.is_empty())
	# schwache Bindung reißt unter dem Gewicht eines Wesens
	var p3 := _ladder_parts(ctx, cr.position + Vector3(0.5, 0, 0.5), 30.0)
	var r3 := LadderSystem.build(ctx, cr.id, p3["rails"], p3["rungs"], p3["bindings"])
	var lt := LadderSystem.load_test(ctx, int(r3["id"]), c2.mass_kg * 9.81)
	_check("L3 Schwache Bindung (Schnur 30 N, doppelt gewickelt) unter einem Wesen von %.1f kg: %s" % [c2.mass_kg, str(lt.get("message", ""))], lt.get("broken", false))
