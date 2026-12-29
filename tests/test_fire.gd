class_name TestFire
extends RefCounted
## Abnahmetests Alpha 1.10 – Feuer (Plan: docs/plan_alpha_1_10.md). Verbrennung (Verbrauch, Energie, Produkte, Ende),
## Blitz nur bei Trockenheit, Vegetationsfeuer begrenzt und vom Regen gelöscht, Reibungsfeuer braucht Arbeit, Schlagfeuer,
## Garen, Holzkohle, Wärme und Licht, Verbrennungen, Spielstand, Feuer im Entscheider der Wesen.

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
	for f in [_t01_burn, _t02_spread_pieces, _t03_lightning, _t04_vegetation, _t05_drill, _t06_strike, _t07_cook, _t08_charcoal,
			_t09_warmth_light, _t10_burns, _t11_save, _t12_behavior, _t13_lichtung, _t16_views, _t17_water, _t18_smolder, _t19_moisture, _t20_flee, _t21_take, _t22_lose]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Feuer-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		var keep: Dictionary = db.config("fire").duplicate(true)          # Prüfungen ändern Werte nur für sich
		f.call()
		sc.cleanup()
		db.config("fire").merge(keep, true)
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Feuer] " + name, "ok": ok, "detail": detail})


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


func _game(map_id: String = "lichtung_jahreslauf") -> LifeSimulation:
	var life := _env()
	life.new_game(12345, map_id)
	for cid in life.ctx.creatures:
		(life.ctx.creatures[cid] as Creature).behavior_enabled = false
	return life


func _run(life: LifeSimulation, seconds: float) -> void:
	for i in int(seconds / DT):
		life.step(DT)


## Bodenfeuchte überall gleich setzen (Anteil des Speichers) und das Wetter trocken halten.
func _soil(ctx: LifeContext, share: float) -> void:
	var hy = ctx.climate.hydro
	hy.soil_mm.fill(share * float(hy.p["soil_capacity_mm"]))
	hy.start_store_m3 = hy.soil_m3() + hy.snow_m3()
	_dry_weather(ctx)


func _dry_weather(ctx: LifeContext) -> void:
	var we = ctx.climate.weather
	we.kind = "heiter"
	we.rain_mm_h = 0.0
	we.until_t = ctx.now() + 20000.0


func _thermal_balance(life: LifeSimulation) -> float:
	return float(life.sim.thermal.ledger(life.sim.registry)["balance_j"])


func _free_spot(life: LifeSimulation, near: Vector3, r: float) -> Vector3:
	var ctx := life.ctx
	for k in 200:
		var p := near + Vector3(cos(k * 2.399) * r * float(k % 7) / 7.0, 0, sin(k * 2.399) * r * float(k % 7) / 7.0)
		var c := ctx.nav.world_to_col(p)
		if ctx.nav.in_bounds(c) and ctx.nav.is_walkable(c) and ctx.terrain.water_depth_m(c.x, c.y) <= 0.0:
			return ctx.nav.col_center(c)
	return near


func _clear_creatures(life: LifeSimulation) -> void:
	var corner := _free_spot(life, Vector3(1.5, 0, 1.5), 1.0)
	for cid in life.ctx.creatures:
		(life.ctx.creatures[cid] as Creature).position = corner
	life.ctx.rebuild_spatial_hash()


func _rod(ctx: LifeContext, mat: String, length: float, d: float, pos: Vector3) -> MaterialPiece:
	var mp := MaterialPiece.make(ctx.sim.materials, mat, "rod", Vector3(length, d, d), 293.15, [])
	mp.position = pos
	mp.label = "Stab"
	ConstructionSystem.add_piece(ctx, mp)
	return mp


func _bundle(ctx: LifeContext, kg: float, pos: Vector3) -> MaterialPiece:
	var mp := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.2, 0.03, 0.03), 293.15, [])
	mp.position = pos
	ConstructionSystem.add_piece(ctx, mp)
	mp.mass_kg = kg
	mp.thermal_energy_j = kg * mp.material().enthalpy_from_temperature(293.15, 0.0)
	mp.rescale_to_mass()
	mp.lithic = {"kind": "fiber", "quality": 0.5}
	return mp


func _nodule(ctx: LifeContext, mat: String, kg: float, pos: Vector3) -> MaterialPiece:
	var m := ctx.sim.materials.get_material(mat)
	var d := pow(kg / m.density / (PI / 6.0), 1.0 / 3.0)
	var mp := MaterialPiece.make(ctx.sim.materials, mat, "lump", Vector3(d, d, d), 293.15, [])
	mp.position = pos
	ConstructionSystem.add_piece(ctx, mp)
	return mp


# ── F1 Verbrennung: Verbrauch, Energie, Produkte, Ende ──

func _t01_burn() -> void:
	var life := _game()
	var ctx := life.ctx
	_clear_creatures(life)
	var fs: FireSystem = ctx.fire
	var p := _free_spot(life, Vector3(16, 0, 16), 2.0)
	var wood := _rod(ctx, "wood", 0.3, 0.03, p)
	var m0 := wood.mass_kg
	var b0 := _thermal_balance(life)
	var cold := fs.ignite_piece(wood, "Test")
	_run(life, 30.0)
	var burned := m0 - (wood.mass_kg if ctx.material_pieces.has(wood.id) else 0.0)
	var hoc := float(FireSystem.fuel(wood)["hoc"])
	var e := float(fs.book["energy_j"])
	_check("F1 Holzstab (%.0f g) brennt: in 30 s %.1f g verbrannt, Energie %.0f kJ = verbrannt × Brennwert %.1f MJ/kg (Zündenergie mitgezählt)" % [m0 * 1000.0, burned * 1000.0, e / 1000.0, hoc / 1.0e6],
		cold and burned > 0.0 and absf(float(fs.book["burned_kg"]) * hoc - (e)) < 1e-6 * maxf(1.0, e))
	_check("F1 Produkte: Asche %.2f g als Stück am Ort, Gase %.1f g ins Atmosphärenreservoir (O₂ %.1f g verbraucht, CO₂ %.1f g); Massen: verbrannt = Asche + Gase" % [float(fs.book["ash_kg"]) * 1000.0, float(fs.book["gas_kg"]) * 1000.0, float(fs.book["o2_kg"]) * 1000.0, float(fs.book["co2_kg"]) * 1000.0],
		absf(float(fs.book["burned_kg"]) - float(fs.book["ash_kg"]) - float(fs.book["gas_kg"])) < 1e-9 and float(fs.book["ash_kg"]) > 0.0)
	_check("F1 Wärmebilanz geschlossen: Objekte + Umgebung − Quellen bleibt gleich (Abweichung %.10f J bei %.0f kJ Feuer)" % [_thermal_balance(life) - b0, float(ctx.thermal.fire_energy_j) / 1000.0],
		absf(_thermal_balance(life) - b0) < 1e-6 * maxf(1.0, float(ctx.thermal.fire_energy_j)))
	_run(life, 900.0)
	_check("F1 Ohne Brennstoff endet das Feuer: brennend %d, Holz %s" % [fs.burning.size(), "verbrannt" if not ctx.material_pieces.has(wood.id) else "%.1f g übrig" % (wood.mass_kg * 1000.0)],
		fs.burning.is_empty() and not ctx.material_pieces.has(wood.id))
	var stone := _nodule(ctx, "stone", 0.3, p)
	_check("F1 Stein brennt nicht (kein Brennwert)", not fs.ignite_piece(stone, "Test"))


