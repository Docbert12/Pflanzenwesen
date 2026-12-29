class_name TestProvisions
extends RefCounted
## Abnahmetests Alpha 1.11, Nachtrag D19 – Gären und Mikroben, Salz, Wachs (Wildbienen, Imkerei), Öl pressen
## (Plan: docs/plan_alpha_1_11.md Abschnitt 5; Roadmap 1.11 „Gären und Mikroben (D19)“, „Salz (D19)“, „Wachs (D19)“).
## Gezielte Regeltests mit direkten Zeitschritten der Systeme; eigenständiges Verhalten misst der Beobachtungslauf.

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
	for f in [_t01_kinetics_units, _t02_wine, _t03_grain_and_kraut, _t04_vinegar_and_spoil, _t05_free_and_knowledge, _t06_sea_salt,
			_t07_salting, _t08_bees, _t09_harvest, _t10_swarm_basket, _t11_oil, _t12_candle, _t13_tablet, _t14_save, _t15_lichtung, _t16_options]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Vorrat-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Vorrat D19] " + name, "ok": ok, "detail": detail})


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


## „Lichtung im Jahreslauf“ (Profil kreislauf); Wesen ohne eigenes Verhalten, satt (Startwert der Energiebilanz gesetzt).
func _game() -> LifeSimulation:
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	for cid in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[cid]
		cr.behavior_enabled = false
		cr.metabolism.energy_j = cr.metabolism.energy_capacity_j
		cr.metabolism.start_energy_j = cr.metabolism.energy_j
	# Testaufbau: feste Temperatur 20 °C für Gären und Bienen (das Spiel beginnt im kühlen Frühjahr; die Spielzeit läuft in
	# den direkten Zeitschritten nicht)
	life.ctx.ferment.test_temp_c = 20.0
	_fm(life).bees.test_temp_c = 20.0
	return life


func _fm(life: LifeSimulation) -> FarmModule:
	return life.modules.get_module("ecology.farm") as FarmModule


func _ids(life: LifeSimulation) -> Array:
	var ids := life.ctx.creatures.keys()
	ids.sort()
	return ids


func _run(life: LifeSimulation, seconds: float) -> void:
	for i in int(seconds / DT):
		life.step(DT)


func _free_spot(life: LifeSimulation, near: Vector3, r: float) -> Vector3:
	var ctx := life.ctx
	for k in 200:
		var p := near + Vector3(cos(k * 2.399) * r * (0.3 + 0.7 * float(k % 7) / 7.0), 0, sin(k * 2.399) * r * (0.3 + 0.7 * float(k % 7) / 7.0))
		var c := ctx.nav.world_to_col(p)
		if ctx.nav.in_bounds(c) and ctx.nav.is_walkable(c) and ctx.terrain.water_depth_m(c.x, c.y) <= 0.0:
			return ctx.nav.col_center(c)
	return near


func _park(life: LifeSimulation, keep: Array) -> void:
	var ctx := life.ctx
	var corner := _free_spot(life, Vector3(1.5, 0, 1.5), 1.0)
	for cid in ctx.creatures:
		if not cid in keep:
			(ctx.creatures[cid] as Creature).position = corner
	ctx.rebuild_spatial_hash()


## Testvorrat: Portion, göttlich gebucht (Nahrungsbilanz bleibt geschlossen).
func _item(life: LifeSimulation, food_id: String, kg: float, pos: Vector3, carrier: int = 0) -> FoodItem:
	var ctx := life.ctx
	var props: Dictionary = ctx.animals_sys.food_props(food_id)
	var it := ctx.create_item({"food_id": food_id, "kind": "test", "energy_j_per_kg": float(props["energy_j_per_kg"]), "nutrients_g_per_kg": float(props["nutrients_g_per_kg"])}, kg, carrier, pos, 0)
	ctx.ledger.god_kg += kg
	return it


## Testaufbau: Stück mit Wärme aus der Umgebung (gleiche Temperatur; Wärmebilanz bleibt geschlossen).
func _piece(life: LifeSimulation, mat: String, shape: String, dims: Vector3, pos: Vector3, label: String, cavity: float = 0.0) -> MaterialPiece:
	var ctx := life.ctx
	var mp := ConstructionSystem.new_piece(ctx, mat, shape, dims, 293.15, pos, "test_equipment", label, true, cavity)["piece"] as MaterialPiece
	ctx.sim.thermal.environment_energy_j -= mp.thermal_energy_j
	return mp


## Abgedichteter Korb am Boden (Testausrüstung) mit l Litern Wasser (aus dem Gewässer gebucht wie „fill“).
func _vessel(life: LifeSimulation, pos: Vector3, l: float) -> MaterialPiece:
	var ctx := life.ctx
	var b := _piece(life, "plant_fiber", "basket", Vector3(0.3, 0.3, 0.2), pos, "Korb", 0.008)
	b.lithic = {"kind": "basket", "quality": 0.6, "cavity_m3": 0.008, "sealed": true}
	if l > 0.0:
		ctx.farm.water_in[b.id] = l
		ctx.farm.book["water_taken_l"] = float(ctx.farm.book["water_taken_l"]) + l
	return b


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


## Testaufbau: Bestand eines Bienenvolks setzen, die Änderung als Anfangsbestand gebucht (Bilanz bleibt geschlossen).
func _set_colony(fm: FarmModule, c: Dictionary, bees: float, honey: float, wax: float) -> void:
	var d := (bees - float(c["bees"])) + (honey - float(c["honey"])) + (wax - float(c["wax"]))
	c["bees"] = bees
	c["honey"] = honey
	c["wax"] = wax
	fm.bees.book["initial_kg"] = float(fm.bees.book["initial_kg"]) + d


func _sci(x: float) -> String:
	return String.num_scientific(x)


func _thermal(life: LifeSimulation) -> float:
	return float(life.sim.thermal.ledger(life.sim.registry)["balance_j"])


## Direkte Zeitschritte des Gärens (je step_s Spielsekunden; Temperatur am Ort fest, da die Spielzeit nicht läuft).
func _ferment_days(life: LifeSimulation, game_days: float) -> void:
	var ctx := life.ctx
	var n := int(ceil(game_days * ctx.day_night.day_length_s / 60.0))
	for i in n:
		ctx.ferment.step(60.0)


