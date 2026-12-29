class_name TestEcology
extends RefCounted
## Abnahmetests Alpha 1.5 – Ökosystem I: Pflanzen und Pilze (Plan und Aufgabenliste: docs/plan_alpha_1_5.md).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.4 (Format 6, vor jeder Codeänderung von 1.5 erzeugt) bleiben ladbar.
## AP1: Ressourcenmodell (Profile, Bodenraster, Artentabelle, Buchung). AP2: Beerenstrauch vollständig. AP4: Zersetzung.
## AP3: Pilze (Myzel lebt von Streu, Fruchtkörper als Nahrungsquelle). AP5: Vermehrung (Samenbank, Keimung, Ausläufer, Sporen).
## AP6: Konkurrenz und Dichte (Licht in der Zelle, Krone des Lebensbaums, Bodenstickstoff, Platz), Verarmung bei Übernutzung.
## AP7: weitere Arten (Gras, Kräuter, Himbeerstrauch), Übersicht „importiert / darstellbar / spielbar“.
## AP8: Wirkstoffe (Heilkraut heilt, Giftpflanze schadet, Pilz rot teils giftig) und Lernen daraus.
## AP9: verteilte Schritte (Abschnitte je Stunde) und Fernsimulation (fern alle 6 Stunden ein Schritt).
## AP10: Oberfläche – Ökosystem-Übersicht, Pflanzeninspektor, sichtbare Stufen und Phasen (Pflanzenansicht).
## AP11: Sandbox-Modus – nur ausdrücklich, sichtbar (Ereignis, Übersicht, Liste der Eingriffe), gebucht und protokolliert.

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
	for f in [_t01_fixtures_alpha14, _t02_resource_model, _t03_berry_bush, _t04_decomposition, _t05_world_cycle, _t06_fungi, _t07_reproduction, _t08_competition, _t09_species, _t10_effects, _t11_far, _t12_ui, _t13_sandbox, _t14_shrub_years]:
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
	life.sim.settings["fixed_population"] = true      # Alpha 1.6 (D21): diese Prüfungen gelten ausdrücklich für 50 Wesen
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
func _model(o: Dictionary = {}, size_m: float = 8.0, cfg: Dictionary = {}) -> EcologySystem:
	var e := EcologySystem.new()
	e.setup(cfg if not cfg.is_empty() else EcologySystem.load_config(), EcologySystem.CYCLE, size_m, size_m, 25.0, 365.0 / 32.0)
	e.rng.seed = 99
	e.env_wind = func() -> Vector2: return o.get("wind", Vector2(3.0, 0.0))
	for sid in (cfg if not cfg.is_empty() else e.p).get("species", {}):
		e.species(str(sid), db.get_def("plants", str(sid)))
	for fid in ["N001", "N002", "N004", "N005"]:
		e.set_food_water(fid, float(db.get_def("food", fid).get("water_content", 0.0)))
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
	return float(e.done_slot) * e.slot_seconds()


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