# ── F2 Feuer greift über, wenn das Nachbarstück die Zündtemperatur erreicht ──

func _t02_spread_pieces() -> void:
	var life := _game()
	var ctx := life.ctx
	_clear_creatures(life)
	var fs: FireSystem = ctx.fire
	var p := _free_spot(life, Vector3(16, 0, 16), 2.0)
	var tinder := _bundle(ctx, 0.05, p)
	var stick := _rod(ctx, "wood", 0.25, 0.012, p + Vector3(0.08, 0, 0))
	var far := _rod(ctx, "wood", 0.25, 0.012, p + Vector3(3.0, 0, 0))
	fs.ignite_piece(tinder, "Test")
	var t := 0.0
	while t < 120.0 and not fs.is_burning(stick.id):
		_run(life, 1.0)
		t += 1.0
	_check("F2 Zunder brennt, der Stab daneben erreicht seine Zündtemperatur und brennt nach %.0f s mit; ein Stab 3 m entfernt nicht (%.0f °C)" % [t, far.temperature_k() - 273.15],
		fs.is_burning(stick.id) and not fs.is_burning(far.id))


# ── F3 Blitz zündet nur trockenen Brennstoff ──

func _t03_lightning() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	var pos := Vector3.ZERO
	for c in ctx.ecology.gw * ctx.ecology.gh:
		if fs.cell_fuel_dm(c) > 0.3:
			pos = fs.cell_center(c)
			break
	fs.cfg["season_dryness"] = [1.0, 1.0, 1.0, 1.0]
	fs.hours_since_rain = 0.0
	var r_wet := fs.on_lightning(pos)
	fs.hours_since_rain = 48.0
	var r_dry := fs.on_lightning(pos)
	_check("F3 Blitz nach Regen: %s; nach zwei trockenen Tagen: %s" % [str(r_wet["message"]), str(r_dry["message"])], not r_wet["ok"] and r_dry["ok"] and fs.cells.size() == 1)


# ── F4 Vegetationsfeuer: begrenzt, Regen löscht, Bilanzen ──

func _t04_vegetation() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	fs.cfg["season_dryness"] = [1.0, 1.0, 1.0, 1.0]
	fs.cfg["max_cells"] = 6
	fs.cfg["spread_per_s"] = 0.5
	fs.hours_since_rain = 48.0
	_soil(ctx, 0.05)          # dürrer Boden (seit Plan B19 bremst feuchter Boden die Ausbreitung)
	var pos := Vector3.ZERO
	for c in ctx.ecology.gw * ctx.ecology.gh:
		if fs.cell_fuel_dm(c) > 0.3:
			pos = fs.cell_center(c)
			break
	var eb0: Dictionary = ctx.ecology.balance(ctx.foods)
	fs.ignite_cell(pos, "Test")
	var mx := 0
	for k in 40:
		_run(life, 1.0)
		mx = maxi(mx, fs.cells.size())
		ctx.climate.weather.rain_mm_h = 0.0
		fs.hours_since_rain = 48.0
	var eb: Dictionary = ctx.ecology.balance(ctx.foods)
	_check("F4 Vegetationsfeuer breitet sich aus (höchstens %d Zellen gleichzeitig, Grenze 6), %.2f kg Trockenmasse verbrannt, beide Ökosystem-Bilanzen geschlossen (%.10f / %.10f)" % [mx, float(fs.book["veg_burned_dm"]), float(eb["dm_err"]), float(eb["n_err"])],
		mx >= 2 and mx <= 6 and float(fs.book["veg_burned_dm"]) > 0.0 and absf(float(eb["dm_err"])) < 1e-6 and absf(float(eb["n_err"])) < 1e-7)
	ctx.climate.weather.rain_mm_h = 3.0
	_run(life, 1.0)
	_check("F4 Regen löscht: brennende Zellen %d" % fs.cells.size(), fs.cells.is_empty())


# ── F5 Reibungsfeuer braucht Arbeit ──

func _t05_drill() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var spindle := _rod(ctx, "wood", 0.4, 0.015, cr.position)
	var board := _rod(ctx, "wood", 0.3, 0.04, cr.position + Vector3(0.3, 0, 0))
	var tinder := _bundle(ctx, 0.02, cr.position + Vector3(0.2, 0, 0.1))
	ToolUseSystem.hold(ctx, cr, spindle.id, "one")
	var r1 := ctx.executor.request(cr.id, "fire", tinder.id, null, {"op": "drill", "board": board.id})
	var t := 0.0
	while ctx.executor.running.has(cr.id) and t < 300.0:
		_run(life, 2.0)
		t += 2.0
	var h1: Dictionary = ctx.executor.history.back()
	_check("F5 Feuerbohren mit den Händen: %s (Reibleistung %.1f W, Arbeit %.0f J)" % [str(h1["message"]), float(h1["consumed"].get("power_w", 0.0)), float(h1["consumed"].get("work_j", 0.0))],
		(r1["result"] as ActionResult).ok and str(h1["status"]) == "failed" and not fs.is_burning(tinder.id) and float(h1["consumed"].get("work_j", 0.0)) > 100.0)
	# Bogenbohrer: Bogen in der Hand, Spindel daneben
	ToolUseSystem.release(ctx, cr, "Test")
	var stave := _rod(ctx, "wood", 1.0, 0.012, cr.position)
	var cord := _bundle(ctx, 0.01, cr.position)
	FiberSystem.twist_cord(ctx, cord, 0.002, 0.8)
	var bw := BowSystem.build(ctx, cr.id, stave.id, cord.id)
	ToolUseSystem.hold(ctx, cr, int(bw["id"]), "two")
	var e0 := float(cr.metabolism.totals["action_j"])
	var r2 := ctx.executor.request(cr.id, "fire", tinder.id, null, {"op": "drill", "board": board.id, "spindle": spindle.id})
	t = 0.0
	while ctx.executor.running.has(cr.id) and t < 300.0:
		_run(life, 2.0)
		t += 2.0
	var h2: Dictionary = ctx.executor.history.back()
	_check("F5 Bogenbohrer: %s – Reibleistung %.1f W, Arbeit %.0f J aus dem Stoffwechsel (%.0f J Handlungsenergie)" % [str(h2["message"]), float(h2["consumed"].get("power_w", 0.0)), float(h2["consumed"].get("work_j", 0.0)), float(cr.metabolism.totals["action_j"]) - e0],
		(r2["result"] as ActionResult).ok and str(h2["status"]) == "succeeded" and fs.is_burning(tinder.id) and float(cr.metabolism.totals["action_j"]) - e0 > float(h2["consumed"].get("work_j", 0.0)))


