class_name TestEcology
extends RefCounted
## Abnahmetests Alpha 1.5 – Ökosystem I: Pflanzen und Pilze (Plan und Aufgabenliste: docs/plan_alpha_1_5.md).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.4 (Format 6, vor jeder Codeänderung von 1.5 erzeugt) bleiben ladbar.
## AP1: Ressourcenmodell (Profile, Bodenraster, Artentabelle, Buchung). AP2: Beerenstrauch vollständig. AP4: Zersetzung.

const DT := 1.0 / 60.0
## [Datei, Bezeichnung, Kartenvorlage, mit Erdarbeiten, mit Meer]
const FIXTURES_14 := [["save_v6_alpha14.json", "normales Spiel", "lichtung", false, false],
	["save_v6_alpha14_landschaft.json", "Weite Landschaft mit Blockeingriffen und laufendem Erdwall", "weite_landschaft", true, false],
	["save_v6_alpha14_insel.json", "Insel mit Gezeiten", "insel", false, true]]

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
	for f in [_t01_fixtures_alpha14, _t02_resource_model, _t03_berry_bush, _t04_decomposition, _t05_world_cycle]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Ökologie-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		f.call()
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Pflanzen, Pilze] " + name, "ok": ok, "detail": detail})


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


func _run(life: LifeSimulation, secs: float) -> void:
	for i in int(round(secs / DT)):
		life.step(DT)


func _remove_with_backups(path: String) -> void:
	TestClimate._remove_with_backups(path)


# ── AP0 / Q1: echte Prüflinge aus Alpha 1.4 ───────

func _t01_fixtures_alpha14() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	for fx in FIXTURES_14:
		var label := str(fx[1])
		var path := "user://saves/_test_alpha14_%s.json" % str(fx[2])
		_remove_with_backups(path)
		DirAccess.copy_absolute(ProjectSettings.globalize_path("res://tests/fixtures/" + str(fx[0])), ProjectSettings.globalize_path(path))
		var orig := FileAccess.get_file_as_string(path)
		var head: Dictionary = JSON.parse_string(orig.substr(0, orig.find("\n")))
		var doc: Dictionary = JSON.parse_string(orig.substr(orig.find("\n") + 1))
		var raw := SaveManager.flat(doc)
		var life := _env()
		var calls := PopulationSpawner.spawn_calls
		var r := SaveManager.load_into(life, path)
		var mods: Dictionary = doc["modules"]
		var earth: bool = fx[3]
		_check("Q1 Spielstand Alpha 1.4 (%s, echter Prüfling Format 6): lädt ohne Migration; Kartenvorlage und Version wie gespeichert, Abschnitt „world.terrain“ %s" % [label, "mit Arbeitsfortschritt" if earth else "vorhanden"],
			r["ok"] and int(head["format_version"]) == 6 and str(raw["game_version"]) == "alpha-1.4" and int(r.get("migrated_from", 0)) == 0 and mods.has("world.terrain")
			and PopulationSpawner.spawn_calls == calls and str(doc["meta"]["map_id"]) == str(fx[2]), str(r.get("message", "")).substr(0, 220))
		if not r["ok"]:
			_remove_with_backups(path)
			continue
		var ctx := life.ctx
		if earth:
			var w: WorkChain = null
			for cid in ctx.work.chains:
				if (ctx.work.chains[cid] as WorkChain).goal == "erdwall":
					w = ctx.work.chains[cid]
			var tt: Dictionary = ctx.interventions.terrain_totals
			_check("Q1 Spielstand Alpha 1.4 (%s): Region mit Generator-Version 2 (Geologie), Blockeingriffe in der Bilanz (1 entfernt, 1 gesetzt), die laufende Erdwall-Kette mit ihren Schritten ist wieder da" % label,
				life.map.generator_version == 2 and life.world.data.has_geology() and int(tt["removed"]) == 1 and int(tt["placed"]) == 1 and w != null and w.is_open() and w.steps.size() >= 7,
				"Version %d, Eingriffe %s, Kette %s" % [life.map.generator_version, str(tt), str(w.status) if w != null else "-"])
		var snap := SaveManager.snapshot(life)
		var diffs: Array = []
		for k in ["foods", "items", "ledger", "material_pieces", "assemblies", "storages", "structures", "social", "interventions", "communication",
				"dig_work", "dig_totals", "dig_build", "dig_props"]:
			if not raw.has(k) and not snap.has(k):
				continue
			var d := TestTechnology.first_diff(TestWorldLarge._n(raw.get(k)), TestWorldLarge._n(snap.get(k)), k)
			if d != "":
				diffs.append(d)
		# Arbeitsketten: Schritte und Zustand gleich; das Protokoll der Kette bekommt beim Laden einen Eintrag (die laufende
		# Handlung wird beim Laden abgebrochen und neu angefordert – Ladeverhalten seit Prompt 6B)
		var wraw: Array = (raw.get("work", {}) as Dictionary).get("chains", []) if typeof(raw.get("work", {})) == TYPE_DICTIONARY else []
		var wsnap: Array = (snap.get("work", {}) as Dictionary).get("chains", []) if typeof(snap.get("work", {})) == TYPE_DICTIONARY else []
		var wok := wraw.size() == wsnap.size()
		for i in mini(wraw.size(), wsnap.size()):
			for f in ["id", "goal", "status", "step_i", "steps", "tool_id"]:
				if TestTechnology.first_diff(TestWorldLarge._n(wraw[i].get(f)), TestWorldLarge._n(wsnap[i].get(f)), f) != "":
					wok = false
					diffs.append("work.chains[%d].%s" % [i, f])
		_check("Q1 Spielstand Alpha 1.4 (%s): geladener Zustand = Datei (Nahrung, Gegenstände, Bilanz, Material, Lager, Bauwerke, Soziales, Gespräche, Erdarbeiten; Arbeitsketten mit Schritten und Zustand)" % label,
			diffs.is_empty() and wok, "; ".join(diffs).substr(0, 300))
		var alive := 0
		for cid in ctx.creatures:
			if (ctx.creatures[cid] as Creature).alive:
				alive += 1
		_run(life, 5.0)
		var problems := life.audit()
		var alive2 := 0
		for cid in ctx.creatures:
			if (ctx.creatures[cid] as Creature).alive:
				alive2 += 1
		_check("Q1 Spielstand Alpha 1.4 (%s): läuft 5 s weiter ohne Befund der Konsistenzprüfung" % label, problems.is_empty() and alive2 <= alive and alive2 >= alive - 1, "; ".join(problems).substr(0, 200))
		_remove_with_backups(path)


