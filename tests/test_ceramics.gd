class_name TestCeramics
extends RefCounted
## Abnahmetests Alpha 1.13 – Ton, Keramik und eigener Ofen (Plan: docs/plan_alpha_1_13.md; Roadmap Abschnitt 1.13).
## Gezielte, reproduzierbare Regeltests; die spontane Entstehung misst der Beobachtungslauf (getrennt dokumentiert).
##   K1 Formbarkeit hängt vom Wassergehalt ab (zu trocken / formbar / zu nass), Wasser aus dem Gefäß gebucht
##   K2 Trocknen mit Schwund; zu schnelles Trocknen am Feuer reißt
##   K3 Brennergebnis hängt von Temperatur und Zeit ab (Festigkeit, Porosität); feucht platzt; zu heiß bläht
##   K4 ungebrannte Gefäße weichen im Wasser auf, gebrannte halten (Wasser für die Bewässerung 1.11)
##   K5 Brenngrube nur in einer gegrabenen Vertiefung; Grube bleibt unter dem Schmelzpunkt von Kupfer
##   K6 Töpferofen (Bauwerk): ohne Luftzufuhr unter, mit Blasebalg über dem Schmelzpunkt von Kupfer; Wände brennen mit
##   K7 Kupferguss im normalen Spiel: eigener Tiegel, eigene Form, Ofen mit Blasebalg; Masse und Wärme bilanziert
##   K8 Kalk brennen → löschen → Mörtel → erhärten; Calcium-Bilanz geschlossen
##   K9 Mauerstück aus Ziegeln mit Kalkmörtel (statt Schnur)
##   K10 Töpferscheibe: dünnere, gleichmäßigere Wand; ohne Scheibe kein Drehen
##   K11 Kochgefäß: im Wasser eines Tongefäßes gart Nahrung schneller und ohne Röstverlust
##   K12 Speichern/Laden während des Brandes
##   K13 Wesen töpfern und bringen Getrocknetes ans Feuer (Optionen aus eigenem Sehen)
##   K14 „Lichtung“ unverändert

const DT := 1.0 / 60.0
const DT2 := 0.25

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
	for f in [_t01_plastic, _t02_drying, _t03_firing, _t04_water, _t05_pit, _t06_kiln, _t07_copper, _t08_lime, _t09_wall,
			_t10_wheel, _t11_cooking, _t12_save, _t13_behavior, _t14_lichtung]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Keramik-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Keramik] " + name, "ok": ok, "detail": detail})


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
		(life.ctx.creatures[cid] as Creature).behavior_enabled = false
	life.set_meta("b0", float(life.ctx.sim.thermal.ledger(life.ctx.sim.registry)["balance_j"]))
	return life


## Testaufbau: das Wesen bleibt satt (es soll arbeiten, nicht verhungern; Wesen ohne Verhalten essen nicht).
func _feed(cr: Creature) -> void:
	cr.metabolism.energy_j = cr.metabolism.energy_capacity_j


## Wärmeinhalt eines Teststücks setzen; der Unterschied kommt aus der Umgebung bzw. geht an sie (Bilanz bleibt geschlossen).
func _set_energy(life: LifeSimulation, mp: MaterialPiece, e: float) -> void:
	life.ctx.sim.thermal.environment_energy_j += mp.thermal_energy_j - e
	mp.thermal_energy_j = e


func _ids(life: LifeSimulation) -> Array:
	var ids := life.ctx.creatures.keys()
	ids.sort()
	return ids


func _run(life: LifeSimulation, seconds: float, dt: float = DT) -> void:
	for i in int(seconds / dt):
		life.step(dt)


func _flat(life: LifeSimulation, w: float, d: float) -> Vector3:
	var ctx := life.ctx
	for k in 400:
		var p := Vector3(4.0 + float(k % 20) * 1.5, 0, 4.0 + float(k / 20) * 1.5)
		var c0 := ctx.nav.world_to_col(p)
		if not ctx.nav.in_bounds(c0):
			continue
		var g0 := ctx.nav.ground_y(c0)
		var ok := true
		var x := -0.5
		while x <= w + 0.51 and ok:
			var z := -0.5
			while z <= d + 0.51 and ok:
				var c := ctx.nav.world_to_col(p + Vector3(x, 0, z))
				if not ctx.nav.in_bounds(c) or not ctx.nav.is_walkable(c) or absf(ctx.nav.ground_y(c) - g0) > 0.01:
					ok = false
				z += 0.5
			x += 0.5
		if ok:
			return ctx.nav.col_center(c0)
	return Vector3(10, 0, 10)


func _piece(life: LifeSimulation, mat: String, shape: String, dims: Vector3, pos: Vector3, label: String = "") -> MaterialPiece:
	var r := ConstructionSystem.new_piece(life.ctx, mat, shape, dims, 293.15, pos, "test_equipment", label, true)
	var mp: MaterialPiece = r["piece"]
	life.ctx.sim.thermal.environment_energy_j -= mp.thermal_energy_j   # Testaufbau: Wärmeinhalt aus der Umgebung (Bilanz bleibt geschlossen)
	return mp


## Tonstück (kg feucht) als Testausrüstung, zum Tonkörper gemacht; Feuchte w.
func _clay(life: LifeSimulation, kg: float, pos: Vector3, w: float = -1.0) -> MaterialPiece:
	var side := pow(kg / 1600.0 * 6.0 / PI, 1.0 / 3.0)
	var mp := _piece(life, "clay", "lump", Vector3(side, side, side), pos, "Ton")
	_set_energy(life, mp, kg * mp.material().enthalpy_from_temperature(293.15, 0.0))
	mp.mass_kg = kg
	ClaySystem.ensure_body(life.ctx, mp)
	if w >= 0.0:
		_set_water(life, mp, w)
	return mp


## Wassergehalt direkt setzen (Testaufbau) – über die Tonbuchung, damit die Bilanz geschlossen bleibt.
func _set_water(life: LifeSimulation, mp: MaterialPiece, w: float) -> void:
	var dry := float(mp.lithic["dry_kg"])
	var dw := (w - float(mp.lithic["water"])) * dry
	if dw > 0.0:
		life.ctx.kilns.book["water_added_l"] = float(life.ctx.kilns.book["water_added_l"]) + dw
	else:
		life.ctx.kilns.book["evaporated_l"] = float(life.ctx.kilns.book["evaporated_l"]) - dw
	mp.lithic["water"] = w
	ClaySystem.set_mass(life.ctx, mp, dry * (1.0 + w))


