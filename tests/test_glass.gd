class_name TestGlass
extends RefCounted
## Abnahmetests Alpha 1.13, Nachtrag D19 – Glas und Auszüge, Salzsieden (Plan: docs/plan_alpha_1_13.md Abschnitt „Nachtrag D19“;
## Roadmap 1.13 „Glas (D19)“, „Auszüge (D19)“). Gezielte Regeltests mit direkten Zeitschritten (Temperatur gesetzt, Wärme aus
## der Umgebung gebucht); das Erreichen der Ofentemperatur mit Luftzufuhr prüft test_ceramics (K6, K7).

const DT := 1.0 / 60.0
const DT2 := 1.0 / 20.0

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
	for f in [_t01_batch, _t02_decompose, _t03_melt, _t04_shape, _t05_glaze, _t06_potash, _t07_dye_tan, _t08_heal_poison, _t09_salt_boiling, _t10_save, _t11_lichtung]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Glas-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Glas D19] " + name, "ok": ok, "detail": detail})


func _sci(x: float) -> String:
	return String.num_scientific(x)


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


func _game(map: String = "lichtung") -> LifeSimulation:
	var life := _env()
	life.new_game(12345, map)
	for cid in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[cid]
		cr.behavior_enabled = false
		cr.metabolism.energy_j = cr.metabolism.energy_capacity_j
		cr.metabolism.start_energy_j = cr.metabolism.energy_j
	life.set_meta("b0", float(life.ctx.sim.thermal.ledger(life.ctx.sim.registry)["balance_j"]))
	return life


func _ids(life: LifeSimulation) -> Array:
	var ids := life.ctx.creatures.keys()
	ids.sort()
	return ids


func _run(life: LifeSimulation, seconds: float, dt: float = DT) -> void:
	for i in int(seconds / dt):
		life.step(dt)


func _thermal(life: LifeSimulation) -> float:
	life.ctx.kilns._sync_store()      # gespeicherte Reaktionswärme in die Wärmebilanz (sonst je Takt des Moduls)
	return float(life.ctx.sim.thermal.ledger(life.ctx.sim.registry)["balance_j"]) - float(life.get_meta("b0", 0.0))


func _set_energy(life: LifeSimulation, mp: MaterialPiece, e: float) -> void:
	life.ctx.sim.thermal.environment_energy_j += mp.thermal_energy_j - e
	mp.thermal_energy_j = e


func _set_temp(life: LifeSimulation, mp: MaterialPiece, t_k: float) -> void:
	_set_energy(life, mp, mp.mass_kg * mp.material().enthalpy_from_temperature(minf(t_k, mp.material().valid_max_k), 0.0))


func _piece(life: LifeSimulation, mat: String, shape: String, dims: Vector3, pos: Vector3, label: String = "", cavity: float = 0.0) -> MaterialPiece:
	var r := ConstructionSystem.new_piece(life.ctx, mat, shape, dims, 293.15, pos, "test_equipment", label, true, cavity)
	var mp: MaterialPiece = r["piece"]
	life.ctx.sim.thermal.environment_energy_j -= mp.thermal_energy_j
	return mp


## Stück mit genau kg Masse (Testaufbau; Wärme aus der Umgebung).
func _mass_piece(life: LifeSimulation, mat: String, kg: float, pos: Vector3, label: String) -> MaterialPiece:
	var m: MaterialDefinition = life.ctx.sim.materials.get_material(mat)
	var d := pow(6.0 * kg / m.density / PI, 1.0 / 3.0)
	var mp := _piece(life, mat, "lump", Vector3(d, d, d), pos, label)
	_set_energy(life, mp, kg * m.enthalpy_from_temperature(293.15, 0.0))
	mp.mass_kg = kg
	return mp


func _clay(life: LifeSimulation, kg: float, pos: Vector3, w: float) -> MaterialPiece:
	var mp := _mass_piece(life, "clay", kg, pos, "Ton")
	ClaySystem.ensure_body(life.ctx, mp)
	var dry := float(mp.lithic["dry_kg"])
	var dw := (w - float(mp.lithic["water"])) * dry
	if dw > 0.0:
		life.ctx.kilns.book["water_added_l"] = float(life.ctx.kilns.book["water_added_l"]) + dw
	else:
		life.ctx.kilns.book["evaporated_l"] = float(life.ctx.kilns.book["evaporated_l"]) - dw
	mp.lithic["water"] = w
	ClaySystem.set_mass(life.ctx, mp, dry * (1.0 + w))
	return mp


