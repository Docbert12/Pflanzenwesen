class_name TestEcology
extends RefCounted
## Abnahmetests Alpha 1.5 – Ökosystem I: Pflanzen und Pilze (Plan und Aufgabenliste: docs/plan_alpha_1_5.md).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.4 (Format 6, vor jeder Codeänderung von 1.5 erzeugt) bleiben ladbar.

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
	for f in [_t01_fixtures_alpha14]:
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
