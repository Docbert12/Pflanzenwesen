class_name TestTerrain
extends RefCounted
## Abnahmetests Alpha 1.4 – Gelände und Geologie (Plan und Aufgabenliste: docs/plan_alpha_1_4.md).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.3 (Format 6, vor jeder Codeänderung von 1.4 erzeugt) bleiben ladbar.
## AP1: Blockmaterialien – Materialdateien mit Quellen, angehängte Blocktypen, Masse je Zelle aus dem Material.
## AP2: Geologie im Generator – Geologiewort je Spalte, Schichten, Sand, Ton, Erz, Funde; alte Regionen ohne Geologie.
## AP3: Abbau – Handlung „dig“, Arbeitsfortschritt je Zelle, Werkzeugeinfluss, Schüttgut mit gleicher Masse, Funde, Spielstand.
## AP4: Tragen, Abladen, Verbauen – Ladungen bis zur Tragegrenze, Mengenbilanz, Verdichten (Volumen ändert sich, Masse nicht).
## AP5: Stabilität – loses Material rutscht, Decken aus Boden tragen nur kurz, Holzstützen, Einsturz trifft Wesen.
## AP6: Gruben, Tunnel und Wasser – Gruben laufen voll, Hohlräume bleiben trocken (gekennzeichnet), Gezeitengebiet
##      und Gewässer des Wasserkreislaufs folgen dem Gelände, alles im Spielstand.
## AP7: Navigation – Wege nach Geländeänderung (Wand, Treppe), schmale Durchgänge und Körpergröße, Tunnel (E13),
##      symmetrische Diagonalregel auf großen Karten (O13).
## AP8: Autonome Nutzung – Freigraben aus einer Grube, Erdwall aus einer flachen Grube, nur mit terrain_work.
## AP9: Göttermenü – Block entfernen/setzen als göttlicher Eingriff, Weltvorschau als Entwicklermodus.
## AP10: Oberfläche – Angaben zum Block beim Zeigen (Spielerwissen), Arbeitsfortschritt am Block.
## AP11: Leistung – 50 Wesen, davon 20 mit Erdarbeiten, auf „Weite Landschaft“: Takt und Module gemessen.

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
	for f in [_t01_fixtures_alpha13, _t02_block_materials, _t03_geology_rules, _t04_geology_world, _t05_dig, _t06_dig_finds, _t07_dig_save, _t08_carry_build, _t09_stability, _t10_water, _t11_navigation, _t12_autonomy, _t13_god_blocks, _t14_block_ui, _t15_dig_load]:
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
	life.sim.settings["fixed_population"] = true      # Alpha 1.6 (D21): diese Prüfungen gelten ausdrücklich für 50 Wesen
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
	var hosts_ok := cnt.size() == 10 and cnt.has("ore_rock:pyrite")      # Alpha 1.10: Pyrit im Erzgestein kam dazu
	var none := true
	for i in 3000:
		for tk in ["soil", "stone", "grass", "wood", "bedrock"]:
			none = none and GeologyModel.find_at(finds, 4711, i % 77, 1 + i % 30, i / 77, tk, true) == ""
		none = none and GeologyModel.find_at(finds, 4711, i % 77, 1 + i % 30, i / 77, "sand", false) == "" and GeologyModel.find_at(finds, 4711, i % 77, 1 + i % 30, i / 77, "gravel", false) == ""
	_check("M2b–M2d Funde sind Einschlüsse nur im Wirtsmaterial: Feuerstein und Fossilien in Kalkstein, Malachit, gediegenes Kupfer und Pyrit in Erzgestein, Ocker in Ton, Zinnerz und Gold nur in Sand und Kies eines Bachbetts; Erde, Stein, Holz und Strandsand tragen nichts",
		hosts_ok and none, str(cnt))
	_check("M2b–M2d Häufigkeit der Funde wie im Profil (60.000 Zellen je Wirtsmaterial): Feuerstein 6 %, Fossil 1,2 %, Malachit 50 %, gediegenes Kupfer 5 %, Ocker 5 %, Zinnerz 1,2 % (selten), Gold 0,3 % (selten); dieselbe Zelle liefert immer denselben Fund",
		freq_ok and same, "Feuerstein %.3f, Fossil %.4f, Malachit %.3f, Kupfer %.3f, Ocker %.3f, Zinn %.4f/%.4f, Gold %.4f/%.4f" % [fr.call("limestone:flint"), fr.call("limestone:fossil"), fr.call("ore_rock:malachite"), fr.call("ore_rock:native_copper"), fr.call("clay:ochre"), fr.call("sand:tin_ore"), fr.call("gravel:tin_ore"), fr.call("sand:gold"), fr.call("gravel:gold")])
	var kinds := GeologyModel.find_kinds()
	var kinds_ok := true
	for k in kinds:
		var fk: Dictionary = kinds[k]
		var m: float = GeologyModel.find_mass_kg(str(k), 4711, 3, 4, 5)
		kinds_ok = kinds_ok and str(fk.get("name", "")) != "" and _env().sim.materials.has_material(str(fk.get("model_material", ""))) and m >= float(fk["mass_kg"][0]) and m <= float(fk["mass_kg"][1])
	_check("M2d Fundarten: Feuersteinknolle, Fossil, Malachit, gediegenes Kupfer, Pyrit, Ocker, Zinnerz und Gold sind beschrieben (Name, Wirtsmaterial, Physikmaterial des Stücks, Massenspanne); die Masse eines Fundes liegt in der Spanne",
		kinds_ok and kinds.size() == 8 and kinds.has("pyrite") and kinds.has("fossil") and str(kinds["native_copper"]["model_material"]) == "copper", str(kinds.keys()))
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
					"malachite", "native_copper", "pyrite": okh = t == id["ore_rock"]      # Alpha 1.10: Pyrit (Funken) kam dazu
					"ochre": okh = t == id["clay"]
					"tin_ore", "gold": okh = placer and (t == id["sand"] or t == id["gravel"])
				if not okh:
					host_bad += 1
	var have_all := true
	for k in ["sand", "gravel", "clay", "limestone", "ore_rock", "stone", "soil", "blackstone", "deepstone"]:
		have_all = have_all and int(cells.get(id[k], 0)) > 0
	_check("M2a–M2c/D15 Die Karte enthält alle Bodenarten: Erde, Stein, Sand, Kies, Lehm/Ton, Kalkstein, Erzgestein, Schwarzstein und Tiefstein", have_all,
		"Sand %d, Kies %d, Ton %d, Kalkstein %d, Erzgestein %d Zellen" % [cells.get(id["sand"], 0), cells.get(id["gravel"], 0), cells.get(id["clay"], 0), cells.get(id["limestone"], 0), cells.get(id["ore_rock"], 0)])
	_check("M2b–M2d Funde der Karte liegen im richtigen Wirtsmaterial: Feuersteinknollen und Fossilien im Kalkstein, Ocker im Ton, Malachit, gediegenes Kupfer und Pyrit im Erzgestein, Zinnerz und Gold nur im Bachbett",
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


# ── AP3 / M3, M4a, A1, A2, A12–A14: Abbau ───────

## Oberste feste Zelle der Spalte neben dem Wesen (dx, dz in Zellen).
func _top_cell(life: LifeSimulation, cr: Creature, dx: int, dz: int) -> Vector3i:
	var c := life.ctx.terrain.world_to_cell(cr.position)
	var h := life.ctx.terrain.surface_height(c.x + dx, c.z + dz)
	return Vector3i(c.x + dx, h - 1, c.z + dz)


## Lässt ein Wesen an einer Zelle graben, bis sie weg ist (mehrere Handlungen). Rückgabe: {"strikes", "secs", "last"}
func _dig_until_gone(life: LifeSimulation, cr: Creature, cell: Vector3i, max_actions: int = 40) -> Dictionary:
	var ctx := life.ctx
	var strikes := 0
	var t0 := ctx.now()
	var last := ""
	for i in max_actions:
		if ctx.terrain.type_at(cell) == 0:
			break
		var r: Dictionary = ctx.executor.request(cr.id, "dig", 0, ctx.terrain.cell_center(cell), {"cell": [cell.x, cell.y, cell.z]})
		if not r["result"].ok:
			last = "%s: %s" % [r["result"].code, r["result"].message]
			break
		var a: GameAction = r["action"]
		sc.run_until_idle(life, cr.id, 120.0)
		strikes += int(a.consumed.get("strikes", 0))
		last = a.result_code if "result_code" in a else ""
	return {"strikes": strikes, "secs": ctx.now() - t0, "last": last}


## Trockene, ebene Stelle für Grabversuche: alle Spalten im Umkreis von 2 Zellen ohne Wasser, gleich hoch und
## mindestens min_above_m über dem Wasserspiegel (eine Grube dort läuft nicht voll). Suche in Ringen um `near`.
func _dry_spot(life: LifeSimulation, near: Vector3, min_above_m: float = 0.5) -> Vector3:
	var ta := life.ctx.terrain
	var c0 := ta.world_to_cell(near)
	var level := float(ta.water_level_cells()) * ta.cell_size()
	for ring in range(0, 40):
		for dz in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var x := c0.x + dx
				var z := c0.z + dz
				if not ta.column_in_bounds(x - 3, z - 3) or not ta.column_in_bounds(x + 3, z + 3):
					continue
				var h := ta.surface_height(x, z)
				var ok := float(h) * ta.cell_size() >= level + min_above_m
				for ez in range(-2, 3):
					for ex in range(-2, 3):
						ok = ok and ta.surface_height(x + ex, z + ez) == h and ta.water_depth_m(x + ex, z + ez) <= 0.0 and ta.type_name(ta.type_at(Vector3i(x + ex, h - 1, z + ez))) != "" \
							and life.world.palette.is_editable(ta.type_at(Vector3i(x + ex, h - 1, z + ez))) and str(life.world.palette.types[ta.type_at(Vector3i(x + ex, h - 1, z + ez))].get("key", "")) in ["soil", "grass"]
				if ok:
					var free := true
					for id in life.ctx.foods:
						var fc := ta.world_to_cell((life.ctx.foods[id] as FoodSource).position)
						if absi(fc.x - x) <= 2 and absi(fc.z - z) <= 2:
							free = false
					if free:
						return Vector3((x + 0.5) * ta.cell_size(), float(h) * ta.cell_size(), (z + 0.5) * ta.cell_size())
	notes.append("Keine trockene, ebene Stelle gefunden – Grabversuche an der Ausgangsstelle.")
	return near


func _heaps(life: LifeSimulation, material_id: String = "") -> Array:
	var out: Array = []
	for id in life.ctx.material_pieces:
		var p: MaterialPiece = life.ctx.material_pieces[id]
		if p.shape == "heap" and (material_id == "" or p.material_id == material_id):
			out.append(p)
	return out


func _t05_dig() -> void:
	var life := sc.env(4711, 3)
	var ctx := life.ctx
	var ew: EarthworksSystem = ctx.earthworks
	var pal := life.world.palette
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var a: Creature = ctx.creatures[ids[0]]
	var b: Creature = ctx.creatures[ids[1]]
	var far: Creature = ctx.creatures[ids[2]]
	var T := ctx.sim.thermal.ambient_temperature_k
	var cs := ctx.terrain.cell_size()
	var spot := _dry_spot(life, sc.center(life) + Vector3(6.0, 0, 4.0))
	a.position = spot
	ctx.rebuild_spatial_hash()
	sc.place(life, far, spot + Vector3(-4.0, 0, -3.0), 3.0)
	_check("M3a Handlung „dig“ ist angemeldet (Handlungstabelle, Ausführung, Modul „world.terrain“) und die Bewegung „Graben“ ist freigegeben", ActionDefinition.has_type("dig") and ctx.executor.impls.has("dig")
		and life.modules.get_module("world.terrain") != null and ew != null and ew.errors.is_empty() and not CreatureAnimator.PREPARED_ONLY.has("dig") and "dig" in CreatureAnimator.WORK_ANIMS, str(ew.errors if ew != null else []))
	# Regeln: was nicht abgebaut werden darf
	var c0 := _top_cell(life, a, 1, 0)
	var codes: Array = []
	for cell in [Vector3i(c0.x, 0, c0.z), Vector3i(c0.x, c0.y + 3, c0.z), Vector3i(c0.x, c0.y - 2, c0.z), _top_cell(life, far, 0, 1), _top_cell(life, a, 0, 0)]:
		var r: Dictionary = ctx.executor.request(a.id, "dig", 0, ctx.terrain.cell_center(cell), {"cell": [cell.x, cell.y, cell.z]})
		codes.append(str(r["result"].code))
	var rb := life.tree_node.position
	var rbc := ctx.terrain.world_to_cell(rb)
	var root_code := str(ew.check_cell(Vector3i(rbc.x, ctx.terrain.surface_height(rbc.x, rbc.z) - 1, rbc.z))["code"])
	_check("M3a Regeln des Abbaus: Grundgestein (nicht aufbrechbar), Luft, eine verdeckte Zelle, eine Zelle außer Reichweite und die Zelle, auf der das Wesen selbst steht, werden mit Begründung abgewiesen; das Wurzelbeet des Lebensbaums ist geschützt",
		codes == ["anchored", "empty", "not_exposed", "out_of_reach", "occupied"] and root_code == "protected", "%s | Wurzelbeet %s" % [str(codes), root_code])
	# D16: von seinem Standplatz aus gräbt ein Wesen höchstens 3 Blöcke tief
	var col := _top_cell(life, a, 0, -1)
	var reach: Array = []
	for k in 5:
		reach.append(bool(ew.check_reach(a, Vector3i(col.x, col.y - k, col.z))["ok"]))
	var deep_msg := str(ew.check_reach(a, Vector3i(col.x, col.y - 3, col.z))["message"])
	_check("D16 Grabtiefe: von seinem Standplatz aus erreicht ein Wesen in der Nachbarspalte den 1., 2. und 3. Block unter Standhöhe, den 4. und 5. nicht mehr („braucht Stufen oder eine Leiter“)",
		reach == [true, true, true, false, false] and deep_msg.contains("Stufen") and int(ew.c("dig").get("reach_below_cells", 0)) == 3, "%s | %s" % [str(reach), deep_msg])
	# A1, M4a: eine Erdzelle mit der Hand abbauen
	var soil := pal.id_of("soil")
	var t0 := ctx.terrain.type_at(c0)
	var m0 := ew.mats.cell_mass_kg(t0, cs)
	var h_before := ctx.terrain.surface_height(c0.x, c0.z)
	var changed: Array = []
	var on_change := func(c: Vector3i) -> void: changed.append(c)
	life.world.terrain_changed.connect(on_change)
	var hand := _dig_until_gone(life, a, c0)
	life.world.terrain_changed.disconnect(on_change)
	var heaps := _heaps(life, "soil")
	var heap: MaterialPiece = heaps[0] if heaps.size() == 1 else null
	_check("A1 Abbau verändert Geometrie und Kollision: die Zelle ist Luft, die Geländehöhe der Spalte ist um eine Zelle gesunken, die Zelle ist nicht mehr fest, die Welt hat die Änderung gemeldet (Darstellung, Wegsuche)",
		ctx.terrain.type_at(c0) == 0 and not ctx.terrain.is_solid(c0) and ctx.terrain.surface_height(c0.x, c0.z) == h_before - 1 and changed == [c0] and ew.mats.material_id(t0) == "soil",
		"%s → Höhe %d → %d | %s" % [pal.display_name(t0), h_before, ctx.terrain.surface_height(c0.x, c0.z), hand["last"]])
	_check("M4a Abbau → Schüttgut mit gleicher Masse: aus einer Zelle Erde (%.1f kg) liegt ein Haufen Erde mit genau dieser Masse beim Wesen; sein Volumen ist das Schüttvolumen (Zelle × 1,25)" % m0,
		heap != null and absf(heap.mass_kg - m0) < 1e-9 and absf(heap.heap_volume_m3() - cs * cs * cs * 1.25) < 1e-9 and absf(heap.shape_volume_m3() - heap.heap_volume_m3()) < 1e-6
		and ctx.distance_xz(heap.position, a.position) < 0.01 and int(ew.totals["cells_dug"]) == 1 and absf(float(ew.totals["kg_dug"]) - m0) < 1e-9,
		"Haufen %.3f kg, %.4f m³" % [heap.mass_kg if heap != null else -1.0, heap.heap_volume_m3() if heap != null else -1.0])
	var need_soil := ew.required_j(soil)
	_check("M3c Arbeit je Zelle: die Zelle fällt genau dann, wenn die geleistete Arbeit den Aufwand des Materials erreicht (Erde: %.0f J); geleistete Arbeit = Schläge × Schlagenergie × Wirkungsgrad" % need_soil,
		float(ew.totals["work_j"]) >= need_soil and float(ew.totals["work_j"]) < need_soil * 1.02 and int(hand["strikes"]) > 50 and not ew.work.has(c0),
		"%d Schläge, %.1f J, %.0f s" % [hand["strikes"], float(ew.totals["work_j"]), float(hand["secs"])])
	# M3d: Werkzeugeinfluss – Grabstock in Erde, Stein nur mit hartem Werkzeug
	var stick: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.45, 0.025, 0.025), T, a.position + Vector3(0.2, 0, 0), "test", "Stab")
	ctx.executor.request(a.id, "equip_tool", int(stick["id"]))
	sc.run_until_idle(life, a.id, 5.0)
	var c1 := _top_cell(life, a, 0, 1)
	var j0 := float(ew.totals["work_j"])
	var with_stick := _dig_until_gone(life, a, c1)
	_check("M3d Werkzeugeinfluss Grabstock: mit einem Holzstab in der Hand fällt eine Erdzelle mit viel weniger Schlägen und in einem Bruchteil der Zeit als mit der bloßen Hand (mehr Schwung, schmales Stabende); die Arbeit je Zelle ist dieselbe",
		a.held_object_id == int(stick["id"]) and ctx.terrain.type_at(c1) == 0 and int(with_stick["strikes"]) * 5 < int(hand["strikes"]) and float(with_stick["secs"]) * 4.0 < float(hand["secs"])
		and float(ew.totals["work_j"]) - j0 >= need_soil and float(ew.totals["work_j"]) - j0 < need_soil * 1.05,
		"Hand %d Schläge in %.0f s, Stab %d Schläge in %.0f s" % [hand["strikes"], float(hand["secs"]), with_stick["strikes"], float(with_stick["secs"])])
	var heaps2 := _heaps(life, "soil")
	_check("M4a Zweite Zelle: ihr Material kommt auf denselben Haufen (ein Haufen je Material in der Nähe), Masse = Summe beider Zellen", heaps2.size() == 1 and absf((heaps2[0] as MaterialPiece).mass_kg - 2.0 * m0) < 1e-9,
		"%d Haufen, %.3f kg" % [heaps2.size(), (heaps2[0] as MaterialPiece).mass_kg if heaps2.size() > 0 else -1.0])
	# Stein: die oberste Zelle einer Nachbarspalte wird für den Versuch zu Stein gemacht (Entwicklerweg über die Welt)
	var stone := pal.id_of("stone")
	var cst := _top_cell(life, a, -1, -1)
	ctx.terrain.set_material(cst, stone, "test")
	var r_stick: Dictionary = ctx.executor.request(a.id, "dig", 0, ctx.terrain.cell_center(cst), {"cell": [cst.x, cst.y, cst.z]})
	ctx.executor.request(a.id, "drop")
	sc.run_until_idle(life, a.id, 5.0)
	var r_hand: Dictionary = ctx.executor.request(a.id, "dig", 0, ctx.terrain.cell_center(cst), {"cell": [cst.x, cst.y, cst.z]})
	var fist: Dictionary = ConstructionSystem.new_piece(ctx, "stone", "lump", Vector3(0.07, 0.07, 0.07), T, a.position + Vector3(0.2, 0, 0.1), "test", "Stein")
	ctx.executor.request(a.id, "equip_tool", int(fist["id"]))
	sc.run_until_idle(life, a.id, 5.0)
	var sw_stone := ToolUseSystem.swing(ctx, a, a.held_object_id)
	var eff_stone: Dictionary = ew.tool_efficiency(sw_stone, stone)
	var eff_deep: Dictionary = ew.tool_efficiency(sw_stone, pal.id_of("deepstone"))
	var eff_black: Dictionary = ew.tool_efficiency(sw_stone, pal.id_of("blackstone"))
	_check("M3d Werkzeugeinfluss Hammer: Stein (Fels) lässt sich weder mit der Hand noch mit dem Holzstab brechen („zu hart“), mit einem Stein in der Hand schon; Schwarzstein und Tiefstein gehen mit dem Steinwerkzeug nur mit schlechterem Wirkungsgrad",
		ctx.terrain.type_at(cst) == stone and str(r_stick["result"].code) == "too_hard" and str(r_hand["result"].code) == "too_hard" and a.held_object_id == int(fist["id"])
		and absf(float(eff_stone["eff"]) - 1.0) < 1e-9 and float(eff_black["eff"]) < float(eff_stone["eff"]) and float(eff_deep["eff"]) < float(eff_black["eff"]) and float(eff_deep["eff"]) > 0.0,
		"Stab: %s | Hand: %s | Wirkungsgrad Stein %.2f, Schwarzstein %.2f, Tiefstein %.2f" % [r_stick["result"].message, r_hand["result"].message, float(eff_stone["eff"]), float(eff_black["eff"]), float(eff_deep["eff"])])
	# A2, M3c: zwei Wesen an derselben Steinzelle – eine Menge, kein doppeltes Material
	b.position = a.position + Vector3(-0.5, 0, 0.5)
	ctx.rebuild_spatial_hash()
	var fist_b: Dictionary = ConstructionSystem.new_piece(ctx, "stone", "lump", Vector3(0.07, 0.07, 0.07), T, b.position + Vector3(0.1, 0, 0.1), "test", "Stein")
	ctx.executor.request(b.id, "equip_tool", int(fist_b["id"]))
	sc.run_until_idle(life, b.id, 5.0)
	var reach_b: Dictionary = ew.check_reach(b, cst)
	var dug0 := int(ew.totals["cells_dug"])
	var m_stone := ew.mats.cell_mass_kg(stone, cs)
	var ends: Array = []
	var wear0 := (fist["piece"] as MaterialPiece).wear
	var guard2 := 0
	while ctx.terrain.type_at(cst) == stone and guard2 < 60:
		var ra: Dictionary = ctx.executor.request(a.id, "dig", 0, ctx.terrain.cell_center(cst), {"cell": [cst.x, cst.y, cst.z]})
		var rbq: Dictionary = ctx.executor.request(b.id, "dig", 0, ctx.terrain.cell_center(cst), {"cell": [cst.x, cst.y, cst.z]})
		if not ra["result"].ok or not rbq["result"].ok:
			ends.append("%s / %s" % [ra["result"].message, rbq["result"].message])
			break
		var t_run := 0.0
		while t_run < 200.0 and (ctx.executor.running.has(a.id) or ctx.executor.running.has(b.id)):
			life.step(DT)
			t_run += DT
		guard2 += 1
	var hist: Array = ctx.executor.history
	var gone_seen := false
	var dug_seen := 0
	for e in hist:
		if str(e.get("type", "")) == "dig" and str(e.get("status", "")) == ActionDefinition.STATUS_SUCCEEDED:
			var dd: Dictionary = e.get("consumed", {})
			if int(dd.get("gone", 0)) == 1:
				gone_seen = true
			if int(dd.get("dug", 0)) == 1 and str(dd.get("material_id", "")) == "stone":
				dug_seen += 1
	var st_heaps := _heaps(life, "stone")
	var st_mass := 0.0
	for hp in st_heaps:
		st_mass += (hp as MaterialPiece).mass_kg
	_check("A2/M3c Zwei Wesen an derselben Zelle: beide Arbeiten zählen auf denselben Fortschritt, die Zelle wird genau einmal abgebaut, es entsteht genau eine Menge Schüttgut (%.1f kg Stein) – das zweite Wesen findet die Zelle nicht mehr vor" % m_stone,
		reach_b["ok"] and ctx.terrain.type_at(cst) == 0 and int(ew.totals["cells_dug"]) == dug0 + 1 and absf(st_mass - m_stone) < 1e-9 and dug_seen == 1 and ends.is_empty(),
		"%d Runden, Stein im Haufen %.3f kg, „abgebaut“ %d×, „schon abgebaut“ gesehen: %s %s" % [guard2, st_mass, dug_seen, str(gone_seen), str(ends)])
	_check("M3d Verschleiß: der Stein in der Hand nutzt sich beim Brechen von Fels ab (Arbeitskopf, wächst mit der Arbeit)", (fist["piece"] as MaterialPiece).wear > wear0, "%.4f → %.4f" % [wear0, (fist["piece"] as MaterialPiece).wear])
	# E4: abgebrochene Arbeit bleibt stehen und verfällt langsam
	var c2 := _top_cell(life, a, -1, 0)
	var rq: Dictionary = ctx.executor.request(a.id, "dig", 0, ctx.terrain.cell_center(c2), {"cell": [c2.x, c2.y, c2.z]})
	sc.run(life, 8.0)
	ctx.executor.cancel(a.id, "test", "Abbruch")
	var p1 := ew.progress(c2)
	sc.run(life, 60.0)
	var p2 := ew.progress(c2)
	sc.run(life, 130.0)
	var p3 := ew.progress(c2)
	_check("E4 Abgebrochene Arbeit: der Fortschritt an der Zelle bleibt nach dem Abbruch stehen (zwei Minuten unverändert) und verfällt danach langsam; die Zelle selbst ist unverändert",
		rq["result"].ok and p1 > 0.02 and p1 < 1.0 and absf(p2 - p1) < 1e-9 and p3 < p1 and p3 >= 0.0 and ctx.terrain.type_at(c2) != 0, "%.3f → %.3f → %.3f" % [p1, p2, p3])
	var problems := life.audit()
	_check("Q Konsistenzprüfung nach dem Graben ohne Befund (Arbeitsfortschritt, Haufen, Massen der Gegenstände)", problems.is_empty(), "; ".join(problems).substr(0, 300))