# ── Hilfen für Modelltests (ohne Welt) ────────────

## Modell mit künstlicher Umwelt: Tag 600 s, Jahreszeit 8 Tage, Licht nach Tageszeit und Jahreszeit.
## o: Überschreibungen {"light": f, "air_c": f, "moist": f, "soil_c": f, "season": i}
func _model(o: Dictionary = {}, size_m: float = 8.0) -> EcologySystem:
	var e := EcologySystem.new()
	e.setup(EcologySystem.load_config(), EcologySystem.CYCLE, size_m, size_m, 25.0, 365.0 / 32.0)
	e.species("P007", db.get_def("plants", "P007"))
	e.set_food_water("N001", float(db.get_def("food", "N001").get("water_content", 0.0)))
	var day := 600.0
	e.env_season = func(t: float) -> int: return int(o["season"]) if o.has("season") else int(floor(t / (day * 8.0))) % 4
	e.env_season_frac = func(t: float) -> float: return fmod(t / (day * 8.0), 1.0)
	e.env_light = func(t: float) -> float:
		if o.has("light"):
			return float(o["light"])
		var s := int(floor(t / (day * 8.0))) % 4
		var amp: float = [0.75, 1.0, 0.6, 0.35][s]
		return maxf(0.0, sin(TAU * (fmod(t / day, 1.0) - 0.25))) * amp
	e.env_air_c = func(_pos: Vector3) -> float:
		if o.has("air_c"):
			return float(o["air_c"])
		return [11.0, 19.0, 9.0, 0.0][int(floor(_now_of(e) / (day * 8.0))) % 4]
	e.env_soil_c = func() -> float: return float(o.get("soil_c", 10.0))
	e.env_moist = func(_pos: Vector3) -> float: return float(o.get("moist", 0.7))
	e.init_soil(Callable())
	return e


func _now_of(e: EcologySystem) -> float:
	return float(e.done_h) * e.hour_s