## Rechnet `hours` Spielstunden weiter (Abschnitte im festen Raster; Beginn bei Abschnitt 0).
func _hours(e: EcologySystem, foods: Dictionary, ledger: ResourceLedger, hours: int) -> void:
	if e.done_slot < 0:
		e.done_slot = 0
		e._update_near()
	var target := e.done_slot + hours * e.slots_per_h
	e.run_due((float(target) + 0.001) * e.slot_seconds(), foods, ledger)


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
	var c0 := EcologySystem.load_config()
	c0["soil"]["n_deposition_kg_m2_y"] = 0.0          # kein Eintrag aus der Luft, keine Streu: der Boden bleibt ohne Stickstoff
	var e4 := _model({"air_c": 20.0, "season": 1, "light": 0.8}, 8.0, c0)
	var b4 := _bush(e4, 0.2, 1)
	var p4: Plant = b4[0]
	e4.soil_n.fill(0.0)
	e4.litter.fill(0.0)
	e4.litter_n.fill(0.0)
	var led4 := ResourceLedger.new()
	var w0 := p4.wood + p4.root + p4.leaf
	_hours(e4, b4[2], led4, 24 * 2)
	_check("A1 Ohne Bodenstickstoff kein Zuwachs: Blätter, Holz und Wurzel wachsen nicht, Frucht kaum (unter 1 g; nur aus dem Stickstoff des eigenen zersetzten Laubs); gebunden wird fast nur die Erhaltung",
		p4.wood + p4.root + p4.leaf <= w0 + 1e-12 and led4.grown_kg < 0.001 and float(e4.book["n_uptake"]) <= float(e4.book["n_mineral"]) + 1e-15 and float(e4.book["fixed"]) > 0.0,
		"Gewebe %.5f → %.5f, gebunden %s, Frucht %s, aufgenommen %s, mineralisiert %s" % [w0, p4.wood + p4.root + p4.leaf, str(e4.book["fixed"]), str(led4.grown_kg), str(e4.book["n_uptake"]), str(e4.book["n_mineral"])])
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
	var shrooms := 0
	for fid in ctx.foods:
		var f: FoodSource = ctx.foods[fid]
		if f.kind == "P007":
			bushes += 1
		elif f.kind == "P009" or f.kind == "P010":
			shrooms += 1
		elif f.kind == "P008":
			bushes += 1
	for id in pm.eco.plants:
		var pl: Plant = pm.eco.plants[id]
		if ctx.foods.has(pl.food_id) and (ctx.foods[pl.food_id] as FoodSource).position == pl.position and (ctx.foods[pl.food_id] as FoodSource).kind == pl.species:
			bound += 1
	var spots := life._plants_from_objects().size()
	var food_bound := {}
	var food_species_ok := true
	for id in pm.eco.plants:
		var pl2: Plant = pm.eco.plants[id]
		if pl2.food_id != 0:
			food_bound[pl2.food_id] = int(food_bound.get(pl2.food_id, 0)) + 1
		elif str(pm.eco.species(pl2.species).get("food_id", "")) != "" and float(pm.eco.species(pl2.species).get("fruit_max_kg_dm", 0.0)) > 0.0:
			food_species_ok = false
	var all_foods_once := food_bound.size() == ctx.foods.size()
	for fid in food_bound:
		if int(food_bound[fid]) != 1:
			all_foods_once = false
	_check("M2/M7 „Lichtung im Jahreslauf“ (Profil Kreislauf): jeder Standort des Generators ist ein Datensatz seiner Art (%d), jede Nahrungsquelle gehört genau einer Pflanze bzw. einem Pilz (%d Sträucher, %d Pilze, %d Kräuter mit Ernteteil); Bodenraster %d × %d" % [spots, bushes, shrooms, ctx.foods.size() - bushes - shrooms, pm.eco.gw, pm.eco.gh],
		r["ok"] and pm.eco.profile == "kreislauf" and bushes > 0 and shrooms > 0 and _spot_plants(life, pm) == spots and all_foods_once and food_species_ok and bound == ctx.foods.size()
		and pm.eco.gw == int(ceil(life.map.size_m.x / 2.0)) and pm.eco.gh == int(ceil(life.map.size_m.z / 2.0)), "Pflanzen %d, gebunden %d, Quellen %d" % [pm.eco.plants.size(), bound, ctx.foods.size()])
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
	# Zahlen im Spielstand laufen über JSON: Godot liest 17-stellige Zahlen nicht immer bitgenau zurück (letzte
	# Stelle). Verglichen wird deshalb bis auf Rundung (relativ 1e-12, wie Wasserkreislauf und Gelände); Raster als Zahlenfelder.
	var d := _diff_close(pm.save_section(), pm2.save_section(), "ecology.plants")
	var d2 := _diff_close(TestWorldLarge._n(SaveManager.snapshot(life).get("foods")), TestWorldLarge._n(SaveManager.snapshot(life2).get("foods")), "foods")
	_check("A7 Speichern und Laden mitten im Wachstum (Welt): der geladene Spielstand rechnet zwei Spielstunden so weiter wie das Original – Pflanzen, Pilze, Boden, Buchungen, Nahrungsquellen gleich bis auf Rundung (relativ 1e-12)",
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


## Ein Pilz mit Nahrungsquelle (Fruchtkörper, Frischmasse kg) in der Mitte der Modellkarte.
func _fungus(e: EcologySystem, fruit_kg: float, sid: String = "P010") -> Array:
	var f := FoodSource.new()
	f.id = 910001 + e.plants.size()
	f.kind = sid
	f.food_id = "N002"
	f.position = Vector3(5.0, 1.0, 5.0)
	f.initial_kg = fruit_kg
	f.amount_kg = fruit_kg
	var rng := RandomNumberGenerator.new()
	rng.seed = 815
	var pl := e.add_plant(sid, f.position, Vector2i(10, 10), rng, f)
	return [pl, f, {f.id: f}]


# ── AP3 / M5, A2: Pilze ────────────────────────────

func _t06_fungi() -> void:
	var cfg := EcologySystem.load_config()
	var e := _model({"air_c": 14.0, "moist": 0.8, "season": 2}, 12.0)
	var b := _fungus(e, 0.0)
	var pl: Plant = b[0]
	var f: FoodSource = b[1]
	var foods: Dictionary = b[2]
	var led := ResourceLedger.new()
	e.begin_balance(foods)
	var m0 := pl.root
	var lit0 := float(e.totals(foods)["litter_dm"])
	_hours(e, foods, led, 24 * 3)
	var bal := e.balance(foods)
	var sp := e.species("P010")
	_check("M5/E6 Pilz auf Streu (Herbst, 14 °C, feuchter Boden): das Myzel wächst aus der Streu seiner Umgebung (3 × 3 Zellen), bildet Fruchtkörper (= Nahrungsquelle), nichts wird aus der Luft gebunden; Anteil %.0f %% der aufgenommenen Streu wird Pilzmasse, der Rest veratmet" % [100.0 * float(sp["cue"])],
		pl.root > m0 and f.amount_kg > 0.0 and led.grown_kg > 0.0 and float(e.book["fixed"]) == 0.0 and float(e.book["fungal_uptake"]) > 0.0
		and float(e.totals(foods)["litter_dm"]) < lit0 and absf(float(bal["dm_err"])) < 1e-12 and absf(float(bal["n_err"])) < 1e-14,
		"Myzel %.3f → %.3f kg, Fruchtkörper %.3f kg, Streu aufgenommen %.3f kg, Pilzatmung %.3f kg, Fehler %s / %s" % [m0, pl.root, f.amount_kg, float(e.book["fungal_uptake"]), float(e.book["respired_fungi"]), str(bal["dm_err"]), str(bal["n_err"])])
	# A2: ohne Substrat kein Pilz
	var e2 := _model({"air_c": 14.0, "moist": 0.8, "season": 2}, 12.0)
	var b2 := _fungus(e2, 0.3)
	var p2: Plant = b2[0]
	var f2: FoodSource = b2[1]
	e2.litter.fill(0.0)
	e2.litter_n.fill(0.0)
	var led2 := ResourceLedger.new()
	led2.initial_kg = f2.amount_kg
	e2.begin_balance(b2[2])
	var r2 := p2.root
	_hours(e2, b2[2], led2, 24 * 10)
	var bal2 := e2.balance(b2[2])
	_check("A2 Pilze brauchen Substrat: ohne Streu bildet das Myzel keine Fruchtkörper, die vorhandenen zerfallen, das Myzel schrumpft (nach 10 Spieltagen %.0f %%; es zehrt nur noch von eigenem abgestorbenem Myzel); Bilanzen geschlossen" % [100.0 * p2.root / r2],
		led2.grown_kg == 0.0 and f2.amount_kg < 0.3 * 0.05 and p2.root < 0.8 * r2 and absf(float(bal2["dm_err"])) < 1e-12 and absf(float(bal2["n_err"])) < 1e-14,
		"Myzel %.4f → %.4f kg, Fruchtkörper %s kg" % [r2, p2.root, str(f2.amount_kg)])
	var e2b := _model({"air_c": 14.0, "moist": 0.8, "season": 2}, 12.0)
	var b2b := _fungus(e2b, 0.0)
	var p2b: Plant = b2b[0]
	e2b.litter.fill(0.0)
	e2b.litter_n.fill(0.0)
	p2b.root = 0.012
	var led2b := ResourceLedger.new()
	e2b.begin_balance(b2b[2])
	var days := 0
	while p2b.alive() and days < 40:
		_hours(e2b, b2b[2], led2b, 24)
		days += 1
	var bal2b := e2b.balance(b2b[2])
	_check("A2 Ein kleines Myzel ohne Streu verhungert (nach %d Spieltagen; Ursache genannt), seine Masse wird Streu; Bilanz geschlossen" % days,
		not p2b.alive() and p2b.cause.begins_with("Myzel verhungert") and absf(float(bal2b["dm_err"])) < 1e-12, "%s %s" % [p2b.stage, p2b.cause])
	# Feuchte: Myzel wächst, aber Fruchtkörper erst ab fruit_min_moist; Kälte: Ruhe
	var e3 := _model({"air_c": 14.0, "moist": 0.38, "season": 2}, 12.0)
	var b3 := _fungus(e3, 0.0)
	var p3: Plant = b3[0]
	var m3 := p3.root
	_hours(e3, b3[2], ResourceLedger.new(), 24 * 2)
	var e4 := _model({"air_c": -3.0, "moist": 0.8, "season": 3}, 12.0)
	var b4 := _fungus(e4, 0.0)
	var p4: Plant = b4[0]
	_hours(e4, b4[2], ResourceLedger.new(), 24 * 2)
	_check("A2 Fruchtkörper nur bei genug Feuchte (ab %.2f des Bodenspeichers): bei 0,38 wächst das Myzel, trägt aber nicht; bei Frost ruht der Pilz (keine Aufnahme)" % float(cfg["forms"]["pilz"]["fruit_min_moist"]),
		p3.root > m3 and (b3[1] as FoodSource).amount_kg == 0.0 and float(e4.book["fungal_uptake"]) == 0.0 and p4.dormant and p4.phase == "ruhe",
		"Myzel %.3f → %.3f, Fruchtkörper %s; Frost: Aufnahme %s" % [m3, p3.root, str((b3[1] as FoodSource).amount_kg), str(e4.book["fungal_uptake"])])
	# Pilz rot trägt im Frühling nicht (Art überschreibt die Jahreszeiten der Form)
	var e5 := _model({"air_c": 14.0, "moist": 0.8, "season": 0}, 12.0)
	var b5 := _fungus(e5, 0.0, "P009")
	var b6 := _fungus(e5, 0.0, "P010")
	var both := {}
	both.merge(b5[2])
	both.merge(b6[2])
	_hours(e5, both, ResourceLedger.new(), 24 * 2)
	_check("M2 Zweite Pilzart: Pilz rot (P009) trägt im Frühling nicht, Pilz braun (P010) schon (Artentabelle überschreibt die Form)",
		(b5[1] as FoodSource).amount_kg == 0.0 and (b6[1] as FoodSource).amount_kg > 0.0, "rot %s, braun %s" % [str((b5[1] as FoodSource).amount_kg), str((b6[1] as FoodSource).amount_kg)])
	# Ernte am Pilz wie am Strauch
	var e7 := _model({"air_c": 14.0, "moist": 0.8, "season": 2}, 12.0)
	var b7 := _fungus(e7, 0.4)
	var f7: FoodSource = b7[1]
	var led7 := ResourceLedger.new()
	led7.initial_kg = f7.amount_kg
	e7.begin_balance(b7[2])
	f7.reserved[5] = 0.1
	led7.taken_from_sources_kg += f7.take_reserved(5, 0.1)
	f7.reserved.clear()
	_hours(e7, b7[2], led7, 24)
	var bal7 := e7.balance(b7[2])
	var food_err := (led7.initial_kg + led7.grown_kg) - (f7.amount_kg + led7.taken_from_sources_kg + led7.to_litter_kg)
	_check("A3/M7 Ernte am Pilz: 0,1 kg Fruchtkörper genommen → als Ernte gebucht, Nahrungsbilanz und Trockenmassenbilanz geschlossen",
		absf(float(e7.book["harvested_dm"]) - 0.1 / e7.fresh_per_dm(e7.species("P010"))) < 1e-12 and absf(food_err) < 1e-12 and absf(float(bal7["dm_err"])) < 1e-12, "%s %s" % [str(food_err), str(bal7["dm_err"])])


## Erster Unterschied zweier Zustände bis auf Rundung ("" = gleich). Zahlen relativ 1e-12 (mindestens absolut 1e-12),
## Schlüssel auf „_b64“ als Float64-Felder; alles andere genau.
func _diff_close(a, b, path: String) -> String:
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		var ka: Array = a.keys()
		var kb: Array = b.keys()
		ka.sort()
		kb.sort()
		if ka != kb:
			return "%s: Schlüssel %s ≠ %s" % [path, str(ka), str(kb)]
		for k in ka:
			var d := ""
			if str(k).ends_with("_b64") and typeof(a[k]) == TYPE_STRING and (Marshalls.base64_to_raw(str(a[k])).size() % 8 != 0 or Marshalls.base64_to_raw(str(b[k])).size() % 8 != 0):
				# Bytefelder (z. B. eco_near_b64, ein Bitfeld) sind keine Float64-Felder: genau vergleichen
				if str(a[k]) != str(b[k]):
					d = "%s.%s: Bytefeld verschieden" % [path, str(k)]
			elif str(k).ends_with("_b64") and typeof(a[k]) == TYPE_STRING:
				var fa := Marshalls.base64_to_raw(str(a[k])).to_float64_array()
				var fb := Marshalls.base64_to_raw(str(b[k])).to_float64_array()
				if fa.size() != fb.size():
					d = "%s.%s: Länge %d ≠ %d" % [path, str(k), fa.size(), fb.size()]
				for i in fa.size():
					if d == "" and absf(fa[i] - fb[i]) > 1e-12 * maxf(1.0, absf(fb[i])):
						d = "%s.%s[%d]: %s ≠ %s" % [path, str(k), i, str(fa[i]), str(fb[i])]
			else:
				d = _diff_close(a[k], b[k], "%s.%s" % [path, str(k)])
			if d != "":
				return d
		return ""
	if typeof(a) == TYPE_ARRAY and typeof(b) == TYPE_ARRAY:
		if a.size() != b.size():
			return "%s: Länge %d ≠ %d" % [path, a.size(), b.size()]
		for i in a.size():
			var d2 := _diff_close(a[i], b[i], "%s[%d]" % [path, i])
			if d2 != "":
				return d2
		return ""
	if typeof(a) in [TYPE_FLOAT, TYPE_INT] and typeof(b) in [TYPE_FLOAT, TYPE_INT]:
		return "" if absf(float(a) - float(b)) <= 1e-12 * maxf(1.0, absf(float(b))) else "%s: %s ≠ %s" % [path, str(a), str(b)]
	return "" if a == b else "%s: %s ≠ %s" % [path, str(a), str(b)]


# ── AP5 / M4: Vermehrung ───────────────────────────

func _t07_reproduction() -> void:
	var cfg := EcologySystem.load_config()
	var sdc: Dictionary = cfg["forms"]["strauch"]["seed"]
	# Samen aus abfallender Frucht
	var e := _model({"air_c": 20.0, "season": 2, "light": 0.0}, 12.0)
	var b := _bush(e, 0.6, 2)
	var pl: Plant = b[0]
	var f: FoodSource = b[1]
	var foods: Dictionary = b[2]
	var led := ResourceLedger.new()
	led.initial_kg = f.amount_kg
	e.begin_balance(foods)
	_hours(e, foods, led, 24)
	var dropped_dm := led.to_litter_kg / e.fresh_per_dm(e.species("P007"))
	var t := e.totals(foods)
	var own := float(e.seeds.get(pl.cell, {}).get("P007", 0.0))
	var nb := e._forage_cells(pl.cell, 1)
	var bal := e.balance(foods)
	var made := float(t["seeds_dm"]) + float(e.book["seed_lost_dm"])
	_check("M4 Samen sind reale Masse: %.0f %% der abfallenden Frucht werden Samen (%.4f kg von %.4f kg Trockenmasse; davon %.5f kg schon nicht mehr keimfähig), %.0f %% bleiben unter dem Strauch, der Rest fällt in die %d Nachbarzellen; Bilanzen geschlossen" % [100.0 * float(sdc["frac_of_fruit"]), made, dropped_dm, float(e.book["seed_lost_dm"]), 100.0 * float(sdc["disperse"]["stay"]), nb.size() - 1],
		absf(made - dropped_dm * float(sdc["frac_of_fruit"])) < 1e-12 and absf(float(e.book["seed_dm"]) - made) < 1e-12 and absf(own / float(t["seeds_dm"]) - float(sdc["disperse"]["stay"])) < 0.01
		and e.seeds.size() == nb.size() and absf(float(bal["dm_err"])) < 1e-12 and absf(float(bal["n_err"])) < 1e-14,
		"Samen %s, unter dem Strauch %s, Zellen %d, Fehler %s / %s" % [str(t["seeds_dm"]), str(own), e.seeds.size(), str(bal["dm_err"]), str(bal["n_err"])])
	# Keimung: Jahreszeit, Wärme, Feuchte, Platz
	var res := {}
	for case in [["Frühling, warm, feucht", {"air_c": 15.0, "moist": 0.7, "season": 0}], ["Winter", {"air_c": 15.0, "moist": 0.7, "season": 3}],
			["zu kalt", {"air_c": 5.0, "moist": 0.7, "season": 0}], ["zu trocken", {"air_c": 15.0, "moist": 0.2, "season": 0}]]:
		var eg := _model(case[1], 12.0)
		eg.begin_balance({})
		for c in [7, 8, 9]:
			eg._bank_add(c, "P007", 0.2)           # je 100 Samen
		var bb := _bush(eg, 0.0, 0)                 # ein Strauch steht schon in Zelle 9? (Position 3/3 → Zelle 7)
		eg.begin_balance(bb[2])
		_hours(eg, bb[2], ResourceLedger.new(), 24 * 4)
		var seedl := 0
		var per_cell := {}
		for id in eg.plants:
			var p2: Plant = eg.plants[id]
			if p2.stage == "keimling" or (p2.age_d < 60.0 and p2.id != (bb[0] as Plant).id):
				seedl += 1
				per_cell[p2.cell] = int(per_cell.get(p2.cell, 0)) + 1
		var bl := eg.balance(bb[2])
		res[case[0]] = [seedl, per_cell, absf(float(bl["dm_err"])) < 1e-12 and absf(float(bl["n_err"])) < 1e-14, (bb[0] as Plant).cell]
	var sp_ok: Array = res["Frühling, warm, feucht"]
	var space := float(cfg["forms"]["strauch"]["space_m2"])
	var cap_free := int(floor(4.0 / space))
	var cap_bush := int(floor((4.0 - space) / space))
	var dens_ok := true
	for c in (sp_ok[1] as Dictionary):
		if int(sp_ok[1][c]) > (cap_bush if int(c) == int(sp_ok[3]) else cap_free):
			dens_ok = false
	_check("M4/M6 Keimung: im warmen, feuchten Frühling keimen Samen zu Keimlingen – nur so viele, wie ausgewachsen Platz haben (%.1f m² je Strauch: %d in einer leeren Rasterzelle, %d neben dem stehenden Strauch); im Winter, bei Kälte (unter %.0f °C) und bei Trockenheit (unter %.2f) keimt nichts; Bilanzen geschlossen" % [space, cap_free, cap_bush, float(sdc["germ_t_min_c"]), float(sdc["germ_moist"])],
		int(sp_ok[0]) >= 1 and dens_ok and int(res["Winter"][0]) == 0 and int(res["zu kalt"][0]) == 0 and int(res["zu trocken"][0]) == 0
		and bool(sp_ok[2]) and bool(res["Winter"][2]), str(res))
	# Verlust der Keimfähigkeit
	var el := _model({"air_c": 15.0, "moist": 0.7, "season": 3}, 12.0)
	el._bank_add(3, "P007", 0.1)
	el.begin_balance({})
	_hours(el, {}, ResourceLedger.new(), 24 * 32)
	var left := float(el.totals({})["seeds_dm"])
	var want := 0.1 * exp(-float(sdc["loss_per_y"]) * 1.0)
	var bll := el.balance({})
	_check("M4 Samen verlieren Keimfähigkeit: nach einem Spieljahr ohne Keimung bleibt e^(−%.1f) der Samenmasse (%.4f kg von 0,1 kg), der Rest wird Streu; Bilanz geschlossen" % [float(sdc["loss_per_y"]), left],
		absf(left - want) < 1e-9 and absf(float(el.book["seed_lost_dm"]) - (0.1 - left)) < 1e-12 and absf(float(bll["dm_err"])) < 1e-12, "%s / Soll %s" % [str(left), str(want)])
	# Keimling wächst
	var ek := _model({"air_c": 20.0, "moist": 0.7, "season": 1, "light": 0.9}, 12.0)
	var k := ek._new_plant("P007", ek.species("P007"), Vector3(5, 0, 5), ek.cell_of(Vector3(5, 0, 5)), 0.002, "keimling")
	ek.begin_balance({})
	_hours(ek, {}, ResourceLedger.new(), 24 * 6)
	var blk := ek.balance({})
	_check("M4 Ein Keimling wächst aus Samenmasse (2 g) mit Licht, Wasser und Bodenstickstoff: nach 6 Spieltagen Sommer %.1f g lebende Masse, Stufe %s; Bilanz geschlossen" % [1000.0 * k.living_dm(), k.state_label()],
		k.alive() and k.living_dm() > 0.004 and absf(float(blk["dm_err"])) < 1e-12, "%.5f kg, Blätter %.5f, Holz %.5f" % [k.living_dm(), k.leaf, k.wood])
	# Ausläufer (Mechanismus; der Beerenstrauch hat keine – Art mit Ausläufern über eine geänderte Tabelle)
	var cr := cfg.duplicate(true)
	cr["forms"]["strauch"]["runner"] = {"per_bioday": 0.2, "kg": 0.02, "seasons": {"Frühling": 1.0, "Sommer": 1.0, "Herbst": 0.0, "Winter": 0.0}}
	var er := _model({"air_c": 18.0, "moist": 0.7, "season": 1, "light": 0.6}, 12.0, cr)
	var br := _bush(er, 0.1, 1)
	var pr: Plant = br[0]
	er.begin_balance(br[2])
	_hours(er, br[2], ResourceLedger.new(), 24 * 2)
	var kids: Array = []
	for id in er.plants:
		if id != pr.id:
			kids.append(er.plants[id])
	var blr := er.balance(br[2])
	var kid_ok := not kids.is_empty() and (kids[0] as Plant).cell != pr.cell and (kids[0] as Plant).stage == "jung"
	_check("M4 Ausläufer: eine reife Pflanze mit Ausläufern setzt aus ihrer Reserve Tochterpflanzen (je 20 g) in freie Nachbarzellen (%d nach 2 Spieltagen); Masse und Stickstoff gehen von der Mutter über, Bilanzen geschlossen" % kids.size(),
		kid_ok and float(er.book["runners"]) == float(kids.size()) and absf(float(blr["dm_err"])) < 1e-12 and absf(float(blr["n_err"])) < 1e-14, "Kinder %d, Fehler %s" % [kids.size(), str(blr["dm_err"])])
	# Sporen mit dem Wind; neues Myzel
	var es := _model({"air_c": 14.0, "moist": 0.8, "season": 2, "wind": Vector2(4.0, 0.0)}, 60.0)
	var bs := _fungus(es, 0.8)
	var fs: Plant = bs[0]
	var led_s := ResourceLedger.new()
	led_s.initial_kg = 0.8
	es.begin_balance(bs[2])
	_hours(es, bs[2], led_s, 24 * 3)
	var east := 0.0
	var west := 0.0
	for c in es.seeds:
		var kgx := float((es.seeds[c] as Dictionary).get("P010", 0.0))
		if float(int(c) % es.gw) * es.grid_m > fs.position.x:
			east += kgx
		else:
			west += kgx
	var bls := es.balance(bs[2])
	_check("M4 Sporen: zerfallende Fruchtkörper geben Sporen ab, der Wind (nach Osten) trägt sie in seine Richtung (%.4f kg östlich, %.4f kg westlich); was die Karte verlässt, ist als Ausfuhr gebucht (%.4f kg); Bilanzen geschlossen" % [east, west, float(es.book["exported_dm"])],
		east > 0.0 and east > 3.0 * west and absf(float(bls["dm_err"])) < 1e-13 * float(bls["dm"]) and absf(float(bls["n_err"])) < 1e-13 * float(bls["n"]), "Fehler %s / %s" % [str(bls["dm_err"]), str(bls["n_err"])])
	var en := _model({"air_c": 14.0, "moist": 0.8, "season": 2}, 20.0)
	var bn := _fungus(en, 0.0)
	var c_far := en.cell_of(Vector3(15.0, 0, 15.0))
	var c_near := en.cell_of(Vector3(7.0, 0, 5.0))
	en._bank_add(c_far, "P010", 0.05)
	en._bank_add(c_near, "P010", 0.05)
	en.begin_balance(bn[2])
	_hours(en, bn[2], ResourceLedger.new(), 24 * 4)
	var new_far := 0
	var new_near := 0
	for id in en.plants:
		var q: Plant = en.plants[id]
		if q.id == (bn[0] as Plant).id:
			continue
		if q.cell == c_far:
			new_far += 1
		elif q.cell == c_near:
			new_near += 1
	_check("M4 Neues Myzel aus Sporen: wo genug Streu liegt, der Boden feucht ist und kein Pilz in der Nähe wächst, entsteht ein Pilz; neben einem bestehenden Pilz (Nachbarzelle) nicht",
		new_far == 1 and new_near == 0, "weit %d, nah %d" % [new_far, new_near])
	# Speichern und Laden mit Samenbank und Zufallsstrom
	var e8 := _model({"air_c": 14.0, "moist": 0.8, "season": 2, "wind": Vector2(2.0, 1.0)}, 40.0)
	var b8 := _fungus(e8, 0.6)
	var foods8: Dictionary = b8[2]
	var led8 := ResourceLedger.new()
	e8.begin_balance(foods8)
	_hours(e8, foods8, led8, 24 * 2 + 5)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(e8.to_dict(), "", false, true))
	var f8c := FoodSource.from_dict(JSON.parse_string(JSON.stringify((b8[1] as FoodSource).to_dict(), "", false, true)))
	var foods8c := {f8c.id: f8c}
	var e8c := _model({"air_c": 14.0, "moist": 0.8, "season": 2, "wind": Vector2(2.0, 1.0)}, 40.0)
	var errs := e8c.from_dict(saved)
	_hours(e8, foods8, led8, 24 * 3)
	_hours(e8c, foods8c, ResourceLedger.from_dict(led8.to_dict()), 24 * 3)
	var d := _diff_close(e8.to_dict(), e8c.to_dict(), "eco")
	_check("A7 Speichern und Laden mit Samenbank und Zufallsstrom (Sporen, Keimung): rechnet gleich weiter (bis auf Rundung)", errs.is_empty() and d == "" and e8.seeds.size() > 0, "%s %s" % [str(errs), d])
	# Nahrungsquelle für eine neue Pflanze (Modul): Menge 0, Bilanz unverändert
	var life := _env()
	life.sim.settings["initial_population"] = 0
	life.new_game(12345, "lichtung_jahreslauf")
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	var np := pm.eco._new_plant("P007", pm.eco.species("P007"), Vector3(10, 8, 10), pm.eco.cell_of(Vector3(10, 8, 10)), 0.5, "reif")
	pm.eco.begin_balance(life.ctx.foods)     # Testpflanze ohne Herkunft: Anfangsbestand neu festhalten (noch kein Schritt gerechnet)
	var nfoods := life.ctx.foods.size()
	var bal0 := life.ctx.ledger.balance_error(life.ctx)
	var nf := pm.eco._make_food(np, life.ctx.foods)
	_check("M4/M7 Eine neue Pflanze bekommt ihre Nahrungsquelle, sobald sie zum ersten Mal Frucht bildet: neue FoodSource (eigene ID, Menge 0) an ihrer Stelle, Nahrungsbilanz unverändert",
		nf != null and life.ctx.foods.size() == nfoods + 1 and nf.amount_kg == 0.0 and np.food_id == nf.id and nf.position == np.position and absf(life.ctx.ledger.balance_error(life.ctx) - bal0) < 1e-12 and life.audit().is_empty(),
		str(life.audit()))