## Gebranntes Tonstück (direkt gebrannt, Testaufbau wie test_ceramics).
func _fired(life: LifeSimulation, cr: Creature, product: String, kg: float, pos: Vector3) -> MaterialPiece:
	var mp := _clay(life, kg * 1.22, pos, 0.22)
	ClaySystem.form(life.ctx, cr, mp.id, product, "wulst")
	var dry := float(mp.lithic["dry_kg"])
	life.ctx.kilns.book["evaporated_l"] = float(life.ctx.kilns.book["evaporated_l"]) + float(mp.lithic["water"]) * dry
	mp.lithic["water"] = 0.0
	ClaySystem.set_mass(life.ctx, mp, dry)
	_set_temp(life, mp, 1100.0)
	for i in 400:
		ClaySystem.fire_step(life.ctx, mp, 1100.0, 10.0)
		if float(mp.lithic["fired"]) >= 1.0:
			break
	_set_temp(life, mp, 293.15)
	return mp


func _water(life: LifeSimulation, vid: int, l: float) -> void:
	var f: FarmSystem = life.ctx.farm
	f.water_in[vid] = float(f.water_in.get(vid, 0.0)) + l
	f.book["water_taken_l"] = float(f.book["water_taken_l"]) + l


func _wait_action(life: LifeSimulation, cid: int, max_s: float = 120.0) -> Dictionary:
	var t := 0.0
	while life.ctx.executor.running.has(cid) and t < max_s:
		_run(life, 0.5)
		t += 0.5
	var hist: Array = life.ctx.executor.history
	for i in range(hist.size() - 1, -1, -1):
		if int(hist[i]["actor"]) == cid:
			return hist[i]
	return {}


## Gemenge aus Sand, Pottasche, Kalkstein (kg) über die Handlung.
func _batch(life: LifeSimulation, cr: Creature, sand: float, potash: float, lime: float) -> Dictionary:
	var ctx := life.ctx
	var ids: Array = []
	ids.append(_mass_piece(life, "sand", sand, cr.position + Vector3(0.3, 0, 0), "Sand").id)
	if potash > 0.0:
		ids.append(_mass_piece(life, "potash", potash, cr.position + Vector3(0, 0, 0.3), "Pottasche").id)
	if lime > 0.0:
		ids.append(_mass_piece(life, "limestone", lime, cr.position + Vector3(-0.3, 0, 0), "Kalkstein").id)
	var r := ctx.executor.request(cr.id, "mix_glass_batch", 0, null, {"pieces": ids})
	var h := _wait_action(life, cr.id, 60.0)
	return {"ok": (r["result"] as ActionResult).ok and str(h.get("status", "")) == "succeeded", "id": int(h.get("consumed", {}).get("result", {}).get("id", 0)), "msg": str(h.get("message", ""))}


## Direkt geheizt: Temperatur halten (jeden Schritt nachgeheizt aus der Umgebung – wie eine Brennkammer, Testaufbau).
func _heat(life: LifeSimulation, mp: MaterialPiece, t_k: float, seconds: float, step_s: float = 10.0) -> void:
	for i in int(seconds / step_s):
		if not life.ctx.material_pieces.has(mp.id):
			return
		_set_temp(life, mp, t_k)
		if GlassSystem.is_batch(mp):
			GlassSystem.melt_step(life.ctx, mp, step_s)
		elif mp.lithic.has("glaze"):
			GlassSystem.glaze_step(life.ctx, mp, step_s)


# ── GL1 Gemenge ─────