## Ein Beerenstrauch mit Nahrungsquelle (Frischmasse kg). Rückgabe [Pflanze, Nahrungsquelle, foods].
func _bush(e: EcologySystem, fruit_kg: float, season: int = 1) -> Array:
	var f := FoodSource.new()
	f.id = 900001 + e.plants.size()
	f.kind = "P007"
	f.food_id = "N001"
	f.position = Vector3(3.0, 1.0, 3.0)
	f.initial_kg = fruit_kg
	f.amount_kg = fruit_kg
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var pl := e.add_plant("P007", f.position, Vector2i(6, 6), rng, f, "reif", season)
	return [pl, f, {f.id: f}]


## Rechnet `hours` Spielstunden ab der Stunde `from_h` (Schritte im festen Raster).
func _hours(e: EcologySystem, foods: Dictionary, ledger: ResourceLedger, hours: int) -> void:
	if e.done_h < 0:
		e.done_h = 0
		e.decomp_done = 0
	var t := float(e.done_h + hours) * e.hour_s + 0.001
	e.run_due(t, foods, ledger)


# ── AP1 / M1: Ressourcenmodell ────────────────────

func _t02_resource_model() -> void:
	var cfg := EcologySystem.load_config()
	var excel := db.all_of("plants")
	var errs := EcologySystem.check(cfg, excel)
	_check("M1 Artentabelle data/config/ecology.json ist gültig (Formen, Verteilungen je Jahreszeit ergeben 1, jede Art gibt es in den Excel-Pflanzen) und als Annahme gekennzeichnet",
		errs.is_empty() and bool(cfg.get("unverified", false)), "; ".join(errs))
	var bad := cfg.duplicate(true)
	bad["forms"]["strauch"]["alloc"]["Sommer"]["fruit"] = 0.9
	bad["species"]["P999"] = {"form": "baum"}
	var errs2 := EcologySystem.check(bad, excel)
	_check("M1 Die Prüfung der Artentabelle findet Fehler (Verteilung ≠ 1, unbekannte Form, Art ohne Excel-Eintrag)", errs2.size() >= 3, "; ".join(errs2))
	var e := _model()
	var sp := e.species("P007")
	var ex: Dictionary = excel["P007"]
	_check("M1 Beerenstrauch P007: Werte aus Form „strauch“ und Excel abgeleitet (Lichtnutzung × growth_rate %.1f, Welkepunkt aus water_need %.2f, Frisch- zu Trockenmasse über den Wassergehalt der Excel-Beeren)" % [float(ex["growth_rate"]), float(ex["water_need"])],
		absf(float(sp["lue_kg_per_mj"]) - 0.0022 * float(ex["growth_rate"])) < 1e-12 and absf(float(sp["water_wilt"]) - (0.1 + 0.2 * float(ex["water_need"]))) < 1e-12
		and absf(float(sp["water_crit"]) - float(sp["water_wilt"]) - 0.3) < 1e-12 and absf(e.fresh_per_dm(sp) - 1.0 / (1.0 - float(db.get_def("food", "N001")["water_content"]))) < 1e-12,
		"LUE %s, Welke %s, voll %s" % [str(sp["lue_kg_per_mj"]), str(sp["water_wilt"]), str(sp["water_crit"])])
	# Profile je Karte (E1)
	var prof_ok := MapTemplate.load_id("lichtung").ecology_profile == "statisch"
	var cyc: Array = []
	for mid in ["lichtung_jahreslauf", "weite_landschaft", "huegelland", "seenland", "waldtal", "tal_256", "experimentell_512", "insel"]:
		var t := MapTemplate.load_id(mid)
		if t.ecology_profile != "kreislauf" or not t.errors.is_empty():
			cyc.append(mid)
	var tb := MapTemplate.new()
	tb.id = "x"
	tb.raw = (MapTemplate.load_id("lichtung").raw as Dictionary).duplicate(true)
	tb.raw["id"] = "x"
	tb.raw["ecology_profile"] = "wild"
	tb._read()
	_check("M1/E1 Ökosystem-Profil je Karte: „Lichtung“ statisch, Lichtung im Jahreslauf, Landschaftskarten und Insel im Kreislauf; ein unbekanntes Profil wird abgewiesen",
		prof_ok and cyc.is_empty() and not tb.errors.is_empty(), "abweichend %s; Fehler %s" % [str(cyc), str(tb.errors)])
	# Bodenraster
	var e2 := _model({}, 9.0)
	var cells := e2.gw * e2.gh
	var area := 0.0
	for gz in e2.gh:
		for gx in e2.gw:
			area += e2._cell_area_at(gx, gz)
	var sc2: Dictionary = cfg["soil"]
	var t2 := e2.totals({})
	_check("M1 Bodenraster 2 × 2 m: Karte 9 × 9 m → 5 × 5 Zellen, Randzellen anteilig (Fläche 81 m²); Startwerte Stickstoff %.3f kg/m² und Streu %.2f kg/m² mit %.1f %% N" % [float(sc2["n_start_kg_m2"]), float(sc2["litter_start_kg_m2"]), 100.0 * float(sc2["litter_n_frac"])],
		cells == 25 and absf(area - 81.0) < 1e-9 and absf(float(t2["soil_n"]) - 81.0 * float(sc2["n_start_kg_m2"])) < 1e-12
		and absf(float(t2["litter_dm"]) - 81.0 * float(sc2["litter_start_kg_m2"])) < 1e-12 and absf(float(t2["litter_n"]) - float(t2["litter_dm"]) * float(sc2["litter_n_frac"])) < 1e-12,
		"Zellen %d, Fläche %s, %s" % [cells, str(area), str(t2)])
	# Lichtung: Profil statisch – kein Pflanzenzustand, Abschnitt nur mit dem Profil, Bilanz wie bis 1.4
	var life := _env()
	life.sim.settings["initial_population"] = 4
	var r := life.new_game(12345)
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	_run(life, 30.0)
	var sec := pm.save_section()
	var led := life.ctx.ledger.to_dict()
	_check("A9/E1 „Lichtung“: Profil statisch – keine Pflanzendatensätze, kein Schritt, Abschnitt enthält nur das Profil, Nahrungsbilanz ohne „gewachsen“/„zu Streu“ (wie bis Alpha 1.4)",
		r["ok"] and pm.eco.profile == "statisch" and pm.eco.plants.is_empty() and pm.eco.steps == 0 and sec == {"eco_profile": "statisch"}
		and not led.has("grown_kg") and not led.has("to_litter_kg") and life.audit().is_empty(), "%s %s" % [str(sec), str(led.keys())])