# ── F6 Schlagfeuer ──

func _t06_strike() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var stone := _nodule(ctx, "stone", 0.2, cr.position)
	var pyr := _nodule(ctx, "pyrite", 0.2, cr.position + Vector3(0.2, 0, 0))
	var tinder := _bundle(ctx, 0.02, cr.position + Vector3(0.1, 0, 0.2))
	ToolUseSystem.hold(ctx, cr, stone.id, "one")
	var r0 := ctx.executor.request(cr.id, "fire", tinder.id, null, {"op": "strike", "pyrite": pyr.id, "strikes": 10})
	_check("F6 Ohne Feuerstein kein Schlagfeuer (%s)" % (r0["result"] as ActionResult).message, not (r0["result"] as ActionResult).ok)
	ToolUseSystem.release(ctx, cr, "Test")
	var flint := _nodule(ctx, "flint", 0.2, cr.position)
	ToolUseSystem.hold(ctx, cr, flint.id, "one")
	var r := ctx.executor.request(cr.id, "fire", tinder.id, null, {"op": "strike", "pyrite": pyr.id, "strikes": 80})
	var t := 0.0
	while ctx.executor.running.has(cr.id) and t < 100.0:
		_run(life, 1.0)
		t += 1.0
	var h: Dictionary = ctx.executor.history.back()
	_check("F6 Feuerstein auf Pyrit: %s" % str(h["message"]), (r["result"] as ActionResult).ok and str(h["status"]) == "succeeded" and fs.is_burning(tinder.id))


# ── F7 Garen ändert die Nahrung ──

