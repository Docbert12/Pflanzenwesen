class_name TestFoodSupply
extends RefCounted
## Abnahmetests Alpha 1.5.1 – Nahrung reicht (Plan und Aufgabenliste: docs/plan_alpha_1_5_1.md).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.5 (Format 6, vor jeder Codeänderung von 1.5.1 erzeugt) bleiben ladbar.
## AP1: essbare Wildpflanzen (eigene Arten und Nahrung, Wildbestand, Frühkraut aus der Reserve).
## AP2: Fische als gebuchter Bestand je Gewässer, Fang am Ufer (Handlung „fish“, Option im DecisionSystem).
## AP3: Nahrung sammeln und lagern (Vorratsplatz, Einlagern, Verderb, Essen aus dem Vorrat); Kräfte sparen.
## AP4: Plan 1.5 O8 (Speichern in der ersten Spielminute); die Abnahme A1/A2 (50 Wesen ein Spieljahr) ist ein
## Beobachtungslauf (tools/oekologie_jahr.gd), keine Prüfung dieser Datei.

const DT := 1.0 / 60.0
## [Datei, Bezeichnung, Kartenvorlage, mit Erdarbeiten, Profil des Ökosystems]
const FIXTURES_15 := [["save_v6_alpha15.json", "normales Spiel", "lichtung", false, "statisch"],
	["save_v6_alpha15_jahreslauf.json", "Lichtung im Jahreslauf mitten im Wachstum", "lichtung_jahreslauf", false, "kreislauf"],
	["save_v6_alpha15_landschaft.json", "Weite Landschaft mit Blockeingriffen und laufendem Erdwall", "weite_landschaft", true, "kreislauf"],
	["save_v6_alpha15_insel.json", "Insel mit Gezeiten", "insel", false, "kreislauf"]]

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
	for f in [_t01_fixtures_alpha15, _t02_wild_plants, _t03_fish, _t04_stores, _t05_save_first_minute, _t06_carrying, _t07_perception_speed]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Nahrungs-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		f.call()
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Nahrung reicht] " + name, "ok": ok, "detail": detail})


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


static func _rel(a: float, b: float) -> float:
	return absf(a - b) / maxf(1e-9, maxf(absf(a), absf(b)))


# ── AP0 / Q1: echte Prüflinge aus Alpha 1.5 ───────

func _t01_fixtures_alpha15() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	for fx in FIXTURES_15:
		var label := str(fx[1])
		var path := "user://saves/_test_alpha15_%s.json" % str(fx[2])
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
		var prof := str(fx[4])
		_check("Q1 Spielstand Alpha 1.5 (%s, echter Prüfling Format 6): lädt ohne Migration; Kartenvorlage und Version wie gespeichert, Abschnitt „ecology.plants“ im Profil „%s“" % [label, prof],
			r["ok"] and int(head["format_version"]) == 6 and str(raw["game_version"]) == "alpha-1.5" and int(r.get("migrated_from", 0)) == 0
			and mods.has("ecology.plants") and str((mods["ecology.plants"] as Dictionary).get("eco_profile", "")) == prof
			and PopulationSpawner.spawn_calls == calls and str(doc["meta"]["map_id"]) == str(fx[2]), str(r.get("message", "")).substr(0, 220))
		if not r["ok"]:
			_remove_with_backups(path)
			continue
		var ctx := life.ctx
		var snap := SaveManager.snapshot(life)
		var diffs: Array = []
		for k in ["foods", "items", "ledger", "material_pieces", "assemblies", "storages", "structures", "social", "interventions", "communication",
				"dig_work", "dig_totals", "dig_build", "dig_props"]:
			if not raw.has(k) and not snap.has(k):
				continue
			var d := TestTechnology.first_diff(TestWorldLarge._n(raw.get(k)), TestWorldLarge._n(snap.get(k)), k)
			if d != "":
				diffs.append(d)
		_check("Q1 Spielstand Alpha 1.5 (%s): geladener Zustand = Datei (Nahrung, Gegenstände, Bilanz, Material, Lager, Bauwerke, Soziales, Gespräche, Erdarbeiten)" % label,
			diffs.is_empty(), "; ".join(diffs).substr(0, 300))
		if prof == "kreislauf":
			# Ökosystem: gleiche Pflanzen, gleicher Bestand (bis auf Rundung beim Lesen der JSON-Zahlen, Plan 1.5 E14)
			var eco: EcologySystem = ctx.ecology
			var sec: Dictionary = mods["ecology.plants"]
			var t := eco.totals(ctx.foods)
			var sum_dm := 0.0
			for pd in sec.get("eco_plants", []):
				var pdd: Dictionary = pd
				sum_dm += float(pdd.get("leaf", 0.0)) + float(pdd.get("wood", 0.0)) + float(pdd.get("root", 0.0)) + float(pdd.get("reserve", 0.0))
			var b := eco.balance(ctx.foods)
			_check("Q1 Spielstand Alpha 1.5 (%s): Ökosystem geladen – Pflanzen wie gespeichert, lebende Trockenmasse gleich, beide Bilanzen geschlossen" % label,
				eco.enabled() and eco.plants.size() == (sec.get("eco_plants", []) as Array).size() and _rel(float(t["plants_dm"]), sum_dm) < 1e-9
				and absf(float(b["dm_err"])) < 1e-6 and absf(float(b["n_err"])) < 1e-8,
				"Pflanzen %d/%d, TM %.6f/%.6f, Fehler %s/%s" % [eco.plants.size(), (sec.get("eco_plants", []) as Array).size(), float(t["plants_dm"]), sum_dm, str(b["dm_err"]), str(b["n_err"])])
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
		_check("Q1 Spielstand Alpha 1.5 (%s): läuft 5 s weiter ohne Befund der Konsistenzprüfung" % label, problems.is_empty() and alive2 <= alive and alive2 >= alive - 1, "; ".join(problems).substr(0, 200))
		_remove_with_backups(path)