# ── AP6 / M6, A6: Konkurrenz, Dichte, Verarmung ────

func _t08_competition() -> void:
	var cfg := EcologySystem.load_config()
	# Licht: Keimling unter einem Strauch gegen Keimling allein
	var o := {"air_c": 20.0, "moist": 0.7, "season": 1, "light": 0.8}
	var e := _model(o, 12.0)
	var b := _bush(e, 0.0, 1)
	var bush: Plant = b[0]
	var k_under := e._new_plant("P007", e.species("P007"), bush.position + Vector3(0.3, 0, 0.3), bush.cell, 0.002, "keimling")
	var k_alone := e._new_plant("P007", e.species("P007"), Vector3(9.0, 0, 9.0), e.cell_of(Vector3(9.0, 0, 9.0)), 0.002, "keimling")
	var sh := e._canopy_shade()
	e.begin_balance(b[2])
	_hours(e, b[2], ResourceLedger.new(), 24 * 4)
	var bl := e.balance(b[2])
	_check("M6 Lichtkonkurrenz: ein Keimling unter einem Strauch derselben Rasterzelle bekommt nur e^(−k·Blattflächenindex) des Lichts (%.0f %%) und wächst in 4 Spieltagen weniger (%.1f g) als ein Keimling allein (%.1f g); der Strauch selbst ist unbeschattet; Bilanz geschlossen" % [100.0 * float(sh.get(k_under.id, 1.0)), 1000.0 * k_under.living_dm(), 1000.0 * k_alone.living_dm()],
		float(sh.get(k_under.id, 1.0)) < 0.9 and not sh.has(bush.id) and not sh.has(k_alone.id) and k_under.living_dm() < 0.8 * k_alone.living_dm() and absf(float(bl["dm_err"])) < 1e-12,
		"Schatten %s" % str(sh))
	# Krone des Lebensbaums
	var e2 := _model(o, 12.0)
	var b2 := _bush(e2, 0.0, 1)
	var e3 := _model(o, 12.0)
	e3.env_shade = func(_pos: Vector3) -> float: return 0.35
	var b3 := _bush(e3, 0.0, 1)
	_hours(e2, b2[2], ResourceLedger.new(), 24 * 2)
	_hours(e3, b3[2], ResourceLedger.new(), 24 * 2)
	_check("M6 Unter der Krone des Lebensbaums (Lichtanteil 0,35) bindet ein Strauch weniger Kohlenstoff als im Freien (%.4f kg zu %.4f kg)" % [float(e3.book["fixed"]), float(e2.book["fixed"])],
		float(e3.book["fixed"]) < 0.6 * float(e2.book["fixed"]) and float(e3.book["fixed"]) > 0.0, "")
	# Bodenstickstoff: die größere Wurzel zuerst – die junge Pflanze bekommt neben dem Strauch weniger als allein
	var e4 := _model(o, 12.0)
	var b4 := _bush(e4, 0.0, 1)
	var big: Plant = b4[0]
	var small := e4._new_plant("P007", e4.species("P007"), big.position + Vector3(0.2, 0, -0.2), big.cell, 0.05, "jung")
	e4.soil_n[big.cell] = 0.002
	var ord := e4._step_order()
	var e5 := _model(o, 12.0)
	var alone := e5._new_plant("P007", e5.species("P007"), big.position + Vector3(0.2, 0, -0.2), big.cell, 0.05, "jung")
	e5.soil_n[big.cell] = 0.002
	var g0 := small.leaf + small.wood + small.root
	_hours(e4, b4[2], ResourceLedger.new(), 24 * 4)
	_hours(e5, {}, ResourceLedger.new(), 24 * 4)
	var g_small := small.leaf + small.wood + small.root - g0
	var g_alone := alone.leaf + alone.wood + alone.root - g0
	_check("M6 Konkurrenz um Bodenstickstoff: in einer Rasterzelle erschließt die größere Wurzel den knappen Vorrat zuerst (Reihenfolge nach Wurzelmasse); der Strauch zehrt ihn auf; eine junge Pflanze baut in 4 Spieltagen neben dem Strauch weniger Gewebe auf (%.2f g) als allein (%.2f g)" % [1000.0 * g_small, 1000.0 * g_alone],
		ord.find(big.id) < ord.find(small.id) and g_small < 0.8 * g_alone and g_alone > 0.0, "")
	# A6: Übernutzung – wer alle Früchte erntet, nimmt den Sträuchern die Samen
	var counts := []
	for harvest in [false, true]:
		var eh := _model({"air_c": 18.0, "moist": 0.7, "light": 0.7}, 12.0)
		var bh := _bush(eh, 0.3, 1)
		var fh: FoodSource = bh[1]
		var ledh := ResourceLedger.new()
		eh.done_slot = int(8 * 24) * eh.slots_per_h        # Beginn: Sommer (Tag 8)
		eh.begin_balance(bh[2])
		var taken := 0.0
		for day in 24 + 6:                      # Sommer, Herbst, Winter bis in den Frühling
			_hours(eh, bh[2], ledh, 24)
			if harvest and fh.amount_kg > 0.0:
				fh.reserved[1] = fh.amount_kg
				taken += fh.take_reserved(1, fh.amount_kg)
				fh.reserved.clear()
		var seedl := 0
		for id in eh.plants:
			if (eh.plants[id] as Plant).stage == "keimling":
				seedl += 1
		counts.append([float(eh.book["seed_dm"]), seedl, taken, absf(float(eh.balance(bh[2])["dm_err"])) < 1e-12])
	_check("A6 Verarmung bei Übernutzung: wird ein Strauch täglich ganz abgeerntet (%.2f kg), bildet er kaum Samen (%.2f g statt %.2f g) und im nächsten Frühling keimt nichts (%d Keimlinge statt %d); Bilanzen geschlossen" % [float(counts[1][2]), 1000.0 * float(counts[1][0]), 1000.0 * float(counts[0][0]), int(counts[1][1]), int(counts[0][1])],
		float(counts[1][0]) < 0.1 * float(counts[0][0]) and int(counts[1][1]) == 0 and int(counts[0][1]) >= 1 and bool(counts[0][3]) and bool(counts[1][3]), str(counts))
	# E8: keine versteckte Wiederherstellung – eine ausgestorbene Fläche bleibt leer
	var ex := _model({"air_c": 15.0, "moist": 0.7}, 12.0)
	var bx := _bush(ex, 0.0, 1)
	ex.kill(bx[0], "Testeingriff", bx[2], ResourceLedger.new())
	ex.seeds.clear()
	ex.begin_balance(bx[2])
	_hours(ex, bx[2], ResourceLedger.new(), 24 * 32)
	_check("A6/E8 Keine versteckte Wiederherstellung: stirbt die Art auf einer Fläche aus und liegen keine Samen mehr dort, wächst ein ganzes Spieljahr nichts nach", ex.living_count() == 0 and float(ex.book["germinated"]) == 0.0, "lebend %d" % ex.living_count())
	# Dichte: auch bei sehr vielen Samen nicht mehr Pflanzen, als Platz haben
	var ed := _model({"air_c": 15.0, "moist": 0.7, "season": 0}, 12.0)
	for c in ed.gw * ed.gh:
		ed._bank_add(c, "P007", 1.0)
	ed.begin_balance({})
	_hours(ed, {}, ResourceLedger.new(), 24 * 8)
	var occ := ed._occupancy()
	var over := 0
	for c in ed.gw * ed.gh:
		if ed._free_area(c, occ) < -1e-9:
			over += 1
	_check("M6 Dichte: auch aus 500 Samen je Rasterzelle keimen nur so viele Sträucher, wie ausgewachsen Platz haben (%d Keimlinge auf %d Zellen, keine Zelle überbelegt)" % [ed.living_count(), ed.gw * ed.gh],
		ed.living_count() > 0 and ed.living_count() <= ed.gw * ed.gh * int(floor(4.0 / float(cfg["forms"]["strauch"]["space_m2"]))) and over == 0, "überbelegt %d" % over)