func _t01_batch() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var b := _batch(life, cr, 0.7, 0.25, 0.15)
	var mp: MaterialPiece = ctx.material_pieces.get(int(b["id"]), null)
	var liq := GlassSystem.liquidus_k(ctx, mp.lithic) - 273.15 if mp != null else 0.0
	_check("GL1 Glasgemenge gemischt (%s): Masse %.3f kg = Summe der Stücke 1.100 kg; Flussmittel %.1f %%, Kalk %.1f %%, Liquidus %.0f °C" % [b["msg"], mp.mass_kg if mp != null else 0.0,
		GlassSystem.flux_frac(mp.lithic) * 100.0 if mp != null else 0.0, GlassSystem.cao_frac(mp.lithic) * 100.0 if mp != null else 0.0, liq],
		bool(b["ok"]) and mp != null and absf(mp.mass_kg - 1.1) < 1e-9 and liq > 1000.0 and liq < 1250.0 and _thermal(life) < 1e-3 and _thermal(life) > -1e-3)
	var b2 := _batch(life, cr, 0.2, 0.5, 0.3)
	_check("GL1 Ohne genug Sand kein Gemenge (%s)" % str(b2["msg"]).substr(0, 60), not bool(b2["ok"]))


# ── GL2 Zerfall der Carbonate ─────

func _t02_decompose() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var mp: MaterialPiece = ctx.material_pieces[int(_batch(life, cr, 0.7, 0.25, 0.15)["id"])]
	var m0 := mp.mass_kg
	var co2_0 := float(ctx.kilns.book.get("glass_co2_kg", 0.0))
	var r0 := float(ctx.kilns.book.get("reaction_j", 0.0))
	_heat(life, mp, 1300.0, 3600.0)
	var co2 := float(ctx.kilns.book.get("glass_co2_kg", 0.0)) - co2_0
	var exp_co2 := 0.15 * (1.0 - GlassSystem.M_CAO / GlassSystem.M_CACO3) + 0.25 * (1.0 - GlassSystem.M_K2O / GlassSystem.M_K2CO3)
	ctx.kilns._sync_store()
	_check("GL2 Bei 1.027 °C (unter der Liquidustemperatur) zerfallen Kalk und Pottasche: CO₂ %.1f g (Stöchiometrie %.1f g), Masse %.3f → %.3f kg, Reaktionswärme %.0f kJ gespeichert; noch kein Glas (%s); Wärmebilanz %s J" % [co2 * 1000.0, exp_co2 * 1000.0, m0, mp.mass_kg, (float(ctx.kilns.book.get("reaction_j", 0.0)) - r0) / 1000.0, mp.material_id, _sci(_thermal(life))],
		absf(co2 - exp_co2) < 1e-6 and absf(m0 - mp.mass_kg - co2) < 1e-9 and mp.material_id == "glass_batch" and absf(_thermal(life)) < 1e-3)


# ── GL3 Schmelzen ─────

func _t03_melt() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var a: MaterialPiece = ctx.material_pieces[int(_batch(life, cr, 0.7, 0.25, 0.15)["id"])]
	var liq := GlassSystem.liquidus_k(ctx, a.lithic)
	_heat(life, a, liq - 30.0, 3600.0)
	var before := a.material_id
	_heat(life, a, liq + 60.0, 3600.0)
	_check("GL3 Über der Liquidustemperatur (%.0f °C) wird das Gemenge Glas (vorher bei −30 K: %s, nachher %s, wasserbeständig %s); Wärmebilanz %s J" % [liq - 273.15, before, a.material_id, str(a.lithic.get("durable", false)), _sci(_thermal(life))],
		before == "glass_batch" and a.material_id == "glass" and bool(a.lithic.get("durable", false)) and absf(_thermal(life)) < 1e-3)
	var nolime: MaterialPiece = ctx.material_pieces[int(_batch(life, cr, 0.7, 0.3, 0.0)["id"])]
	_heat(life, nolime, GlassSystem.liquidus_k(ctx, nolime.lithic) + 60.0, 7200.0)
	var pure := _mass_piece(life, "sand", 0.5, cr.position, "Sand")
	var pb := GlassSystem.make_batch(ctx, cr, [pure.id])
	var pmp: MaterialPiece = ctx.material_pieces.get(int(pb.get("id", 0)), null)
	if pmp != null:
		_heat(life, pmp, 1523.0, 7200.0)
	_check("GL3 Ohne Kalk entsteht Glas, das nicht wasserbeständig ist (%s, beständig %s); reiner Sand schmilzt bei 1.250 °C nicht (Liquidus %.0f °C → %s)" % [nolime.material_id, str(nolime.lithic.get("durable", true)), (GlassSystem.liquidus_k(ctx, pmp.lithic) - 273.15) if pmp != null else 0.0, pmp.material_id if pmp != null else "?"],
		nolime.material_id == "glass" and not bool(nolime.lithic.get("durable", true)) and pmp != null and pmp.material_id == "glass_batch")