# ── AP2: Beerenstrauch vollständig ────────────────

func _t03_berry_bush() -> void:
	# Ein Jahr (32 Spieltage) mit künstlichem Jahreslauf
	var e := _model()
	var b := _bush(e, 0.4, 0)
	var pl: Plant = b[0]
	var f: FoodSource = b[1]
	var foods: Dictionary = b[2]
	var led := ResourceLedger.new()
	led.initial_kg = f.amount_kg
	e.begin_balance(foods)
	var worst_dm := 0.0
	var worst_n := 0.0
	var by_season := {}
	var phases := {}
	for day in 32:
		_hours(e, foods, led, 24)
		var bl := e.balance(foods)
		worst_dm = maxf(worst_dm, absf(float(bl["dm_err"])))
		worst_n = maxf(worst_n, absf(float(bl["n_err"])))
		var s := int(day / 8)
		if day % 8 == 6:      # Ende des siebten Tages: noch in derselben Jahreszeit
			by_season[s] = {"leaf": pl.leaf, "fruit": f.amount_kg, "reserve": pl.reserve, "dormant": pl.dormant}
		if day % 8 == 0 and s > 0:
			by_season[s - 1]["fruit_end"] = f.amount_kg
		phases[pl.phase] = true
	var food_err := (led.initial_kg + led.grown_kg) - (f.amount_kg + led.to_litter_kg)
	_check("A4 Beerenstrauch über ein Spieljahr: Trockenmassen- und Stickstoffbilanz geschlossen (größter Fehler %s kg / %s kg), Nahrungsbilanz Anfang + gewachsen = Bestand + zu Streu" % [str(worst_dm), str(worst_n)],
		worst_dm < 1e-12 and worst_n < 1e-14 and absf(food_err) < 1e-12 and led.grown_kg > 0.0, "gewachsen %.3f kg, zu Streu %.3f kg, Fehler %s" % [led.grown_kg, led.to_litter_kg, str(food_err)])
	_check("M3/A5 Jahreszeitenwirkung: Frucht wächst im Sommer, Laubfall im Herbst (Blätter unter 10 %), Winterruhe ohne Blätter",
		float(by_season[1]["fruit"]) > float(by_season[0]["fruit"]) and float(by_season[2]["leaf"]) < 0.1 * float(by_season[1]["leaf"])
		and bool(by_season[3]["dormant"]) and float(by_season[3]["leaf"]) == 0.0, "je Jahreszeit %s" % str(by_season))
	# Austrieb aus der Reserve: nach dem Winter ohne Blätter – die ersten Blätter kommen aus der Reserve
	var ea := _model({"season": 0, "air_c": 10.0})
	var ba := _bush(ea, 0.0, 3)
	var pa: Plant = ba[0]
	var leda := ResourceLedger.new()
	ea.begin_balance(ba[2])
	var r0 := pa.reserve
	_hours(ea, ba[2], leda, 6)
	var bla := ea.balance(ba[2])
	_check("M3 Austrieb im Frühling: ein Strauch ohne Blätter treibt aus der Reserve aus (Blätter %.4f kg, Reserve %.4f → %.4f kg, Wachstumsatmung gebucht)" % [pa.leaf, r0, pa.reserve],
		pa.leaf > 0.0 and pa.reserve < r0 and absf(float(bla["dm_err"])) < 1e-12, str(bla["dm_err"]))
	_check("M3 sichtbare Phasen im Jahreslauf: Austrieb, Blüte, Frucht, Laubfall, Winterruhe", phases.has("austrieb") and phases.has("bluete") and phases.has("frucht") and phases.has("laubfall") and phases.has("ruhe"), str(phases.keys()))
	# A1: ohne Ressourcen kein Wachstum
	for case in [["Licht", {"light": 0.0, "air_c": 20.0, "season": 1}], ["Wasser (Boden unter dem Welkepunkt)", {"moist": 0.05, "air_c": 20.0, "season": 1}], ["Wärme (unter der Mindesttemperatur)", {"air_c": 1.0, "season": 1}]]:
		var e3 := _model(case[1])
		var b3 := _bush(e3, 0.2, 1)
		var p3: Plant = b3[0]
		var f3: FoodSource = b3[1]
		var led3 := ResourceLedger.new()
		e3.begin_balance(b3[2])
		var dm0 := p3.living_dm()
		var leaf0 := p3.leaf
		_hours(e3, b3[2], led3, 24 * 3)
		_check("A1 Ohne %s kein Wachstum: nichts gebunden, keine Frucht gebildet, die Pflanze zehrt von ihrer Masse (Erhaltung)%s" % [case[0], ", Dürreschaden steigt" if str(case[0]).begins_with("Wasser") else ""],
			float(e3.book["fixed"]) == 0.0 and led3.grown_kg == 0.0 and p3.living_dm() < dm0 and p3.leaf <= leaf0 + 1e-15 and (p3.damage > 0.0 or not str(case[0]).begins_with("Wasser")),
			"gebunden %s, Frucht %s, Masse %.4f → %.4f, Schaden %.3f" % [str(e3.book["fixed"]), str(led3.grown_kg), dm0, p3.living_dm(), p3.damage])
	# Stickstoffmangel: kein Zuwachs außer Erhaltung
	var e4 := _model({"air_c": 20.0, "season": 1, "light": 0.8})
	var b4 := _bush(e4, 0.2, 1)
	var p4: Plant = b4[0]
	e4.soil_n.fill(0.0)
	var led4 := ResourceLedger.new()
	var w0 := p4.wood + p4.root + p4.leaf
	_hours(e4, b4[2], led4, 24 * 2)
	_check("A1 Ohne Bodenstickstoff kein Zuwachs: Blätter, Holz und Wurzel wachsen nicht, keine Frucht; gebunden wird nur die Erhaltung",
		p4.wood + p4.root + p4.leaf <= w0 + 1e-12 and led4.grown_kg == 0.0 and float(e4.book["n_uptake"]) == 0.0 and float(e4.book["fixed"]) > 0.0,
		"Gewebe %.5f → %.5f, gebunden %s" % [w0, p4.wood + p4.root + p4.leaf, str(e4.book["fixed"])])
	# A3 / M7: Ernte nimmt reale Masse, keine Verdopplung
	var e5 := _model({"air_c": 20.0, "season": 1, "light": 0.8})
	var b5 := _bush(e5, 0.5, 1)
	var p5: Plant = b5[0]
	var f5: FoodSource = b5[1]
	var foods5: Dictionary = b5[2]
	var led5 := ResourceLedger.new()
	led5.initial_kg = f5.amount_kg
	e5.begin_balance(foods5)
	_hours(e5, foods5, led5, 12)
	f5.reserved[77] = 0.2
	var took := f5.take_reserved(77, 0.2)
	f5.reserved.erase(77)
	led5.taken_from_sources_kg += took
	var bal_mid := e5.balance(foods5)
	_hours(e5, foods5, led5, 12)
	var bal := e5.balance(foods5)
	var fpd := e5.fresh_per_dm(e5.species("P007"))
	var food_err5 := (led5.initial_kg + led5.grown_kg) - (f5.amount_kg + led5.taken_from_sources_kg + led5.to_litter_kg)
	_check("A3/M7 Ernte: 0,2 kg Beeren genommen → als Ernte gebucht (%.4f kg Trockenmasse), Bilanzen vor und nach dem nächsten Schritt geschlossen, Nahrungsbilanz Anfang + gewachsen = Bestand + genommen + zu Streu" % [0.2 / fpd],
		absf(took - 0.2) < 1e-12 and absf(float(e5.book["harvested_dm"]) - 0.2 / fpd) < 1e-12 and absf(float(bal_mid["dm_err"])) < 1e-12 and absf(float(bal["dm_err"])) < 1e-12 and absf(food_err5) < 1e-12,
		"geerntet %s, Fehler %s / %s, Nahrung %s" % [str(e5.book["harvested_dm"]), str(bal_mid["dm_err"]), str(bal["dm_err"]), str(food_err5)])
	# Reservierte Frucht fällt nicht ab und wird beim Tod nicht zu Streu
	f5.reserved[78] = f5.amount_kg
	var amt := f5.amount_kg
	_hours(e5, foods5, led5, 24)
	_check("M7 Reservierte Frucht fällt nicht ab (die reservierte Menge bleibt in der Nahrungsquelle)", f5.amount_kg >= amt - 1e-12, "%.4f → %.4f" % [amt, f5.amount_kg])
	f5.reserved.clear()
	# Tod durch Dürre: alles wird Streu
	var e6 := _model({"moist": 0.0, "air_c": 20.0, "season": 1})
	var b6 := _bush(e6, 0.3, 1)
	var p6: Plant = b6[0]
	var f6: FoodSource = b6[1]
	var led6 := ResourceLedger.new()
	led6.initial_kg = f6.amount_kg
	e6.begin_balance(b6[2])
	var lit0 := float(e6.totals(b6[2])["litter_dm"])
	var days := 0
	while p6.alive() and days < 40:
		_hours(e6, b6[2], led6, 24)
		days += 1
	var bal6 := e6.balance(b6[2])
	_check("M3 Schaden und Tod: Dürre schädigt den Strauch (je Biotag %.3f), nach %d Spieltagen stirbt er; Biomasse, Stickstoff und Frucht werden Streu, Bilanz geschlossen" % [float(e6.species("P007")["drought_damage_per_bioday"]), days],
		not p6.alive() and p6.living_dm() == 0.0 and p6.n == 0.0 and f6.amount_kg == 0.0 and float(e6.totals(b6[2])["litter_dm"]) > lit0 and absf(float(bal6["dm_err"])) < 1e-12 and absf(float(bal6["n_err"])) < 1e-14 and p6.cause != "",
		"Zustand %s, Ursache %s, Frucht %s" % [p6.stage, p6.cause, str(f6.amount_kg)])
	# A7: Speichern und Laden mitten im Wachstum (Modell)
	var e7 := _model()
	var b7 := _bush(e7, 0.3, 1)
	var foods7: Dictionary = b7[2]
	var led7 := ResourceLedger.new()
	e7.begin_balance(foods7)
	_hours(e7, foods7, led7, 24 * 9 + 7)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(e7.to_dict(), "", false, true))
	var f7c := FoodSource.from_dict(JSON.parse_string(JSON.stringify((b7[1] as FoodSource).to_dict(), "", false, true)))
	var foods7c := {f7c.id: f7c}
	var led7c := ResourceLedger.from_dict(JSON.parse_string(JSON.stringify(led7.to_dict(), "", false, true)))
	var e7c := _model()
	var errs := e7c.from_dict(saved)
	_hours(e7, foods7, led7, 24 * 5)
	_hours(e7c, foods7c, led7c, 24 * 5)
	var d := TestTechnology.first_diff(JSON.parse_string(JSON.stringify(e7.to_dict(), "", false, true)), JSON.parse_string(JSON.stringify(e7c.to_dict(), "", false, true)), "eco")
	_check("A7 Speichern und Laden mitten im Wachstum (Sommer, Stunde 7 eines Tages): nach dem Laden rechnet das Modell genau so weiter wie ohne Unterbrechung (Pflanze, Boden, Buchungen, Frucht)",
		errs.is_empty() and d == "" and f7c.amount_kg == (b7[1] as FoodSource).amount_kg, "%s %s" % [str(errs), d])


