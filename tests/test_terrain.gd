class_name TestTerrain
extends RefCounted
## Abnahmetests Alpha 1.4 – Gelände und Geologie (Plan und Aufgabenliste: docs/plan_alpha_1_4.md).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.3 (Format 6, vor jeder Codeänderung von 1.4 erzeugt) bleiben ladbar.

const DT := 1.0 / 60.0
## [Datei, Bezeichnung, Kartenvorlage, Klimaprofil, mit Meer]
const FIXTURES_13 := [["save_v6_alpha13.json", "normales Spiel", "lichtung", "gleichmaessig", false],
	["save_v6_alpha13_werkstatt.json", "Testwerkstatt", "lichtung", "gleichmaessig", false],
	["save_v6_alpha13_werkzeugkette.json", "Werkzeugkette mitten in einer Kette", "lichtung", "gleichmaessig", false],
	["save_v6_alpha13_insel.json", "Insel mit Jahreslauf und Gezeiten", "insel", "jahreslauf", true]]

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
	for f in [_t01_fixtures_alpha13]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Gelände-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		f.call()
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Gelände, Geologie] " + name, "ok": ok, "detail": detail})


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


# ── AP0 / Q1: echte Prüflinge aus Alpha 1.3 ───────

func _t01_fixtures_alpha13() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	for fx in FIXTURES_13:
		var label := str(fx[1])
		var path := "user://saves/_test_alpha13_%s.json" % label.replace(" ", "_")
		_remove_with_backups(path)
		DirAccess.copy_absolute(ProjectSettings.globalize_path("res://tests/fixtures/" + str(fx[0])), ProjectSettings.globalize_path(path))
		var orig := FileAccess.get_file_as_string(path)
		var head: Dictionary = JSON.parse_string(orig.substr(0, orig.find("\n")))
		var doc: Dictionary = JSON.parse_string(orig.substr(orig.find("\n") + 1))
		var raw := SaveManager.flat(doc)
		var life := _env()
		var calls := PopulationSpawner.spawn_calls
		var r := SaveManager.load_into(life, path)
		var mig_from := int(r.get("migrated_from", 0))
		var backup_ok := mig_from == 0 or FileAccess.get_file_as_string(str(r.get("backup", ""))) == orig
		var mods: Dictionary = doc["modules"]
		var with_sea: bool = fx[4]
		_check("Q1 Spielstand Alpha 1.3 (%s, echter Prüfling Format 6): lädt; Abschnitte „time.sky“ und „world.climate“ vorhanden, Gezeiten nur mit Meer; bei Migration Original unverändert gesichert; Spawner nicht aufgerufen" % label,
			r["ok"] and int(head["format_version"]) == 6 and str(raw["game_version"]) == "alpha-1.3" and mods.has("time.sky") and mods.has("world.climate")
			and (mods["world.climate"] as Dictionary).has("tide") == with_sea and backup_ok and PopulationSpawner.spawn_calls == calls and str(doc["meta"]["map_id"]) == str(fx[2]),
			str(r.get("message", "")).substr(0, 220))
		if not r["ok"]:
			_remove_with_backups(path)
			continue
		var ctx := life.ctx
		var cm: ClimateModule = life.modules.get_module("world.climate")
		_check("Q1 Spielstand Alpha 1.3 (%s): Klimaprofil „%s“ wie gespeichert, Zeit wie gespeichert%s" % [label, str(fx[3]), ", Gezeitengebiet und Pegel wieder da" if with_sea else ""],
			ctx.day_night.profile == str(fx[3]) and ctx.now() == float(mods["core"]["time_s"]) and cm.tide.enabled == with_sea
			and (not with_sea or (cm.tide.domain_count > 0 and absf(cm.tide.level_m - float(mods["world.climate"]["tide"]["level_m"])) < 1e-9 and life.world.water.frozen.size() == life.world.water.amount.size())),
			"%s | Meer %s" % [ctx.day_night.profile, str(cm.tide.enabled)])
		var snap := SaveManager.snapshot(life)
		var diffs: Array = []
		for k in ["foods", "items", "ledger", "material_pieces", "assemblies", "heaters", "storages", "structures", "social", "interventions", "communication", "workshop"]:
			var d := TestTechnology.first_diff(TestWorldLarge._n(raw.get(k)), TestWorldLarge._n(snap.get(k)), k)
			if d != "":
				diffs.append(d)
		_check("Q1 Spielstand Alpha 1.3 (%s): geladener Zustand = Datei (Nahrung, Gegenstände, Bilanz, Material, Lager, Bauwerke, Soziales, Gespräche)" % label, diffs.is_empty(), "; ".join(diffs).substr(0, 300))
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
		_check("Q1 Spielstand Alpha 1.3 (%s): läuft 5 s weiter ohne Befund der Konsistenzprüfung" % label, problems.is_empty() and alive2 <= alive and alive2 >= alive - 1, "; ".join(problems).substr(0, 200))
		_remove_with_backups(path)