## Baut eine Spalte von oben bis zur Zelle `down_to` ab (ohne Arbeit, direkt über das Erdarbeiten-System).
## Rückgabe: Liste der Ergebnisse von excavate.
func _excavate_column(life: LifeSimulation, x: int, z: int, down_to: int, drop: Vector3) -> Array:
	var out: Array = []
	var ew: EarthworksSystem = life.ctx.earthworks
	var guard := 0
	while guard < 200:
		var top := life.ctx.terrain.surface_height(x, z) - 1
		if top < down_to or top < 1:
			break
		var r: Dictionary = ew.excavate(Vector3i(x, top, z), drop, 0, "test")
		out.append(r)
		if not r["ok"]:
			break
		guard += 1
	return out


func _t06_dig_finds() -> void:
	var life := _env()
	var tpl := MapTemplate.load_id("huegelland").with_cell_size(0.5, 64.0)
	var built := life.build_world(5555, "", tpl)
	var ctx := life.ctx
	var ew: EarthworksSystem = ctx.earthworks
	var pal := life.world.palette
	var data := life.world.data
	var pl: Dictionary = life.world.generated.get("plan", {})
	var fcfg: Dictionary = (pl.get("geo", {}) as Dictionary).get("finds", {})
	var seed := life.world.world_seed
	var cs := data.cell_size
	var key_of := {}
	for t in pal.types:
		key_of[t] = str(pal.types[t].get("key", ""))
	# Ziele suchen: je Fundart die Zelle, die am wenigsten tief unter der Oberfläche liegt; dazu je eine Zelle Sand und Ton
	var want := {"flint": null, "fossil": null, "malachite": null, "native_copper": null, "ochre": null}
	var depth := {}
	var sand_col = null
	var clay_cell = null
	for z in range(2, data.size.z - 2):
		for x in range(2, data.size.x - 2):
			var h := ctx.terrain.surface_height(x, z)
			if ctx.terrain.water_depth_m(x, z) > 0.0:
				continue
			var placer := GeologyModel.is_placer(data.geo_word(x, z))
			for dy in 9:
				var y := h - 1 - dy
				if y < 1:
					break
				var t := data.get_cell(x, y, z)
				if dy == 0 and key_of[t] == "sand" and sand_col == null:
					sand_col = Vector3i(x, y, z)
				if key_of[t] == "clay" and (clay_cell == null or dy < int(depth.get("clay", 99))):
					clay_cell = Vector3i(x, y, z)
					depth["clay"] = dy
				var f := GeologyModel.find_at(fcfg, seed, x, y, z, key_of[t], placer)
				if want.has(f) and (want[f] == null or dy < int(depth[f])):
					want[f] = Vector3i(x, y, z)
					depth[f] = dy
	var all_found := sand_col != null and clay_cell != null
	for k in want:
		all_found = all_found and want[k] != null
	_check("A12 Die Karte (Hügelland, 64 m) trägt nahe der Oberfläche alles Gesuchte: Sand, Ton und Zellen mit Feuerstein, Fossil, Malachit, gediegenem Kupfer und Ocker", built and all_found and not fcfg.is_empty() and ew.errors.is_empty(),
		"%s | Sand %s, Ton %s" % [str(depth), str(sand_col), str(clay_cell)])
	if not (built and all_found):
		return
	var dug_kg := 0.0
	var dug_cells := 0
	var by_mat := {}
	var results := {}
	var targets: Array = [["sand", sand_col], ["clay", clay_cell]]
	for k in want:
		targets.append([k, want[k]])
	for tg in targets:
		var cell: Vector3i = tg[1]
		var drop := Vector3((cell.x + 2.5) * cs, ctx.terrain.surface_y_m(cell.x + 2, cell.z), (cell.z + 0.5) * cs)
		var rs := _excavate_column(life, cell.x, cell.z, cell.y, drop)
		for r in rs:
			if r["ok"]:
				dug_kg += float(r["kg"])
				dug_cells += 1
				by_mat[r["material_id"]] = float(by_mat.get(r["material_id"], 0.0)) + float(r["heap_kg"])
		results[tg[0]] = rs[-1] if not rs.is_empty() else {"ok": false}
	var all_ok := true
	for k in results:
		all_ok = all_ok and bool(results[k]["ok"]) and ctx.terrain.type_at(targets.filter(func(t): return t[0] == k)[0][1]) == 0
	# Massenbilanz: abgebaute Zellen = Haufen + Funde
	var heap_kg := 0.0
	var heap_by := ew.bulk_mass()
	for m in heap_by:
		heap_kg += float(heap_by[m])
	var find_kg := 0.0
	var find_pieces := {}
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		var fk := EarthworksSystem.find_kind_of(p)
		if fk != "":
			find_kg += p.mass_kg
			if not find_pieces.has(fk):
				find_pieces[fk] = p
	var bal_ok := absf(dug_kg - heap_kg - find_kg) < 1e-6 * maxf(1.0, dug_kg)
	for m in by_mat:
		bal_ok = bal_ok and absf(float(by_mat[m]) - float(heap_by.get(m, 0.0))) < 1e-6 * maxf(1.0, float(by_mat[m]))
	_check("M4a/A12 Massenbilanz des Abbaus über %d Zellen aus %d Materialien: Masse der abgebauten Zellen = Masse der Haufen + Masse der Funde (%.1f kg); je Material ein Haufen mit der Summe seiner Zellen" % [dug_cells, by_mat.size(), dug_kg],
		all_ok and bal_ok and by_mat.size() >= 5 and absf(float(ew.totals["kg_dug"]) - dug_kg) < 1e-6 and int(ew.totals["cells_dug"]) == dug_cells, "abgebaut %.3f kg = Haufen %.3f + Funde %.3f | %s" % [dug_kg, heap_kg, find_kg, str(heap_by.keys())])
	# Stoff eines Fundes: genau der aus der Funddefinition (geology.json → find_kinds → model_material); seit Alpha 1.8 Feuerstein aus Feuerstein
	var mats_ok := true
	var mats_txt: Array = []
	for fk2 in ["flint", "malachite", "native_copper", "ochre"]:
		var want_m := str(GeologyModel.find_kinds().get(fk2, {}).get("model_material", "?"))
		var got_m: String = (find_pieces[fk2] as MaterialPiece).material_id if find_pieces.has(fk2) else "fehlt"
		mats_ok = mats_ok and got_m == want_m
		mats_txt.append("%s: %s" % [fk2, got_m])
	_check("A12 Erz, Ton, Sand und Feuerstein sind abbaubar und als Material vorhanden: Haufen aus Sand, Ton, Kalkstein und Erzgestein; Feuerstein, Malachit, gediegenes Kupfer und Ocker als Stücke aus dem Stoff ihrer Funddefinition",
		float(heap_by.get("sand", 0.0)) > 0.0 and float(heap_by.get("clay", 0.0)) > 0.0 and float(heap_by.get("limestone", 0.0)) > 0.0 and float(heap_by.get("ore_rock", 0.0)) > 0.0 and mats_ok,
		", ".join(mats_txt))
	var fossil: MaterialPiece = find_pieces.get("fossil", null)
	var kinds := GeologyModel.find_kinds()
	var fr: Dictionary = results["fossil"]
	_check("A13 Fossilien sind Fundobjekte: beim Abbau der Zelle liegt ein eigenes Stück „Fossil“ neben dem Haufen – frei am Boden, mit Namen, Herkunft und einer Masse aus der Spanne der Fundart; der Haufen der Zelle ist um diese Masse leichter",
		fossil != null and fossil.label == "Fossil" and fossil.is_free() and fossil.shape == "lump" and fossil.mass_kg >= float(kinds["fossil"]["mass_kg"][0]) and fossil.mass_kg <= float(kinds["fossil"]["mass_kg"][1])
		and str(fr.get("find", "")) == "fossil" and int(fr.get("find_id", 0)) == fossil.id and absf(float(fr["heap_kg"]) + float(fr["find_kg"]) - float(fr["kg"])) < 1e-9 and ctx.position_of(fossil.id) != null,
		"%s, %.3f kg" % [fossil.label if fossil != null else "–", fossil.mass_kg if fossil != null else -1.0])
	# E3: jede Zelle liefert ihren Fund genau einmal; gesetztes Material trägt keinen Fund
	var fc: Vector3i = want["fossil"]
	var lime := pal.id_of("limestone")
	var finds0 := int(ew.totals["finds"])
	ctx.terrain.set_material(fc, lime, "test")
	var again: Dictionary = ew.excavate(fc, Vector3((fc.x + 2.5) * cs, ctx.terrain.surface_y_m(fc.x + 2, fc.z), (fc.z + 0.5) * cs), 0, "test")
	var air_cell = null
	for z in range(4, data.size.z - 4):
		for x in range(4, data.size.x - 4):
			var y := ctx.terrain.surface_height(x, z)
			if air_cell == null and ctx.terrain.water_depth_m(x, z) <= 0.0 and GeologyModel.find_at(fcfg, seed, x, y, z, "limestone", false) != "":
				air_cell = Vector3i(x, y, z)
	var placed_r := {"ok": false}
	if air_cell != null:
		ctx.terrain.set_material(air_cell, lime, "test")
		placed_r = ew.excavate(air_cell, Vector3((air_cell.x + 2.5) * cs, ctx.terrain.surface_y_m(air_cell.x + 2, air_cell.z), (air_cell.z + 0.5) * cs), 0, "test")
	_check("E3 Jede Zelle liefert ihren Fund genau einmal: dieselbe Zelle, wieder mit Kalkstein gefüllt und erneut abgebaut, gibt keinen zweiten Fund; aufgesetztes Material (wo vorher Luft war) trägt gar keinen",
		again["ok"] and str(again["find"]) == "" and air_cell != null and placed_r["ok"] and str(placed_r["find"]) == "" and int(ew.totals["finds"]) == finds0 and ew.finds_taken.has(fc),
		"erneut: „%s“ | aufgesetzt: „%s“" % [str(again.get("find", "?")), str(placed_r.get("find", "?"))])
	var sec := ew.to_section()
	var ew2 := EarthworksSystem.new()
	ew2.from_section(JSON.parse_string(JSON.stringify(sec)))
	_check("A14 Abschnitt der Erdarbeiten: Liste der Zellen, die ihren Fund schon geliefert haben, und die Zähler überstehen Speichern und Laden (über JSON)",
		ew2.finds_taken.size() == ew.finds_taken.size() and ew2.finds_taken.has(fc) and int(ew2.totals["cells_dug"]) == int(ew.totals["cells_dug"]) and absf(float(ew2.totals["kg_dug"]) - float(ew.totals["kg_dug"])) < 1e-9
		and int(ew2.totals["finds"]) == int(ew.totals["finds"]), "%d Zellen mit geliefertem Fund" % ew.finds_taken.size())
	var problems := life.audit()
	_check("Q Konsistenzprüfung nach Abbau und Funden ohne Befund", problems.is_empty(), "; ".join(problems).substr(0, 300))