func _t07_cook() -> void:
	var life := _game()
	var ctx := life.ctx
	_clear_creatures(life)
	var fs: FireSystem = ctx.fire
	var p := _free_spot(life, Vector3(16, 0, 16), 2.0)
	var wood := _rod(ctx, "wood", 0.4, 0.05, p)
	fs.ignite_piece(wood, "Test")
	var fp := {"food_id": "F005", "kind": "fleisch", "energy_j_per_kg": 120000.0, "nutrients_g_per_kg": 28.0}
	var raw := ctx.create_item(fp, 0.3, 0, p + Vector3(0.3, 0, 0), 0)
	var ref := ctx.create_item(fp, 0.3, 0, p + Vector3(6.0, 0, 0), 0)
	var e0 := raw.energy_j_per_kg * raw.mass_kg
	var l0 := ctx.ledger.balance_error(ctx)
	# Verderb (Alpha 1.5.1) für diese Prüfung aus: sonst nimmt auch der Verderb Masse und Energie (Testaufbau)
	var spc: Dictionary = ctx.ecology_cfg("stores").get("spoil_per_bioday", {})
	var sp_keep = spc.get("F005", null)
	spc["F005"] = 0.0
	var t := 0.0
	while raw.cooked < 1.0 and t < 600.0:
		_run(life, 2.0)
		t += 2.0
		if not fs.is_burning(wood.id):
			wood = _rod(ctx, "wood", 0.4, 0.05, p)
			fs.ignite_piece(wood, "Test")
	_check("F7 Fleisch am Feuer nach %.0f s gar (%.0f %%): Masse %.3f → %.3f kg (Wasser verdampft, gebucht), Energie gleich (%.0f = %.0f J); fern vom Feuer roh" % [t, raw.cooked * 100.0, 0.3, raw.mass_kg, e0, raw.energy_j_per_kg * raw.mass_kg, ],
		raw.cooked >= 1.0 and raw.mass_kg < 0.3 and absf(raw.energy_j_per_kg * raw.mass_kg - e0) < 1e-6 * e0 and ref.cooked == 0.0 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	if sp_keep == null:
		spc.erase("F005")
	else:
		spc["F005"] = sp_keep
	# gegart ist verdaulicher
	var m1 := Metabolism.new()
	var m2 := Metabolism.new()
	m1.setup(14.5, 0.0, ctx.cfg)
	m2.setup(14.5, 0.0, ctx.cfg)
	m1.energy_capacity_j = 1.0e9
	m2.energy_capacity_j = 1.0e9
	m1.ingest(0.1, raw.props(), null)
	var pc := raw.props()
	pc["digest_bonus"] = float(fs.cfg.get("cooked_digest_bonus", 0.1)) * raw.cooked
	m2.ingest(0.1, pc, null)
	_check("F7 Gegarte Nahrung ist verdaulicher: %.0f J statt %.0f J aus 100 g" % [m2.totals["food_energy_j"], m1.totals["food_energy_j"]], float(m2.totals["food_energy_j"]) > float(m1.totals["food_energy_j"]))


# ── F8 Holzkohle unter Luftabschluss ──

func _t08_charcoal() -> void:
	var life := _game()
	var ctx := life.ctx
	_clear_creatures(life)
	var fs: FireSystem = ctx.fire
	var p := _free_spot(life, Vector3(16, 0, 16), 2.0)
	var c := ctx.terrain.world_to_cell(p)
	var gy: int = c.y
	# Grube mit Erdabdeckung: Holz in die Zelle der Oberfläche, darüber zwei feste Zellen
	var wood := _rod(ctx, "wood", 0.3, 0.05, Vector3(p.x, p.y, p.z))
	for dy in [1, 2]:
		ctx.world.data.set_cell(c.x, gy + dy, c.z, 1)        # Erde (Palette id 1)
	var m0 := wood.mass_kg
	fs.ignite_piece(wood, "Test")
	var t := 0.0
	while fs.is_burning(wood.id) and t < 4000.0:
		_run(life, 20.0)
		t += 20.0
	var ck := float(fs.book["charcoal_kg"])
	# Ausbeute auf das umgesetzte Holz bezogen (unter der Abdeckung verkohlt es langsam; nach 4000 s glimmt noch ein Rest)
	var left := wood.mass_kg if ctx.material_pieces.has(wood.id) and fs.is_burning(wood.id) else 0.0
	var used := m0 - left
	var yield_f := ck / maxf(1e-9, used)
	_check("F8 Holz in der abgedeckten Grube verkohlt (%.0f s, %.0f von %.0f g umgesetzt): %.0f g Holzkohle = Ausbeute %.0f %% (char_yield 25 %%), kaum Flammenenergie" % [t, used * 1000.0, m0 * 1000.0, ck * 1000.0, yield_f * 100.0],
		ck > 0.0 and used > 0.05 * m0 and absf(yield_f - 0.25) < 0.05)


# ── F9 Wärme und Licht ──

func _t09_warmth_light() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var w0 := fs.warmth_k(cr.position)
	var wood := _rod(ctx, "wood", 0.4, 0.05, cr.position + Vector3(1.0, 0, 0))
	fs.ignite_piece(wood, "Test")
	_run(life, 1.0)
	var w1 := fs.warmth_k(cr.position)
	var w_far := fs.warmth_k(cr.position + Vector3(8, 0, 0))
	_check("F9 Wärme eines Feuers in 1 m: +%.1f K (ohne Feuer %.1f K, in 9 m %.2f K) – wirkt im Stoffwechsel wie eine wärmere Luft" % [w1, w0, w_far], w0 == 0.0 and w1 > 0.5 and w_far < w1)
	_check("F9 Licht: am Feuer %.2f, 9 m weiter %.2f (nachts sehen Wesen im Feuerschein weiter)" % [fs.light_at(cr.position), fs.light_at(cr.position + Vector3(8, 0, 0))], fs.light_at(cr.position) > fs.light_at(cr.position + Vector3(8, 0, 0)))


# ── F10 Verbrennungen ──

func _t10_burns() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var wood := _rod(ctx, "wood", 0.4, 0.05, cr.position)
	fs.ignite_piece(wood, "Test")
	var d0 := cr.health.damage_of("torso")
	_run(life, 4.0)
	_check("F10 Wesen in der Flamme: Verbrennung am Rumpf %.3f → %.3f (vorhandenes Schadensmodell)" % [d0, cr.health.damage_of("torso")], cr.health.damage_of("torso") > d0)


# ── F11 Laufende Feuer im Spielstand ──

func _t11_save() -> void:
	var life := _game()
	var ctx := life.ctx
	_clear_creatures(life)
	var fs: FireSystem = ctx.fire
	var p := _free_spot(life, Vector3(16, 0, 16), 2.0)
	var wood := _rod(ctx, "wood", 0.5, 0.05, p)
	fs.ignite_piece(wood, "Test")
	_run(life, 5.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_fire.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var fs2: FireSystem = life2.ctx.fire
	var w2: MaterialPiece = life2.ctx.material_pieces.get(wood.id, null)
	var ok: bool = bool(lr.get("ok", false)) and fs2.is_burning(wood.id) and w2 != null and absf(w2.mass_kg - wood.mass_kg) < 1e-12 and absf(float(life2.sim.thermal.fire_energy_j) - float(ctx.thermal.fire_energy_j)) < 1e-6
	var m_before := w2.mass_kg if w2 != null else 0.0
	_run(life2, 5.0)
	_check("F11 Laufendes Feuer übersteht Speichern/Laden und brennt weiter (%.1f → %.1f g); Quelle der Wärmebilanz gleich (%s)" % [m_before * 1000.0, (w2.mass_kg if life2.ctx.material_pieces.has(wood.id) else 0.0) * 1000.0, str(lr.get("message", "")).substr(0, 80)],
		sv.get("ok", false) and ok and life2.ctx.material_pieces.has(wood.id) and w2.mass_kg < m_before)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# ── F12 Feuer im Entscheider der Wesen ──

func _t12_behavior() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var p := _free_spot(life, cr.position + Vector3(6, 0, 0), 1.0)
	var wood := _rod(ctx, "wood", 0.5, 0.05, p)
	fs.ignite_piece(wood, "Test")
	fs.cfg["behavior"]["cold_c"] = 60.0          # Prüfung: jede Luft gilt als kalt
	var opts := DecisionSystem.evaluate(cr, ctx)
	var warm := {}
	for o in opts:
		if str(o["id"]) == "warm_at_fire":
			warm = o
	_check("F12 Kaltes Wesen sieht ein Feuer: Option „ans Feuer setzen“ mit Nutzwert %.2f" % float(warm.get("u", 0.0)), not warm.is_empty())
	# Fackel heimtragen → Feuerstelle
	var torch := _rod(ctx, "wood", 0.5, 0.02, cr.position)
	ToolUseSystem.hold(ctx, cr, torch.id, "one")
	fs.ignite_piece(torch, "Test")
	cr.behavior_enabled = true
	var t := 0.0
	var hearth := false
	while t < 90.0 and not hearth:
		_run(life, 1.0)
		t += 1.0
		for e in life.sim.event_log.recent(30):
			if str(e.get("type", "")) == "hearth_made":
				hearth = true
	_check("F12 Mit brennender Fackel geht das Wesen heim und legt sie an der Feuerstelle ab (nach %.0f s, %s)" % [t, cr.behavior_reason.substr(0, 70)], hearth)


# ── F13 Lichtung unverändert ──

func _t13_lichtung() -> void:
	var life := _env()
	life.new_game(12345, "lichtung")
	_check("F13 Lichtung: Feuer-Abschnitt nur {fire_on: false}, nichts brennt", life.modules.get_module("technology.fire").save_section() == {"fire_on": false} and not life.ctx.fire.active())


# ── F16 Darstellung (Plan B16) ────────────────────

func _t16_views() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	var parent := Node3D.new()
	sc.nodes.append(parent)
	var fv := FireViews.new()
	fv.setup(life, parent)
	var p := ctx.nav.col_center(ctx.nav.world_to_col(Vector3(12, 0, 12)))
	fv.sync(p, 0.1)
	var none := fv.fires.is_empty() and fv.flames.multimesh.visible_instance_count == 0 and not fv.flames.visible
	# drei Stäbe nebeneinander sind ein Feuer, ein vierter 4 m weiter ein zweites
	var sticks: Array = []
	for i in 3:
		sticks.append(ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.6, 0.05, 0.05), 293.15, p + Vector3(0, 0, 0.08 * i), "test_equipment", "Stab", true)["piece"])
	var lone: MaterialPiece = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.6, 0.05, 0.05), 293.15, p + Vector3(4, 0, 0), "test_equipment", "Stab", true)["piece"]
	var q := 0.0
	for mp in sticks + [lone]:
		fs.ignite_piece(mp, "Prüfung")
		var f := FireSystem.fuel(mp)
		if mp != lone:
			q += float(f["rate"]) * (mp as MaterialPiece).surface_area_m2() * float(f["hoc"])
	fv.sync(p, 0.1)
	var one: Dictionary = fv.fires[0] if not fv.fires.is_empty() else {}
	var d := 2.0 * sqrt(3.0 * 0.6 * 0.05 / PI)
	var want := 0.235 * pow(q / 1000.0, 0.4) - 1.02 * d
	_check("F16 Drei Stäbe nebeneinander sind ein Feuer von %.1f kW mit %.2f m hohen Flammen (Heskestad, Handrechnung %.2f m); der vierte brennt für sich" % [float(one.get("q_w", 0.0)) / 1000.0, float(one.get("len_m", 0.0)), want],
		none and fv.fires.size() == 2 and absf(float(one["len_m"]) - want) < 0.005 and absf(float(one["q_w"]) - q) < 1.0 and fv.flames.multimesh.visible_instance_count == 2 * FireViews.PER_FIRE)
	_check("F16 Mehr Leistung, höhere Flamme; ein Glimmen bleibt sichtbar, nichts wird höher als 3 m", FireViews.flame_height_m(2.0e4, 0.2) > FireViews.flame_height_m(5.0e3, 0.2) and FireViews.flame_height_m(10.0, 0.2) == 0.08 and FireViews.flame_height_m(1.0e8, 0.2) == 3.0)
	# geht das erste aus, behält das zweite seinen Platz; zugedeckt gibt es nur Rauch
	var slot := int(fv.fires[1]["slot"])
	for mp in sticks:
		fs.burning.erase((mp as MaterialPiece).id)
	fs.burning[lone.id]["covered"] = true
	fv.sync(p, 0.1)
	var drawn: Dictionary = fv._set.get(slot, {})          # ohne Bildschirm merkt sich das Netz keine Werte, die Ansicht schon
	_check("F16 Das andere Feuer behält seinen Platz im Netz; unter Erde (Holzkohle) sieht man nur Rauch, kein Licht", fv.fires.size() == 1 and int(fv.fires[0]["slot"]) == slot and float(drawn.get("len", 1.0)) == 0.0
		and float(drawn.get("smoke", 0.0)) > 0.1 and not (fv.lights[0] as OmniLight3D).visible)
	# eine Fackel in der Hand: die Flamme geht mit
	fs.burning[lone.id]["covered"] = false
	var cr: Creature = ctx.creatures[ctx.creatures.keys()[0]]
	ToolUseSystem.hold(ctx, cr, lone.id, "one")
	fv.sync(cr.position, 0.1)
	var at0: Vector3 = fv.fires[0]["pos"]
	cr.position += Vector3(1.0, 0, 0)
	ConstructionSystem.sync_positions(ctx)
	fv.sync(cr.position, 0.1)
	_check("F16 Die Flamme einer Fackel wandert mit dem Wesen (%.2f m)" % at0.distance_to(fv.fires[0]["pos"]), absf(at0.distance_to(fv.fires[0]["pos"]) - 1.0) < 0.05 and (fv.lights[0] as OmniLight3D).visible)
	var body := WorkPose.body(cr.plan, cr.hold_side if cr.hold_side != "" else "r")
	var grip := WorkPose.grip_local(body, WorkPose.torch_hold())
	var tip := WorkPose.head_local(body, WorkPose.torch_hold(), 0.6)
	_check("F16 Eine brennende Fackel wird hochgehalten: Griff %.2f m, Flamme %.2f m über dem Boden und %.2f m vor dem Körper" % [grip.y, tip.y, tip.z], tip.y > grip.y + 0.4 and tip.z > grip.z + 0.2 and grip.z > 0.05)
	var t0 := fv._t
	fv.sync(cr.position, 0.0)
	fs.burning.clear()
	var frozen := fv._t == t0
	fv.sync(cr.position, 0.1)
	_check("F16 In der Pause steht die Flamme still; ausgebrannt ist nichts mehr zu sehen", frozen and fv.fires.is_empty() and not fv.flames.visible and not (fv.lights[0] as OmniLight3D).visible)