# ── AP4 / M5: Zersetzung ───────────────────────────

func _t04_decomposition() -> void:
	var cfg := EcologySystem.load_config()
	var dc: Dictionary = cfg["decomposition"]
	var e := _model({"soil_c": 15.0, "moist": 1.0})
	var t0 := e.totals({})
	var led := ResourceLedger.new()
	e.begin_balance({})
	_hours(e, {}, led, 24 * 8)    # eine Jahreszeit = 8 Spieltage = 91,25 Biotage
	var t1 := e.totals({})
	var yrs := 8.0 * 365.0 / 32.0 / 365.0
	var want := float(t0["litter_dm"]) * (1.0 - exp(-float(dc["k_per_y"]) * yrs))
	var bal := e.balance({})
	_check("M5 Zersetzung bei 15 °C und nassem Boden: nach einer Jahreszeit ist der Anteil 1 − e^(−k·t) der Streu abgebaut (k = %.1f je Jahr; %.3f kg von %.2f kg), als CO2 in die Luft gebucht" % [float(dc["k_per_y"]), want, float(t0["litter_dm"])],
		absf((float(t0["litter_dm"]) - float(t1["litter_dm"])) - want) < 1e-9 and absf(float(e.book["decomposed"]) - want) < 1e-9 and absf(float(bal["dm_err"])) < 1e-12,
		"abgebaut %.6f, Soll %.6f" % [float(t0["litter_dm"]) - float(t1["litter_dm"]), want])
	var min_n := float(t0["litter_n"]) - float(t1["litter_n"])
	_check("M5 Der Stickstoff der zersetzten Streu geht in den Boden (+ Eintrag aus der Luft − Auswaschung, beide gebucht); Stickstoffbilanz geschlossen",
		absf(float(e.book["n_mineral"]) - min_n) < 1e-12 and absf((float(t1["soil_n"]) - float(t0["soil_n"])) - (min_n + float(e.book["n_dep"]) - float(e.book["n_leach"]))) < 1e-12 and absf(float(bal["n_err"])) < 1e-14 and float(e.book["n_dep"]) > 0.0 and float(e.book["n_leach"]) > 0.0,
		"mineralisiert %s, Eintrag %s, Auswaschung %s" % [str(e.book["n_mineral"]), str(e.book["n_dep"]), str(e.book["n_leach"])])
	var ec := _model({"soil_c": float(dc["t_stop_c"]) - 1.0, "moist": 1.0})
	_hours(ec, {}, led, 24 * 4)
	var ed := _model({"soil_c": 15.0, "moist": 0.0})
	_hours(ed, {}, led, 24 * 4)
	var ew := _model({"soil_c": 15.0, "moist": 1.0})
	_hours(ew, {}, led, 24 * 4)
	var ewa := _model({"soil_c": 25.0, "moist": 1.0})
	_hours(ewa, {}, led, 24 * 4)
	_check("M5 Zersetzung hängt an Wärme und Feuchte: gefrorener Boden (unter %.0f °C) zersetzt nichts, trockener Boden langsamer als nasser (Faktor %.2f), 25 °C doppelt so schnell wie 15 °C (Q10 = 2)" % [float(dc["t_stop_c"]), float(dc["moist_min"])],
		float(ec.book["decomposed"]) == 0.0 and float(ed.book["decomposed"]) < float(ew.book["decomposed"]) and float(ewa.book["decomposed"]) > 1.9 * float(ew.book["decomposed"]),
		"kalt %s, trocken %s, nass %s, warm %s" % [str(ec.book["decomposed"]), str(ed.book["decomposed"]), str(ew.book["decomposed"]), str(ewa.book["decomposed"])])


