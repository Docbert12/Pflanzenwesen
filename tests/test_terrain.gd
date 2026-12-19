class_name TestTerrain
extends RefCounted
## Abnahmetests Alpha 1.4 – Gelände und Geologie (Plan und Aufgabenliste: docs/plan_alpha_1_4.md).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.3 (Format 6, vor jeder Codeänderung von 1.4 erzeugt) bleiben ladbar.
## AP1: Blockmaterialien – Materialdateien mit Quellen, angehängte Blocktypen, Masse je Zelle aus dem Material.

const DT := 1.0 / 60.0
## [Datei, Bezeichnung, Kartenvorlage, Klimaprofil, mit Meer]
## Blocktypen bis Alpha 1.3 – Nummer und Schlüssel dürfen sich nie ändern (Spielstände speichern die Nummern).
const TYPES_13 := ["air", "soil", "grass", "stone", "wood", "plant_fiber", "copper", "root_bed", "bedrock"]
## In Alpha 1.4 angehängte Blocktypen (E2), in dieser Reihenfolge ab Nummer 9.
const TYPES_14 := ["sand", "gravel", "clay", "limestone", "ore_rock"]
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
	for f in [_t01_fixtures_alpha13, _t02_block_materials]:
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


# ── AP1 / M1a–M1c: Blockmaterialien ───────

func _terrain_materials(life: LifeSimulation) -> TerrainMaterials:
	var tm := TerrainMaterials.new()
	tm.setup(life.world.palette, life.sim.materials)
	return tm