## Wasser in ein Gefäß (Testaufbau, gebucht wie geschöpft).
func _water(life: LifeSimulation, vessel_id: int, l: float) -> void:
	var f: FarmSystem = life.ctx.farm
	f.water_in[vessel_id] = float(f.water_in.get(vessel_id, 0.0)) + l
	f.book["water_taken_l"] = float(f.book["water_taken_l"]) + l


## Ein fertig geformtes und (direkt) gebranntes Tonstück für Testaufbauten.
func _fired(life: LifeSimulation, cr: Creature, product: String, technique: String, kg: float, pos: Vector3) -> MaterialPiece:
	var mp := _clay(life, kg * 1.22, pos, 0.22)
	ClaySystem.form(life.ctx, cr, mp.id, product, technique)
	_set_water(life, mp, 0.0)
	_set_energy(life, mp, mp.mass_kg * mp.material().enthalpy_from_temperature(1100.0, 0.0))
	for i in 400:
		ClaySystem.fire_step(life.ctx, mp, 1100.0, 10.0)
		if float(mp.lithic["fired"]) >= 1.0:
			break
	_set_energy(life, mp, mp.mass_kg * mp.material().enthalpy_from_temperature(293.15, 0.0))
	return mp


## Abweichung der Wärmebilanz seit Spielbeginn [J] (Teststücke kommen mit ihrem Wärmeinhalt aus der Umgebung).
func _thermal_ok(life: LifeSimulation) -> float:
	return absf(float(life.ctx.sim.thermal.ledger(life.ctx.sim.registry)["balance_j"]) - float(life.get_meta("b0", 0.0)))


func _wood(life: LifeSimulation, length: float, d: float, pos: Vector3) -> MaterialPiece:
	return _piece(life, "wood", "rod", Vector3(length, d, d), pos, "Brennholz")


## Töpferofen aus getrockneten Lehmwänden und Rostziegeln bauen (Bauplan „toepferofen“); Rückgabe Brennstelle.
func _kiln(life: LifeSimulation, cr: Creature, p: Vector3) -> int:
	var ctx := life.ctx
	var s := BuildingSystem.create_site(ctx, "toepferofen", p, 0.0, cr.id, "test")
	for i in 6:
		var w := _clay(life, 1.2, p + Vector3(-1.0, 0, 0), 0.22)
		ClaySystem.form(ctx, cr, w.id, "ofenwand", "kugel")
		_set_water(life, w, 0.03)
		StructureSystem.place(ctx, s, i, w, cr.id)
	for i in [6, 7]:
		var b := _clay(life, 1.45, p + Vector3(-1.0, 0, 0.5), 0.22)
		ClaySystem.form(ctx, cr, b.id, "ziegel", "ziegel")
		_set_water(life, b, 0.03)
		StructureSystem.place(ctx, s, i, b, cr.id)
	ctx.kilns.sync_structures()
	for kid in ctx.kilns.kilns:
		if int(ctx.kilns.kilns[kid]["structure_id"]) == s.id:
			return int(kid)
	return 0


## Letzte abgeschlossene Handlung eines Wesens (für Meldungen).
func _last(ctx: LifeContext, actor: int) -> String:
	var out := ""
	for h in ctx.executor.history:
		if int(h["actor"]) == actor:
			out = "%s %s %s" % [str(h["type"]), str(h["status"]), str(h.get("message", h.get("result_message", "")))]
	return out


## Blasebalg neben den Ofen legen (1,1 m von der Mitte) und das Wesen 1,5 m entfernt hinstellen: so nah an der Glut entzündete
## sich die Haut in der Hand (Strahlung des Feuers); getreten wird er am Boden.
func _bellows_aside(life: LifeSimulation, a: Creature, kid: int) -> void:
	var ctx := life.ctx
	var cen: Vector3 = ctx.kilns.center(kid)
	ToolUseSystem.release_at(ctx, a, cen + Vector3(1.1, 0, 0), "neben den Ofen gelegt")
	a.position = cen + Vector3(1.5, 0, 0.3)
	ConstructionSystem.sync_positions(ctx)


# ── K1 ─────────────────────────────────────────

func _t01_plastic() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var p := _flat(life, 1.0, 1.0)
	a.position = p
	var dry := _clay(life, 1.8, p + Vector3(0.5, 0, 0))
	var r1 := ClaySystem.form(ctx, a, dry.id, "gefaess", "wulst")
	var wet := _clay(life, 1.8, p + Vector3(0.5, 0, 0.3), 0.33)
	var r2 := ClaySystem.form(ctx, a, wet.id, "gefaess", "wulst")
	# Wasser aus einem Gefäß kneten → formbar
	var bag := _fired(life, a, "gefaess", "wulst", 2.0, p + Vector3(-0.4, 0, 0))
	ToolUseSystem.hold(ctx, a, bag.id, "one")
	_water(life, bag.id, 2.0)
	var w0 := float(dry.lithic["water"])
	var rq := ctx.executor.request(a.id, "wet_clay", dry.id)
	_run(life, 25.0, DT2)
	var w1 := float(dry.lithic["water"])
	var rq2 := ctx.executor.request(a.id, "form_clay", dry.id, null, {"product": "gefaess", "technique": "wulst", "kg": float(dry.lithic["dry_kg"])})
	_feed(a)
	_run(life, 230.0, DT2)   # Wulsttechnik: 120 s je kg trockenem Ton
	var shaped := str(dry.lithic.get("product", "")) == "gefaess"
	var fb: float = ctx.farm.water_error_l()
	var wb := ClaySystem.water_balance(ctx)
	_check("K1 Formbarkeit hängt vom Wassergehalt ab: trocken (10 %%) → „%s“; nass (33 %%) → „%s“; Wasser aus dem Gefäß geknetet %.0f %% → %.0f %%, dann als Gefäß geformt (%s, %s)" % [
			str(r1.get("message", "")), str(r2.get("message", "")), w0 * 100.0, w1 * 100.0, str((rq["result"] as ActionResult).message), str((rq2["result"] as ActionResult).message)],
		not r1.get("ok", false) and str(r1.get("code", "")) == "not_plastic" and not r2.get("ok", false) and w1 > w0 + 0.05 and shaped)
	_check("K1 Wasser gebucht: Gefäßwasser geschlossen (%.9f l), Ton-Massenbilanz geschlossen (%.9f kg), Gefäßwand %.0f mm" % [fb, float(wb["error_kg"]), float(dry.lithic.get("wall_m", 0.0)) * 1000.0],
		absf(fb) < 1e-6 and absf(float(wb["error_kg"])) < 1e-6)