func _t07_dig_save() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_erdarbeiten.json"
	_remove_with_backups(path)
	var life := sc.env(4711, 2)
	var ctx := life.ctx
	var ew: EarthworksSystem = ctx.earthworks
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var a: Creature = ctx.creatures[ids[0]]
	var T := ctx.sim.thermal.ambient_temperature_k
	a.position = _dry_spot(life, sc.center(life) + Vector3(5.0, 0, -5.0))
	ctx.rebuild_spatial_hash()
	var stick: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.45, 0.025, 0.025), T, a.position + Vector3(0.2, 0, 0), "test", "Stab")
	ctx.executor.request(a.id, "equip_tool", int(stick["id"]))
	sc.run_until_idle(life, a.id, 5.0)
	var c1 := _top_cell(life, a, 1, 0)
	var c2 := _top_cell(life, a, 0, 1)
	_dig_until_gone(life, a, c1)
	ctx.executor.request(a.id, "dig", 0, ctx.terrain.cell_center(c2), {"cell": [c2.x, c2.y, c2.z]})
	sc.run(life, 6.0)
	ctx.executor.cancel(a.id, "test", "Abbruch vor dem Speichern")
	var p_before := ew.progress(c2)
	var heap: MaterialPiece = _heaps(life, "soil")[0] if _heaps(life, "soil").size() == 1 else null
	var sv := SaveManager.save(life, path)
	var doc: Dictionary = SaveManager.document(life)
	var sec: Dictionary = (doc["modules"] as Dictionary).get("world.terrain", {})
	_check("A14 Spielstand enthält den Abschnitt „world.terrain“ (Arbeitsfortschritt je Zelle, gelieferte Funde, Zähler); der Abbau selbst steht wie jede Geländeänderung in den geänderten Chunks, das Schüttgut bei den Materialstücken",
		sv["ok"] and heap != null and p_before > 0.05 and p_before < 1.0 and (sec.get("dig_work", []) as Array).size() == 1 and int(sec.get("dig_totals", {}).get("cells_dug", 0)) == 1, str(sv.get("message", "")).substr(0, 160))
	# Der Spielstand wird beim Lesen in EINE Ebene gelegt (SaveManager.flat): kein Schlüssel darf in zwei Abschnitten stehen
	var seen := {}
	var twice: Array = []
	for mid in doc["modules"]:
		if mid == "core":
			continue
		for k in doc["modules"][mid]:
			if k == "v":
				continue
			if seen.has(k):
				twice.append("%s (%s, %s)" % [k, seen[k], mid])
			seen[k] = mid
	_check("A14 Schlüssel der Modulabschnitte sind über alle Module eindeutig – der Abschnitt der Erdarbeiten überschreibt beim Laden keinen fremden Zustand (und umgekehrt)", twice.is_empty() and seen.get("dig_work", "") == "world.terrain", str(twice))
	var life2 := _env()
	var r := SaveManager.load_into(life2, path)
	var ok2: bool = r["ok"]
	var ctx2 := life2.ctx
	var ew2: EarthworksSystem = ctx2.earthworks
	var heaps2 := _heaps(life2, "soil") if ok2 else []
	var h2: MaterialPiece = heaps2[0] if heaps2.size() == 1 else null
	_check("A14 Abbau im Spielstand erhalten: nach dem Laden ist die abgebaute Zelle Luft, der Haufen liegt mit gleicher Masse, Form und Lage da, der Arbeitsfortschritt der angefangenen Zelle ist derselbe, die Zähler stimmen",
		ok2 and ctx2.terrain.type_at(c1) == 0 and ctx2.terrain.type_at(c2) != 0 and h2 != null and heap != null and absf(h2.mass_kg - heap.mass_kg) < 1e-9 and h2.shape == "heap" and h2.dims_m.is_equal_approx(heap.dims_m)
		and h2.position.is_equal_approx(heap.position) and absf(ew2.progress(c2) - p_before) < 1e-9 and int(ew2.totals["cells_dug"]) == 1 and absf(float(ew2.totals["kg_dug"]) - float(ew.totals["kg_dug"])) < 1e-9,
		str(r.get("message", "")).substr(0, 200))
	if ok2:
		var a2: Creature = ctx2.creatures[a.id]
		a2.behavior_enabled = false
		var need := ew2.required_j(ctx2.terrain.type_at(c2))
		var j0 := float(ew2.totals["work_j"])
		var rest := _dig_until_gone(life2, a2, c2)
		_check("A14 Nach dem Laden weitergraben: die angefangene Zelle braucht nur noch die restliche Arbeit (%.0f %% waren schon geleistet); ihr Material kommt auf den geladenen Haufen" % (100.0 * p_before),
			ctx2.terrain.type_at(c2) == 0 and float(ew2.totals["work_j"]) - j0 < need * (1.0 - p_before) + need * 0.05 and float(ew2.totals["work_j"]) - j0 > need * (1.0 - p_before) - 1e-6
			and _heaps(life2, "soil").size() == 1 and absf((_heaps(life2, "soil")[0] as MaterialPiece).mass_kg - 2.0 * heap.mass_kg) < 1e-9 and a2.held_object_id == int(stick["id"]),
			"%d Schläge, %.1f J von %.1f J | %s" % [rest["strikes"], float(ew2.totals["work_j"]) - j0, need, rest["last"]])
		var problems := life2.audit()
		_check("Q Konsistenzprüfung nach Laden und Weitergraben ohne Befund", problems.is_empty(), "; ".join(problems).substr(0, 300))
	_remove_with_backups(path)


# ── AP4 / M3b, M4b, M4c, A3–A6, A14: Tragen, Abladen, Verbauen ───────

func _act(life: LifeSimulation, cr: Creature, type: String, target: int = 0, pos = null, params: Dictionary = {}, max_s: float = 60.0) -> Dictionary:
	var r: Dictionary = life.ctx.executor.request(cr.id, type, target, pos, params)
	if not r["result"].ok:
		return {"ok": false, "code": str(r["result"].code), "message": str(r["result"].message), "consumed": {}, "secs": 0.0}
	var a: GameAction = r["action"]
	var t0 := life.ctx.now()
	sc.run_until_idle(life, cr.id, max_s)
	return {"ok": a.status == ActionDefinition.STATUS_SUCCEEDED, "code": a.result_code, "message": a.result_message, "consumed": a.consumed, "secs": life.ctx.now() - t0}


## Lässt ein Wesen an einer Zelle stampfen, bis sie steht (mehrere Handlungen). {"strikes", "last", "ok"}
func _compact_until_done(life: LifeSimulation, cr: Creature, cell: Vector3i, heap_id: int, max_actions: int = 30) -> Dictionary:
	var strikes := 0
	var last := {}
	for i in max_actions:
		if life.ctx.terrain.type_at(cell) != 0:
			break
		last = _act(life, cr, "compact", heap_id, life.ctx.terrain.cell_center(cell), {"cell": [cell.x, cell.y, cell.z]}, 120.0)
		strikes += int(last["consumed"].get("strikes", 0))
		if not last["ok"]:
			break
	return {"strikes": strikes, "last": last, "ok": life.ctx.terrain.type_at(cell) != 0}


func _ledger_gap(ew: EarthworksSystem) -> float:
	var l := ew.ledger()
	return absf(float(l["dug_kg"]) - float(l["placed_kg"]) - float(l["heaps_kg"]) - float(l["loads_kg"]) - float(l["finds_kg"]) - float(l.get("worked_kg", 0.0)))


func _t08_carry_build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_erdbau.json"
	_remove_with_backups(path)
	var life := sc.env(4711, 2)
	var ctx := life.ctx
	var ew: EarthworksSystem = ctx.earthworks
	var pal := life.world.palette
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var a: Creature = ctx.creatures[ids[0]]
	var T := ctx.sim.thermal.ambient_temperature_k
	var cs := ctx.terrain.cell_size()
	var spot := _dry_spot(life, sc.center(life) + Vector3(6.0, 0, 4.0))
	a.position = spot
	(ctx.creatures[ids[1]] as Creature).position = spot + Vector3(-1.5, 0, -1.5)
	ctx.rebuild_spatial_hash()
	_check("M3a/M3b Handlungen „take_bulk“ (aufnehmen), „dump_bulk“ (abladen) und „compact“ (verbauen, verdichten) sind angemeldet; die Bewegung „Verdichten“ ist freigegeben",
		ActionDefinition.has_type("take_bulk") and ActionDefinition.has_type("dump_bulk") and ActionDefinition.has_type("compact") and ctx.executor.impls.has("compact") and CreatureAnimator.PREPARED_ONLY.is_empty() and "compact" in CreatureAnimator.WORK_ANIMS)
	var stick: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.45, 0.025, 0.025), T, a.position + Vector3(0.2, 0, 0), "test", "Stab")
	_act(life, a, "equip_tool", int(stick["id"]))
	var c0 := _top_cell(life, a, 1, 0)
	var c1 := _top_cell(life, a, 1, 1)
	_dig_until_gone(life, a, c0)
	var m_soil := ew.mats.cell_mass_kg(pal.id_of("soil"), cs)
	var heap: MaterialPiece = _heaps(life, "soil")[0] if _heaps(life, "soil").size() == 1 else null
	var gap0 := _ledger_gap(ew)
	# M3b: aufnehmen – nur mit freien Händen, höchstens die Tragegrenze
	var lim2 := ToolUseSystem.carry_limit_two_kg(a, ctx)
	var lim1 := ToolUseSystem.carry_limit_kg(a, ctx)
	var with_tool := _act(life, a, "take_bulk", heap.id)
	_act(life, a, "drop")
	var load1 := _act(life, a, "take_bulk", heap.id, null, {"kg": 50.0})
	var lp: MaterialPiece = ctx.material_pieces.get(a.held_object_id, null)
	_check("M3b Schüttgut aufnehmen: mit dem Werkzeug in der Hand abgewiesen („erst ablegen“); mit beiden freien Händen nimmt das Wesen eine Ladung vom Haufen – nie mehr als seine Tragegrenze (%.2f kg), auch wenn mehr verlangt wird; der Haufen ist um genau diese Masse leichter" % lim2,
		not with_tool["ok"] and with_tool["code"] == "hands_full" and load1["ok"] and lp != null and absf(lp.mass_kg - lim2) < 1e-9 and a.hold_mode == "two" and lp.material_id == "soil" and lp.shape == "lump"
		and absf(heap.mass_kg - (m_soil - lim2)) < 1e-9 and absf(heap.shape_volume_m3() - heap.heap_volume_m3()) < 1e-6,
		"%s | Ladung %.3f kg, Haufen %.3f kg" % [with_tool["message"], lp.mass_kg if lp != null else -1.0, heap.mass_kg])
	var dig_blocked: Dictionary = ctx.executor.request(a.id, "dig", 0, ctx.terrain.cell_center(c1), {"cell": [c1.x, c1.y, c1.z]})
	var take_again: Dictionary = ctx.executor.request(a.id, "take_bulk", heap.id)
	_check("A3 Tragfähigkeit: wer eine Ladung mit beiden Händen trägt, kann weder graben noch eine zweite Ladung nehmen", not dig_blocked["result"].ok and str(dig_blocked["result"].code) == "hands_full"
		and not take_again["result"].ok and str(take_again["result"].code) == "hands_full", "%s | %s" % [dig_blocked["result"].message, take_again["result"].message])
	_check("A5 Massenerhaltung, Ladung in der Hand: abgebaut − verbaut = Haufen + Ladungen + Funde", gap0 < 1e-6 and _ledger_gap(ew) < 1e-6, "Abweichung %.9f kg" % _ledger_gap(ew))
	# A3: Transport – drei Ladungen über 5 m
	var home := a.position
	var site := _dry_spot(life, home + Vector3(0, 0, 5.5))
	var dist := ctx.distance_xz(home, site)
	var t_start := ctx.now()
	var trips := 0
	var loads: Array = [lp.mass_kg]
	var walk_ok := true
	var per_trip: Array = []
	for i in 3:
		var t_trip := ctx.now()
		if i > 0:
			var tk := _act(life, a, "take_bulk", heap.id)
			walk_ok = walk_ok and tk["ok"]
			loads.append(float(tk["consumed"].get("kg", 0.0)))
		var go := _act(life, a, "move_to", 0, site, {}, 60.0)
		var dp := _act(life, a, "dump_bulk")
		var back := _act(life, a, "move_to", 0, home, {}, 60.0)
		walk_ok = walk_ok and go["ok"] and dp["ok"] and back["ok"]
		trips += 1
		per_trip.append(ctx.now() - t_trip)
	var t_total := ctx.now() - t_start
	var site_heaps: Array = []
	for hp in _heaps(life, "soil"):
		if ctx.distance_xz((hp as MaterialPiece).position, site) < 1.5:
			site_heaps.append(hp)
	var moved := 0.0
	for kg in loads:
		moved += float(kg)
	var site_kg: float = (site_heaps[0] as MaterialPiece).mass_kg if site_heaps.size() == 1 else -1.0
	_check("A3 Transport benötigt Zeit und Tragfähigkeit: %.1f kg Erde über %.1f m brauchen drei Gänge (je höchstens %.2f kg); jeder Gang kostet Zeit für Aufnehmen, Hinweg, Abladen und Rückweg; am Ziel liegt ein Haufen mit genau der getragenen Masse" % [moved, dist, lim2],
		walk_ok and trips == 3 and loads.size() == 3 and absf(moved - 3.0 * lim2) < 1e-6 and site_heaps.size() == 1 and absf(site_kg - moved) < 1e-6 and absf(heap.mass_kg - (m_soil - moved)) < 1e-6
		and float(per_trip[1]) > 2.0 * dist / 3.0 and absf(float(per_trip[2]) - float(per_trip[1])) < 0.35 * float(per_trip[1]) and a.held_object_id == 0,
		"Gänge %s s, gesamt %.1f s, am Ziel %.3f kg" % [str(per_trip.map(func(v): return snappedf(v, 0.1))), t_total, site_kg])
	_check("A5 Massenerhaltung nach dem Transport: kein Gramm entstanden oder verloren (Haufen am Abbauort + Haufen am Ziel = abgebaute Zelle)", _ledger_gap(ew) < 1e-6 and absf(heap.mass_kg + site_kg - m_soil) < 1e-6, "Abweichung %.9f kg" % _ledger_gap(ew))
	# A4/M4c: Verbauen verbraucht reale Mengen – zu wenig Material → keine Zelle
	sc.set_hunger(a, 0.0)
	_act(life, a, "equip_tool", int(stick["id"]))
	var short := _act(life, a, "compact", heap.id, ctx.terrain.cell_center(c0), {"cell": [c0.x, c0.y, c0.z]})
	var air_cell := Vector3i(c0.x, c0.y + 3, c0.z)
	var floating: Dictionary = ew.check_build_cell(air_cell)
	var full_cell := Vector3i(c0.x, c0.y - 1, c0.z)
	var occupied: Dictionary = ew.check_build_cell(full_cell)
	_check("A4/M4c Verbauen verbraucht reale Mengen: mit %.1f kg im Haufen entsteht keine Zelle Erde (sie braucht %.1f kg) – „das Material reicht nicht“; eine Zelle ohne Halt und eine schon feste Zelle werden abgewiesen" % [heap.mass_kg, m_soil],
		not short["ok"] and short["code"] == "not_enough" and ctx.terrain.type_at(c0) == 0 and not floating["ok"] and floating["code"] == "no_support" and not occupied["ok"] and occupied["code"] == "occupied",
		"%s | %s | %s" % [short["message"], floating["message"], occupied["message"]])
	# zweite Zelle abbauen → genug Material; dann die erste Grube wieder füllen
	_dig_until_gone(life, a, c1)
	var kg_before := heap.mass_kg
	var vol_before := heap.heap_volume_m3()
	var placed0 := int(ew.totals["cells_placed"])
	var bj0 := float(ew.totals["build_j"])
	var built := _compact_until_done(life, a, c0, heap.id)
	var need_b := ew.required_build_j(pal.id_of("soil"))
	_check("A4/M4c Platzieren: die Zelle entsteht aus dem Haufen, der Haufen ist um genau die Masse einer Zelle leichter (%.1f kg); die Zelle ist wieder festes Gelände (Erde)" % m_soil,
		built["ok"] and ctx.terrain.type_at(c0) == pal.id_of("soil") and ctx.terrain.is_solid(c0) and absf(kg_before - heap.mass_kg - m_soil) < 1e-9 and int(ew.totals["cells_placed"]) == placed0 + 1
		and float(ew.totals["build_j"]) - bj0 >= need_b and float(ew.totals["build_j"]) - bj0 < need_b * 1.1,
		"%d Schläge, Haufen %.3f → %.3f kg | %s" % [built["strikes"], kg_before, heap.mass_kg, str(built["last"].get("message", ""))])
	var vol_after := heap.heap_volume_m3()
	_check("A6/M4b Verdichten ändert das Volumen, nicht die Masse: %.1f kg Erde lagen lose mit %.4f m³ im Haufen und füllen fest gestampft eine Zelle von %.4f m³ (das 0,8-Fache)" % [m_soil, vol_before - vol_after, cs * cs * cs],
		absf((vol_before - vol_after) - cs * cs * cs * 1.25) < 1e-9 and absf(ew.mats.cell_mass_kg(ctx.terrain.type_at(c0), cs) - (kg_before - heap.mass_kg)) < 1e-9 and _ledger_gap(ew) < 1e-6,
		"loses Volumen %.5f m³ → Zelle %.5f m³, Masse %.3f kg → %.3f kg" % [vol_before - vol_after, cs * cs * cs, kg_before - heap.mass_kg, ew.mats.cell_mass_kg(ctx.terrain.type_at(c0), cs)])
	# abgebrochenes Verbauen + Ladung in der Hand im Spielstand
	_dig_until_gone(life, a, _top_cell(life, a, -1, 0))
	var c2 := Vector3i(c1.x, c1.y, c1.z)
	ctx.executor.request(a.id, "compact", heap.id, ctx.terrain.cell_center(c2), {"cell": [c2.x, c2.y, c2.z]})
	sc.run(life, 5.0)
	ctx.executor.cancel(a.id, "test", "Abbruch vor dem Speichern")
	var bp := ew.build_progress(c2)
	_act(life, a, "drop")
	var held := _act(life, a, "take_bulk", heap.id)
	var held_kg := float(held["consumed"].get("kg", 0.0))
	var heap_kg := heap.mass_kg
	var sv := SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var ok2: bool = lr["ok"]
	var ew2: EarthworksSystem = life2.ctx.earthworks
	var a2: Creature = life2.ctx.creatures.get(a.id, null) if ok2 else null
	var lp2: MaterialPiece = life2.ctx.material_pieces.get(a2.held_object_id, null) if a2 != null else null
	_check("A14 Bau im Spielstand erhalten: die verbaute Zelle ist festes Gelände, der angefangene Bau hat denselben Fortschritt, das Wesen trägt seine Ladung weiter, die Zähler und die Mengenbilanz stimmen",
		sv["ok"] and ok2 and bp > 0.1 and bp < 1.0 and life2.ctx.terrain.type_at(c0) == pal.id_of("soil") and life2.ctx.terrain.type_at(c2) == 0 and absf(ew2.build_progress(c2) - bp) < 1e-9
		and lp2 != null and absf(lp2.mass_kg - held_kg) < 1e-9 and a2.hold_mode == "two" and int(ew2.totals["cells_placed"]) == int(ew.totals["cells_placed"]) and _ledger_gap(ew2) < 1e-6,
		"%s | Baufortschritt %.3f, Ladung %.3f kg" % [str(lr.get("message", "")).substr(0, 120), bp, held_kg])
	if ok2:
		a2.behavior_enabled = false
		var dp2 := _act(life2, a2, "dump_bulk")
		var h2: MaterialPiece = null
		for hp in _heaps(life2, "soil"):
			if (hp as MaterialPiece).id == heap.id:
				h2 = hp
		_check("A14 Nach dem Laden abladen: die getragene Ladung geht wieder im Haufen auf – er hat danach die Masse von vor dem Aufnehmen", dp2["ok"] and h2 != null and absf(h2.mass_kg - (heap_kg + held_kg)) < 1e-6 and a2.held_object_id == 0 and _ledger_gap(ew2) < 1e-6,
			"%s | Haufen %.3f kg" % [dp2["message"], h2.mass_kg if h2 != null else -1.0])
	# Bruchstein: Stein abbauen, tragen, als Zelle setzen (das Wesen frisst im Test nicht – vorher satt machen)
	var stone := pal.id_of("stone")
	sc.set_hunger(a, 0.0)
	_act(life, a, "dump_bulk")
	var cst := _top_cell(life, a, -1, -1)
	ctx.terrain.set_material(cst, stone, "test")
	var fist: Dictionary = ConstructionSystem.new_piece(ctx, "stone", "lump", Vector3(0.07, 0.07, 0.07), T, a.position + Vector3(0.2, 0, 0.1), "test", "Stein")
	_act(life, a, "equip_tool", int(fist["id"]))
	_dig_until_gone(life, a, cst, 60)
	var sh: MaterialPiece = _heaps(life, "stone")[0] if _heaps(life, "stone").size() == 1 else null
	var m_stone := ew.mats.cell_mass_kg(stone, cs)
	var set_stone := _compact_until_done(life, a, cst, sh.id if sh != null else 0, 40)
	_check("M3b/M4c Bruchstein: eine abgebaute Zelle Stein liegt als Haufen von %.1f kg da und lässt sich wieder als Zelle Stein setzen – aus dem Schüttgut einer Zelle wird genau eine Zelle; danach ist der Haufen verschwunden" % m_stone,
		sh != null and set_stone["ok"] and ctx.terrain.type_at(cst) == stone and _heaps(life, "stone").is_empty() and _ledger_gap(ew) < 1e-6, "%d Schläge | %s" % [set_stone["strikes"], str(set_stone["last"].get("message", ""))])
	var problems := life.audit()
	_check("Q Konsistenzprüfung nach Tragen, Abladen und Verbauen ohne Befund", problems.is_empty(), "; ".join(problems).substr(0, 300))
	_remove_with_backups(path)


