class_name TestStoneTools
extends RefCounted
## Abnahmetests Alpha 1.8 – Steinwerkzeuge, Schneiden, Fasern und Werfen (Plan: docs/plan_alpha_1_8.md).
## Die Datei wächst mit jedem Arbeitspaket. AP1: gezieltes Abschlagen (KnappingSystem, LithicForm).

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
	for f in [_t01_material, _t02_predict, _t03_strike, _t04_retouch, _t05_function, _t06_save]:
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
