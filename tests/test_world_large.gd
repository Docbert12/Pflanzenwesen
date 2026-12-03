class_name TestWorldLarge
extends RefCounted
## Abnahmetests Alpha 1.2 – Große Welt I (Plan und Aufgabenliste: docs/plan_alpha_1_2.md).
## Die Datei wächst mit jedem Arbeitspaket; jede neue Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.1 (Format 6, vor jeder Codeänderung von 1.2 erzeugt) bleiben ladbar
## und laufen weiter (Abnahme A5, Weltarchitektur §17.15). Bei einer späteren Formatänderung werden sie
## migriert; dann muss das Original unverändert gesichert sein.

const DT := 1.0 / 60.0
const FIXTURES_V6 := [["save_v6_alpha11.json", "normales Spiel"], ["save_v6_alpha11_werkstatt.json", "Testwerkstatt"], ["save_v6_alpha11_werkzeugkette.json", "Werkzeugkette mitten in einer Kette"]]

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
	for f in [_t01_fixtures_v6]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Welt-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		f.call()
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Große Welt] " + name, "ok": ok, "detail": detail})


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


static func _n(v):
	return JSON.parse_string(JSON.stringify(v, "", true, true))


static func _remove_with_backups(path: String) -> void:
	for ext in ["", ".bak", ".v6.vor_migration"]:
		if FileAccess.file_exists(path + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ext))


# ── AP0 / A5: Spielstände aus Alpha 1.1 ───────────

func _t01_fixtures_v6() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	for fx in FIXTURES_V6:
		var label := str(fx[1])
		var path := "user://saves/_test_v6_%s.json" % label.replace(" ", "_")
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
		_check("A5 Spielstand Alpha 1.1 (%s, echter Prüfling Format 6): lädt; bei Migration Original unverändert gesichert; Spawner nicht aufgerufen" % label,
			r["ok"] and int(head["format_version"]) == 6 and str(raw["game_version"]) == "alpha-1.1" and backup_ok and PopulationSpawner.spawn_calls == calls,
			str(r.get("message", "")).substr(0, 220))
		if not r["ok"]:
			_remove_with_backups(path)
			continue
		var ctx := life.ctx
		var snap := SaveManager.snapshot(life)
		var diffs: Array = []
		for k in ["foods", "items", "ledger", "material_pieces", "assemblies", "heaters", "storages", "structures", "social", "interventions", "communication", "workshop"]:
			var d := TestTechnology.first_diff(_n(raw.get(k)), _n(snap.get(k)), k)
			if d != "":
				diffs.append(d)
		# Ladeverhalten (kein Teil des Formats): laufende Handlungen werden kontrolliert abgebrochen,
		# laufende Versuche als „unterbrochen“ beendet. Verglichen werden Anzahl, Nummern und alle beendeten Versuche.
		var rexp: Dictionary = raw.get("experiments", {})
		var sexp: Dictionary = snap.get("experiments", {})
		var ea: Array = _n(rexp.get("records", []))
		var eb: Array = _n(sexp.get("records", []))
		var exp_ok := ea.size() == eb.size() and int(rexp.get("next_id", -1)) == int(sexp.get("next_id", -2))
		for i in mini(ea.size(), eb.size()):
			var a_rec: Dictionary = ea[i]
			var b_rec: Dictionary = eb[i]
			if float(a_rec.get("ended_t", -1.0)) >= 0.0 and TestTechnology.first_diff(a_rec, b_rec, "Versuch") != "":
				exp_ok = false
			if int(a_rec["id"]) != int(b_rec["id"]):
				exp_ok = false
		if not exp_ok:
			diffs.append("Versuche weichen ab")
		var ca: Array = _n(raw.get("creatures", []))
		var cb: Array = _n(snap.get("creatures", []))
		for arr in [ca, cb]:
			for e in arr:
				e.erase("last_result")
				e.erase("next_decision_t")
				e["mind"]["tech"].erase("experiment_id")
				e["mind"]["tech"].erase("next_experiment_t")
				e["mind"]["tech"].erase("hypotheses")
		var dc := TestTechnology.first_diff(ca, cb, "creatures")
		if dc != "":
			diffs.append(dc)
		_check("A5 Spielstand Alpha 1.1 (%s): Wesen, Nahrung, Gegenstände, Verbünde, Lager, Bauwerke, Versuche, Gespräche, Eingriffe inhaltlich unverändert" % label,
			diffs.is_empty(), str(diffs.slice(0, 3)))
		var rsim: Dictionary = raw.get("simulation", {})
		var rworld: Dictionary = raw.get("world", {})
		var rsim_rng: Dictionary = rsim.get("sim_rng", {})
		_check("A5 Spielstand Alpha 1.1 (%s): Zeit, Takte, nächste ID, Zufallszustand, Gelände (Prüfsumme) und Wassermenge erhalten; Karte „lichtung“; Prüfung ohne Befund" % label,
			ctx.now() == float(rsim.get("time_s", -1.0)) and life.sim.clock.tick_count == int(rsim.get("tick_count", -1))
			and life.sim.registry.next_id() == int(rsim.get("registry_next_id", -1)) and str(life.sim.rng.state) == str(rsim_rng.get("state", ""))
			and life.world.data.hash_sha256() == str(rworld.get("current_hash", "")) and absf(life.world.water.total() - float(rworld.get("water_total_m3", -1.0))) < 1e-9
			and life.map.id == "lichtung" and life.audit().is_empty(), str(life.audit().slice(0, 2)))
		if str(fx[0]).contains("werkzeugkette"):
			var cr := WorkChainScene.actor(life)
			var wc: WorkChain = ctx.work.active(cr)
			var rwork: Dictionary = raw.get("work", {})
			var rchains: Array = rwork.get("chains", [])
			var raw_chain: Dictionary = rchains[0] if not rchains.is_empty() else {}
			_check("A5 Spielstand Alpha 1.1 (Werkzeugkette): die laufende Kette ist nach dem Laden weiter aktiv (gleiches Ziel, gleiche Kette)",
				wc != null and str(wc.goal) == str(raw_chain.get("goal", "")) and int(wc.id) == int(raw_chain.get("id", -1)), "Kette %s" % (str(wc.goal) if wc != null else "fehlt"))
			for i in int(420.0 / DT):
				life.step(DT)
				if ctx.work.active(cr) == null:
					break
			var all := ctx.work.of_creature(cr.id)
			_check("A5 Spielstand Alpha 1.1 (Werkzeugkette): die übernommene Kette wird zu Ende geführt (Steinreihe fertig)",
				not all.is_empty() and str((all[0] as WorkChain).status) == "abgeschlossen" and life.audit().is_empty(),
				"Status %s" % (str((all[0] as WorkChain).status) if not all.is_empty() else "–"))
		else:
			_run(life, 10.0)
		var sv := SaveManager.save(life, path)
		var life2 := _env()
		var r2 := SaveManager.load_into(life2, path)
		var text2 := FileAccess.get_file_as_string(path)
		var body2: Dictionary = JSON.parse_string(text2.substr(text2.find("\n") + 1))
		_check("A5 Spielstand Alpha 1.1 (%s): weitergespielt, im aktuellen Format gespeichert und ohne Migration wieder geladen; Prüfung ohne Befund" % label,
			sv["ok"] and r2["ok"] and int(r2.get("migrated_from", 0)) == 0 and int(body2["format_version"]) == SaveSchema.FORMAT_VERSION
			and life2.audit().is_empty() and life2.ctx.creatures.size() == ctx.creatures.size(), str(r2.get("message", "")))
		_remove_with_backups(path)