# ── F17 Kein Feuer unter Wasser (Plan B17) ────────

func _t17_water() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	var wet := Vector3.INF
	for i in ctx.nav.w * ctx.nav.d:
		var c := Vector2i(i % ctx.nav.w, i / ctx.nav.w)
		if ctx.nav.water_depth(c) > 0.3 and ctx.nav.water_depth(ctx.nav.world_to_col(fs.cell_center(ctx.ecology.cell_of(ctx.nav.col_center(c))))) > 0.3:
			wet = ctx.nav.col_center(c)
			break
	if wet == Vector3.INF:
		_check("F17 Teich gefunden", false)
		return
	fs.hours_since_rain = 200.0
	var cell: int = ctx.ecology.cell_of(wet)
	ctx.ecology.add_organic(wet, 1.0, 0.01, "dung")
	var on_water := fs.ignite_cell(wet, "Prüfung")
	var land := ctx.nav.col_center(ctx.nav.world_to_col(Vector3(12, 0, 12)))
	var mp: MaterialPiece = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.6, 0.05, 0.05), 293.15, land, "test_equipment", "Stab", true)["piece"]
	var lit := fs.ignite_piece(mp, "Prüfung")
	for i in 40:
		life.step(DT)
	var burns := fs.is_burning(mp.id)
	mp.position = Vector3(wet.x, ctx.nav.ground_y(ctx.nav.world_to_col(wet)) + 0.02, wet.z)
	for i in 40:
		life.step(DT)
	_check("F17 Auf dem Teich brennt keine Streu (%.2f kg liegen dort); ein brennender Stab, der hineinfällt, geht aus und lässt sich dort nicht wieder anzünden" % fs.cell_fuel_dm(cell),
		not on_water and lit and burns and not fs.is_burning(mp.id) and not fs.ignite_piece(mp, "Prüfung"))


# ── F18 Schwelbrand nach Blitzschlag (Plan B18) ───