func _all_alive(life: LifeSimulation) -> int:
	var n := 0
	for cid in life.ctx.creatures:
		if (life.ctx.creatures[cid] as Creature).alive:
			n += 1
	return n


# ── AP1 / B1: essbare Wildpflanzen ────────────────

func _t02_wild_plants() -> void:
	var cfg := EcologySystem.load_config()
	var excel := db.all_of("plants")
	var errs := EcologySystem.check(cfg, excel, db.all_of("food"))
	var own := EcologySystem.own_overview(cfg, excel)
	var names := []
	for row in own:
		names.append(str(row["name"]))
	_check("B1 Eigene Arten Wildgetreide, Wildkohl, Frühkraut und eigene Nahrung (Körner, Kohlblätter, Frühkraut, Fisch) sind gültig, als eigene Art gekennzeichnet (keine Excel-Nummer) und als Annahme markiert",
		errs.is_empty() and bool(cfg.get("unverified", false)) and own.size() == 3 and "Wildgetreide" in names and "Wildkohl" in names and "Frühkraut" in names
		and (cfg.get("foods", {}) as Dictionary).has("F001") and (cfg.get("foods", {}) as Dictionary).has("F004") and not excel.has("W001"), "; ".join(errs) + " " + str(names))
	var bad := cfg.duplicate(true)
	bad["species"]["W009"] = {"form": "kraut", "food_id": "F999"}
	bad["foods"]["N001"] = {"name": "", "nutrition": -1.0, "water_content": 1.0}
	var errs2 := EcologySystem.check(bad, excel, db.all_of("food"))
	_check("B1 Prüfung findet Fehler eigener Arten und Nahrung (Art ohne Excel und ohne „own“, unbekannte Nahrung, eigene Nahrung mit Excel-Nummer und ungültigen Werten)", errs2.size() >= 4, "; ".join(errs2))
	# Neues Spiel „Lichtung im Jahreslauf“: Wildbestand, Bilanzen geschlossen
	var life := _env()
	var r := life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	var eco: EcologySystem = ctx.ecology
	var cnt := {}
	for id in eco.plants:
		var pl: Plant = eco.plants[id]
		cnt[pl.species] = int(cnt.get(pl.species, 0)) + 1
	var wild := int(cnt.get("W001", 0)) + int(cnt.get("W002", 0)) + int(cnt.get("W003", 0))
	var b := eco.balance(ctx.foods)
	var spring_kg := 0.0
	for fid in ctx.foods:
		var f: FoodSource = ctx.foods[fid]
		if f.kind in ["W002", "W003"]:
			spring_kg += f.amount_kg
	_check("B1 Neues Spiel „Lichtung im Jahreslauf“: Wildbestand gesetzt (Wildgetreide %d, Wildkohl %d, Frühkraut %d), dazu Klee und Knollen; im Frühling schon Blätter als Nahrung (%.1f kg frisch); beide Bilanzen und die Nahrungsbilanz geschlossen" % [int(cnt.get("W001", 0)), int(cnt.get("W002", 0)), int(cnt.get("W003", 0)), spring_kg],
		r["ok"] and wild >= 200 and int(cnt.get("W001", 0)) > 0 and int(cnt.get("W002", 0)) > 0 and int(cnt.get("W003", 0)) > 0 and spring_kg > 5.0
		and absf(float(b["dm_err"])) < 1e-9 and absf(float(b["n_err"])) < 1e-10 and absf(ctx.ledger.balance_error(ctx)) < 1e-9, str(cnt))
	# Platz: keine Rasterzelle über ihrer Landfläche belegt (Wildbestand achtet auf den Platzbedarf)
	var occ := eco._occupancy()
	var over := 0
	for i in eco.gw * eco.gh:
		if eco._free_area(i, occ) < -1e-6 - 2.0:      # Standorte des Generators dürfen eine Zelle wie bisher überbelegen
			over += 1
	# Lage fest aus dem Startwert: zweites neues Spiel gleich
	var life2 := _env()
	life2.new_game(12345, "lichtung_jahreslauf")
	var same: bool = life2.ctx.ecology.plants.size() == eco.plants.size()
	if same:
		for id in eco.plants:
			var p1: Plant = eco.plants[id]
			var p2: Plant = life2.ctx.ecology.plants.get(id, null)
			if p2 == null or p2.species != p1.species or p2.position.distance_to(p1.position) > 1e-9 or absf(p2.living_dm() - p1.living_dm()) > 1e-12:
				same = false
				break
	_check("B1 Wildbestand: Lage und Masse fest aus dem Startwert der Welt (zweites Spiel gleich); keine Rasterzelle über ihrer Fläche belegt; alle auf trockenen, begehbaren Spalten",
		same and over == 0 and _wild_on_land(life), "überbelegt %d" % over)
	# Frühkraut: Ernteteil im Frühling aus der Reserve, zieht im Sommer ein (Modell ohne Welt, Bilanz geschlossen)
	var em := TestEcology.new()
	em.db = db
	em.sc = sc
	var e := em._model({}, 8.0)
	_own_water(e)
	var bb := em._plant_of(e, "W003", Vector3(3, 0, 3), 0.0, 0)
	var pl3: Plant = bb[0]
	var f3: FoodSource = bb[1]
	var led := ResourceLedger.new()
	e.begin_balance(bb[2])
	var res0 := pl3.reserve
	var h0 := f3.amount_kg
	f3.amount_kg = 0.0      # alles abgeerntet: der Ernteteil wächst aus der Reserve nach
	pl3.fruit_seen_kg = 0.0
	e.begin_balance(bb[2])
	em._hours(e, bb[2], led, 48)
	var h_spring := f3.amount_kg
	var err1 := absf(float(e.balance(bb[2])["dm_err"]))
	_check("B1 Frühkraut (Geophyt): treibt im Frühling aus der Reserve essbare junge Blätter (%.3f kg frisch in 2 Spieltagen nach vollständiger Ernte, Reserve %.3f → %.3f kg TM); Bilanz geschlossen" % [h_spring, res0, pl3.reserve],
		h_spring > 0.02 and pl3.reserve < res0 and err1 < 1e-9, "Fehler %s, Start-Ernteteil %.3f" % [str(err1), h0])
	# Wildkohl: behält Blätter im Winter (nicht laubwerfend), Ernteteil wächst auch im Winter bei Tauwetter
	var e2 := em._model({"season": 3, "air_c": -2.0}, 8.0)
	_own_water(e2)
	var bk := em._plant_of(e2, "W002", Vector3(3, 0, 3), 0.0, 3)
	var pk: Plant = bk[0]
	e2.begin_balance(bk[2])
	em._hours(e2, bk[2], ResourceLedger.new(), 72)
	_check("B1 Wildkohl: winterhart – im Winter keine Winterruhe, Blätter bleiben (%.3f kg TM), keine Schäden durch leichten Frost; Bilanz geschlossen" % pk.leaf,
		not pk.dormant and pk.leaf > 0.01 and pk.alive() and absf(float(e2.balance(bk[2])["dm_err"])) < 1e-9, "Stufe %s, Schaden %.3f" % [pk.stage, pk.damage])
	# Lichtung (statisch): kein Wildbestand, keine Fische
	var life3 := _env()
	life3.new_game(12345, "lichtung")
	_check("B1/F1 Karte „Lichtung“ (Profil statisch): kein Wildbestand, keine eigenen Arten, Ökosystem und Fische aus", not life3.ctx.ecology.enabled() and life3.ctx.ecology.plants.is_empty() and not life3.ctx.fish.enabled)