## Eine Pflanze einer beliebigen Art mit Nahrungsquelle (falls die Art einen Ernteteil hat).
func _plant_of(e: EcologySystem, sid: String, pos: Vector3, harvest_kg: float, season: int) -> Array:
	var sp := e.species(sid)
	var f: FoodSource = null
	var foods := {}
	if str(sp.get("food_id", "")) != "":
		f = FoodSource.new()
		f.id = 920001 + e.plants.size()
		f.kind = sid
		f.food_id = str(sp["food_id"])
		f.position = pos
		f.initial_kg = harvest_kg
		f.amount_kg = harvest_kg
		foods[f.id] = f
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + e.plants.size()
	var pl := e.add_plant(sid, pos, Vector2i(int(pos.x * 2.0), int(pos.z * 2.0)), rng, f, "reif", season)
	return [pl, f, foods]


# ── AP7 / M2: weitere Arten ────────────────────────

func _t09_species() -> void:
	var cfg := EcologySystem.load_config()
	var excel := db.all_of("plants")
	var ov := EcologySystem.overview(cfg, excel)
	var playable := 0
	var own := 0
	var subst := 0
	var reasons_ok := true
	var status_ok := true
	for row in ov:
		if bool(row["spielbar"]):
			playable += 1
		if str(row["darstellbar"]).begins_with("eigenes"):
			own += 1
		elif str(row["darstellbar"]) != "":
			subst += 1
		if not bool(row["spielbar"]) and (str(row["grund"]) == "" or str(row["grund"]) == "nicht in der Artentabelle"):
			reasons_ok = false
		var st := db.game_status("plants", str(row["id"]))
		if bool(row["spielbar"]) != (st == "implemented" or st == "partial"):
			status_ok = false
	_check("M2 Übersicht „importiert / darstellbar / spielbar“: alle %d Excel-Pflanzen importiert, %d spielbar, %d mit eigenem Modell und %d ersatzweise darstellbar; jede nicht spielbare Art nennt ihren Grund; Spielstatus der Definitionen passt dazu" % [ov.size(), playable, own, subst],
		ov.size() == excel.size() and ov.size() == 20 and playable == 10 and own == 5 and subst == 5 and reasons_ok and status_ok, str(ov.slice(0, 3)))
	# Kraut im Jahreslauf: Klee zieht im Winter ein und treibt aus der Reserve wieder aus; bindet Stickstoff
	var e := _model({}, 12.0)
	var b := _plant_of(e, "P012", Vector3(3, 0, 3), 0.0, 0)
	var pl: Plant = b[0]
	var f: FoodSource = b[1]
	var led := ResourceLedger.new()
	e.begin_balance(b[2])
	var rec := {}
	var worst := 0.0
	for day in 32 + 4:
		_hours(e, b[2], led, 24)
		worst = maxf(worst, absf(float(e.balance(b[2])["dm_err"])))
		if day % 8 == 6:
			rec[int(day / 8)] = {"leaf": pl.leaf, "reserve": pl.reserve, "harvest": f.amount_kg, "dormant": pl.dormant}
	var bl := e.balance(b[2])
	_check("M2/M3 Kraut im Jahreslauf (Klee): Blätter im Sommer, Ernteteil (junge Blätter, Nahrung N004) wächst, im Winter eingezogen (Winterruhe ohne Blätter), im nächsten Frühling wieder ausgetrieben; Stickstoff aus der Luft gebunden (%.2f g) und gebucht; Bilanzen geschlossen" % [1000.0 * float(e.book["n_fix"])],
		float(rec[1]["leaf"]) > 0.01 and led.grown_kg > 0.0 and bool(rec[3]["dormant"]) and float(rec[3]["leaf"]) == 0.0 and pl.leaf > 0.0 and pl.alive()
		and float(e.book["n_fix"]) > 0.0 and worst < 1e-12 * maxf(1.0, float(bl["dm"])) and absf(float(bl["n_err"])) < 1e-13 * maxf(1.0, float(bl["n"])),
		"Ende: Blätter %s, %s %s, Fehler %s / %s; %s" % [str(pl.leaf), pl.stage, pl.cause, str(worst), str(bl["n_err"]), str(rec)])
	# Stickstoffbindung: Klee wächst auf stickstofffreiem Boden, Heilkraut nicht
	var gains := {}
	for sid in ["P012", "P018"]:
		var en := _model({"air_c": 20.0, "moist": 0.7, "season": 1, "light": 0.8}, 12.0)
		var bn := _plant_of(en, sid, Vector3(3, 0, 3), 0.0, 1)
		var pn: Plant = bn[0]
		en.soil_n.fill(0.0)
		var g0 := pn.leaf + pn.root
		_hours(en, bn[2], ResourceLedger.new(), 24 * 2)
		gains[sid] = pn.leaf + pn.root + (((bn[1] as FoodSource).amount_kg) if bn[1] != null else 0.0) - g0
	_check("M2 Klee bindet Stickstoff: auf stickstofffreiem Boden wächst Klee (%.2f g), Heilkraut ohne Bindung nicht (%.2f g)" % [1000.0 * float(gains["P012"]), 1000.0 * float(gains["P018"])],
		float(gains["P012"]) > 0.0 and float(gains["P018"]) <= 1e-9, str(gains))
	# Gras: Samen mit dem Wind und Ausläufer
	var eg := _model({"air_c": 18.0, "moist": 0.7, "season": 1, "light": 0.4, "wind": Vector2(3.0, 0.0)}, 30.0)
	var bg := _plant_of(eg, "P011", Vector3(15, 0, 15), 0.0, 1)
	eg.begin_balance(bg[2])
	_hours(eg, bg[2], ResourceLedger.new(), 24 * 16)
	var blg := eg.balance(bg[2])
	_check("M2/M4 Gras: bildet Samen aus dem Zuwachs, die der Wind verträgt (%d Zellen), und Ausläufer (%d); Bilanzen geschlossen" % [eg.seeds.size(), int(eg.book["runners"])],
		eg.seeds.size() >= 2 and float(eg.book["seed_dm"]) > 0.0 and int(eg.book["runners"]) >= 1 and absf(float(blg["dm_err"])) < 1e-12 * maxf(1.0, float(blg["dm"])), "Samen %s" % str(eg.book["seed_dm"]))
	# Wurzelknolle: Knolle hält über den Winter
	var ek := _model({"air_c": 0.0, "moist": 0.7, "season": 3, "light": 0.0}, 12.0)
	var bk := _plant_of(ek, "P017", Vector3(3, 0, 3), 0.2, 3)
	var fk: FoodSource = bk[1]
	_hours(ek, bk[2], ResourceLedger.new(), 24 * 8)
	_check("M7 Wurzelknolle: die Knolle (Nahrung N005) fault im Winter nur langsam – nach einer Jahreszeit sind noch %.0f %% da (Nahrung im Winter)" % [100.0 * fk.amount_kg / 0.2],
		fk.amount_kg > 0.5 * 0.2 and fk.food_id == "N005", "%s kg" % str(fk.amount_kg))
	# Weite Landschaft: Standorte → Arten
	var life := _env()
	life.sim.settings["initial_population"] = 0
	var r := life.new_game(12345, "weite_landschaft")
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	var by := {}
	for id in pm.eco.plants:
		var q: Plant = pm.eco.plants[id]
		by[q.species] = int(by.get(q.species, 0)) + 1
	var wald_bush_ok := true
	for spot in life._plants_from_objects():
		if str(spot["kind"]) == "bush" and str(spot["spot"].get("biome", "")) == "Wald":
			var fx: FoodSource = null
			for fid in life.ctx.foods:
				if (life.ctx.foods[fid] as FoodSource).plant_seed == int(spot["spot"]["seed"]):
					fx = life.ctx.foods[fid]
			if fx == null or fx.kind != "P008" or not fx.display_name.contains("Himbeer"):
				wald_bush_ok = false
	_check("M2 Weite Landschaft: jeder Standort wird ein Datensatz seiner Art – Sträucher im Wald sind Himbeersträucher, unter den Gräsern der Wiese wachsen Klee, Heilkraut und Wurzelknolle, unter den Farnen im Wald Giftpflanzen (%s); Konsistenzprüfung ohne Befund" % str(by),
		r["ok"] and _spot_plants(life, pm) == life._plants_from_objects().size() and wald_bush_ok and int(by.get("P008", 0)) > 0 and int(by.get("P012", 0)) > 0 and int(by.get("P018", 0)) > 0
		and int(by.get("P017", 0)) > 0 and int(by.get("P019", 0)) > 0 and int(by.get("P011", 0)) > 0 and int(by.get("P013", 0)) > 0 and life.audit().is_empty() and absf(life.ctx.ledger.balance_error(life.ctx)) < 1e-9,
		str(life.audit()))
	_run(life, 3.5 * pm.eco.hour_s)
	_check("A4 Weite Landschaft mit allen Arten: drei Spielstunden, Konsistenzprüfung ohne Befund (Trockenmasse, Stickstoff, Nahrung)", pm.eco.steps >= 3 and life.audit().is_empty(), str(life.audit()))