# ── K2 ─────────────────────────────────────────

func _t02_drying() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 3.0, 1.0)
	var pot := _clay(life, 1.8, p, 0.22)
	ClaySystem.form(ctx, a, pot.id, "gefaess", "wulst")
	var pot2 := _clay(life, 1.8, p + Vector3(3.0, 0, 0), 0.22)
	ClaySystem.form(ctx, a, pot2.id, "gefaess", "wulst")
	var fuel := _wood(life, 0.5, 0.04, pot2.position + Vector3(0.3, 0, 0))
	ctx.fire.ignite_piece(fuel, "Testfeuer", 0)
	var m0 := pot.mass_kg
	var cracked2 := false
	for i in 30:
		ClaySystem.dry_step(ctx, 60.0)
		if bool(pot2.lithic.get("cracked", false)):
			cracked2 = true
	for i in 300:
		ClaySystem.dry_step(ctx, 60.0)
	var w := float(pot.lithic["water"])
	var wb := ClaySystem.water_balance(ctx)
	_check("K2 Trocknen fern vom Feuer: Feuchte 22 %% → %.0f %%, Masse %.3f → %.3f kg, Schwund %.1f %%, kein Riss; direkt am Feuer getrocknet reißt das Gefäß (%s)" % [
			w * 100.0, m0, pot.mass_kg, float(pot.lithic.get("shrink", 0.0)) * 100.0, "gerissen" if cracked2 else "heil"],
		w < 0.1 and pot.mass_kg < m0 and float(pot.lithic.get("shrink", 0.0)) > 0.03 and not bool(pot.lithic.get("cracked", false)) and cracked2)
	_check("K2 Verdunstetes Wasser gebucht: Ton-Massenbilanz geschlossen (%.9f kg), Wärmebilanz geschlossen (%.6f J)" % [float(wb["error_kg"]), _thermal_ok(life)],
		absf(float(wb["error_kg"])) < 1e-6 and _thermal_ok(life) < 1e-3)


# ── K3 ─────────────────────────────────────────

func _t03_firing() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 2.0, 1.0)
	var res := {}
	for spec in [[700.0, 6.0], [1000.0, 6.0], [1150.0, 3.0], [1150.0, 12.0], [1240.0, 12.0]]:
		var mp := _clay(life, 1.5, p, 0.22)
		ClaySystem.form(ctx, a, mp.id, "gefaess", "wulst")
		_set_water(life, mp, 0.03)
		var t: float = spec[0]
		var hours: float = spec[1]
		var steps := int(hours * 25.0 / 5.0)   # eine Spielstunde = 25 s (Tageslänge 600 s)
		for i in steps:
			ClaySystem.fire_step(ctx, mp, t, 5.0)
		res["%d_%d" % [int(t), int(hours)]] = mp
	var r700: MaterialPiece = res["700_6"]
	var r1000: MaterialPiece = res["1000_6"]
	var r1150s: MaterialPiece = res["1150_3"]
	var r1150l: MaterialPiece = res["1150_12"]
	var r1240: MaterialPiece = res["1240_12"]
	var ok := float(r700.lithic["fired"]) < 0.01 and r700.material_id == "clay" and r1000.material_id == "earthenware" and float(r1000.lithic["sinter"]) == 0.0
	ok = ok and float(r1150l.lithic["sinter"]) > float(r1150s.lithic["sinter"]) and float(r1240.lithic["sinter"]) > float(r1150l.lithic["sinter"])
	ok = ok and float(r1240.lithic["strength_mpa"]) > float(r1000.lithic["strength_mpa"]) and float(r1240.lithic["porosity"]) < float(r1000.lithic["porosity"])
	_check("K3 Brennergebnis nach Temperatur und Zeit: 700 K/6 h ungebrannt; 1000 K/6 h Irdenware (Sinter 0, %.1f MPa, Poren %.0f %%); 1150 K 3 h Sinter %.2f, 12 h %.2f; 1240 K/12 h Sinter %.2f (%.1f MPa, Poren %.0f %%)" % [
			float(r1000.lithic["strength_mpa"]), float(r1000.lithic["porosity"]) * 100.0, float(r1150s.lithic["sinter"]), float(r1150l.lithic["sinter"]),
			float(r1240.lithic["sinter"]), float(r1240.lithic["strength_mpa"]), float(r1240.lithic["porosity"]) * 100.0], ok)
	var wetp := _clay(life, 1.5, p, 0.22)
	ClaySystem.form(ctx, a, wetp.id, "gefaess", "wulst")
	ClaySystem.fire_step(ctx, wetp, 600.0, 5.0)
	var hot := _clay(life, 1.5, p, 0.22)
	ClaySystem.form(ctx, a, hot.id, "gefaess", "wulst")
	_set_water(life, hot, 0.03)
	for i in 400:
		ClaySystem.fire_step(ctx, hot, 1500.0, 5.0)
	_check("K3 Feucht ins Feuer platzt (%s); zu heiß (1500 K) bläht der Ton auf (%s, Festigkeit %.1f MPa)" % [wetp.label, hot.label, float(hot.lithic.get("strength_mpa", 0.0))],
		bool(wetp.lithic.get("burst", false)) and bool(hot.lithic.get("bloated", false)) and not ClaySystem.holds_water(hot))


# ── K4 ─────────────────────────────────────────

func _t04_water() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 1.0, 1.0)
	var raw := _clay(life, 1.8, p, 0.22)
	ClaySystem.form(ctx, a, raw.id, "gefaess", "wulst")
	_set_water(life, raw, 0.03)
	var cap_raw: float = ctx.farm.capacity_l(raw.id)
	var sk := ClaySystem.soak(ctx, raw)
	var fired := _fired(life, a, "gefaess", "wulst", 1.5, p + Vector3(0.5, 0, 0))
	var cap_f: float = ctx.farm.capacity_l(fired.id)
	var sk2 := ClaySystem.soak(ctx, fired)
	var wb := ClaySystem.water_balance(ctx)
	_check("K4 Ungebranntes Gefäß fasst kein Wasser (%.1f l) und weicht im Wasser auf (%s: %s); gebranntes fasst %.1f l und hält (%s); Ton-Bilanz %.9f kg" % [
			cap_raw, raw.label, str(sk.get("message", "")), cap_f, str(sk2.get("message", "")), float(wb["error_kg"])],
		cap_raw <= 0.0 and bool(sk.get("softened", false)) and raw.cavity_m3 == 0.0 and cap_f > 0.5 and not bool(sk2.get("softened", true)) and absf(float(wb["error_kg"])) < 1e-6)