func _own_water(e: EcologySystem) -> void:
	var foods: Dictionary = e.p.get("foods", {})
	for fid in foods:
		if not str(fid).begins_with("_"):
			e.set_food_water(str(fid), float(foods[fid].get("water_content", 0.0)))


func _wild_on_land(life: LifeSimulation) -> bool:
	var ctx := life.ctx
	for id in ctx.ecology.plants:
		var pl: Plant = ctx.ecology.plants[id]
		if not pl.species.begins_with("W"):
			continue
		var c := ctx.nav.world_to_col(pl.position)
		if ctx.terrain.water_depth_m(c.x, c.y) > 0.0 or not ctx.nav.is_walkable(c):
			return false
	return true


# ── AP2 / B2: Fische ──────────────────────────────

func _t03_fish() -> void:
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	var fs: FishSystem = ctx.fish
	var area := 0.0
	var shore := 0
	for bd in fs.bodies:
		area += float(bd["area_m2"])
		shore += (bd["shore"] as PackedInt32Array).size()
	_check("B2 Neues Spiel „Lichtung im Jahreslauf“: der See ist ein Gewässer mit Fischen (%d Gewässer, %.0f m², Ufer %d Spalten), Startbestand %.1f kg = 80 %% der Tragfähigkeit; Bilanz geschlossen" % [fs.bodies.size(), area, shore, fs.start_kg],
		fs.enabled and fs.bodies.size() >= 1 and area > 20.0 and shore > 10 and fs.start_kg > 0.0 and absf(fs.balance_error()) < 1e-12)
	# Modell: Bestand wächst zur Tragfähigkeit, Tod gebucht; leergefischt bleibt leer (keine heimliche Wiederherstellung)
	var m := FishSystem.new()
	m.setup(db.config("ecology").get("fish", {}), 4, 4, 0.5, 25.0, 11.4)
	m.bodies = [{"id": 0, "cols": PackedInt32Array([0]), "area_m2": 100.0, "k_kg": 10.0, "stock_kg": 0.0, "shore": PackedInt32Array([1]), "kind": "see"},
		{"id": 1, "cols": PackedInt32Array([2]), "area_m2": 100.0, "k_kg": 10.0, "stock_kg": 0.0, "shore": PackedInt32Array([3]), "kind": "see"}]
	m.init_stock()
	m.bodies[0]["stock_kg"] = 2.0
	m.start_kg = 2.0 + float(m.bodies[1]["stock_kg"])
	for h in 24 * 32:
		m.step(1.0)
	var s0 := float(m.bodies[0]["stock_kg"])
	var taken := m.take(1, 1000.0)
	for h2 in 24 * 32:
		m.step(1.0)
	_check("B2 Fischbestand: wächst logistisch zur Tragfähigkeit (2 → %.2f kg von 10 kg in einem Spieljahr), Tod gebucht (%.2f kg); ein leergefischtes Gewässer (%.2f kg gefangen) bleibt leer; Bilanz Anfang + Zuwachs − Tod − Fang = Bestand" % [s0, float(m.book["died"]), taken],
		s0 > 6.0 and s0 <= 10.0 and float(m.book["died"]) > 0.0 and float(m.bodies[1]["stock_kg"]) == 0.0 and absf(m.balance_error()) < 1e-9, "Fehler %s" % str(m.balance_error()))
	# Handlung: ein Wesen am Ufer fischt (wiederholt, bis ein Fang gelingt)
	var cr: Creature = ctx.creatures[SaveManager.sorted_keys(ctx.creatures)[0]]
	var spot := fs.nearest_shore(cr.position)
	var sx: int = int(spot["shore"]) % fs.size_x
	var sz: int = int(spot["shore"]) / fs.size_x
	var wx: int = int(spot["water"]) % fs.size_x
	var wz: int = int(spot["water"]) / fs.size_x
	cr.position = Vector3((sx + 0.5) * fs.cell_m, ctx.nav.ground_y(Vector2i(sx, sz)), (sz + 0.5) * fs.cell_m)
	ctx.rebuild_spatial_hash()
	for oid in ctx.creatures:
		if oid != cr.id:
			(ctx.creatures[oid] as Creature).alive = false
	var water := Vector3((wx + 0.5) * fs.cell_m, cr.position.y, (wz + 0.5) * fs.cell_m)
	var stock0 := fs.total_kg()
	var caught := 0.0
	var tries := 0
	var res_codes: Array = []
	while caught <= 0.0 and tries < 30:
		tries += 1
		ctx.executor.cancel(cr.id, "test", "Test")
		var rq := ctx.executor.request(cr.id, "fish", 0, water)
		if not rq["result"].ok:
			res_codes.append(rq["result"].code)
			break
		for i in 12 * 60:
			ctx.executor.step(DT)
			if not ctx.executor.running.has(cr.id):
				break
		caught = float(ctx.ledger.caught_kg)
	var it: FoodItem = ctx.items.get(cr.carried_item_id, null)
	_check("B2 Handlung „fish“ am Ufer: nach %d Versuch(en) ein Fang von %.2f kg – reale Masse aus dem Bestand (%.2f → %.2f kg), getragene Portion Fisch (F004), Nahrungsbilanz „gefangen“ geschlossen; Versuche und Fänge sind eigene Erfahrung" % [tries, caught, stock0, fs.total_kg()],
		caught > 0.0 and it != null and it.food_id == "F004" and absf(it.mass_kg - caught) < 1e-12 and absf(stock0 - caught - fs.total_kg()) < 1e-9
		and absf(ctx.ledger.balance_error(ctx)) < 1e-9 and absf(fs.balance_error()) < 1e-9 and int(fs.skill[cr.id][0]) == tries and int(fs.skill[cr.id][1]) == 1, str(res_codes))
	var far_r := ctx.executor.request(cr.id, "fish", 0, water + Vector3(6, 0, 0))
	_check("B2 Handlung „fish“ wird abgewiesen mit Portion in der Hand bzw. ohne Wasser in Reichweite", not far_r["result"].ok)
	# Entscheidung: hungrig, keine Nahrung bekannt, Ufer nah → Option „fish“ unter den Optionen
	ctx.executor.cancel(cr.id, "test", "Test")
	var held: FoodItem = ctx.items[cr.carried_item_id]
	held.carrier_id = 0                       # Portion abgelegt (bleibt in der Bilanz)
	cr.carried_item_id = 0
	cr.food_memory.clear()
	var e_keep := cr.metabolism.energy_j
	cr.metabolism.energy_j = cr.metabolism.energy_capacity_j * 0.25
	var opts := DecisionSystem.evaluate(cr, ctx)
	cr.metabolism.energy_j = e_keep           # Energiebilanz des Wesens unverändert lassen
	var ids := []
	for o in opts:
		ids.append(str(o["id"]))
	_check("B2 Hungriges Wesen ohne bekannte Nahrung am See: der DecisionSystem bietet „fish“ an (einziger Entscheider)", "fish" in ids, str(ids))
	# Speichern und Laden mitten im Jahr: Bestände, Buchungen und Erfahrung gleich
	_run(life, 30.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_fish.json"
	_remove_with_backups(path)
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var f2: FishSystem = life2.ctx.fish
	var same: bool = bool(lr["ok"]) and f2.enabled and f2.bodies.size() == fs.bodies.size()
	if same:
		for i in fs.bodies.size():
			if _rel(float(fs.bodies[i]["stock_kg"]), float(f2.bodies[i]["stock_kg"])) > 1e-12:
				same = false
	_check("B2 Speichern und Laden: Fischbestände, Buchungen und Erfahrung der Wesen wie gespeichert; Bilanz geschlossen", sv["ok"] and same and absf(f2.balance_error()) < 1e-9
		and f2.skill.has(cr.id) and _rel(float(f2.book["caught"]), float(fs.book["caught"])) < 1e-12, str(lr.get("message", "")))
	_remove_with_backups(path)


# ── AP3 / B3: Nahrung sammeln und lagern ──────────

## Alpha 1.9: kleine Portionen im Vorrat werden zu vollen Bissen, wer etwas nimmt, nimmt eine Handvoll; nichts geht verloren.
func _b3_small_portions(ctx: LifeContext, cr: Creature, st: StoragePlace) -> void:
	var keep := st.contents.duplicate()
	for k in 30:
		var g := ctx.create_item({"food_id": "F001", "kind": "W001", "energy_j_per_kg": 78000.0 * (1.0 if k % 2 == 0 else 1.02), "nutrients_g_per_kg": 20.0}, 0.006 + 0.0001 * k, 0,
			FoodStoreSystem.slot_of(st, k), 0)
		ctx.ledger.god_kg += g.mass_kg
		st.contents.append(g.id)
	var tuber := ctx.create_item({"food_id": "N005", "kind": "P017", "energy_j_per_kg": 36000.0, "nutrients_g_per_kg": 10.0}, 0.012, 0, st.position, 0)
	ctx.ledger.god_kg += 0.012
	st.contents.append(tuber.id)
	var sum := func() -> Array:
		var kg := 0.0
		var j := 0.0
		for id in st.contents:
			var it: FoodItem = ctx.items[int(id)]
			kg += it.mass_kg
			j += it.mass_kg * it.energy_j_per_kg
		return [kg, j, st.contents.size()]
	var a: Array = sum.call()
	var gone := FoodStoreSystem.join_small(ctx, st)
	var b: Array = sum.call()
	var bite := float(ctx.c("food").get("bite_kg", 0.1))
	var biggest := 0.0
	for id in st.contents:
		biggest = maxf(biggest, (ctx.items[int(id)] as FoodItem).mass_kg)
	_check("B3 Kleine Portionen zusammengelegt: %d → %d Portionen, höchstens ein Bissen (%.3f kg), Masse und Energie gleich, Knolle nicht mit Körnern gemischt, Nahrungsbilanz geschlossen" % [int(a[2]), int(b[2]), biggest],
		gone >= 26 and int(b[2]) == int(a[2]) - gone and absf(float(a[0]) - float(b[0])) < 1e-9 and absf(float(a[1]) - float(b[1])) < 1e-3 and biggest <= bite + 1e-9
		and absf(tuber.mass_kg - 0.012) < 1e-12 and tuber.id in st.contents and absf(ctx.ledger.balance_error(ctx)) < 1e-9 and FoodStoreSystem.audit(ctx).is_empty(), "; ".join(FoodStoreSystem.audit(ctx)))
	# Handvoll: ein Körnchen aufnehmen füllt die Hand bis zu einem Bissen
	var small: FoodItem = null
	for k2 in 12:
		var g2 := ctx.create_item({"food_id": "F001", "kind": "W001", "energy_j_per_kg": 78000.0, "nutrients_g_per_kg": 20.0}, 0.006, 0, st.position, 0)
		ctx.ledger.god_kg += 0.006
		st.contents.append(g2.id)
		small = g2
	var c0: Array = sum.call()
	cr.position = Vector3(st.position.x, st.position.y, st.position.z)
	ctx.rebuild_spatial_hash()
	var held0 := cr.carried_item_id
	cr.carried_item_id = 0
	var r := ctx.executor.request(cr.id, "pick_up", small.id)
	for i in 3 * 60:
		ctx.executor.step(DT)
		if not ctx.executor.running.has(cr.id):
			break
	var c1: Array = sum.call()
	_check("B3 Aus dem Vorrat nimmt ein Wesen eine Handvoll: %.0f g statt 6 g (%d Portionen weniger), Bilanz geschlossen" % [small.mass_kg * 1000.0, int(c0[2]) - int(c1[2])],
		r["result"].ok and cr.carried_item_id == small.id and small.mass_kg > 0.06 and small.mass_kg <= bite + 1e-9 and absf(float(c0[0]) - float(c1[0]) - small.mass_kg) < 1e-9 and absf(ctx.ledger.balance_error(ctx)) < 1e-9
		and FoodStoreSystem.audit(ctx).is_empty(), str(r["result"].message))
	# aufräumen: Testportionen wieder herausnehmen
	cr.carried_item_id = held0
	for id in st.contents.duplicate() + [small.id]:
		if not id in keep and ctx.items.has(int(id)):
			ctx.ledger.god_kg -= (ctx.items[int(id)] as FoodItem).mass_kg
			ctx.remove_item(int(id), "Test")


func _t04_stores() -> void:
	var tc := TestClimate.new()
	var tpl := tc._season_template("_test_sommer", 9)     # Sommer, Tag 2
	var life := _env()
	life.new_game(12345, "", tpl)
	var ctx := life.ctx
	var ids := SaveManager.sorted_keys(ctx.creatures)
	var cr: Creature = ctx.creatures[ids[0]]
	for oid in ids:
		if oid != cr.id:
			(ctx.creatures[oid] as Creature).alive = false
	# Vorratsplatz anlegen (durch das Wesen): Lager mit kind „nahrung“, nimmt keine Materialstücke
	var center := ctx.tree_center()
	var st := FoodStoreSystem.create_store(ctx, cr, center)
	var piece := MaterialPiece.new()
	var acc := StorageSystem.check_accept(ctx, st, piece.id) if st != null else ActionResult.fail("x", "x")
	_check("B3 Vorratsplatz: von einem Wesen beim Lebensbaum angelegt (Lager aus Prompt 6B mit kind „nahrung“, %.0f kg Platz, %.1f m vom Baum), nimmt keine Materialstücke an" % [st.capacity_kg if st != null else 0.0, ctx.distance_xz(st.position, center) if st != null else 0.0],
		st != null and st.kind == "nahrung" and st.created_by == cr.id and st.capacity_kg > 50.0 and not acc.ok and ctx.distance_xz(st.position, center) <= 6.5, acc.message)
	# haltbare Quelle (Körner oder Knolle) mit Menge suchen, Wesen davor stellen, mit Vorratsabsicht aufnehmen
	var src: FoodSource = null
	for fid in SaveManager.sorted_keys(ctx.foods):
		var f: FoodSource = ctx.foods[fid]
		if f.amount_kg > 0.02 and FoodStoreSystem.spoil_rate(ctx, f.food_id) <= 0.01:
			src = f
			break
	if src == null:
		_check("B3 haltbare Nahrung (Körner, Knollen) im Sommer vorhanden", false)
		return
	sc.place(life, cr, src.position)
	cr.position = Vector3(src.position.x + 0.4, cr.position.y, src.position.z)
	cr.food_memory[src.id] = {"pos": [src.position.x, src.position.y, src.position.z], "available_kg": src.available_kg(), "seen_t": ctx.now(), "kind": src.kind}
	var hunger := cr.metabolism.hunger()
	var free := 1.0 - smoothstep(0.3, 0.9, hunger)
	var opt := FoodStoreSystem.option_store(cr, ctx, minf(hunger, 0.2), free)
	_check("B3 Option „Vorrat anlegen“ im Sommer: Wesen nicht hungrig, Vorrat unter dem Ziel, haltbare Nahrung (%s) bekannt" % src.display_name,
		not opt.is_empty() and int(opt.get("source", 0)) == src.id and float(opt["u"]) > 0.0, str(opt))
	var r := FoodStoreSystem.execute_store(cr, opt, ctx, center)
	for i in 4 * 60:
		ctx.executor.step(DT)
		if not ctx.executor.running.has(cr.id):
			break
	var carried: FoodItem = ctx.items.get(cr.carried_item_id, null)
	_check("B3 Aufnehmen mit Vorratsabsicht: die getragene Portion ist fürs Einlagern bestimmt; Option „Vorrat“ führt das Einlagern zu Ende",
		r["ok"] and carried != null and int(cr.social.get("store_item", 0)) == carried.id and not FoodStoreSystem.option_store(cr, ctx, 0.2, free).is_empty(), str(r))
	# zum Vorrat tragen und einlagern (Handlungen move_to, deposit_food)
	var kg0 := carried.mass_kg if carried != null else 0.0
	# zum Vorrat getragen (Weg wie jede Bewegung über move_to; hier gesetzt): im Bereich legt deposit_food ab
	var sc_col := ctx.nav.world_to_col(st.position)
	cr.position = Vector3(st.position.x, ctx.nav.ground_y(sc_col), st.position.z)
	ctx.rebuild_spatial_hash()
	var r2 := FoodStoreSystem.execute_store(cr, {"id": "store_food"}, ctx, center)
	for i in 3 * 60:
		ctx.executor.step(DT)
		if not ctx.executor.running.has(cr.id):
			break
	var u := FoodStoreSystem.used(ctx, st)
	_check("B3 Einlagern: Portion (%.2f kg) liegt im Vorrat #%d am Boden (Inhalt %d, %.2f kg), nicht mehr getragen; Nahrungsbilanz geschlossen; Prüfung der Vorräte ohne Befund" % [kg0, st.id, int(u["count"]), float(u["kg"])],
		r2["ok"] and cr.carried_item_id == 0 and int(u["count"]) == 1 and absf(float(u["kg"]) - kg0) < 1e-9 and absf(ctx.ledger.balance_error(ctx)) < 1e-9 and FoodStoreSystem.audit(ctx).is_empty(),
		"; ".join(FoodStoreSystem.audit(ctx)))
	# Verderb: Körner halten, Beeren nicht (je Biotag)
	var iid: int = int(st.contents[0]) if not st.contents.is_empty() else 0
	var it: FoodItem = ctx.items.get(iid, null)
	var m0 := it.mass_kg if it != null else 0.0
	var berry := ctx.create_item({"food_id": "N001", "kind": "P007", "energy_j_per_kg": 45000.0, "nutrients_g_per_kg": 60.0}, 0.3, 0, st.position + Vector3(0.6, 0, 0.6), 0)
	ctx.ledger.god_kg += 0.3          # Testportion als Zufuhr gebucht
	var spoiled0 := ctx.ledger.spoiled_kg
	FoodStoreSystem.spoil(ctx, 11.4)
	var rate := FoodStoreSystem.spoil_rate(ctx, it.food_id) if it != null else 0.0
	_check("B3 Verderb je Biotag und Nahrung: in einem Spieltag (11,4 Biotage) verliert %s %.1f %% (erwartet %.1f %%), Beeren %.0f %%; verdorben gebucht, Nahrungsbilanz geschlossen" % [it.food_id if it != null else "-", 100.0 * (1.0 - it.mass_kg / maxf(1e-9, m0)) if it != null else 0.0, 100.0 * (1.0 - exp(-rate * 11.4)), 100.0 * (1.0 - berry.mass_kg / 0.3)],
		it != null and absf(it.mass_kg - m0 * exp(-rate * 11.4)) < 1e-9 and berry.mass_kg < 0.3 * 0.8 and ctx.ledger.spoiled_kg > spoiled0 and absf(ctx.ledger.balance_error(ctx)) < 1e-9)
	_b3_small_portions(ctx, cr, st)
	# Aus dem Vorrat essen: hungrig, nichts Bekanntes, Vorrat gesehen → Option „fetch_store“
	StorageSystem.perceive(cr, ctx, 30.0)
	cr.food_memory.clear()
	var e_keep := cr.metabolism.energy_j
	var season := ctx.day_night.calendar.season_index(ctx.now()) if ctx.day_night.seasons else 3
	var sc_cfg: Dictionary = ctx.ecology_cfg("stores")
	var eat_keep: Array = (sc_cfg.get("eat_seasons", [3, 0]) as Array).duplicate()
	cr.metabolism.energy_j = cr.metabolism.energy_capacity_j * 0.25
	sc_cfg["eat_seasons"] = [3, 0] if season != 3 and season != 0 else [1, 2]      # Jahreszeit ohne Essen aus dem Vorrat
	var oids0 := _option_ids(DecisionSystem.evaluate(cr, ctx))
	sc_cfg["eat_seasons"] = [season]                                                # Jahreszeit mit Essen aus dem Vorrat
	var oids1 := _option_ids(DecisionSystem.evaluate(cr, ctx))
	sc_cfg["eat_seasons"] = [3, 0] if season != 3 and season != 0 else [1, 2]
	cr.metabolism.energy_j = cr.metabolism.energy_capacity_j * 0.1                 # kritischer Hunger
	var oids2 := _option_ids(DecisionSystem.evaluate(cr, ctx))
	sc_cfg["eat_seasons"] = eat_keep
	cr.metabolism.energy_j = e_keep
	_check("B3 Hungriges Wesen ohne bekannte Nahrung kennt den Vorrat: Option „fetch_store“ (aus dem Vorrat essen) im Winter und Frühling (%s), nicht in Sommer und Herbst (%s), in Not (kritischer Hunger) immer (%s)" % [str("fetch_store" in oids1), str("fetch_store" in oids0), str("fetch_store" in oids2)],
		"fetch_store" in oids1 and not "fetch_store" in oids0 and "fetch_store" in oids2, "%s | %s | %s" % [str(oids1), str(oids0), str(oids2)])
	# Speichern und Laden: Vorrat mit Art und Inhalt (eigenes Spiel auf „Lichtung im Jahreslauf“ – Spielstände laden nur
	# Vorlagen aus data/maps)
	var lj := _env()
	lj.new_game(12345, "lichtung_jahreslauf")
	var cj: Creature = lj.ctx.creatures[SaveManager.sorted_keys(lj.ctx.creatures)[0]]
	var sj := FoodStoreSystem.create_store(lj.ctx, cj, lj.ctx.tree_center())
	var fj: FoodSource = null
	for fid in SaveManager.sorted_keys(lj.ctx.foods):
		if (lj.ctx.foods[fid] as FoodSource).amount_kg > 0.05:
			fj = lj.ctx.foods[fid]
			break
	cj.position = Vector3(fj.position.x + 0.4, fj.position.y, fj.position.z)
	cj.social["store_intent"] = true
	lj.ctx.executor.request(cj.id, "pick_up", fj.id)
	for i in 3 * 60:
		lj.ctx.executor.step(DT)
	cj.position = Vector3(sj.position.x, sj.position.y, sj.position.z)
	lj.ctx.executor.request(cj.id, "deposit_food", sj.id)
	for i in 3 * 60:
		lj.ctx.executor.step(DT)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_stores.json"
	_remove_with_backups(path)
	var sv: Dictionary = SaveManager.save(lj, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var st2: StoragePlace = life2.ctx.storages.get(sj.id, null)
	_check("B3 Speichern und Laden: Vorratsplatz mit Art „nahrung“ und eingelagerter Portion wie gespeichert; Prüfung ohne Befund", sv["ok"] and lr["ok"] and st2 != null and st2.kind == "nahrung"
		and sj.contents.size() == 1 and st2.contents == sj.contents and life2.audit().is_empty(), str(lr.get("message", "")) + " " + "; ".join(life2.audit()))
	_remove_with_backups(path)
	# Kräfte sparen (nur Kreislauf): hungriges Wesen bewertet Erkunden niedriger und Ruhe höher
	cr.metabolism.energy_j = cr.metabolism.energy_capacity_j * 0.35
	var o2 := DecisionSystem.evaluate(cr, ctx)
	cr.metabolism.energy_j = e_keep
	var rest_part := 0.0
	for o in o2:
		if str(o["id"]) == "rest":
			rest_part = float(o["parts"].get("kräfte_sparen", 0.0))
	_check("B4 Kräfte sparen im Jahreslauf: hungriges Wesen ruht eher (Anteil „kräfte_sparen“ %.2f an der Ruhe), Erkunden und Annäherung sind gedämpft" % rest_part, rest_part > 0.05)


# ── AP4 / A7: Plan 1.5, O8 ─────────────────────────

func _t05_save_first_minute() -> void:
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_o8.json"
	_remove_with_backups(path)
	var sv: Dictionary = SaveManager.save(life, path)
	var txt := FileAccess.get_file_as_string(path)
	var doc: Dictionary = JSON.parse_string(txt.substr(txt.find("\n") + 1))
	var sec: Dictionary = doc["modules"]["ecology.plants"]
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	_run(life2, 2.0)
	_check("A7 Plan 1.5 O8: Speichern vor dem ersten gerechneten Abschnitt schreibt den leeren Nahbereich als \"\" (keine Meldung „Condition ret.is_empty()“); der Spielstand lädt und rechnet weiter ohne Befund",
		sv["ok"] and str(sec.get("eco_near_b64", "x")) == "" and lr["ok"] and life2.audit().is_empty(), "%s %s" % [str(sec.get("eco_near_b64", "x")).substr(0, 20), "; ".join(life2.audit())])
	_remove_with_backups(path)


# ── B4 / Plan F9: Startbevölkerung an die Tragfähigkeit gekoppelt ──

func _t06_carrying() -> void:
	var carrying: Dictionary = db.config("ecology").get("carrying", {})
	var need := float(carrying.get("need_kj_per_creature_year", 0.0))
	var small := PopulationSpawner.start_count(50, "testkarte", EcologySystem.CYCLE, {"need_kj_per_creature_year": need, "measured_supply_kj_year": {"testkarte": need * 20.5}})
	var stat := PopulationSpawner.start_count(50, "testkarte", EcologySystem.STATIC, {"need_kj_per_creature_year": need, "measured_supply_kj_year": {"testkarte": need * 20.5}})
	var none := PopulationSpawner.start_count(50, "unbekannt", EcologySystem.CYCLE, carrying)
	_check("B4 Tragfähigkeit: Karte mit gemessenem Angebot für 20,5 Wesen startet mit %d Wesen (Profil kreislauf); im Profil statisch und ohne Messung bleibt es bei 50 (Bedarf %.0f kJ je Wesen und Jahr aus dem gemessenen Energiehaushalt)" % [int(small["count"]), need],
		need > 0.0 and int(small["count"]) == 20 and int(small["capacity"]) == 20 and int(stat["count"]) == 50 and int(stat["capacity"]) == -1 and int(none["count"]) == 50)
	var lj := PopulationSpawner.start_count(50, "lichtung_jahreslauf", EcologySystem.CYCLE, carrying)
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	var sp := int(db.config("life_tree").get("start_population", 3))
	_check("B4 „Lichtung im Jahreslauf“: gemessenes Angebot %.0f kJ im Jahr trägt %d Wesen (Ereignis „carrying_capacity“); seit Alpha 1.6 beginnt das neue Spiel nach Entscheidung D21 mit %d Wesen (Ereignis „start_population“)" % [float(lj["supply_kj"]), int(lj["capacity"]), life.ctx.creatures.size()],
		int(lj["capacity"]) >= 50 and life.ctx.creatures.size() == sp and _has_event(life, "carrying_capacity") and _has_event(life, "start_population"))
	var lf := _env()
	lf.sim.settings["fixed_population"] = true
	lf.new_game(12345, "lichtung_jahreslauf")
	_check("B4 Mit ausdrücklich fester Bevölkerung (Einstellung fixed_population) bleibt es bei der Tragfähigkeit: %d Wesen (genau 50, Abnahme A1 von Alpha 1.5.1)" % lf.ctx.creatures.size(),
		lf.ctx.creatures.size() == 50 and not _has_event(lf, "start_population"))


func _option_ids(opts: Array) -> Array:
	var out := []
	for o in opts:
		out.append(str(o["id"]))
	return out


func _has_event(life: LifeSimulation, type: String) -> bool:
	for e in life.sim.event_log.all_entries():
		if str(e.get("type", "")) == type:
			return true
	return false


# ── AP4: schnellere Wahrnehmung mit demselben Ergebnis, kein Speicherleck ───

func _t07_perception_speed() -> void:
	var life := _env()
	life.sim.settings["fixed_population"] = true      # Alpha 1.6 (D21): ausdrücklich 50 Wesen, wie bei Alpha 1.5.1
	life.new_game(12345, "lichtung_jahreslauf")
	_run(life, 30.0)
	var ctx := life.ctx
	_check("Die Beobachterliste des letzten Ereignisses wächst nicht mit der Spielzeit (nach 30 s %d Einträge, höchstens so viele wie Wesen)" % ctx.last_observers.size(),
		int(ctx.observation_stats.get("observations", 0)) > ctx.creatures.size() and ctx.last_observers.size() <= ctx.creatures.size())
	# 100 Portionen an einem Ort neben einem Wesen: gemerkte Strahlen = neu gerechnete Strahlen
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var pos := cr.position + Vector3(1.5, 0, 0)
	for i in 100:
		var it := FoodItem.new()
		it.id = 900000 + i
		it.position = pos
		it.mass_kg = 0.1
		ctx.items[it.id] = it
	var bad := 0
	for id in ids:
		var c: Creature = ctx.creatures[int(id)]
		Perception.scan(c, ctx)
		Perception.scan(c, ctx)              # zweiter Blick von derselben Stelle: aus den gemerkten Strahlen
		var fast := c.visible_food.duplicate()
		c.sight_eye = Vector3.INF            # alles neu rechnen
		Perception.scan(c, ctx)
		if fast != c.visible_food:
			bad += 1
	var seen_items := cr.visible_food.filter(func(x): return int(x) >= 900000).size()
	_check("Gemerkte Sichtstrahlen geben bei allen %d Wesen dasselbe Ergebnis wie neu gerechnete (%d abweichend; %d von 100 Portionen am selben Ort gesehen)" % [ids.size(), bad, seen_items],
		bad == 0 and seen_items == 100)
	# Geländeänderung macht die gemerkten Strahlen ungültig: eine Wand zwischen Auge und Portionen
	var eye_y := cr.position.y + 0.75
	var w0 := ctx.terrain.world_to_cell(Vector3(cr.position.x + 0.75, cr.position.y + 0.1, cr.position.z))
	var stone := ctx.terrain.type_id("stone")
	for dy in 4:
		for dz in range(-1, 2):
			ctx.terrain.set_material(w0 + Vector3i(0, dy, dz), stone)
	Perception.scan(cr, ctx)
	var after := cr.visible_food.filter(func(x): return int(x) >= 900000).size()
	_check("Eine neue Wand (Augenhöhe %.2f m) verdeckt die Portionen sofort: %d → %d gesehen" % [eye_y, seen_items, after], after == 0)
	# Auswahl der nächsten Quellen gegen eine einfache Nachrechnung
	var wrong := 0
	for id in ids:
		var eye := (ctx.creatures[int(id)] as Creature).position + Vector3(0, 0.75, 0)
		var all: Array = []
		for fid in ctx.foods:
			var d := eye.distance_to((ctx.foods[fid] as FoodSource).position + Vector3(0, 0.3, 0))
			if d <= 10.0:
				all.append([fid, d])
		all.sort_custom(func(a, b): return a[1] < b[1] if a[1] != b[1] else a[0] < b[0])
		var want: Array = all.slice(0, 40).map(func(x): return x[0])
		want.sort()
		if want != Perception.food_candidates(ctx, eye, 10.0, 40):
			wrong += 1
	_check("Die 40 nächsten Nahrungsquellen stimmen bei allen Wesen mit der einfachen Nachrechnung überein (%d abweichend)" % wrong, wrong == 0)