## Neue Pflanze mit Ernteteil `kg` (frisch) neben einer Stelle – Testeingriff: Anfangsbestand der Bilanzen neu festhalten.
func _test_food_plant(life: LifeSimulation, sid: String, pos: Vector3, kg: float) -> FoodSource:
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	var sp := pm.eco.species(sid)
	var pl := pm.eco._new_plant(sid, sp, pos, pm.eco.cell_of(pos), 0.05, "reif")
	var f := pm.eco._make_food(pl, life.ctx.foods)
	f.amount_kg = kg
	pl.fruit_seen_kg = kg
	life.ctx.ledger.initial_kg += kg
	var st := pm.eco.balance(life.ctx.foods)
	pm.eco.start_dm += float(st["dm_err"])
	pm.eco.start_n += float(st["n_err"])
	return f


## Wesen isst eine Portion von der Quelle f (aufnehmen, dann essen) – bis die Handlungen fertig sind.
func _eat_from(life: LifeSimulation, cr: Creature, f: FoodSource) -> bool:
	sc.place(life, cr, f.position + Vector3(0.5, 0, 0.0))
	var r1 := life.ctx.executor.request(cr.id, "pick_up", f.id)
	if not r1["result"].ok:
		return false
	sc.run_until_idle(life, cr.id, 10.0)
	var r2 := life.ctx.executor.request(cr.id, "eat", 0)
	if not r2["result"].ok:
		return false
	sc.run_until_idle(life, cr.id, 20.0)
	return true


# ── AP8 / M8: Wirkstoffe ───────────────────────────

func _t10_effects() -> void:
	var cfg := EcologySystem.load_config()
	var life := _env()
	life.sim.settings["initial_population"] = 5
	life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	var cs: Array = []
	for id in SaveManager.sorted_keys(ctx.creatures):
		var c: Creature = ctx.creatures[id]
		c.behavior_enabled = false
		sc.set_hunger(c, 0.5)
		cs.append(c)
	var a: Creature = cs[0]
	var b: Creature = cs[1]
	var cc: Creature = cs[2]
	var d: Creature = cs[3]
	var base := sc.center(life)
	var poison := _test_food_plant(life, "P019", base + Vector3(3.0, 0, 0), 0.3)
	var herb := _test_food_plant(life, "P018", base + Vector3(-3.0, 0, 0), 0.3)
	# Gift: eigene Erfahrung
	sc.place(life, b, poison.position + Vector3(1.5, 0, 1.0))
	var t0 := a.health.damage_of("torso")
	var ate := _eat_from(life, a, poison)
	var harm := a.health.damage_of("torso") - t0
	var hk := "food_harm:P019"
	_check("M8 Giftpflanze schadet über das Gesundheitsmodell: eine Portion (0,1 kg) schadet dem Rumpf um %.2f (%.1f je kg); das Wesen lernt aus eigener Erfahrung (Überzeugung „Giftpflanze macht krank“, Häufigkeit %.2f) und meidet die Art danach bei der Nahrungswahl" % [harm, float(cfg["effects"]["P019"]["poison_per_kg"]), a.beliefs.p(hk) if a.beliefs.has_belief(hk) else 0.0],
		ate and harm > 0.2 and harm < 0.3 and a.beliefs.has_belief(hk) and PlantEffects.avoids(a, ctx, "P019") and a.health.causes.back()["cause"].begins_with("Vergiftung"),
		"Schaden %.3f, Ursache %s" % [harm, str(a.health.causes.back())])
	# gemieden: als nächste Quelle bekannt, aber übergangen
	a.food_memory[poison.id] = {"pos": [poison.position.x, poison.position.y, poison.position.z], "available_kg": poison.amount_kg, "seen_t": ctx.now(), "kind": "P019"}
	sc.place(life, a, poison.position + Vector3(0.6, 0, 0))
	var pick := BasicBehavior.choose_food(a, ctx)
	_check("M8 Nahrungswahl: die nächste bekannte Quelle ist die Giftpflanze, das Wesen wählt eine andere", pick != poison.id and pick != 0, "gewählt #%d" % pick)
	# Zusehen: B stand daneben
	var hb := b.beliefs.has_belief(hk)
	_check("M8 Lernen durch Zusehen: ein Wesen in der Nähe sah das andere nach dem Essen krank werden (Ereignis „plant_effect“) und vermutet nun selbst, dass die Giftpflanze krank macht (schwächer als eigene Erfahrung: Belege %.2f statt %.2f)" % [b.beliefs.evidence_n(hk, ctx.mind_cfg) if hb else 0.0, a.beliefs.evidence_n(hk, ctx.mind_cfg)],
		hb and b.beliefs.p(hk) > 0.5 and b.beliefs.evidence_n(hk, ctx.mind_cfg) < a.beliefs.evidence_n(hk, ctx.mind_cfg) and str(b.beliefs.items[hk]["scope"]) == "seen", "")
	# Weitergabe im Gespräch
	var tps := ctx.comm.topics(a, d.id, ctx)
	var topic := {}
	for tp in tps:
		if str(tp["statement"].get("type", "")) == "plant_effect":
			topic = tp
	var heard_ok := false
	var txt := ""
	if not topic.is_empty():
		var u := ctx.comm.make_utterance(a, d.id, topic, "local", ctx)
		txt = str(u.get("text", ""))
		ClaimEvaluator.hear(d, u, ctx)
		heard_ok = d.beliefs.has_belief(hk) and str(d.beliefs.items[hk]["scope"]) == "heard" and d.beliefs.p(hk) > 0.5
	_check("M8 Weitergabe: das vergiftete Wesen kann seine Vermutung erzählen („%s“); der Zuhörer übernimmt sie gewichtet nach Vertrauen – als gehört, schwächer als eigene Erfahrung" % txt.substr(0, 90),
		not topic.is_empty() and heard_ok and (d.beliefs.evidence_n(hk, ctx.mind_cfg) < a.beliefs.evidence_n(hk, ctx.mind_cfg)), str(d.beliefs.items.get(hk, {})))
	# Heilkraut heilt
	cc.health.damage_part(cc.plan, "torso", 0.4, "Testverletzung", ctx.now())
	var d0 := cc.health.damage_of("torso")
	var ate2 := _eat_from(life, cc, herb)
	var healed := d0 - cc.health.damage_of("torso")
	var lk := "food_heal:P018"
	_check("M8 Heilkraut heilt: ein verletztes Wesen isst eine Portion, der Schaden sinkt um %.2f (%.1f je kg); es lernt „Heilkraut heilt Verletzungen“ und bevorzugt es bei Verletzung" % [healed, float(cfg["effects"]["P018"]["heal_per_kg"])],
		ate2 and healed > 0.25 and healed < 0.35 and cc.beliefs.has_belief(lk) and PlantEffects.seeks(cc, ctx, "P018"), "Schaden %.3f → %.3f" % [d0, cc.health.damage_of("torso")])
	# Pilz rot: teils giftig, fest je Pilz
	var toxic := 0
	var reds := 0
	for fid in ctx.foods:
		var f: FoodSource = ctx.foods[fid]
		if f.kind == "P009":
			reds += 1
			if float(PlantEffects.effect_of(ctx, "P009", f.id).get("poison_per_kg", 0.0)) > 0.0:
				toxic += 1
	_check("M8 Pilz rot (Excel „Giftigkeit variabel“): etwa jeder dritte Pilz ist schwach giftig, fest je Pilz (%d von %d)" % [toxic, reds],
		reds > 0 and toxic > 0 and toxic < reds and float(PlantEffects.effect_of(ctx, "P009", ctx.foods.keys()[0]).size()) >= 0, "")
	_check("M8 Konsistenz nach den Wirkstoff-Prüfungen (Bilanzen, Gesundheit)", life.audit().is_empty() and absf(ctx.ledger.balance_error(ctx)) < 1e-9, str(life.audit()))
	# Profil statisch (Lichtung): keine Wirkung
	var life2 := _env()
	life2.sim.settings["initial_population"] = 2
	life2.new_game(12345)
	var c2: Creature = life2.ctx.creatures[SaveManager.sorted_keys(life2.ctx.creatures)[0]]
	c2.behavior_enabled = false
	var red: FoodSource = null
	for fid in SaveManager.sorted_keys(life2.ctx.foods):
		if (life2.ctx.foods[fid] as FoodSource).kind == "P009":
			red = life2.ctx.foods[fid]
	var dmg0 := c2.health.part_damage.duplicate()
	var ate3 := _eat_from(life, c2, red) if false else _eat_from(life2, c2, red)
	_check("A9/E1 „Lichtung“ (Profil statisch): Pilz rot wirkt nicht, keine Überzeugung über Wirkstoffe – wie bis Alpha 1.4",
		ate3 and c2.health.part_damage == dmg0 and c2.beliefs.of_kind("food_harm").is_empty() and not PlantEffects.active(life2.ctx), "")