func _t02_block_materials() -> void:
	var life := _env()
	life.new_game(4711)
	var mats := life.sim.materials
	var pal := life.world.palette
	# M1a: die neuen Materialien sind geladen und nach den Regeln der Materialdateien gültig
	var missing: Array = []
	var ground_errs: Array = []
	for mid in ["soil", "stone", "sand", "gravel", "clay", "limestone", "ore_rock"]:
		var m := mats.get_material(mid)
		if m == null:
			missing.append(mid)
			continue
		ground_errs.append_array(TerrainMaterials.check_ground(m))
	_check("M1a Blockmaterialien: Erde, Fels, Sand, Kies, Lehm/Ton, Kalkstein/Kreide und Erzgestein sind geladen und gültig; ihr Abschnitt „ground“ besteht dieselbe Prüfung wie die übrigen Werte (Zahl oder ausdrücklich nicht anwendbar, Referenzwerte mit Quelle in der Datei)",
		life.sim.init_errors.is_empty() and missing.is_empty() and ground_errs.is_empty(), "fehlt %s | %s | %s" % [str(missing), "; ".join(ground_errs).substr(0, 200), str(life.sim.init_errors).substr(0, 120)])
	# M1a: jede Angabe „reference“ oder „derived“ nennt eine Quelle mit Titel und Adresse; Annahmen sind als ungeprüft markiert
	var src_errs: Array = []
	var n_ref := 0
	var n_assumed := 0
	for mid in TYPES_14:
		var m := mats.get_material(mid)
		if m == null:
			continue
		var by_id: Dictionary = {}
		for s in m.raw.get("sources", []):
			by_id[str(s.get("id", ""))] = s
		var entries: Array = []
		for sec in ["properties", "ground"]:
			for k in (m.raw[sec] as Dictionary):
				if typeof(m.raw[sec][k]) == TYPE_DICTIONARY:
					entries.append([sec + "." + str(k), m.raw[sec][k]])
		for e in entries:
			var kind := str(e[1].get("kind", ""))
			if kind == "reference" or kind == "derived":
				n_ref += 1
				var s: Dictionary = by_id.get(str(e[1].get("source", "")), {})
				if str(s.get("title", "")) == "" or not str(s.get("url", "")).begins_with("https://"):
					src_errs.append("%s %s" % [mid, e[0]])
			elif kind == "assumed":
				n_assumed += 1
				if not bool(e[1].get("unverified", false)):
					src_errs.append("%s %s: Annahme nicht als ungeprüft markiert" % [mid, e[0]])
	_check("M1a Herkunft: jeder Referenzwert der neuen Materialien nennt eine Quelle mit Titel und Adresse aus derselben Datei; jede Annahme ist als ungeprüft markiert",
		src_errs.is_empty() and n_ref >= 25 and n_assumed >= 4, "%d Referenzwerte, %d Annahmen | %s" % [n_ref, n_assumed, "; ".join(src_errs).substr(0, 200)])
	# M1b: die Prüfung erkennt fehlerhafte Angaben (Gegenprobe)
	var bad_results: Array = []
	for variant in ["fehlt", "ohne_quelle", "lose_ohne_winkel", "porenraum", "kein_abschnitt"]:
		var m := MaterialDefinition.new()
		m.id = "probe"
		m.raw = (mats.get_material("sand").raw as Dictionary).duplicate(true)
		match variant:
			"fehlt": (m.raw["ground"] as Dictionary).erase("cohesion_kpa")
			"ohne_quelle": (m.raw["ground"]["porosity"] as Dictionary).erase("source")
			"lose_ohne_winkel": m.raw["ground"]["repose_angle_deg"] = {"value": null, "kind": "not_applicable"}
			"porenraum": m.raw["ground"]["porosity"]["value"] = 1.2
			"kein_abschnitt": m.raw.erase("ground")
		bad_results.append(not TerrainMaterials.check_ground(m).is_empty())
	_check("M1b Gegenprobe: fehlender Wert, Referenzwert ohne Quelle, loses Material ohne Böschungswinkel, Porenraum über 1 und fehlender Abschnitt werden als Fehler gemeldet",
		bad_results == [true, true, true, true, true], str(bad_results))
	# E2: bestehende Blocktypen unverändert, neue hinten angehängt
	var keys: Array = []
	var ids: Array = pal.types.keys()
	ids.sort()
	for id in ids:
		keys.append(str(pal.types[id].get("key", "")))
	var cols: Dictionary = {}
	var new_ok := true
	for i in TYPES_14.size():
		var id: int = 9 + i
		var info: Dictionary = pal.types.get(id, {})
		new_ok = new_ok and str(info.get("material_id", "")) == str(TYPES_14[i]) and bool(info.get("solid", false)) and bool(info.get("editable", false)) and pal.colors[id] != Color.MAGENTA
		cols[pal.colors[id].to_html(false)] = true
	for id in range(1, 9):
		cols[pal.colors[id].to_html(false)] = true
	_check("E2 Blocktypen: die Nummern 0–8 tragen dieselben Schlüssel wie in Alpha 1.3; Sand, Kies, Lehm/Ton, Kalkstein und Erzgestein sind als Nummern 9–13 angehängt, fest, bearbeitbar und haben je eine eigene Farbe",
		ids == range(14) and keys == TYPES_13 + TYPES_14 and new_ok and cols.size() == 13 and pal.errors.is_empty(), "%s | %d Farben" % [str(keys), cols.size()])
	# M1b, M1c: Kennwerte je Blocktyp, Masse je Zelle aus dem Material
	var tm := _terrain_materials(life)
	var soil := pal.id_of("soil")
	var stone := pal.id_of("stone")
	var sand := pal.id_of("sand")
	var gravel := pal.id_of("gravel")
	var clay := pal.id_of("clay")
	var lime := pal.id_of("limestone")
	var ore := pal.id_of("ore_rock")
	var cell: float = life.world.data.cell_size
	_check("M1b Kennwerte je Blocktyp: Boden und Gestein haben Kennwerte (Erde, Gras, Wurzelbeet, Stein, Grundgestein und die fünf neuen), Holz, Pflanzenfaser und Kupfer nicht; Gras und Wurzelbeet sind Erde",
		tm.errors.is_empty() and tm.types() == [soil, pal.id_of("grass"), stone, pal.id_of("root_bed"), pal.id_of("bedrock"), sand, gravel, clay, lime, ore]
		and not tm.has(pal.id_of("wood")) and not tm.has(pal.id_of("copper")) and not tm.has(0) and tm.material_id(pal.id_of("grass")) == "soil", "%s | %s" % [str(tm.types()), str(tm.errors).substr(0, 150)])
	var v: float = cell * cell * cell
	var m_soil := tm.cell_mass_kg(soil, cell)
	var m_stone := tm.cell_mass_kg(stone, cell)
	_check("M1c Masse je Zelle aus dem Material: eine Zelle Erde wiegt Zellvolumen × Dichte der Materialdatei, eine Zelle Stein ebenso – 1 m³ Erde (%.0f kg) ≠ 1 m³ Stein (%.0f kg)" % [m_soil / v, m_stone / v],
		is_equal_approx(m_soil, mats.get_material("soil").density * v) and is_equal_approx(m_stone, mats.get_material("stone").density * v) and m_stone > m_soil * 1.5
		and is_equal_approx(tm.cell_mass_kg(sand, cell), mats.get_material("sand").density * v) and tm.cell_mass_kg(0, cell) == 0.0,
		"Zelle %.2f m: Erde %.1f kg, Stein %.1f kg, Sand %.1f kg" % [cell, m_soil, m_stone, tm.cell_mass_kg(sand, cell)])
	var bulk_ok := true
	for t in tm.types():
		var lv := tm.loose_volume_m3(t, cell)
		bulk_ok = bulk_ok and lv > v and is_equal_approx(tm.loose_density(t) * lv, tm.cell_mass_kg(t, cell))
	_check("M1b Auflockerung: abgebautes Material nimmt mehr Raum ein als gewachsenes (Volumen × (1 + Auflockerung)), die Masse bleibt gleich – für jeden Blocktyp; Fels lockert stärker auf als Sand",
		bulk_ok and tm.loose_volume_m3(stone, cell) > tm.loose_volume_m3(sand, cell), "Sand %.4f m³, Stein %.4f m³ aus %.4f m³" % [tm.loose_volume_m3(sand, cell), tm.loose_volume_m3(stone, cell), v])
	_check("M1b Böschungswinkel und Bindigkeit: Sand und Kies sind lose und ohne Zusammenhalt; Erde und Ton sind bindig und stehen steiler; Fels, Kalkstein und Erzgestein rutschen nicht (kein Böschungswinkel)",
		tm.is_loose(sand) and tm.is_loose(gravel) and not tm.is_loose(soil) and not tm.is_loose(clay) and not tm.is_loose(stone)
		and tm.cohesion_kpa(sand) == 0.0 and tm.cohesion_kpa(gravel) == 0.0 and tm.cohesion_kpa(clay) > tm.cohesion_kpa(soil) and tm.cohesion_kpa(stone) > tm.cohesion_kpa(clay)
		and tm.repose_deg(sand) < tm.repose_deg(gravel) + 0.01 and tm.repose_deg(gravel) < tm.repose_deg(soil) and tm.repose_deg(soil) < tm.repose_deg(clay)
		and is_nan(tm.repose_deg(stone)) and is_nan(tm.repose_deg(lime)) and is_nan(tm.repose_deg(ore)),
		"Böschung Sand %.0f°, Kies %.0f°, Erde %.0f°, Ton %.0f°" % [tm.repose_deg(sand), tm.repose_deg(gravel), tm.repose_deg(soil), tm.repose_deg(clay)])
	var hard: Array = []
	for mid in ["sand", "soil", "gravel", "clay", "limestone", "stone", "ore_rock"]:
		hard.append(mats.get_material(mid).w("hardness", -1.0))
	var sorted_hard := hard.duplicate()
	sorted_hard.sort()
	_check("M1b Festigkeit (Bearbeitungshärte als Spielwert): Sand < Erde < Kies < Ton < Kalkstein < Stein = Erzgestein", hard == sorted_hard and float(hard[0]) > 0.0 and float(hard[5]) == float(hard[6]) and float(hard[4]) < float(hard[5]), str(hard))