# ── GL4 Formen ─────

func _t04_shape() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var g: MaterialPiece = ctx.material_pieces[int(_batch(life, cr, 1.4, 0.5, 0.3)["id"])]
	_heat(life, g, GlassSystem.liquidus_k(ctx, g.lithic) + 80.0, 7200.0)
	var rod := _piece(life, "wood", "rod", Vector3(0.4, 0.015, 0.015), cr.position, "Stab")
	ToolUseSystem.hold(ctx, cr, rod.id, "one")
	_set_temp(life, g, 700.0)
	var r0 := ctx.executor.request(cr.id, "shape_glass", g.id, null, {"product": "perle"})
	var h0 := _wait_action(life, cr.id, 20.0)
	_set_temp(life, g, 1300.0)
	ctx.executor.request(cr.id, "shape_glass", g.id, null, {"product": "perle"})
	var h1 := _wait_action(life, cr.id, 20.0)
	var bead: MaterialPiece = ctx.material_pieces.get(int(h1.get("consumed", {}).get("result", {}).get("id", 0)), null)
	_check("GL4 Kaltes Glas lässt sich nicht formen (%s); heiß (1.027 °C) um einen Stab: Glasperle (%s, %.0f g, Loch %s)" % [str(h0.get("message", "")).substr(0, 50), str(h1.get("message", "")).substr(0, 50), (bead.mass_kg if bead != null else 0.0) * 1000.0, str(bead.lithic.get("hole", false)) if bead != null else "?"],
		str(h0.get("status", "")) == "failed" and bead != null and bead.material_id == "glass" and bool(bead.lithic.get("hole", false)))
	var core := _clay(life, 0.3, cr.position + Vector3(0.3, 0, 0), 0.2)
	_set_temp(life, g, 1300.0)
	ctx.executor.request(cr.id, "shape_glass", g.id, null, {"product": "kern", "helper": core.id})
	var h2 := _wait_action(life, cr.id, 30.0)
	var mold := _fired(life, cr, "gussform", 0.6, cr.position + Vector3(-0.3, 0, 0))
	_set_temp(life, g, 1300.0)
	ctx.executor.request(cr.id, "shape_glass", g.id, null, {"product": "form", "helper": mold.id})
	var h3 := _wait_action(life, cr.id, 30.0)
	_set_temp(life, g, 1420.0)
	ctx.executor.request(cr.id, "shape_glass", g.id, null, {"product": "form", "helper": mold.id})
	var h4 := _wait_action(life, cr.id, 30.0)
	var chron: Array = []
	for e in ctx.chronicle.entries:
		chron.append(str(e["invention"]))
	_check("GL4 Gefäß über einem Tonkern (%s); in die Gussform erst über %.0f °C (bei 1.027 °C: %s; bei 1.147 °C: %s); Chronik %s; Wärmebilanz %s J" % [str(h2.get("message", "")).substr(0, 40), float(db.config("ceramics")["glass"]["pour_k"]) - 273.15, str(h3.get("status", "")), str(h4.get("status", "")), str(chron.filter(func(x): return str(x).begins_with("Glas") or str(x).begins_with("Kern"))), _sci(_thermal(life))],
		str(h2.get("status", "")) == "succeeded" and str(h3.get("status", "")) == "failed" and str(h4.get("status", "")) == "succeeded" and "Glasperle" in chron and "Kerngeformtes Glasgefäß" in chron
		and "Glasgefäß aus der Form" in chron and absf(_thermal(life)) < 1e-3)


# ── GL5 Glasur ─────