# ── K5 ─────────────────────────────────────────

func _t05_pit() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 2.0, 2.0) + Vector3(1.0, 0, 1.0)
	a.position = p + Vector3(1.0, 0, 0)
	var r0: Dictionary = ctx.kilns.make_pit(a, p)
	var cc := ctx.terrain.world_to_cell(p)
	var h := ctx.terrain.surface_height(cc.x, cc.z)
	var ex: Dictionary = ctx.earthworks.excavate(Vector3i(cc.x, h - 1, cc.z), p + Vector3(2.0, 0, 0), a.id, "Test")
	# der Abraum (Haufen) bringt die Wärme der Geländezelle mit, die das Gelände nicht als Objekt führt: Bezug ab hier
	life.set_meta("b0", float(ctx.sim.thermal.ledger(ctx.sim.registry)["balance_j"]))
	var r1: Dictionary = ctx.kilns.make_pit(a, p)
	var kid := int(r1.get("id", 0))
	var pots: Array = []
	for k in 2:
		var pot := _clay(life, 1.5, p, 0.22)
		ClaySystem.form(ctx, a, pot.id, "gefaess", "wulst")
		_set_water(life, pot, 0.03)
		pot.position = ClaySystem.kiln_slot(ctx, kid) if kid != 0 else p
		ctx.kilns.shield_last[pot.id] = kid
		pots.append(pot)
	for k in 4:
		var w := _wood(life, 0.6, 0.045, ctx.kilns.center(kid) + Vector3(-0.3 + 0.2 * k, 0.05, 0.25) if kid != 0 else p)
		if k == 1:
			ctx.fire.ignite_piece(w, "Testfeuer", 0)
	for i in 4:
		_feed(a)
		_run(life, 100.0, DT2)
	var kd: Dictionary = ctx.kilns.kilns.get(kid, {})
	var peak := float(kd.get("peak_k", 0.0))
	var fired_n := 0
	for pot in pots:
		if float((pot as MaterialPiece).lithic.get("fired", 0.0)) >= 1.0:
			fired_n += 1
	_check("K5 Brenngrube nur in einer Grube: auf ebenem Boden „%s“; nach dem Graben (%s) angelegt (%s); Kammer höchstens %.0f K – unter Kupfer (1357,77 K); gebrannt %d von 2 Gefäßen" % [
			str(r0.get("message", "")), str(ex.get("material_id", ex.get("message", ""))), str(r1.get("message", "")), peak, fired_n],
		not r0.get("ok", false) and kid != 0 and peak > 900.0 and peak <= 1100.0 + 1e-6 and peak < KilnSystem.CU_MELT_K and fired_n == 2)
	var ch := ctx.chronicle
	var names: Array = []
	if ch != null:
		for e in ch.entries:
			names.append(str(e["invention"]))
	_check("K5 Chronik: Grubenbrand und Tongefäß erkannt (%s); Wärmebilanz mit Kammerenergie geschlossen (%.6f J)" % [", ".join(names), _thermal_ok(life)],
		"Grubenbrand" in names and "Tongefäß" in names and _thermal_ok(life) < 1e-2)


# ── K6 ─────────────────────────────────────────

func _t06_kiln() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 1.5, 1.5)
	a.position = p + Vector3(1.3, 0, 0.6)
	# nasse Wand wird abgewiesen
	var s0 := BuildingSystem.create_site(ctx, "toepferofen", p + Vector3(0, 0, 3.0), 0.0, a.id, "test")
	var wet := _clay(life, 2.2, p + Vector3(0, 0, 3.0), 0.22)
	ClaySystem.form(ctx, a, wet.id, "ofenwand", "kugel")
	var chk := BuildingSystem.check_part(ctx, s0, 0, wet.id)
	var kid := _kiln(life, a, p)
	var cu := _piece(life, "copper", "block", Vector3(0.03, 0.03, 0.03), ctx.kilns.center(kid) if kid != 0 else p, "Kupfer")
	if kid != 0:
		cu.position = ClaySystem.kiln_slot(ctx, kid)
	for k in 5:
		var w := _wood(life, 0.6, 0.045, ctx.kilns.center(kid) + Vector3(-0.2 + 0.1 * k, 0.05, 0.0) if kid != 0 else p)
		if k == 1 or k == 3:
			ctx.fire.ignite_piece(w, "Testfeuer", 0)
	for i in 5:
		_feed(a)
		_run(life, 80.0, DT2)
	var kd: Dictionary = ctx.kilns.kilns.get(kid, {})
	var peak_nat := float(kd.get("peak_k", 0.0))
	var cu_nat := cu.temperature_k()
	# Blasebalg neben dem Ofen
	var hide := _piece(life, "hide", "mat", Vector3(0.6, 0.6, 0.004), a.position, "Haut")
	hide.lithic = {"part": "hide"}
	var du := _fired(life, a, "duese", "wulst", 0.15, a.position)
	var cord := _piece(life, "plant_fiber", "cord", Vector3(1.0, 0.004, 0.004), a.position, "Schnur")
	cord.lithic = {"kind": "cord", "break_n": 60.0, "length_m": 1.0, "diameter_m": 0.004}
	var bl := ClaySystem.make_bellows(ctx, a, hide.id, du.id, cord.id)
	_bellows_aside(life, a, kid)
	for k in 4:
		_wood(life, 0.6, 0.045, ctx.kilns.center(kid) + Vector3(-0.15 + 0.1 * k, 0.08, 0.1) if kid != 0 else p)
	_feed(a)
	var rq := ctx.executor.request(a.id, "blow_air", 0, null, {"kiln": kid, "seconds": 400.0})
	for i in 5:
		_feed(a)
		_run(life, 80.0, DT2)
	var peak_air := float(kd.get("peak_k", 0.0))
	var walls_fired := 0
	var wall_min_k := 1e9
	var s: Structure = ctx.structures.get(int(kd.get("structure_id", 0)), null)
	if s != null:
		for sl in s.slots:
			var wp: MaterialPiece = ctx.material_pieces.get(int(sl.get("part_id", 0)), null)
			if wp != null:
				wall_min_k = minf(wall_min_k, wp.temperature_k())
				if wp.material_id == "earthenware":
					walls_fired += 1
	_check("K6 Nasse Lehmwand abgewiesen (%s); Töpferofen #%d aus Lehmwänden und Rostziegeln: ohne Luft höchstens %.0f K (Kupfer %.0f K, fest); mit Blasebalg (%s, %s) %.0f K > 1357,77 K" % [
			chk.message, kid, peak_nat, cu_nat, str(bl.get("message", "")), (rq["result"] as ActionResult).message, peak_air],
		not chk.ok and chk.code == "too_wet" and kid != 0 and peak_nat < KilnSystem.CU_MELT_K and peak_nat > 1000.0 and peak_air > KilnSystem.CU_MELT_K)
	_check("K6 Wände und Rost heizen sich mit auf (kälteste %.0f K) und brennen beim ersten Brand mit (%d von 8 Teilen Irdenware); loses Kupfer in der Kammer danach %.0f K (Flüssiganteil %.2f; Schmelzen im Tiegel: K7); Wärmebilanz %.6f J" % [wall_min_k, walls_fired, cu.temperature_k(), cu.liquid_fraction(), _thermal_ok(life)],
		wall_min_k > 600.0 and walls_fired >= 2 and _thermal_ok(life) < 1e-2)