# ── AP9 / M9: verteilte Schritte, Fernsimulation ────

func _t11_far() -> void:
	var cfg := EcologySystem.load_config()
	var sph := int(cfg["slots_per_hour"])
	var far_h := int(cfg["far_step_h"])
	# Abschnitte: in einem Abschnitt rechnen nur die Pflanzen mit ID mod slots_per_hour = k
	var e := _model({"air_c": 18.0, "moist": 0.7, "season": 1, "light": 0.6}, 30.0)
	var foods := {}
	for i in 36:
		var b := _plant_of(e, "P011", Vector3(1.0 + float(i % 6) * 4.5, 0, 1.0 + float(i / 6) * 4.5), 0.0, 1)
	e.begin_balance(foods)
	e.done_slot = 0
	var ages := {}
	for id in e.plants:
		ages[id] = (e.plants[id] as Plant).age_d
	e.run_due((1.0 + 0.001) * e.slot_seconds(), foods, ResourceLedger.new())
	var stepped := 0
	var right_bucket := true
	for id in e.plants:
		if ages.has(id) and (e.plants[id] as Plant).age_d != float(ages[id]):
			stepped += 1
			if int(id) % sph != 1:
				right_bucket = false
	_check("M9 Verteilte Schritte: jede Spielstunde ist in %d Abschnitte geteilt; in einem Abschnitt rechnen nur die Pflanzen seiner Gruppe (%d von %d), jede Pflanze genau einmal je Stunde" % [sph, stepped, e.plants.size()],
		right_bucket and stepped >= 1 and stepped <= int(ceil(36.0 / float(sph))) + 1, "")
	var e1 := _model({"air_c": 18.0, "moist": 0.7, "season": 1, "light": 0.6}, 30.0)
	for i in 36:
		_plant_of(e1, "P011", Vector3(1.0 + float(i % 6) * 4.5, 0, 1.0 + float(i / 6) * 4.5), 0.0, 1)
	var a0 := {}
	for id in e1.plants:
		a0[id] = (e1.plants[id] as Plant).age_d
	_hours(e1, {}, ResourceLedger.new(), 3)
	var bio_h := e1.bio_per_day / 24.0
	var min_age := INF
	var max_age := 0.0
	for id in e1.plants:
		if not a0.has(id):
			continue          # in der Zwischenzeit gekeimt oder per Ausläufer entstanden
		var da := (e1.plants[id] as Plant).age_d - float(a0[id])
		min_age = minf(min_age, da)
		max_age = maxf(max_age, da)
	_check("M9 Nach drei Spielstunden hat jede Pflanze genau drei Stundenschritte (Alter um 3 Stunden gewachsen)", absf(max_age - 3.0 * bio_h) < 1e-9 and absf(min_age - 3.0 * bio_h) < 1e-9 and steps_ok(e1, 3), "Zuwachs %s … %s" % [str(min_age), str(max_age)])
	# Fernsimulation: Wesen nur in einer Ecke
	var ef := _model({"air_c": 18.0, "moist": 0.7, "season": 1, "light": 0.6}, 120.0)
	ef.env_near_points = func() -> Array: return [Vector3(5.0, 0.0, 5.0)]
	var near_p := _plant_of(ef, "P007", Vector3(8.0, 0, 8.0), 0.0, 1)
	var far_p := _plant_of(ef, "P007", Vector3(110.0, 0, 110.0), 0.0, 1)
	var foods_f := {}
	foods_f.merge(near_p[2])
	foods_f.merge(far_p[2])
	ef.begin_balance(foods_f)
	var a_near := (near_p[0] as Plant).age_d
	var a_far := (far_p[0] as Plant).age_d
	var worst := 0.0
	for h in 12:
		_hours(ef, foods_f, ResourceLedger.new(), 1)
		worst = maxf(worst, absf(float(ef.balance(foods_f)["dm_err"])))
	var steps_near := ((near_p[0] as Plant).age_d - a_near) / bio_h
	var steps_far_h := ((far_p[0] as Plant).age_d - a_far) / bio_h
	_check("M9 Fernsimulation: eine Pflanze ohne Wesen im Umkreis von %.0f m rechnet alle %d Stunden einen Schritt über die ganze Zeit (nach 12 Stunden beide 12 Stunden alt; fern %d gesparte Einzelschritte); Bilanz in jedem Zwischenstand geschlossen" % [float(cfg["near_radius_m"]), far_h, ef.far_steps],
		ef.is_near(Vector3(8, 0, 8)) and not ef.is_near(Vector3(110, 0, 110)) and absf(steps_near - 12.0) < 1e-6 and absf(steps_far_h - 12.0) < 1e-6 and ef.far_steps == 10 and worst < 1e-12 * maxf(1.0, float(ef.balance(foods_f)["dm"])),
		"nah %s h, fern %s h, gespart %d, Fehler %s" % [str(steps_near), str(steps_far_h), ef.far_steps, str(worst)])
	# gleiche Formeln, größere Schritte: Ergebnis nahe am stündlichen
	var res := []
	for pts in [[Vector3(5, 0, 5)], []]:
		var ez := _model({"season": 1}, 12.0)
		var bz := _bush(ez, 0.0, 1)
		ez.env_near_points = func() -> Array: return pts
		var ledz := ResourceLedger.new()
		ez.begin_balance(bz[2])
		_hours(ez, bz[2], ledz, 24 * 6)
		var blz := ez.balance(bz[2])
		res.append([(bz[0] as Plant).living_dm() + float(ez.totals(bz[2])["fruit_dm"]), ledz.grown_kg, absf(float(blz["dm_err"])) < 1e-12 * maxf(1.0, float(blz["dm"]))])
	var rel := absf(float(res[1][0]) - float(res[0][0])) / float(res[0][0])
	_check("M9 Gleiche Formeln, größere Schritte: ein Strauch über 6 Sommertage im Nahbereich (stündlich) und fern (6-Stunden-Schritte, Licht als Stundenmittel) – Biomasse und Frucht weichen um %.1f %% ab; beide Bilanzen geschlossen" % [100.0 * rel],
		rel < 0.03 and bool(res[0][2]) and bool(res[1][2]), str(res))
	# Speichern und Laden mitten in einem fernen Schritt
	var es := _model({"air_c": 18.0, "moist": 0.7, "season": 1, "light": 0.6}, 120.0)
	es.env_near_points = func() -> Array: return [Vector3(5.0, 0.0, 5.0)]
	var bs := _plant_of(es, "P007", Vector3(110.0, 0, 110.0), 0.3, 1)
	var bs2 := _plant_of(es, "P011", Vector3(8.0, 0, 8.0), 0.0, 1)
	var foods_s: Dictionary = bs[2]
	es.begin_balance(foods_s)
	_hours(es, foods_s, ResourceLedger.new(), 3)
	es.run_due((float(es.done_slot) + 5.001) * es.slot_seconds(), foods_s, ResourceLedger.new())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(es.to_dict(), "", false, true))
	var fc := FoodSource.from_dict(JSON.parse_string(JSON.stringify((bs[1] as FoodSource).to_dict(), "", false, true)))
	var es2 := _model({"air_c": 18.0, "moist": 0.7, "season": 1, "light": 0.6}, 120.0)
	es2.env_near_points = func() -> Array: return [Vector3(5.0, 0.0, 5.0)]
	var errs := es2.from_dict(saved)
	_hours(es, foods_s, ResourceLedger.new(), 9)
	_hours(es2, {fc.id: fc}, ResourceLedger.new(), 9)
	var d := _diff_close(es.to_dict(), es2.to_dict(), "eco")
	_check("A7 Speichern und Laden mitten in der Stunde und mitten in einem fernen Schritt (gesparte Stunden und Nahbereich im Spielstand): rechnet gleich weiter", errs.is_empty() and d == "" and (bs[0] as Plant).pend_h >= 0, "%s %s" % [str(errs), d])
	# große Karte ohne Wesen: alles fern
	var life := _env()
	life.sim.settings["initial_population"] = 0
	life.new_game(12345, "weite_landschaft")
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	_run(life, 6.5 * pm.eco.hour_s)
	_check("M9 Weite Landschaft ohne Wesen: alle %d Pflanzen fern – je Pflanze ein Schritt alle %d Stunden statt sechs (%d gesparte Einzelschritte), Konsistenzprüfung ohne Befund" % [pm.eco.plants.size(), far_h, pm.eco.far_steps],
		pm.eco.far_steps >= pm.eco.plants.size() * (far_h - 1) * 0.9 and life.audit().is_empty(), str(life.audit()))


func steps_ok(e: EcologySystem, n: int) -> bool:
	return e.steps == n


# ── AP10: Oberfläche ───────

