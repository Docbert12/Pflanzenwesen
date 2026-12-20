class_name TestFoodSupply
extends RefCounted
## Abnahmetests Alpha 1.5.1 – Nahrung reicht (Plan und Aufgabenliste: docs/plan_alpha_1_5_1.md).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.5 (Format 6, vor jeder Codeänderung von 1.5.1 erzeugt) bleiben ladbar.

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
	for f in [_t01_fixtures_alpha15]:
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