# ── K7 ─────────────────────────────────────────

func _t07_copper() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 1.5, 1.5)
	a.position = p + Vector3(1.1, 0, 0.5)
	var kid := _kiln(life, a, p)
	var cen: Vector3 = ctx.kilns.center(kid)
	var cup := _fired(life, a, "tiegel", "wulst", 0.6, a.position)
	var mold := _fired(life, a, "gussform", "platte", 1.2, cen + Vector3(0.75, 0, 0.3))
	mold.position = Vector3(cen.x + 0.75, mold.position.y, cen.z + 0.3)
	# Tiegel in den Ofen, Kupfer hinein
	ToolUseSystem.hold(ctx, a, cup.id, "one")
	ctx.executor.request(a.id, "load_kiln", 0, null, {"kiln": kid})
	_run(life, 4.0)
	var cu := _piece(life, "copper", "block", Vector3(0.028, 0.028, 0.028), cup.position, "gediegenes Kupfer")
	cu.container_id = cup.id
	ctx.sim.thermal.add_contact_g(cu, cup, float(ctx.tc("heater").get("container_sample_conductance_w_k", 3.0)), "Tiegel↔Kupfer", true)
	ConstructionSystem.sync_positions(ctx)
	var m_cu := cu.mass_kg
	for k in 4:
		var w := _wood(life, 0.6, 0.045, cen + Vector3(-0.15 + 0.1 * k, 0.05, -0.15))
		if k == 0:
			ctx.fire.ignite_piece(w, "Testfeuer", 0)
	var hide := _piece(life, "hide", "mat", Vector3(0.6, 0.6, 0.004), a.position, "Haut")
	hide.lithic = {"part": "hide"}
	var du := _fired(life, a, "duese", "wulst", 0.15, a.position)
	var cord := _piece(life, "plant_fiber", "cord", Vector3(1.0, 0.004, 0.004), a.position, "Schnur")
	cord.lithic = {"kind": "cord", "break_n": 60.0, "length_m": 1.0, "diameter_m": 0.004}
	ClaySystem.make_bellows(ctx, a, hide.id, du.id, cord.id)
	_bellows_aside(life, a, kid)
	var t_air := 0.0
	var molten := false
	for round in 20:
		_feed(a)
		ctx.executor.request(a.id, "blow_air", 0, null, {"kiln": kid, "seconds": 60.0})
		_run(life, 60.0, DT2)
		t_air += 60.0
		if round % 3 == 2:
			for k in 2:
				_wood(life, 0.6, 0.045, cen + Vector3(-0.1 + 0.2 * k, 0.05, -0.2))
		if cu.liquid_fraction() >= 0.99 and cu.temperature_k() > 1365.0:
			molten = true
			break
	# Stiel einstecken, gießen
	_feed(a)
	a.position = cen + Vector3(0.75, 0, 0.25)   # zum Heben an den Ofen treten
	var rod := _wood(life, 0.7, 0.03, a.position)
	ToolUseSystem.hold(ctx, a, rod.id, "one")
	var ri := ctx.executor.request(a.id, "insert_handle", cup.id)
	_run(life, 4.0)
	var top := ConstructionSystem.top_id(ctx, cup.id)
	var rp := ctx.executor.request(a.id, "pour_into_mold", top, null, {"mold": mold.id})
	_run(life, 6.0)
	var cast: MaterialPiece = null
	for c in ConstructionSystem.contents_of(ctx, mold.id):
		cast = c
	var m_cast := cast.mass_kg if cast != null else 0.0
	var rest := 0.0
	for c2 in ConstructionSystem.contents_of(ctx, cup.id):
		rest += (c2 as MaterialPiece).mass_kg
	_check("K7 Kupfer im eigenen Tiegel im Töpferofen mit Blasebalg geschmolzen (%s nach %.0f s, %.0f K, Kammer höchstens %.0f K), Stiel eingesteckt (%s), in die eigene Form gegossen (%s)%s" % [
			"flüssig" if molten else "nicht flüssig", t_air, cu.temperature_k() if is_instance_valid(cu) else 0.0, float(ctx.kilns.kilns[kid]["peak_k"]), (ri["result"] as ActionResult).message, (rp["result"] as ActionResult).message,
			"" if a.alive else " – Wesen tot: %s" % str(a.death)],
		molten and cast != null and cast.material_id == "copper")
	_check("K7 Masse erhalten: %.4f kg Kupfer = Guss %.4f kg + Rest %.4f kg; Wärmebilanz geschlossen (%.6f J); Testheizung nicht benutzt (%d Heizungen)" % [m_cu, m_cast, rest, _thermal_ok(life), ctx.heaters.size()],
		absf(m_cu - m_cast - rest) < 1e-6 and _thermal_ok(life) < 1e-2 and ctx.heaters.is_empty())
	var names: Array = []
	for e in ctx.chronicle.entries:
		names.append(str(e["invention"]))
	_check("K7 Chronik: Töpferofen, Blasebalg und Kupferguss erkannt (%s)" % ", ".join(names), "Töpferofen" in names and "Blasebalg" in names and "Kupferguss" in names)