func _t12_ui() -> void:
	# statische Karte: Übersicht sagt es, keine Pflanzenansicht
	var ls := _env()
	ls.sim.settings["initial_population"] = 0
	ls.new_game(12345, "lichtung")
	var ts := EcologyPanel.overview_text(ls)
	var parent_s := Node3D.new()
	sc.nodes.append(parent_s)
	var pvs := PlantViews.new()
	pvs.setup(ls, parent_s)
	var rs := pvs.refresh(Vector3(20, 0, 20))
	_check("M10 Übersicht auf einer Karte mit Profil „statisch“: nennt das Profil und dass nichts nachwächst; die Pflanzenansicht bleibt aus (Darstellung wie Alpha 1.4)",
		ts.contains("statisch") and ts.contains("nicht nach") and not bool(rs["aktiv"]) and parent_s.get_child(0).get_child_count() == 0, ts)
	# Kreislauf: Übersicht und Inspektor
	var life := _env()
	life.sim.settings["initial_population"] = 0
	life.new_game(12345, "lichtung_jahreslauf")
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	_run(life, 2.0 * pm.eco.hour_s)
	var ov := EcologyPanel.overview_text(life)
	var keys_ok := true
	for k in ["Kreislauf", "Bestände", "Biomasse", "Boden", "Flüsse seit Spielbeginn", "Vermehrung", "Bilanz", "Beerenstrauch"]:
		if not ov.contains(k):
			keys_ok = false
	_check("M10 Übersicht im Profil „Kreislauf“: Bestände je Art und Stufe, Biomasse, Boden, Flüsse seit Spielbeginn, Vermehrung und Bilanz", keys_ok, ov)
	var b := pm.eco.balance(life.ctx.foods)
	_check("M10 Die angezeigte Bilanz ist die geprüfte: Abweichung in der Übersicht = Abweichung der Buchung (%s kg)" % str(snappedf(float(b["dm_err"]), 1e-9)),
		ov.contains("Trockenmasse %s kg" % str(snappedf(float(b["dm_err"]), 1e-9))), "")
	var ids := {}
	for id in pm.eco.plants:
		var sid := (pm.eco.plants[id] as Plant).species
		var kind := str(pm.eco.species(sid).get("kind", ""))
		var key := "pilz" if kind == EcologySystem.KIND_FUNGUS else ("strauch" if sid == "P007" or sid == "P008" else "kraut")
		if not ids.has(key):
			ids[key] = id
	var texts := {}
	for key in ids:
		texts[key] = EcologyPanel.plant_text(life, int(ids[key]))
	var bush_t: String = texts.get("strauch", "")
	var fun_t: String = texts.get("pilz", "")
	var herb_t: String = texts.get("kraut", "")
	_check("M10 Pflanzeninspektor Strauch: Teile in Trockenmasse, Stickstoff, Höhe und Größe, Ernteteil mit Nahrungsquelle, Boden der Rasterzelle, Art der Rechnung",
		bush_t.contains("Blätter") and bush_t.contains("Holz") and bush_t.contains("Stickstoff") and bush_t.contains("Höhe") and bush_t.contains("Nahrungsquelle") and bush_t.contains("Rasterzelle") and bush_t.contains("Rechnung"), bush_t)
	_check("M10 Pflanzeninspektor Pilz: Myzel statt Blätter und Holz; Kraut/Gras: Teile und Stufe", fun_t.contains("Myzel") and not fun_t.contains("Holz") and herb_t.contains("Blätter") and herb_t.contains(" – "), fun_t + " | " + herb_t)
	var gone := EcologyPanel.plant_text(life, 999999)
	_check("M10 Pflanzeninspektor für eine zerfallene Pflanze: klarer Hinweis statt Fehler", gone.contains("gibt es nicht mehr"), gone)
	# Pflanzenansicht: Standorte gebunden, neue Pflanzen bekommen ein Modell, Größe nach Stufe, Farbe nach Phase
	var parent := Node3D.new()
	sc.nodes.append(parent)
	var pv := PlantViews.new()
	pv.setup(life, parent)
	var center := Vector3(float(life.ctx.terrain.size_cells().x) * life.ctx.terrain.cell_size() * 0.5, 0, float(life.ctx.terrain.size_cells().z) * life.ctx.terrain.cell_size() * 0.5)
	var r1 := pv.refresh(center)
	var spots_n := int(r1["standorte"])
	var spos := center + Vector3(1.3, 0, 0.7)
	var seed := pm.eco._new_plant("P007", pm.eco.species("P007"), spos, pm.eco.cell_of(spos), 0.01, "keimling")    # nur für die Ansicht, außerhalb der Buchung
	var r2 := pv.refresh(center)
	var sn: Node3D = pv.nodes.get(seed.id, null)
	var big_id := 0
	for id in pv.spot_nodes:
		var pl: Plant = pm.eco.plants[id]
		if (pl.species == "P007" or pl.species == "P008") and pl.stage == "reif":
			big_id = id
			break
	var big_s := (pv.spot_nodes[big_id] as Node3D).scale.x if big_id != 0 else 0.0
	_check("M3 Sichtbare Stufen: Generator-Standorte gebunden (%d), ein neuer Keimling bekommt ein eigenes Modell und ist deutlich kleiner als ein reifer Strauch (%.2f gegen %.2f)" % [spots_n, sn.scale.x if sn != null else -1.0, big_s],
		bool(r1["aktiv"]) and spots_n > 0 and int(r2["neu"]) >= 1 and sn != null and sn.scale.x < 0.6 * big_s, str(r2))
	var bp: Plant = pm.eco.plants[big_id]
	var keep_phase := bp.phase
	bp.phase = "laubfall"
	pv.refresh(center)
	var m_aut := ((pv.spot_nodes[big_id] as Node3D).get_node("Netz") as MeshInstance3D).material_override as StandardMaterial3D
	bp.phase = keep_phase
	bp.dormant = true
	pv.refresh(center)
	var m_win := ((pv.spot_nodes[big_id] as Node3D).get_node("Netz") as MeshInstance3D).material_override as StandardMaterial3D
	var s_win := (pv.spot_nodes[big_id] as Node3D).scale.x
	bp.dormant = false
	pv.refresh(center)
	var m_now := ((pv.spot_nodes[big_id] as Node3D).get_node("Netz") as MeshInstance3D).material_override as StandardMaterial3D
	_check("M3 Sichtbare Phasen: Laubfall färbt herbstlich, Winterruhe bräunlich und etwas kleiner, danach wieder die Grundfarbe",
		m_aut.albedo_color.is_equal_approx(PlantViews.TINTS["autumn"]) and m_win.albedo_color.is_equal_approx(PlantViews.TINTS["winter"]) and s_win < big_s and m_now == MaterialVisuals.vertex_color_material(), "")
	# Anklicken: Strahl senkrecht von oben auf den Keimling
	var cs := life.ctx.terrain.cell_size()
	var top := Vector3(seed.position.x, float(life.ctx.terrain.surface_height(int(seed.position.x / cs), int(seed.position.z / cs))) * cs + 10.0, seed.position.z)
	var hit := pv.pick(top, Vector3.DOWN)
	var miss := pv.pick(top + Vector3(200, 0, 200), Vector3.DOWN)
	_check("M10 Pflanze anklicken: der Klickstrahl findet die Pflanze darunter (#%d), daneben keine" % hit, hit == seed.id and miss == 0, "%d %d" % [hit, miss])
	# Zerfall: Modell verschwindet, eine abgebaute Standortpflanze wird ausgeblendet
	pm.eco.plants.erase(seed.id)
	pm.eco._idx_dirty = true
	var r3 := pv.refresh(center)
	_check("M3 Zerfallene Pflanze: ihr Modell wird abgebaut (%d)" % int(r3["abgebaut"]), int(r3["abgebaut"]) >= 1 and not pv.nodes.has(seed.id), str(r3))
	pv.clear()
	pvs.clear()


# ── AP11: Sandbox ───────

func _sb_bal_ok(e: EcologySystem, foods: Dictionary) -> bool:
	var b := e.balance(foods)
	return absf(float(b["dm_err"])) < 1e-12 * maxf(1.0, float(b["dm"])) and absf(float(b["n_err"])) < 1e-12 * maxf(0.01, float(b["n"]))