func _t18_smolder() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	var we = ctx.climate.weather
	we.kind = "gewitter"
	we.rain_mm_h = 12.0
	we.until_t = ctx.now() + 300.0
	we.next_flash_t = ctx.now() + 20000.0          # keine weiteren Blitze während der Prüfung
	fs.hours_since_rain = 0.0
	fs.cfg["smolder_p"] = 1.0
	var pl: Plant = NatureFinds.woody_plants(ctx, ctx.tree_center(), 100.0, 1)[0]
	for id in ctx.material_pieces.keys():          # tote Äste weg: der Strauch soll getroffen werden
		ConstructionSystem.remove_piece(ctx, int(id))
	var r := fs.on_lightning(pl.position + Vector3(1.5, 0, 1.0))
	_run(life, 2.0)
	var fv := FireViews.new()
	var parent := Node3D.new()
	sc.nodes.append(parent)
	fv.setup(life, parent)
	fv.sync(pl.position, 0.1)
	_check("F18 Blitz im Gewitterregen: %s; im getroffenen Strauch glimmt es, man sieht nur Rauch" % str(r["message"]),
		not r["ok"] and int(r["smolder"]) == ctx.ecology.cell_of(pl.position) and fs.smolders.size() == 1 and fs.cells.is_empty() and fs.burning.is_empty() and fv.fires.size() == 1 and bool(fv.fires[0]["covered"]))
	# Speichern und Laden
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_glut.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check("F18 Die Glut steht im Spielstand", sv["ok"] and lr["ok"] and life2.ctx.fire.smolders == fs.smolders, str(lr.get("message", "")))
	# nach dem Regen trocknet es ab: Flammen, brennende Äste, Bilanzen
	var wood0 := pl.wood
	_dry_weather(ctx)
	_soil(ctx, 0.6)
	fs.hours_since_rain = 1.0
	_run(life, 2.0)
	var still := fs.smolders.size() == 1 and fs.cells.is_empty()
	fs.hours_since_rain = 30.0
	var t := 0.0
	while t < 5.0 and fs.cells.is_empty():
		_run(life, 0.5)
		t += 0.5
	var branches := 0
	for id in fs.burning:
		branches += int((ctx.material_pieces[id] as MaterialPiece).origin.begins_with("ast:"))
	var eb: Dictionary = ctx.ecology.balance(ctx.foods)
	_check("F18 Eine Stunde nach dem Regen glimmt es noch, nach gut einem trockenen Tag flammt es auf; %d brennende Äste fallen (Strauch %.2f → %.2f kg Holz), Bilanzen geschlossen (%.10f / %.10f)" % [branches, wood0, pl.wood, float(eb["dm_err"]), float(eb["n_err"])],
		still and fs.cells.size() == 1 and fs.smolders.is_empty() and int(fs.book["lightning_fires"]) == 1 and branches == 2 and pl.wood < wood0 and absf(float(eb["dm_err"])) < 1e-6 and absf(float(eb["n_err"])) < 1e-7 and life.audit().is_empty(), str(life.audit()).left(200))
	# verglimmen, ohne Holz nichts, Häufigkeit
	fs.cells.clear()
	fs.burning.clear()
	fs.hours_since_rain = 0.0
	fs.on_lightning(pl.position)
	for c in fs.smolders:
		fs.smolders[c]["until_t"] = ctx.now() + 1.0
	var had := fs.smolders.size() == 1
	_run(life, 2.0)
	var far := Vector3.INF
	for i in 400:
		var q := Vector3(float(i % 20) * 1.6 + 0.4, 0, float(i / 20) * 1.6 + 0.4)
		if fs._struck_wood(q).is_empty():
			far = q
			break
	_check("F18 Bleibt es nass, verglimmt die Glut ohne Feuer; steht kein Holz in der Nähe, glimmt nichts", had and fs.smolders.is_empty() and fs.cells.is_empty() and int(fs.book["lightning_fires"]) == 1 and far != Vector3.INF and fs._smolder_at(far) == -1)
	fs.cfg["smolder_p"] = 0.25
	var n := 0
	for i in 600:
		fs.smolders.clear()
		n += int(fs._smolder_at(pl.position) >= 0)
	fs.smolders.clear()
	_check("F18 Von 600 Einschlägen am Strauch glimmen %d weiter (erwartet ein Viertel)" % n, absf(float(n) / 600.0 - 0.25) < 0.06)


# ── F19 Feuchter Boden bremst, nur Trockenes verbrennt (Plan B19) ─

func _t19_moisture() -> void:
	var sizes: Array = []
	var burnt: Array = []
	var litter: Array = []
	var alive: Array = []
	var err := 0.0
	for share in [0.6, 0.05]:
		var life := _game()
		var ctx := life.ctx
		var fs: FireSystem = ctx.fire
		var eco: EcologySystem = ctx.ecology
		_clear_creatures(life)
		_soil(ctx, share)
		fs.hours_since_rain = 48.0
		fs.cfg["season_dryness"] = [1.0, 1.0, 1.0, 1.0]
		var c := eco.cell_of(_free_spot(life, Vector3(16, 0, 16), 2.0))
		eco._rebuild_index()
		var dm0 := fs.dry_matter(c)
		var l0 := 0.0
		for x in eco.litter:
			l0 += x
		var n0 := 0
		for pid in eco.plants:
			n0 += int((eco.plants[pid] as Plant).alive())
		fs.ignite_cell(fs.cell_center(c), "Test")
		var seen := {}
		var k := 0
		var first := 0.0
		while not fs.cells.is_empty() and k < 4000:
			for x in fs.cells:
				seen[x] = true
			if fs.cells.has(c):
				first = float(fs.cells[c]["burned_dm"]) + minf(float(fs.cells[c]["left_dm"]), 0.0075)          # mit dem letzten Schritt vor dem Ausgehen
			fs.tick(0.25)
			k += 1
		sizes.append(seen.size())
		burnt.append(first / dm0)
		var l1 := 0.0
		for x in eco.litter:
			l1 += x
		litter.append(l1 / l0)
		var n1 := 0
		for pid in eco.plants:
			n1 += int((eco.plants[pid] as Plant).alive() and (eco.plants[pid] as Plant).damage < 1.0)
		alive.append(float(n1) / float(n0))
		var eb: Dictionary = eco.balance(ctx.foods)
		err = maxf(err, maxf(absf(float(eb["dm_err"])), absf(float(eb["n_err"]))))
	_check("F19 Gleiches Feuer auf feuchtem Boden (60 %%): %d Zelle(n), auf dürrem (5 %%): %d; in der ersten Zelle verbrennen %.0f %% und %.0f %% des Brennbaren (Annahme 30–90 %%)" % [sizes[0], sizes[1], burnt[0] * 100.0, burnt[1] * 100.0],
		sizes[0] == 1 and sizes[1] > 20 and absf(burnt[0] - 0.3) < 0.02 and absf(burnt[1] - 0.9) < 0.02)
	_check("F19 Auch nach dem großen Feuer liegt noch Streu (%.0f %%), %.0f %% der Pflanzen können wieder austreiben; Bilanzen geschlossen (%.10f)" % [litter[1] * 100.0, alive[1] * 100.0, err], float(litter[1]) > 0.1 and float(alive[1]) > 0.9 and err < 1e-6)


# ── F20 Stücke in den Flammen, Flucht (Plan B20) ──