# ── K8 ─────────────────────────────────────────

func _t08_lime() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 1.5, 1.5)
	a.position = p + Vector3(1.1, 0, 0.5)
	var kid := _kiln(life, a, p)
	var cen: Vector3 = ctx.kilns.center(kid)
	var ls := _piece(life, "limestone", "block", Vector3(0.06, 0.06, 0.06), a.position, "Kalkstein")
	var m0 := ls.mass_kg
	ToolUseSystem.hold(ctx, a, ls.id, "one")
	ctx.executor.request(a.id, "load_kiln", 0, null, {"kiln": kid})
	_run(life, 4.0)
	for k in 4:
		var w := _wood(life, 0.6, 0.045, cen + Vector3(-0.15 + 0.1 * k, 0.05, -0.15))
		if k == 0:
			ctx.fire.ignite_piece(w, "Testfeuer", 0)
	var hide := _piece(life, "hide", "mat", Vector3(0.6, 0.6, 0.004), a.position, "Haut")
	hide.lithic = {"part": "hide"}
	var du := _fired(life, a, "duese", "wulst", 0.15, a.position)
	var cord := _piece(life, "plant_fiber", "cord", Vector3(1.0, 0.004, 0.004), a.position, "Schnur")
	cord.lithic = {"kind": "cord", "break_n": 60.0, "length_m": 1.0, "diameter_m": 0.004}
	ClaySystem.make_bellows(ctx, a, hide.id, du.id, cord.id)
	_bellows_aside(life, a, kid)
	for round in 20:
		_feed(a)
		ctx.executor.request(a.id, "blow_air", 0, null, {"kiln": kid, "seconds": 60.0})
		_run(life, 60.0, DT2)
		if round % 3 == 2:
			for k in 2:
				_wood(life, 0.6, 0.045, cen + Vector3(-0.1 + 0.2 * k, 0.05, -0.2))
		if ls.material_id == "quicklime":
			break
	var burnt := ls.material_id == "quicklime"
	if not a.alive:
		var last_causes: Array = a.health.causes.slice(maxi(0, a.health.causes.size() - 4))
		notes.append("K8: Wesen tot: %s; letzte Schäden %s; Ofenmitte %s, Wesen %s" % [str(a.death), str(last_causes), str(cen), str(a.position)])
	var lb := LimeSystem.balance(ctx)
	var co2 := float(ctx.kilns.book["co2_kg"])
	_check("K8 Kalkstein %.3f kg im Ofen gebrannt → %s %.3f kg (erwartet 56,03 %% = %.3f kg), CO₂ %.3f kg in die Luft; Calcium-Bilanz %.9f mol; Reaktionswärme gespeichert %.0f kJ" % [
			m0, ls.label, ls.mass_kg, m0 * 0.5603, co2, float(lb["error_mol"]), float(ctx.kilns.book["reaction_j"]) / 1000.0],
		burnt and absf(ls.mass_kg - m0 * LimeSystem.M_CAO / LimeSystem.M_CACO3) < 1e-6 and absf(co2 + ls.mass_kg - m0) < 1e-6 and absf(float(lb["error_mol"])) < 1e-9 and _thermal_ok(life) < 1e-2)
	# abkühlen lassen, löschen, Mörtel
	_feed(a)
	ls.position = a.position + Vector3(0.4, 0, 0)
	ctx.kilns.shield_last.erase(ls.id)
	ctx.sim.thermal.shielded.erase(ls.id)
	var e_cool := ls.mass_kg * ls.material().enthalpy_from_temperature(300.0, 0.0)
	ctx.sim.thermal.environment_energy_j += ls.thermal_energy_j - e_cool   # Testaufbau: abgekühlt (Wärme an die Umgebung)
	ls.thermal_energy_j = e_cool
	var pot := _fired(life, a, "gefaess", "wulst", 3.0, a.position)
	ToolUseSystem.hold(ctx, a, pot.id, "one")
	_water(life, pot.id, 3.0)
	var cao := ls.mass_kg
	var rs := ctx.executor.request(a.id, "slake_lime", ls.id)
	_run(life, 35.0)
	var slaked := ls.material_id == "slaked_lime"
	var sand := _piece(life, "sand", "lump", Vector3(0.14, 0.14, 0.14), a.position + Vector3(0.3, 0, 0.3), "Sand")
	var rm := ctx.executor.request(a.id, "mix_mortar", ls.id, null, {"sand": sand.id})
	_run(life, 65.0)
	var mortar := ls.material_id == "lime_mortar"
	var m_mortar := ls.mass_kg
	for i in 40:
		LimeSystem.harden_step(ctx, 600.0)
	var lb2 := LimeSystem.balance(ctx)
	_check("K8 Gelöscht (%s): %.3f kg CaO + Wasser → %.3f kg Löschkalk (erwartet × 1,3213); Mörtel (%s) %.3f kg; erhärtet %.0f %% (%.3f kg, CO₂ gebunden %.4f kg); Calcium-Bilanz %.9f mol, Gefäßwasser %.9f l" % [
			(rs["result"] as ActionResult).message, cao, cao * LimeSystem.M_CAOH2 / LimeSystem.M_CAO, (rm["result"] as ActionResult).message, m_mortar,
			float(ls.lithic.get("carb", 0.0)) * 100.0, ls.mass_kg, float(ctx.kilns.book["co2_bound_kg"]), float(lb2["error_mol"]), ctx.farm.water_error_l()],
		slaked and mortar and float(ls.lithic.get("carb", 0.0)) >= 1.0 and absf(float(lb2["error_mol"])) < 1e-9 and absf(ctx.farm.water_error_l()) < 1e-6)


# ── K9 ─────────────────────────────────────────

