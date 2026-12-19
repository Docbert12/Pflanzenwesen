class_name TestTerrain
extends RefCounted
## Abnahmetests Alpha 1.4 – Gelände und Geologie (Plan und Aufgabenliste: docs/plan_alpha_1_4.md).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.3 (Format 6, vor jeder Codeänderung von 1.4 erzeugt) bleiben ladbar.
## AP1: Blockmaterialien – Materialdateien mit Quellen, angehängte Blocktypen, Masse je Zelle aus dem Material.
## AP2: Geologie im Generator – Geologiewort je Spalte, Schichten, Sand, Ton, Erz, Funde; alte Regionen ohne Geologie.

const DT := 1.0 / 60.0
## [Datei, Bezeichnung, Kartenvorlage, Klimaprofil, mit Meer]
## Blocktypen bis Alpha 1.3 – Nummer und Schlüssel dürfen sich nie ändern (Spielstände speichern die Nummern).
const TYPES_13 := ["air", "soil", "grass", "stone", "wood", "plant_fiber", "copper", "root_bed", "bedrock"]
## In Alpha 1.4 angehängte Blocktypen (E2), in dieser Reihenfolge ab Nummer 9.
const TYPES_14 := ["sand", "gravel", "clay", "limestone", "ore_rock", "blackstone", "deepstone"]
## Festwerte des Streuwerts GeologyModel.mix (siehe _t03): Abweichung = die Geologie aller Welten wäre eine andere.
const MIX_FIXED := [2836927795, 2639952589, 3675142684, 3199211620]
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
	for f in [_t01_fixtures_alpha13, _t02_block_materials, _t03_geology_rules, _t04_geology_world]:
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
		if str(fx[2]) != "lichtung":
			var again: Dictionary = SaveManager.document(life)
			var reg: Dictionary = (again["regions"] as Dictionary).values()[0] if typeof(again["regions"]) == TYPE_DICTIONARY else again["regions"][0]
			_check("Q1/E9 Region aus Alpha 1.3 (%s): wird mit ihrer Generator-Version 1 erzeugt – ohne Geologie, Grundgelände gleich dem gespeicherten; beim erneuten Speichern bleibt sie Version 1 (die Vorlage selbst hat Version %d mit Profil „%s“)" % [label, MapTemplate.load_id(str(fx[2])).generator_version, MapTemplate.load_id(str(fx[2])).geology_profile],
				life.map.generator_version == 1 and life.map.geology_profile == GeologyModel.NONE and not life.world.data.has_geology() and int(reg.get("generator_version", 0)) == 1
				and MapTemplate.load_id(str(fx[2])).generator_version == 2, "Version %d, Geologie %s" % [life.map.generator_version, str(life.world.data.has_geology())])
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
	for mid in ["soil", "stone", "sand", "gravel", "clay", "limestone", "ore_rock", "blackstone", "deepstone"]:
		var m := mats.get_material(mid)
		if m == null:
			missing.append(mid)
			continue
		ground_errs.append_array(TerrainMaterials.check_ground(m))
	_check("M1a/D15 Blockmaterialien: Erde, Fels, Sand, Kies, Lehm/Ton, Kalkstein/Kreide, Erzgestein, Schwarzstein und Tiefstein sind geladen und gültig; ihr Abschnitt „ground“ besteht dieselbe Prüfung wie die übrigen Werte (Zahl oder ausdrücklich nicht anwendbar, Referenzwerte mit Quelle in der Datei)",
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
		src_errs.is_empty() and n_ref >= 31 and n_assumed >= 12, "%d Referenzwerte, %d Annahmen | %s" % [n_ref, n_assumed, "; ".join(src_errs).substr(0, 200)])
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
	_check("E2/D15 Blocktypen: die Nummern 0–8 tragen dieselben Schlüssel wie in Alpha 1.3; Sand, Kies, Lehm/Ton, Kalkstein, Erzgestein, Schwarzstein und Tiefstein sind als Nummern 9–15 angehängt, fest, bearbeitbar und haben je eine eigene Farbe",
		ids == range(16) and keys == TYPES_13 + TYPES_14 and new_ok and cols.size() == 15 and pal.errors.is_empty(), "%s | %d Farben" % [str(keys), cols.size()])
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
		tm.errors.is_empty() and tm.types() == [soil, pal.id_of("grass"), stone, pal.id_of("root_bed"), pal.id_of("bedrock"), sand, gravel, clay, lime, ore, pal.id_of("blackstone"), pal.id_of("deepstone")]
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
	for mid in ["sand", "soil", "gravel", "clay", "limestone", "stone", "ore_rock", "blackstone", "deepstone"]:
		hard.append(mats.get_material(mid).w("hardness", -1.0))
	var sorted_hard := hard.duplicate()
	sorted_hard.sort()
	_check("M1b/D15 Festigkeit (Bearbeitungshärte als Spielwert): Sand < Erde < Kies < Ton < Kalkstein < Stein = Erzgestein < Schwarzstein < Tiefstein", hard == sorted_hard and float(hard[0]) > 0.0 and float(hard[5]) == float(hard[6]) and float(hard[4]) < float(hard[5])
		and float(hard[6]) < float(hard[7]) and float(hard[7]) < float(hard[8]), str(hard))