func _t05_glaze() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var pot := _fired(life, cr, "gefaess", 1.5, cr.position + Vector3(0.4, 0, 0))
	var por0 := float(pot.lithic.get("porosity", 0.0))
	var bt: MaterialPiece = ctx.material_pieces[int(_batch(life, cr, 0.35, 0.12, 0.06)["id"])]
	ToolUseSystem.hold(ctx, cr, bt.id, "one")
	var m0 := pot.mass_kg
	var r := ctx.executor.request(cr.id, "apply_glaze", pot.id)
	var h := _wait_action(life, cr.id, 60.0)
	var wb0: Dictionary = ClaySystem.water_balance(ctx)
	var tl := GlassSystem.liquidus_k(ctx, pot.lithic.get("glaze", {}))
	_heat(life, pot, tl + 60.0, 7200.0)
	var wb1: Dictionary = ClaySystem.water_balance(ctx)
	_check("GL5 Glasur aufgetragen (%s, Masse %.3f → %.3f kg) und über %.0f °C gebrannt: glasiert %.2f, Porosität %.3f → %.3f; Tonbilanz geschlossen (%s, %s kg)" % [str(h.get("message", "")).substr(0, 50), m0, pot.mass_kg, tl - 273.15, float(pot.lithic.get("glazed", 0.0)), por0, float(pot.lithic.get("porosity", -1.0)), _sci(float(wb0["error_kg"])), _sci(float(wb1["error_kg"]))],
		(r["result"] as ActionResult).ok and float(pot.lithic.get("glazed", 0.0)) >= 1.0 and float(pot.lithic.get("porosity", 1.0)) == 0.0 and absf(float(wb1["error_kg"])) < 1e-6 and absf(_thermal(life)) < 1e-3)


# ── EX1 Pottasche aus Asche ─────

func _t06_potash() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := cr.position
	var pot := _fired(life, cr, "gefaess", 2.0, p + Vector3(0.3, 0, 0))
	_water(life, pot.id, 0.25)
	var ash := _mass_piece(life, "ash", 0.12, p, "Asche")
	ToolUseSystem.hold(ctx, cr, ash.id, "one")
	var r := ctx.executor.request(cr.id, "extract_add", pot.id)
	var h := _wait_action(life, cr.id, 20.0)
	var ex: ExtractSystem = ctx.kilns.extract
	for i in 30:
		ex.step(60.0)
	var soaked := ex.dissolved(pot.id, "pottasche")
	var wood := _piece(life, "wood", "rod", Vector3(0.5, 0.04, 0.04), pot.position + Vector3(0.25, 0, 0), "Brennholz")
	ctx.fire.ignite_piece(wood, "Testfeuer", 0)
	var t := 0.0
	while float(ctx.farm.water_in.get(pot.id, 0.0)) > 0.0 and t < 1500.0:
		_run(life, 5.0, DT2)
		t += 5.0
		if not ctx.fire.is_burning(wood.id) and float(ctx.farm.water_in.get(pot.id, 0.0)) > 0.0:
			wood = _piece(life, "wood", "rod", Vector3(0.5, 0.04, 0.04), pot.position + Vector3(0.25, 0, 0), "Brennholz")
			ctx.fire.ignite_piece(wood, "Testfeuer", 0)
	ex.step(60.0)
	var dry := float(ex.vessels.get(pot.id, {}).get("dry", {}).get("pottasche", 0.0))
	var r2 := ctx.executor.request(cr.id, "scrape_potash", pot.id)
	var h2 := _wait_action(life, cr.id, 30.0)
	var pp: MaterialPiece = ctx.material_pieces.get(int(h2.get("consumed", {}).get("result", {}).get("id", 0)), null)
	_check("EX1 Asche ausgelaugt (%s): eingeweicht %.1f g Pottasche gelöst; am Feuer eingekocht (%.0f s, Wasserbuch %s l), trocken %.1f g → Stück Pottasche %.1f g; Bilanz der Auszüge %s kg" % [str(h.get("message", "")).substr(0, 50), soaked * 1000.0, t, _sci(ctx.farm.water_error_l()), dry * 1000.0, (pp.mass_kg if pp != null else 0.0) * 1000.0, _sci(ex.balance_error_kg())],
		(r["result"] as ActionResult).ok and soaked > 0.0 and dry > soaked and pp != null and pp.material_id == "potash" and absf(ex.balance_error_kg()) < 1e-9 and absf(ctx.farm.water_error_l()) < 1e-6 and (r2["result"] as ActionResult).ok)