func _t09_wall() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 1.5, 0.5)
	a.position = p + Vector3(0.3, 0, 0.7)
	var s := BuildingSystem.create_site(ctx, "mauer", p, 0.0, a.id, "test")
	var bricks: Array = []
	for i in 6:
		var b := _fired(life, a, "ziegel", "ziegel", 2.2, p + Vector3(0, 0, -1.0))
		bricks.append(b)
	var bad := BuildingSystem.check_part(ctx, s, 3, (bricks[3] as MaterialPiece).id)
	for i in 6:
		var chk := BuildingSystem.check_part(ctx, s, i, (bricks[i] as MaterialPiece).id)
		if chk.ok:
			StructureSystem.place(ctx, s, i, bricks[i], a.id)
	# Mörtel portionsweise (Calcium anteilig mitgegeben)
	var lime := _piece(life, "slaked_lime", "lump", Vector3(0.08, 0.08, 0.08), a.position, "Löschkalk")
	lime.lithic = {"kind": "lime", "stage": "loeschkalk", "ca_mol": lime.mass_kg / LimeSystem.M_CAOH2}
	ctx.kilns.book["ca_mol_in"] = float(ctx.kilns.book["ca_mol_in"]) + lime.mass_kg / LimeSystem.M_CAOH2
	var sand := _piece(life, "sand", "lump", Vector3(0.12, 0.12, 0.12), a.position, "Sand")
	var pot := _fired(life, a, "gefaess", "wulst", 2.0, a.position)
	_water(life, pot.id, 3.0)
	var mm := LimeSystem.mix_mortar(ctx, a, lime.id, sand.id, pot.id)
	var cord_try := BuildingSystem.bind(ctx, s, 0, _piece(life, "plant_fiber", "cord", Vector3(1.0, 0.004, 0.004), a.position, "Schnur").id, a.id)
	var bound := 0
	for k in 6:
		var part := LimeSystem.split(ctx, lime, 0.18)
		if part == null:
			break
		var br := BuildingSystem.bind(ctx, s, k, part.id, a.id)
		if br.get("ok", false):
			bound += 1
	var lb := LimeSystem.balance(ctx)
	_check("K9 Mauerstück: oberer Stein erst auf der Reihe darunter (%s); Mörtel %s; Schnur wird für Mauerfugen abgewiesen (%s); %d von 6 Fugen mit Kalkmörtel gebunden, Bauwerk %s; Calcium-Bilanz %.9f mol" % [
			bad.message, str(mm.get("message", "")), str(cord_try.get("message", "")), bound, s.status, float(lb["error_mol"])],
		not bad.ok and bad.code == "no_support" and not cord_try.get("ok", false) and bound == 6 and s.status == "fertig" and absf(float(lb["error_mol"])) < 1e-9)


# ── K10 ────────────────────────────────────────

func _t10_wheel() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 1.0, 1.0)
	a.position = p
	var c1 := _clay(life, 1.8, p + Vector3(0.4, 0, 0), 0.22)
	var r0 := ClaySystem.form(ctx, a, c1.id, "gefaess", "drehen", 0)
	var disc := _piece(life, "stone", "block", Vector3(0.32, 0.05, 0.32), p + Vector3(0.5, 0, 0.4), "Scheibe")
	var axle := _piece(life, "wood", "rod", Vector3(0.5, 0.03, 0.03), p + Vector3(0.5, 0, 0.4), "Achse")
	var asm := Assembly.new()
	asm.origin = "test_equipment"
	asm.label = "Töpferscheibe"
	asm.position = disc.position
	ctx.sim.add_entity(asm, "assembly")
	ctx.assemblies[asm.id] = asm
	ConstructionSystem._attach(ctx, asm, axle, "grip", 0.0)
	ConstructionSystem._attach(ctx, asm, disc, "head", 0.3)
	asm.grip_part_id = axle.id
	asm.connections.append({"id": 1, "a": axle.id, "b": disc.id, "method": "lashing", "binding_id": 0, "hold_n": 200.0})
	var r1 := ClaySystem.form(ctx, a, c1.id, "gefaess", "drehen", asm.id)
	var c2 := _clay(life, 1.8, p + Vector3(0.4, 0, 0.3), 0.22)
	ClaySystem.form(ctx, a, c2.id, "gefaess", "wulst")
	_check("K10 Drehen ohne Scheibe abgewiesen (%s); auf der Töpferscheibe Wand %.0f mm (Gleichmäßigkeit %.2f) statt %.0f mm in Wulsttechnik (%.2f)" % [
			str(r0.get("message", "")), float(c1.lithic["wall_m"]) * 1000.0, float(c1.lithic["evenness"]), float(c2.lithic["wall_m"]) * 1000.0, float(c2.lithic["evenness"])],
		not r0.get("ok", false) and r1.get("ok", false) and float(c1.lithic["wall_m"]) < float(c2.lithic["wall_m"]) and float(c1.lithic["evenness"]) > float(c2.lithic["evenness"]))


# ── K11 ────────────────────────────────────────

func _t11_cooking() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 4.0, 1.0)
	a.position = p + Vector3(0, 0, 1.0)
	var pot := _fired(life, a, "gefaess", "wulst", 2.0, p + Vector3(0.3, 0, 0))
	_water(life, pot.id, 2.0)
	var f1 := _wood(life, 0.5, 0.04, p)
	ctx.fire.ignite_piece(f1, "Testfeuer", 0)
	var f2 := _wood(life, 0.5, 0.04, p + Vector3(3.0, 0, 0))
	ctx.fire.ignite_piece(f2, "Testfeuer", 0)
	var props := {"food_id": "F005", "kind": "test", "energy_j_per_kg": 120000.0, "nutrients_g_per_kg": 200.0}
	var m1 := ctx.create_item(props, 0.3, 0, pot.position + Vector3(0.05, 0, 0.05), 0)
	var m2 := ctx.create_item(props, 0.3, 0, p + Vector3(3.3, 0, 0), 0)
	ctx.ledger.god_kg += 0.6
	var w0 := float(ctx.farm.water_in.get(pot.id, 0.0))
	_run(life, 40.0, DT2)
	_check("K11 Kochgefäß: nach 40 s im Wasser gar %.0f %% (Masse %.3f kg, kein Röstverlust) gegen %.0f %% geröstet (%.3f kg); Gefäßwasser %.2f → %.2f l verdampft, Wasserbuch geschlossen (%.9f l)" % [
			m1.cooked * 100.0, m1.mass_kg, m2.cooked * 100.0, m2.mass_kg, w0, float(ctx.farm.water_in.get(pot.id, 0.0)), ctx.farm.water_error_l()],
		m1.cooked > m2.cooked and absf(m1.mass_kg - 0.3) < 1e-9 and m2.mass_kg < 0.3 and float(ctx.farm.water_in.get(pot.id, 0.0)) < w0 and absf(ctx.farm.water_error_l()) < 1e-6)