func _t13_sandbox() -> void:
	# statische Karte: keine Sandbox
	var ls := _env()
	ls.sim.settings["initial_population"] = 0
	ls.new_game(12345, "lichtung")
	var pms: PlantsModule = ls.modules.get_module("ecology.plants")
	var rs := pms.set_sandbox(true)
	var ps := GodCommands.prepare(ls.ctx, {"kind": "eco_plant", "species": "P018", "position": Vector3(20, 0, 20)})
	_check("M11 Karte mit Profil „statisch“: der Sandbox-Modus lässt sich nicht einschalten, Ergänzungen werden abgelehnt (Begründung: nichts wächst nach)",
		not bool(rs["ok"]) and not pms.eco.sandbox and not bool(ps["ok"]) and "; ".join(ps["errors"]).contains("Kreislauf"), str(rs) + " " + str(ps["errors"]))
	# Kreislauf: von sich aus aus
	var life := _env()
	life.sim.settings["initial_population"] = 3
	life.new_game(12345, "lichtung_jahreslauf")
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	var e := pm.eco
	var gi := life.ctx.interventions
	var cr: Creature = life.ctx.creatures.values()[0]
	for id in life.ctx.creatures:
		life.ctx.creatures[id].behavior_enabled = false
	_run(life, 1.0)
	var foods := life.ctx.foods
	var add0 := float(e.book["added_dm"])
	var hist0 := gi.history.size()
	var r_off := gi.execute({"kind": "eco_seed", "species": "P018", "target_id": cr.id, "amount_kg": 0.005})
	_check("M11/E8 Sandbox von sich aus aus: eine Ergänzung wird abgelehnt (keine versteckte Wiederherstellung), nichts gebucht, kein Eintrag in der Liste der Eingriffe",
		not e.sandbox and not bool(r_off["ok"]) and str(r_off["message"]).contains("Sandbox-Modus ist aus") and float(e.book["added_dm"]) == add0 and gi.history.size() == hist0 and e.sandbox_log.is_empty(),
		str(r_off["message"]))
	var d_plain: Dictionary = e.to_dict()
	var gi_plain: Dictionary = gi.to_dict()
	_check("M11 Spielstand ohne Sandbox: keine neuen Felder (eco_sandbox, Sandbox-Summen der Eingriffe) – ältere Spielstände und Prüfsummen unverändert",
		not d_plain.has("eco_sandbox") and not d_plain.has("eco_sandbox_log") and not gi_plain.has("sandbox"), "")
	# ausdrücklich einschalten
	var r_on := pm.set_sandbox(true)
	var ev_on := false
	for en in life.sim.event_log.recent(20):
		if str(en["type"]) == "eco_sandbox" and bool(en["data"].get("on", false)):
			ev_on = true
	_check("M11 Einschalten nur ausdrücklich: steht als Warnung im Ereignisprotokoll und im Protokoll des Ökosystems",
		bool(r_on["ok"]) and e.sandbox and ev_on and e.sandbox_log.size() == 1 and str(e.sandbox_log[0]["kind"]) == "ein", str(r_on))
	# vier Ergänzungen
	var cs := life.ctx.terrain.cell_size()
	var pos_list: Array = []
	var res: Array = []
	var n_plants := e.plants.size()
	var p_free := Vector3.ZERO
	var occ := e._occupancy()
	var best := -1.0
	for c in e.gw * e.gh:
		var fa := e._free_area(c, occ)
		if fa > best and e.land_of(c) >= 0.99:
			best = fa
			p_free = Vector3((float(c % e.gw) + 0.5) * e.grid_m, 0.0, (float(c / e.gw) + 0.5) * e.grid_m)
	var c_free := e.cell_of(p_free)
	var bank0 := float(e.seeds.get(c_free, {}).get("P012", 0.0))
	var sn0 := e.soil_n[c_free]
	var lit0 := e.litter[c_free]
	for cmd in [{"kind": "eco_seed", "species": "P012", "position": p_free, "amount_kg": 0.005},
			{"kind": "eco_plant", "species": "P018", "position": p_free},
			{"kind": "eco_soil", "position": p_free, "amount_kg": 0.002},
			{"kind": "eco_litter", "position": p_free, "amount_kg": 0.5}]:
		res.append(gi.execute(cmd))
	var all_ok := true
	for r in res:
		all_ok = all_ok and bool(r["ok"])
	var newest: Plant = null
	for id in e.plants:
		if newest == null or int(id) > newest.id:
			newest = e.plants[id]
	var unit := float(e.species("P018")["seed"].get("establish_kg", e.species("P018")["seed"].get("kg", 0.002)))
	var exp_add := 0.005 + unit + 0.5
	_check("M11 Ergänzungen im Sandbox-Modus: Samen in die Samenbank (+5 g Klee), ein Keimling Heilkraut, 2 g Bodenstickstoff, 0,5 kg Streu – alle in derselben Rasterzelle",
		all_ok and e.plants.size() == n_plants + 1 and newest.species == "P018" and newest.stage == "keimling" and absf(float(e.seeds[c_free]["P012"]) - bank0 - 0.005) < 1e-15
		and absf(e.soil_n[c_free] - sn0 - 0.002) < 1e-12 and absf(e.litter[c_free] - lit0 - 0.5) < 1e-12,
		str(res.map(func(r): return r["message"])))
	_check("M11 Ergänzungen sind als Zufuhr gebucht (Trockenmasse +%s kg = Samen + Keimling + Streu) – beide Bilanzen bleiben geschlossen, Konsistenzprüfung ohne Befund" % str(snappedf(exp_add, 1e-6)),
		absf(float(e.book["added_dm"]) - add0 - exp_add) < 1e-12 and _sb_bal_ok(e, foods) and life.audit().is_empty(), str(life.audit()))
	var seen := 0
	var evs := 0
	for r in res:
		if bool(r["ok"]):
			seen += int(r["record"].get("observed_by", 0))
	for en in life.sim.event_log.recent(60):
		if str(en["type"]) == "plants_appeared":
			evs += 1
	var hist_sb := 0
	for h in gi.history:
		if bool(h["result"].get("sandbox", false)):
			hist_sb += 1
	_check("M11 Sichtbar und protokolliert: jede Ergänzung steht in der Liste der Eingriffe (%d), im Ereignisprotokoll als „Pflanzen/Boden ergänzt“ (%d, Wesen in Sichtweite nehmen es wahr) und im Protokoll des Ökosystems (%d Einträge)" % [hist_sb, evs, e.sandbox_log.size()],
		hist_sb == 4 and evs == 4 and e.sandbox_log.size() == 5 and int(gi.eco_totals.get("eco_plant", 0)) == 1, "wahrgenommen %d" % seen)
	# Wesen in der Nähe sehen es
	var obs0 := int(life.ctx.observation_stats.get("observations", 0))
	var r_near := gi.execute({"kind": "eco_litter", "target_id": cr.id, "amount_kg": 0.2})
	_check("M11 Ein Wesen daneben nimmt die Ergänzung wahr wie andere sichtbare Eingriffe (Ereignis „plants_appeared“, Gewicht 0,3)",
		bool(r_near["ok"]) and int(r_near["record"].get("observed_by", 0)) >= 1 and int(life.ctx.observation_stats.get("observations", 0)) > obs0, str(r_near.get("message", "")))
	var ov := EcologyPanel.overview_text(life)
	_check("M11 Ökosystem-Übersicht zeigt die Sandbox deutlich: „Sandbox EIN“, Zahl der Ergänzungen, Masse und letzte Ergänzung", ov.contains("Sandbox EIN") and ov.contains("5 Ergänzungen"), ov)
	# Grenzen
	var bad: Array = []
	bad.append(GodCommands.prepare(life.ctx, {"kind": "eco_seed", "species": "P012", "position": p_free, "amount_kg": 5.0}))
	bad.append(GodCommands.prepare(life.ctx, {"kind": "eco_seed", "species": "P001", "position": p_free, "amount_kg": 0.005}))
	bad.append(GodCommands.prepare(life.ctx, {"kind": "eco_soil", "position": Vector3(-5, 0, -5), "amount_kg": 0.002}))
	# Platz: in einer leeren Rasterzelle (4 m²) passen zwei Sträucher (je 1,5 m² ausgewachsen), der dritte nicht
	var em := _model({"season": 1}, 8.0)
	em.set_sandbox(true, 0.0)
	var placed := 0
	var third := {}
	for k in 3:
		var ra := em.sandbox_apply("eco_plant", "P007", 0.0, Vector3(1.0 + 0.3 * k, 0, 1.0), 0.0)
		if bool(ra["ok"]):
			placed += 1
		else:
			third = ra
	bad.append({"ok": placed != 2 or third.is_empty(), "errors": [str(third.get("message", "")), "gesetzt %d" % placed]})
	var bad_ok := true
	for b in bad:
		bad_ok = bad_ok and not bool(b["ok"])
	_check("M11 Grenzen: zu viel auf einmal, eine nicht spielbare Art, außerhalb der Karte und ein Strauch ohne Platz werden abgelehnt", bad_ok, str(bad.map(func(b): return b["errors"])))
	# Speichern und Laden
	var saved: Dictionary = JSON.parse_string(JSON.stringify(e.to_dict(), "", false, true))
	var e3 := _model({"season": 1}, float(e.map_w_m))
	var errs := e3.from_dict(saved)
	var gsave: Dictionary = JSON.parse_string(JSON.stringify(gi.to_dict()))
	var gi2 := InterventionSystem.new(life.ctx)
	gi2.load_dict(gsave)
	_check("M11 Spielstand: Schalter und Protokoll der Sandbox (Ein, vier Ergänzungen) und die Summen in der Liste der Eingriffe bleiben nach dem Laden gleich",
		errs.is_empty() and e3.sandbox and e3.sandbox_log.size() == e.sandbox_log.size() and JSON.stringify(e3.sandbox_totals()) == JSON.stringify(e.sandbox_totals()) and JSON.stringify(gi2.eco_totals) == JSON.stringify(gi.eco_totals),
		str(errs))
	# ausschalten
	var r_aus := pm.set_sandbox(false)
	var r_after := gi.execute({"kind": "eco_soil", "position": p_free, "amount_kg": 0.002})
	var ov2 := EcologyPanel.overview_text(life)
	_check("M11 Ausschalten: weitere Ergänzungen abgelehnt; die bisherigen bleiben im Protokoll und in der Übersicht („Sandbox aus“, 5 Ergänzungen)",
		bool(r_aus["ok"]) and not e.sandbox and not bool(r_after["ok"]) and str(e.sandbox_log[-1]["kind"]) == "aus" and ov2.contains("Sandbox aus") and ov2.contains("5 Ergänzungen") and e.to_dict().has("eco_sandbox_log"), ov2)
	# Göttermenü
	var gm := GodMenu.new()
	gm.life = life
	Engine.get_main_loop().root.add_child(gm)
	var listed := 0
	for i in gm._kind.item_count:
		if str(gm._kind.get_item_metadata(i)) in GodCommands.ECO_KINDS:
			listed += 1
	gm.set_kind("eco_seed")
	var sp_vis: bool = gm._species_row.visible and gm._species.item_count == e.p["species"].size()
	gm._target_mode.select(1)
	gm.picked_position = p_free
	var cmd := gm.build_command()
	var sb_vis := gm._sandbox.visible and not gm._sandbox.button_pressed
	gm._sandbox.button_pressed = true
	var on_after := e.sandbox
	gm.queue_free()
	_check("M11 Oberfläche: das Göttermenü führt die vier Sandbox-Ergänzungen mit Wahl der Art und Menge; der Schalter „Sandbox-Modus“ ist auf Kreislauf-Karten sichtbar und schaltet ausdrücklich",
		listed == 4 and sp_vis and str(cmd.get("species", "")) != "" and float(cmd.get("amount_kg", 0.0)) > 0.0 and sb_vis and on_after, str(cmd))
	pm.set_sandbox(false)


## Alpha 1.5.1 (Geänderte Prüfung): Pflanzendatensätze an den Standorten des Generators. Seit dem Wildbestand (Plan 1.5.1
## F3) gibt es zusätzlich Pflanzen ohne Standort; „jeder Standort ist ein Datensatz“ zählt deshalb die Datensätze an
## Standorten (Lage des Standorts oder seiner Nahrungsquelle) statt aller Datensätze.
func _spot_plants(life: LifeSimulation, pm: PlantsModule) -> int:
	var keys := {}
	var by_seed := {}
	for fid in life.ctx.foods:
		by_seed[(life.ctx.foods[fid] as FoodSource).plant_seed] = life.ctx.foods[fid]
	for spot in life._plants_from_objects():
		keys[PlantViews._key(spot["position"])] = true
		var f: FoodSource = by_seed.get(int(spot["spot"]["seed"]), null)
		if f != null:
			keys[PlantViews._key(f.position)] = true
	var n := 0
	for id in pm.eco.plants:
		if keys.has(PlantViews._key((pm.eco.plants[id] as Plant).position)):
			n += 1
	return n


# ── Alpha 1.11, Plan T35: Sträucher über mehrere Jahre ─────

## Beerenstrauch im gemessenen Klima (tests/fixtures/klima_seenland_3_jahre.json), years Spieljahre lang (nach drei Jahren von vorn).
## old: Verhalten bis Alpha 1.10 (kein Laubabwurf in der Dürre, Wurzelumsatz bei Kälte wie bei Wärme, feste Verteilung des Zuwachses).
func _shrub_course(years: int, old: bool) -> Dictionary:
	var cfg := EcologySystem.load_config()
	if old:
		for k in ["drought_leaf_fall_per_bioday", "drought_rest_factor", "drought_rm_factor", "turnover_q10", "root_feedback", "leaf_feedback", "reserve_before_fruit", "wood_sprout_per_bioday"]:
			cfg["forms"]["strauch"].erase(k)
	var kl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/klima_seenland_3_jahre.json"))
	var air: Array = kl["air_c"]
	var moist: Array = kl["moist"]
	var e := _model({}, 8.0, cfg)
	var at := func(a: Array) -> float: return float(a[int(_now_of(e) / 150.0) % a.size()])
	e.env_air_c = func(_p: Vector3) -> float: return at.call(air)
	e.env_moist = func(_p: Vector3) -> float: return at.call(moist)
	var b := _bush(e, 0.2, 0)
	var pl: Plant = b[0]
	var f: FoodSource = b[1]
	var led := ResourceLedger.new()
	led.initial_kg = f.amount_kg
	e.begin_balance(b[2])
	var out := {"roots": [], "peaks": [], "died_d": -1.0, "phases": {}, "worst": 0.0, "damage": 0.0}
	for y in years:
		var peak := 0.0
		for d in 32:
			_hours(e, b[2], led, 24)
			if d >= 8:
				peak = maxf(peak, f.amount_kg)
			out["phases"][pl.phase] = true
			out["damage"] = maxf(float(out["damage"]), pl.damage)
			if not pl.alive() and float(out["died_d"]) < 0.0:
				out["died_d"] = float(y * 32 + d + 1)
		(out["roots"] as Array).append(snappedf(pl.root, 0.001))
		(out["peaks"] as Array).append(snappedf(peak, 0.01))
	var bal := e.balance(b[2])
	out["worst"] = maxf(absf(float(bal["dm_err"])), absf(float(bal["n_err"])))
	out["alive"] = pl.alive()
	out["cause"] = pl.cause
	return out


func _t14_shrub_years() -> void:
	var o := _shrub_course(3, true)
	_check("T35 Gegenprobe mit den Regeln bis 1.10: im gemessenen Klima schrumpft die Wurzel Jahr für Jahr (%s kg), in der Dürre des dritten Frühlings stirbt der Strauch (Tag %.0f)" % [str(o["roots"]), float(o["died_d"])],
		float(o["roots"][1]) < float(o["roots"][0]) and float(o["died_d"]) > 64.0 and float(o["died_d"]) <= 80.0, "%s, Beeren %s" % [str(o["cause"]), str(o["peaks"])])
	var n := _shrub_course(9, false)
	var pk: Array = n["peaks"]
	var best := []          # bestes Beerenjahr je Durchgang des dreijährigen Klimas (das dritte Jahr ist ein Dürrejahr fast ohne Beeren)
	for i in 3:
		best.append(maxf(maxf(float(pk[3 * i]), float(pk[3 * i + 1])), float(pk[3 * i + 2])))
	_check("T35 Neun Jahre im selben Klima: Der Strauch lebt, die Wurzel schrumpft nicht mehr weg (je Jahresende %s kg), nach jedem Dürrejahr kommen die Beeren wieder (Höchstmengen %s kg)" % [str(n["roots"]), str(pk)],
		n["alive"] and (n["roots"] as Array).all(func(r): return float(r) >= 0.15) and best.all(func(k): return float(k) >= 0.25), "größter Schaden %.2f, beste Jahre %s, %s" % [float(n["damage"]), str(best), str(n["cause"])])
	_check("T35 In der Dürre wirft er das Laub ab und ruht („Trockenruhe“); Stoffbilanz geschlossen (%s kg)" % str(n["worst"]), n["phases"].has("trockenruhe") and float(n["worst"]) < 1e-11, str(n["phases"].keys()))