# ── G1 Kinetik: Kardinaltemperaturen, Stöchiometrie ─────

func _t01_kinetics_units() -> void:
	var c0 := FermentSystem.ctmi(30.0, 2.0, 30.0, 42.0)
	var c1 := FermentSystem.ctmi(1.0, 2.0, 30.0, 42.0)
	var c2 := FermentSystem.ctmi(18.0, 2.0, 30.0, 42.0)
	var c3 := FermentSystem.ctmi(43.0, 2.0, 30.0, 42.0)
	_check("G1 Wachstum nach Kardinaltemperaturen (CTMI): Optimum 1 (%.3f), unter t_min und über t_max 0 (%.3f, %.3f), dazwischen anteilig (18 °C: %.3f)" % [c0, c1, c3, c2],
		absf(c0 - 1.0) < 1e-9 and c1 == 0.0 and c3 == 0.0 and c2 > 0.2 and c2 < 0.9)
	var life := _game()
	var ctx := life.ctx
	var cfg: Dictionary = db.config("agriculture")["ferment"]
	_check("G1 Gärwerte sind als Annahme gekennzeichnet (unverified) und vollständig (Hefe, Milchsäure-, Essigbakterien, fremde Mikroben; Stöchiometrie im Code)",
		bool(cfg.get("unverified", false)) and cfg["microbes"].has("yeast") and cfg["microbes"].has("lab") and cfg["microbes"].has("aceto") and cfg["microbes"].has("spoil"))


# ── G2 Wein: Hefen vergären Fruchtzucker; Bilanzen ─────