# ── K12 ────────────────────────────────────────

func _t12_save() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 1.5, 1.5)
	a.position = p + Vector3(1.1, 0, 0.5)
	var kid := _kiln(life, a, p)
	var cen: Vector3 = ctx.kilns.center(kid)
	var pot := _clay(life, 1.5, cen, 0.22)
	ClaySystem.form(ctx, a, pot.id, "gefaess", "wulst")
	_set_water(life, pot, 0.03)
	pot.position = ClaySystem.kiln_slot(ctx, kid)
	var ls := _piece(life, "limestone", "block", Vector3(0.05, 0.05, 0.05), ClaySystem.kiln_slot(ctx, kid) + Vector3(0.05, 0, 0.05), "Kalkstein")
	for k in 3:
		var w := _wood(life, 0.6, 0.045, cen + Vector3(-0.15 + 0.15 * k, 0.05, -0.15))
		if k == 0:
			ctx.fire.ignite_piece(w, "Testfeuer", 0)
	_run(life, 90.0, DT2)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_ceramics.json"
	SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var c2 := life2.ctx
	var t1: float = ctx.kilns.chamber_k(kid)
	var t2: float = c2.kilns.chamber_k(kid) if c2.kilns.kilns.has(kid) else 0.0
	_run(life, 20.0, DT2)
	_run(life2, 20.0, DT2)
	var pot2: MaterialPiece = c2.material_pieces.get(pot.id, null)
	var same := pot2 != null and absf(c2.kilns.chamber_k(kid) - ctx.kilns.chamber_k(kid)) < 1e-6 and absf(float(pot2.lithic.get("fired", 0.0)) - float(pot.lithic.get("fired", 0.0))) < 1e-9 \
		and absf(pot2.thermal_energy_j - pot.thermal_energy_j) < 1e-3
	var bal1 := float(ctx.sim.thermal.ledger(ctx.sim.registry)["balance_j"])
	var bal2 := float(c2.sim.thermal.ledger(c2.sim.registry)["balance_j"])
	_check("K12 Speichern/Laden während des Brandes (%s): Kammer %.1f K = %.1f K; nach 20 s gleich weiter (Kammer %.2f / %.2f K, Gefäß gebrannt %.3f / %.3f); Wärmebilanz beider Läufe gleich (%.6f J Unterschied)" % [
			str(lr.get("message", "")).substr(0, 50), t1, t2, ctx.kilns.chamber_k(kid), c2.kilns.chamber_k(kid) if c2.kilns.kilns.has(kid) else 0.0,
			float(pot.lithic.get("fired", 0.0)), float(pot2.lithic.get("fired", 0.0)) if pot2 != null else -1.0, absf(bal1 - bal2)],
		bool(lr.get("ok", false)) and absf(t1 - t2) < 1e-6 and same and absf(bal1 - bal2) < 1e-3 and _thermal_ok(life) < 1e-2)


# ── K13 ────────────────────────────────────────

func _t13_behavior() -> void:
	var life := _game()
	var ctx := life.ctx
	var a: Creature = ctx.creatures[int(_ids(life)[0])]
	var p := _flat(life, 3.0, 1.0)
	a.position = p
	var clay := _clay(life, 1.8, p + Vector3(1.5, 0, 0), 0.22)
	var opts := CeramicsBehavior.options(a, ctx, 0.8, false)
	var ids: Array = []
	for o in opts:
		ids.append(str(o["id"]))
	var r := CeramicsBehavior.execute(a, {"id": "form_clay", "piece": clay.id}, ctx)
	for i in 18:
		_feed(a)
		_run(life, 15.0, DT2)
		if str(clay.lithic.get("product", "")) == "gefaess":
			break
		if not ctx.executor.running.has(a.id):
			CeramicsBehavior.execute(a, {"id": "form_clay", "piece": clay.id}, ctx)
	var formed := str(clay.lithic.get("product", "")) == "gefaess"
	if not formed:   # wurde ein Teil abgenommen und geformt, ist das Gefäß ein eigenes Stück
		for mid in ctx.material_pieces:
			var q: MaterialPiece = ctx.material_pieces[mid]
			if ClaySystem.is_body(q) and str(q.lithic.get("product", "")) == "gefaess" and int(q.lithic.get("by", 0)) == a.id:
				clay = q
				formed = true
	var last_form := _last(ctx, a.id)
	# getrocknet + Feuer → ans Feuer tragen
	_set_water(life, clay, 0.03)
	var f := _wood(life, 0.5, 0.04, p + Vector3(3.0, 0, 0.5))
	ctx.fire.ignite_piece(f, "Testfeuer", 0)
	var opts2 := CeramicsBehavior.options(a, ctx, 0.8, false)
	var ids2: Array = []
	for o2 in opts2:
		ids2.append(str(o2["id"]))
	for i in 12:
		if not ctx.executor.running.has(a.id):
			CeramicsBehavior.execute(a, {"id": "fire_pottery", "piece": clay.id}, ctx)
		_run(life, 5.0, DT2)
		if clay.carrier_id == 0 and clay.position.distance_to(f.position) < 1.5 and a.held_object_id == 0:
			break
	var near_fire := clay.carrier_id == 0 and ctx.distance_xz(clay.position, f.position) < 1.5
	_check("K13 Wesen sieht formbaren Ton → Option töpfern (%s), formt ein Gefäß (%s); getrocknet und ein Feuer brennt → Option (%s), trägt es ans Feuer (%.1f m vom Feuer)" % [
			", ".join(ids), "ja" if formed else str(r.get("reason", "")) + " / " + last_form, ", ".join(ids2), ctx.distance_xz(clay.position, f.position)],
		"form_clay" in ids and formed and "fire_pottery" in ids2 and near_fire)


# ── K14 ────────────────────────────────────────

func _t14_lichtung() -> void:
	var lj := _env()
	lj.new_game(12345, "lichtung")
	_check("K14 „Lichtung“: Modul technology.ceramics speichert nur {ceramics_on: false}; keine Brennstelle, kein Tonkörper", lj.modules.get_module("technology.ceramics").save_section() == {"ceramics_on": false} and lj.ctx.kilns.kilns.is_empty())