# ── EX2 Färben und Gerben ─────

func _t07_dye_tan() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := cr.position
	var ex: ExtractSystem = ctx.kilns.extract
	var pot := _fired(life, cr, "gefaess", 2.0, p + Vector3(0.3, 0, 0))
	_water(life, pot.id, 2.0)
	var berries := ctx.create_item({"food_id": "N001", "kind": "P007", "energy_j_per_kg": 45000.0, "nutrients_g_per_kg": 60.0}, 0.8, cr.id, p, 0)
	ctx.ledger.god_kg += 0.8
	cr.carried_item_id = berries.id
	var l0 := ctx.ledger.balance_error(ctx)
	ctx.executor.request(cr.id, "extract_add", pot.id)
	_wait_action(life, cr.id, 20.0)
	for i in 200:
		ex.step(60.0)
	var cord := _piece(life, "plant_fiber", "cord", Vector3(0.5, 0.004, 0.004), p, "Schnur")
	var r := ctx.executor.request(cr.id, "dye", pot.id, null, {"piece": cord.id})
	var h := _wait_action(life, cr.id, 40.0)
	_check("EX2 Beeren eingeweicht: Farbstoff %.2f g gelöst; Schnur gefärbt (%s → Farbe %s); Nahrungsbilanz (Portion als Werkstoff) %s; Bilanz der Auszüge %s kg" % [ex.dissolved(pot.id, "farbstoff_rot") * 1000.0 + float(cord.lithic.get("dye_kg", 0.0)) * 1000.0, str(h.get("message", "")).substr(0, 40), str(cord.lithic.get("color", "")), _sci(ctx.ledger.balance_error(ctx) - l0), _sci(ex.balance_error_kg())],
		(r["result"] as ActionResult).ok and str(cord.lithic.get("color", "")) == "rotviolett" and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9 and absf(ex.balance_error_kg()) < 1e-9)
	var pot2 := _fired(life, cr, "gefaess", 2.0, p + Vector3(-0.3, 0, 0))
	_water(life, pot2.id, 3.0)
	var leaves := ctx.create_item({"food_id": "N004", "kind": "P008", "energy_j_per_kg": 24000.0, "nutrients_g_per_kg": 60.0}, 1.2, cr.id, p, 0)
	ctx.ledger.god_kg += 1.2
	cr.carried_item_id = leaves.id
	ctx.executor.request(cr.id, "extract_add", pot2.id)
	_wait_action(life, cr.id, 20.0)
	for i in 300:
		ex.step(60.0)
	var hide := _piece(life, "hide", "mat", Vector3(0.6, 0.5, 0.004), p, "Haut")
	hide.lithic = {"kind": "tierisch", "part": "hide", "raw": false, "clean": true}
	var r2 := ctx.executor.request(cr.id, "tan_bark", pot2.id, null, {"hide": hide.id})
	var h2 := _wait_action(life, cr.id, 1200.0)
	_check("EX2 Blätter des Waldstrauchs als Gerbbrühe: Haut lohgegerbt (%s; gegerbt %s, Art %s)" % [str(h2.get("message", "")).substr(0, 60), str(hide.lithic.get("tanned", false)), str(hide.lithic.get("tan_how", ""))],
		(r2["result"] as ActionResult).ok and bool(hide.lithic.get("tanned", false)) and str(hide.lithic.get("tan_how", "")) == "Lohe")


# ── EX3 Wirkstoff: Heilauszug und Pfeilgift ─────