# ── AP5 / M5, A7: Stabilität ───────

## Ebene Fläche aus Stein für einen Versuch: füllt die Spalten x0 … x0+w−1, z0 … z0+d−1 bis zur höchsten Oberfläche
## des Felds auf. Rückgabe: Höhe der Fläche (erste freie Zelle).
func _platform(life: LifeSimulation, x0: int, z0: int, w: int, d: int) -> int:
	var ta := life.ctx.terrain
	var top := 0
	for z in range(z0, z0 + d):
		for x in range(x0, x0 + w):
			top = maxi(top, ta.surface_height(x, z))
	var stone := life.world.palette.id_of("stone")
	for z in range(z0, z0 + d):
		for x in range(x0, x0 + w):
			for y in range(ta.surface_height(x, z), top):
				ta.set_material(Vector3i(x, y, z), stone, "test")
	return top


## Tunnelversuch auf der Fläche: Wände bei x0 und x0+width+1, dazwischen `width` freie Zellen, darüber eine Decke
## aus `roof` über die ganze Länge. Rückgabe: Liste der Deckenzellen über dem freien Raum.
func _tunnel(life: LifeSimulation, x0: int, z: int, h: int, width: int, wall: int, roof: int) -> Array:
	var ta := life.ctx.terrain
	ta.set_material(Vector3i(x0, h, z), wall, "test")
	ta.set_material(Vector3i(x0 + width + 1, h, z), wall, "test")
	var cells: Array = []
	for x in range(x0, x0 + width + 2):
		ta.set_material(Vector3i(x, h + 1, z), roof, "test")
		if x > x0 and x < x0 + width + 1:
			cells.append(Vector3i(x, h + 1, z))
	return cells


func _count_type(life: LifeSimulation, t: int, x0: int, x1: int, z0: int, z1: int, y0: int, y1: int) -> int:
	var n := 0
	for z in range(z0, z1):
		for x in range(x0, x1):
			for y in range(y0, y1):
				if life.ctx.terrain.type_at(Vector3i(x, y, z)) == t:
					n += 1
	return n


func _t09_stability() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_stabilitaet.json"
	_remove_with_backups(path)
	var life := sc.env(4711, 2)
	var ctx := life.ctx
	var ta := ctx.terrain
	var ew: EarthworksSystem = ctx.earthworks
	var st: StabilitySystem = ew.stability
	var pal := life.world.palette
	var cs := ta.cell_size()
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var a: Creature = ctx.creatures[ids[0]]
	var b: Creature = ctx.creatures[ids[1]]
	var soil := pal.id_of("soil")
	var sand := pal.id_of("sand")
	var clay := pal.id_of("clay")
	var stone := pal.id_of("stone")
	var gravel := pal.id_of("gravel")
	sc.run(life, 2.0)
	_check("M5 Unberührtes Gelände wird nicht geprüft: ohne Geländeänderung gibt es keine vorgemerkten Spalten und keine Bewegung – gewachsener Boden steht", st.dirty.is_empty() and int(st.totals["slumped"]) == 0 and int(st.totals["collapsed"]) == 0)
	# Versuchsfläche aus Stein in einer Ecke der Karte (30 × 20 Spalten), alle Versuche stehen darauf
	var ox := 3
	var oz := 3
	var h := _platform(life, ox, oz, 30, 20)
	var px := ox + 4
	var pz := oz + 4
	a.position = Vector3((ox + 28.5) * cs, float(h) * cs, (oz + 18.5) * cs)
	b.position = Vector3((ox + 27.5) * cs, float(h) * cs, (oz + 18.5) * cs)
	ctx.rebuild_spatial_hash()
	sc.run(life, 2.0)
	# (a) Rutschen: ein Turm aus Sand, vier Zellen hoch
	for y in range(h, h + 4):
		ta.set_material(Vector3i(px, y, pz), sand, "test")
	var sand0 := _count_type(life, sand, px - 4, px + 5, pz - 4, pz + 5, h, h + 6)
	life.step(DT)
	var after_one := int(st.totals["slumped"])
	sc.run(life, 4.0)
	var sand1 := _count_type(life, sand, px - 4, px + 5, pz - 4, pz + 5, h, h + 6)
	var max1 := 0
	var max2 := 0
	for z in range(pz - 3, pz + 4):
		for x in range(px - 3, px + 4):
			var hc := ta.surface_height(x, z)
			if ta.type_at(Vector3i(x, hc - 1, z)) != sand:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				max1 = maxi(max1, hc - ta.surface_height(x + d.x, z + d.y))
				max2 = maxi(max2, hc - ta.surface_height(x + 2 * d.x, z + 2 * d.y))
	_check("M5a/A7 Loses Material rutscht: ein Turm aus vier Zellen Sand steht nicht – die Zellen rutschen Takt für Takt auf die Nachbarspalten (nicht alle auf einmal), bis keine Sandspalte mehr als eine Zelle über ihrer Nachbarin und der übernächsten liegt; keine Zelle Sand geht verloren",
		sand0 == 4 and sand1 == 4 and after_one == 1 and int(st.totals["slumped"]) >= 2 and ta.surface_height(px, pz) - h <= 2 and max1 <= 1 and max2 <= 1 and st.dirty.is_empty(),
		"gerutscht %d Zellen, Turmhöhe %d → %d, größte Stufe %d, über zwei Spalten %d" % [st.totals["slumped"], 4, ta.surface_height(px, pz) - h, max1, max2])
	# Kies ebenso; bindiger Boden (Erde, Ton) und Fels stehen als Turm
	var gx := ox + 13
	var hg := h
	for y in range(hg, hg + 3):
		ta.set_material(Vector3i(gx, y, pz), gravel, "test")
	var bx := ox + 19
	var hb := h
	for y in range(hb, hb + 3):
		ta.set_material(Vector3i(bx, y, pz), soil, "test")
		ta.set_material(Vector3i(bx + 2, y, pz), clay, "test")
		ta.set_material(Vector3i(bx + 4, y, pz), stone, "test")
	var slumped_before := int(st.totals["slumped"])
	sc.run(life, 4.0)
	_check("M5a Böschungswinkel je Material: ein Turm aus Kies rutscht wie Sand; Türme aus Erde, Ton und Stein (drei Zellen hoch) bleiben stehen – bindiger Boden und Fels rutschen nicht",
		ta.surface_height(gx, pz) - hg <= 2 and _count_type(life, gravel, gx - 3, gx + 4, pz - 3, pz + 4, hg, hg + 4) == 3 and int(st.totals["slumped"]) > slumped_before
		and ta.surface_height(bx, pz) == hb + 3 and ta.surface_height(bx + 2, pz) == hb + 3 and ta.surface_height(bx + 4, pz) == hb + 3,
		"Kies %d hoch, Erde %d, Ton %d, Stein %d" % [ta.surface_height(gx, pz) - hg, ta.surface_height(bx, pz) - hb, ta.surface_height(bx + 2, pz) - hb, ta.surface_height(bx + 4, pz) - hb])
	# (b) Decken: Tunnel mit 1, 2 und 3 Zellen Breite unter einer Decke aus Erde
	var tz := oz + 11
	var ht := h
	var col0 := int(st.totals["collapsed"])
	var r1 := _tunnel(life, ox, tz, ht, 1, soil, soil)
	var r2 := _tunnel(life, ox + 5, tz, ht, 2, soil, soil)
	var r3 := _tunnel(life, ox + 11, tz, ht, 3, soil, soil)
	sc.run(life, 2.0)
	var holds := func(cells: Array, t: int) -> Array:
		var out: Array = []
		for c in cells:
			out.append(ta.type_at(c) == t)
		return out
	var mid3: Vector3i = r3[1]
	_check("M5a/A7 Decke aus Erde: über einem Gang von einer oder zwei Zellen Breite hält sie (jede Deckenzelle grenzt an eine gestützte); über drei Zellen fällt die mittlere Zelle senkrecht auf den Boden des Gangs – als Erde, eine Zelle bleibt eine Zelle",
		holds.call(r1, soil) == [true] and holds.call(r2, soil) == [true, true] and holds.call(r3, soil) == [true, false, true] and ta.type_at(Vector3i(mid3.x, ht, mid3.z)) == soil
		and int(st.totals["collapsed"]) == col0 + 1, "1 breit %s, 2 breit %s, 3 breit %s, eingestürzt %d" % [str(holds.call(r1, soil)), str(holds.call(r2, soil)), str(holds.call(r3, soil)), int(st.totals["collapsed"]) - col0])
	# Ton trägt weiter, Sand gar nicht, Fels wie bisher
	var col1 := int(st.totals["collapsed"])
	var rc3 := _tunnel(life, ox, tz + 3, ht, 3, soil, clay)
	var rc5 := _tunnel(life, ox + 7, tz + 3, ht, 5, soil, clay)
	var rs3 := _tunnel(life, ox + 16, tz + 3, ht, 3, soil, stone)
	sc.run(life, 2.0)
	var clay_ok: bool = holds.call(rc3, clay) == [true, true, true] and holds.call(rc5, clay) == [true, true, false, true, true] and holds.call(rs3, stone) == [true, true, true]
	var col2 := int(st.totals["collapsed"])
	var rsand := _tunnel(life, ox + 23, tz + 3, ht, 2, soil, sand)
	sc.run(life, 3.0)
	_check("M5a Überhänge je Material: eine Decke aus Ton trägt über drei Zellen und verliert über fünf Zellen nur die mittlere; eine Decke aus Stein trägt wie bisher; eine Decke aus Sand trägt gar nicht – beide Zellen über dem Gang fallen",
		clay_ok and col2 == col1 + 1 and holds.call(rsand, sand) == [false, false] and int(st.totals["collapsed"]) == col2 + 2 and _count_type(life, sand, ox + 21, ox + 30, tz + 1, tz + 6, ht, ht + 3) == 4,
		"Ton 3: %s, Ton 5: %s, Stein 3: %s, Sand 2: %s" % [str(holds.call(rc3, clay)), str(holds.call(rc5, clay)), str(holds.call(rs3, stone)), str(holds.call(rsand, sand))])
	# Holzstütze: unter der mittleren Zelle eines drei Zellen breiten Gangs
	var T := ctx.sim.thermal.ambient_temperature_k
	var col3 := int(st.totals["collapsed"])
	# Bauablauf wie in echt: erst ist der Gang zwei Zellen breit (die dritte Zelle steht noch), dann kommt die Stütze
	# unter die künftige Mitte, dann wird die dritte Zelle weggenommen
	var rp := _tunnel(life, ox, tz + 6, ht, 3, soil, soil)
	var pm: Vector3i = rp[1]
	var last_cell := Vector3i((rp[2] as Vector3i).x, ht, pm.z)
	ta.set_material(last_cell, soil, "test")
	var short_rod: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.3, 0.03, 0.03), T, ta.cell_center(Vector3i(pm.x, ht, pm.z)), "test", "kurzer Stab")
	var rod: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.5, 0.04, 0.04), T, Vector3((pm.x + 0.8) * cs, float(ht) * cs, (pm.z - 1 + 0.5) * cs), "test", "Stab")
	var stone_rod: Dictionary = ConstructionSystem.new_piece(ctx, "stone", "lump", Vector3(0.1, 0.1, 0.1), T, ta.cell_center(Vector3i(pm.x, ht, pm.z)), "test", "Stein")
	var too_short: Dictionary = st.add_prop(short_rod["piece"], Vector3i(pm.x, ht, pm.z))
	var not_wood: Dictionary = st.add_prop(stone_rod["piece"], Vector3i(pm.x, ht, pm.z))
	var no_roof: Dictionary = st.check_prop_cell(Vector3i(ox + 12, ht, tz + 6))
	# das Wesen setzt die Stütze selbst
	a.position = Vector3((pm.x + 0.5) * cs, float(ht) * cs, (pm.z - 1 + 0.5) * cs)
	ctx.rebuild_spatial_hash()
	sc.set_hunger(a, 0.0)
	var eq := _act(life, a, "equip_tool", int(rod["id"]))
	var placed := _act(life, a, "place_prop", 0, ta.cell_center(Vector3i(pm.x, ht, pm.z)), {"cell": [pm.x, ht, pm.z]})
	ta.set_material(last_cell, 0, "test")
	sc.run(life, 3.0)
	var with_prop: Array = holds.call(rp, soil)
	_check("M5b Holzstütze: ein Wesen stellt einen Holzstab unter die künftige Mitte der Decke, dann wird der Gang auf drei Zellen verbreitert – die Decke hält ganz (ohne Stütze fiele die mittlere Zelle); ein zu kurzer Stab, ein Stein und eine Stelle ohne Decke werden abgewiesen",
		eq["ok"] and placed["ok"] and with_prop == [true, true, true] and int(st.totals["collapsed"]) == col3 and st.props.has(Vector3i(pm.x, ht, pm.z)) and a.held_object_id == 0
		and not too_short["ok"] and too_short["code"] == "too_short" and not not_wood["ok"] and not_wood["code"] == "not_a_prop" and not no_roof["ok"] and no_roof["code"] == "no_roof",
		"aufnehmen: %s | %s | Decke %s | %s | %s | %s" % [eq["message"], placed["message"], str(with_prop), too_short["message"], not_wood["message"], no_roof["message"]])
	# Spielstand: Stütze und vorgemerkte Spalten bleiben erhalten
	ta.set_material(Vector3i(px + 2, ta.surface_height(px + 2, pz), pz), sand, "test")
	ta.set_material(Vector3i(px + 2, ta.surface_height(px + 2, pz), pz), sand, "test")
	ta.set_material(Vector3i(px + 2, ta.surface_height(px + 2, pz), pz), sand, "test")
	var dirty_n := st.dirty.size()
	var sv := SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var ok2: bool = lr["ok"]
	var st2: StabilitySystem = life2.ctx.earthworks.stability if ok2 else null
	var kept: bool = ok2 and st2.props.has(Vector3i(pm.x, ht, pm.z)) and st2.dirty.size() == dirty_n and dirty_n > 0 and int(st2.totals["collapsed"]) == int(st.totals["collapsed"])
	var slump2 := 0
	var roof2: Array = []
	if ok2:
		for id in life2.ctx.creatures:
			(life2.ctx.creatures[id] as Creature).behavior_enabled = false
		var before := int(st2.totals["slumped"])
		sc.run(life2, 4.0)
		slump2 = int(st2.totals["slumped"]) - before
		for c in rp:
			roof2.append(life2.ctx.terrain.type_at(c) == soil)
	_check("A7/A14 Stabilität im Spielstand: die Stütze und die zur Prüfung vorgemerkten Spalten werden gespeichert – nach dem Laden rutscht der noch unruhige Sand weiter und die gestützte Decke hält",
		sv["ok"] and kept and slump2 >= 1 and roof2 == [true, true, true] and st2.dirty.is_empty(), "%s | %d vorgemerkte Spalten, nach dem Laden %d Zellen gerutscht, Decke %s" % [str(lr.get("message", "")).substr(0, 80), dirty_n, slump2, str(roof2)])
	# Einsturz trifft ein Wesen: die Stütze wird weggenommen, ein Wesen steht im Gang
	sc.run(life, 4.0)
	b.position = Vector3((pm.x + 0.5) * cs, float(ht) * cs, (pm.z + 0.5) * cs)
	a.position = Vector3((pm.x + 0.5) * cs, float(ht) * cs, (pm.z - 3 + 0.5) * cs)
	ctx.rebuild_spatial_hash()
	var vit0 := b.health.vitality()
	var dmg0 := b.health.damage_of(b.plan.root_id())
	(rod["piece"] as MaterialPiece).position += Vector3(4.0, 0, 3.0)
	var hit0 := int(st.totals["hit"])
	sc.run(life, 3.0)
	var ev := 0
	for e in life.sim.event_log.all_entries():
		if str(e.get("type", "")) == "terrain_collapsed" and int((e.get("data", {}) as Dictionary).get("hit", 0)) == 1:
			ev += 1
	_check("A7 Einsturz gefährdet Wesen: wird die Stütze weggenommen, trägt sie nicht mehr – die Deckenzelle fällt, das Wesen im Gang wird getroffen (Schaden am Rumpf, Ereignis mit Warnung) und steht danach auf dem Schutt, nicht darin",
		not st.props.has(Vector3i(pm.x, ht, pm.z)) and holds.call(rp, soil) == [true, false, true] and int(st.totals["hit"]) == hit0 + 1 and b.health.damage_of(b.plan.root_id()) > dmg0 and b.alive
		and absf(b.position.y - float(ht + 1) * cs) < 1e-6 and ev == 1, "Schaden am Rumpf %.2f → %.2f, Lebenskraft %.2f → %.2f" % [dmg0, b.health.damage_of(b.plan.root_id()), vit0, b.health.vitality()])
	var problems := life.audit()
	_check("Q Konsistenzprüfung nach Rutschen, Einsturz und Stützen ohne Befund", problems.is_empty(), "; ".join(problems).substr(0, 300))
	_remove_with_backups(path)


# ── AP6 / M6, A10, Ü2, E7: Gruben, Tunnel und Wasser ───────

## Künstliches Küstenprofil für das Gezeitengebiet: im Süden tiefes Meer, nach Norden ansteigend, Wellen, Zufall und
## ein Riff mit Lücken (dahinter Tümpel). Nur Bodenhöhen – das Gezeitengebiet braucht nichts anderes.
func _tide_field(w: int, d: int, seed: int) -> WaterSystem:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var wa := WaterSystem.new()
	wa.w = w
	wa.d = d
	wa.cell = 0.5
	wa.area = 0.25
	wa.ground.resize(w * d)
	wa.amount.resize(w * d)
	for z in d:
		for x in w:
			var h := 8.0 + float(d - 1 - z) * 0.55 + 2.0 * sin(float(x) * 0.4) + float(rng.randi_range(-1, 1))
			if z == d / 2 and x % 9 != 4:
				h += 4.0
			wa.ground[x + w * z] = maxi(1, int(round(h)))
	return wa