func _t20_flee() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	_clear_creatures(life)
	_soil(ctx, 0.6)
	fs.hours_since_rain = 48.0
	fs.cfg["season_dryness"] = [1.0, 1.0, 1.0, 1.0]
	fs.cfg["spread_per_s"] = 0.0
	var p := _free_spot(life, Vector3(16, 0, 16), 2.0)
	var cc := fs.cell_center(ctx.ecology.cell_of(p))
	var stick := _rod(ctx, "wood", 0.6, 0.03, cc + Vector3(0.6, 0, 0.6))
	var stone := _nodule(ctx, "stone", 0.3, cc)
	var beside := _rod(ctx, "wood", 0.6, 0.03, cc + Vector3(2.6, 0, 0))
	var m := stick.material()
	var want := minf(PI * 0.25 * m.conductivity * m.density * m.cp_solid * pow((float(FireSystem.fuel(stick)["ignition_k"]) - 293.15) / 30000.0, 2.0), m.density * m.cp_solid * 0.015 * (float(FireSystem.fuel(stick)["ignition_k"]) - 293.15) / 30000.0)
	fs.ignite_cell(cc, "Test")
	var t := 0.0
	while t < 60.0 and not fs.is_burning(stick.id):
		_run(life, 0.25)
		t += 0.25
	_check("F20 Ein Ast in den Flammen des Bewuchses fängt nach %.2f s Feuer (Handrechnung dicker Stoff bei 30 kW/m²: %.1f s); Stein und ein Ast daneben nicht" % [t, want],
		fs.is_burning(stick.id) and absf(t - want) < 0.6 and not fs.is_burning(stone.id) and not fs.is_burning(beside.id))
	# Flucht: das erste Wesen ruht (lange Handlung), das zweite kann nicht handeln (Gegenprobe)
	var life2 := _game()
	var c2 := life2.ctx
	var f2: FireSystem = c2.fire
	_clear_creatures(life2)
	_soil(c2, 0.05)
	f2.hours_since_rain = 48.0
	f2.cfg["season_dryness"] = [1.0, 1.0, 1.0, 1.0]
	f2.cfg["spread_per_s"] = 0.03
	var ids := c2.creatures.keys()
	ids.sort()
	var a: Creature = c2.creatures[int(ids[0])]
	var b: Creature = c2.creatures[int(ids[1])]
	var q := _free_spot(life2, Vector3(16, 0, 16), 2.0)
	for cr in [a, b]:
		(cr as Creature).position = f2.cell_center(c2.ecology.cell_of(q))
		(cr as Creature).metabolism.energy_j = (cr as Creature).metabolism.energy_capacity_j
	c2.rebuild_spatial_hash()
	a.behavior_enabled = true
	c2.executor.request(a.id, "wait", 0, null, {"duration_s": 300.0})
	var th := TestAnimals.new()
	c2.animals_sys.enabled = true
	var an := th._animal(life2, "grasfresser", th._free_spot(life2, a.position + Vector3(1.5, 0, 0), 1.0), 0, 1.0, "f", 0.6)
	f2.ignite_cell(f2.cell_center(c2.ecology.cell_of(q)) + Vector3(-2.0, 0, 0), "Test")
	f2.ignite_cell(f2.cell_center(c2.ecology.cell_of(q)) + Vector3(0, 0, -2.0), "Test")
	var fled := false
	var an_why := ""
	var inside := 0.0
	var tt := 0.0
	while tt < 90.0 and a.alive:
		_run(life2, 0.25)
		tt += 0.25
		fled = fled or str(a.decision.get("chosen", "")) == "flee_fire"
		if an_why == "" and an.behavior_state == "Flucht" and an.behavior_reason.contains("Feuer"):
			an_why = an.behavior_reason
		inside += 0.25 if f2.cells.has(c2.ecology.cell_of(a.position)) else 0.0
	_check("F20 Das ruhende Wesen bricht ab und flieht: %.1f s in brennenden Zellen, Verbrennung %.2f; ein Wesen, das stehen bleiben muss: %.2f" % [inside, a.health.damage_of("torso"), b.health.damage_of("torso")],
		fled and a.alive and a.health.damage_of("torso") <= 0.1 and b.health.damage_of("torso") > 0.3)
	_check("F20 Auch Tiere fliehen vor dem Feuer (%s, Verbrennung %.2f)" % [an_why if an_why != "" else "nicht geflohen", an.health.damage_of("torso")], an_why != "" and an.alive and an.health.damage_of("torso") < 0.2)


func _fire_dist(ctx: LifeContext, mp: MaterialPiece) -> float:
	var d := INF
	for id in ctx.fire.burning:
		if int(id) != mp.id and ctx.material_pieces.has(id):
			d = minf(d, (ctx.material_pieces[id] as MaterialPiece).position.distance_to(mp.position))
	return d


# ── F21 Zusehen, brennenden Ast heimtragen (Plan B20, B21) ─

