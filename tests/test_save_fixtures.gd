class_name TestSaveFixtures
extends RefCounted
## Echte Prüflinge der Vorversionen ab Alpha 1.5.1 (HANDOVER Abschnitt 3 Regel 9): je Version drei Spielstände aus deren
## unverändertem Code (Lichtung, Lichtung im Jahreslauf, Seenland). Jede neue Version ergänzt eine Zeile in FIXTURES.
## Geprüft: lädt ohne Migration der Formatversion, kein Spawner-Aufruf, geladener Zustand = Datei, läuft ohne Befund weiter.

const DT := 1.0 / 60.0
const FIXTURES := [["alpha-1.5.1", "alpha151"], ["alpha-1.6", "alpha16"]]
const MAPS := [["", "lichtung"], ["_jahreslauf", "lichtung_jahreslauf"], ["_seenland", "seenland"]]
const KEYS := ["foods", "items", "ledger", "material_pieces", "assemblies", "storages", "structures", "social", "interventions",
	"communication", "dig_work", "dig_totals", "dig_build", "dig_props"]

var results: Array = []
var notes: Array = []


func run_all(only: String = "") -> Array:
	results.clear()
	var db := DefinitionDB.new()
	db.load_all()
	var sc := MindScenarios.new(db)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	for fx in FIXTURES:
		if only != "" and not str(fx[1]).contains(only):
			continue
		for m in MAPS:
			print("  Prüfling: %s %s (%.1f s)" % [str(fx[0]), str(m[1]), Time.get_ticks_msec() / 1000.0])
			_one(sc, db, str(fx[0]), "save_v6_%s%s.json" % [str(fx[1]), str(m[0])], str(m[1]))
			sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Prüflinge] " + name, "ok": ok, "detail": detail})


func _one(sc: MindScenarios, db: DefinitionDB, version: String, file: String, map_id: String) -> void:
	var path := "user://saves/_test_%s" % file
	TestClimate._remove_with_backups(path)
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://tests/fixtures/" + file), ProjectSettings.globalize_path(path))
	var orig := FileAccess.get_file_as_string(path)
	var doc: Dictionary = JSON.parse_string(orig.substr(orig.find("\n") + 1))
	var raw := SaveManager.flat(doc)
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
	var calls := PopulationSpawner.spawn_calls
	var r := SaveManager.load_into(life, path)
	var label := "%s, %s" % [version, map_id]
	_check("Spielstand %s: lädt, Version und Karte wie gespeichert, kein neues Wesen erzeugt" % label,
		r["ok"] and str(raw["game_version"]) == version and str(doc["meta"]["map_id"]) == map_id and PopulationSpawner.spawn_calls == calls
		and life.ctx.creatures.size() == (raw["creatures"] as Array).size(), str(r.get("message", "")).substr(0, 300))
	if r["ok"]:
		var snap := SaveManager.snapshot(life)
		var diffs: Array = []
		for k in KEYS:
			if not raw.has(k):
				continue
			var d := TestTechnology.first_diff(TestWorldLarge._n(raw.get(k)), TestWorldLarge._n(snap.get(k)), k)
			if d != "":
				diffs.append(d)
		_check("Spielstand %s: geladener Zustand = Datei (Nahrung, Gegenstände, Bilanz, Material, Lager, Bauwerke, Soziales, Erdarbeiten)" % label,
			diffs.is_empty(), "; ".join(diffs).substr(0, 300))
		for i in int(round(5.0 / DT)):
			life.step(DT)
		var problems := life.audit()
		_check("Spielstand %s: läuft 5 s weiter ohne Befund der Konsistenzprüfung" % label, problems.is_empty(), "; ".join(problems).substr(0, 300))
	TestClimate._remove_with_backups(path)