func _tide_for(wa: WaterSystem, mean_m: float) -> TideSystem:
	var ts := TideSystem.new()
	ts.setup((db.config("climate").get("tides", {}) as Dictionary).duplicate(true))
	ts.depth_marks = PackedFloat64Array([0.25, 0.6])
	ts.build(wa, wa.cell, mean_m, true, "sued")
	return ts


## "" = beide Gezeitengebiete sind gleich; sonst der Name des ersten abweichenden Felds.
func _tide_diff(a: TideSystem, b: TideSystem) -> String:
	if a._thr != b._thr: return "Schwellen"
	if a.domain != b.domain: return "Gezeitengebiet"
	if a.mask != b.mask: return "Meeresfläche"
	if a.cols != b.cols: return "Band"
	if a._ground_m != b._ground_m: return "Bodenhöhen des Bands"
	if a._thr_m != b._thr_m: return "Schwellen des Bands"
	if a._cls != b._cls: return "Art der Spalten"
	if a._key != b._key: return "Sortierschlüssel"
	if a.domain_count != b.domain_count or a.deep_count != b.deep_count or a.pools != b.pools: return "Zähler"
	if a.enabled != b.enabled: return "enabled"
	return ""


## Neues Spiel auf einer Kartenvorlage mit n Wesen ohne eigenes Verhalten.
func _map_env(map_id: String, n: int) -> LifeSimulation:
	var life := _env()
	var tpl := MapTemplate.load_id(map_id)
	if not life.build_world(tpl.default_seed, map_id):
		return null
	life._create_food_sources(tpl.default_seed)
	var r: Dictionary = PopulationSpawner.spawn(life.ctx, n, tpl.default_seed + 5000, life.tree_node.position)
	life.game_ready = r["ok"]
	for id in life.ctx.creatures:
		life.ctx.creatures[id].behavior_enabled = false
		sc.set_hunger(life.ctx.creatures[id], 0.0)
	return life


## Zahlenwerte zweier Wörterbücher gleich bis auf Rundung (relativ 1e-12, wie die Prüfungen des Wasserkreislaufs
## in test_climate.gd); andere Werte genau gleich, verschachtelte Wörterbücher rekursiv.
func _close(a, b) -> bool:
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		if _sorted(a.keys()) != _sorted(b.keys()):
			return false
		for k in a:
			if not _close(a[k], b[k]):
				return false
		return true
	if typeof(a) in [TYPE_FLOAT, TYPE_INT] and typeof(b) in [TYPE_FLOAT, TYPE_INT]:
		return absf(float(a) - float(b)) <= 1e-12 * maxf(1.0, absf(float(b)))
	return a == b


func _sorted(a: Array) -> Array:
	var b := a.duplicate()
	b.sort()
	return b


func _max_water_diff(a: WaterSystem, b: WaterSystem) -> float:
	if a.amount.size() != b.amount.size():
		return INF
	var m := 0.0
	for i in a.amount.size():
		m = maxf(m, absf(a.amount[i] - b.amount[i]))
	return m