func _t21_take() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	_clear_creatures(life)
	_soil(ctx, 0.6)
	fs.hours_since_rain = 48.0
	fs.cfg["season_dryness"] = [1.0, 1.0, 1.0, 1.0]
	fs.cfg["spread_per_s"] = 0.0
	for id in ctx.material_pieces.keys():
		ConstructionSystem.remove_piece(ctx, int(id))
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	cr.personality.values["neugier"] = 0.95
	cr.metabolism.energy_j = cr.metabolism.energy_capacity_j
	cr.metabolism.nutrients_g = cr.metabolism.nutrient_capacity_g
	# Feuer etwa 10 m vom Baum entfernt, Wesen 8 m weiter
	var spot := Vector3.INF
	for k in 64:
		var ang := TAU * float(k) / 64.0
		var q := _free_spot(life, ctx.tree_center() + Vector3(cos(ang), 0, sin(ang)) * 10.0, 1.0)
		var w := _free_spot(life, q + (q - ctx.tree_center()).normalized() * -4.0 + Vector3(-(q - ctx.tree_center()).normalized().z, 0, (q - ctx.tree_center()).normalized().x) * 7.0, 1.0)
		if ctx.distance_xz(q, FireBehavior.home(ctx)) > 7.5 and ctx.nav.find_path(ctx.nav.world_to_col(w), ctx.nav.world_to_col(q), 0.9)["ok"] and ctx.nav.find_path(ctx.nav.world_to_col(q), ctx.nav.world_to_col(FireBehavior.home(ctx)), 0.9)["ok"] and fs.cell_fuel_dm(ctx.ecology.cell_of(q)) > 0.3 and not fs.under_water(fs.cell_center(ctx.ecology.cell_of(q))):
			spot = q
			cr.position = w
			break
	if spot == Vector3.INF:
		_check("F21 Platz gefunden", false)
		return
	ctx.rebuild_spatial_hash()
	fs.ignite_cell(spot, "Test")
	for i in 3:
		var bp := spot + Vector3(0.2 * float(i) - 0.2, 0, 0.3)
		var br := _rod(ctx, "wood", 0.8, 0.03, Vector3(bp.x, ctx.nav.ground_y(ctx.nav.world_to_col(bp)), bp.z))
		fs.ignite_piece(br, "Test")
	var cell: int = ctx.ecology.cell_of(spot)
	if not fs.cells.has(cell):
		_check("F21 Zelle brennt", false, "Brennstoff %.3f, Trockenheit %.2f" % [fs.cell_fuel_dm(cell), fs.dryness()])
		return
	fs.cells[cell]["left_dm"] = 0.6          # die Zelle brennt rund 20 s
	var opts := FireBehavior.options(cr, ctx, 0.0, 1.0)
	var ids0 := opts.map(func(o): return str(o["id"]))
	cr.behavior_enabled = true
	var watched := 0.0
	var nearest := INF
	var held := false
	var t := 0.0
	while t < 150.0 and int(fs.book.get("hearths", 0)) == 0:
		_run(life, 0.5)
		t += 0.5
		if not fs.cells.is_empty():
			nearest = minf(nearest, fs.cell_gap(ctx.ecology.cell_of(spot), cr.position))
		watched = float(cr.tech.get("fire", {}).get("watch_s", 0.0))
		held = held or (cr.held_object_id != 0 and fs.is_burning(cr.held_object_id))
	_check("F21 Solange der Bewuchs brennt, sieht das neugierige Wesen aus der Ferne zu (%.0f s, nie näher als %.1f m) und merkt es sich" % [watched, nearest], "watch_fire" in ids0 and not "take_fire" in ids0 and watched > 0.0 and nearest > 1.0 and cr.tech.get("fire", {}).has("seen_t"))
	_check("F21 Danach hebt es einen brennenden Ast am kalten Ende auf und trägt ihn an die Feuerstelle beim Lebensbaum (nach %.0f s, Verbrennung %.2f)" % [t, cr.health.damage_of("torso")], held and int(fs.book.get("hearths", 0)) == 1 and cr.health.damage_of("torso") == 0.0)
	# Brennholz: Es ist kalt, das Feuer daheim ist klein, ein toter Ast liegt in der Nähe
	fs.cfg["behavior"]["cold_c"] = 60.0          # Prüfung: jede Luft gilt als kalt
	var wp := _free_spot(life, FireBehavior.home(ctx) + Vector3(4.0, 0, 2.0), 1.5)
	var dead := _rod(ctx, "wood", 0.7, 0.03, wp)
	dead.origin = "natur:totholz"
	ExperimentSystem.perceive_objects(cr, ctx)
	ProceduralKnowledge.see_object(ctx, cr, dead.id, 1.0)
	t = 0.0
	while t < 90.0 and not (dead.carrier_id == 0 and dead.position.distance_to(wp) > 1.0) and ctx.material_pieces.has(dead.id):
		_run(life, 0.5)
		t += 0.5
	_check("F21 Bei Kälte holt es einen toten Ast und legt ihn nach (nach %.0f s, %.2f m neben der Glut)" % [t, _fire_dist(ctx, dead)], ctx.material_pieces.has(dead.id) and _fire_dist(ctx, dead) < 0.6 or fs.is_burning(dead.id) or not ctx.material_pieces.has(dead.id))
	# wer einen Stab braucht, greift nicht ins Feuer
	cr.behavior_enabled = false
	ctx.executor.cancel(cr.id, "test", "Testaufbau")
	if cr.held_object_id != 0:
		ToolUseSystem.release(ctx, cr, "Testaufbau")
	var hot := _rod(ctx, "wood", 0.8, 0.03, cr.position)
	fs.ignite_piece(hot, "Test")
	var plain: ActionResult = ToolUseSystem.check_grasp(ctx, cr, hot.id)
	var torch: ActionResult = ToolUseSystem.check_torch(ctx, cr, hot.id)
	_check("F21 Ohne die Absicht, Glut zu holen, bleibt der brennende Ast zu heiß (%s)" % plain.message, not plain.ok and plain.code == "too_hot" and torch.ok)


# ── F22 Verbrannte Teile hinterlassen nichts Halbes (Plan B22) ─

func _t22_lose() -> void:
	var life := _game()
	var ctx := life.ctx
	var fs: FireSystem = ctx.fire
	_clear_creatures(life)
	_dry_weather(ctx)
	var p := _free_spot(life, Vector3(16, 0, 16), 2.0)
	# Hammer am Boden: der Stiel brennt von selbst ab, der Kopf bleibt
	var stick := _rod(ctx, "wood", 0.35, 0.02, p)
	var head := _nodule(ctx, "stone", 0.4, p)
	var fib := _bundle(ctx, 0.05, p)
	var h := ConstructionSystem.connect_lashing(ctx, 0, stick.id, head.id, fib.id, "erfolgreich", "Hammer")
	var aid := stick.assembly_id
	fs.ignite_piece(stick, "Test")
	var t := 0.0
	while t < 900.0 and ctx.material_pieces.has(stick.id):
		_run(life, 10.0)
		t += 10.0
	_check("F22 Brennt der Stiel eines Hammers ab (%.0f s), fällt der Verbund auseinander und der Steinkopf bleibt liegen" % t,
		h["ok"] and aid != 0 and not ctx.material_pieces.has(stick.id) and not ctx.assemblies.has(aid) and ctx.material_pieces.has(head.id) and head.assembly_id == 0 and life.audit().is_empty(), str(life.audit()).left(200) + str(h.get("message", "")))
	# Lager, Bauwerk, Korb mit Inhalt, Fackel in der Hand
	var q := _free_spot(life, p + Vector3(3, 0, 0), 2.0)
	var store := StorageSystem.create(ctx, q, Vector2(1.2, 1.2), "Holzlager", "test")
	var log1 := _rod(ctx, "wood", 0.4, 0.03, q)
	StorageSystem.put_in(ctx, store, log1, q, 0)
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var site := StructureSystem.create_site(ctx, "steinreihe", _free_spot(life, p + Vector3(-3, 0, 0), 2.0), 0.0, 0, "test")
	var part := _rod(ctx, "wood", 0.3, 0.03, site.position)
	StructureSystem.place(ctx, site, 0, part, 0)
	var basket := _bundle(ctx, 0.3, p + Vector3(0, 0, 1.0))
	var inside := _nodule(ctx, "stone", 0.1, basket.position)
	inside.container_id = basket.id
	var torch := _rod(ctx, "wood", 0.4, 0.02, cr.position)
	ToolUseSystem.hold(ctx, cr, torch.id, "one")
	for mp in [log1, part, basket, torch]:
		fs.ignite_piece(mp, "Test")
		fs._finish(mp, "Test")
	_check("F22 Lager, Bauwerk, Behälter und Hand lassen verbrannte Stücke los; was darin lag, bleibt", int(site.slots[0]["part_id"]) == 0 and site.status == "im Bau" and not log1.id in store.contents and inside.container_id == 0 and ctx.material_pieces.has(inside.id) and cr.held_object_id == 0
		and not ctx.material_pieces.has(torch.id) and life.audit().is_empty(), str(life.audit()).left(300))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_verbrannt.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check("F22 Der Spielstand danach lässt sich laden", sv["ok"] and lr["ok"], str(lr.get("message", "")))