func _t08_heal_poison() -> void:
	var life := _game("lichtung_jahreslauf")
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := cr.position
	var ex: ExtractSystem = ctx.kilns.extract
	var pot := _fired(life, cr, "gefaess", 2.0, p + Vector3(0.3, 0, 0))
	_water(life, pot.id, 1.0)
	var herb := ctx.create_item({"food_id": "N004", "kind": "P018", "energy_j_per_kg": 24000.0, "nutrients_g_per_kg": 60.0}, 0.3, cr.id, p, 0)
	ctx.ledger.god_kg += 0.3
	cr.carried_item_id = herb.id
	ctx.executor.request(cr.id, "extract_add", pot.id)
	_wait_action(life, cr.id, 20.0)
	for i in 300:
		ex.step(60.0)
	cr.health.damage_part(cr.plan, cr.plan.root_id(), 0.5, "Testaufbau", ctx.now())
	var d0 := cr.health.damage_of(cr.plan.root_id())
	var l0 := ctx.ledger.balance_error(ctx)
	var r := ctx.executor.request(cr.id, "extract_take", pot.id)
	var h := _wait_action(life, cr.id, 20.0)
	var it: FoodItem = ctx.items.get(cr.carried_item_id, null)
	var pot_eq := it.potency * it.mass_kg if it != null else 0.0
	ctx.executor.request(cr.id, "eat", cr.carried_item_id)
	_wait_action(life, cr.id, 120.0)
	var d1 := cr.health.damage_of(cr.plan.root_id())
	var heal_exp := float(db.config("ecology")["effects"]["P018"]["heal_per_kg"]) * pot_eq
	_check("EX3 Heilauszug getrunken (%s): wirkt wie %.0f g Blätter → Schaden %.3f → %.3f (erwartet −%.3f); Nahrungsbilanz geschlossen (%s)" % [str(h.get("message", "")).substr(0, 50), pot_eq * 1000.0, d0, d1, heal_exp, _sci(ctx.ledger.balance_error(ctx) - l0)],
		(r["result"] as ActionResult).ok and pot_eq > 0.01 and d1 < d0 - heal_exp * 0.5 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	# Pfeilgift
	var pot2 := _fired(life, cr, "gefaess", 2.0, p + Vector3(-0.3, 0, 0))
	_water(life, pot2.id, 1.0)
	var poison := ctx.create_item({"food_id": "N004", "kind": "P019", "energy_j_per_kg": 24000.0, "nutrients_g_per_kg": 60.0}, 0.3, cr.id, p, 0)
	ctx.ledger.god_kg += 0.3
	cr.carried_item_id = poison.id
	ctx.executor.request(cr.id, "extract_add", pot2.id)
	_wait_action(life, cr.id, 20.0)
	for i in 300:
		ex.step(60.0)
	var tip := _piece(life, "flint", "flake", Vector3(0.04, 0.02, 0.008), p, "Spitze")
	ToolUseSystem.hold(ctx, cr, tip.id, "one")
	var r2 := ctx.executor.request(cr.id, "coat_poison", pot2.id)
	var h2 := _wait_action(life, cr.id, 20.0)
	ctx.animals_sys.enabled = true
	var an: Animal = ctx.animals_sys.make_animal("grasfresser", 0, 1.0, {"size_factor": 1.0, "speed_factor": 1.0}, p + Vector3(3, 0, 0), "f", 991, 0.8)
	ctx.animals_sys.book["start_kg"] += an.mass_kg
	var dmg0 := an.health.damage_of("torso")
	var pd := ExtractSystem.poison_hit(ctx, an, tip.id, cr)
	var pd2 := ExtractSystem.poison_hit(ctx, an, tip.id, cr)
	var chron: Array = []
	for e in ctx.chronicle.entries:
		chron.append(str(e["invention"]))
	_check("EX3 Spitze mit Gift bestrichen (%s); Treffer am Tier: zusätzlicher Schaden %.3f (Torso %.3f → %.3f), beim zweiten Treffer kein Gift mehr (%.3f); Chronik „Pfeilgift“: %s" % [str(h2.get("message", "")).substr(0, 40), pd, dmg0, an.health.damage_of("torso"), pd2, str("Pfeilgift" in chron)],
		(r2["result"] as ActionResult).ok and pd > 0.0 and pd2 == 0.0 and "Pfeilgift" in chron)


# ── SS1 Salzsieden ─────

func _t09_salt_boiling() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := cr.position
	var pot := _fired(life, cr, "gefaess", 2.0, p + Vector3(0.3, 0, 0))
	_water(life, pot.id, 0.3)
	# Testaufbau: Meerwasser (35,9 g Salz je l), gebucht wie aus dem Meer geschöpft
	ctx.farm.salt_in[pot.id] = 0.3 * 0.0359
	ctx.farm.book["salt_from_sea_kg"] = float(ctx.farm.book.get("salt_from_sea_kg", 0.0)) + 0.3 * 0.0359
	var wood := _piece(life, "wood", "rod", Vector3(0.5, 0.04, 0.04), pot.position + Vector3(0.25, 0, 0), "Brennholz")
	ctx.fire.ignite_piece(wood, "Testfeuer", 0)
	var t := 0.0
	while ctx.farm.water_in.has(pot.id) and t < 1500.0:
		_run(life, 5.0, DT2)
		t += 5.0
		if not ctx.fire.is_burning(wood.id) and ctx.farm.water_in.has(pot.id):
			wood = _piece(life, "wood", "rod", Vector3(0.5, 0.04, 0.04), pot.position + Vector3(0.25, 0, 0), "Brennholz")
			ctx.fire.ignite_piece(wood, "Testfeuer", 0)
	var solid := float(ctx.farm.salt_solid.get(pot.id, 0.0))
	var chron: Array = []
	for e in ctx.chronicle.entries:
		chron.append(str(e["invention"]))
	_check("SS1 Salzsieden: Meerwasser im Tongefäß am Feuer eingekocht (%.0f s): %.1f g Salz auskristallisiert, Salzbilanz %s kg, Wasserbuch %s l; Chronik „Salzsieden“ (Wesen am Gefäß): %s" % [t, solid * 1000.0, _sci(ctx.farm.salt_error_kg()), _sci(ctx.farm.water_error_l()), str("Salzsieden" in chron)],
		absf(solid - 0.3 * 0.0359) < 1e-9 and absf(ctx.farm.salt_error_kg()) < 1e-9 and absf(ctx.farm.water_error_l()) < 1e-6 and "Salzsieden" in chron)


# ── Speichern und Laden ─────

func _t10_save() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var bt: MaterialPiece = ctx.material_pieces[int(_batch(life, cr, 0.7, 0.25, 0.15)["id"])]
	_heat(life, bt, 1180.0, 1800.0)
	var pot := _fired(life, cr, "gefaess", 2.0, cr.position + Vector3(0.3, 0, 0))
	_water(life, pot.id, 1.0)
	var ash := _mass_piece(life, "ash", 0.2, cr.position, "Asche")
	ToolUseSystem.hold(ctx, cr, ash.id, "one")
	ctx.executor.request(cr.id, "extract_add", pot.id)
	_wait_action(life, cr.id, 20.0)
	ctx.kilns.extract.step(600.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_glass.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var c2 := life2.ctx
	var ok: bool = bool(lr.get("ok", false))
	var det := []
	if ok:
		var b2: MaterialPiece = c2.material_pieces.get(bt.id, null)
		det = [b2 != null, b2 != null and absf(float(b2.lithic.get("k2o", 0.0)) - float(bt.lithic.get("k2o", 0.0))) < 1e-12,
			c2.kilns.extract.vessels.has(pot.id), absf(c2.kilns.extract.dissolved(pot.id, "pottasche") - ctx.kilns.extract.dissolved(pot.id, "pottasche")) < 1e-12,
			absf(c2.kilns.extract.balance_error_kg() - ctx.kilns.extract.balance_error_kg()) < 1e-12]
		ok = not false in det
	_check("D19 Speichern/Laden: Glasgemenge mit Zusammensetzung, Auszug im Gefäß (gelöst, Buch) gleich (%s) %s" % [str(lr.get("message", "")).substr(0, 60), str(det)],
		sv.get("ok", false) and ok)


func _t11_lichtung() -> void:
	var lj := _env()
	lj.new_game(12345, "lichtung")
	_check("D19 „Lichtung“: Modul technology.ceramics speichert ohne Glas und Auszüge nur {ceramics_on: false}",
		lj.modules.get_module("technology.ceramics").save_section() == {"ceramics_on": false})