func _t10_water() -> void:
	# ── 1. Gezeitengebiet folgt dem Gelände: nachgeführt = neu gerechnet (Ü2, E7) ──
	var w := 40
	var d := 40
	var wa := _tide_field(w, d, 20261220)
	var ts := _tide_for(wa, 10.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var first_diff := ""
	var edits := 0
	var dom_changes := 0
	var raised := 0
	var lowered := 0
	var max_cols := 0
	for e in 500:
		var i := rng.randi_range(0, w * d - 1)
		for tries in 20:
			if absi(wa.ground[i] - ts._h_max) <= 5:
				break
			i = rng.randi_range(0, w * d - 1)
		var delta: int = [-3, -2, -1, 1, 2, 3][rng.randi_range(0, 5)]
		var g := maxi(1, wa.ground[i] + delta)
		if g == wa.ground[i]:
			continue
		if g > wa.ground[i]: raised += 1
		else: lowered += 1
		wa.ground[i] = g
		var before_cols := ts.update_cols
		var ch := ts.update_column(wa, i)
		max_cols = maxi(max_cols, ts.update_cols - before_cols)
		edits += 1
		if not ch.is_empty():
			dom_changes += 1
		if first_diff == "":
			var df := _tide_diff(ts, _tide_for(wa, 10.0))
			if df != "":
				first_diff = "nach Änderung %d (Spalte %d, %+d): %s" % [edits, i, delta, df]
	_check("Ü2/E7 Gezeitengebiet folgt dem Gelände: nach jeder von %d zufälligen Änderungen der Bodenhöhe (%d höher, %d tiefer; %d davon ändern das Gezeitengebiet) stehen Schwellen, Gezeitengebiet, Meeresfläche und Band genau so da, wie eine Neuberechnung auf dem geänderten Gelände sie liefert" % [edits, raised, lowered, dom_changes],
		first_diff == "" and edits > 450 and dom_changes > 40 and raised > 150 and lowered > 150 and ts.ground_current(wa), first_diff if first_diff != "" else "höchstens %d Spalten je Änderung neu eingeordnet, im Mittel %.1f (Karte: %d Spalten)" % [max_cols, float(ts.update_cols) / float(maxi(edits, 1)), w * d])
	# Lagune hinter einem Riff mit EINER Lücke: wird die Lücke zugebaut, gehört die ganze Lagune nicht mehr zum Meer
	var lw := 20
	var ld := 12
	var la := WaterSystem.new()
	la.w = lw
	la.d = ld
	la.cell = 0.5
	la.area = 0.25
	la.ground.resize(lw * ld)
	la.amount.resize(lw * ld)
	for z in ld:
		for x in lw:
			var g := 10
			if z < 6:
				g = 16 if (x > 0 and x < lw - 1 and z > 0) else 24
			elif z == 6:
				g = 18 if x == 10 else 24
			la.ground[x + lw * z] = g
	var lt := _tide_for(la, 10.0)
	var gap := 10 + lw * 6
	var basin := (lw - 2) * 5
	var pools0 := lt.pools
	la.ground[gap] = 23
	var out1 := lt.update_column(la, gap)
	var closed_ok := out1.size() == basin + 1 and lt.pools == 0 and _tide_diff(lt, _tide_for(la, 10.0)) == ""
	la.ground[gap] = 12
	var out2 := lt.update_column(la, gap)
	var open_ok := out2.size() == basin + 1 and lt.pools == 0 and lt.domain[1 + lw * 1] == 1 and _tide_diff(lt, _tide_for(la, 10.0)) == ""
	_check("Ü2 Lagune hinter einem Riff mit einer Lücke (%d Spalten, als Tümpel bis zur Schwelle der Lücke gefüllt): Lücke zugebaut → die ganze Lagune verlässt das Gezeitengebiet; Lücke tief ausgegraben → sie gehört wieder dazu und steht jetzt auf Meereshöhe (kein Tümpel mehr)" % basin,
		pools0 == basin and closed_ok and open_ok, "Tümpelspalten vorher %d, verlassen %d, zurück %d" % [pools0, out1.size(), out2.size()])
	# ── 2. Die Insel: Grube und Wall am Strand, Spielstand ──
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var isl := _map_env("insel", 2)
	if isl == null:
		_check("Ü2 Insel", false, "Karte nicht ladbar")
		return
	var cm: ClimateModule = isl.modules.get_module("world.climate")
	var iw: WaterSystem = isl.world.water
	var tide: TideSystem = cm.tide
	var ta := isl.ctx.terrain
	var pal := isl.world.palette
	_run(isl, 1.5)
	# Der Strand ist Sand: neben einer Grube rutscht er nach (AP5, geprüft in _t09). Für die beiden gezielten Versuche
	# bleibt die Stabilität aus; danach folgt derselbe Vergleich MIT Rutschen.
	var stab: StabilitySystem = isl.ctx.earthworks.stability
	stab.enabled = false
	var pit := -1
	var wall := -1
	for k in range(tide.cols.size() - 1, -1, -1):
		var i := tide.cols[k]
		var x := i % iw.w
		var z := i / iw.w
		if x < 2 or z < 2 or x >= iw.w - 2 or z >= iw.d - 2 or tide._cls[i] != TideSystem.CLS_BAND:
			continue
		var mn := 1000000
		var inside := true
		for j in [i - 1, i + 1, i - iw.w, i + iw.w]:
			inside = inside and tide.domain[j] == 1
			mn = mini(mn, tide._thr[j]) if tide.domain[j] == 1 else mn
		if not inside:
			continue
		if pit == -1 and mn >= tide._thr[i] and float(iw.ground[i]) * iw.cell > tide.level_m + 0.2:
			pit = i
		elif pit != -1 and wall == -1 and absi(x - pit % iw.w) + absi(z - pit / iw.w) > 6:
			wall = i
		if pit != -1 and wall != -1:
			break
	if pit == -1 or wall == -1:
		_check("Ü2 Insel: Strandspalten gefunden", false, "Grube %d, Wall %d" % [pit, wall])
		return
	var px := pit % iw.w
	var pz := pit / iw.w
	var g0 := iw.ground[pit]
	var dry_before := iw.amount[pit]
	var in0 := float(tide.totals["in_m3"])
	# ein Block tief: im Sand des Strands hält eine Stufe von einem Block (tiefer rutscht der Rand nach, AP5)
	ta.set_material(Vector3i(px, g0 - 1, pz), 0, "test")
	var pit_same := _tide_diff(tide, _tide_for_world(isl, tide))
	var pool_cls := tide._cls[pit]
	_run(isl, 1.5)
	var thr_m := float(tide._thr[pit]) * iw.cell
	var want := (maxf(tide.level_m, thr_m) - float(iw.ground[pit]) * iw.cell) * iw.area
	pit_same += _tide_diff(tide, _tide_for_world(isl, tide))
	_check("M6/Ü2 Grube am Strand (1 Block tief, oberhalb des Wasserstands gegraben): sie gehört als Gezeitentümpel zum Gezeitengebiet (Schwelle %.2f m über ihrem Boden) und steht nach einem Durchgang des Uferbands voll – das Wasser kommt aus dem Meer und ist gebucht" % (thr_m - float(iw.ground[pit]) * iw.cell),
		pit_same == "" and pool_cls == TideSystem.CLS_POOL and dry_before == 0.0 and iw.ground[pit] == g0 - 1 and absf(iw.amount[pit] - want) < 1e-9 and want >= 0.5 * iw.area - 1e-9
		and float(tide.totals["in_m3"]) - in0 >= want - 1e-9 and isl.world.sea_mask[pit] == 0 and iw.frozen[pit] == 1,
		"%s | Wasser in der Grube %.3f m³ (soll %.3f), Pegel %.2f m, Schwelle %.2f m" % [pit_same, iw.amount[pit], want, tide.level_m, thr_m])
	var wx := wall % iw.w
	var wz := wall / iw.w
	var sand := pal.id_of("sand")
	var wg := iw.ground[wall]
	for y in range(wg, tide._h_max + 1):
		ta.set_material(Vector3i(wx, y, wz), sand, "test")
	var wall_same := _tide_diff(tide, _tide_for_world(isl, tide))
	_check("Ü2 Wall am Strand (Spalte über das höchste Hochwasser aufgeschüttet): die Spalte verlässt das Gezeitengebiet, das gewöhnliche Wassermodell rechnet sie wieder, die Darstellung des Meers lässt sie aus; alles wie neu gerechnet",
		wall_same == "" and iw.ground[wall] == tide._h_max + 1 and tide.domain[wall] == 0 and iw.frozen[wall] == 0 and isl.world.sea_mask[wall] == 0 and not tide.is_sea(wall) and iw.frozen == tide.domain,
		"%s | Boden %d → %d Zellen, höchste überflutbare Stufe %d" % [wall_same, wg, iw.ground[wall], tide._h_max])
	# mit Rutschen: eine 3 Blöcke tiefe Grube im Sand – der Rand rutscht nach, viele Spalten ändern sich
	stab.enabled = true
	var deep := -1
	for k in range(tide.cols.size() - 1, -1, -1):
		var i := tide.cols[k]
		var x := i % iw.w
		var z := i / iw.w
		if x > 4 and z > 4 and x < iw.w - 4 and z < iw.d - 4 and tide._cls[i] == TideSystem.CLS_BAND and absi(x - px) + absi(z - pz) > 10 and absi(x - wx) + absi(z - wz) > 10 and isl.ctx.terrain.type_at(Vector3i(x, iw.ground[i] - 1, z)) == sand:
			deep = i
			break
	var slumped0 := int(stab.totals["slumped"])
	if deep != -1:
		var dg := iw.ground[deep]
		for y in range(dg - 1, dg - 4, -1):
			ta.set_material(Vector3i(deep % iw.w, y, deep / iw.w), 0, "test")
	_run(isl, 3.0)
	var slump_same := _tide_diff(tide, _tide_for_world(isl, tide))
	_check("Ü2 Gezeitengebiet und Rutschen zusammen: um eine 3 Blöcke tiefe Grube im Sand des Strands rutscht der Rand nach (%d Blöcke) – jede dieser Bewegungen wird nachgeführt, das Gezeitengebiet ist danach dasselbe wie neu gerechnet, die festgehaltenen Spalten des Wassermodells stimmen" % (int(stab.totals["slumped"]) - slumped0),
		deep != -1 and int(stab.totals["slumped"]) - slumped0 >= 2 and slump_same == "" and iw.frozen == tide.domain and isl.world.sea_mask == tide.mask and stab.dirty.is_empty(),
		"%s | festgehalten gleich %s, Meeresfläche gleich %s, noch vorgemerkt %d Spalten" % [slump_same, str(iw.frozen == tide.domain), str(isl.world.sea_mask == tide.mask), stab.dirty.size()])
	var path := "user://saves/_test_wasser_insel.json"
	_remove_with_backups(path)
	var sv := SaveManager.save(isl, path)
	var isl2 := _env()
	var r2 := SaveManager.load_into(isl2, path)
	if sv["ok"] and r2["ok"]:
		var cm2: ClimateModule = isl2.modules.get_module("world.climate")
		var same_tide := _tide_diff(cm2.tide, tide)
		var d0 := _max_water_diff(isl2.world.water, iw)
		var same_h := cm2.hydro.all_wet == cm.hydro.all_wet and cm2.hydro.land_m2 == cm.hydro.land_m2 and cm2.hydro.sea_used == cm.hydro.sea_used and _sorted(cm2.hydro.sea_pending.keys()) == _sorted(cm.hydro.sea_pending.keys()) and _sorted(cm2.hydro.survey_cols.keys()) == _sorted(cm.hydro.survey_cols.keys())
		_run(isl, 3.0)
		_run(isl2, 3.0)
		var d1 := _max_water_diff(isl2.world.water, iw)
		_check("A14/Ü2 Spielstand der Insel nach Grube und Wall: das Gezeitengebiet wird beim Laden auf dem geladenen Gelände bestimmt und ist dasselbe (Schwellen, Band, Meeresfläche), der Wasserkreislauf rechnet mit demselben Meer; 3 s später stehen in beiden Welten dieselben Wasserstände, derselbe Pegel und dieselben Buchungen (bis auf Rundung 1e-12)",
			same_tide == "" and d0 < 1e-12 and d1 < 1e-9 and same_h and cm2.tide.pos == tide.pos and cm2.tide.level_m == tide.level_m and isl2.world.water.frozen == iw.frozen
			and _close(cm2.tide.to_dict(), tide.to_dict()),
			"%s | Unterschied Wasser %s → %s m³, Aufbau Wasserkreislauf gleich: %s (Gewässer %s, Land %s, Meer %s, offen %s/%s)" % [same_tide, str(d0), str(d1), str(same_h), str(cm2.hydro.all_wet == cm.hydro.all_wet),
				str(cm2.hydro.land_m2 == cm.hydro.land_m2), str(cm2.hydro.sea_used == cm.hydro.sea_used), str(cm2.hydro.sea_pending.keys()), str(cm.hydro.sea_pending.keys())]
				+ " | Stelle %d/%d, Pegel %s/%s, festgehalten %s, Zustand %s ↔ %s" % [cm2.tide.pos, tide.pos, str(cm2.tide.level_m), str(tide.level_m), str(isl2.world.water.frozen == iw.frozen),
				JSON.stringify(cm2.tide.to_dict(), "", true, true), JSON.stringify(tide.to_dict(), "", true, true)])
	else:
		_check("A14/Ü2 Spielstand der Insel nach Grube und Wall", false, str(sv.get("message", "")) + str(r2.get("message", "")))
	_remove_with_backups(path)
	sc.cleanup()
	# ── 3. Seenland: Grube am See, Zuschütten, Wasserkreislauf misst nach ──
	var sl := _map_env("seenland", 2)
	if sl == null:
		_check("M6 Seenland", false, "Karte nicht ladbar")
		return
	var scm: ClimateModule = sl.modules.get_module("world.climate")
	var hy: HydrologySystem = scm.hydro
	var sw: WaterSystem = sl.world.water
	var st := sl.ctx.terrain
	var shore := _shore_pair(sw, hy, 0.4, 1, 3)
	if shore.is_empty():
		_check("M6 Seenland: Uferstelle gefunden", false, "keine")
		return
	var li: int = shore[0]      # Land
	var lj: int = shore[1]      # See
	var lx := li % sw.w
	var lz := li / sw.w
	var gcell := (lx / hy.per) + (lz / hy.per) * hy.gw
	var land0 := hy.land_m2[gcell]
	var bodies0 := hy.all_wet.size()
	var body_before := hy.col_body.duplicate()
	var near0 := scm.water_near(st.cell_center(Vector3i(lx, sw.ground[li], lz)))
	var t0 := sw.total()
	var lake_level := sw.level_m(lj)
	for y in range(sw.ground[li] - 1, sw.ground[lj] - 1, -1):
		st.set_material(Vector3i(lx, y, lz), 0, "test")
	var t1 := sw.total()
	var marked := hy.survey_cols.has(li) and hy.survey_left == HydrologySystem.SURVEY_QUIET_STEPS
	var steps0 := hy.steps
	var be0 := hy.balance_error_m3()
	_run(sl, 8.0)
	var depth8 := sw.depth_m(li)
	var gap8 := absf(sw.level_m(li) - sw.level_m(lj))
	_check("M6/A10 Grube am See (Uferspalte bis auf den Seegrund abgegraben, %d Blöcke): das Graben selbst ändert die Wassermenge der Karte nicht; die Grube läuft über das Wassermodell voll und steht nach 8 s auf Seehöhe" % (shore[2]),
		t1 == t0 and sw.ground[li] == sw.ground[lj] and depth8 > 0.3 and gap8 < 0.02, "Wasser %.6f → %.6f m³; Tiefe in der Grube %.2f m, Unterschied zum See %.3f m (Seespiegel vorher %.2f m)" % [t0, t1, depth8, gap8, lake_level])
	var guard := 0
	while hy.steps < steps0 + 2 and guard < 4000:
		sl.step(DT)
		guard += 1
	var be1 := hy.balance_error_m3()
	var land1 := hy.land_m2[gcell]
	var new_in_cell := 0          # neue Gewässerspalten in der Rasterzelle der Grube (die Grube und was hinter ihr tiefer lag)
	for zz in range((lz / hy.per) * hy.per, mini((lz / hy.per + 1) * hy.per, sw.d)):
		for xx in range((lx / hy.per) * hy.per, mini((lx / hy.per + 1) * hy.per, sw.w)):
			if body_before[xx + sw.w * zz] == -1 and hy.col_body[xx + sw.w * zz] != -1:
				new_in_cell += 1
	_check("Ü2 Wasserkreislauf misst nach: die vollgelaufene Grube ist jetzt eine Gewässerspalte (bekommt Regen, verdunstet, gehört zum See) – mit ihr jede Spalte, die hinter ihr tiefer lag und mit vollgelaufen ist; die Landfläche der Rasterzelle ist um genau diese Spalten kleiner, die Bodenfeuchte blieb als Menge erhalten (Buchungsfehler unverändert nahe null), die Gewässernähe ist neu bestimmt",
		marked and hy.col_body[li] != -1 and hy.col_body[li] == hy.col_body[lj] and hy.surveyed and hy.all_wet.size() >= bodies0 + 1 and new_in_cell >= 1 and absf(land0 - land1 - float(new_in_cell) * hy.col_area) < 1e-9
		and absf(be1) < 1e-6 and absf(be0) < 1e-6 and scm._hydro_seen == hy.structure_count and scm._wet == hy.wet_frac
		and scm.water_near(st.cell_center(Vector3i(lx, sw.ground[li], lz))) >= near0 - 1e-6,
		"Gewässerspalten %d → %d, Landfläche der Rasterzelle %.2f → %.2f m², Buchungsfehler %s → %s m³, Nachmessungen %d, gemeldet %s, Gewässer der Grube %d / des Sees %d, Schritte %d → %d" % [bodies0, hy.all_wet.size(), land0, land1, str(be0), str(be1), hy.surveys,
			str(marked), hy.col_body[li], hy.col_body[lj], steps0, hy.steps])
	# Zuschütten: eine flache Gewässerspalte am Ufer über den Seespiegel aufschütten
	var fill := _shore_pair(sw, hy, 0.05, 1, 6, true)
	if not fill.is_empty():
		var fj: int = fill[1]
		var fx := fj % sw.w
		var fz := fj / sw.w
		var soil := sl.world.palette.id_of("soil")
		var tf0 := sw.total()
		var top := int(ceil(sw.level_m(fj) / sw.cell)) + 1
		for y in range(sw.ground[fj], top):
			st.set_material(Vector3i(fx, y, fz), soil, "test")
		var tf1 := sw.total()
		var b0 := hy.all_wet.size()
		var s0 := hy.steps
		guard = 0
		while hy.steps < s0 + 2 and guard < 4000:
			sl.step(DT)
			guard += 1
		_check("M6/Ü2 Zuschütten: eine Gewässerspalte am Ufer über den Seespiegel aufgeschüttet – das Wasser wird verdrängt, nicht vernichtet (Menge der Karte beim Aufschütten unverändert), die Spalte ist danach trocken und keine Gewässerspalte mehr",
			tf1 == tf0 and sw.depth_m(fj) <= HydrologySystem.DEFAULTS["film_mm"] * 0.001 + 0.05 and hy.col_body[fj] == -1 and not hy.all_wet.has(fj) and absf(hy.balance_error_m3()) < 1e-6,
			"Wasser %.6f → %.6f m³, Tiefe danach %.3f m, Gewässerspalten %d → %d, Buchungsfehler %s m³" % [tf0, tf1, sw.depth_m(fj), b0, hy.all_wet.size(), str(hy.balance_error_m3())])
	else:
		_check("M6/Ü2 Zuschütten", false, "keine flache Uferspalte gefunden")
	var path2 := "user://saves/_test_wasser_seen.json"
	_remove_with_backups(path2)
	var sv2 := SaveManager.save(sl, path2)
	var sl2 := _env()
	var r3 := SaveManager.load_into(sl2, path2)
	if sv2["ok"] and r3["ok"]:
		var scm2: ClimateModule = sl2.modules.get_module("world.climate")
		var hy2: HydrologySystem = scm2.hydro
		var same_now := hy2.all_wet == hy.all_wet and hy2.land_m2 == hy.land_m2 and hy2.col_body == hy.col_body and hy2.soil_mm == hy.soil_mm and hy2.surveyed and hy2.survey_left == hy.survey_left
		same_now = same_now and _sorted(hy2.survey_cols.keys()) == _sorted(hy.survey_cols.keys()) and scm2._near == scm._near and hy2.drain == hy.drain and hy2.body_size == hy.body_size
		var sec: Dictionary = (SaveManager.document(sl)["modules"] as Dictionary).get("world.climate", {})
		_run(sl, 30.0)
		_run(sl2, 30.0)
		var dw := _max_water_diff(sl2.world.water, sw)
		_check("A14/Ü2 Spielstand nach Geländeänderungen am Wasser: der geänderte Bestand der Gewässer und das laufende Nachmessen stehen im Abschnitt „world.climate“; nach dem Laden derselbe Aufbau (Gewässer, Landflächen, Abflussziele, Gewässernähe), und 30 s später (mit einem Schritt des Wasserkreislaufs) dieselben Wasserstände und Buchungen (bis auf Rundung 1e-12)",
			same_now and (sec.get("hydro", {}) as Dictionary).has("bodies_b64") and (sec.get("hydro", {}) as Dictionary).has("survey_cols") and dw < 1e-9 and hy2.steps == hy.steps
			and _close(hy2.totals, hy.totals) and hy2.soil_mm == hy.soil_mm,
			"Aufbau gleich: %s (Gewässer %s, Land %s, Körper %s, Boden %s, offen %d/%d, Spalten %s, Nähe %s, Abfluss %s), Unterschied Wasser %s m³, Schritte %d/%d" % [str(same_now), str(hy2.all_wet == hy.all_wet), str(hy2.land_m2 == hy.land_m2),
				str(hy2.col_body == hy.col_body), str(hy2.soil_mm == hy.soil_mm), hy2.survey_left, hy.survey_left, str(_sorted(hy2.survey_cols.keys()) == _sorted(hy.survey_cols.keys())), str(scm2._near == scm._near), str(hy2.drain == hy.drain), str(dw), hy.steps, hy2.steps]
				+ " | Abschnitt: %s, Summen %s ↔ %s, Boden danach gleich %s" % [str((sec.get("hydro", {}) as Dictionary).keys()), JSON.stringify(hy2.totals, "", true, true), JSON.stringify(hy.totals, "", true, true), str(hy2.soil_mm == hy.soil_mm)])
		var problems := sl2.audit()
		_check("Q Konsistenzprüfung nach Laden (Geländeänderungen am Wasser) ohne Befund", problems.is_empty(), "; ".join(problems).substr(0, 300))
	else:
		_check("A14/Ü2 Spielstand nach Geländeänderungen am Wasser", false, str(sv2.get("message", "")) + str(r3.get("message", "")))
	_remove_with_backups(path2)
	sc.cleanup()
	# ── 4. Grenze des Modells: ein Hohlraum unter dem See bleibt trocken – und das wird gesagt ──
	var life := sc.env(4711, 1)
	var ctx := life.ctx
	var ew: EarthworksSystem = ctx.earthworks
	var lwa: WaterSystem = life.world.water
	var pair := _shore_pair(lwa, null, 0.3, 1, 6)
	if pair.is_empty():
		_check("M6 Lichtung: Uferstelle gefunden", false, "keine")
		return
	var ti: int = pair[0]
	var tj: int = pair[1]
	var y := lwa.ground[tj] - 2
	var cell_i := Vector3i(ti % lwa.w, y, ti / lwa.w)
	var cell_j := Vector3i(tj % lwa.w, y, tj / lwa.w)
	var total0 := lwa.total()
	var gj := lwa.ground[tj]
	var aj := lwa.amount[tj]
	ctx.terrain.set_material(cell_i, 0, "test")
	var ev0 := ctx.sim.event_log.all_entries().size()
	var ex := ew.excavate(cell_j, life.tree_node.position, 0, "test")
	sc.run(life, 3.0)
	var noted := false
	for en in ctx.sim.event_log.all_entries().slice(ev0):
		if str(en.get("type", "")) == "water_model_limit":
			noted = true
	_check("M6/E7 Grenze des Wassermodells, gekennzeichnet: ein Gang unter dem Seegrund (2 Blöcke lang, vom Land aus) bleibt trocken – Seegrund, Wasserstand und Wassermenge der Karte sind unverändert –, und das Ausgraben meldet die Grenze als Ereignis „water_model_limit“; EarthworksSystem.dry_void_below_water nennt beide Zellen",
		ex.get("ok", false) and lwa.ground[tj] == gj and absf(lwa.amount[tj] - aj) < 1e-6 and absf(lwa.total() - total0) < 1e-9 and noted and ew.dry_voids_noted == 1
		and ew.dry_void_below_water(cell_j) and ew.dry_void_below_water(cell_i) and not ew.dry_void_below_water(Vector3i(cell_j.x, gj, cell_j.z)) and ctx.terrain.type_at(cell_j) == 0,
		"%s | Seegrund %d → %d Zellen, Wasser der Spalte %.4f → %.4f m³" % [str(ex.get("message", "")), gj, lwa.ground[tj], aj, lwa.amount[tj]])


## Gezeitengebiet einer Welt frisch auf ihrem jetzigen Gelände rechnen (Vergleich für das Nachführen).
func _tide_for_world(life: LifeSimulation, like: TideSystem) -> TideSystem:
	var ts := TideSystem.new()
	ts.setup(like.p.duplicate())
	ts.depth_marks = like.depth_marks.duplicate()
	ts.build(life.world.water, like._cell, like.mean_level_m, true, like.side)
	return ts


## Uferstelle: [Landspalte, Seespalte, Höhenunterschied]. Die Seespalte ist mindestens min_depth tief; die Landspalte
## ist trocken und liegt dz_min…dz_max Zellen über dem Seegrund. shallow = die flachste passende Seespalte suchen.
func _shore_pair(wa: WaterSystem, hy: HydrologySystem, min_depth: float, dz_min: int, dz_max: int, shallow: bool = false) -> Array:
	var best: Array = []
	var best_depth := INF
	for z in range(2, wa.d - 2):
		for x in range(2, wa.w - 2):
			var j := x + wa.w * z
			var dj := wa.amount[j] / wa.area
			if dj < min_depth or (hy != null and hy.col_body[j] == -1):
				continue
			if not wa.frozen.is_empty() and wa.frozen[j] == 1:
				continue
			for i in [j - 1, j + 1, j - wa.w, j + wa.w]:
				var dz: int = wa.ground[i] - wa.ground[j]
				if wa.amount[i] > 0.0 or dz < dz_min or dz > dz_max or (hy != null and hy.col_body[i] != -1):
					continue
				if float(wa.ground[i]) * wa.cell < wa.level_m(j):
					continue
				if not shallow:
					return [i, j, dz]
				if dj < best_depth:
					best_depth = dj
					best = [i, j, dz]
	return best


# ── AP7 / M7, A8, A9, Ü9, E12, E13: Navigation ───────

func _has_col(path: Array, c: Vector2i) -> bool:
	for p in path:
		if p == c:
			return true
	return false


## Ereignisse einer Art seit der laufenden Nummer since_seq (das Protokoll ist begrenzt – Indizes verschieben sich).
func _events_of(life: LifeSimulation, type: String, actor: int, since_seq: int) -> Array:
	var out: Array = []
	for e in life.ctx.sim.event_log.all_entries():
		if int(e.get("seq", 0)) > since_seq and str(e.get("type", "")) == type and (actor == 0 or (e.get("ids", []) as Array).has(actor)):
			out.append(e)
	return out


func _last_seq(life: LifeSimulation) -> int:
	var all := life.ctx.sim.event_log.all_entries()
	return int(all[all.size() - 1].get("seq", 0)) if not all.is_empty() else 0


## Einbahn-Diagonalen einer Karte („mittel“): Paare a, b (diagonal benachbart), bei denen der Schritt nur in eine
## Richtung erlaubt ist. Nach den Regeln, mit denen die Suche gerade eingestellt ist.
func _one_way_diagonals(nav: NavigationService) -> int:
	var n := 0
	for z in range(0, nav.d - 1):
		for x in range(0, nav.w):
			var a := Vector2i(x, z)
			if not nav.is_walkable(a):
				continue
			for dx in [-1, 1]:
				var b := Vector2i(x + dx, z + 1)
				if not nav.in_bounds(b) or not nav.is_walkable(b):
					continue
				var f := nav.can_step(a, b) and nav.diag_ok(a, b)
				var r := nav.can_step(b, a) and nav.diag_ok(b, a)
				if f != r:
					n += 1
	return n


func _t11_navigation() -> void:
	var life := sc.env(4711, 2)
	var ctx := life.ctx
	var ta := ctx.terrain
	var nav := ctx.nav
	var pal := life.world.palette
	var cs := ta.cell_size()
	var stone := pal.id_of("stone")
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var a: Creature = ctx.creatures[ids[0]]
	var b: Creature = ctx.creatures[ids[1]]
	for cr in [a, b]:
		cr.behavior_enabled = false
		sc.set_hunger(cr, 0.0)
	sc.run(life, 1.0)
	var ox := 3
	var oz := 3
	var h := _platform(life, ox, oz, 30, 20)
	# ── 1. Wand mit Lücke wird gebaut, während ein Wesen unterwegs ist: es plant neu und kommt an (A8) ──
	a.position = Vector3((ox + 2.5) * cs, float(h) * cs, (oz + 10.5) * cs)
	b.position = Vector3((ox + 27.5) * cs, float(h) * cs, (oz + 1.5) * cs)
	ctx.rebuild_spatial_hash()
	var target := Vector3((ox + 27.5) * cs, float(h) * cs, (oz + 10.5) * cs)
	var ev0 := _last_seq(life)
	var req: Dictionary = ctx.executor.request(a.id, "move_to", 0, target)
	var act: GameAction = req["action"]
	sc.run(life, 1.0)
	var wx := ox + 16
	var upd0 := int(nav.stats["column_updates"])
	var ok_ahead := a.position.x < (wx - 2) * cs
	for z in range(oz, oz + 20):
		if z == oz + 18:
			continue
		for y in [h, h + 1]:
			ta.set_material(Vector3i(wx, y, z), stone, "test")
	var upd := int(nav.stats["column_updates"]) - upd0
	var nav_now := nav.ground[wx + nav.w * (oz + 10)] == h + 2 and nav.ground[wx + nav.w * (oz + 18)] == h
	sc.run_until_idle(life, a.id, 60.0)
	var blocked_ev := _events_of(life, "path_blocked", a.id, ev0)
	var arrived := act.status == ActionDefinition.STATUS_SUCCEEDED and ctx.distance_xz(a.position, target) < 0.5
	_check("A8/M7 Wand mit einer Lücke wird gebaut, während ein Wesen über die Fläche geht: die Standhöhen der Wandspalten sind sofort neu (%d Spaltenänderungen), der nächste Schritt ist blockiert, das Wesen plant neu und kommt durch die Lücke ans Ziel" % upd,
		ok_ahead and nav_now and upd == 38 and arrived and blocked_ev.size() >= 1 and int(act.state.get("replans", 0)) >= 1,
		"Ergebnis %s (%s), blockiert %d×, Neuplanungen %d, Abstand zum Ziel %.2f m" % [act.result_code, act.result_message, blocked_ev.size(), int(act.state.get("replans", 0)), ctx.distance_xz(a.position, target)])
	# Wand wieder abtragen (die folgenden Versuche brauchen die freie Fläche)
	for z in range(oz, oz + 20):
		for y in [h + 1, h]:
			ta.set_material(Vector3i(wx, y, z), 0, "test")
	var cleared := true
	for z in range(oz, oz + 20):
		cleared = cleared and nav.ground[wx + nav.w * z] == h
	_check("A8 Wand wieder abgetragen: die Standhöhen sind wieder die der Fläche", cleared)
	# ── 2. Grube 3 Blöcke tief: ohne Treppe kein Weg hinaus, mit Treppe hinaus und wieder hinein (D16, E12) ──
	var px := ox + 5
	var pz := oz + 4
	for z in range(pz - 1, pz + 2):
		for x in range(px - 1, px + 2):
			for y in [h - 1, h - 2, h - 3]:
				ta.set_material(Vector3i(x, y, z), 0, "test")
	b.position = Vector3((px + 0.5) * cs, float(h - 3) * cs, (pz + 0.5) * cs)
	ctx.rebuild_spatial_hash()
	var rim := Vector2i(px + 3, pz + 1)
	var p_no := nav.find_path(Vector2i(px, pz), rim)
	var rim_pos := Vector3((rim.x + 0.5) * cs, float(h) * cs, (rim.y + 0.5) * cs)
	var m_no := _act(life, b, "move_to", 0, rim_pos, {}, 20.0)
	_check("E12/D16 Grube 3 Blöcke tief ohne Treppe: kein Weg hinaus (jede Wand ist 3 Stufen hoch, ein Wesen steigt 1 Block) – die Wegsuche sagt es, die Handlung „Gehen“ scheitert erklärt, das Wesen bleibt unten",
		not p_no["ok"] and str(p_no["code"]) == "unreachable" and not m_no["ok"] and b.position.y < float(h - 2) * cs,
		"Suche %s: %s; Gehen %s: %s" % [p_no["code"], p_no["reason"], m_no["code"], m_no["message"]])
	# Treppe aus zwei Stufen im Grubenrand: (px, pz+1) ein Block, (px+1, pz+1) zwei Blöcke, dann der Rand
	ta.set_material(Vector3i(px, h - 3, pz + 1), stone, "test")
	ta.set_material(Vector3i(px + 1, h - 3, pz + 1), stone, "test")
	ta.set_material(Vector3i(px + 1, h - 2, pz + 1), stone, "test")
	var p_up := nav.find_path(Vector2i(px, pz), rim)
	var m_up := _act(life, b, "move_to", 0, rim_pos, {}, 30.0)
	var top_ok := absf(b.position.y - float(h) * cs) < 0.05 and ctx.distance_xz(b.position, rim_pos) < 0.5
	var steps_ok := true
	if p_up["ok"]:
		var prev := Vector2i(px, pz)
		for c in p_up["path"]:
			steps_ok = steps_ok and absi(nav.ground[c.x + nav.w * c.y] - nav.ground[prev.x + nav.w * prev.y]) <= 1
			prev = c
	var back := nav.find_path(rim, Vector2i(px - 1, pz - 1))
	_check("E12/D16 Treppe aus zwei Stufen in derselben Grube: der Weg führt Stufe für Stufe (je höchstens 1 Block) hinauf, das Wesen geht hinaus und steht auf dem Rand; der Weg hinein ist ebenso frei",
		p_up["ok"] and steps_ok and m_up["ok"] and top_ok and back["ok"],
		"Weg %s (%d Spalten), Gehen %s: %s, Höhe %.2f m (Rand %.2f m)" % [p_up["code"], (p_up["path"] as Array).size(), m_up["code"], m_up["message"], b.position.y, float(h) * cs])
	# ── 3. Schmale Durchgänge und Körpergröße (A9): Wand 3 hoch quer über die ganze Karte (kein Weg außen herum),
	#       Lücke 1 Spalte und Lücke 2 Spalten auf der Fläche ──
	var wz := oz + 13
	var g1 := ox + 8
	var g2 := ox + 22
	for x in range(0, nav.w):
		if x == g1 or x == g2 or x == g2 + 1:
			continue
		for y in range(ta.surface_height(x, wz), h + 3):
			ta.set_material(Vector3i(x, y, wz), stone, "test")
	var s_from := Vector2i(g1, wz + 4)
	var s_to := Vector2i(g1, wz - 3)
	var pm := nav.find_path(s_from, s_to, 0.0, "mittel")
	var pg := nav.find_path(s_from, s_to, 0.0, "groß")
	var g_through_2 := false
	var g_through_1 := false
	if pg["ok"]:
		for c in pg["path"]:
			if c.y == wz:
				g_through_2 = g_through_2 or c.x == g2
				g_through_1 = g_through_1 or c.x == g1 or c.x == g1 - 1
	_check("A9/M7 Schmaler Durchgang und Körpergröße: Wand 3 Blöcke hoch mit einer Lücke von 1 Spalte (0,5 m) und einer von 2 Spalten (1 m) – „mittel“ geht durch die schmale, „groß“ (2 Spalten breit) nicht, sondern durch die breite",
		pm["ok"] and _has_col(pm["path"], Vector2i(g1, wz)) and pg["ok"] and g_through_2 and not g_through_1,
		"mittel %s (%d Spalten), groß %s (%d Spalten), groß durch die breite Lücke: %s, durch die schmale: %s" % [pm["code"], (pm["path"] as Array).size(), pg["code"], (pg["path"] as Array).size(), str(g_through_2), str(g_through_1)])
	# Decke über der schmalen Lücke (ein Tunnel 1 × 2 Blöcke): die Spalte hat jetzt die Deckenhöhe als Standhöhe
	ta.set_material(Vector3i(g1, h + 2, wz), stone, "test")
	var pm2 := nav.find_path(s_from, s_to, 0.0, "mittel")
	var pk2 := nav.find_path(s_from, s_to, 0.0, "klein")
	var tunnel_free := ta.type_at(Vector3i(g1, h, wz)) == 0 and ta.type_at(Vector3i(g1, h + 1, wz)) == 0
	# Alpha 1.15 (V20): die Oberflächensuche (find_path) bleibt bei einer Standhöhe je Spalte; die Suche mit Höhe (find_path_at, so gehen
	# die Wesen) führt über die Etagen durch den Gang.
	var at_a := Vector3((s_from.x + 0.5) * cs, float(h) * cs, (s_from.y + 0.5) * cs)
	var at_b := Vector3((s_to.x + 0.5) * cs, float(h) * cs, (s_to.y + 0.5) * cs)
	var pd2 := nav.find_path_at(at_a, at_b, 0.0, 2)
	var pd3 := nav.find_path_at(at_a, at_b, 0.0, 3)
	_check("A9/V20 Tunnel: Gang 1 × 2 Blöcke unter einer Decke – ein Körper von 2 Blöcken geht hindurch, einer von 3 Blöcken nimmt die breite Lücke",
		pd2["ok"] and _has_col(pd2["path"], Vector2i(g1, wz)) and pd3["ok"] and not _has_col(pd3["path"], Vector2i(g1, wz)), "%s, %s" % [pd2["code"], pd3["code"]])
	_check("A9/E13 Oberflächensuche am Tunnel: über der schmalen Lücke liegt eine Decke – ohne Etagen ist die Standhöhe der Spalte die Decke; „mittel“ und „klein“ nehmen die breite Lücke",
		tunnel_free and nav.ground[g1 + nav.w * wz] == h + 3 and pm2["ok"] and pk2["ok"] and not _has_col(pm2["path"], Vector2i(g1, wz)) and not _has_col(pk2["path"], Vector2i(g1, wz))
		and (_has_col(pm2["path"], Vector2i(g2, wz)) or _has_col(pm2["path"], Vector2i(g2 + 1, wz))),
		"mittel %s, klein %s (%s), Standhöhe der Tunnelspalte %d (Fläche %d)" % [pm2["code"], pk2["code"], pk2["reason"], nav.ground[g1 + nav.w * wz], h])
	sc.cleanup()
	# ── 4. Große Karte: symmetrische Diagonalregel (O13) und Wege nach einer Wand (hierarchische Suche) ──
	var hl := _map_env("huegelland", 1)
	if hl == null:
		_check("Ü9 Hügelland", false, "Karte nicht ladbar")
		return
	var hn: NavigationService = hl.ctx.nav
	hn.symmetric_diag = false
	var ow_old := _one_way_diagonals(hn)
	hn.symmetric_diag = true
	var ow_new := _one_way_diagonals(hn)
	var start := hn.world_to_col((hl.ctx.creatures.values()[0] as Creature).position)
	var traps := TestWorldLarge.nav_traps(hn, start)
	_check("Ü9/O13 Einbahn-Diagonalen auf „Hügelland“: mit der alten Eckenregel (nur vom Ausgangspunkt aus) %d Paare, die nur in eine Richtung gehen; mit der symmetrischen Regel keine – und vom Start aus keine Einbahn-Fallen" % ow_old,
		hn.hierarchical and ow_old > 0 and ow_new == 0 and int(traps["traps"]) == 0 and int(traps["reach"]) > 10000,
		"erreichbar %d, zurück %d, Fallen %d" % [traps["reach"], traps["back"], traps["traps"]])
	# Wand quer über einen langen Weg: die hierarchische Suche findet danach einen anderen Weg, der alte ist ungültig
	var a0 := start
	var far := Vector2i(-1, -1)
	for r in range(60, 20, -4):
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var t: Vector2i = a0 + dv * r
			if hn.in_bounds(t) and hn.is_walkable(t) and hn.find_path(a0, t)["ok"]:
				far = t
				break
		if far.x >= 0:
			break
	if far.x < 0:
		_check("A8 Hügelland: Weg gefunden", false, "kein Ziel")
		return
	var p0 := hn.find_path(a0, far)
	var path0: Array = p0["path"]
	var mid: Vector2i = path0[path0.size() / 2]
	var nxt: Vector2i = path0[path0.size() / 2 + 1]
	var dirv := nxt - mid
	var perp := Vector2i(-dirv.y, dirv.x) if dirv.x == 0 or dirv.y == 0 else Vector2i(dirv.x, 0)
	if perp.x != 0 and perp.y != 0:
		perp = Vector2i(perp.x, 0)
	var hta := hl.ctx.terrain
	var wall_cols := {}
	for k in range(-6, 7):
		var c: Vector2i = mid + perp * k
		if not hn.in_bounds(c):
			continue
		var g := hn.ground[c.x + hn.w * c.y]
		for y in range(g, g + 3):
			hta.set_material(Vector3i(c.x, y, c.y), hl.world.palette.id_of("stone"), "test")
		wall_cols[c] = true
	var why := hn.check_path(a0, path0)
	var p1 := hn.find_path(a0, far)
	var crosses := false
	for c in p1.get("path", []):
		crosses = crosses or wall_cols.has(c)
	_check("A8/M7 Große Karte (hierarchische Suche): eine Wand von 13 Spalten wird quer über einen Weg von %d Spalten gebaut – der alte Weg gilt als ungültig, die nächste Suche führt um die Wand herum und quert keine Wandspalte" % path0.size(),
		why != "" and p1["ok"] and not crosses, "alter Weg: %s; neuer Weg %s (%d Spalten)" % [why, p1["code"], (p1.get("path", []) as Array).size()])
	sc.cleanup()


# ── AP8 / M8, E8, E12, Ü9: Autonome Nutzung ───────

## Erdblock auf der Lichtung: Fläche w × d, oben depth Zellen Erde (darunter, was dort war), eben.
func _soil_block(life: LifeSimulation, x0: int, z0: int, w: int, d: int, depth: int) -> int:
	var ta := life.ctx.terrain
	var top := 0
	for z in range(z0, z0 + d):
		for x in range(x0, x0 + w):
			top = maxi(top, ta.surface_height(x, z))
	var soil := life.world.palette.id_of("soil")
	var stone := life.world.palette.id_of("stone")
	for z in range(z0, z0 + d):
		for x in range(x0, x0 + w):
			for y in range(ta.surface_height(x, z), top - depth):
				ta.set_material(Vector3i(x, y, z), stone, "test")
			for y in range(top - depth, top + depth):
				ta.set_material(Vector3i(x, y, z), soil, "test")
	return top + depth


## Holzstab (Grabstock) neben das Wesen legen und ihm bekannt machen.
func _stick_for(life: LifeSimulation, cr: Creature, offset: Vector3) -> int:
	var ctx := life.ctx
	var r: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.6, 0.035, 0.035), ctx.sim.thermal.ambient_temperature_k, cr.position + offset, "test", "Grabstock")
	var pc: MaterialPiece = r["piece"]
	ProceduralKnowledge.see_object(ctx, cr, pc.id, ctx.distance_xz(cr.position, pc.position))
	return pc.id