# ── AP2 / M2, A11: Geologie im Generator ───────

## Erzeugt eine Landschaftskarte direkt mit dem Generator. side_m > 0: verkleinerte Variante der Vorlage (nur im
## Speicher), version > 0: ältere Generator-Version. Rückgabe: {"gen", "tpl", "pal", "cfg"}.
func _gen_world(map_id: String, side_m: float, seed: int, streamed: bool = false, version: int = 0) -> Dictionary:
	var base := MapTemplate.load_id(map_id)
	var tpl := base.with_cell_size(base.cell_size_m, side_m) if side_m > 0.0 else base
	if version > 0:
		tpl.use_generator_version(version)
	var life := _env()
	var cfg := tpl.world_cfg(life.world_cfg)
	return {"gen": LandscapeGenerator.generate(cfg, life.world.palette, seed, [], streamed), "tpl": tpl, "pal": life.world.palette, "cfg": cfg}


func _t03_geology_rules() -> void:
	# Streuwert: eigene 32-Bit-Rechnung, auf jeder Godot-Version dieselben Zahlen (Festwerte vom 19.12.2026, Godot 4.7.2)
	var got := [GeologyModel.mix(7117, 10, 20, 30, 401), GeologyModel.mix(1, 0, 0, 0, 0), GeologyModel.mix(4294967295 + 5, 383, 95, 383, 409), GeologyModel.mix(3141, 1, 2, 3, 301)]
	_check("A11 Streuwert der Geologie: eigene Ganzzahlrechnung mit festen Ergebnissen (unabhängig von der Godot-Version) und Werten zwischen 0 und 1", got == MIX_FIXED
		and GeologyModel.mix01(7117, 10, 20, 30, 401) >= 0.0 and GeologyModel.mix01(7117, 10, 20, 30, 401) < 1.0, str(got))
	# Schichtaufbau aus Wort + Profil: Wort 0 = Aufbau bis Alpha 1.3
	var gids := PackedInt32Array([8, 3, 1, 9, 10, 11, 12, 13, 14, 15, 0, 0])   # Grundgestein, Stein, Erde, Sand, Kies, Ton, Kalkstein, Erzgestein, Schwarzstein, Tiefstein, Oberkanten (0 = keine tiefen Schichten)
	var old_ok := true
	for h in [2, 5, 12]:
		for soil_d in [1, 3]:
			for y in h + 2:
				var want := 0
				if y < h:
					want = 1
					if y == 0:
						want = 8
					elif y < h - soil_d:
						want = 3
					elif y == h - 1:
						want = 2
				old_ok = old_ok and GeologyModel.cell_type(0, y, h, 2, soil_d, gids) == want
	_check("M2a Schichtaufbau ohne Geologie (Wort 0) = Aufbau bis Alpha 1.3: Grundgestein, Stein, Erde, Oberfläche des Bioms, darüber Luft", old_ok)
	# ein Wort mit allem: Kalkstein, Sanddecke +2, Sandoberfläche, Tonlinse (Tiefe 1, Dicke 2), Bachbett
	var w := GeologyModel.ROCK_LIMESTONE | (GeologyModel.COVER_SAND << 2) | (GeologyModel.TOP_SAND << 4) | (2 << 7) | (1 << 11) | (2 << 14) | GeologyModel.BIT_PLACER
	var col: Array = []
	for y in 13:
		col.append(GeologyModel.cell_type(w, y, 12, 2, 3, gids))
	_check("M2a Schichtaufbau mit Geologie: Grundgestein, Kalkstein, Sanddecke (Bodentiefe 3 + 2), Tonlinse direkt unter der Oberfläche, Sand als Oberfläche, darüber Luft",
		col == [8, 12, 12, 12, 12, 12, 12, 9, 9, 11, 11, 9, 0] and GeologyModel.is_placer(w) and GeologyModel.describe(w)["rock"] == "limestone" and int(GeologyModel.describe(w)["lens_t"]) == 2, str(col))
	# Erzband in Stein: Tiefe 2 unter der Gesteinsoberkante, Dicke 3; Oberfläche Erzgestein
	var w2 := (2 << 17) | (3 << 21) | (GeologyModel.TOP_ORE << 4)
	var col2: Array = []
	for y in 12:
		col2.append(GeologyModel.cell_type(w2, y, 12, 3, 1, gids))
	_check("M2c Erzband: liegt im Stein in der angegebenen Tiefe und Dicke; ein Aufschluss zeigt Erzgestein an der Oberfläche", col2 == [8, 3, 3, 3, 3, 3, 13, 13, 13, 3, 3, 13], str(col2))
	# D15: tiefe Schichten – Tiefstein über dem Grundgestein, darüber Schwarzstein; Oberkanten mit Schwankung
	var gd := PackedInt32Array([8, 3, 1, 9, 10, 11, 12, 13, 14, 15, 9, 5])   # Schwarzstein bis unter Zelle 9, Tiefstein bis unter Zelle 5
	var w3 := GeologyModel.BIT_DEEP | (1 << 25) | (2 << 27)   # Schwarzstein +1, Tiefstein +2
	var col3: Array = []
	for y in 16:
		col3.append(GeologyModel.cell_type(w3, y, 15, 2, 3, gd))
	var runs_ok := true
	for word in [w, w2, w3, w3 | GeologyModel.ROCK_LIMESTONE | (2 << 17) | (3 << 21), GeologyModel.BIT_DEEP]:
		for hh in [3, 9, 15, 40]:
			var runs := GeologyModel.column_runs(word, hh, 2, 3, gd)
			var ya := 0
			for ri in range(0, runs.size(), 2):
				for y in range(ya, runs[ri]):
					runs_ok = runs_ok and GeologyModel.cell_type(word, y, hh, 2, 3, gd) == runs[ri + 1]
				runs_ok = runs_ok and runs[ri] > ya
				ya = runs[ri]
			runs_ok = runs_ok and ya == hh
	_check("D15 Tiefe Schichten: über dem Grundgestein liegt Tiefstein, darüber Schwarzstein, darüber das Gestein des Gebiets, dann Erde und Oberfläche; die Oberkanten schwanken um die Angabe im Geologiewort",
		col3 == [8, 15, 15, 15, 15, 15, 15, 14, 14, 14, 3, 3, 1, 1, 2, 0] and bool(GeologyModel.describe(w3)["deep"]) and int(GeologyModel.describe(w3)["deep_up"]) == 2, str(col3))
	_check("D15 Schichten als Abschnitte (Erzeugung): die Abschnitte einer Spalte ergeben Zelle für Zelle denselben Aufbau wie die Einzelabfrage und decken die Spalte lückenlos ab", runs_ok)
	# Funde: reine Funktion, nur im Wirtsmaterial, Häufigkeit wie im Profil
	var prof := GeologyModel.resolve("schichten")
	var finds: Dictionary = prof["finds"]
	var n := 60000
	var cnt := {}
	var same := true
	for i in n:
		var x := i % 300
		var z := (i / 300) % 300
		var y := 1 + i % 37
		for host in [["limestone", false], ["ore_rock", false], ["clay", false], ["sand", true], ["gravel", true]]:
			var f := GeologyModel.find_at(finds, 4711, x, y, z, str(host[0]), bool(host[1]))
			if f != "":
				var key := "%s:%s" % [str(host[0]), f]
				cnt[key] = int(cnt.get(key, 0)) + 1
		if i < 500:
			same = same and GeologyModel.find_at(finds, 4711, x, y, z, "limestone", false) == GeologyModel.find_at(finds, 4711, x, y, z, "limestone", false)
	var fr := func(key: String) -> float: return float(cnt.get(key, 0)) / float(n)
	var freq_ok: bool = absf(fr.call("limestone:flint") - 0.06) < 0.006 and absf(fr.call("limestone:fossil") - 0.012) < 0.003 and absf(fr.call("ore_rock:malachite") - 0.5) < 0.02
	freq_ok = freq_ok and absf(fr.call("ore_rock:native_copper") - 0.05) < 0.006 and absf(fr.call("clay:ochre") - 0.05) < 0.006
	freq_ok = freq_ok and absf(fr.call("sand:tin_ore") - 0.012) < 0.003 and absf(fr.call("gravel:tin_ore") - 0.012) < 0.003 and absf(fr.call("sand:gold") - 0.003) < 0.0015 and absf(fr.call("gravel:gold") - 0.003) < 0.0015
	var hosts_ok := cnt.size() == 9
	var none := true
	for i in 3000:
		for tk in ["soil", "stone", "grass", "wood", "bedrock"]:
			none = none and GeologyModel.find_at(finds, 4711, i % 77, 1 + i % 30, i / 77, tk, true) == ""
		none = none and GeologyModel.find_at(finds, 4711, i % 77, 1 + i % 30, i / 77, "sand", false) == "" and GeologyModel.find_at(finds, 4711, i % 77, 1 + i % 30, i / 77, "gravel", false) == ""
	_check("M2b–M2d Funde sind Einschlüsse nur im Wirtsmaterial: Feuerstein und Fossilien in Kalkstein, Malachit und gediegenes Kupfer in Erzgestein, Ocker in Ton, Zinnerz und Gold nur in Sand und Kies eines Bachbetts; Erde, Stein, Holz und Strandsand tragen nichts",
		hosts_ok and none, str(cnt))
	_check("M2b–M2d Häufigkeit der Funde wie im Profil (60.000 Zellen je Wirtsmaterial): Feuerstein 6 %, Fossil 1,2 %, Malachit 50 %, gediegenes Kupfer 5 %, Ocker 5 %, Zinnerz 1,2 % (selten), Gold 0,3 % (selten); dieselbe Zelle liefert immer denselben Fund",
		freq_ok and same, "Feuerstein %.3f, Fossil %.4f, Malachit %.3f, Kupfer %.3f, Ocker %.3f, Zinn %.4f/%.4f, Gold %.4f/%.4f" % [fr.call("limestone:flint"), fr.call("limestone:fossil"), fr.call("ore_rock:malachite"), fr.call("ore_rock:native_copper"), fr.call("clay:ochre"), fr.call("sand:tin_ore"), fr.call("gravel:tin_ore"), fr.call("sand:gold"), fr.call("gravel:gold")])
	var kinds := GeologyModel.find_kinds()
	var kinds_ok := true
	for k in kinds:
		var fk: Dictionary = kinds[k]
		var m: float = GeologyModel.find_mass_kg(str(k), 4711, 3, 4, 5)
		kinds_ok = kinds_ok and str(fk.get("name", "")) != "" and _env().sim.materials.has_material(str(fk.get("model_material", ""))) and m >= float(fk["mass_kg"][0]) and m <= float(fk["mass_kg"][1])
	_check("M2d Fundarten: Feuersteinknolle, Fossil, Malachit, gediegenes Kupfer, Ocker, Zinnerz und Gold sind beschrieben (Name, Wirtsmaterial, Physikmaterial des Stücks, Massenspanne); die Masse eines Fundes liegt in der Spanne",
		kinds_ok and kinds.size() == 7 and kinds.has("fossil") and str(kinds["native_copper"]["model_material"]) == "copper", str(kinds.keys()))
	# Vorlagen: Profil und Regeln
	var errs_unknown := GeologyModel.check("gibtsnicht", {})
	var errs_key := GeologyModel.check("schichten", {"shore": {"sand_hoch": 1.0}})
	var errs_type := GeologyModel.check("schichten", {"shore": {"sand_above_m": "viel"}})
	var errs_p := GeologyModel.check("schichten", {"finds": {"limestone": [{"id": "flint", "p": 0.8}, {"id": "fossil", "p": 0.5}]}})
	var errs_kind := GeologyModel.check("schichten", {"finds": {"limestone": [{"id": "diamant", "p": 0.1}]}})
	var bad := MapTemplate.new()
	bad.id = "probe"
	bad.raw = (MapTemplate.load_id("waldtal").raw as Dictionary).duplicate(true)
	bad.raw["id"] = "probe"
	bad.raw["generator_version"] = 1
	bad._read()
	_check("M2a Geologieprofil der Vorlage wird geprüft: unbekanntes Profil, unbekannter Wert, falscher Typ, Fundwahrscheinlichkeiten über 1, unbekannte Fundart und ein Profil mit Generator-Version 1 werden mit Klartext abgewiesen; das Profil „schichten“ selbst ist gültig",
		errs_unknown.size() == 1 and errs_key.size() == 1 and errs_type.size() == 1 and errs_p.size() == 1 and errs_kind.size() == 1 and GeologyModel.check("schichten", {}).is_empty() and GeologyModel.check("keins", {}).is_empty()
		and bad.errors.size() == 1 and str(bad.errors[0]).contains("Version 2"), "%s | %s | %s" % [str(errs_key), str(errs_p), str(bad.errors)])
	var maps_ok := true
	var listed: Array = []
	for t in MapTemplate.list_all(true):
		var mt: MapTemplate = t
		if mt.generator == "landschaft_v1":
			maps_ok = maps_ok and mt.generator_version == 2 and mt.geology_profile == "schichten" and mt.terrain_work
			listed.append(mt.id)
		else:
			maps_ok = maps_ok and mt.generator_version == 1 and mt.geology_profile == GeologyModel.NONE and not mt.terrain_work
	_check("E1 Vorlagen: jede Landschaftskarte (%d) hat Generator-Version 2, das Profil „schichten“ und Grabtätigkeit; die Karten der „Lichtung“ bleiben ohne Geologie und ohne Grabtätigkeit von sich aus" % listed.size(), maps_ok and listed.size() >= 5 and listed.has("insel"), str(listed))