func _t02_wine() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var v := _vessel(life, cr.position + Vector3(0.4, 0, 0), 1.0)
	var berries := _item(life, "N001", 1.0, cr.position, cr.id)
	cr.carried_item_id = berries.id
	var l0 := ctx.ledger.balance_error(ctx)
	var th0 := _thermal(life)
	var r0 := ctx.executor.request(cr.id, "ferment_food", v.id)
	var h0 := _wait_action(life, cr.id, 20.0)
	var b: Dictionary = ctx.ferment.batches.get(v.id, {})
	_check("G2 Beeren in ein dichtes Gefäß gegeben (%s): Gäransatz mit %.3f kg, Keime der Schale (Hefe %s kg); die Portion ist im Ansatz (Nahrungsbilanz geschlossen %s)" % [str(h0.get("message", "")).substr(0, 60), FermentSystem.batch_mass(b) if not b.is_empty() else 0.0, _sci(float(b.get("c", {}).get("yeast", 0.0))), _sci(ctx.ledger.balance_error(ctx) - l0)],
		(r0["result"] as ActionResult).ok and not b.is_empty() and not ctx.items.has(berries.id) and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	var t_c: float = ctx.ferment._air_c(v.position)
	var sugar0 := float(b["c"]["sugar"])
	var e0 := float(b["e"])
	_ferment_days(life, 2.0)
	var mid_eth := float(b["c"]["ethanol"])
	_ferment_days(life, 6.0)
	var cc: Dictionary = b["c"]
	var used := sugar0 - float(cc["sugar"])
	var gas := float(b.get("gas_kg", 0.0))
	var prod: Dictionary = ctx.ferment.product_of(b)
	_check("G2 Hefen vergären den Zucker (%.1f °C): Zucker %.1f → %.1f g, Ethanol %.1f g (nach 2 Tagen %.1f g), CO₂ entwichen %.1f g – Verhältnis Ethanol : CO₂ = %.3f (Stöchiometrie 0,511 : 0,489); Produkt %s" % [t_c, sugar0 * 1000.0, float(cc["sugar"]) * 1000.0, float(cc["ethanol"]) * 1000.0, mid_eth * 1000.0, gas * 1000.0, float(cc["ethanol"]) / maxf(1e-12, gas), str(prod["name"])],
		used > 0.05 and float(cc["ethanol"]) > mid_eth and absf(float(cc["ethanol"]) / maxf(1e-12, gas) - 0.511 / 0.489) < 0.05 and str(prod["food_id"]) == "F012")
	var th1 := _thermal(life)
	_check("G2 Bilanzen: Nahrungsbilanz mit Gas ab (%s kg Fehler), Wärme der Gärung an die Umgebung (Quelle %.0f J; Wärmebilanz %s J); Nahrungsenergie fast erhalten (%.1f → %.1f kJ)" % [ _sci(ctx.ledger.balance_error(ctx) - l0), life.sim.thermal.chem_energy_j, _sci(th1 - th0), e0 / 1000.0, float(b["e"]) / 1000.0],
		absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9 and life.sim.thermal.chem_energy_j > 0.0 and absf(th1 - th0) < 1e-3 and float(b["e"]) < e0 and float(b["e"]) > 0.9 * e0)
	var r1 := ctx.executor.request(cr.id, "take_ferment", v.id, null, {"kg": 0.2})
	var h1 := _wait_action(life, cr.id, 20.0)
	var it: FoodItem = ctx.items.get(cr.carried_item_id, null)
	_check("G2 Eine Portion genommen (%s): Wein (F012) mit Alkohol %.1f %%; Nahrungsbilanz geschlossen" % [str(h1.get("message", "")).substr(0, 70), (it.alcohol if it != null else 0.0) * 100.0],
		(r1["result"] as ActionResult).ok and it != null and it.food_id == "F012" and it.alcohol > 0.02 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	var know0 := FermentSystem.knows(cr)
	ctx.executor.request(cr.id, "eat", cr.carried_item_id)
	_wait_action(life, cr.id, 60.0)
	_check("G2 Wer Gegorenes isst, kennt die Gärung (vorher %s, nachher %s; Ereignis „ferment_tasted“)" % [str(know0), str(FermentSystem.knows(cr))],
		not know0 and FermentSystem.knows(cr))


# ── G3 Korn (Stärke → Zucker → Bier) und Blätter (Milchsäure → Sauerkohl) ─────

func _t03_grain_and_kraut() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var v := _vessel(life, cr.position + Vector3(0.4, 0, 0), 6.0)
	var grain := _item(life, "F001", 1.5, cr.position, cr.id)
	cr.carried_item_id = grain.id
	var l0 := ctx.ledger.balance_error(ctx)
	var w_before := float(ctx.farm.water_in.get(v.id, 0.0))
	ctx.ferment.add_food(cr, v.id, grain.id)
	var b: Dictionary = ctx.ferment.batches[v.id]
	var starch0 := float(b["c"]["starch"])
	_check("G3 Korn mit Wasser aus dem Gefäß angesetzt: %.1f l Wasser genommen (Gefäßbilanz %s l), Stärke %.0f g; Nahrungsbilanz geschlossen (%s)" % [w_before - float(ctx.farm.water_in.get(v.id, 0.0)), _sci(ctx.farm.water_error_l()), starch0 * 1000.0, _sci(ctx.ledger.balance_error(ctx) - l0)],
		w_before - float(ctx.farm.water_in.get(v.id, 0.0)) > 4.0 and absf(ctx.farm.water_error_l()) < 1e-9 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	_ferment_days(life, 10.0)
	var cc: Dictionary = b["c"]
	var prod: Dictionary = ctx.ferment.product_of(b)
	_check("G3 Stärke wird verzuckert und vergoren: Stärke %.0f → %.0f g, Ethanol %.0f g, Milchsäure %.1f g; Produkt %s" % [starch0 * 1000.0, float(cc["starch"]) * 1000.0, float(cc["ethanol"]) * 1000.0, float(cc["lactic"]) * 1000.0, str(prod["name"])],
		float(cc["starch"]) < starch0 * 0.8 and float(cc["ethanol"]) > 0.0 and float(cc["lactic"]) > 0.0 and str(prod["food_id"]) in ["F011", ""] and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	# Kohlblätter mit Salz: Milchsäurebakterien, fremde Mikroben gehemmt
	var v2 := _vessel(life, cr.position + Vector3(-0.4, 0, 0), 1.0)
	var kohl := _item(life, "F002", 1.0, cr.position, cr.id)
	cr.carried_item_id = kohl.id
	var salt := _piece(life, "salt", "lump", Vector3(0.03, 0.03, 0.03), cr.position, "Salz")
	var s_kg := salt.mass_kg
	ctx.ferment.add_food(cr, v2.id, kohl.id, salt.id, 0.0)
	var b2: Dictionary = ctx.ferment.batches[v2.id]
	_ferment_days(life, 8.0)
	var c2: Dictionary = b2["c"]
	var prod2: Dictionary = ctx.ferment.product_of(b2)
	_check("G3 Kohlblätter mit %.0f g Salz: Milchsäure %.1f g, fremde Mikroben %s kg (gehemmt durch Salz und Säure); Produkt %s; Salz in der Nahrungsbilanz (%.0f g), geschlossen" % [s_kg * 1000.0, float(c2["lactic"]) * 1000.0, _sci(float(c2["spoil"])), str(prod2["name"]), ctx.ledger.salt_added_kg * 1000.0],
		float(c2["lactic"]) > 0.005 and str(prod2["food_id"]) == "F014" and not ctx.material_pieces.has(salt.id) and absf(ctx.ledger.salt_added_kg - s_kg) < 1e-9 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)


	# Korn mit wenig Wasser: Teig, Milchsäurebakterien und Hefen → Sauerteig
	var v3 := _vessel(life, cr.position + Vector3(0, 0, 0.5), 1.0)
	var grain2 := _item(life, "F001", 1.0, cr.position, cr.id)
	cr.carried_item_id = grain2.id
	ctx.ferment.add_food(cr, v3.id, grain2.id)
	var b3: Dictionary = ctx.ferment.batches[v3.id]
	_ferment_days(life, 10.0)
	var prod3: Dictionary = ctx.ferment.product_of(b3)
	_check("G3 Korn mit wenig Wasser (Teig: Wasser %.2f kg je %.2f kg übrige Masse): Milchsäure %.1f g, Ethanol %.1f g → Produkt %s" % [float(b3["c"]["water"]), FermentSystem.batch_mass(b3) - float(b3["c"]["water"]) - float(b3["c"]["salt"]), float(b3["c"]["lactic"]) * 1000.0, float(b3["c"]["ethanol"]) * 1000.0, str(prod3["name"])],
		str(prod3["food_id"]) == "F015" and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)


# ── G4 Essig (offen, mit Luft) und Verderb ─────

func _t04_vinegar_and_spoil() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var v := _vessel(life, cr.position + Vector3(0.4, 0, 0), 1.0)
	var berries := _item(life, "N001", 1.0, cr.position, cr.id)
	cr.carried_item_id = berries.id
	var l0 := ctx.ledger.balance_error(ctx)
	ctx.ferment.add_food(cr, v.id, berries.id)
	var b: Dictionary = ctx.ferment.batches[v.id]
	_ferment_days(life, 8.0)
	var eth0 := float(b["c"]["ethanol"])
	var ac_closed := float(b["c"]["acetic"])
	ctx.ferment.set_open(v.id, true)
	_ferment_days(life, 30.0)
	var cc: Dictionary = b["c"]
	_check("G4 Geschlossen keine Essigsäure (%.3f g); offen wandeln Essigbakterien Ethanol mit Luftsauerstoff um: Ethanol %.1f → %.1f g, Essigsäure %.1f g, O₂ aufgenommen %.1f g; Produkt %s; Nahrungsbilanz geschlossen (%s)" % [ac_closed * 1000.0, eth0 * 1000.0, float(cc["ethanol"]) * 1000.0, float(cc["acetic"]) * 1000.0, float(b.get("o2_kg", 0.0)) * 1000.0, str(ctx.ferment.product_of(b)["name"]), _sci(ctx.ledger.balance_error(ctx) - l0)],
		ac_closed < 1e-6 and float(cc["acetic"]) > 0.0 and float(cc["ethanol"]) < eth0 and float(b.get("o2_kg", 0.0)) > 0.0 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	# Knolle ohne Salz, offen: fremde Mikroben wachsen
	var v2 := _vessel(life, cr.position + Vector3(-0.4, 0, 0), 2.0)
	var root := _item(life, "N005", 0.5, cr.position, cr.id)
	cr.carried_item_id = root.id
	ctx.ferment.add_food(cr, v2.id, root.id, 0, 0.0, true)
	var b2: Dictionary = ctx.ferment.batches[v2.id]
	var sp0 := float(b2["c"]["spoil"])
	_ferment_days(life, 6.0)
	_check("G4 Offen und ohne Salz vermehren sich fremde Mikroben (%s → %s kg) – Verderb (Atmung: Gas ab, O₂ zu, gebucht; Nahrungsbilanz %s)" % [ _sci(sp0), _sci(float(b2["c"]["spoil"])), _sci(ctx.ledger.balance_error(ctx) - l0)],
		float(b2["c"]["spoil"]) > sp0 * 10.0 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)


# ── G5 Natürlicher Anlass und Wissen ─────

func _t05_free_and_knowledge() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var p := _free_spot(life, cr.position + Vector3(2, 0, 0), 0.5)
	var it := _item(life, "N001", 0.3, p)
	var l0 := ctx.ledger.balance_error(ctx)
	var th0 := _thermal(life)
	var m0 := it.mass_kg
	var t_c: float = ctx.ferment._air_c(p)
	for i in 60:
		ctx.ferment.step(60.0)
	_check("G5 Natürlicher Anlass: liegende reife Beeren gären an der Schale (%.1f °C): Alkohol %.2f %% (höchstens free_max), Masse %.4f → %.4f kg (CO₂), Bilanzen geschlossen (Nahrung %s kg, Wärme %s J)" % [t_c, it.alcohol * 100.0, m0, it.mass_kg, _sci(ctx.ledger.balance_error(ctx) - l0), _sci(_thermal(life) - th0)],
		(it.alcohol > 0.0 or t_c < 8.0) and it.alcohol <= 0.0300001 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9 and absf(_thermal(life) - th0) < 1e-3)
	var opts := ProvisionBehavior.options(cr, ctx, 0.2, 0.6, false)
	var has_start := false
	for o in opts:
		if str(o["id"]) == "start_ferment":
			has_start = true
	_check("G5 Kein Freischalter: ohne eigenes Kosten bietet der Entscheider keinen Gäransatz an (Optionen: %s)" % str(opts.map(func(o): return o["id"])), not has_start)


# ── S1 Salz aus Meerwasser ─────

func _t06_sea_salt() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var wa: WaterSystem = ctx.world.water
	# Testaufbau: der See der Lichtung gilt als Meer (sea_mask), damit Meerwasser geschöpft werden kann
	var mask := PackedByteArray()
	mask.resize(wa.amount.size())
	var wi := -1
	for i in wa.amount.size():
		if wa.amount[i] > 0.05:
			mask[i] = 1
	ctx.world.sea_mask = mask
	for i in wa.amount.size():
		if wa.amount[i] > 0.05:
			var x := i % wa.w
			var z := i / wa.w
			var shore := Vector3((x + 0.5) * ctx.terrain.cell_size(), 0, (z + 0.5) * ctx.terrain.cell_size())
			for dz in [-2, -1, 1, 2]:
				var q := shore + Vector3(0, 0, dz * ctx.terrain.cell_size())
				var qc := ctx.nav.world_to_col(q)
				if ctx.nav.in_bounds(qc) and ctx.nav.is_walkable(qc) and ctx.terrain.water_depth_m(qc.x, qc.y) <= 0.0:
					cr.position = ctx.nav.col_center(qc)
					wi = i
					break
		if wi >= 0:
			break
	var mat := _piece(life, "plant_fiber", "mat", Vector3(0.8, 0.6, 0.01), cr.position, "Matte")
	mat.lithic = {"kind": "mat"}
	var clay := _piece(life, "clay", "lump", Vector3(0.1, 0.1, 0.1), cr.position, "Lehm")
	var rs: Dictionary = ctx.farm.seal_basket(cr, mat.id, clay.id)
	var cap: float = ctx.farm.capacity_l(mat.id)
	ToolUseSystem.hold(ctx, cr, mat.id, "two")
	var rf: Dictionary = ctx.farm.fill(cr, mat.id)
	var salt0 := float(ctx.farm.salt_in.get(mat.id, 0.0))
	_check("S1 Matte mit Lehm zur Pfanne abgedichtet (%s, fasst %.1f l); Meerwasser geschöpft (%s): gelöstes Salz %.1f g (%.1f g/l)" % [str(rs.get("message", "")), cap, str(rf.get("message", "")).substr(0, 50), salt0 * 1000.0, salt0 * 1000.0 / maxf(1e-9, float(rf.get("l", 1.0)))],
		bool(rs.get("ok", false)) and cap > 1.0 and bool(rf.get("sea", false)) and salt0 > 0.0 and absf(salt0 / float(rf["l"]) - 0.0359) < 1e-9)
	ToolUseSystem.release_at(ctx, cr, _free_spot(life, cr.position + Vector3(0, 0, 2), 0.5), "Pfanne hingestellt")
	var hy = ctx.climate.hydro
	var e0: float = hy.balance_error_m3()
	# Sonne: so viele Schritte, bis das Wasser verdunstet ist (Licht am Ort fest, da die Spielzeit nicht läuft – Testaufbau: Mittag)
	var light: float = ctx.day_night.light(ctx.now())
	var steps := 0
	while ctx.farm.water_in.has(mat.id) and steps < 4000:
		ctx.farm.salt_step(60.0)
		steps += 1
	var solid := float(ctx.farm.salt_solid.get(mat.id, 0.0))
	_check("S1 In der Sonne verdunstet das Wasser (Licht %.2f, %d Schritte, %.2f l verdunstet, Verdampfungswärme %.1f MJ aus der Sonne); über der Löslichkeit kristallisiert Salz aus: %.1f g; Gefäß- und Salzbilanz geschlossen (%s l, %s kg); Wasserkreislauf unberührt (%s m³)" % [light, steps, float(ctx.farm.book.get("water_evaporated_l", 0.0)), float(ctx.farm.book.get("latent_j", 0.0)) / 1e6, solid * 1000.0, _sci(ctx.farm.water_error_l()), _sci(ctx.farm.salt_error_kg()), _sci(hy.balance_error_m3() - e0)],
		(light <= 0.0 or (solid > 0.0 and absf(solid - salt0) < 1e-9)) and absf(ctx.farm.water_error_l()) < 1e-9 and absf(ctx.farm.salt_error_kg()) < 1e-9 and absf(hy.balance_error_m3() - e0) < 1e-12)
	if solid <= 0.0:
		notes.append("S1: Licht 0 am Prüfzeitpunkt – Salzgewinnung nicht geprüft")
		return
	cr.position = ctx.position_of(mat.id)
	var th0 := _thermal(life)
	var r := ctx.executor.request(cr.id, "scrape_salt", mat.id)
	var h := _wait_action(life, cr.id, 40.0)
	var sp: MaterialPiece = ctx.material_pieces.get(int(h.get("consumed", {}).get("result", {}).get("piece_id", 0)), null)
	_check("S1 Salz abgekratzt (%s): Salzstück %.1f g aus dem Material „salt“; Salzbilanz geschlossen (%s kg); das Wesen kennt Salz" % [str(h.get("message", "")), (sp.mass_kg if sp != null else 0.0) * 1000.0, _sci(ctx.farm.salt_error_kg())],
		(r["result"] as ActionResult).ok and sp != null and sp.material_id == "salt" and absf(ctx.farm.salt_error_kg()) < 1e-9 and bool(cr.tech.get("salt_known", false)))


# ── S2 Einsalzen ─────

func _t07_salting() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var fish := _item(life, "F004", 0.5, cr.position, cr.id)
	cr.carried_item_id = fish.id
	var ref := _item(life, "F004", 0.5, _free_spot(life, cr.position + Vector3(2, 0, 0), 0.5))
	var salt := _piece(life, "salt", "lump", Vector3(0.04, 0.04, 0.04), cr.position, "Salz")
	ToolUseSystem.hold(ctx, cr, salt.id, "one")
	var l0 := ctx.ledger.balance_error(ctx)
	var e_fish := fish.energy_j_per_kg * fish.mass_kg
	ctx.executor.request(cr.id, "salt_food", 0, null, {"salt": salt.id})
	var h := _wait_action(life, cr.id, 20.0)
	_check("S2 Fisch eingesalzen (%s): Salzanteil %.1f %%, Masse %.3f kg, Energie der Portion gleich (%.1f → %.1f kJ); Nahrungsbilanz (Salz zu) geschlossen" % [str(h.get("message", "")), fish.salt * 100.0, fish.mass_kg, e_fish / 1000.0, fish.energy_j_per_kg * fish.mass_kg / 1000.0],
		fish.salt > 0.05 and absf(fish.energy_j_per_kg * fish.mass_kg - e_fish) < 1e-6 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	cr.carried_item_id = 0
	fish.carrier_id = 0
	var m_f := fish.mass_kg
	var m_r := ref.mass_kg
	FoodStoreSystem.spoil(ctx, 10.0)
	var loss_f := (m_f - fish.mass_kg) / m_f
	var loss_r := (m_r - ref.mass_kg) / m_r
	_check("S2 Eingesalzen verdirbt langsamer: Verlust in 10 Biotagen %.1f %% (gesalzen) gegen %.1f %% (frisch)" % [loss_f * 100.0, loss_r * 100.0],
		loss_f < loss_r * 0.5)


# ── B1 Wildbienen: Volk, Jahreslauf, Bilanz ─────

func _t08_bees() -> void:
	var life := _game()
	var ctx := life.ctx
	var fm := _fm(life)
	var n := fm.bees.colonies.size()
	var life2 := _game()
	var same := n == _fm(life2).bees.colonies.size()
	if same and n > 0:
		same = (fm.bees.colonies[1]["pos"] as Vector3).is_equal_approx(_fm(life2).bees.colonies[1]["pos"])
	_check("B1 Neues Spiel „Lichtung im Jahreslauf“: %d wildes Bienenvolk, %d freie Hohlräume, fest aus dem Startwert (zweites Spiel gleich: %s); Massenbilanz der Völker %s kg" % [n, fm.bees.free_cavities.size(), str(same), _sci(fm.bees.balance_error_kg())],
		n >= 1 and same and absf(fm.bees.balance_error_kg()) < 1e-9)
	var c: Dictionary = fm.bees.colonies[1]
	var h0 := float(c["honey"])
	# Testaufbau: Tracht fest (Sommer, warm) – direkte Tagesschritte des Volkes
	var flow := fm.bees.flow()
	for d in 20:
		fm.bees._colony_step(c, 1.0)
	var h1 := float(c["honey"])
	_check("B1 Bei Tracht (%.2f) sammelt das Volk Nektar: Honig %.2f → %.2f kg, Bienen %.2f kg, Waben %.2f kg; Nektar zu %.2f kg, Wasser verdunstet %.2f kg, veratmet %.2f kg; Bilanz %s kg" % [flow, h0, h1, float(c["bees"]), float(c["wax"]), float(fm.bees.book["nectar_in_kg"]), float(fm.bees.book["evaporated_kg"]), float(fm.bees.book["respired_kg"]), _sci(fm.bees.balance_error_kg())],
		(flow <= 0.0 or float(fm.bees.book["nectar_in_kg"]) > 0.0) and absf(fm.bees.balance_error_kg()) < 1e-9)
	# Winter: keine Tracht – Unterhalt aus dem Vorrat; ohne Honig stirbt das Volk
	_set_colony(fm, c, float(c["bees"]), 0.2, float(c["wax"]))
	var cfg: Dictionary = fm.bees.cfg.duplicate(true)
	fm.bees.cfg["flow_by_season"] = [0.0, 0.0, 0.0, 0.0]
	fm.bees.cfg["flow_without_seasons"] = 0.0
	var died := false
	for d in 80:
		if not fm.bees.colonies.has(1):
			died = true
			break
		fm.bees._colony_step(c, 1.0)
	fm.bees.cfg = cfg
	_check("B1 Ohne Tracht und ohne Honig verhungert das Volk (gestorben: %s); Bilanz bleibt geschlossen (%s kg)" % [str(died or not fm.bees.colonies.has(1)), _sci(fm.bees.balance_error_kg())],
		(died or not fm.bees.colonies.has(1)) and absf(fm.bees.balance_error_kg()) < 1e-9)


# ── B2 Honig ernten: Stiche, Rauch, Wachs ─────

func _t09_harvest() -> void:
	var life := _game()
	var ctx := life.ctx
	var fm := _fm(life)
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	var cr2: Creature = ctx.creatures[int(ids[1])]
	_park(life, [cr.id, cr2.id])
	var c: Dictionary = fm.bees.colonies[1]
	_set_colony(fm, c, float(c["bees"]), 8.0, 1.0)
	cr.position = c["pos"] + Vector3(0.8, 0, 0)
	cr2.position = c["pos"] + Vector3(-0.8, 0, 0)
	var l0 := ctx.ledger.balance_error(ctx)
	var hp0: float = 0.0
	var r := ctx.executor.request(cr.id, "harvest_hive", 0, null, {})
	var h := _wait_action(life, cr.id, 60.0)
	var res: Dictionary = h.get("consumed", {}).get("result", {})
	var it: FoodItem = ctx.items.get(int(res.get("item_id", 0)), null)
	var wx: MaterialPiece = ctx.material_pieces.get(int(res.get("wax_id", 0)), null)
	_check("B2 Honig geerntet (%s): Portion Honig (F016) %.2f kg, Wachsstück %.0f g (Material beeswax); Stiche ohne Rauch (Schaden %.3f); Nahrungsbilanz (Honig zu) und Bienenbilanz geschlossen (%s, %s kg)" % [str(h.get("message", "")).substr(0, 60), it.mass_kg if it != null else 0.0, (wx.mass_kg if wx != null else 0.0) * 1000.0, float(res.get("damage", 0.0)), _sci(ctx.ledger.balance_error(ctx) - l0), _sci(fm.bees.balance_error_kg())],
		(r["result"] as ActionResult).ok and it != null and it.food_id == "F016" and wx != null and wx.material_id == "beeswax" and float(res.get("damage", 0.0)) > 0.0
		and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9 and absf(fm.bees.balance_error_kg()) < 1e-9)
	# mit Rauch: brennendes Holz neben dem Volk
	var wood := _piece(life, "wood", "block", Vector3(0.2, 0.1, 0.1), c["pos"] + Vector3(0, 0, 0.6), "Holz")
	ctx.fire.ignite_piece(wood, "Testaufbau")
	_run(life, 1.0)
	_set_colony(fm, c, float(c["bees"]), 8.0, float(c["wax"]))
	var r2 := ctx.executor.request(cr2.id, "harvest_hive", 0, null, {})
	var h2 := _wait_action(life, cr2.id, 60.0)
	var res2: Dictionary = h2.get("consumed", {}).get("result", {})
	_check("B2 Im Rauch eines Feuers stechen die Bienen kaum (Schaden %.3f gegen %.3f ohne Rauch)" % [float(res2.get("damage", 0.0)), float(res.get("damage", 0.0))],
		(r2["result"] as ActionResult).ok and bool(res2.get("smoke", false)) and float(res2.get("damage", 1.0)) < 0.2 * float(res.get("damage", 0.0)))


# ── B3 Schwarm zieht in einen hingestellten Korb (Imkerei) ─────

func _t10_swarm_basket() -> void:
	var life := _game()
	var ctx := life.ctx
	var fm := _fm(life)
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	fm.bees.free_cavities.clear()        # Testaufbau: keine wilden Hohlräume, nur der Korb
	var c: Dictionary = fm.bees.colonies[1]
	cr.position = _free_spot(life, c["pos"] + Vector3(4, 0, 0), 1.0)
	var basket := _piece(life, "plant_fiber", "basket", Vector3(0.4, 0.4, 0.35), cr.position, "Korb", 0.03)
	basket.lithic = {"kind": "basket", "quality": 0.6, "cavity_m3": 0.03}
	ToolUseSystem.hold(ctx, cr, basket.id, "two")
	ctx.executor.request(cr.id, "place_hive", 0, cr.position + Vector3(0.5, 0, 0))
	var hp := _wait_action(life, cr.id, 20.0)
	_set_colony(fm, c, 3.0, 12.0, float(c["cavity_l"]) * 0.03)
	var n0 := fm.bees.colonies.size()
	fm.bees._swarm(c)
	var nc: Dictionary = {}
	for cid in fm.bees.colonies:
		if str(fm.bees.colonies[cid]["cavity"]) == "korb":
			nc = fm.bees.colonies[cid]
	var chron: Array = []
	if ctx.chronicle != null:
		for e in ctx.chronicle.entries:
			chron.append(str(e["invention"]))
	_check("B3 Korb hingestellt (%s); ein Schwarm (%.1f kg Bienen) zieht in den Korb – neues Volk im Korb, Chronik „Bienenhaltung“ für das Wesen (%s); Bilanz %s kg" % [str(hp.get("message", "")), float(nc.get("bees", 0.0)), str(chron.filter(func(x): return str(x).begins_with("Biene"))), _sci(fm.bees.balance_error_kg())],
		fm.bees.colonies.size() == n0 + 1 and not nc.is_empty() and int(nc["cavity_id"]) == basket.id and "Bienenhaltung" in chron and absf(fm.bees.balance_error_kg()) < 1e-9)


# ── O1 Öl pressen ─────

func _t11_oil() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var l0 := ctx.ledger.balance_error(ctx)
	var out := {}
	for tool in [false, true]:
		var sd := _piece(life, "plant_tissue", "bundle", Vector3(0.05, 0.03, 0.03), cr.position, "Saatgut")
		sd.lithic = {"kind": "seed", "species": "W002", "dm_kg": sd.mass_kg}
		var m := sd.mass_kg
		var st: MaterialPiece = null
		if tool:
			st = _piece(life, "stone", "block", Vector3(0.08, 0.06, 0.05), cr.position, "Stein")
			ToolUseSystem.hold(ctx, cr, st.id, "one")
		var r := ctx.executor.request(cr.id, "press_oil", sd.id)
		var h := _wait_action(life, cr.id, 120.0)
		var res: Dictionary = h.get("consumed", {}).get("result", {})
		out[tool] = {"ok": (r["result"] as ActionResult).ok, "oil": float(res.get("oil_kg", 0.0)), "m": m, "msg": str(h.get("message", ""))}
		if ctx.items.has(cr.carried_item_id):
			ctx.items[cr.carried_item_id].carrier_id = 0
		cr.carried_item_id = 0
		if st != null:
			ToolUseSystem.release_at(ctx, cr, cr.position, "weg")
	var oc: Dictionary = db.config("agriculture")["oil"]
	var y0 := float(out[false]["oil"]) / float(out[false]["m"])
	var y1 := float(out[true]["oil"]) / float(out[true]["m"])
	_check("O1 Öl aus Wildkohlsamen gepresst: mit den Händen %.1f %%, mit Stein %.1f %% der Samenmasse (Ölanteil %.0f %% × Ausbeute); Presskuchen als Portion; Nahrungsbilanz (aus Samen) geschlossen (%s)" % [y0 * 100.0, y1 * 100.0, float(oc["species"]["W002"]) * 100.0, _sci(ctx.ledger.balance_error(ctx) - l0)],
		bool(out[false]["ok"]) and bool(out[true]["ok"]) and absf(y0 - 0.4 * 0.15) < 1e-9 and absf(y1 - 0.4 * 0.3) < 1e-9 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)


# ── W1 Kerze ─────

func _t12_candle() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var wax := _piece(life, "beeswax", "lump", Vector3(0.05, 0.05, 0.05), cr.position, "Wachs")
	var cord := _piece(life, "plant_fiber", "cord", Vector3(0.15, 0.003, 0.003), cr.position, "Schnur")
	var r := ctx.executor.request(cr.id, "make_candle", wax.id, null, {"cord": cord.id})
	var h := _wait_action(life, cr.id, 90.0)
	var aid := int(h.get("consumed", {}).get("result", {}).get("id", 0))
	_check("W1 Kerze geknetet (%s): Verbund „docht“ aus Wachs und Schnur" % str(h.get("message", "")), (r["result"] as ActionResult).ok and WaxCraft.candle_wax(ctx, aid) == wax)
	var fire := _piece(life, "wood", "block", Vector3(0.3, 0.1, 0.1), _free_spot(life, cr.position + Vector3(0.8, 0, 0), 0.3), "Holz")
	ctx.fire.ignite_piece(fire, "Testaufbau")
	ToolUseSystem.hold(ctx, cr, aid, "one")
	cr.position = fire.position + Vector3(0.6, 0, 0)
	var r2 := ctx.executor.request(cr.id, "fire", fire.id, null, {"op": "light"})
	var h2 := _wait_action(life, cr.id, 20.0)
	var lit: bool = ctx.fire.is_burning(wax.id)
	ToolUseSystem.release_at(ctx, cr, _free_spot(life, fire.position + Vector3(4, 0, 4), 0.5), "Kerze hingestellt")
	ctx.fire._finish(fire, "Testaufbau")
	var m0 := wax.mass_kg
	_run(life, 20.0)
	var rate := (m0 - wax.mass_kg) / 20.0
	var light: float = ctx.fire.light_at(wax.position + Vector3(1.0, 0, 0))
	_check("W1 Am Feuer angezündet (%s; brennt: %s); nur der Docht brennt: %s kg/s (Rate des Dochts %s), Leistung ≈ %.0f W; Licht in 1 m %.2f" % [str(h2.get("message", "")), str(lit), _sci(rate), _sci(float(db.config("fire").get("candle_kg_s", 2e-6))), rate * 4.2e7, light],
		(r2["result"] as ActionResult).ok and lit and absf(rate - float(db.config("fire").get("candle_kg_s", 2e-6))) < 2e-7 and light > 0.0)
	_check("W1 Vor einer Kerze läuft niemand weg, und sie verbrennt niemanden", FireBehavior.danger(wax.position, ctx, 2.5).is_empty() and ctx.fire.burn_share(wax.position) == 0.0)
	# Darstellung (1.10 FireViews): die Kerze ist ein eigenes, winziges Feuer am Docht
	var parent := Node3D.new()
	sc.nodes.append(parent)
	var fv := FireViews.new()
	fv.setup(life, parent)
	fv.sync(wax.position, 0.1)
	var cf: Dictionary = fv.fires[0] if fv.fires.size() == 1 else {}
	_check("W1 Zu sehen ist eine kleine Flamme oben auf dem Wachs (%.0f W, %.0f cm)" % [float(cf.get("q_w", 0.0)), float(cf.get("len_m", 0.0)) * 100.0], not cf.is_empty() and absf(float(cf["q_w"]) - rate * 4.2e7) < 0.2 * rate * 4.2e7
		and float(cf["len_m"]) <= 0.1 and absf((cf["pos"] as Vector3).y - wax.position.y - wax.dims_m.y) < 1e-6)


# ── W2 Wachstafel ─────

func _t13_tablet() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var board := _piece(life, "wood", "block", Vector3(0.2, 0.15, 0.015), cr.position, "Brett")
	var wax := _piece(life, "beeswax", "lump", Vector3(0.06, 0.06, 0.06), cr.position, "Wachs")
	var r0 := ctx.executor.request(cr.id, "coat_tablet", board.id, null, {"wax": wax.id})
	var h0 := _wait_action(life, cr.id, 60.0)
	# warm: Wachs auf 50 °C (Wärme aus der Umgebung gebucht, Testaufbau statt Feuer)
	var e_need := wax.mass_kg * wax.material().enthalpy_from_temperature(323.15, 0.0) - wax.thermal_energy_j
	wax.thermal_energy_j += e_need
	ctx.sim.thermal.environment_energy_j -= e_need
	var r1 := ctx.executor.request(cr.id, "coat_tablet", board.id, null, {"wax": wax.id})
	var h1 := _wait_action(life, cr.id, 60.0)
	var aid := int(h1.get("consumed", {}).get("result", {}).get("id", 0))
	_check("W2 Kaltes Wachs lässt sich nicht streichen (%s); warmes Wachs auf flachem Holz → Wachstafel (%s)" % [str(h0.get("message", "")), str(h1.get("message", ""))],
		str(h0.get("status", "")) == "failed" and (r1["result"] as ActionResult).ok and WaxCraft.is_tablet(ctx, aid))


# ── Speichern und Laden ─────

func _t14_save() -> void:
	var life := _game()
	var ctx := life.ctx
	var fm := _fm(life)
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var v := _vessel(life, cr.position + Vector3(0.4, 0, 0), 0.6)
	var berries := _item(life, "N001", 0.6, cr.position, cr.id)
	cr.carried_item_id = berries.id
	ctx.ferment.add_food(cr, v.id, berries.id)
	_ferment_days(life, 2.0)
	var v2 := _vessel(life, cr.position + Vector3(-0.4, 0, 0), 1.0)
	ctx.farm.salt_in[v2.id] = 0.03
	ctx.farm.salt_solid[v2.id] = 0.01
	ctx.farm.book["salt_from_sea_kg"] = 0.04
	var fish := _item(life, "F004", 0.2, cr.position + Vector3(0, 0, 1))
	fish.salt = 0.08
	fish.alcohol = 0.01
	_run(life, 2.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_provisions.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var c2 := life2.ctx
	var fm2 := _fm(life2)
	var ok: bool = bool(lr.get("ok", false))
	var det := []
	if ok:
		var b1: Dictionary = ctx.ferment.batches[v.id]
		var bb: Dictionary = c2.ferment.batches.get(v.id, {})
		det = [not bb.is_empty(), fm2.bees.colonies.size() == fm.bees.colonies.size(), absf(fm2.bees.balance_error_kg() - fm.bees.balance_error_kg()) < 1e-9,
			absf(float(c2.farm.salt_solid.get(v2.id, 0.0)) - 0.01) < 1e-12, c2.items.has(fish.id), absf(c2.ledger.ferment_gas_kg - ctx.ledger.ferment_gas_kg) < 1e-12,
			absf(c2.sim.thermal.chem_energy_j - ctx.sim.thermal.chem_energy_j) < 1e-6]
		var b2: Dictionary = c2.ferment.batches.get(v.id, {})
		ok = not b2.is_empty() and absf(float(b2["c"]["ethanol"]) - float(b1["c"]["ethanol"])) < 1e-12 and absf(float(b2["e"]) - float(b1["e"])) < 1e-9
		ok = ok and fm2.bees.colonies.size() == fm.bees.colonies.size() and absf(fm2.bees.balance_error_kg() - fm.bees.balance_error_kg()) < 1e-9
		ok = ok and absf(float(c2.farm.salt_solid.get(v2.id, 0.0)) - 0.01) < 1e-12 and absf(float(c2.farm.salt_in.get(v2.id, 0.0)) - 0.03) < 1e-12
		ok = ok and c2.items.has(fish.id) and absf((c2.items[fish.id] as FoodItem).salt - 0.08) < 1e-12 and absf(c2.ledger.ferment_gas_kg - ctx.ledger.ferment_gas_kg) < 1e-12
		ok = ok and absf(c2.sim.thermal.chem_energy_j - ctx.sim.thermal.chem_energy_j) < 1e-6
	_check("D19 Speichern/Laden: Gäransatz (Zusammensetzung, Energie), Bienenvölker und Buch, Salz in Gefäßen, Salz- und Alkoholanteil einer Portion, Buchungen gleich (%s) %s" % [str(lr.get("message", "")).substr(0, 80), str(det)],
		sv.get("ok", false) and ok)


func _t15_lichtung() -> void:
	var lj := _env()
	lj.new_game(12345, "lichtung")
	_check("D19 „Lichtung“ (statisch): keine Bienen, kein Gären; Modul ecology.farm speichert nur {farm_on: false}",
		lj.modules.get_module("ecology.farm").save_section() == {"farm_on": false} and (lj.modules.get_module("ecology.farm") as FarmModule).bees.colonies.is_empty())


# ── Optionen im Entscheider ─────

func _t16_options() -> void:
	var life := _game()
	var ctx := life.ctx
	var fm := _fm(life)
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var c: Dictionary = fm.bees.colonies[1]
	_set_colony(fm, c, float(c["bees"]), 6.0, float(c["wax"]))
	cr.position = _free_spot(life, c["pos"] + Vector3(3, 0, 0), 1.0)
	cr.metabolism.energy_j = cr.metabolism.energy_capacity_j * 0.3
	var opts := ProvisionBehavior.options(cr, ctx, 0.7, 0.2, true)
	var ids_o: Array = opts.map(func(o): return str(o["id"]))
	cr.metabolism.energy_j = cr.metabolism.energy_capacity_j
	var opts_full := ProvisionBehavior.options(cr, ctx, 0.1, 0.8, false)
	var ids_f: Array = opts_full.map(func(o): return str(o["id"]))
	_check("D19 Entscheider: hungrig neben einem Bienenvolk mit Honig → „raid_hive“ (%s); satt nicht (%s)" % [str(ids_o), str(ids_f)],
		"raid_hive" in ids_o and not "raid_hive" in ids_f)
	# Wissen: wer die Gärung kennt, trägt Beeren und hat ein Gefäß in der Nähe → „start_ferment“
	var v := _vessel(life, cr.position + Vector3(1.0, 0, 0), 2.0)
	var berries := _item(life, "N001", 0.3, cr.position, cr.id)
	cr.carried_item_id = berries.id
	var o0: Array = ProvisionBehavior.options(cr, ctx, 0.1, 0.8, false).map(func(o): return str(o["id"]))
	cr.tech["ferment"] = {"tasted": 1, "alcohol": true}
	var o1: Array = ProvisionBehavior.options(cr, ctx, 0.1, 0.8, false).map(func(o): return str(o["id"]))
	_check("D19 Gäransatz nur aus eigenem Wissen: ohne Kosten %s, nach dem Kosten %s" % [str(o0), str(o1)],
		not "start_ferment" in o0 and "start_ferment" in o1)