func _t12_autonomy() -> void:
	var life := sc.env(4711, 2)
	var ctx := life.ctx
	var ta := ctx.terrain
	var nav := ctx.nav
	var ws: WorkSystem = ctx.work
	var cs := ta.cell_size()
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var a: Creature = ctx.creatures[ids[0]]
	var b: Creature = ctx.creatures[ids[1]]
	b.behavior_enabled = false
	a.behavior_enabled = true            # A entscheidet selbst
	sc.set_hunger(a, 0.6)
	sc.set_hunger(b, 0.0)
	sc.run(life, 1.0)
	var ox := 3
	var oz := 3
	var h := _soil_block(life, ox, oz, 24, 16, 4)
	# Grube 3 × 3, 3 Blöcke tief, mitten im Erdblock; Wesen A darin
	var px := ox + 8
	var pz := oz + 8
	for z in range(pz - 1, pz + 2):
		for x in range(px - 1, px + 2):
			for y in [h - 1, h - 2, h - 3]:
				ta.set_material(Vector3i(x, y, z), 0, "test")
	a.position = Vector3((px + 0.5) * cs, float(h - 3) * cs, (pz + 0.5) * cs)
	b.position = Vector3((ox + 20.5) * cs, float(h) * cs, (oz + 2.5) * cs)
	ctx.rebuild_spatial_hash()
	# ── 1. Lichtung (terrain_work aus): eingeschlossen, aber keine Erdarbeiten ──
	var tw0: bool = life.map.terrain_work
	var esc_off := ws.escape_options(a, ctx, 0.5, 0.0)
	var trap_off := ws.trapped(a, ctx)
	_check("E8/E1 Karte „Lichtung“ (terrain_work aus): ein eingeschlossenes Wesen bekommt keine Option zum Freigraben – die Lichtung bleibt verhaltensgleich zu Alpha 1.3",
		not tw0 and trap_off["closed"] and esc_off.is_empty() and not WorkSystem.terrain_work_allowed(ctx), "eingeschlossen: %s (%d Spalten)" % [str(trap_off["closed"]), (trap_off["cols"] as Dictionary).size()])
	# ── 2. Mit terrain_work: das Wesen gräbt sich selbst eine Treppe hinaus (M8, Ü9, E12) ──
	life.map.terrain_work = true
	var stick := _stick_for(life, a, Vector3(0.2, 0.0, 0.1))
	var esc := ws.escape_options(a, ctx, 0.5, 0.0)
	var u_esc := float(esc[0]["u"]) if not esc.is_empty() else 0.0
	var started0 := int(ws.stats["autonomous_started"])
	var done0 := int(ws.stats["autonomous_completed"])
	var ev0 := _last_seq(life)
	var guard := 0
	var t_start := ctx.now()
	while guard < int(600.0 / DT):
		life.step(DT)
		guard += 1
		if int(ws.stats["autonomous_completed"]) > done0 or (int(ws.stats["autonomous_started"]) > started0 and ws.active(a) == null):
			break
	var secs := ctx.now() - t_start
	ws.trap_cache.erase(a.id)
	var after := ws.trapped(a, ctx)
	var chains := ws.of_creature(a.id)
	var ch: WorkChain = chains[0] if not chains.is_empty() else null
	var dug := 0
	if ch != null:
		for st in ch.steps:
			if str(st.get("op", "")) == "dig":
				dug += 1
	var learned := WorkSystem.knows_procedure(a, "graben:treppe", "erfolgreich")
	var slope_ok := true
	if ch != null:
		var last := Vector2i(px, pz)
		for st in ch.steps:
			if str(st.get("op", "")) == "goto":
				var gc := Vector2i(int(st["col"][0]), int(st["col"][1]))
				slope_ok = slope_ok and absi(nav.ground[gc.x + nav.w * gc.y] - nav.ground[last.x + nav.w * last.y]) <= 1
				last = gc
	_check("M8/Ü9/E12 Eingeschlossen in einer Grube von 3 Blöcken (Karte mit terrain_work): das Wesen wählt selbst „freigraben“ (Nutzwert %.2f, auch hungrig), nimmt den Grabstock, gräbt eine Treppe aus dem Grubenrand (%d Zellen, Stufen je 1 Block), steigt hinaus und ist frei – nach %.0f s" % [u_esc, dug, secs],
		not esc.is_empty() and str(esc[0]["id"]) == "work:escape" and ch != null and ch.goal == "freigraben" and ch.autonomous and ch.status == "abgeschlossen" and not after["closed"]
		and a.position.y >= float(h - 1) * cs - 0.01 and dug >= 2 and slope_ok and learned and int(ws.stats["autonomous_completed"]) == done0 + 1 and (ch.tool_id == stick or a.held_object_id == stick or ch.steps[0].get("obj", 0) == stick),
		"Kette %s, Status %s (%s), Höhe %.2f m (Rand %.2f m), noch eingeschlossen %s; Log %s" % [str(ch.id) if ch != null else "-", ch.status if ch != null else "-", ch.abort_reason if ch != null else "", a.position.y, float(h) * cs,
			str(after["closed"]), str(ch.log.slice(maxi(0, ch.log.size() - 3))) if ch != null else ""])
	# ── 3. Erdwall: Option aus eigenem Bedarf, ausgeführt über den Entscheider-Pfad ──
	if a.held_object_id != 0:
		_act(life, a, "drop", 0, null, {"object": true}, 10.0)
	a.behavior_enabled = false
	sc.set_hunger(a, 0.0)
	ws.last_end_t.erase(a.id)
	var wx := ox + 18
	var wz2 := oz + 12
	a.position = Vector3((wx + 0.5) * cs, float(h) * cs, (wz2 + 0.5) * cs)
	a.heading = 0.0
	ctx.rebuild_spatial_hash()
	a.personality.values["beharrlichkeit"] = 0.9
	var stick2 := _stick_for(life, a, Vector3(0.15, 0.0, -0.1))
	var needs := ws.needs(a, ctx)
	var wneed := {}
	for n in needs:
		if str(n["goal"]) == "erdwall":
			wneed = n
	var stones_known := false
	for id in WorkSystem._known(a):
		var pc: MaterialPiece = ctx.material_pieces.get(int(id), null)
		stones_known = stones_known or (pc != null and pc.material_id == "stone" and pc.is_free())
	life.map.terrain_work = false
	var needs_off := ws.needs(a, ctx)
	var wall_off := false
	for n in needs_off:
		wall_off = wall_off or str(n["goal"]) == "erdwall"
	life.map.terrain_work = true
	_check("M8/E8 Bedarf „Erdwall“: ein beharrliches Wesen, das bauen möchte und keinen Stein kennt, hat den Anlass „Erdwall bauen“ – nur auf Karten mit terrain_work",
		not wneed.is_empty() and not stones_known and not wall_off, str(wneed.get("why", "kein Anlass")))
	var e_ok := not wneed.is_empty()
	var wr := {}
	if e_ok:
		wr = ws.execute_option(a, {"id": "work:start", "need": wneed}, ctx)
	var wch: WorkChain = ws.active(a)
	var wall_cells: Array = []
	var borrow_cells: Array = []
	if wch != null:
		for st in wch.steps:
			if str(st.get("op", "")) == "compact":
				wall_cells.append(Vector3i(int(st["cell"][0]), int(st["cell"][1]), int(st["cell"][2])))
			elif str(st.get("op", "")) == "dig":
				borrow_cells.append(Vector3i(int(st["cell"][0]), int(st["cell"][1]), int(st["cell"][2])))
	# halb fertig speichern und laden, dann zu Ende arbeiten
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_erdwall.json"
	_remove_with_backups(path)
	var guard2 := 0
	while wch != null and guard2 < int(400.0 / DT):
		life.step(DT)
		guard2 += 1
		if wall_cells.size() > 0 and ta.is_solid(wall_cells[0]):
			break
	var sv := SaveManager.save(life, path)
	var l2 := _env()
	var r2 := SaveManager.load_into(l2, path)
	var ok_load: bool = sv["ok"] and r2["ok"]
	var l2a: Creature = l2.ctx.creatures.get(a.id, null) if ok_load else null
	var l2w: WorkChain = l2.ctx.work.active(l2a) if l2a != null else null
	var guard3 := 0
	while l2w != null and l2.ctx.work.active(l2a) != null and guard3 < int(900.0 / DT):
		l2.step(DT)
		guard3 += 1
	var built := 0
	var pits := 0
	if ok_load:
		for c in wall_cells:
			if l2.ctx.terrain.is_solid(c):
				built += 1
		for c in borrow_cells:
			if not l2.ctx.terrain.is_solid(c):
				pits += 1
	var done_w: WorkChain = l2.ctx.work.chains.get(wch.id, null) if (ok_load and wch != null) else null
	var free_after := false
	if l2a != null:
		var t2 := l2.ctx.work.trapped(l2a, l2.ctx)
		free_after = not t2["closed"]
	var gap := INF
	if ok_load:
		gap = _ledger_gap(l2.ctx.earthworks)
	_check("M8/A14 Erdwall: gräbt eine flache Grube (%d Zellen, 1 Block tief – das Baumaterial) und stampft daraus eine Wand von %d Zellen; halb fertig gespeichert und geladen, arbeitet danach weiter und schließt ab; danach nicht eingeschlossen, Erdbuch ausgeglichen" % [pits, built],
		e_ok and bool(wr.get("ok", false)) and wch != null and wch.goal == "erdwall" and wall_cells.size() == 3 and borrow_cells.size() == 3 and ok_load and l2w != null
		and done_w != null and done_w.status == "abgeschlossen" and built == 3 and pits == 3 and free_after and absf(gap) < 1e-6 and WorkSystem.knows_procedure(l2a, "bauen:erdwall", "erfolgreich"),
		"%s | geladen %s, Kette %s %s (%s), Wand %d/3, Grube %d/3, Erdbuch %.6f kg; %s" % [str(wr.get("reason", "")).left(160), str(ok_load), str(done_w.id) if done_w != null else "-", done_w.status if done_w != null else "-",
			done_w.abort_reason if done_w != null else "", built, pits, gap, str(sv.get("message", "")) + str(r2.get("message", ""))])
	_remove_with_backups(path)
	# ── 4. Ein Modell kann Erdarbeiten nicht vorgeben (E8: Ollama nur Vorschlag) ──
	var vm := ws.validate_model_plan(b, {"goal": "erdwall", "steps": [{"op": "dig", "cell": [1, 1, 1]}]}, ctx)
	var vm2 := ws.validate_model_plan(b, {"goal": "lagern", "steps": [{"op": "compact"}]}, ctx)
	_check("E8 Modellvorschläge für Erdarbeiten werden abgewiesen (Ziel „erdwall“, Schritte „dig“/„compact“) – Erdarbeiten plant das Wesen selbst aus dem Gelände",
		not vm["ok"] and not vm2["ok"], "%s | %s" % [str(vm.get("errors", [])), str(vm2.get("errors", []))])
	sc.cleanup()