func _t04_geology_world() -> void:
	var seed := 5555
	var a := _gen_world("huegelland", 96.0, seed)
	var gen: Dictionary = a["gen"]
	var data: VoxelData = gen["data"]
	var pal: VoxelPalette = a["pal"]
	var pl: Dictionary = gen["plan"]
	var g: Dictionary = pl["geo"]
	var size := data.size
	var heights: PackedInt32Array = gen["heights"]
	var water: PackedFloat64Array = gen["water"]
	var wl: int = pl["wl"]
	var id := {}
	for k in ["bedrock", "stone", "soil", "grass", "root_bed", "sand", "gravel", "clay", "limestone", "ore_rock", "blackstone", "deepstone"]:
		id[k] = pal.id_of(k)
	# A11: gleicher Startwert → gleiche Welt; anderer Startwert → andere Geologie
	var b := _gen_world("huegelland", 96.0, seed)
	var c := _gen_world("huegelland", 96.0, seed + 1)
	var data_b: VoxelData = b["gen"]["data"]
	var data_c: VoxelData = c["gen"]["data"]
	_check("A11 Geologie reproduzierbar: gleicher Startwert ergibt dieselben Geologiewörter und dieselben Zellen (Prüfsumme), ein anderer Startwert eine andere Geologie",
		data.has_geology() and data.geo == data_b.geo and data.hash_sha256() == data_b.hash_sha256() and data.geo != data_c.geo and data.hash_sha256() != data_c.hash_sha256(), data.hash_sha256().substr(0, 12))
	# Version 1 derselben Karte: ohne Geologie, Gelände (Höhen, Wasser) gleich
	var v1 := _gen_world("huegelland", 96.0, seed, false, 1)
	var data_1: VoxelData = v1["gen"]["data"]
	var only_old := true
	var h1: PackedInt32Array = v1["gen"]["heights"]
	for z in range(0, size.z, 3):
		for x in range(0, size.x, 3):
			for y in h1[x + size.x * z]:
				var t := data_1.get_cell(x, y, z)
				only_old = only_old and (t == id["bedrock"] or t == id["stone"] or t == id["soil"] or t == id["grass"] or t == id["root_bed"])
	var extra := int(round((a["tpl"] as MapTemplate).extra_depth_m / data.cell_size))
	var shift_ok := h1.size() == heights.size()
	for k in h1.size():
		if h1[k] + extra != heights[k]:
			shift_ok = false
			break
	_check("E9/D15 Generator-Version 1 derselben Karte: keine Geologie (nur Grundgestein, Stein, Erde, Gras, Wurzelbeet) und die Kartenhöhe der Vorlagendatei; mit Geologie ist die Karte %d Zellen (%.0f m) tiefer – jede Spalte liegt genau um diesen Betrag höher, das Wasser je Spalte ist gleich: die Geologie ändert den Untergrund, nicht den Geländeverlauf" % [extra, extra * data.cell_size],
		not data_1.has_geology() and only_old and extra == 32 and shift_ok and data.size.y == data_1.size.y + extra and int(pl["wl"]) == int(v1["gen"]["plan"]["wl"]) + extra
		and v1["gen"]["water"] == water and int(v1["gen"]["generator_version"]) == 1 and int(gen["generator_version"]) == 2 and (v1["tpl"] as MapTemplate).extra_depth_m == 0.0,
		"Höhe %d → %d Zellen" % [data_1.size.y, data.size.y])
	# drei Wege, ein Ergebnis: Zellen der Erzeugung = Säulenprofil der gestreamten Welt = Zellen des Hintergrundauftrags
	var s := _gen_world("huegelland", 96.0, seed, true)
	var data_s: VoxelData = s["gen"]["data"]
	var prof_diff := 0
	for z in size.z:
		for x in size.x:
			for y in heights[x + size.x * z] + 1:
				if data.get_cell(x, y, z) != data_s.get_cell(x, y, z):
					prof_diff += 1
	var jp := LandscapeGenerator.job_plan(s["gen"]["plan"])
	var cd := data.chunk_dims
	var job_diff := 0
	for cc in [Vector2i(0, 0), Vector2i(3, 5), Vector2i(data.chunk_count.x - 1, data.chunk_count.z - 1)]:
		var parts: Array = LandscapeGenerator.column_cells(jp, cd, data.chunk_count.y, cc.x, cc.y)
		for cy in data.chunk_count.y:
			for lz in cd.z:
				for ly in cd.y:
					for lx in cd.x:
						var want := data.get_cell(cc.x * cd.x + lx, cy * cd.y + ly, cc.y * cd.z + lz)
						var have: int = parts[cy] if typeof(parts[cy]) == TYPE_INT else (parts[cy] as PackedByteArray)[lx + cd.x * ly + cd.x * cd.y * lz]
						if want != have:
							job_diff += 1
	_check("M2a Ein Schichtaufbau für alle Wege: die erzeugten Zellen, das Säulenprofil der gestreamten Welt (entladene Spalten) und die Zellen des Hintergrundauftrags stimmen Zelle für Zelle überein; die Prüfsumme des Grundgeländes enthält die Geologie",
		prof_diff == 0 and job_diff == 0 and data_s.has_geology() and data_s.geo == data.geo and data_s.profile_hash() != (_gen_world("huegelland", 96.0, seed, true, 1)["gen"]["data"] as VoxelData).profile_hash(), "Profil %d, Auftrag %d Abweichungen" % [prof_diff, job_diff])
	# Bestandsaufnahme je Spalte
	var n := {"cols": size.x * size.z, "lime": 0, "lens": 0, "ore": 0, "placer": 0, "sand_top": 0, "shore": 0, "shore_lens": 0, "far": 0, "far_lens": 0}
	var order_bad := 0
	var rock_bad := 0
	var sand_bad := 0
	var ore_bad := 0
	var bedrock_bad := 0
	var rockish := {id["stone"]: true, id["limestone"]: true, id["ore_rock"]: true, id["blackstone"]: true, id["deepstone"]: true}
	var deep_bad := 0
	var deep_min := 1 << 20
	var deep_max := 0
	var black_min := 1 << 20
	var black_max := 0
	var rock_above_min := 1 << 20
	for z in size.z:
		for x in size.x:
			var k := x + size.x * z
			var w := data.geo[k]
			var d := GeologyModel.describe(w)
			var h := heights[k]
			var above := h - wl
			var lime: bool = d["rock"] == "limestone"
			if lime: n["lime"] += 1
			if int(d["lens_t"]) > 0: n["lens"] += 1
			if int(d["ore_t"]) > 0:
				n["ore"] += 1
				if lime or above < int(g["ore_above"]):
					ore_bad += 1
			if d["placer"]: n["placer"] += 1
			var top := data.get_cell(x, h - 1, z)
			if top == id["sand"]:
				n["sand_top"] += 1
				if not (water[k] > 0.0 or above <= int(g["beach_cells"]) or d["placer"]):
					sand_bad += 1
			if above <= int(g["clay_above"]) and above >= -int(g["clay_below"]):
				n["shore"] += 1
				if int(d["lens_t"]) > 0: n["shore_lens"] += 1
			elif above > int(g["clay_above"]):
				n["far"] += 1
				if int(d["lens_t"]) > 0: n["far_lens"] += 1
			if data.get_cell(x, 0, z) != id["bedrock"]:
				bedrock_bad += 1
			var in_rock := false
			var n_deep := 0
			var n_black := 0
			var n_rock := 0
			var stage := 0   # 0 = Gestein des Gebiets, 1 = Schwarzstein, 2 = Tiefstein
			for yy in range(h - 1, 0, -1):
				var t := data.get_cell(x, yy, z)
				if rockish.has(t):
					in_rock = true
					if t == id["deepstone"]:
						n_deep += 1
						stage = 2
					elif t == id["blackstone"]:
						n_black += 1
						if stage == 2:
							deep_bad += 1
						stage = 1
					else:
						n_rock += 1
						if stage != 0:
							deep_bad += 1
						if (t == id["limestone"]) != lime and t != id["ore_rock"]:
							rock_bad += 1
				elif in_rock:
					order_bad += 1
			deep_min = mini(deep_min, n_deep)
			deep_max = maxi(deep_max, n_deep)
			black_min = mini(black_min, n_black)
			black_max = maxi(black_max, n_black)
			rock_above_min = mini(rock_above_min, n_rock)
	_check("M2a Schichtenfolge je Spalte (%d Spalten): unten Grundgestein; unter der ersten Gesteinszelle liegt nur noch Gestein; das Gestein einer Spalte ist entweder Stein oder Kalkstein (Gebiete), nie gemischt" % n["cols"],
		bedrock_bad == 0 and order_bad == 0 and rock_bad == 0 and n["lime"] > n["cols"] / 20 and n["lime"] < n["cols"] * 19 / 20, "Kalkgebiet %.1f %% | Reihenfolge %d, Gestein %d" % [100.0 * n["lime"] / n["cols"], order_bad, rock_bad])
	_check("D15 Tiefe Schichten in jeder Spalte: von unten Grundgestein (nicht abbaubar), Tiefstein (8 m, Oberkante schwankt bis 1,5 m), Schwarzstein (8 m, schwankt ebenso), darüber das Gestein des Gebiets – nie in anderer Reihenfolge; auch unter Gewässern liegt über dem Schwarzstein noch Gestein",
		deep_bad == 0 and deep_min >= 16 and deep_max <= 19 and black_min >= 13 and black_max <= 19 and rock_above_min >= 1 and not pal.is_editable(id["bedrock"]) and pal.is_editable(id["deepstone"]) and pal.is_editable(id["blackstone"]),
		"Tiefstein %d–%d Zellen, Schwarzstein %d–%d Zellen, darüber mindestens %d Zellen Gestein; falsche Reihenfolge %d" % [deep_min, deep_max, black_min, black_max, rock_above_min, deep_bad])
	_check("M2b Sand liegt nur an Ufern, am Gewässergrund und im Bachbett (kein Sand im Hochland); Kies nur im Bachbett; Tonlinsen häufen sich an Ufern",
		n["sand_top"] > 0 and sand_bad == 0 and n["placer"] > 0 and n["lens"] > 0 and float(n["shore_lens"]) / maxf(1.0, n["shore"]) > 2.0 * float(n["far_lens"]) / maxf(1.0, n["far"]),
		"Sandoberfläche %d Spalten (%d falsch), Bachbett %d, Tonlinsen %d: am Ufer %.1f %%, sonst %.1f %%" % [n["sand_top"], sand_bad, n["placer"], n["lens"], 100.0 * n["shore_lens"] / maxf(1.0, n["shore"]), 100.0 * n["far_lens"] / maxf(1.0, n["far"])])
	_check("M2c Erzadern: nur in Stein (nie in Kalkstein), nur in höher gelegenem Gelände (mindestens %.1f m über dem Wasserspiegel), und selten (unter 8 %% der Spalten)" % (float(g["ore_above"]) * data.cell_size),
		n["ore"] > 0 and ore_bad == 0 and n["ore"] < n["cols"] * 8 / 100, "%d Spalten mit Erzband = %.1f %%" % [n["ore"], 100.0 * n["ore"] / n["cols"]])
	# Zellen und Funde der ganzen Karte
	var cells := {}
	var found := {}
	var host_bad := 0
	var fcfg: Dictionary = g["finds"]
	var key_of := {}
	for t in pal.types:
		key_of[t] = str(pal.types[t].get("key", ""))
	for z in size.z:
		for x in size.x:
			var k := x + size.x * z
			var placer := GeologyModel.is_placer(data.geo[k])
			for y in heights[k]:
				var t := data.get_cell(x, y, z)
				cells[t] = int(cells.get(t, 0)) + 1
				var f := GeologyModel.find_at(fcfg, seed, x, y, z, key_of[t], placer)
				if f == "":
					continue
				found[f] = int(found.get(f, 0)) + 1
				var okh := false
				match f:
					"flint", "fossil": okh = t == id["limestone"]
					"malachite", "native_copper": okh = t == id["ore_rock"]
					"ochre": okh = t == id["clay"]
					"tin_ore", "gold": okh = placer and (t == id["sand"] or t == id["gravel"])
				if not okh:
					host_bad += 1
	var have_all := true
	for k in ["sand", "gravel", "clay", "limestone", "ore_rock", "stone", "soil", "blackstone", "deepstone"]:
		have_all = have_all and int(cells.get(id[k], 0)) > 0
	_check("M2a–M2c/D15 Die Karte enthält alle Bodenarten: Erde, Stein, Sand, Kies, Lehm/Ton, Kalkstein, Erzgestein, Schwarzstein und Tiefstein", have_all,
		"Sand %d, Kies %d, Ton %d, Kalkstein %d, Erzgestein %d Zellen" % [cells.get(id["sand"], 0), cells.get(id["gravel"], 0), cells.get(id["clay"], 0), cells.get(id["limestone"], 0), cells.get(id["ore_rock"], 0)])
	_check("M2b–M2d Funde der Karte liegen im richtigen Wirtsmaterial: Feuersteinknollen und Fossilien im Kalkstein, Ocker im Ton, Malachit und gediegenes Kupfer im Erzgestein, Zinnerz und Gold nur im Bachbett",
		host_bad == 0 and int(found.get("flint", 0)) > 0 and int(found.get("fossil", 0)) > 0 and int(found.get("ochre", 0)) > 0 and int(found.get("malachite", 0)) > 0 and int(found.get("native_copper", 0)) > 0
		and int(found.get("malachite", 0)) > 3 * int(found.get("native_copper", 0)) and int(found.get("flint", 0)) > int(found.get("fossil", 0)), str(found))
	# Ü3/E10: Strand der Insel
	var isl := _gen_world("insel", 96.0, 7117)
	var idata: VoxelData = isl["gen"]["data"]
	var ipl: Dictionary = isl["gen"]["plan"]
	var ih: PackedInt32Array = isl["gen"]["heights"]
	var iw: PackedFloat64Array = isl["gen"]["water"]
	var beach := 0
	var beach_sand := 0
	var sea := 0
	var sea_sand := 0
	var high := 0
	var high_sand := 0
	for z in idata.size.z:
		for x in idata.size.x:
			var k := x + idata.size.x * z
			var w := idata.geo[k]
			if GeologyModel.is_placer(w):
				continue
			var top := idata.get_cell(x, ih[k] - 1, z)
			var above := ih[k] - int(ipl["wl"])
			if iw[k] > 0.0:
				sea += 1
				if top == id["sand"]: sea_sand += 1
			elif above <= int(ipl["geo"]["beach_cells"]):
				if top != id["root_bed"]:
					beach += 1
					if top == id["sand"]: beach_sand += 1
			elif above > int(ipl["geo"]["beach_cells"]) + 2:
				high += 1
				if top == id["sand"]: high_sand += 1
	_check("Ü3/E10 Strand der Insel: der Meeresgrund und der Streifen bis 1,5 m über dem mittleren Wasserspiegel sind durchgehend Sand; weiter oben liegt kein Sand",
		sea > 0 and sea_sand == sea and beach > 0 and beach_sand == beach and high > 0 and high_sand == 0 and int(ipl["geo"]["beach_cells"]) == 3,
		"Meeresgrund %d/%d, Strand %d/%d, Hochland %d/%d Spalten mit Sand" % [sea_sand, sea, beach_sand, beach, high_sand, high])