# ── AP1/AP2 in der Welt: Lichtung im Jahreslauf ───

func _t05_world_cycle() -> void:
	var life := _env()
	life.sim.settings["initial_population"] = 0
	var r := life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	var bushes := 0
	var bound := 0
	for fid in ctx.foods:
		var f: FoodSource = ctx.foods[fid]
		if f.kind == "P007":
			bushes += 1
	for id in pm.eco.plants:
		var pl: Plant = pm.eco.plants[id]
		if ctx.foods.has(pl.food_id) and (ctx.foods[pl.food_id] as FoodSource).position == pl.position and (ctx.foods[pl.food_id] as FoodSource).kind == pl.species:
			bound += 1
	_check("M2/M7 „Lichtung im Jahreslauf“ (Profil Kreislauf): jeder Beerenstrauch ist ein Pflanzendatensatz, gebunden an seine Nahrungsquelle (%d Sträucher); Bodenraster %d × %d" % [bushes, pm.eco.gw, pm.eco.gh],
		r["ok"] and pm.eco.profile == "kreislauf" and bushes > 0 and pm.eco.plants.size() == bushes and bound == bushes and pm.eco.gw == int(ceil(life.map.size_m.x / 2.0)) and pm.eco.gh == int(ceil(life.map.size_m.z / 2.0)), "Pflanzen %d, gebunden %d" % [pm.eco.plants.size(), bound])
	_run(life, 4.0 * pm.eco.hour_s + 1.0)
	var m := pm.metrics()
	_check("A1/A4 In der Welt: Pflanzenschritte je Spielstunde, Konsistenzprüfung ohne Befund (Trockenmasse, Stickstoff, Nahrungsbilanz)",
		pm.eco.steps >= 4 and life.audit().is_empty() and absf(ctx.ledger.balance_error(ctx)) < 1e-9, "Schritte %d, %s, %s" % [pm.eco.steps, str(life.audit()), str(m)])
	# Speichern und Laden in der Welt, dann gleich weiter
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_oeko_welt.json"
	_remove_with_backups(path)
	var sr := SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var pm2: PlantsModule = life2.modules.get_module("ecology.plants")
	_run(life, 2.0 * pm.eco.hour_s)
	_run(life2, 2.0 * pm.eco.hour_s)
	var d := TestTechnology.first_diff(JSON.parse_string(JSON.stringify(pm.save_section(), "", false, true)), JSON.parse_string(JSON.stringify(pm2.save_section(), "", false, true)), "ecology.plants")
	var d2 := TestTechnology.first_diff(TestWorldLarge._n(SaveManager.snapshot(life).get("foods")), TestWorldLarge._n(SaveManager.snapshot(life2).get("foods")), "foods")
	_check("A7 Speichern und Laden mitten im Wachstum (Welt): der geladene Spielstand rechnet zwei Spielstunden genau so weiter wie das Original (Pflanzen, Boden, Buchungen, Nahrungsquellen)",
		sr.get("ok", false) and lr.get("ok", false) and pm2.eco.profile == "kreislauf" and d == "" and d2 == "", "%s %s %s %s" % [str(sr.get("message", "")), str(lr.get("message", "")), d, d2])
	_remove_with_backups(path)
	# Spielstand Alpha 1.4 einer Kreislauf-Karte: ohne Abschnitt → Profil statisch (E1)
	var p14 := "user://saves/_test_oeko_14.json"
	_remove_with_backups(p14)
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://tests/fixtures/save_v6_alpha14_insel.json"), ProjectSettings.globalize_path(p14))
	var life3 := _env()
	var r3 := SaveManager.load_into(life3, p14)
	var pm3: PlantsModule = life3.modules.get_module("ecology.plants")
	_run(life3, 30.0)
	_check("E1 Spielstand Alpha 1.4 der Insel (Kreislauf-Karte, ohne Ökosystem-Abschnitt) lädt im Profil statisch und läuft so weiter, wie er gespeichert wurde (keine Pflanzendatensätze, keine Nahrung wächst)",
		r3.get("ok", false) and pm3.eco.profile == "statisch" and pm3.eco.plants.is_empty() and life3.ctx.ledger.grown_kg == 0.0 and life3.audit().is_empty(), str(r3.get("message", "")))
	_remove_with_backups(p14)