# ── AP9 / M9: Göttermenü und Entwicklermodus ───────

func _t13_god_blocks() -> void:
	var life := sc.env(4711, 2)
	var ctx := life.ctx
	var ta := ctx.terrain
	var gi: InterventionSystem = ctx.interventions
	var cs := ta.cell_size()
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var a: Creature = ctx.creatures[ids[0]]
	var b: Creature = ctx.creatures[ids[1]]
	for cr in [a, b]:
		cr.behavior_enabled = false
		sc.set_hunger(cr, 0.0)
	sc.run(life, 1.0)
	var ox := 3
	var oz := 3
	var h := _soil_block(life, ox, oz, 12, 12, 3)
	a.position = Vector3((ox + 2.5) * cs, float(h) * cs, (oz + 2.5) * cs)
	b.position = Vector3((ox + 9.5) * cs, float(h) * cs, (oz + 9.5) * cs)
	ctx.rebuild_spatial_hash()
	sc.run(life, 1.0)
	var gap0 := _ledger_gap(ctx.earthworks)
	var dug0 := int(ctx.earthworks.totals["cells_dug"])
	var hist0 := gi.history.size()
	# ── 1. Block entfernen an einer Position ──
	var col := Vector2i(ox + 4, oz + 3)
	var pos := Vector3((col.x + 0.5) * cs, float(h) * cs, (col.y + 0.5) * cs)
	var cell := Vector3i(col.x, h - 1, col.y)
	var t0 := ta.type_at(cell)
	var r1 := gi.execute({"kind": "remove_block", "position": pos})
	var rec1: Dictionary = r1.get("record", {})
	var seen_a := false
	for o in rec1.get("observers", []):
		seen_a = seen_a or (typeof(o) == TYPE_DICTIONARY and int(o.get("id", 0)) == a.id)
	var mem_a := a.memory.recall({"types": ["ground_changed"]}, ctx.now(), ctx.mind_cfg, 3)
	_check("M9 Block entfernen ist ein göttlicher Eingriff: die oberste Zelle der Spalte an der gewählten Position verschwindet, der Eingriff steht in der Liste (Art, Zelle, Material, Masse), Wesen in Sichtweite sehen „Boden verschwunden“ und erinnern sich; das Erdbuch der Wesen bleibt unberührt",
		r1["ok"] and t0 != 0 and ta.type_at(cell) == 0 and gi.history.size() == hist0 + 1 and str(rec1.get("kind", "")) == "remove_block"
		and (rec1["result"]["cell"] as Array) == [cell.x, cell.y, cell.z] and float(rec1["result"]["kg"]) > 100.0 and int(gi.terrain_totals["removed"]) == 1
		and int(rec1.get("observed_by", 0)) >= 1 and seen_a and not mem_a.is_empty() and absf(_ledger_gap(ctx.earthworks) - gap0) < 1e-9 and int(ctx.earthworks.totals["cells_dug"]) == dug0,
		"%s | beobachtet von %d, Erinnerung von #%d: %d" % [str(r1.get("message", "")), int(rec1.get("observed_by", 0)), a.id, mem_a.size()])
	# ── 2. Block setzen (Sand) – ein Stück, das dort lag, liegt danach obenauf ──
	var col2 := Vector2i(ox + 6, oz + 6)
	var pos2 := Vector3((col2.x + 0.5) * cs, float(h) * cs, (col2.y + 0.5) * cs)
	var pr: Dictionary = ConstructionSystem.new_piece(ctx, "stone", "block", Vector3(0.08, 0.08, 0.08), ctx.sim.thermal.ambient_temperature_k, pos2, "test", "")
	var stone_p: MaterialPiece = pr["piece"]
	var r2 := gi.execute({"kind": "place_block", "position": pos2, "block_type": "sand"})
	var cell2 := Vector3i(col2.x, h, col2.y)
	_check("M9 Block setzen ist ein göttlicher Eingriff: auf die Spalte kommt eine Zelle Sand, ein Stein, der dort lag, liegt obenauf; Bilanz der Blockeingriffe 1 entfernt, 1 gesetzt",
		r2["ok"] and ta.type_at(cell2) == life.world.palette.id_of("sand") and absf(stone_p.position.y - float(h + 1) * cs) < 1e-4 and int(gi.terrain_totals["placed"]) == 1
		and float((gi.terrain_totals["kg_placed"] as Dictionary).get("sand", 0.0)) > 100.0, "%s | Stein auf %.3f m (Zelloberkante %.3f m)" % [str(r2.get("message", "")), stone_p.position.y, float(h + 1) * cs])
	# ── 3. Was abgewiesen wird ──
	var pa := GodCommands.prepare(ctx, {"kind": "remove_block", "position": a.position})
	var pt := GodCommands.prepare(ctx, {"kind": "place_block", "position": pos, "block_type": "copper"})
	var bed := Vector3i(col.x, 0, col.y)
	var bed_ok := not life.world.palette.is_editable(ta.type_at(bed))
	var pn := GodCommands.prepare(ctx, {"kind": "remove_block"})
	var tree_c := ta.world_to_cell(life.tree_node.position)
	var ptree := GodCommands.prepare(ctx, {"kind": "place_block", "position": ta.cell_center(Vector3i(tree_c.x, ta.surface_height(tree_c.x, tree_c.z), tree_c.z))})
	_check("M9 Abgewiesen: Block unter einem Wesen (es fiele), nicht erlaubte Bodenart (Kupfer), ohne Position und Ziel, auf dem Lebensbaum; das Grundgestein ist nicht entfernbar (verankert)",
		not pa["ok"] and not pt["ok"] and not pn["ok"] and not ptree["ok"] and bed_ok,
		"%s | %s | %s | %s" % ["; ".join(pa["errors"]), "; ".join(pt["errors"]), "; ".join(pn["errors"]), "; ".join(ptree["errors"])])
	# ── 4. Spielstand: Bilanz und Liste bleiben; ohne Blockeingriffe kein neues Feld ──
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_goetter_block.json"
	_remove_with_backups(path)
	var sv := SaveManager.save(life, path)
	var l2 := _env()
	var r3 := SaveManager.load_into(l2, path)
	var same: bool = sv["ok"] and r3["ok"] and JSON.stringify(l2.ctx.interventions.terrain_totals, "", true) == JSON.stringify(gi.terrain_totals, "", true) \
		and l2.ctx.interventions.history.size() == gi.history.size() and l2.ctx.terrain.type_at(cell) == 0 and l2.ctx.terrain.type_at(cell2) == life.world.palette.id_of("sand")
	var fresh := sc.env(4711, 1)
	var dsec: Dictionary = fresh.ctx.interventions.to_dict()
	_check("A14/M9 Spielstand mit Blockeingriffen: Bilanz, Liste und Gelände nach dem Laden gleich; eine Welt ohne Blockeingriffe schreibt kein neues Feld (ältere Spielstände unverändert)",
		same and not dsec.has("terrain") and gi.to_dict().has("terrain"), str(sv.get("message", "")) + " " + str(r3.get("message", "")))
	_remove_with_backups(path)
	# ── 5. Oberflächen: Göttermenü bietet die Blockeingriffe an, die Weltvorschau ist als Entwicklermodus gekennzeichnet ──
	var gm := GodMenu.new()
	gm.life = life
	root_node().add_child(gm)
	gm.set_kind("place_block")
	var listed := 0
	for i in gm._kind.item_count:
		if str(gm._kind.get_item_metadata(i)) in GodCommands.BLOCK_KINDS:
			listed += 1
	var row_vis := gm._block_row.visible
	gm.selected_id = b.id
	var cmd := gm.build_command()
	gm.queue_free()
	var wp_src := FileAccess.get_file_as_string("res://scripts/world/world_preview.gd")
	_check("M9 Oberfläche: das Göttermenü führt „Block entfernen“ und „Block setzen“ (mit Wahl der Bodenart); die freie Blockbearbeitung der Weltvorschau trägt die Überschrift „ENTWICKLERMODUS“ und den Hinweis, dass sie kein Teil des Spiels ist",
		listed == 2 and row_vis and str(cmd.get("block_type", "")) == "soil" and wp_src.contains("ENTWICKLERMODUS – Blockbearbeitung") and wp_src.contains("kein Teil des Spiels"),
		"aufgeführt %d, Zeile sichtbar %s, Befehl %s" % [listed, str(row_vis), str(cmd)])
	sc.cleanup()


func root_node() -> Node:
	return Engine.get_main_loop().root


# ── AP10 / M10: Oberfläche ───────

func _t14_block_ui() -> void:
	var life := _map_env("weite_landschaft", 1)
	if life == null:
		_check("M10 Weite Landschaft", false, "nicht ladbar")
		return
	var ctx := life.ctx
	var ew: EarthworksSystem = ctx.earthworks
	var ta := ctx.terrain
	var pal := life.world.palette
	# eine Zelle Erde, eine Zelle Sand, Grundgestein, eine Zelle mit Fund
	var soil_c := Vector3i(-1, -1, -1)
	var sand_c := Vector3i(-1, -1, -1)
	var find_c := Vector3i(-1, -1, -1)
	for z in range(10, ta.size_cells().z - 10, 3):
		if soil_c.x >= 0 and sand_c.x >= 0 and find_c.x >= 0:
			break
		for x in range(10, ta.size_cells().x - 10, 3):
			if not ta.is_loaded(Vector3i(x, 1, z)):
				continue
			var hh := ta.surface_height(x, z)
			for y in range(hh - 1, maxi(1, hh - 12), -1):
				var c := Vector3i(x, y, z)
				var t := ta.type_at(c)
				if soil_c.x < 0 and t == pal.id_of("soil") and y == hh - 1:
					soil_c = c
				if sand_c.x < 0 and t == pal.id_of("sand") and y == hh - 1:
					sand_c = c
				if find_c.x < 0 and t != 0 and y < hh - 2 and ew.find_for(c, t) != "":
					find_c = c
	var bed := Vector3i(soil_c.x, 0, soil_c.z)
	var si := ew.block_info(soil_c)
	var st := EarthworksSystem.block_text(si)
	var sa := EarthworksSystem.block_text(ew.block_info(sand_c))
	var be := EarthworksSystem.block_text(ew.block_info(bed))
	var fi := ew.block_info(find_c)
	var ft := EarthworksSystem.block_text(fi)
	_check("M10 Anzeige beim Zeigen auf einen Block (Spielerwissen): Name, Material, Härte und Masse je Block; Sand als „lose (rutscht)“, Grundgestein als „unzerstörbar“; ein Fund in der Zelle wird nicht verraten",
		si["ok"] and st.contains("Erde") and st.contains("Härte") and st.contains("kg je Block") and sa.contains("lose") and be.contains("unzerstörbar") and find_c.x >= 0
		and not fi.has("find") and not ft.to_lower().contains("fund") and not ft.contains(ew.find_for(find_c, ta.type_at(find_c))),
		"%s | %s | %s | %s" % [st, sa, be, ft])
	# Arbeitsfortschritt: an der Erdzelle ein Drittel der Arbeit, an einer leeren Zelle Verdichtungsarbeit aus einem Haufen
	var need := ew.required_j(ta.type_at(soil_c))
	ew.apply_work(soil_c, need / 3.0, 7, ta.cell_center(soil_c) + Vector3(0, 0.5, 0))
	var heap := ew.add_bulk(ta.cell_center(soil_c) + Vector3(1.0, 0.5, 0.0), "soil", 400.0, ctx.sim.thermal.ambient_temperature_k, 1.0)
	var bc := Vector3i(soil_c.x + 2, ta.surface_height(soil_c.x + 2, soil_c.z), soil_c.z)
	var br := ew.apply_build(bc, heap.id if heap != null else 0, ew.required_build_j(pal.id_of("soil")) * 0.5, 7)
	var t1 := EarthworksSystem.block_text(ew.block_info(soil_c))
	var t2 := EarthworksSystem.block_text(ew.block_info(bc))
	var marks := ew.work_markers(48)
	var mk_dig := false
	var mk_build := false
	for m in marks:
		mk_dig = mk_dig or (m["cell"] == soil_c and absf(float(m["dig"]) - 1.0 / 3.0) < 0.02)
		mk_build = mk_build or (m["cell"] == bc and float(m["build"]) > 0.4)
	_check("M10 Arbeitsfortschritt am Block: eine Zelle zu einem Drittel abgegraben zeigt „abgegraben zu 33 %%“ und wer daran arbeitet, eine halb verdichtete Zelle „verdichtet zu 50 %%“; beide stehen in der Liste für die Balken über den Zellen",
		t1.contains("abgegraben zu 33 %") and t1.contains("#7") and t2.contains("verdichtet zu 50 %") and mk_dig and mk_build, "%s | %s | %s" % [t1, t2, str(br.get("message", ""))])
	var src := FileAccess.get_file_as_string("res://scripts/world/living_world.gd")
	_check("M10 Lebenssimulation: Hinweis am Mauszeiger (Block unter dem Zeiger) und Balken für den Arbeitsfortschritt sind eingebaut (Aufnahme: docs/bilder/alpha14_oberflaeche.png)",
		src.contains("func _refresh_block_tip") and src.contains("func _refresh_work_marks") and src.contains("block_tip_text"))
	sc.cleanup()


# ── AP11 / A15, Ü4: Leistung mit Grabtätigkeit ───────

## Mittlere und längste Taktzeit (ms) über secs Sekunden; Modulzeiten (Mittel je Takt) dieses Abschnitts.
func _measure(life: LifeSimulation, secs: float) -> Dictionary:
	life.modules.reset_timing()
	var n := int(round(secs / DT))
	var sum := 0
	var mx := 0
	for i in n:
		var t0 := Time.get_ticks_usec()
		life.step(DT)
		var us := Time.get_ticks_usec() - t0
		sum += us
		mx = maxi(mx, us)
	var rep := life.modules.timing_report()
	var mods := {}
	for mid in rep["modules"]:
		mods[mid] = float(rep["modules"][mid]["avg_ms"])
	return {"avg_ms": float(sum) / float(n) / 1000.0, "max_ms": float(mx) / 1000.0, "modules": mods}


static func _top_modules(mods: Dictionary, n: int) -> String:
	var keys: Array = mods.keys()
	keys.sort_custom(func(a, b): return float(mods[a]) > float(mods[b]))
	var parts: Array = []
	for k in keys.slice(0, n):
		parts.append("%s %.2f" % [k, float(mods[k])])
	return ", ".join(parts)


func _t15_dig_load() -> void:
	# Vergleichswelt: dieselbe Karte, derselbe Startwert, dieselben 50 Wesen – ohne angestoßene Erdarbeiten,
	# gemessen über denselben Zeitraum (5 s Vorlauf, dann 60 s)
	var ctrl := _map_env("weite_landschaft", 50)
	if ctrl == null:
		_check("A15 Weite Landschaft", false, "nicht ladbar")
		return
	for id in ctrl.ctx.creatures:
		ctrl.ctx.creatures[id].behavior_enabled = true
	_run(ctrl, 5.0)
	var base := _measure(ctrl, 60.0)
	sc.cleanup()
	var life := _map_env("weite_landschaft", 50)
	var ctx := life.ctx
	var ws: WorkSystem = ctx.work
	var ew: EarthworksSystem = ctx.earthworks
	for id in ctx.creatures:
		ctx.creatures[id].behavior_enabled = true
	_run(life, 5.0)
	# 20 Wesen bekommen einen Grabstock und beginnen einen Erdwall (über den Entscheider-Pfad der Option)
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var started := 0
	var tried := 0
	for id in ids:
		if started >= 20:
			break
		var cr: Creature = ctx.creatures[id]
		if not cr.alive or ws.active(cr) != null:
			continue
		tried += 1
		_stick_for(life, cr, Vector3(0.15, 0.0, 0.1))
		ws.last_end_t.erase(cr.id)
		ws.last_wall_t.erase(cr.id)
		var r := ws.execute_option(cr, {"id": "work:start", "need": {"goal": "erdwall", "opts": {}, "why": "Lastprobe"}}, ctx)
		if r.get("ok", false):
			started += 1
	var dug0 := int(ew.totals["cells_dug"])
	var placed0 := int(ew.totals["cells_placed"])
	var slump0 := int(ew.stability.totals["slumped"]) + int(ew.stability.totals["collapsed"])
	var load := _measure(life, 60.0)
	var dug := int(ew.totals["cells_dug"]) - dug0
	var placed := int(ew.totals["cells_placed"]) - placed0
	var busy := 0
	for id in ids:
		var w := ws.active(ctx.creatures[id])
		if w != null and w.goal == "erdwall":
			busy += 1
	var terr := float(load["modules"].get("world.terrain", 0.0))
	var budget: float = maxf(float(base["avg_ms"]) * 1.25, float(base["avg_ms"]) + 2.0)
	_check("A15/Ü4 50 Wesen auf „Weite Landschaft“, davon %d mit Erdarbeiten (60 s, %d Zellen abgegraben, %d verdichtet): Takt im Mittel %.2f ms gegenüber %.2f ms in derselben Welt ohne Erdarbeiten (Grenze %.2f ms und unter 16,7 ms), Modul „Erdarbeiten“ %.3f ms je Takt" % [started, dug, placed, float(load["avg_ms"]), float(base["avg_ms"]), budget, terr],
		started >= 10 and dug >= 10 and float(load["avg_ms"]) <= budget and float(load["avg_ms"]) < 16.7 and terr < 1.0 and life.audit().is_empty(),
		"ohne: Ø %.2f ms, längster %.1f ms – %s | mit: Ø %.2f ms, längster %.1f ms – %s | versucht %d, noch dabei %d, Rutschen/Einsturz %d" % [float(base["avg_ms"]), float(base["max_ms"]), _top_modules(base["modules"], 5),
			float(load["avg_ms"]), float(load["max_ms"]), _top_modules(load["modules"], 5), tried, busy, int(ew.stability.totals["slumped"]) + int(ew.stability.totals["collapsed"]) - slump0])
	notes.append("Lastprobe Erdarbeiten (A15): ohne Ø %.2f ms / längster %.1f ms; mit %d grabenden Wesen Ø %.2f ms / längster %.1f ms; Module mit: %s" % [float(base["avg_ms"]), float(base["max_ms"]), started, float(load["avg_ms"]), float(load["max_ms"]), _top_modules(load["modules"], 8)])
	sc.cleanup()

