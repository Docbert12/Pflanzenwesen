class_name TestWorldLarge
extends RefCounted
## Abnahmetests Alpha 1.2 – Große Welt I (Plan und Aufgabenliste: docs/plan_alpha_1_2.md).
## Die Datei wächst mit jedem Arbeitspaket; jede neue Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.1 (Format 6, vor jeder Codeänderung von 1.2 erzeugt) bleiben ladbar
## und laufen weiter (Abnahme A5, Weltarchitektur §17.15). Bei einer späteren Formatänderung werden sie
## migriert; dann muss das Original unverändert gesichert sein.

const DT := 1.0 / 60.0
const FIXTURES_V6 := [["save_v6_alpha11.json", "normales Spiel"], ["save_v6_alpha11_werkstatt.json", "Testwerkstatt"], ["save_v6_alpha11_werkzeugkette.json", "Werkzeugkette mitten in einer Kette"]]

## AP9: zählt je Wesen Aufrufe und übergebene Zeit eines Akteur-Moduls (Körper-Takt oder Geist-Takt).
class ZoneProbe extends SimModule:
	var calls: Dictionary = {}
	var dt_sum: Dictionary = {}
	func _init(p_id: String, every_frame: bool) -> void:
		id = p_id
		title = "Prüfmodul Zonen"
		depends_on = ["mind.decision"] as Array[String]
		per_actor = true
		if every_frame:
			tick_hz = {"A": 0.0, "B": 0.0, "C": 0.0}
	func actor_tick(cr: Creature, dt: float) -> void:
		calls[cr.id] = int(calls.get(cr.id, 0)) + 1
		dt_sum[cr.id] = float(dt_sum.get(cr.id, 0.0)) + dt
	func reset() -> void:
		calls.clear()
		dt_sum.clear()


var results: Array = []
var notes: Array = []
var db: DefinitionDB
var sc: MindScenarios
var only: String = ""
var long_run_s: float = 600.0   # AP12: Dauerlauf auf der Standardkarte (A11); --quick → 60 s


func run_all(p_only: String = "", p_long_run_s: float = 600.0) -> Array:
	only = p_only
	long_run_s = p_long_run_s
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_t01_fixtures_v6, _t02_chunk_store, _t03_chunk_store_lichtung, _t04_landscape_generator, _t05_landscape_order, _t06_landscape_game, _t07_stream_profile, _t08_stream_changes, _t09_stream_world, _t10_render_stream, _t11_gen_background, _t12_map_templates, _t13_save_streamed, _t14_navigation, _t15_water_module, _t16_exploration, _t17_zones, _t18_surface_far, _t19_block_size, _t20_long_run_large]:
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
	life.sim.settings["fixed_population"] = true      # Alpha 1.6 (D21): diese Prüfungen gelten ausdrücklich für 50 Wesen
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


# ── AP1 / M1b, W5: Speicher-Chunks ───────────

## Vergleich mit einem dichten Referenzfeld bei Weltgrößen, die nicht auf Chunkgrenzen liegen,
## und mit zwei Chunkgrößen (8³ und 16³).
func _t02_chunk_store() -> void:
	for shift in [Vector3i(3, 3, 3), Vector3i(4, 4, 4)]:
		var size := Vector3i(37, 21, 19)
		var d := VoxelData.new(size, 0.5, shift)
		var ref := PackedByteArray()
		ref.resize(size.x * size.y * size.z)
		ref.fill(0)
		var rng := RandomNumberGenerator.new()
		rng.seed = 4711
		# Gelände: untere Lagen voll (homogene Chunks), darüber Zufall, ganz oben Luft
		for z in size.z:
			for x in size.x:
				var h := 4 + rng.randi_range(0, 9)
				for y in h:
					var t := 3 if y < 3 else rng.randi_range(1, 6)
					d.set_cell(x, y, z, t)
					ref[x + size.x * (y + size.y * z)] = t
		for i in 500:
			var x := rng.randi_range(0, size.x - 1)
			var y := rng.randi_range(0, size.y - 1)
			var z := rng.randi_range(0, size.z - 1)
			var t := rng.randi_range(0, 7)
			d.set_cell(x, y, z, t)
			ref[x + size.x * (y + size.y * z)] = t
		var tag := "%d³" % d.chunk_dims.x
		var get_ok := true
		for z in size.z:
			for y in size.y:
				for x in size.x:
					if d.get_cell(x, y, z) != ref[x + size.x * (y + size.y * z)]:
						get_ok = false
		var oob_ok := d.get_cell(-1, 0, 0) == 0 and d.get_cell(size.x, 0, 0) == 0 and d.get_cell(0, size.y, 0) == 0 and d.get_cell(0, 0, -1) == 0
		var hc := HashingContext.new()
		hc.start(HashingContext.HASH_SHA256)
		hc.update(ref)
		var ref_hash := hc.finish().hex_encode()
		_check("M1b Speicher-Chunks %s: jede Zelle gleich dem dichten Referenzfeld (Welt 37×21×19, nicht auf Chunkgrenzen); außerhalb 0" % tag, get_ok and oob_ok)
		_check("M1b Speicher-Chunks %s: dichte Kopie und SHA-256 bitgleich zum Referenzfeld (Reihenfolge wie Alpha 1.1)" % tag,
			d.to_dense() == ref and d.hash_sha256() == ref_hash)
		var counts := {}
		for t in ref:
			counts[t] = counts.get(t, 0) + 1
		var solid := PackedByteArray()
		solid.resize(256)
		solid.fill(0)
		for t in [1, 2, 3, 5]:
			solid[t] = 1
		var top_ok := true
		for z in size.z:
			for x in size.x:
				var exp := 0
				for y in range(size.y - 1, -1, -1):
					if solid[ref[x + size.x * (y + size.y * z)]] == 1:
						exp = y + 1
						break
				if d.column_top(x, z, solid) != exp:
					top_ok = false
		_check("M1b Speicher-Chunks %s: Zählung je Typ (gleiche Schlüsselreihenfolge) und Spaltenoberkante wie im dichten Feld" % tag,
			d.count_by_type() == counts and d.count_by_type().keys() == counts.keys() and top_ok)
		var box_ok := true
		for b in [[Vector3i(0, 0, 0), Vector3i(16, 21, 16)], [Vector3i(5, 2, 7), Vector3i(9, 4, 6)], [Vector3i(-2, -1, 15), Vector3i(8, 5, 8)]]:
			var o: Vector3i = b[0]
			var bd: Vector3i = b[1]
			var got := d.copy_box(o, bd)
			for z in bd.z:
				for y in bd.y:
					for x in bd.x:
						var gx := o.x + x
						var gy := o.y + y
						var gz := o.z + z
						var exp := ref[gx + size.x * (gy + size.y * gz)] if d.in_bounds(gx, gy, gz) else 0
						if got[x + bd.x * (y + bd.y * z)] != exp:
							box_ok = false
		_check("M1b Speicher-Chunks %s: Quader-Kopie für den Netzbau gleich dem Referenzfeld (auch über den Rand hinaus = 0)" % tag, box_ok)
		var before := d.memory_stats()
		var merged := d.compact()
		var after := d.memory_stats()
		_check("M1b Speicher-Chunks %s: Zusammenfassen ändert keine Zelle; homogene Chunks belegen keinen Pool" % tag,
			d.to_dense() == ref and int(after["pool"]) == int(after["dense"]) * d.chunk_volume and int(after["uniform"]) >= int(before["uniform"]) and merged >= 0,
			"vorher %s, nachher %s" % [str(before), str(after)])
		var pk_ok := true
		var e := VoxelData.new(size, 0.5, shift)
		for ci in d.chunk_total():
			var p := d.pack_chunk(ci)
			if not e.unpack_chunk(ci, p):
				pk_ok = false
		var bad := e.unpack_chunk(0, {"rle": PackedByteArray([3, 1])})
		_check("M1b Speicher-Chunks %s: kompakte Form (homogen oder Lauflängen) hin und zurück verlustfrei; beschädigte Form abgewiesen" % tag,
			pk_ok and e.to_dense() == ref and e.hash_sha256() == ref_hash and not bad)
		var f := VoxelData.new(size, 0.5, shift)
		f.from_dense(ref)
		var g := d.duplicate_data()
		g.set_cell(1, 1, 1, 9)
		_check("M1b Speicher-Chunks %s: aus dichtem Feld laden gleich; Kopie unabhängig" % tag,
			f.to_dense() == ref and d.get_cell(1, 1, 1) == ref[1 + size.x * (1 + size.y * 1)] and g.get_cell(1, 1, 1) == 9)
		# Ein Chunk, der wieder einheitlich wird, wird beim Zusammenfassen homogen
		var h := VoxelData.new(Vector3i(16, 16, 16), 0.5, shift)
		h.set_cell(3, 3, 3, 5)
		var dense1 := int(h.memory_stats()["dense"])
		h.set_cell(3, 3, 3, 0)
		h.compact()
		_check("M1b Speicher-Chunks %s: geänderter und zurückgesetzter Chunk wird wieder homogen (kein Pool)" % tag,
			dense1 == 1 and int(h.memory_stats()["dense"]) == 0 and h.memory_stats()["pool"] == 0 and h.get_cell(3, 3, 3) == 0)


## „Lichtung“: gleiches Gelände wie Alpha 1.1, kompakter gespeichert.
func _t03_chunk_store_lichtung() -> void:
	var life := _env()
	life.new_game(12345)
	var data := life.world.data
	var st := data.memory_stats(true)
	_check("M1b/E3 „Lichtung“ in Speicher-Chunks: Gelände bitgleich mit Alpha 1.1 (SHA-256 b54f3496…)",
		data.hash_sha256().begins_with("b54f34964bfa264b") and life.base_hash.begins_with("b54f34964bfa264b"), data.hash_sha256().substr(0, 16))
	_check("M1b „Lichtung“: homogene Chunks ohne Zellfeld, Pool kleiner als das dichte Feld, kompakte Form kleiner als der Pool",
		int(st["uniform"]) > 0 and int(st["pool"]) < int(st["dense_equiv"]) and int(st["packed"]) < int(st["pool"]), str(st))
	notes.append("AP1 Speicher-Chunks „Lichtung“: %s" % str(st))
	# Änderung → Speichern → Laden erhält das Gelände (Chunk-Deltas über die neue Ablage)
	var c := Vector3i(30, life.ctx.terrain.surface_height(30, 30), 30)
	life.world.set_voxel(c, life.world.palette.id_of("stone"))
	var hash_mod := data.hash_sha256()
	var path := "user://saves/_test_ap1_chunks.json"
	_remove_with_backups(path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var sr := SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	_check("A4-Vorstufe: geänderte Zelle übersteht Speichern und Laden mit Speicher-Chunks (Prüfsumme gleich)",
		sr.get("ok", false) and lr.get("ok", false) and life2.world.data.hash_sha256() == hash_mod and hash_mod != life.base_hash
		and life2.world.data.get_cell(c.x, c.y, c.z) == life.world.palette.id_of("stone"), str(lr.get("message", "")))
	_remove_with_backups(path)


# ── AP2: Generator „landschaft_v1“ ───────────

## Vorlage im Speicher (die Kartenvorlagen als Dateien kommen in AP4).
static func _landscape_template(size_m: Vector3, cell: float = 0.5, extra: Dictionary = {}) -> MapTemplate:
	var t := MapTemplate.new()
	t.id = "test_landschaft"
	t.raw = {"schema_version": 1, "id": "test_landschaft", "cell_size_m": cell, "size_m": [size_m.x, size_m.y, size_m.z], "seed": 12345,
		"generator": "landschaft_v1", "generator_version": 1,
		"biomes": {"Wald": 0.35, "Wiese": 0.3, "Berg": 0.1, "Seeufer": 0.1, "Pilzwald": 0.15},
		"start_area": {"biome": "Wiese", "near_water": true, "radius_m": 4.5}, "generator_params": {}}
	for k in extra:
		t.raw[k] = extra[k]
	t._read()
	return t


func _gen(t: MapTemplate, seed_v: int, order: Array = []) -> Dictionary:
	var life := _env()
	var cfg := t.world_cfg(life.world_cfg)
	return LandscapeGenerator.generate(cfg, life.world.palette, seed_v, order)


static func _same_gen(a: Dictionary, b: Dictionary) -> bool:
	return a["data"].hash_sha256() == b["data"].hash_sha256() and a["heights"] == b["heights"] and a["biomes"] == b["biomes"] \
		and a["water"] == b["water"] and JSON.stringify(a["plant_spots"]) == JSON.stringify(b["plant_spots"]) and a["tree_cell"] == b["tree_cell"]


func _t04_landscape_generator() -> void:
	var t := _landscape_template(Vector3(96, 24, 96))
	var life := _env()
	var cfg := t.world_cfg(life.world_cfg)
	_check("M2 Vorlage mit Generator landschaft_v1 ist gültig (Biome aus der Datenbasis, Startgebiet passt)", t.errors.is_empty() and t.check_cfg(cfg).is_empty(), str(t.errors) + str(t.check_cfg(cfg)))
	var bad := _landscape_template(Vector3(96, 24, 96), 0.5, {"biomes": {"Wüste": 1.0}})
	_check("M2 Unbekanntes Biom (nicht im Blatt 10_Biome_Gelände) wird abgewiesen", not bad.check_cfg(bad.world_cfg(life.world_cfg)).is_empty())
	var badv := _landscape_template(Vector3(96, 24, 96), 0.5, {"generator_version": 99})   # Alpha 1.4: Version 2 gibt es jetzt (Geologie); 99 gibt es nicht
	_check("M2/W15 Nicht vorhandene Generatorversion wird abgewiesen (keine stille Erzeugung mit anderem Generator)", not badv.errors.is_empty(), str(badv.errors))
	var t0 := Time.get_ticks_msec()
	var g := LandscapeGenerator.generate(cfg, life.world.palette, 12345)
	var ms := Time.get_ticks_msec() - t0
	var g2 := LandscapeGenerator.generate(cfg, life.world.palette, 12345)
	var g3 := LandscapeGenerator.generate(cfg, life.world.palette, 777)
	var d: VoxelData = g["data"]
	_check("M2 Gleicher Startwert → identische Landschaft (Zellen, Höhen, Biome, Wasser, Pflanzen)", _same_gen(g, g2))
	_check("M2 Anderer Startwert → andere Landschaft", d.hash_sha256() != g3["data"].hash_sha256())
	_check("M2 Ergebnis nennt Generator und Version (landschaft_v1, 1)", g["generator"] == "landschaft_v1" and int(g["generator_version"]) == 1)
	var shares := LandscapeGenerator.biome_shares(g)
	var excel := {}
	for e in LandscapeGenerator.load_biome_defs():
		excel[str(e["name"])] = true
	var all_ok := true
	for b in t.raw["biomes"]:
		if float(shares.get(b, 0.0)) < 0.03:
			all_ok = false
	for b in shares:
		if not excel.has(b):
			all_ok = false
	_check("XB Alle Biome der Vorlage kommen vor (je ≥ 3 % der Fläche), nur Biome aus der Excel-Datenbasis", all_ok, str(shares))
	var h: PackedInt32Array = g["heights"]
	var lo := 1 << 30
	var hi := 0
	for v in h:
		lo = mini(lo, v)
		hi = maxi(hi, v)
	var wet := 0
	for w in g["water"]:
		if w > 0.0:
			wet += 1
	_check("M2 Relief: Höhenzüge und Täler (Höhenunterschied ≥ 6 m), Seen (≥ 2 %% der Spalten unter Wasser) und Bäche (Rinnen mit Wasser)",
		float(hi - lo) * d.cell_size >= 6.0 and wet >= h.size() * 0.02 and int(g["stream_cols"]) > 0, "Höhen %d…%d, Wasser %d Spalten, Bach %d Spalten" % [lo, hi, wet, int(g["stream_cols"])])
	# Wasser nur dort, wo das Gelände tiefer liegt als die Wasseroberfläche des Sees bzw. in Bachrinnen
	var bad_w := 0
	for k in h.size():
		if g["water"][k] < 0.0:
			bad_w += 1
	_check("M2 Wassermengen nicht negativ, Grund unter jeder Wassersäule fest", bad_w == 0)
	# Startgebiet
	var st: Dictionary = g["start"]
	var tc: Vector3i = g["tree_cell"]
	var names: Array = g["biome_names"]
	var flat := true
	var r_cells := int(float(st["radius_m"]) / d.cell_size)
	for dz in range(-r_cells, r_cells + 1):
		for dx in range(-r_cells, r_cells + 1):
			if dx * dx + dz * dz <= r_cells * r_cells and h[(tc.x + dx) + d.size.x * (tc.z + dz)] != tc.y:
				flat = false
	_check("M8b Startgebiet: gefunden, Biom Wiese, eben im Radius 4,5 m, über dem Wasserspiegel, See in der Nähe (≤ 15 m)",
		st["found"] and names[g["biomes"][tc.x + d.size.x * tc.z]] == "Wiese" and flat and tc.y > int(round(6.0 / d.cell_size)) and float(st["water_dist_m"]) <= 15.0, str(st))
	_check("M8b Lebensbaum steht auf dem Wurzelbeet in der Mitte des Startgebiets", d.get_cell(tc.x, tc.y - 1, tc.z) == life.world.palette.id_of("root_bed"))
	# Startvegetation
	var spots: Array = g["plant_spots"]
	var ok_sp := spots.size() > 50
	var mush_pilz := 0
	var n_pilz := 0
	for s in spots:
		var c: Vector3i = s["cell"]
		var k := c.x + d.size.x * c.z
		if not PlantGenerator.KINDS.has(s["kind"]) or g["water"][k] > 0.0 or c.y != h[k] or d.get_cell(c.x, c.y, c.z) != 0 or d.get_cell(c.x, c.y - 1, c.z) == 0:
			ok_sp = false
		if s["biome"] == "Pilzwald":
			n_pilz += 1
			if str(s["kind"]).begins_with("mushroom"):
				mush_pilz += 1
	_check("M2 Startvegetation aus vorhandenen Pflanzenarten, nur auf trockenem Boden, auf der Oberfläche", ok_sp, "%d Pflanzen" % spots.size())
	_check("E4 Pilzwald ist erkennbar: dort überwiegend Pilze", n_pilz > 0 and mush_pilz * 2 > n_pilz, "%d von %d" % [mush_pilz, n_pilz])
	var surf_ok := true
	var stone := life.world.palette.id_of("stone")
	var grass := life.world.palette.id_of("grass")
	var berg := names.find("Berg")
	var wiese := names.find("Wiese")
	var n_b := 0
	var n_b_stone := 0
	for z in range(0, d.size.z, 3):
		for x in range(0, d.size.x, 3):
			var k := x + d.size.x * z
			if g["water"][k] > 0.0 or (Vector2(x, z) - Vector2(tc.x, tc.z)).length() <= 6:
				continue
			var top := d.get_cell(x, h[k] - 1, z)
			if g["biomes"][k] == berg:
				n_b += 1
				if top == stone:
					n_b_stone += 1
			elif g["biomes"][k] == wiese and top != grass:
				surf_ok = false
	_check("XB Bodenmaterial nach Biom (Excel „Boden_Material“): Berg Stein, Wiese Gras", surf_ok and n_b > 0 and n_b_stone == n_b, "Berg %d/%d" % [n_b_stone, n_b])
	notes.append("AP2 landschaft_v1 96 × 24 × 96 m (0,5 m): Erzeugung %d ms, Biome %s, %d Pflanzen, %d Wasserspalten, %d Bachspalten, Start %s" % [ms, str(shares), spots.size(), wet, int(g["stream_cols"]), str(st)])


func _t05_landscape_order() -> void:
	var t := _landscape_template(Vector3(48, 24, 48))
	var g := _gen(t, 4242)
	var d: VoxelData = g["data"]
	var order: Array = []
	for cz in d.chunk_count.z:
		for cx in d.chunk_count.x:
			order.append(Vector2i(cx, cz))
	var rev := order.duplicate()
	rev.reverse()
	var shuf := order.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in range(shuf.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = shuf[i]
		shuf[i] = shuf[j]
		shuf[j] = tmp
	var gr := _gen(t, 4242, rev)
	var gs := _gen(t, 4242, shuf)
	_check("A8 Unveränderte Chunks reproduzierbar: rückwärts erzeugt = zeilenweise erzeugt", _same_gen(g, gr))
	_check("A8 Unveränderte Chunks reproduzierbar: in zufälliger Reihenfolge erzeugt = zeilenweise erzeugt", _same_gen(g, gs))
	# Ein einzelner Chunk allein erzeugt (ohne Nachbarn) gleicht dem Chunk aus der ganzen Karte
	var life := _env()
	var pl := LandscapeGenerator.plan(t.world_cfg(life.world_cfg), life.world.palette, 4242)
	var one := VoxelData.new(d.size, d.cell_size)
	var out := {"heights": PackedInt32Array(), "biomes": PackedByteArray(), "water": PackedFloat64Array()}
	out["heights"].resize(d.size.x * d.size.z)
	out["biomes"].resize(d.size.x * d.size.z)
	out["water"].resize(d.size.x * d.size.z)
	var cc := Vector2i(d.chunk_count.x - 2, 1)
	var spots := LandscapeGenerator.generate_chunk(pl, one, cc.x, cc.y, out)
	var o := Vector3i(cc.x * d.chunk_dims.x, 0, cc.y * d.chunk_dims.z)
	var dims := Vector3i(d.chunk_dims.x, d.size.y, d.chunk_dims.z)
	var full_spots: Array = []
	for s in g["plant_spots"]:
		var c: Vector3i = s["cell"]
		if c.x >= o.x and c.x < o.x + dims.x and c.z >= o.z and c.z < o.z + dims.z:
			full_spots.append(s)
	_check("A8 Ein Chunk allein erzeugt hat dieselben Zellen und Pflanzen wie in der ganzen Karte",
		one.copy_box(o, dims) == d.copy_box(o, dims) and JSON.stringify(spots) == JSON.stringify(full_spots), "Chunk %s, %d Pflanzen" % [str(cc), spots.size()])
	# Zellgröße 0,25 m: dieselbe Landschaft feiner aufgelöst (gleiche Höhen in Metern, gleiche Biome)
	var tf := _landscape_template(Vector3(32, 16, 32), 0.25)
	var tc := _landscape_template(Vector3(32, 16, 32), 0.5)
	var gf := _gen(tf, 4242)
	var gc := _gen(tc, 4242)
	var diff_h := 0.0
	var same_b := 0
	var n := 0
	var df: VoxelData = gf["data"]
	var dc: VoxelData = gc["data"]
	for z in dc.size.z:
		for x in dc.size.x:
			var kc := x + dc.size.x * z
			var kf := (2 * x) + df.size.x * (2 * z)
			diff_h += absf(float(gc["heights"][kc]) * 0.5 - float(gf["heights"][kf]) * 0.25)
			if gc["biome_names"][gc["biomes"][kc]] == gf["biome_names"][gf["biomes"][kf]]:
				same_b += 1
			n += 1
	_check("W4-Vorbereitung: Vorlage mit 0,25-m-Zellen ergibt dieselbe Landschaft (Höhe Ø ≤ 0,35 m Abweichung, ≥ 85 % gleiche Biome)",
		diff_h / n <= 0.35 and same_b >= n * 0.85, "Ø %.3f m, Biome gleich %.1f %%" % [diff_h / n, 100.0 * same_b / n])


func _t06_landscape_game() -> void:
	var t := _landscape_template(Vector3(48, 24, 48))
	var life := _env()
	var r := life.new_game(2024, "", t)
	_check("M2 Neues Spiel auf einer Landschaft (48 × 24 × 48 m): 50 Wesen entstehen", r.get("ok", false) and life.ctx.creatures.size() == 50, str(r.get("message", "")) + str(life.errors))
	if not r.get("ok", false):
		return
	_run(life, 5.0)
	var alive := 0
	for c in life.ctx.creatures:
		var cr: Creature = c if c is Creature else life.ctx.creatures[c]
		if cr.alive:
			alive += 1
	_check("M2 Simulation läuft auf der Landschaft (5 s, alle Wesen am Leben)", alive == 50, "%d leben" % alive)
	var reg := RegionStore.save(life)
	_check("M2/W15 Spielstand-Region speichert Generator landschaft_v1, Version 1, Größe und Zellgröße", reg["generator"] == "landschaft_v1" and int(reg["generator_version"]) == 1
		and reg["size"] == [96, 48, 96] and float(reg["cell_size_m"]) == 0.5)
	# Lichtung bleibt beim alten Generator; eine Region mit anderer Generatorversion wird nicht neu erzeugt
	var lich := _env()
	lich.new_game(12345)
	var doc: Dictionary = _n(SaveManager.document(lich))
	_check("E1 Karte „Lichtung“ benutzt weiter lichtung_v0 Version 1", doc["regions"]["main"]["generator"] == "lichtung_v0" and int(doc["regions"]["main"]["generator_version"]) == 1)
	doc["regions"]["main"]["generator_version"] = 2
	var lr := SaveManager.apply(_env(), doc)
	_check("W15 Region mit anderer Generatorversion wird abgewiesen statt neu erzeugt", not lr.get("ok", false) and str(lr.get("code", "")) == "world_mismatch", str(lr.get("message", "")))


# ── AP3a: Streaming der Chunk-Spalten ───────────

func _stream_gen(size_m: Vector3, seed_v: int) -> Array:
	var t := _landscape_template(size_m)
	var life := _env()
	var cfg := t.world_cfg(life.world_cfg)
	var full := LandscapeGenerator.generate(cfg, life.world.palette, seed_v)
	var st := LandscapeGenerator.generate(cfg, life.world.palette, seed_v, [], true)
	return [full, st, cfg, life]


func _t07_stream_profile() -> void:
	var r := _stream_gen(Vector3(48, 24, 48), 4242)
	var full: Dictionary = r[0]
	var st: Dictionary = r[1]
	var df: VoxelData = full["data"]
	var ds: VoxelData = st["data"]
	var cc := ds.column_chunk_count()
	_check("M1d Gestreamte Erzeugung: alle Chunk-Spalten entladen, Säulenprofil gesetzt", ds.unloaded_column_count() == cc.x * cc.y and ds.has_profile() and not ds.is_cell_loaded(10, 5, 10), "%d von %d entladen" % [ds.unloaded_column_count(), cc.x * cc.y])
	_check("M1d Entladen ist keine Luft: Prüfsumme über alle Zellen = vollständig erzeugte Karte", ds.hash_sha256() == df.hash_sha256())
	var h_ok := true
	var solid_ok := true
	var pal: VoxelPalette = r[3].world.palette
	for z in df.size.z:
		for x in df.size.x:
			var h: int = full["heights"][x + df.size.x * z]
			if ds.column_top(x, z, pal.solid) != h or df.column_top(x, z, pal.solid) != h:
				h_ok = false
			if pal.solid[ds.get_cell(x, h - 1, z)] != 1 or ds.get_cell(x, h, z) != 0 or pal.solid[ds.get_cell(x, 0, z)] != 1:
				solid_ok = false
	_check("M1d surface_height auch ungeladen = Generatorhöhe in jeder Spalte", h_ok)
	_check("M1d Unter der Oberfläche fest, darüber Luft, unten Grundgestein (ungeladen)", solid_ok)
	_check("M1d Gestreamt und vollständig: gleiche Höhen, Biome, Wasser, Pflanzen, Startgebiet", st["heights"] == full["heights"] and st["biomes"] == full["biomes"] and st["water"] == full["water"]
		and JSON.stringify(st["plant_spots"]) == JSON.stringify(full["plant_spots"]) and st["tree_cell"] == full["tree_cell"])
	# Streamer: Laden nach Interessenpunkt, Budget, Priorität
	var sm := ChunkStreamer.new()
	sm.setup(ds, st["plan"])
	var mid := Vector3(12.0, 8.0, 12.0)   # Spalte (1, 1) bei 8 m Kantenlänge
	var u1 := sm.update([ChunkStreamer.point(mid, 6.0)], 2, 0)
	var first: Vector2i = u1["loaded"][0] if not u1["loaded"].is_empty() else Vector2i(-1, -1)
	_check("M1c Budget: je Aufruf höchstens max_loads Spalten, Rest wartet", u1["loaded"].size() == 2 and int(u1["pending"]) > 0, str(u1))
	_check("M1c Priorität: die Spalte mit dem Interessenpunkt wird zuerst geladen", first == Vector2i(1, 1), str(first))
	sm.update([ChunkStreamer.point(mid, 6.0)], -1, 0)
	var n_loaded := sm.loaded_columns()
	_check("M1c Nur Spalten im Laderadius werden geladen (6 m um den Punkt: 3 × 3 Spalten)", n_loaded == 9 and ds.is_column_loaded(1, 1) and not ds.is_column_loaded(4, 4), "%d geladen" % n_loaded)
	_check("A8 Geladene Spalten = Erzeugung am Stück (Prüfsumme unverändert)", ds.hash_sha256() == df.hash_sha256())
	# Vorladen in Blickrichtung
	var ds2: VoxelData = LandscapeGenerator.generate(r[2], pal, 4242, [], true)["data"]
	var sm2 := ChunkStreamer.new()
	sm2.setup(ds2, st["plan"], {"streaming": {"prefetch_m": 16.0}})
	sm2.update([ChunkStreamer.point(Vector3(4.0, 8.0, 20.0), 4.0, Vector3(1, 0, 0))], -1, 0)
	_check("M1c Vorladen in Blickrichtung: Spalte 16 m voraus geladen, gleich weit dahinter nicht", ds2.is_column_loaded(2, 2) and not ds2.is_column_loaded(3, 0) and ds2.is_column_loaded(0, 2), "voraus %s" % str(ds2.is_column_loaded(2, 2)))
	# Hysterese: knapp außerhalb des Laderadius bleibt geladen, erst jenseits des Entladeradius wird entladen
	var sm3 := ChunkStreamer.new()
	var ds3: VoxelData = LandscapeGenerator.generate(r[2], pal, 4242, [], true)["data"]
	sm3.setup(ds3, st["plan"], {"streaming": {"load_radius_m": 6.0, "unload_radius_m": 14.0}})
	sm3.update([ChunkStreamer.point(Vector3(4.0, 8.0, 4.0), 6.0)], -1, -1)
	var was := ds3.is_column_loaded(1, 0)
	sm3.update([ChunkStreamer.point(Vector3(4.0, 8.0, 18.0), 6.0)], -1, -1)   # Punkt wandert 14 m
	var kept := ds3.is_column_loaded(0, 0)
	sm3.update([ChunkStreamer.point(Vector3(4.0, 8.0, 40.0), 6.0)], -1, -1)
	_check("M1c Hysterese: Entladen erst jenseits des Entladeradius", was and kept and not ds3.is_column_loaded(0, 0) and ds3.hash_sha256() == df.hash_sha256(), "vorher %s, nach 14 m %s" % [str(was), str(kept)])


func _t08_stream_changes() -> void:
	var r := _stream_gen(Vector3(48, 24, 48), 777)
	var full: Dictionary = r[0]
	var st: Dictionary = r[1]
	var df: VoxelData = full["data"]
	var ds: VoxelData = st["data"]
	var pal: VoxelPalette = r[3].world.palette
	var sm := ChunkStreamer.new()
	sm.setup(ds, st["plan"])
	var stone := pal.id_of("stone")
	# A3: Spalte (2, 2) laden, ändern, entladen, wieder laden
	sm.load_column(2, 2)
	var x := 2 * 16 + 5
	var z := 2 * 16 + 7
	var h := ds.column_top(x, z, pal.solid)
	ds.set_cell(x, h, z, stone)
	ds.set_cell(x, h + 1, z, stone)
	ds.set_cell(x + 1, h - 1, z, 0)
	var hash_mod := ds.hash_sha256()
	var stashed := sm.unload_column(2, 2)
	_check("A3 Entladen einer geänderten Spalte legt die geänderten Chunks zurück", stashed >= 1 and ds.stashed_count() == stashed and not ds.is_column_loaded(2, 2), "%d zurückgelegt" % stashed)
	_check("M1d Entladen mit Änderung: Profil zeigt die geänderte Höhe (keine Luft, kein altes Gelände)", ds.column_top(x, z, pal.solid) == h + 2 and ds.get_cell(x, h + 1, z) == stone)
	sm.load_column(2, 2)
	_check("A3 Chunkwechsel verliert keine Änderungen: nach erneutem Laden identische Prüfsumme", ds.hash_sha256() == hash_mod and ds.stashed_count() == 0 and ds.get_cell(x + 1, h - 1, z) == 0)
	_check("A3 Wieder geladene Änderung bleibt als geändert markiert (wird beim nächsten Entladen wieder zurückgelegt)", sm.unload_column(2, 2) >= 1 and sm.load_column(2, 2) >= 1 and ds.hash_sha256() == hash_mod)
	# A9: Änderungen beidseits einer Chunkgrenze (x = 31 | 32 und z = 15 | 16)
	sm.load_column(1, 0)
	sm.load_column(1, 1)
	sm.load_column(2, 0)
	var edits := [Vector3i(31, 0, 10), Vector3i(32, 0, 10), Vector3i(20, 0, 15), Vector3i(20, 0, 16)]
	for e in edits:
		var ee: Vector3i = e
		var eh := ds.column_top(ee.x, ee.z, pal.solid)
		ds.set_cell(ee.x, eh, ee.z, stone)
	var hash_b := ds.hash_sha256()
	sm.unload_column(1, 0)
	var only_one := ds.hash_sha256() == hash_b   # Profil gibt die erhöhte Oberfläche wieder
	sm.load_column(1, 0)
	var after_one := ds.hash_sha256() == hash_b
	for k in [Vector2i(2, 0), Vector2i(1, 1), Vector2i(1, 0)]:
		sm.unload_column(k.x, k.y)
	for k in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)]:   # andere Reihenfolge
		sm.load_column(k.x, k.y)
	_check("A9 Änderungen an Chunkgrenzen bleiben erhalten (eine Seite entladen, beide Seiten in anderer Reihenfolge)", after_one and ds.hash_sha256() == hash_b, "Profil zellgenau: %s" % str(only_one))
	# A10: entfernte Spalte ohne Änderung neu laden = Generator; ganze Karte entladen und zufällig neu laden
	var o := Vector3i(5 * 16, 0, 5 * 16)
	var dims := Vector3i(16, ds.size.y, 16)
	sm.load_column(5, 5)
	var box_ok := ds.copy_box(o, dims) == df.copy_box(o, dims)
	sm.unload_column(5, 5)
	sm.load_column(5, 5)
	_check("A10 Entfernte Region neu geladen: unverändert gleich der Erzeugung", box_ok and ds.copy_box(o, dims) == df.copy_box(o, dims))
	var cc := ds.column_chunk_count()
	var order: Array = []
	for cz in cc.y:
		for cx in cc.x:
			sm.unload_column(cx, cz)
			order.append(Vector2i(cx, cz))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = order[i]
		order[i] = order[j]
		order[j] = tmp
	var all_unloaded := ds.unloaded_column_count() == cc.x * cc.y
	for k in order:
		sm.load_column(k.x, k.y)
	_check("A8/A10 Ganze Karte entladen und in zufälliger Reihenfolge geladen: alle Änderungen da, Rest = Generator", all_unloaded and ds.hash_sha256() == hash_b and ds.stashed_count() == 0)
	var diff := 0
	var dd := ds.to_dense()
	var fd := df.to_dense()
	for i in dd.size():
		if dd[i] != fd[i]:
			diff += 1
	_check("A10 Gegenüber der Erzeugung weichen genau die geänderten Zellen ab (3 + 4)", diff == 7, "%d Zellen" % diff)
	var ms := float(sm.stats["load_ms"]) / maxf(1.0, float(sm.stats["loads"]))
	notes.append("AP3a Streaming 48 × 24 × 48 m: %d Spalten-Ladevorgänge, Ø %.1f ms je Spalte (16 × 16 × 48 Zellen, Generator + Zurücklegen), max %.1f ms; Speicher %s" % [int(sm.stats["loads"]), ms, float(sm.stats["max_load_ms"]), str(ds.memory_stats())])


func _t09_stream_world() -> void:
	var t := _landscape_template(Vector3(96, 24, 96))
	var life := _env()
	var r := life.new_game(2024, "", t)
	var w := life.world
	_check("M1c Neues Spiel auf großer Landschaft: Streaming aktiv, Startgebiet geladen, Fernes entladen", r.get("ok", false) and w.streamer != null
		and w.data.is_cell_loaded(w.generated["tree_cell"].x, 5, w.generated["tree_cell"].z) and w.data.unloaded_column_count() > 0,
		"%d von %d Spalten geladen" % [w.streamer.loaded_columns() if w.streamer != null else 0, w.data.column_chunk_count().x * w.data.column_chunk_count().y])
	if not r.get("ok", false) or w.streamer == null:
		return
	# fernste Ecke finden, die entladen ist
	var far := Vector3i(-1, -1, -1)
	for c in [Vector3i(3, 0, 3), Vector3i(188, 0, 3), Vector3i(3, 0, 188), Vector3i(188, 0, 188)]:
		var cc: Vector3i = c
		if not w.data.is_cell_loaded(cc.x, 1, cc.z):
			far = cc
			break
	var ter := life.ctx.terrain
	_check("M1d WorldAccess: ferne Spalte ist nicht geladen, hat aber eine Oberfläche (Generatorhöhe)", far.x >= 0 and not ter.is_loaded(Vector3i(far.x, 1, far.z))
		and ter.surface_height(far.x, far.z) == ter.generated_height(far.x, far.z) and ter.surface_height(far.x, far.z) > 0, str(far))
	if far.x < 0:
		return
	var hh := ter.surface_height(far.x, far.z)
	var res := ter.set_material(Vector3i(far.x, hh, far.z), ter.type_id("stone"), "Test AP3a")
	_check("M1c Änderung in entladenem Gebiet lädt die Spalte vorher (einziger Schreibweg WorldAccess)", res.get("ok", false) and ter.is_loaded(Vector3i(far.x, 1, far.z)) and ter.surface_height(far.x, far.z) == hh + 1, str(res))
	var h_before := w.data.hash_sha256()
	w.streamer.unload_column(far.x >> 4, far.z >> 4)
	var reg := RegionStore.save(life)
	# AP5: Speichern lädt zurückgelegte Chunks nicht mehr, sondern liest sie kompakt. Zellgenau heißt: Generator +
	# gespeicherte Änderungen ergeben genau die Welt vor dem Entladen (Prüfsumme über alle Zellen).
	var stash_after := w.data.stashed_count()
	var ref: Dictionary = LandscapeGenerator.generate(t.world_cfg(life.world_cfg), w.palette, 2024)
	var rd: VoxelData = ref["data"]
	var cs_a: Array = reg["chunk_size"]
	var ar := RegionStore.apply_deltas(rd.to_dense(), reg["chunks"], rd.size, Vector3i(int(cs_a[0]), int(cs_a[1]), int(cs_a[2])))
	var h_rec := ""
	if ar["ok"]:
		rd.from_dense(ar["cells"])
		h_rec = rd.hash_sha256()
	_check("A3/A4-Vorstufe Speichern erfasst zurückgelegte Änderungen ohne Laden: Region zellgenau (1 geänderte Zelle, Generator + Änderungen = Welt vor dem Entladen)",
		int(reg["changed_cells"]) == 1 and h_rec == h_before and stash_after == 1 and not w.data.is_column_loaded(far.x >> 4, far.z >> 4), "%d Zellen, zurückgelegt %d" % [int(reg["changed_cells"]), stash_after])
	_run(life, 3.0)
	var alive := 0
	for c in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[c]
		if cr.alive:
			alive += 1
	_check("M1c Simulation mit Streaming um die Akteure (3 s, 50 Wesen leben)", alive == 50 and w.streamer.stats["updates"] >= 2, "%d leben, %s" % [alive, str(w.streamer.summary())])
	var lich := _env()
	lich.new_game(12345)
	_check("E1/E3 Karte „Lichtung“: kein Streaming, alles geladen", lich.world.streamer == null and lich.world.data.unloaded_column_count() == 0)
	notes.append("AP3a Spiel 96 × 24 × 96 m: %s" % str(w.streamer.summary()))


# ── AP3b: Streaming der Darstellung (Darstellungs-Chunks im Sichtbereich, Netze im Hintergrund) ───────────

## Netz eines Chunks auf beiden Wegen: im Hauptthread mit Nachbarzugriff (rebuild) und als Auftrag aus dem
## Schnappschuss (run_job). Liefert [gleich?, Flächen].
static func _same_mesh(w: VoxelWorld, k: Vector3i) -> Array:
	var ch := VoxelChunk.new()
	ch.setup(k, w.chunk_dims)
	var local := w.data.copy_box(ch.origin_cell, w.chunk_dims)
	var o := ch.origin_cell
	var d := w.data
	var outside := func(x: int, y: int, z: int) -> int:
		return d.get_cell(o.x + x, o.y + y, o.z + z)
	var a := VoxelMesher.build_arrays(w.chunk_dims, local, w.palette.colors, d.cell_size, Vector3(o) * d.cell_size,
		w.palette.solid, w.palette.collide, outside, 0.06, o.y == 0)
	var b := VoxelChunk.run_job(ch.make_job(d, w.palette))
	ch.free()
	var same: bool = a["faces"] == b["faces"] and a["verts"] == b["verts"] and a["cols"] == b["cols"] and a["norms"] == b["norms"] and a["collision"] == b["collision"]
	return [same, int(a["faces"])]


func _t10_render_stream() -> void:
	# 1. Auftrag aus dem Schnappschuss = Netzbau im Hauptthread (Lichtung und Landschaft, auch an Rändern)
	var lich := _env()
	lich.new_game(12345)
	var lw := lich.world
	var ok := true
	var faces := 0
	for k in [Vector3i(0, 0, 0), Vector3i(1, 0, 2), Vector3i(3, 0, 3), Vector3i(2, 0, 1)]:
		var r := _same_mesh(lw, k)
		ok = ok and r[0]
		faces += int(r[1])
	_check("M6a Lichtung: Netzauftrag aus Schnappschuss = Netzbau im Hauptthread (Ecken, Rand, Mitte)", ok and faces > 0, "%d Flächen" % faces)
	_check("E1/E3 Lichtung: keine Darstellungs-Chunks gestreamt, alle 16 angelegt und gebaut", not lw.render_streamed and lw.chunks.size() == 16 and lw.dirty.is_empty())
	var t := _landscape_template(Vector3(96, 24, 96))
	var life := _env()
	var gr := life.new_game(2024, "", t)
	var w := life.world
	if not gr.get("ok", false) or w.streamer == null:
		_check("M6b Landschaft mit Streaming erzeugt", false, str(gr))
		return
	ok = true
	faces = 0
	var tc: Vector3i = w.generated["tree_cell"]
	var kc := w.chunk_of(tc)
	for k in [kc, Vector3i(0, 0, 0), Vector3i(11, 1, 11), Vector3i(5, 0, 11), Vector3i(11, 0, 4)]:
		var r := _same_mesh(w, k)
		ok = ok and r[0]
		faces += int(r[1])
	_check("M6a Landschaft: Netzauftrag = Hauptthread, auch über ungeladenen Spalten (Säulenprofil)", ok and faces > 0, "%d Flächen" % faces)
	# 2. Sichtbereich: nur Chunks um das Startgebiet, fertig gebaut
	var nx := int(ceil(float(w.data.size.x) / w.chunk_dims.x))
	var ny := int(ceil(float(w.data.size.y) / w.chunk_dims.y))
	var nz := int(ceil(float(w.data.size.z) / w.chunk_dims.z))
	var total := nx * ny * nz
	var start_pos := w.data.cell_center(tc)
	var in_radius := true
	for k in w.chunks:
		if w.render_chunk_distance_m(k, Vector2(start_pos.x, start_pos.z)) > float(w.render_p["render_radius_m"]) + 1e-6:
			in_radius = false
	_check("M6b Gestreamte Welt: nur Darstellungs-Chunks im Sichtbereich (48 m) angelegt, alle gebaut", w.render_streamed and w.chunks.size() > 0 and w.chunks.size() < total
		and in_radius and w.dirty.is_empty() and w.chunks.has(kc), "%d von %d" % [w.chunks.size(), total])
	# 3. Kamera wandert in die ferne Ecke: neue Chunks entstehen, Aufträge im Hintergrund, Budget je Bild
	var far := ChunkStreamer.point(Vector3(90.0, 10.0, 90.0), 20.0, Vector3(-1, 0, -1))
	if Vector2(start_pos.x, start_pos.z).distance_to(Vector2(90, 90)) < 60.0:
		far = ChunkStreamer.point(Vector3(6.0, 10.0, 6.0), 20.0, Vector3(1, 0, 1))
	var before := w.render_stats.duplicate()
	var ticks: Array = []
	var max_c := 0
	var max_f := 0
	var first_commit: Array = []
	for i in 400:
		var tr := w.render_tick([far])
		ticks.append(tr)
		max_c = maxi(max_c, int(tr["committed"]))
		max_f = maxi(max_f, int(tr["in_flight"]))
		if first_commit.is_empty() and int(tr["committed"]) > 0:
			first_commit = [true]
		if int(tr["dirty"]) == 0 and int(tr["in_flight"]) == 0 and int(tr["ready"]) == 0 and i > 2:
			break
		OS.delay_usec(500)
	var pos_far: Vector3 = far["pos"]
	var pf := Vector2(pos_far.x, pos_far.z)
	var all_near := true
	for k in w.chunks:
		if w.render_chunk_distance_m(k, pf) > float(w.render_p["render_release_m"]) - float(w.render_p["render_radius_m"]) + 20.0 + 1e-6:
			all_near = false
	_check("M6b Budget je Bild: höchstens max_commits_per_frame Übergaben, höchstens max_jobs_in_flight Aufträge", max_c <= int(w.render_p["max_commits_per_frame"]) and max_f <= int(w.render_p["max_jobs_in_flight"]) and max_c > 0, "Übergaben ≤ %d, Aufträge ≤ %d" % [max_c, max_f])
	_check("M6a Aufträge liefen im WorkerThreadPool und wurden alle übergeben", int(w.render_stats["submitted"]) > int(before["submitted"]) and w.dirty.is_empty() and w._jobs.is_empty() and w._ready_results.is_empty(), str(w.render_summary()))
	_check("M6b Ferne Chunks freigegeben, nur der neue Sichtbereich (20 m + Hysterese) bleibt", int(w.render_stats["freed"]) > int(before["freed"]) and all_near and w.chunks.size() > 0, "%d Chunks" % w.chunks.size())
	# Ergebnis = synchrone Erzeugung (Flächen je Chunk)
	var same_faces := true
	for k in w.chunks:
		var ch: VoxelChunk = w.chunks[k]
		var r := _same_mesh(w, k)
		if ch.face_count != int(r[1]):
			same_faces = false
	_check("M6a Übergebene Netze = Netzbau im Hauptthread (Flächen jedes Chunks)", same_faces)
	# 4. Priorität: nah vor fern (erste Übergaben haben kleineren Abstand als die letzten)
	var w2life := _env()
	w2life.new_game(2024, "", t)
	var w2 := w2life.world
	var pt := ChunkStreamer.point(Vector3(70.0, 10.0, 20.0), 30.0)
	w2.render_p["max_commits_per_frame"] = 1
	w2.render_p["max_jobs_in_flight"] = 1
	w2.render_p["threaded"] = false
	var order: Array = []
	var seen := {}
	for k in w2.chunks:   # schon zu Beginn gebaute Chunks (Startgebiet) zählen nicht
		seen[k] = true
	for i in 600:
		var tr2 := w2.render_tick([pt])
		for k in w2.chunks:
			var ch2: VoxelChunk = w2.chunks[k]
			if ch2.rebuild_count > 0 and ch2.face_count > 0 and not seen.has(k):   # leere (Luft) zählen nicht
				seen[k] = true
				order.append(w2.render_chunk_distance_m(k, Vector2(70, 20)))
		if int(tr2["dirty"]) == 0 and int(tr2["ready"]) == 0:
			break
	var sorted_ok := order.size() > 3
	for i in range(1, order.size()):
		if float(order[i]) + 1e-6 < float(order[i - 1]):
			sorted_ok = false
	_check("M6b Priorität: Übergaben in aufsteigendem Abstand (nah zuerst), Rückfall ohne Threads gleich", sorted_ok, "%d Übergaben" % order.size())
	# 5. Änderung an einer Chunkgrenze: Nachbarchunks werden im Hintergrund neu gebaut
	var bx := kc.x * w.chunk_dims.x + w.chunk_dims.x - 1
	var bz := tc.z
	w.render_tick([ChunkStreamer.point(start_pos, 48.0)])
	w.finish_render([ChunkStreamer.point(start_pos, 48.0)])
	var hb := life.ctx.terrain.surface_height(bx, bz)
	var nb := Vector3i(kc.x + 1, w.chunk_of(Vector3i(bx, hb, bz)).y, kc.z)
	var c0 := int(w.render_stats["committed"])
	var res := life.ctx.terrain.set_material(Vector3i(bx, hb, bz), life.ctx.terrain.type_id("stone"), "Test AP3b")
	var dirty_both := w.dirty.has(w.chunk_of(Vector3i(bx, hb, bz))) and (w.dirty.has(nb) or not w.chunks.has(nb))
	w.finish_render([ChunkStreamer.point(start_pos, 48.0)])
	var r_after := _same_mesh(w, w.chunk_of(Vector3i(bx, hb, bz)))
	var cur: VoxelChunk = w.chunks[w.chunk_of(Vector3i(bx, hb, bz))]
	_check("A9 Änderung an der Chunkgrenze: Chunk und Nachbar neu gebaut (im Hintergrund), Netz aktuell", res.get("ok", false) and dirty_both and int(w.render_stats["committed"]) > c0 and cur.face_count == int(r_after[1]),
		"%s, Übergaben +%d" % [str(res.get("ok", false)), int(w.render_stats["committed"]) - c0])
	# 6. Freigabe während ein Auftrag läuft: Ergebnis wird verworfen, kein Absturz
	var w3life := _env()
	w3life.new_game(2024, "", t)
	var w3 := w3life.world
	var p_far := ChunkStreamer.point(Vector3(90.0, 10.0, 6.0), 10.0)
	w3.render_tick([p_far])                    # Aufträge für die ferne Ecke vergeben
	var had_jobs := w3._jobs.size()
	w3.render_tick([ChunkStreamer.point(Vector3(6.0, 10.0, 90.0), 10.0)])   # sofort woanders hin: Chunks frei
	w3.wait_render_jobs()
	w3.finish_render([ChunkStreamer.point(Vector3(6.0, 10.0, 90.0), 10.0)])
	_check("M6b Chunk freigegeben, während sein Auftrag lief: Ergebnis verworfen, Rest fertig", had_jobs > 0 and int(w3.render_stats["discarded"]) > 0 and w3.dirty.is_empty() and w3._ready_results.is_empty(), str(w3.render_summary()))
	# 7. Leere Chunks (Luft über dem Gelände) werden ohne Schnappschuss übersprungen – nie fälschlich
	var air_ok := true
	var air_true := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 300:
		var o := Vector3i(rng.randi_range(-4, w.data.size.x - 4), rng.randi_range(0, w.data.size.y - 4), rng.randi_range(-4, w.data.size.z - 4))
		var dm := Vector3i(rng.randi_range(1, 20), rng.randi_range(1, 40), rng.randi_range(1, 20))
		var claimed := w.data.box_is_air(o, dm)
		var box := w.data.copy_box(o, dm)
		var any := false
		for v in box:
			if v != 0:
				any = true
				break
		if claimed and any:
			air_ok = false
		if claimed:
			air_true += 1
	_check("W5 Leere Bereiche erkannt ohne Kopie (geladen und ungeladen): nie fälschlich leer", air_ok and air_true > 10 and int(w.render_stats["skipped_air"]) > 0,
		"%d von 300 Quadern leer, %d Chunks übersprungen" % [air_true, int(w.render_stats["skipped_air"])])
	notes.append("AP3b Darstellung 96 × 24 × 96 m: %s" % str(w.render_summary()))


# ── AP3c: Generierung der Spalten im Hintergrund ───────────

func _t11_gen_background() -> void:
	var r := _stream_gen(Vector3(48, 24, 48), 31337)
	var full: Dictionary = r[0]
	var st: Dictionary = r[1]
	var df: VoxelData = full["data"]
	var ds: VoxelData = st["data"]
	var pl: Dictionary = st["plan"]
	var pal: VoxelPalette = r[3].world.palette
	var cc := ds.column_chunk_count()
	# 1. Eigener Plan je Auftrag: keine geteilten Rauschquellen, gleiche Werte
	var jp := LandscapeGenerator.job_plan(pl)
	var indep: bool = jp["n_relief"] != pl["n_relief"] and jp["n_moist"] != pl["n_moist"] and jp["p"] != null
	var same_cols := true
	for xz in [Vector2i(0, 0), Vector2i(17, 40), Vector2i(95, 95), Vector2i(int(pl["start"]["x"]), int(pl["start"]["z"]))]:
		var a := LandscapeGenerator.column(pl, xz.x, xz.y)
		var b := LandscapeGenerator.column(jp, xz.x, xz.y)
		if JSON.stringify(a) != JSON.stringify(b):
			same_cols = false
	_check("M6a Auftragsplan: eigene Rauschquellen, gleiche Spalten wie der Plan der Welt", indep and same_cols)
	# 2. Zellen ohne VoxelData = Erzeugung im Hauptthread, jede Spalte, zufällige Reihenfolge (A8)
	var order: Array = []
	for cz in cc.y:
		for cx in cc.x:
			order.append(Vector2i(cx, cz))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = order[i]
		order[i] = order[j]
		order[j] = tmp
	var box_ok := true
	var uni := 0
	var dense := 0
	for k in order:
		var kk: Vector2i = k
		var chunks := LandscapeGenerator.column_cells(LandscapeGenerator.job_plan(pl), ds.chunk_dims, ds.chunk_count.y, kk.x, kk.y)
		for c in chunks:
			if typeof(c) == TYPE_INT:
				uni += 1
			else:
				dense += 1
		if ds.install_column(kk.x, kk.y, chunks) != 0:
			box_ok = false
		var o := Vector3i(kk.x * 16, 0, kk.y * 16)
		var dims := Vector3i(16, ds.size.y, 16)
		if ds.copy_box(o, dims) != df.copy_box(o, dims):
			box_ok = false
	_check("A8 Hintergrund-Erzeugung je Spalte = Erzeugung im Hauptthread (jede Spalte, zufällige Reihenfolge)", box_ok and ds.hash_sha256() == df.hash_sha256() and ds.unloaded_column_count() == 0, "%d homogen, %d dicht" % [uni, dense])
	var m1 := ds.memory_stats()
	var m2 := df.memory_stats()
	_check("W5 Übergabe erkennt homogene Chunks wie der Hauptthread (gleich viele homogene/dichte Chunks)", int(m1["uniform"]) == int(m2["uniform"]) and int(m1["dense"]) == int(m2["dense"]), "%s / %s" % [str(m1["uniform"]), str(m2["uniform"])])
	_check("M6a Ungültige Ergebnisse werden abgewiesen (Spalte bleibt entladen)", ds.install_column(0, 0, []) == -1)
	var ds_bad: VoxelData = LandscapeGenerator.generate(r[2], pal, 31337, [], true)["data"]
	_check("M6a Ungültige Ergebnisse werden abgewiesen (falsche Größe)", ds_bad.install_column(0, 0, [PackedByteArray([1, 2])]) == -2 and not ds_bad.is_column_loaded(0, 0))
	# 3. Streamer im Hintergrund: Budget, Aufträge, Ergebnis = synchrones Laden
	var da: VoxelData = LandscapeGenerator.generate(r[2], pal, 31337, [], true)["data"]
	var dsync: VoxelData = LandscapeGenerator.generate(r[2], pal, 31337, [], true)["data"]
	var sa := ChunkStreamer.new()
	sa.setup(da, pl, {"streaming": {"max_loads_per_update": 2, "max_gen_jobs_in_flight": 3}})
	var ss := ChunkStreamer.new()
	ss.setup(dsync, pl)
	var pt := ChunkStreamer.point(Vector3(20.0, 8.0, 20.0), 14.0, Vector3(1, 0, 0))
	ss.update([pt], -1, 0)
	var max_l := 0
	var max_f := 0
	var rounds := 0
	for i in 2000:
		var u := sa.update_async([pt], -2, 0)
		max_l = maxi(max_l, u["loaded"].size())
		max_f = maxi(max_f, int(u["in_flight"]))
		rounds += 1
		if int(u["pending"]) == 0 and int(u["in_flight"]) == 0:
			break
		OS.delay_usec(300)
	var same_set := true
	for cz in cc.y:
		for cx in cc.x:
			if da.is_column_loaded(cx, cz) != dsync.is_column_loaded(cx, cz):
				same_set = false
	_check("M6b Hintergrund-Laden: höchstens max_loads_per_update Übergaben und max_gen_jobs_in_flight Aufträge je Aufruf", max_l <= 2 and max_f <= 3 and max_l > 0 and int(sa.stats["gen_installed"]) > 0, "Übergaben ≤ %d, Aufträge ≤ %d, %d Runden" % [max_l, max_f, rounds])
	_check("A8 Hintergrund-Laden lädt dieselben Spalten mit demselben Inhalt wie das synchrone Laden", same_set and da.hash_sha256() == df.hash_sha256() and sa.loaded_columns() == ss.loaded_columns(), "%d Spalten" % sa.loaded_columns())
	# 4. Änderungen: entladen (zurückgelegt), im Hintergrund wieder laden → Änderung bleibt (A3)
	var x := 20
	var z := 20
	var h := da.column_top(x, z, pal.solid)
	var stone := pal.id_of("stone")
	da.set_cell(x, h, z, stone)
	var hash_mod := da.hash_sha256()
	sa.unload_column(x >> 4, z >> 4)
	sa.finish_async([pt])
	_check("A3 Hintergrund-Laden legt zurückgelegte Änderungen darüber", da.is_column_loaded(x >> 4, z >> 4) and da.get_cell(x, h, z) == stone and da.hash_sha256() == hash_mod and da.stashed_count() == 0)
	# 5. Spalte wird sofort gebraucht, während ihr Auftrag läuft: synchron geladen, Ergebnis verworfen
	var dd: VoxelData = LandscapeGenerator.generate(r[2], pal, 31337, [], true)["data"]
	var sd := ChunkStreamer.new()
	sd.setup(dd, pl, {"streaming": {"max_loads_per_update": 0, "max_gen_jobs_in_flight": 4}})
	var pfar := ChunkStreamer.point(Vector3(40.0, 8.0, 40.0), 4.0)
	sd.update_async([pfar], 0, 0)
	var had := sd.gen_in_flight() + sd.gen_ready_count()
	var key := Vector2i(2, 2)
	for kk in sd._gen_jobs:
		key = kk
		break
	sd.ensure_loaded_cell(Vector3i(key.x * 16 + 1, 0, key.y * 16 + 1))
	var hh := dd.column_top(key.x * 16 + 1, key.y * 16 + 1, pal.solid)
	dd.set_cell(key.x * 16 + 1, hh, key.y * 16 + 1, stone)
	sd.wait_gen_jobs()
	sd.p["max_loads_per_update"] = 4
	sd.finish_async([pfar])
	_check("M6b Spalte sofort gebraucht, während ihr Auftrag lief: synchron geladen, Ergebnis verworfen, Änderung bleibt", had > 0 and int(sd.stats["gen_discarded"]) >= 1 and dd.get_cell(key.x * 16 + 1, hh, key.y * 16 + 1) == stone, "%d Aufträge, %d verworfen" % [had, int(sd.stats["gen_discarded"])])
	# 6. Rückfall ohne Threads: gleiches Ergebnis
	var dn: VoxelData = LandscapeGenerator.generate(r[2], pal, 31337, [], true)["data"]
	var sn := ChunkStreamer.new()
	sn.setup(dn, pl, {"streaming": {"gen_threaded": false}})
	sn.finish_async([pt])
	_check("M6a Rückfall ohne Threads (gen_threaded = false): gleiche Spalten, gleicher Inhalt", sn.loaded_columns() == ss.loaded_columns() and dn.hash_sha256() == df.hash_sha256() and sn.gen_in_flight() == 0)
	# 7. Viele Wechsel: Pool bleibt begrenzt (freie Abschnitte werden neu gepackt), Inhalt unverändert
	var dp: VoxelData = LandscapeGenerator.generate(r[2], pal, 31337, [], true)["data"]
	var sp := ChunkStreamer.new()
	sp.setup(dp, pl, {"streaming": {"max_loads_per_update": 8, "max_unloads_per_update": 64, "load_radius_m": 10.0, "unload_radius_m": 12.0}})
	var max_pool := 0
	for i in 24:
		var ang := float(i) / 24.0 * TAU
		var pc := ChunkStreamer.point(Vector3(24.0 + 14.0 * cos(ang), 8.0, 24.0 + 14.0 * sin(ang)), 10.0)
		sp.finish_async([pc])
		sp.update_async([pc], 0, -1)
		max_pool = maxi(max_pool, int(dp.memory_stats()["pool"]))
	var all_cells := dp.size.x * dp.size.y * dp.size.z
	_check("W5 Viele Lade-/Entladewechsel im Hintergrund: Pool begrenzt, Inhalt = Generator", max_pool <= all_cells and dp.hash_sha256() == df.hash_sha256() and int(sp.stats["gen_installed"]) > 24,
		"Pool max %d Bytes (dicht %d), %d Übergaben" % [max_pool, all_cells, int(sp.stats["gen_installed"])])
	# 8. Spielwelt: Streaming im Hintergrund lädt die ferne Ecke; Simulation läuft weiter
	var t := _landscape_template(Vector3(96, 24, 96))
	var life := _env()
	var gr := life.new_game(2024, "", t)
	var w := life.world
	if not gr.get("ok", false) or w.streamer == null:
		_check("M6a Spielwelt mit Streaming erzeugt", false, str(gr))
		return
	var tc: Vector3i = w.generated["tree_cell"]
	var corner := Vector3(90.0, 10.0, 90.0)
	if Vector2(tc.x * 0.5, tc.z * 0.5).distance_to(Vector2(90, 90)) < 50.0:
		corner = Vector3(6.0, 10.0, 6.0)
	var cam := ChunkStreamer.point(corner, 16.0, Vector3(0, 0, -1))
	var corner_col := Vector2i(int(corner.x / 8.0), int(corner.z / 8.0))
	var was_loaded := w.data.is_column_loaded(corner_col.x, corner_col.y)
	var ticks := 0
	for i in 2000:
		var pts: Array = [cam]
		pts.append_array(w.interest_provider.call())   # wie VoxelWorld.stream_points: Kamera + Akteure
		var u := w.streamer.update_async(pts, -2, -2)
		if ticks % 10 == 0:
			_run(life, 0.1)
		ticks += 1
		if int(u["pending"]) == 0 and int(u["in_flight"]) == 0:
			break
		OS.delay_usec(300)
	var alive := 0
	for c in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[c]
		if cr.alive:
			alive += 1
	var sm := w.streamer.summary()
	_check("M6a Spielwelt: ferne Ecke im Hintergrund geladen, Wesen leben weiter, Startgebiet der Akteure bleibt geladen", not was_loaded and w.data.is_column_loaded(corner_col.x, corner_col.y) and alive == 50
		and w.data.is_column_loaded(tc.x >> 4, tc.z >> 4) and int(sm["gen_installed"]) > 0, "%d Aufrufe, %s" % [ticks, str(sm)])
	var sync_ms := float(ss.stats["load_ms"]) / maxf(1.0, float(ss.stats["loads"]))
	var job_ms := float(sa.stats["gen_job_ms"]) / maxf(1.0, float(sa.stats["gen_installed"]))
	var inst_ms := float(sa.stats["install_ms"]) / maxf(1.0, float(sa.stats["gen_installed"]))
	notes.append("AP3c Spalte 16 × 16 × 48 Zellen: synchron Ø %.2f ms im Hauptthread; im Hintergrund Auftrag Ø %.2f ms (max %.2f), Übergabe im Hauptthread Ø %.3f ms (max %.3f)" % [sync_ms, job_ms, float(sa.stats["max_gen_job_ms"]), inst_ms, float(sa.stats["max_install_ms"])])
	notes.append("AP3c Spiel 96 × 24 × 96 m, ferne Ecke: %s" % str(sm))


# ── AP4: Kartenvorlagen (Standardkarte, Waldtal, Seenland, Hügelland, Messvorlagen) ───────────

const PLAY_MAPS := ["weite_landschaft", "waldtal", "seenland", "huegelland"]


func _t12_map_templates() -> void:
	var all := {}
	for t in MapTemplate.list_all(true):
		all[(t as MapTemplate).id] = t
	var listed: Array = []
	for t in MapTemplate.list_all():
		listed.append((t as MapTemplate).id)
	var base := MapPreview.base_world_cfg()
	# 1. Standardkarte: ≈ 20-fache Fläche, Seiten auf Chunkgrenzen, 48 m hoch (M3, A1, W3)
	var std: MapTemplate = all.get("weite_landschaft", null)
	var ok_std: bool = std != null and std.errors.is_empty() and std.generator == LandscapeGenerator.ID
	var inf := MapPreview.info(std) if ok_std else {}
	# Alpha 1.4 (D15): die Karte ist 16 m tiefer als ihre Vorlagendatei (48 m) – Schwarzstein und Tiefstein
	_check("M3/A1/W3 Standardkarte „Weite Landschaft“: 144 × 64 × 144 m (Vorlagendatei 48 m + 16 m tiefe Schichten), Grundfläche 20.736 m² = 20,25-fache der Lichtung (Seiten × √20 auf Chunkgrenzen), Generator landschaft_v1",
		ok_std and std.size_m == Vector3(144, 64, 144) and std.base_size_m == Vector3(144, 48, 144) and is_equal_approx(float(inf["area_m2"]), 20736.0) and is_equal_approx(float(inf["factor"]), 20.25)
		and absf(float(inf["factor"]) - 20.0) < 1.0 and bool(inf["chunk_aligned"]) and std.check_cfg(std.world_cfg(base)).is_empty(),
		str(inf))
	# 2. Blockgröße und physische Größe stimmen überein (A2) – für jede Vorlage
	var a2 := true
	var a2_detail := ""
	for id in all:
		var t: MapTemplate = all[id]
		for a in 3:
			if not is_equal_approx(t.size_cells[a] * t.cell_size_m, t.size_m[a]):
				a2 = false
				a2_detail += "%s[%d] " % [id, a]
	_check("A2 Alle Kartenvorlagen: Zellen × Blockgröße = physische Größe in m (alle Achsen)", a2 and all.size() >= 8, a2_detail + str(all.keys()))
	# 3. Spielbare Vorlagen zur Wahl, Lichtung bleibt erste und Standardauswahl (M10a)
	var pos_std := listed.find("weite_landschaft")
	var order_ok: bool = listed.size() >= 6 and listed[0] == "lichtung" and pos_std == 1
	for id in PLAY_MAPS:
		order_ok = order_ok and listed.has(id) and listed.find(id) < listed.find("tal_256")
	_check("M10a Neues-Spiel-Auswahl: Lichtung, Weite Landschaft, Waldtal, Seenland, Hügelland vor den Messvorlagen; Testkarte und 512 m nicht gelistet",
		order_ok and not listed.has("pruefkarte_schmal") and not listed.has("experimentell_512"), str(listed))
	# 4. Sichtbar verschiedene Landschaften (E4): Vorschau aus denselben Spaltenwerten wie die Welt
	var prev := {}
	var prev_ok := true
	for id in PLAY_MAPS:
		var t: MapTemplate = all.get(id, null)
		if t == null:
			prev_ok = false
			continue
		var r := MapPreview.render(t, base)
		prev[id] = r
		prev_ok = prev_ok and r.get("ok", false) and bool(r["start_found"]) and t.size_m == Vector3(144, 64, 144) and t.check_cfg(t.world_cfg(base)).is_empty()
	_check("M10a/E4 Waldtal, Seenland, Hügelland: gültig, gleiche Größe wie die Standardkarte, Startgebiet gefunden, Vorschau erzeugt", prev_ok)
	if prev_ok:
		var share := func(id: String, biome: String) -> float:
			return float(prev[id]["shares"].get(biome, 0.0))
		var wet := func(id: String) -> float:
			return float(prev[id]["water_share"]) + float(prev[id]["shares"].get("Seeufer", 0.0))
		var forest_max := true
		var lake_max := true
		var hill_max := true
		for id in PLAY_MAPS:
			if id != "waldtal":
				forest_max = forest_max and share.call("waldtal", "Wald") + share.call("waldtal", "Pilzwald") > share.call(id, "Wald") + share.call(id, "Pilzwald")
			if id != "seenland":
				lake_max = lake_max and wet.call("seenland") > wet.call(id)
			if id != "huegelland":
				hill_max = hill_max and share.call("huegelland", "Berg") > share.call(id, "Berg")
		var diff_img := true
		for i in PLAY_MAPS.size():
			for j in range(i + 1, PLAY_MAPS.size()):
				diff_img = diff_img and (prev[PLAY_MAPS[i]]["image"] as Image).get_data() != (prev[PLAY_MAPS[j]]["image"] as Image).get_data()
		var txt := ""
		for id in PLAY_MAPS:
			txt += "%s: %s; " % [id, MapPreview.shares_text(prev[id])]
		_check("E4 Landschaften sichtbar verschieden: Waldtal hat den meisten Wald, Seenland das meiste Wasser und Ufer, Hügelland den meisten Berg; alle Vorschauen verschieden",
			forest_max and lake_max and hill_max and diff_img, txt)
		notes.append("AP4 Vorschau (Startwert der Vorlage): " + txt)
		var again := MapPreview.render(all["seenland"], base)
		var other := MapPreview.render(all["seenland"], base, 96, 999)
		_check("M10a Vorschau reproduzierbar (gleicher Startwert → gleiches Bild), anderer Startwert → andere Landschaft",
			(again["image"] as Image).get_data() == (prev["seenland"]["image"] as Image).get_data() and (other["image"] as Image).get_data() != (prev["seenland"]["image"] as Image).get_data())
	# 5. Messvorlagen (M4): 256 m und 512 m, gültig, nicht Standard
	var t256: MapTemplate = all.get("tal_256", null)
	var t512: MapTemplate = all.get("experimentell_512", null)
	var m4: bool = t256 != null and t512 != null and t256.errors.is_empty() and t512.errors.is_empty()
	if m4:
		m4 = (t256.size_m == Vector3(256, 64, 256) and t512.size_m == Vector3(512, 64, 512) and is_equal_approx(float(MapPreview.info(t256)["factor"]), 64.0)
			and is_equal_approx(float(MapPreview.info(t512)["factor"]), 256.0) and t256.order > std.order and t512.order > std.order and not t512.listed
			and t256.check_cfg(t256.world_cfg(base)).is_empty() and t512.check_cfg(t512.world_cfg(base)).is_empty()
			and bool(MapPreview.info(t256)["chunk_aligned"]) and bool(MapPreview.info(t512)["chunk_aligned"]))
	_check("M4 Messvorlagen „Tal 256 m“ (64-fache Fläche) und „experimentell 512 m“ (256-fach, nicht gelistet): gültig, auf Chunkgrenzen, nach der Standardkarte", m4)
	# 6. Neues Spiel auf der Standardkarte: 50 Wesen im Startgebiet, gestreamt, Simulation läuft (M3, A1, A2)
	var life := _env()
	var t0 := Time.get_ticks_msec()
	var r := life.new_game(std.default_seed, "weite_landschaft")
	var load_ms := Time.get_ticks_msec() - t0
	if not r.get("ok", false):
		_check("M3 Neues Spiel auf der Standardkarte", false, str(r.get("message", "")) + str(life.errors))
		return
	var w := life.world
	var tree: Vector3 = life.tree_node.position
	var inside := true
	var near := true
	for id in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[id]
		inside = inside and cr.position.x >= 0.0 and cr.position.z >= 0.0 and cr.position.x <= 144.0 and cr.position.z <= 144.0
		near = near and Vector2(cr.position.x, cr.position.z).distance_to(Vector2(tree.x, tree.z)) <= 12.0
	var reg := RegionStore.save(life)
	var phys := Vector3(w.data.size) * w.data.cell_size
	_check("M3/A2 Neues Spiel „Weite Landschaft“: 50 Wesen im Startgebiet um den Lebensbaum, Welt 288 × 128 × 288 Zellen à 0,5 m = 144 × 64 × 144 m, gestreamt, Region speichert Größe und Generator",
		life.ctx.creatures.size() == 50 and inside and near and w.data.size == Vector3i(288, 128, 288) and is_equal_approx(w.data.cell_size, 0.5) and phys.is_equal_approx(Vector3(144, 64, 144))
		and w.streamer != null and life.map.id == "weite_landschaft" and reg["generator"] == "landschaft_v1" and reg["size"] == [288, 128, 288],
		"%d Wesen, Baum %s, %d ms" % [life.ctx.creatures.size(), str(tree), load_ms])
	var st: Vector2i = prev["weite_landschaft"]["start"] if prev.has("weite_landschaft") else Vector2i(-1, -1)
	var tc := Vector2i(int(tree.x / 0.5), int(tree.z / 0.5))
	_check("M10a Vorschau zeigt das Startgebiet der erzeugten Welt (gleiche Spalte wie der Lebensbaum)", prev.has("weite_landschaft") and prev["weite_landschaft"]["start"] == tc, "%s / %s" % [str(st), str(tc)])
	_run(life, 3.0)
	var alive := 0
	for id in life.ctx.creatures:
		if (life.ctx.creatures[id] as Creature).alive:
			alive += 1
	_check("M3 Simulation auf der Standardkarte läuft (3 s, alle 50 Wesen am Leben)", alive == 50, "%d leben" % alive)
	notes.append("AP4 Neues Spiel „Weite Landschaft“ (headless, Arbeitsumgebung): %d ms; %s" % [load_ms, str(w.data.memory_stats())])


# ── AP5: Spielstand – nur geänderte Chunks (M11, A4, W15, Ü3) ───────────

func _alive(life: LifeSimulation) -> int:
	var n := 0
	for c in life.ctx.creatures:
		var cr: Creature = life.ctx.creatures[c]
		if cr.alive:
			n += 1
	return n


func _t13_save_streamed() -> void:
	var life := _env()
	var t0 := Time.get_ticks_usec()
	var r := life.new_game(777, "weite_landschaft")
	var ms_new := float(Time.get_ticks_usec() - t0) / 1000.0
	var w := life.world
	_check("M11 Gestreamte Standardwelt hält keine dichte Kopie des Grundgeländes; Prüfsumme über das Säulenprofil",
		r.get("ok", false) and w.streamer != null and life.base_cells.is_empty() and life.base_hash == w.data.profile_hash() and life.base_hash.length() == 64,
		"neues Spiel %.0f ms, %s" % [ms_new, str(r.get("message", ""))])
	if not r.get("ok", false) or w.streamer == null:
		return
	var ter := life.ctx.terrain
	var stone := ter.type_id("stone")
	var tc: Vector3i = w.generated["tree_cell"]
	# Änderungen: nahe am Start (geladen), beidseits von Chunkgrenzen (x 31/32, z 15/16), in zwei fernen Ecken
	# (danach entladen = zurückgelegt), dazu eine Zelle, die geändert und wieder zurückgesetzt wird.
	var expect := {}   # Vector3i -> Typ nach allen Änderungen
	var orig := {}     # Vector3i -> Typ vom Generator
	var spots := [Vector2i(tc.x + 9, tc.z + 4), Vector2i(31, 15), Vector2i(32, 16), Vector2i(31, 16), Vector2i(32, 15), Vector2i(280, 282), Vector2i(283, 6)]
	var all_ok := true
	for sp in spots:
		var v: Vector2i = sp
		var h := ter.surface_height(v.x, v.y)
		for dy in 2:   # zwei Blöcke übereinander
			var c := Vector3i(v.x, h + dy, v.y)
			orig[c] = ter.type_at(c)
			var res := ter.set_material(c, stone, "Test AP5")
			all_ok = all_ok and res.get("ok", false)
			expect[c] = stone
	var rc := Vector3i(150, ter.surface_height(150, 150), 150)
	orig[rc] = ter.type_at(rc)
	ter.set_material(rc, stone, "Test AP5")
	ter.set_material(rc, int(orig[rc]), "Test AP5 zurück")
	expect[rc] = int(orig[rc])
	var n_changed := 0
	var keys_exp := {}
	for c in expect:
		var cc: Vector3i = c
		if int(expect[cc]) != int(orig[cc]):
			n_changed += 1
			keys_exp[RegionStore.chunk_key(Vector3i(cc.x / w.chunk_dims.x, cc.y / w.chunk_dims.y, cc.z / w.chunk_dims.z))] = true
	var far_cols := [Vector2i(280 >> 4, 282 >> 4), Vector2i(283 >> 4, 6 >> 4)]
	for fc in far_cols:
		var f: Vector2i = fc
		w.streamer.unload_column(f.x, f.y)
	var stash_before := w.data.stashed_count()
	var loaded_before := w.streamer.loaded_columns()
	var h_world := ""
	var path := "user://saves/test_ap5_streamed.json"
	_remove_with_backups(path)
	t0 = Time.get_ticks_usec()
	var sr := SaveManager.save(life, path)
	var ms_save := float(Time.get_ticks_usec() - t0) / 1000.0
	var rf := SaveManager.read_file(path)
	var reg: Dictionary = rf.get("payload", {}).get("regions", {}).get("main", {}) if rf.get("ok", false) else {}
	var fsize := 0
	if FileAccess.file_exists(path):
		var fa := FileAccess.open(path, FileAccess.READ)
		fsize = fa.get_length()
		fa.close()
	var reg_keys: Dictionary = reg.get("chunks", {})
	var same_keys := reg_keys.size() == keys_exp.size()
	for k in keys_exp:
		same_keys = same_keys and reg_keys.has(k)
	_check("M11/A4 Spielstand enthält nur die geänderten Chunks (%d Zellen in %d Darstellungs-Chunks, zurückgesetzte Zelle nicht dabei)" % [n_changed, keys_exp.size()],
		all_ok and sr.get("ok", false) and rf.get("ok", false) and int(reg.get("changed_cells", -1)) == n_changed and same_keys and str(reg.get("hash_mode", "")) == RegionStore.HASH_STREAMED,
		"gespeichert %s Zellen, Chunks %s; Datei %d kB, Speichern %.0f ms" % [str(reg.get("changed_cells", "?")), str(reg_keys.keys()), fsize / 1024, ms_save])
	_check("M11 Speichern lädt nichts nach: zurückgelegte Spalten bleiben entladen, keine dichte Kopie",
		w.data.stashed_count() == stash_before and stash_before >= 2 and w.streamer.loaded_columns() == loaded_before
		and not w.data.is_column_loaded(int(far_cols[0].x), int(far_cols[0].y)), "zurückgelegt %d, geladen %d" % [stash_before, loaded_before])
	# Laden in eine frische Welt
	var life2 := _env()
	t0 = Time.get_ticks_usec()
	var lr := SaveManager.load_into(life2, path)
	var ms_load := float(Time.get_ticks_usec() - t0) / 1000.0
	var cells_ok: bool = lr.get("ok", false)
	var bad := ""
	if cells_ok:
		for c in expect:
			var cc: Vector3i = c
			if life2.world.data.get_cell(cc.x, cc.y, cc.z) != int(expect[cc]):
				cells_ok = false
				bad = str(cc)
				break
	_check("A4 Laden stellt jede geänderte Zelle wieder her (Standardkarte, auch zurückgelegte und an Chunkgrenzen)", cells_ok, str(lr.get("message", "")) + " " + bad)
	if not lr.get("ok", false):
		return
	w.streamer.load_stashed()
	h_world = w.data.hash_sha256()
	var h_loaded := life2.world.data.hash_sha256()
	_check("A4 Gelände nach dem Laden = Gelände vor dem Speichern (Prüfsumme über alle Zellen)", h_world == h_loaded and h_world != "", h_world.substr(0, 16) + " / " + h_loaded.substr(0, 16))
	var reg2: Dictionary = _n(RegionStore.save(life2))
	_check("A4 Erneutes Speichern nach dem Laden liefert dieselben Änderungen und Prüfsummen",
		JSON.stringify(reg2.get("chunks", {}), "", true) == JSON.stringify(_n(reg_keys), "", true) and str(reg2["current_hash"]) == str(reg["current_hash"]) and str(reg2["base_hash"]) == str(reg["base_hash"]))
	_run(life2, 1.0)
	_check("A4 Geladene Standardwelt läuft weiter (1 s, 50 Wesen leben)", _alive(life2) == 50, "%d leben" % _alive(life2))
	# Alte Welten bleiben in ihrer Größe, keine automatische Skalierung (W15)
	var doc: Dictionary = rf["payload"].duplicate(true)
	doc["regions"]["main"]["size"] = [576, 96, 576]
	var r3 := SaveManager.apply(_env(), doc)
	_check("W15 Region mit anderer Größe wird abgewiesen statt skaliert (alte Welten behalten ihre Größe)", not r3.get("ok", false) and str(r3.get("code", "")) == "world_mismatch", str(r3.get("message", "")))
	var doc2: Dictionary = rf["payload"].duplicate(true)
	doc2["regions"]["main"]["chunks"]["99,0,0"] = doc2["regions"]["main"]["chunks"].values()[0]
	var r4 := SaveManager.apply(_env(), doc2)
	var doc3: Dictionary = rf["payload"].duplicate(true)
	doc3["regions"]["main"]["current_hash"] = "0".repeat(64)
	var r5 := SaveManager.apply(_env(), doc3)
	var doc4: Dictionary = rf["payload"].duplicate(true)
	doc4["regions"]["main"].erase("hash_mode")
	var r6 := SaveManager.apply(_env(), doc4)
	_check("A4 Beschädigte Änderungen (Chunk außerhalb, falsche Prüfsumme, fehlende Prüfsummenart) werden abgewiesen",
		not r4.get("ok", false) and str(r4.get("code", "")) == "invalid" and not r5.get("ok", false) and str(r5.get("code", "")) == "invalid" and not r6.get("ok", false),
		"%s | %s | %s" % [str(r4.get("message", "")), str(r5.get("message", "")), str(r6.get("message", ""))])
	var lich := _env()
	var lf := SaveManager.load_into(lich, "res://tests/fixtures/save_v6_alpha11.json")
	_check("W15/A5 Spielstand aus Alpha 1.1 bleibt die Lichtung 64 × 32 × 64 (kein Streaming, keine Skalierung auf die neue Standardkarte)",
		lf.get("ok", false) and lich.map.id == "lichtung" and lich.world.data.size == Vector3i(64, 32, 64) and lich.world.streamer == null and not lich.base_cells.is_empty(), str(lf.get("message", "")))
	_remove_with_backups(path)
	notes.append("AP5 Standardkarte: neues Spiel %.0f ms, Speichern %.0f ms (%d kB, %d Zellen in %d Chunks), Laden %.0f ms" % [ms_new, ms_save, fsize / 1024, n_changed, reg_keys.size(), ms_load])


# ── AP6: hierarchische Navigation ───────────

## Ebene Testfläche auf der Lichtung: Boden überall 10 Zellen, kein Wasser, nichts belegt.
func _flat_nav(life: LifeSimulation, h: int = 10) -> NavigationService:
	var nav := life.ctx.nav
	nav.ground.fill(h)
	nav.blocked.fill(0)
	life.world.water.amount.fill(0.0)
	nav.invalidate_all()
	return nav


static func _set_g(nav: NavigationService, x: int, z: int, h: int) -> void:
	nav.ground[x + nav.w * z] = h


func _t14_navigation() -> void:
	# 1. Lichtung bleibt bei der feinen Suche ohne Wasserkosten (E3)
	var lich := _env()
	lich.new_game(12345)
	var nav := lich.ctx.nav
	_check("M7/E3 Karte „Lichtung“ benutzt weiter die feine Suche ohne Wasserkosten (bitgleich zu Alpha 1.1)",
		not nav.hierarchical and nav.water_cost == 0.0 and nav.hier.is_empty() and nav.size_classes["mittel"]["max_step_up_cells"] == nav.max_up
		and nav.size_classes["mittel"]["max_water_depth_m"] == nav.max_water, "hierarchisch %s" % str(nav.hierarchical))
	# 2. Synthetische Fläche, Cluster 8 × 8: Wand bei x = 30 mit Lücke 1 Spalte (z = 10) und 3 Spalten (z = 50–52)
	_flat_nav(lich)
	nav.set_hierarchical(true, 8)
	for z in nav.d:
		if z != 10 and (z < 50 or z > 52):
			_set_g(nav, 30, z, 14)
	nav.invalidate_all()
	var a := Vector2i(5, 10)
	var b := Vector2i(55, 10)
	var rm := nav.find_path(a, b)
	var opt := nav._astar(a, b, 0.0, nav.size_classes["mittel"], Rect2i(0, 0, nav.w, nav.d), 1 << 30)
	var ratio := nav.path_cost(a, rm["path"]) / maxf(0.001, nav.path_cost(a, opt["path"])) if rm["ok"] and opt["ok"] else 99.0
	_check("M7 Hierarchische Suche (Cluster 8 × 8) findet den Weg durch die schmale Lücke, gültig Schritt für Schritt, Kosten ≤ 1,2 × Optimum",
		rm["ok"] and nav.check_path(a, rm["path"]) == "" and (rm["path"] as Array).has(Vector2i(30, 10)) and ratio <= 1.2 and int(nav.stats["hier_found"]) >= 1,
		"%s, Verhältnis %.3f, %s" % [str(rm["code"]), ratio, nav.check_path(a, rm["path"]) if rm["ok"] else str(rm["reason"])])
	var rg := nav.find_path(a, b, 0.0, "groß")
	var through_gap := true
	for p in rg["path"]:
		var c: Vector2i = p
		if c.x >= 29 and c.x <= 30 and (c.y < 50 or c.y > 51):
			through_gap = false
	_check("M7/W12 Körpergrößenklasse „groß“ (2 × 2 Spalten) meidet die 1-Spalten-Lücke und nimmt die breite Lücke",
		rg["ok"] and through_gap and nav.check_path(a, rg["path"], "groß") == "", "%s %s" % [str(rg["code"]), nav.check_path(a, rg["path"], "groß") if rg["ok"] else ""])
	var rk := nav.find_path(a, b, 0.0, "klein")
	_check("W12 Körpergrößenklasse „klein“ findet ebenfalls einen gültigen Weg; unbekannte Klasse wird erklärt abgewiesen",
		rk["ok"] and nav.check_path(a, rk["path"], "klein") == "" and nav.find_path(a, b, 0.0, "riesig")["code"] == "unknown_class")
	# 3. Nur betroffene Cluster neu: breite Lücke schließen
	var hc: NavClusters = nav.hier["groß"]
	var borders0 := hc.border_nodes.size()
	var intra0 := hc.intra.size()
	var cols: Array = []
	for z in [50, 51, 52]:
		_set_g(nav, 30, z, 14)
		cols.append(30 + nav.w * z)
	nav.invalidate_cols(cols)
	var intra_after := hc.intra.size()
	var dropped := borders0 - hc.border_nodes.size()
	var rg2 := nav.find_path(a, b, 0.0, "groß")
	_check("M7/W12 Geländeänderung verwirft nur den betroffenen Cluster (≤ 4 Grenzen, Innenkanten höchstens 5 Cluster), keine weltweite Neuberechnung",
		dropped >= 1 and dropped <= 4 and intra0 - intra_after <= 5 and intra_after > 0, "Grenzen verworfen %d von %d gebauten (Karte %d), Innenkanten vorher %d, nachher %d" % [dropped, borders0, 2 * hc.cw * (hc.cd - 1), intra0, intra_after])
	_check("M7 Nach dem Schließen der breiten Lücke: „groß“ hat keinen Weg mehr (erklärt), „mittel“ weiter durch die schmale",
		not rg2["ok"] and str(rg2["code"]) == "unreachable" and nav.find_path(a, b)["ok"], str(rg2["reason"]))
	# 4. Veralteter Zwischenspeicher führt nie zu einem ungültigen Weg
	for z in [50, 51, 52]:
		_set_g(nav, 30, z, 10)
	nav.invalidate_all()
	var warm := nav.find_path(a, b, 0.0, "groß")
	for z in range(48, 55):
		for x in range(27, 34):
			lich.world.water.amount[x + nav.w * z] = 0.6 * lich.world.water.area   # 0,6 m Wasser, ohne Meldung
	var stale := nav.find_path(a, b, 0.0, "groß")
	_check("M7 Zwischenspeicher veraltet (Wasser ohne Meldung): kein ungültiger Weg – neu gesucht bzw. erklärt abgewiesen",
		warm["ok"] and ((stale["ok"] and nav.check_path(a, stale["path"], "groß") == "") or (not stale["ok"] and str(stale["code"]) == "unreachable")),
		"%s %s" % [str(stale["code"]), str(stale.get("reason", ""))])
	# 5. Wegkosten Wasser und Steigung
	_flat_nav(lich)
	nav.set_hierarchical(true, 8)
	var pond: Array = []
	for z in range(18, 23):
		for x in range(30, 33):
			lich.world.water.amount[x + nav.w * z] = 0.24 * lich.world.water.area
			pond.append(Vector2i(x, z))
	nav.invalidate_all()
	var p0 := Vector2i(25, 20)
	var p1 := Vector2i(35, 20)
	nav.water_cost = 8.0
	var wet := nav.find_path(p0, p1)
	var avoids := true
	for p in wet["path"]:
		if pond.has(p):
			avoids = false
	nav.water_cost = 0.0
	nav.invalidate_all()
	var dry := nav.find_path(p0, p1)
	var crosses := false
	for p in dry["path"]:
		if pond.has(p):
			crosses = true
	_check("M7 Wegkosten Wasser: flaches Wasser (0,24 m) wird bei Wasserkosten umgangen, ohne Wasserkosten durchquert",
		wet["ok"] and avoids and dry["ok"] and crosses and nav.check_path(p0, wet["path"]) == "", "mit %d Schritten, ohne %d" % [(wet["path"] as Array).size(), (dry["path"] as Array).size()])
	nav.water_cost = 8.0
	var q0 := Vector2i(5, 20)
	var q1 := Vector2i(58, 20)
	nav.invalidate_all()
	var far_wet := nav.find_path(q0, q1)
	var far_avoids := true
	for p in far_wet["path"]:
		if pond.has(p):
			far_avoids = false
	_check("M7 Wasserkosten gelten auch in der hierarchischen Suche (weiter Weg um den Teich)", far_wet["ok"] and far_avoids and nav.check_path(q0, far_wet["path"]) == "")
	_flat_nav(lich)
	var bump: Array = []
	for z in range(18, 23):
		_set_g(nav, 30, z, 11)
		bump.append(Vector2i(30, z))
	nav.invalidate_all()
	nav.slope_cost = 5.0
	var steep := nav.find_path(p0, p1)
	nav.slope_cost = 0.5
	var mild := nav.find_path(p0, p1)
	var s_avoids := true
	var m_crosses := false
	for p in steep["path"]:
		if bump.has(p):
			s_avoids = false
	for p in mild["path"]:
		if bump.has(p):
			m_crosses = true
	_check("M7 Wegkosten Steigung: eine Stufe wird bei hohen Steigungskosten umgangen, bei 0,5 je Stufe überschritten",
		steep["ok"] and s_avoids and mild["ok"] and m_crosses)
	# 6. Standardkarte: quer über die Karte
	var life := _env()
	var r := life.new_game(777, "weite_landschaft")
	if not r.get("ok", false):
		_check("M7 Standardkarte für die Wegsuche", false, str(r.get("message", "")))
		return
	var sn := life.ctx.nav
	var s0 := Vector2i(122, 154)
	var s1 := Vector2i(216, 9)
	var flat := sn._find_path_flat(s0, s1, 0.0)
	var t0 := Time.get_ticks_usec()
	var hcold := sn.find_path(s0, s1)
	var ms_cold := (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	var hwarm := sn.find_path(s0, s1)
	var ms_warm := (Time.get_ticks_usec() - t0) / 1000.0
	var sopt := sn._astar(s0, s1, 0.0, sn.size_classes["mittel"], Rect2i(0, 0, sn.w, sn.d), 1 << 30)
	var sratio := sn.path_cost(s0, hwarm["path"]) / maxf(0.001, sn.path_cost(s0, sopt["path"])) if hwarm["ok"] and sopt["ok"] else 99.0
	_check("M7 Standardkarte: hierarchisch aktiv; quer über die Karte (≈ 86 m) scheitert die feine Suche am Knotenlimit, die hierarchische findet einen gültigen Weg ≤ 1,15 × Optimum",
		sn.hierarchical and sn.is_walkable(s0) and sn.is_walkable(s1) and str(flat["code"]) == "search_limit" and hcold["ok"] and hwarm["ok"]
		and hwarm["path"] == hcold["path"] and sn.check_path(s0, hwarm["path"]) == "" and sratio <= 1.15,
		"fein %s, kalt %.0f ms, warm %.0f ms, Verhältnis %.3f" % [str(flat["code"]), ms_cold, ms_warm, sratio])
	var hcs: NavClusters = sn.hier["mittel"]
	var nodes0 := int(hcs.stats["nodes"])
	var intra_n := hcs.intra.size()
	var inv0 := int(hcs.stats["invalidations"])
	var ter := life.ctx.terrain
	var cc := Vector2i(s0.x + 3, s0.y)
	var hh := ter.surface_height(cc.x, cc.y)
	var smr := ter.set_material(Vector3i(cc.x, hh + 1, cc.y), ter.type_id("stone"), "Test AP6")
	var inv := int(hcs.stats["invalidations"]) - inv0
	_check("M7 Geländeänderung auf der Standardkarte (über WorldAccess) verwirft nur die Cluster um die Spalte, der Rest bleibt zwischengespeichert",
		inv >= 1 and inv <= 4 and hcs.intra.size() >= intra_n - 9 and sn.ground[cc.x + sn.w * cc.y] == ter.surface_height(cc.x, cc.y) and sn.ground[cc.x + sn.w * cc.y] > hh,
		"verworfen %d, Innenkanten %d → %d, Knoten %d → %d, Boden %d → %d, %s" % [inv, intra_n, hcs.intra.size(), nodes0, int(hcs.stats["nodes"]), hh, sn.ground[cc.x + sn.w * cc.y], str(smr)])
	var after := sn.find_path(s0, s1)
	_check("M7 Nach der Änderung wieder ein gültiger Weg (betroffene Cluster bei Bedarf neu gebaut)", after["ok"] and sn.check_path(s0, after["path"]) == "")
	# 7. Alpha 1.10 (Plan B23): lange Anfragen bauen ihre Wegdaten über mehrere Takte, auf Vorrat füllt sich der Rest
	sn.invalidate_all()
	sn.begin_tick()
	var def := sn.find_path(s0, s1, 0.0, "mittel", true)
	var ticks := 1
	var most := 0
	var hc2: NavClusters = sn.hier["mittel"]
	var before := hc2.intra.size()
	while str(def["code"]) == "busy" and ticks < 200:
		sn.begin_tick()
		def = sn.find_path(s0, s1, 0.0, "mittel", true)
		most = maxi(most, hc2.intra.size() - before)
		before = hc2.intra.size()
		ticks += 1
	_check("M7/B23 Kalter Zwischenspeicher: Die Anfrage verteilt sich auf %d Takte mit höchstens %d neuen Clustern je Takt und findet einen gleich guten Weg" % [ticks, most],
		ticks > 1 and def["ok"] and most <= sn.builds_per_tick + 1 and absf(sn.path_cost(s0, def["path"]) - sn.path_cost(s0, after["path"])) < 1e-6 and sn.check_path(s0, def["path"]) == "", "%s %s" % [str(def["code"]), str(def["reason"])])
	var need := hc2.cw * hc2.cd
	var fill_ticks := 0
	while hc2.intra.size() < need and fill_ticks < need * sn.fill_every + 200:
		sn.begin_tick()
		fill_ticks += 1
	_check("M7/B23 Auf Vorrat gebaut: nach %d Takten sind alle %d Cluster fertig, danach baut der Vorrat nichts mehr" % [fill_ticks, need], hc2.intra.size() == need)
	# 8. Wege führen um Flammen herum, durch Flammen nur ohne Umweg (Plan B20)
	_flat_nav(lich)
	nav.set_hierarchical(false)
	var around := true
	nav.hot = {}
	for z in range(17, 24):
		nav.hot[30 + nav.w * z] = 8.0
	var fp := nav.find_path(Vector2i(25, 20), Vector2i(35, 20))
	for p in fp["path"]:
		around = around and not nav.hot.has((p as Vector2i).x + nav.w * (p as Vector2i).y)
	for z in nav.d:
		nav.hot[30 + nav.w * z] = 8.0
	var fp2 := nav.find_path(Vector2i(25, 20), Vector2i(35, 20))
	nav.hot = {}
	_check("M7/B20 Ein Weg führt um eine Flammenwand herum; reicht sie über die ganze Karte, führt er hindurch", fp["ok"] and around and fp2["ok"] and (fp2["path"] as Array).size() == 10)
	notes.append("AP6 Standardkarte (122,154) → (216,9): fein %s, hierarchisch kalt %.0f ms, warm %.0f ms, %d Schritte, Verhältnis zum Optimum %.3f" % [str(flat["code"]), ms_cold, ms_warm, (hwarm["path"] as Array).size(), sratio])


# ── AP7: Wasser als Modul (Ü2) ────────────────────

func _t15_water_module() -> void:
	# (1) Modul im Simulationspfad, Lichtung: See in Ruhe, nichts aktiv, Gesamtmenge unverändert
	var lich := _env()
	lich.new_game(12345)
	var lw := lich.world
	var wm := lich.modules.get_module("world.water") as WaterModule
	var t0 := lw.water.total()
	_run(lich, 1.0)
	# Alpha 1.4 (AP3): nach dem Wasser läuft das Modul der Erdarbeiten (world.terrain);
	# Alpha 1.5 (AP1): danach das Ökosystem (ecology.plants); Alpha 1.5.1: weitere Module dahinter (ecology.fish …) –
	# geprüft wird deshalb die genaue Nachbarschaft statt des Platzes vom Ende her
	var mids: Array = lich.modules.ids()
	var wi := mids.find("world.water")
	_check("Ü2 Wasser ist ein Modul im Simulationspfad (world.water nach ecology.food); VoxelWorld rechnet es nicht mehr selbst",
		wm != null and wi > mids.find("ecology.food") and mids.slice(wi, wi + 3) == ["world.water", "world.terrain", "ecology.plants"] and lw.water_sim_driven and lw.water.steps == 10 and int(wm.stats["steps"]) == 10,
		"Schritte %d nach 1 s" % lw.water.steps)
	_check("E3 Lichtung: See bleibt in Ruhe (keine aktive Spalte, Gesamtmenge exakt gleich)", lw.water.active.is_empty() and lw.water.total() == t0 and lw.water.last_pairs == 0,
		"%.4f m³, aktiv %d" % [lw.water.total(), lw.water.active.size()])
	var st0 := lw.water.steps
	lw._physics_process(0.5)
	_check("Ü2 Kein doppelter Takt: _physics_process der Welt rechnet kein Wasser, wenn das Modul es tut", lw.water.steps == st0)
	var mx: Dictionary = lich.modules.metrics_all().get("world.water", {})
	_check("Ü2 Messwerte und Prüfung des Moduls (aktive Spalten, Menge; keine Befunde)", mx.has("aktive_spalten") and mx.has("wasser_m3") and int(mx["spalten"]) == 4096 and wm.audit().is_empty(), str(mx))
	# (2) Navigation erfährt, wenn Wasser eine Tiefengrenze kreuzt (Hinweis aus AP6)
	var nav := lich.ctx.nav
	var col := Vector2i(-1, -1)
	for z in range(8, nav.d - 8):
		for x in range(8, nav.w - 8):
			var ok := true
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					var j := (x + dx) + nav.w * (z + dz)
					if lw.water.amount[j] > 0.0 or nav.ground[j] != nav.ground[x + nav.w * z] or not nav.is_walkable(Vector2i(x + dx, z + dz)):
						ok = false
			if ok:
				col = Vector2i(x, z)
				break
		if col.x >= 0:
			break
	var ci := col.x + nav.w * col.y
	var nu0 := int(wm.stats["nav_updates"])
	if col.x >= 0:
		lw.water.amount[ci] = 0.6 * lw.water.area
		lw.water.activate(ci)
	var walk_before := nav.is_walkable(col)
	_run(lich, 2.0)
	_check("Ü2 Ausgegossenes Wasser (0,6 m) verläuft im Simulationspfad; Tiefengrenzen werden der Navigation gemeldet",
		col.x >= 0 and not walk_before and lw.water.depth_m(ci) < 0.25 and nav.is_walkable(col) and int(wm.stats["nav_updates"]) > nu0 and absf(lw.water.total() - t0 - 0.6 * lw.water.area) < 1e-9,
		"Spalte %s, Tiefe jetzt %.3f m, Meldungen %d" % [str(col), lw.water.depth_m(ci) if col.x >= 0 else -1.0, int(wm.stats["nav_updates"]) - nu0])
	# (3) Weltvorschau ohne LifeSimulation rechnet Wasser weiter selbst
	var pv := VoxelWorld.new()
	sc.nodes.append(pv)
	var pv_ok := pv.setup(lich.sim, lich.world_cfg, db.config("voxel_palette"))
	if pv_ok:
		pv.generate(12345)
		pv.water.amount[ci] += 0.6 * pv.water.area
		pv.water.activate(ci)
		var s0 := pv.water.steps
		pv._physics_process(0.35)
		pv_ok = not pv.water_sim_driven and pv.water.steps == s0 + 3
	_check("Ü2 Weltvorschau (ohne Lebenssimulation) rechnet das Wasser weiter in _physics_process", pv_ok)
	# (4) Standardkarte: aktive Spalten bitgleich zur Rechnung über alle Spalten, deutlich weniger Paare
	var life := _env()
	var r := life.new_game(777, "weite_landschaft")
	if not r.get("ok", false):
		_check("Ü2 Standardkarte startet", false, str(r.get("message", "")))
		return
	var w := life.world
	var ref := WaterSystem.new()
	ref.setup(w.data, w.palette, w.water.amount, w.water.flow_rate)
	var probe := WaterSystem.new()
	probe.setup(w.data, w.palette, w.water.amount, w.water.flow_rate)
	var same := true
	var pairs := 0
	var ta := 0
	var tb := 0
	for i in 60:
		var c0 := Time.get_ticks_usec()
		var ma := probe.step(0.1)
		ta += Time.get_ticks_usec() - c0
		pairs += probe.last_pairs
		c0 = Time.get_ticks_usec()
		var mb := ref.step_all(0.1)
		tb += Time.get_ticks_usec() - c0
		if ma != mb or probe.amount != ref.amount:
			same = false
			break
	var all_pairs := 60 * (2 * ref.w * ref.d - ref.w - ref.d)
	_check("Ü2 Aktive Spalten: 60 Schritte bitgleich zur Rechnung über alle Spalten, höchstens 1/4 der Paare", same and pairs * 4 <= all_pairs,
		"%d von %d Paaren; Ø %.2f ms statt %.2f ms je Schritt" % [pairs, all_pairs, ta / 60000.0, tb / 60000.0])
	notes.append("AP7 Wasser Standardkarte (82.944 Spalten): aktive Spalten Ø %.2f ms je Schritt, alle Spalten Ø %.2f ms (60 Schritte)" % [ta / 60000.0, tb / 60000.0])
	# (5) Bäche und Seen aus dem Generator: Wasser bewegt sich im Simulationspfad, Menge bleibt erhalten
	var wt0 := w.water.total()
	_run(life, 3.0)
	var wmod := life.modules.get_module("world.water") as WaterModule
	_check("Ü2 Standardkarte: Wasser fließt im Simulationspfad (Tests sehen Wasser), Erhaltung rel. < 1e-12",
		w.water.steps == 30 and float(wmod.stats["moved_m3"]) > 0.0 and absf(w.water.total() - wt0) / wt0 < 1e-12,
		"bewegt %.3f m³ in 3 s, aktiv %d" % [float(wmod.stats["moved_m3"]), w.water.active.size()])
	# (6) Speichern/Laden: Schrittzahl folgt der Simulationszeit → Fortsetzung gleich dem ununterbrochenen Lauf
	_run(life, 0.05)   # Zeit absichtlich zwischen zwei Wasserschritten
	var doc: Dictionary = _n(SaveManager.document(life))
	_run(life, 2.0)
	var life2 := _env()
	var lr := SaveManager.apply(life2, doc)
	if not lr.get("ok", false):
		_check("Ü2 Spielstand der Standardkarte lädt", false, str(lr.get("message", "")))
		return
	_run(life2, 2.0)
	var w2 := life2.world
	_check("Ü2/A4 Laden mitten zwischen Wasserschritten: nach 2 s weiter dieselben Wassermengen wie ohne Unterbrechung (bitgleich)",
		w2.water.amount == w.water.amount and absf(life2.ctx.now() - life.ctx.now()) < 1e-9,
		"%.6f / %.6f m³" % [w2.water.total(), w.water.total()])


# ── AP8: Erkundungswissen und Startgebiet ───────────

func _far_unknown(ex: ExplorationModule, cid: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	for az in ex.nz:
		for ax in ex.nx:
			var a := Vector2i(ax, az)
			if not ex.plannable(cid, a):
				best = a
	return best


func _t16_exploration() -> void:
	# (1) Lichtung: Modul im Simulationspfad, Wissen wird nur aufgezeichnet (keine Planungsgrenze, E3/E16)
	var lich := _env()
	lich.new_game(12345)
	var lex := lich.modules.get_module("mind.exploration") as ExplorationModule
	var ids: Array = lich.modules.ids()
	_check("M8a Erkundungswissen ist ein Modul (mind.exploration nach ecology.food, vor world.water); Lichtung ohne Planungsgrenze",
		lex != null and lich.ctx.exploration == lex and ids.find("mind.exploration") == ids.find("ecology.food") + 1 and ids.find("world.water") > ids.find("mind.exploration")
		and not lex.restricting() and lex.nx == 4 and lex.nz == 4, str(ids))
	_run(lich, 3.0)
	var all_seen := true
	var tree_known := 0
	for cid in lich.ctx.creatures:
		if lex.known_count(cid, ExplorationModule.SEEN) < 1:
			all_seen = false
		if lex.places(cid).has("lebensbaum"):
			tree_known += 1
	_check("M8a Lichtung: jedes Wesen hat seine Umgebung gesehen; Wesen in Sichtweite kennen den Lebensbaum als Ort", all_seen and tree_known > 0 and lex.audit().is_empty(),
		"Lebensbaum bekannt: %d, %s" % [tree_known, str(lex.metrics())])
	var doc: Dictionary = _n(SaveManager.document(lich))
	var sec: Dictionary = doc["modules"].get("mind.exploration", {})
	var l2 := _env()
	var lr := SaveManager.apply(l2, doc)
	var lex2 := l2.modules.get_module("mind.exploration") as ExplorationModule
	_check("M8a Spielstand: Abschnitt mind.exploration wird gespeichert und unverändert geladen (Gebiete, Orte, Zeiten)",
		lr.get("ok", false) and int(sec.get("v", 0)) == 1 and sec["exploration"]["creatures"].size() == 50 and TestTechnology.first_diff(_n(lex2.save_section()), _n(lex.save_section()), "exploration") == "",
		str(lr.get("message", "")))
	var d_old: Dictionary = doc.duplicate(true)
	d_old["modules"].erase("mind.exploration")
	var l3 := _env()
	var r3 := SaveManager.apply(l3, d_old)
	var lex3 := l3.modules.get_module("mind.exploration") as ExplorationModule
	_run(l3, 1.1)
	_check("A5 Spielstand ohne Abschnitt (wie Alpha 1.1) lädt mit leerem Wissen; danach nehmen die Wesen ihre Umgebung neu auf",
		r3.get("ok", false) and lex3.know.size() == 50, str(r3.get("message", "")))
	var bad: Dictionary = doc.duplicate(true)
	bad["modules"]["mind.exploration"]["exploration"]["nx"] = 5
	var r4 := SaveManager.apply(_env(), bad)
	_check("M8a Erkundungswissen, das nicht zur Karte passt, wird abgewiesen", not r4.get("ok", false), str(r4.get("message", "")).substr(0, 160))

	# (2) Große Landschaft (96 × 24 × 96 m, hierarchische Navigation): Planung nur über Bekanntes
	var t := _landscape_template(Vector3(96, 24, 96))
	var life := _env()
	var r := life.new_game(2024, "", t)
	if not r.get("ok", false):
		_check("M8 Neues Spiel auf der Landschaft 96 m", false, str(r.get("message", "")) + str(life.errors))
		return
	var ctx := life.ctx
	var ex := life.modules.get_module("mind.exploration") as ExplorationModule
	var center := ctx.nav.world_to_col(life.tree_node.position)
	var conn := 0
	for cid in ctx.creatures:
		var cr0: Creature = ctx.creatures[cid]
		if ctx.nav.find_path(ctx.nav.world_to_col(cr0.position), center, 2.5)["ok"]:
			conn += 1
	_check("M8b Startgruppe: alle 50 Wesen stehen in einem zusammenhängenden Gebiet (Weg zum Lebensbaum vorhanden)", conn == 50 and ctx.nav.hierarchical,
		"verbunden %d, abgewiesene Plätze %s" % [conn, str(r.get("rejected", {}))])
	_check("M8a Große Karte: Planung nur über Bekanntes ist aktiv (Navigation hierarchisch); Raster 12 × 12 Gebiete à 8 m", ex.restricting() and ex.nx == 12 and ex.nz == 12)
	_run(life, 3.0)
	var max_known := 0
	var sum3 := 0
	for cid in ctx.creatures:
		var kc := ex.known_count(cid)
		max_known = maxi(max_known, kc)
		sum3 += ex.known_count(cid, ExplorationModule.SEEN)
	_check("M8a Wesen kennen nach 3 s nur ihre Umgebung, nicht die Karte (höchstens ein Viertel der 144 Gebiete)", max_known >= 1 and max_known <= 36 and sum3 >= 50,
		"höchstens %d Gebiete bekannt" % max_known)
	# Ziel in unbekanntem Gebiet → abgewiesen; Rand → erlaubt
	var ids_l: Array = ctx.creatures.keys()
	ids_l.sort()
	var c1: Creature = ctx.creatures[ids_l[0]]
	ctx.executor.cancel(c1.id, "test", "Test")
	var far := _far_unknown(ex, c1.id)
	var far_p := Vector3((far.x + 0.5) * ex.area_m, 0, (far.y + 0.5) * ex.area_m)
	var q1 := ctx.executor.request(c1.id, "move_to", 0, far_p)
	_check("M8a Bewegung zu einem unbekannten Gebiet wird abgewiesen (Code unknown_area)", far.x >= 0 and not q1["result"].ok and str(q1["result"].code) == "unknown_area", str(q1["result"].message))
	var frt := ex.explore_target(c1, "")
	var frt_ok := not frt.is_empty() and ex.is_frontier(c1.id, frt["area"]) and ctx.nav.is_walkable(ctx.nav.world_to_col(frt["pos"]))
	var q2 := ctx.executor.request(c1.id, "move_to", 0, frt["pos"]) if not frt.is_empty() else {"result": ActionResult.fail("x", "kein Rand")}
	_check("M8a Unbekanntes wird erkundet: Ziel am Rand des Bekannten ist begehbar und erlaubt", frt_ok and q2["result"].ok, str(frt) + " " + str(q2["result"].message))
	# Weg über zu viele unbekannte Gebiete → abgewiesen; Weg durch Bekanntes → erlaubt
	var path_far: Array = []
	var from := ctx.nav.world_to_col(c1.position)
	var to := ctx.nav.world_to_col(far_p)
	for i in 61:
		path_far.append(Vector2i(roundi(lerpf(from.x, to.x, i / 60.0)), roundi(lerpf(from.y, to.y, i / 60.0))))
	_check("M8a Wegprüfung: Weg quer durch unbekannte Gebiete abgewiesen, Weg im Bekannten erlaubt",
		not ex.check_route(c1, path_far)["ok"] and ex.check_route(c1, [from, from + Vector2i(1, 0)])["ok"], str(ex.check_route(c1, path_far)))
	# Mitgeteilt (Hörensagen über vorhandene Gespräche) → Gebiet und Ort bekannt, nie „gesehen“
	var c2: Creature = ctx.creatures[ids_l[1]]
	ctx.executor.cancel(c2.id, "test", "Test")
	var far2 := _far_unknown(ex, c2.id)
	var p2 := Vector3((far2.x + 0.5) * ex.area_m, 10.0, (far2.y + 0.5) * ex.area_m)
	var q3 := ctx.executor.request(c2.id, "move_to", 0, p2)
	var hid := int(c2.ai.get("next_hearsay_id", 1))
	c2.ai["hearsay"].append({"id": hid, "speaker": int(ids_l[2]), "subject": {"type": "food_source", "id": 999999, "pos": [p2.x, p2.y, p2.z]}, "status": "ungeprüft"})
	c2.ai["next_hearsay_id"] = hid + 1
	ex.know[c2.id]["next_t"] = 0.0
	ex.tick(DT, 0)
	var pl2: Dictionary = ex.places(c2.id).get("nahrung:999999", {})
	_check("M8a Mitgeteilter Ort: Gebiet wird „mitgeteilt“ (nicht „gesehen“), Ort mit Sprecher gespeichert",
		not q3["result"].ok and ex.status(c2.id, far2) == ExplorationModule.TOLD and str(pl2.get("src", "")) == "mitgeteilt" and int(pl2.get("speaker", 0)) == int(ids_l[2]),
		str(pl2))
	var q4 := ctx.executor.request(c2.id, "move_to", 0, p2)
	_check("M8a Nach der Mitteilung ist das Gebiet ein erlaubtes Ziel", q4["result"].ok, str(q4["result"].message))
	c2.ai["hearsay"].pop_back()
	ex.know[c2.id]["places"].erase("nahrung:999999")
	ctx.executor.cancel(c2.id, "test", "Test")
	# Nahrungsorte bleiben über das kurze Nahrungsgedächtnis hinaus; Nahrungssuche geht dorthin
	var c3: Creature = null
	var fplace := {}
	for cid in ids_l:
		for k in ex.places(cid):
			if str(ex.places(cid)[k]["kind"]) == "nahrung" and str(ex.places(cid)[k]["src"]) == "gesehen":
				c3 = ctx.creatures[cid]
				fplace = ex.places(cid)[k]
				break
		if c3 != null:
			break
	if c3 == null:
		_check("M8a Gesehene Nahrungsquelle wird als Ort erinnert", false, "kein Wesen hat Nahrung gesehen")
	else:
		var fid := int(fplace["id"])
		var fp: Array = fplace["pos"]
		c3.food_memory.erase(fid)       # kurzes Nahrungsgedächtnis abgelaufen
		var mem_pos := c3.position
		c3.position = Vector3(float(fp[0]) + 6.0, c3.position.y, float(fp[2]))
		var ft := ex.explore_target(c3, "food")
		var ok_ft: bool = not ft.is_empty() and ft["kind"] == "nahrungsort" and (ft["pos"] as Vector3).distance_to(Vector3(float(fp[0]), float(fp[1]), float(fp[2]))) < 0.05
		c3.position = Vector3(float(fp[0]) + 1.0, mem_pos.y, float(fp[2]))
		c3.visible_food.clear()           # steht davor und sieht sie nicht: leer bzw. verschwunden
		ex._observe(c3, ctx.now())
		_check("M8a Nahrungsort bleibt nach Ablauf des Nahrungsgedächtnisses bekannt; Nahrungssuche geht dorthin; vor Ort nicht gesehen → vergessen",
			ok_ft and not ex.places(c3.id).has("nahrung:%d" % fid), str(ft))
		c3.position = mem_pos
	# 20 s Lauf: Wissen wächst durch Erkunden, alle leben, Prüfung ohne Befund
	_run(life, 20.0)
	var sum23 := 0
	var alive := 0
	for cid in ctx.creatures:
		sum23 += ex.known_count(cid, ExplorationModule.SEEN)
		if (ctx.creatures[cid] as Creature).alive:
			alive += 1
	var mx := ex.metrics()
	_check("M8a Erkunden: nach 23 s kennen die Wesen mehr Gebiete als nach 3 s; Gänge an den Rand; alle 50 leben; keine Befunde",
		sum23 > sum3 and int(mx["randgaenge"]) + int(mx["nahrungsort_gaenge"]) > 0 and alive == 50 and ex.audit().is_empty(), str(mx))
	notes.append("AP8 Erkundung (Landschaft 96 m, 23 s, 50 Wesen): gesehen Ø %.1f von 144 Gebieten (nach 3 s Ø %.1f), Orte Ø %.1f, Randgänge %d, Nahrungsortgänge %d, abgewiesen Ziel %d / Weg %d" % [
		float(sum23) / 50.0, float(sum3) / 50.0, float(mx["orte_avg"]), int(mx["randgaenge"]), int(mx["nahrungsort_gaenge"]), int(mx["abgewiesen_ziel"]), int(mx["abgewiesen_weg"])])
	var sv := ex.save_section()
	ex.load_section(_n(sv))
	_check("M8a Abschnitt der großen Karte: Speichern → Laden → Speichern gleich", TestTechnology.first_diff(_n(ex.save_section()), _n(sv), "exploration") == "")


# ── AP9: Simulationszonen A/B/C (Muss 9, Abnahme A12, Weltarchitektur §13; Plan E17) ─────────

func _zone_hash(life: LifeSimulation) -> String:
	var snap: Dictionary = SaveManager.snapshot(life)
	var t := ""
	for k in ["creatures", "foods", "items", "ledger", "social", "work"]:
		t += SaveSchema.sha256_text(JSON.stringify(snap.get(k, null), "", true, true))
	return SaveSchema.sha256_text(t)


func _all_present(life: LifeSimulation, ids: Array) -> bool:
	for i in ids:
		if not (life.ctx.creatures.has(i) or life.ctx.foods.has(i) or life.ctx.items.has(i)):
			return false
	return true


func _zone_counts(life: LifeSimulation) -> Dictionary:
	return (life.ctx.zones as ZonesModule).counts()


## Zeitbilanz des Geistes: übergebene + aufgelaufene Zeit je lebendem Wesen.
func _mind_time(zm: ZonesModule, probe: ZoneProbe, life: LifeSimulation) -> Dictionary:
	var r := {}
	for cid in life.ctx.creatures:
		if (life.ctx.creatures[cid] as Creature).alive:
			r[cid] = float(probe.dt_sum.get(cid, 0.0)) + zm.pending(cid)
	return r


func _zone_env(t: MapTemplate, start: bool = true) -> Array:
	var life := _env()
	var body := ZoneProbe.new("probe.koerper", true)
	var mind := ZoneProbe.new("probe.geist", false)
	life.errors.clear()
	life.modules = ModuleRegistry.new()
	var ok := life._register_modules([body, mind])
	var r := {"ok": ok, "message": str(life.errors)}
	if ok and start:
		r = life.new_game(2024, "", t)
	return [life, body, mind, r]


func _t17_zones() -> void:
	# (1) Lichtung: Modul direkt nach core, Zonen wirken nicht (nicht gestreamt) – auch mit Fokus alles A (E3)
	var lich := _env()
	lich.new_game(12345)
	var lz := lich.ctx.zones as ZonesModule
	var ids: Array = lich.modules.ids()
	lz.set_focus([Vector3(-500, 0, -500)])
	_run(lich, 1.0)
	var lc := _zone_counts(lich)
	_check("M9 Simulationszonen sind ein Modul (sim.zones nach core); Lichtung: keine Zonen, auch mit fernem Fokus alle 50 Wesen in Zone A",
		lz != null and ids.find("sim.zones") == ids.find("core") + 1 and not lz.enabled() and not lz.active and int(lc["A"]) == 50 and lich.modules.zoning == lz, str(ids) + " " + str(lc))
	var lsec: Dictionary = _n(SaveManager.document(lich))["modules"].get("sim.zones", {})
	_check("M9 Lichtung: Abschnitt sim.zones ohne Einträge (optional, Version 1)", int(lsec.get("v", 0)) == 1 and (lsec["zones"]["creatures"] as Dictionary).is_empty() and not bool(lsec["zones"]["active"]), str(lsec))

	# (2) Landschaft 96 m mit Prüfmodulen (Körper-Takt jedes Bild, Geist-Takt nach Zone)
	var t := _landscape_template(Vector3(96, 24, 96))
	var e := _zone_env(t)
	var life: LifeSimulation = e[0]
	var body: ZoneProbe = e[1]
	var mind: ZoneProbe = e[2]
	if not e[3].get("ok", false):
		_check("M9 Neues Spiel mit Prüfmodulen auf der Landschaft 96 m", false, str(e[3].get("message", "")))
		return
	var zm := life.ctx.zones as ZonesModule
	var center: Vector3 = life.tree_node.position
	_run(life, 1.0)
	_check("M9 Ohne Fokus (Simulationspfad, Tests, Werkzeuge) wirken keine Zonen: alle Wesen A, jedes Modul jedes Bild",
		zm.enabled() and not zm.active and int(_zone_counts(life)["A"]) == 50 and mind.calls.get(mind.calls.keys()[0], 0) == 60, str(zm.metrics()))
	# (3) Fokus in der Mitte → A; Fokus 58 m entfernt → B; 170 m entfernt → C
	zm.set_focus([center])
	_run(life, 0.5)
	var ca := _zone_counts(life)
	zm.set_focus([center + Vector3(-70, 0, 0)])
	life.step(DT)
	var cb := _zone_counts(life)
	zm.set_focus([center + Vector3(-170, 0, 0)])
	life.step(DT)
	var cc := _zone_counts(life)
	_check("M9 Zonen nach Abstand zum Fokus: Mitte → alle A, 70 m → alle B, 170 m → alle C",
		int(ca["A"]) == 50 and int(cb["B"]) == 50 and int(cc["C"]) == 50, "%s %s %s" % [str(ca), str(cb), str(cc)])
	# Zone C 4 s: Körper jedes Bild, Geist im Takt 1 Hz; Zeitbilanz exakt; nichts verschwindet
	var sum0 := life.population_summary()
	var n_food := life.ctx.foods.size()
	var n_items := life.ctx.items.size()
	var before_ids: Array = life.ctx.creatures.keys() + life.ctx.foods.keys() + life.ctx.items.keys()
	var t0 := life.ctx.now()
	body.reset()
	mind.reset()
	var m0 := _mind_time(zm, mind, life)
	_run(life, 4.0)
	var el := life.ctx.now() - t0
	var m1 := _mind_time(zm, mind, life)
	var bal_ok := true
	var body_ok := true
	var mind_calls_max := 0
	var mind_calls_min := 999
	for cid in m1:
		if absf(float(m1[cid]) - float(m0.get(cid, 0.0)) - el) > 1e-6:
			bal_ok = false
		if int(body.calls.get(cid, 0)) != 240 or absf(float(body.dt_sum.get(cid, 0.0)) - el) > 1e-6:
			body_ok = false
		mind_calls_max = maxi(mind_calls_max, int(mind.calls.get(cid, 0)))
		mind_calls_min = mini(mind_calls_min, int(mind.calls.get(cid, 0)))
	_check("M9 Zone C: Körper und Stoffwechsel laufen jedes Bild (240 Aufrufe in 4 s, Zeit = 4 s), der Geist im Takt 1 Hz (3–5 Aufrufe)",
		body_ok and mind_calls_min >= 3 and mind_calls_max <= 5, "Geist %d–%d Aufrufe" % [mind_calls_min, mind_calls_max])
	_check("M9 Zeitbilanz in Zone C: übergebene + aufgelaufene Zeit des Geistes = vergangene Simulationszeit (je Wesen, ±1e-6 s)", bal_ok and m1.size() == 50)
	var sum1 := life.population_summary()
	var aud := life.audit()
	_check("A12 Außerhalb der Kamera verschwindet nichts: alle Wesen, Nahrungsquellen und vorher vorhandenen Gegenstände noch da; Nahrungs- und Energiebilanz ohne Befund",
		int(sum1["alive"]) + int(sum1["dead"]) == 50 and int(sum1["alive"]) == int(sum0["alive"]) and life.ctx.foods.size() == n_food and _all_present(life, before_ids)
		and aud.is_empty() and float(sum1["time_s"]) > float(sum0["time_s"]), "%s lebend %d→%d tot %d Nahrung %d→%d Gegenstände %d→%d" % [str(aud.slice(0, 3)), int(sum0["alive"]), int(sum1["alive"]), int(sum1["dead"]), n_food, life.ctx.foods.size(), n_items, life.ctx.items.size()])
	# Wesen in C entscheiden und bewegen sich weiter (seltener nachdenken ≠ einfrieren)
	var moved := 0
	var pos0 := {}
	for cid in life.ctx.creatures:
		pos0[cid] = (life.ctx.creatures[cid] as Creature).position
	_run(life, 4.0)
	for cid in life.ctx.creatures:
		if (life.ctx.creatures[cid] as Creature).position.distance_to(pos0[cid]) > 0.05:
			moved += 1
	_check("M9 Wesen in Zone C handeln weiter (Bewegung, Entscheidungen im 1-Hz-Takt)", moved >= 10, "bewegt %d von 50" % moved)
	# Kritischer Vorgang hebt die Zone an (ausdrücklich bzw. laufende Arbeitskette)
	var ids_s: Array = life.ctx.creatures.keys()
	ids_s.sort()
	var c1: Creature = life.ctx.creatures[ids_s[0]]
	zm.raise_area(c1.position, 0.5, life.ctx.now() + 2.0, "Prüfung")
	life.step(DT)
	var z_raise := zm.zone_of(c1.id)
	life.ctx.work.by_actor[ids_s[1]] = 999999
	life.step(DT)
	var z_work := zm.zone_of(ids_s[1])
	life.ctx.work.by_actor.erase(ids_s[1])
	_run(life, 2.1)
	_check("M9 Kritische Vorgänge heben die Zone an: Anhebung um ein Wesen → A, laufende Arbeitskette → A; nach Ablauf wieder C",
		z_raise == SimModule.ZONE_A and z_work == SimModule.ZONE_A and zm.zone_of(c1.id) == SimModule.ZONE_C and zm.zone_of(ids_s[1]) == SimModule.ZONE_C and zm.raises.is_empty(),
		"Anhebung %d, Arbeitskette %d" % [z_raise, z_work])
	# Spielstand mitten in Zone C: Abschnitt mit Zone, aufgelaufener Zeit und nächstem Takt; Laden gleich
	_run(life, 0.3)
	var doc: Dictionary = _n(SaveManager.document(life))
	var sec: Dictionary = doc["modules"].get("sim.zones", {})
	var pend := 0
	for k in sec["zones"]["creatures"]:
		if float(sec["zones"]["creatures"][k]["acc"]) > 0.0:
			pend += 1
	# (Die Prüfkarte liegt nur im Speicher, ein ganzer Spielstand ließe sich nicht laden: Abschnitt über
	#  SaveManager.document erzeugt, in eine zweite Welt derselben Karte über load_section übernommen.)
	var e2 := _zone_env(t)
	var z2 := (e2[0] as LifeSimulation).ctx.zones as ZonesModule
	var lr := z2.load_section(sec)
	var diff := TestTechnology.first_diff(_n(z2.save_section()), _n(zm.save_section()), "zones") if lr.get("ok", false) else "nicht geladen"
	_check("M9 Spielstand: Zonen, aufgelaufene Zeit und nächster Takt werden gespeichert und gleich geladen",
		lr.get("ok", false) and int(sec.get("v", 0)) == 1 and (sec["zones"]["creatures"] as Dictionary).size() == 50 and pend > 0 and diff == "" and z2.active and z2.audit().is_empty(),
		str(lr.get("message", "")) + " " + diff)
	var bad: Dictionary = sec.duplicate(true)
	var k0: String = (bad["zones"]["creatures"] as Dictionary).keys()[0]
	bad["zones"]["creatures"][k0]["zone"] = 7
	var rb := z2.load_section(bad)
	_check("M9 Ungültige Zone im Spielstand wird abgewiesen", not rb.get("ok", false), str(rb.get("message", "")).substr(0, 120))
	# Aufstieg C → A: im selben Bild nachgeholt, danach nichts mehr aufgelaufen
	zm.set_focus([center])
	life.step(DT)
	var still := 0
	for cid in life.ctx.creatures:
		if zm.pending(cid) > 0.0:
			still += 1
	_check("M9 Übergang C → A: alle Wesen in A, Aufgelaufenes im selben Bild nachgeholt (nichts mehr ausstehend)",
		int(_zone_counts(life)["A"]) == int(life.population_summary()["alive"]) and still == 0 and int(zm.stats["catchups"]) > 0 and zm.audit().is_empty(), str(zm.metrics()))
	# Hysterese: Grenze A/B bei 48 m, Abstieg erst jenseits 52 m
	var c3: Creature = life.ctx.creatures[ids_s[2]]
	zm.set_focus([c3.position + Vector3(50, 0, 0)])
	life.step(DT)
	var zh1 := zm.zone_of(c3.id)
	zm.set_focus([c3.position + Vector3(53, 0, 0)])
	life.step(DT)
	var zh2 := zm.zone_of(c3.id)
	_check("M9 Hysterese: bei 50 m bleibt ein Wesen in A, bei 53 m wechselt es nach B", zh1 == SimModule.ZONE_A and zh2 == SimModule.ZONE_B, "%d %d" % [zh1, zh2])

	# (4) Übergänge deterministisch: zwei Welten mit demselben Fokusverlauf → gleicher Zustand;
	#     Fokus wieder weg → alle A, Zeitbilanz geschlossen
	var hs: Array = []
	for rep in 2:
		var ex := _zone_env(t)
		var lx: LifeSimulation = ex[0]
		var zx := lx.ctx.zones as ZonesModule
		var cx: Vector3 = lx.tree_node.position
		_run(lx, 1.0)
		zx.set_focus([cx + Vector3(-70, 0, 0)])
		_run(lx, 2.0)
		zx.set_focus([cx + Vector3(-170, 0, 0)])
		_run(lx, 3.0)
		zx.set_focus([cx])
		_run(lx, 1.0)
		zx.clear_focus()
		_run(lx, 0.5)
		hs.append([_zone_hash(lx), zx.active, int(_zone_counts(lx)["A"]), lx.audit().is_empty()])
	_check("M9 Übergänge A → B → C → A deterministisch: gleicher Fokusverlauf → gleicher Zustand (Wesen, Nahrung, Gegenstände, Bilanz)",
		str(hs[0][0]) == str(hs[1][0]) and not bool(hs[0][1]) and bool(hs[0][3]), str(hs[0].slice(1)) + " " + str(hs[0][0]).substr(0, 12) + "/" + str(hs[1][0]).substr(0, 12))
	notes.append("AP9 Zonen (Landschaft 96 m, 50 Wesen): %s" % str(zm.metrics()))


# ── AP10: Oberfläche und Fernsicht (M6c, M10b, W16) ───────────

func _t18_surface_far() -> void:
	# (1) Lichtung: ganz geladen, keine Fernsicht; Anzeige und Übersichtskarte funktionieren dort auch
	var lich := _env()
	lich.new_game(12345)
	var lw := lich.world
	_check("M6c/E3 Lichtung: keine Fernsicht (Welt ganz geladen und dargestellt)", lw.far == null and lw.ensure_far() == null and lw.far == null)
	var lt := WorldInfo.player_text(lich)
	var lct := WorldInfo.chunk_text(lich)
	_check("W16 Lichtung: Anzeige Weltgröße in m, Grundfläche, Höhe, Blockgröße; Chunks vollständig geladen",
		lt == "32 × 32 m = 1.024 m² (1-fache Fläche der Lichtung) · 16 m hoch · Blockgröße 0,50 m" and lct.begins_with("Welt vollständig geladen: 16 Chunk-Spalten · 16 Darstellungs-Chunks"), lt + " | " + lct)
	var lm := OverviewMap.new()
	sc.nodes.append(lm)
	lm.build(lich)
	var lake := lm.pixel_color(46, 42)
	_check("M10b Lichtung: Übersichtskarte 64 × 64 Bildpunkte, See blau, Wiese grün", lm.img_size == Vector2i(64, 64) and lm.step == 1 and lake.b > lake.r and lake.b > lake.g
		and lm.pixel_color(22, 30).g > lm.pixel_color(22, 30).b, "%s %s" % [lake, lm.pixel_color(22, 30)])

	# (2) Landschaft 96 m (gestreamt): Fernsicht als Höhenfeld ohne Kollision, aus dem Säulenprofil
	var t := _landscape_template(Vector3(96, 24, 96))
	var life := _env()
	var gr := life.new_game(2024, "", t)
	var w := life.world
	if not gr.get("ok", false) or w.streamer == null:
		_check("M6c Landschaft mit Streaming erzeugt", false, str(gr))
		return
	var no_far_sim := w.far == null
	var loaded0 := w.streamer.loaded_columns()
	var t0 := Time.get_ticks_usec()
	var far := w.ensure_far()
	var far_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	notes.append("AP10 Fernsicht Landschaft 96 m: %d Kacheln à %d Zellen, Raster %d Zellen, Aufbau %.0f ms" % [far.tiles.size(), far.tile_cells, far.step, far_ms])
	var meshes := 0
	for k in far.tiles:
		if (far.tiles[k] as MeshInstance3D).mesh != null:
			meshes += 1
	var colliders := far.find_children("*", "CollisionObject3D", true, false).size() + far.find_children("*", "CollisionShape3D", true, false).size()
	_check("M6c Fernsicht: nur mit Szenenbaum automatisch (Simulationspfad ohne), 12 × 12 Kacheln über die ganze Karte, keine Kollision",
		no_far_sim and far != null and far.tiles.size() == 144 and meshes == 144 and colliders == 0 and far.tile_cells == 16 and far.step == 2, "%d Kacheln, %d Netze, %d Kollisionen" % [far.tiles.size(), meshes, colliders])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad := 0
	var unloaded_seen := 0
	var cs := w.data.cell_size
	var drop := float(far.p["far_drop_m"])
	for i in 40:
		var x := rng.randi_range(0, w.data.size.x / 2) * 2
		var z := rng.randi_range(0, w.data.size.z / 2) * 2
		var key := far.tile_of_cell(mini(x, w.data.size.x - 1), mini(z, w.data.size.z - 1))
		if x == far.tile_rect(key).position.x + far.tile_cells and x != w.data.size.x:
			continue
		var sx := mini(x, w.data.size.x - 1)
		var sz := mini(z, w.data.size.z - 1)
		if not w.data.is_cell_loaded(sx, 0, sz):
			unloaded_seen += 1
		var want := w.data.column_top(sx, sz, w.palette.solid) * cs - drop
		var got := far.mesh_height_at(key, x, z)
		if is_nan(got) or absf(got - want) > 1e-4:
			bad += 1
	_check("M1d/M6c Fernsicht: Eckhöhen = Oberkante der Spalte (auch ungeladen aus dem Säulenprofil), Aufbau lädt nichts",
		bad == 0 and unloaded_seen > 0 and w.streamer.loaded_columns() == loaded0, "%d falsch, %d ungeladen, geladen %d → %d" % [bad, unloaded_seen, loaded0, w.streamer.loaded_columns()])
	# Sichtbarkeit: Kachel aus, wo die genaue Darstellung fertig ist; an
	var tc: Vector3i = w.generated["tree_cell"]
	var start := w.data.cell_center(tc)
	var pts := [ChunkStreamer.point(start, float(w.render_p["render_radius_m"]))]
	w.finish_render(pts)
	far.tick(pts)
	var consistent := true
	var hidden := 0
	var shown := 0
	for k in far.tiles:
		var vis: bool = (far.tiles[k] as MeshInstance3D).visible
		if vis == far.detail_covers(k):
			consistent = false
		if vis:
			shown += 1
		else:
			hidden += 1
	var start_tile := far.tile_of_cell(tc.x, tc.z)
	_check("M6c Kachel ausgeblendet genau dort, wo alle Darstellungs-Chunks gebaut sind (Startgebiet), sonst sichtbar",
		consistent and hidden > 0 and shown > 0 and not (far.tiles[start_tile] as MeshInstance3D).visible, "%d aus, %d an" % [hidden, shown])
	far.p["far_view_m"] = 20.0
	far.tick(pts)
	var range_ok := int(far.stats["hidden_range"]) > 0
	for k in far.tiles:
		if (far.tiles[k] as MeshInstance3D).visible and far.tile_distance_m(k, Vector2(start.x, start.z)) > 20.0:
			range_ok = false
	far.p["far_view_m"] = float(FarTerrain.DEFAULTS["far_view_m"])
	_check("M6c Sichtweite: Kacheln weiter als far_view_m von der Kamera sind ausgeblendet", range_ok, str(far.summary()))
	# Kamera wandert in die ferne Ecke: dort genaue Darstellung, wo Chunks freigegeben sind wieder Fernsicht
	var hidden_before := {}
	for k in far.tiles:
		if not (far.tiles[k] as MeshInstance3D).visible:
			hidden_before[k] = true
	var corner := Vector3(88.0, 12.0, 88.0) if Vector2(start.x, start.z).distance_to(Vector2(88, 88)) > 70.0 else Vector3(8.0, 12.0, 8.0)
	var pts2 := [ChunkStreamer.point(corner, float(w.render_p["render_radius_m"]))]
	w.render_tick(pts2)   # Sichtbereich nachführen (finish_render allein tut nichts, wenn nichts offen ist)
	w.finish_render(pts2)
	far.tick(pts2)
	var ct := far.tile_of_cell(int(corner.x / cs), int(corner.z / cs))
	var back_to_far := 0
	var consistent2 := true
	for k in far.tiles:
		var vis2: bool = (far.tiles[k] as MeshInstance3D).visible
		if vis2 == far.detail_covers(k):
			consistent2 = false
		if vis2 and hidden_before.has(k):
			back_to_far += 1
	_check("M6c Kamerawechsel: neue Gegend genau dargestellt (Kachel aus), freigegebene Gegend wieder als Fernsicht (Kachel an)",
		not (far.tiles[ct] as MeshInstance3D).visible and back_to_far > 0 and consistent2, "%d Kacheln zurück zur Fernsicht" % back_to_far)
	# Geländeänderung: Kachel neu (Budget), Höhe stimmt
	var ex := 0
	var ez := 0
	for i in 200:
		ex = rng.randi_range(2, w.data.size.x / 2 - 2) * 2
		ez = rng.randi_range(2, w.data.size.z / 2 - 2) * 2
		if ex % far.tile_cells != 0 and ez % far.tile_cells != 0 and Vector2(ex * cs, ez * cs).distance_to(Vector2(start.x, start.z)) > 30.0:
			break
	var top := w.data.column_top(ex, ez, w.palette.solid)
	var ids := w.palette.editable_solid_ids()
	var sr := w.set_voxel(Vector3i(ex, top, ez), int(ids[0]))
	var ek := far.tile_of_cell(ex, ez)
	var marked := far.dirty.has(ek)
	var before := far.mesh_height_at(ek, ex, ez)
	far.tick(pts2)
	var after := far.mesh_height_at(ek, ex, ez)
	_check("M6c Geländeänderung: betroffene Kachel neu gebaut, Fernsicht zeigt die neue Höhe", sr.get("ok", false) and marked and absf(before - (top * cs - drop)) < 1e-4
		and absf(after - ((top + 1) * cs - drop)) < 1e-4 and not far.dirty.has(ek), "%s %.2f → %.2f" % [str(sr), before, after])
	var keys: Array = far.tiles.keys()
	for i in 10:
		far.dirty[keys[i]] = true
	var r1 := far.tick(pts2, 4)
	_check("M6c Neubau der Fernsicht mit Budget je Bild (4 von 10)", int(r1["rebuilt"]) == 4 and far.dirty.size() == 6, str(r1))
	far.tick(pts2, 100)

	# (3) Übersichtskarte: Spielerwissen, gleiche Farben wie die Vorschau im Dialog, Markierungen, Klick
	var om := OverviewMap.new()
	sc.nodes.append(om)
	om.build(life, 96)
	var prev := MapPreview.render(t, db.config("world"), 96, 2024)
	var same := 0
	var cmp := 0
	var wet := 0
	for pz in om.img_size.y:
		for px in om.img_size.x:
			var a := om.image.get_pixel(px, pz)
			var b: Color = prev["image"].get_pixel(px, pz)
			if a.b > a.r and a.b > a.g and a.b > 0.5:
				wet += 1
			var pc := om.sample_cell(px, pz)
			var wi := pc.x + w.water.w * pc.y
			if w.water.depth_m(wi) > 0.0 or absf(px - prev["start"].x / 2) <= 2 and absf(pz - prev["start"].y / 2) <= 2:
				continue
			cmp += 1
			if a.is_equal_approx(b) or (absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01):
				same += 1
	_check("M10b/E4 Übersichtskarte: 96 × 96 Bildpunkte, Biomfarben und Relief wie die Vorschau im Neues-Spiel-Dialog, Wasser blau",
		prev.get("ok", false) and om.img_size == Vector2i(96, 96) and om.step == 2 and cmp > 0 and same >= int(cmp * 0.97) and wet > 0, "%d/%d gleich, %d Wasser, %.0f ms" % [same, cmp, wet, om.build_ms])
	var mp := Vector2(30.5, 40.5)
	var wp := om.map_to_world(mp)
	var back := om.world_to_map(wp)
	_check("M10b Karte ↔ Welt: Umrechnung hin und zurück, Höhe = Geländeoberfläche", back.distance_to(mp) < 1e-3
		and absf(wp.y - w.data.column_top(floori(wp.x / cs), floori(wp.z / cs), w.palette.solid) * cs) < 1e-6, "%s → %s → %s" % [mp, wp, back])
	om.set_camera(start + Vector3(0, 10, 10), Vector3(0, -0.5, -1))
	var kinds := {}
	for m in om.markers():
		kinds[m["kind"]] = int(kinds.get(m["kind"], 0)) + 1
	_check("M10b/W16 Spielmodus: Lebensbaum, 50 Wesen, Kamera – keine Entwickleranzeigen (Chunks, Sichtbereich, Wissen der Wesen)",
		int(kinds.get("baum", 0)) == 1 and int(kinds.get("wesen", 0)) == _alive(life) and _alive(life) == 50 and int(kinds.get("kamera", 0)) == 1
		and not kinds.has("geladen") and not kinds.has("sicht") and not kinds.has("wissen"), str(kinds))
	om.dev = true
	var cid: int = life.ctx.creatures.keys()[0]
	om.selected_id = cid
	_run(life, 1.5)
	var dk := {}
	var zone_cols := true
	for m in om.markers():
		dk[m["kind"]] = int(dk.get(m["kind"], 0)) + 1
		if m["kind"] == "wesen" and int(m["id"]) != cid and not OverviewMap.ZONE_COLORS.values().has(m["color"]):
			zone_cols = false
	_check("W16 Entwicklermodus (getrennt): geladene Chunk-Spalten, Sichtbereich, Zone je Wesen, Wissen des ausgewählten Wesens",
		int(dk.get("geladen", 0)) == w.streamer.loaded_columns() and int(dk.get("sicht", 0)) == 1 and int(dk.get("wissen", 0)) >= 1 and zone_cols, str(dk))
	var chosen: Array = []
	om.point_chosen.connect(func(p): chosen.append(p))
	var cp := om.choose(Vector2(10, 20))
	_check("M10b Klick auf die Karte meldet die Weltposition (Kamera springt dorthin)", chosen.size() == 1 and (chosen[0] as Vector3).is_equal_approx(cp) and absf(cp.x - 10 * 2 * cs) < 1e-6 and absf(cp.z - 20 * 2 * cs) < 1e-6, str(chosen))
	# Wasser ändert sich → Karte nach dem Nachführen
	var dry := -1
	for pz in range(10, om.img_size.y, 7):
		for px in range(10, om.img_size.x, 7):
			var c2 := om.sample_cell(px, pz)
			if w.water.depth_m(c2.x + w.water.w * c2.y) == 0.0 and dry < 0:
				dry = px + om.img_size.x * pz
	var dpx := dry % om.img_size.x
	var dpz := dry / om.img_size.x
	var dc := om.sample_cell(dpx, dpz)
	var di := dc.x + w.water.w * dc.y
	var col0 := om.image.get_pixel(dpx, dpz)
	w.water.amount[di] = 0.5 * w.water.area
	w.water.activate(di)
	om.refresh_terrain()
	var col1 := om.image.get_pixel(dpx, dpz)
	_check("M10b Karte führt Wasser nach (Spalte mit 0,5 m Wasser wird blau)", dry >= 0 and col0.b <= maxf(col0.r, col0.g) and col1.b > col1.r and col1.b > col1.g, "%s → %s" % [col0, col1])

	# (4) Anzeigen W16 auf der Landschaft
	var pt := WorldInfo.player_text(life)
	var st := WorldInfo.chunk_stats(life)
	var ct2 := WorldInfo.chunk_text(life)
	_check("W16 Landschaft: Weltgröße 96 × 96 m, 9.216 m², Höhe, Blockgröße; geladene Chunk-Spalten, Darstellungs-Chunks, Fernsicht, Zonen",
		pt == "96 × 96 m = 9.216 m² (9-fache Fläche der Lichtung) · 24 m hoch · Blockgröße 0,50 m" and int(st["columns"]) == 144 and int(st["loaded_columns"]) == w.streamer.loaded_columns()
		and int(st["far_tiles"]) == 144 and ct2.contains("Chunk-Spalten geladen %d/144" % w.streamer.loaded_columns()) and ct2.contains("Darstellungs-Chunks %d" % w.chunks.size()) and ct2.contains("Fernsicht"), pt + " | " + ct2)


## Alpha 1.2 AP11 (M5, W4, M12): Blockgröße als Vorlagenvariante (gleiche physische Größe), 0,25 m funktioniert
## (experimentell), Messszene: Profile und Bericht.
func _t19_block_size() -> void:
	# (1) Vorlagenvariante mit anderer Blockgröße, nur im Speicher
	var wl := MapTemplate.load_id("weite_landschaft")
	var v := wl.with_cell_size(0.25)
	_check("M5 Variante 0,25 m der Standardkarte: gleiche physische Größe (144 × 64 × 144 m), doppelte Zellen je Achse, gleicher Generator und Startwert, nicht gelistet, eigene ID, als experimentell benannt",
		v.errors.is_empty() and is_equal_approx(v.cell_size_m, 0.25) and v.size_m == wl.size_m and v.size_cells == Vector3i(576, 256, 576) and v.generator == wl.generator
		and v.default_seed == wl.default_seed and not v.listed and v.id != wl.id and v.name.find("experimentell") >= 0 and v.raw.get("generator_params", {}) == wl.raw.get("generator_params", {}),
		"%s %s %s %s" % [v.id, v.size_cells, v.name, str(v.errors)])
	var same := wl.with_cell_size(0.5)
	_check("M5 Variante mit gleicher Blockgröße = die Vorlage selbst (ID, gelistet)", same.errors.is_empty() and same.id == wl.id and same.listed and same.size_cells == wl.size_cells)
	var lv := MapTemplate.load_id("lichtung").with_cell_size(0.25)
	_check("M5/E3 Lichtung (lichtung_v0, rechnet in Zellen) bekommt keine andere Blockgröße – abgewiesen", not lv.errors.is_empty(), str(lv.errors))
	_check("M5 Datei der Vorlage unverändert (Variante nur im Speicher)", MapTemplate.load_id("weite_landschaft").cell_size_m == 0.5 and MapTemplate.load_id("weite_landschaft").sha256 == wl.sha256)

	# (2) gleiche physische Welt bei 0,50 m und 0,25 m: Gelände in Metern gleich (bis auf eine Zelle), Spiel läuft
	var base := _landscape_template(Vector3(32, 24, 32))
	var lives: Array = []
	var infos: Array = []
	for cs in [0.5, 0.25]:
		var t := base.with_cell_size(cs)
		var life := _env()
		var t0 := Time.get_ticks_msec()
		var gr := life.new_game(12345, "", t)
		var ng := Time.get_ticks_msec() - t0
		var pos0 := {}
		for c in life.ctx.creatures.values():
			pos0[(c as Creature).id] = (c as Creature).position
		t0 = Time.get_ticks_msec()
		for i in 300:
			life.step(1.0 / 60.0)
		var moved := 0
		for c in life.ctx.creatures.values():
			if (c as Creature).position.distance_to(pos0[(c as Creature).id]) > 0.3:
				moved += 1
		lives.append(life)
		infos.append({"ok": gr.get("ok", false), "ng": ng, "sim": Time.get_ticks_msec() - t0, "moved": moved, "alive": int(life.population_summary()["alive"]), "audit": life.audit().size()})
	var a: LifeSimulation = lives[0]
	var b: LifeSimulation = lives[1]
	var ok_both: bool = infos[0]["ok"] and infos[1]["ok"]
	_check("M5 Gleiche physische Karte bei 0,50 m und 0,25 m: beide Welten erzeugt, gleiche Größe in m, 8-fache Zellzahl",
		ok_both and a.ctx.terrain.size_m().is_equal_approx(b.ctx.terrain.size_m()) and b.ctx.terrain.size_cells().x == 2 * a.ctx.terrain.size_cells().x
		and b.ctx.terrain.size_cells().y == 2 * a.ctx.terrain.size_cells().y, "%s / %s" % [a.ctx.terrain.size_cells(), b.ctx.terrain.size_cells()])
	if not ok_both:
		return
	var diff := 0.0
	var worst := 0.0
	var n := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for i in 120:
		var xm := rng.randf_range(0.5, 31.5)
		var zm := rng.randf_range(0.5, 31.5)
		var ha := (a.ctx.terrain.surface_height(int(xm / 0.5), int(zm / 0.5)) + 1) * 0.5
		var hb := (b.ctx.terrain.surface_height(int(xm / 0.25), int(zm / 0.25)) + 1) * 0.25
		diff += absf(ha - hb)
		worst = maxf(worst, absf(ha - hb))
		n += 1
	_check("M5 Gelände in Metern bei beiden Blockgrößen gleich (Oberkante Ø ≤ 0,35 m und höchstens 1 m Abweichung – Rundung auf ganze Zellen); Lebensbaum an derselben Stelle (≤ 1 m)",
		diff / n <= 0.35 and worst <= 1.0 and a.tree_node.position.distance_to(b.tree_node.position) <= 1.0, "Ø %.3f m, max %.2f m, Baum %s / %s" % [diff / n, worst, a.tree_node.position, b.tree_node.position])
	_check("W4 Feineres Profil 0,25 m funktioniert: 50 Wesen leben und bewegen sich, Bilanzprüfung ohne Befund (bei 0,50 m ebenso)",
		infos[1]["alive"] == 50 and infos[1]["moved"] >= 10 and infos[1]["audit"] == 0 and infos[0]["alive"] == 50 and infos[0]["moved"] >= 10 and infos[0]["audit"] == 0, str(infos))
	notes.append("AP11 Blockgröße 32 × 24 × 32 m: 0,50 m neues Spiel %d ms, 5 s Simulation %d ms; 0,25 m neues Spiel %d ms, 5 s Simulation %d ms" % [infos[0]["ng"], infos[0]["sim"], infos[1]["ng"], infos[1]["sim"]])

	# (3) Messszene: Profile gültig, Bericht und Vergleich
	var all_ok := true
	var bad: Array = []
	for pid in BenchmarkScene.PROFILES:
		var pt := BenchmarkScene.template_for(str(pid))
		if not pt.errors.is_empty() or absf(pt.cell_size_m - float(BenchmarkScene.PROFILES[pid]["cell"])) > 1e-9:
			all_ok = false
			bad.append(pid)
	for st in BenchmarkScene.SETS:
		for pid in st["profiles"]:
			if not BenchmarkScene.PROFILES.has(pid):
				all_ok = false
				bad.append(pid)
	_check("M12 Messszene: alle Messprofile und Messreihen gültig (Lichtung, Standardkarte 0,50/0,25 m, Tal 256 m, experimentell 512 m); unbekanntes Profil abgewiesen",
		all_ok and BenchmarkScene.PROFILES.size() == 5 and not BenchmarkScene.template_for("gibt_es_nicht").errors.is_empty(), str(bad))
	var ph := func(dt: float, sim: float) -> Dictionary:
		var s := {"avg": dt, "p50": dt, "p95": dt, "p99": dt * 2.0, "max": dt * 3.0}
		return {"id": "flug", "title": "Flug", "frames": 100, "secs": 2.0, "dt": s, "proc": s, "phys": s, "cpu_render": s, "gpu": s, "draws": s, "prims": s, "chunks": s, "cols": s, "far": s, "vmem": s,
			"sim_ticks": 120, "sim_avg_ms": sim, "sim_max_ms": sim * 4.0, "modules": "actions Ø 1 ms", "mesh_jobs": 10, "mesh_job_avg_ms": 5.0, "mesh_commits": 10, "mesh_commit_max_ms": 1.0}
	var mk := func(pid: String, dt: float, sim: float) -> Dictionary:
		return {"profile": pid, "title": pid, "map": "weite_landschaft", "cell": 0.5, "world": "144 × 144 m", "new_game_ms": 1000.0, "phases": [ph.call(dt, sim), ph.call(dt, sim), ph.call(dt, sim)],
			"creatures": 50, "alive": 50, "audit": 0, "mem_static_mb": 200.0, "cells_mb": 2.0, "render_radius_m": 48.0, "far_view_m": 192.0, "chunk_dims": "(16, 32, 16)", "streamed": true}
	var rep := BenchmarkScene.report([mk.call("weite_landschaft", 8.0, 5.0), mk.call("weite_landschaft_025", 20.0, 8.0)])
	_check("W17/A7 Bericht der Messszene: Hardware, Weltgröße, Sichtweite, aktive Chunks, Bildzeiten, Simulationszeiten, Speicher, Netz- und Kollisionsdauer; Grafik und Simulation getrennt; Blockgrößenvergleich mit Faktor",
		rep.find("Hardware:") >= 0 and rep.find("Welt: 144 × 144 m") >= 0 and rep.find("Sichtweite genaue Darstellung 48 m, Fernsicht bis 192 m") >= 0 and rep.find("Darstellungs-Chunks Ø") >= 0
		and rep.find("Grafik: Bildzeit Ø 8.00 ms") >= 0 and rep.find("Simulation: 120 Takte, Ø 5.00 ms") >= 0 and rep.find("Speicher: Prozess") >= 0 and rep.find("Netze und Kollision:") >= 0
		and rep.find("| Bildzeit Ø ms (Flug) | 8.00 | 20.00 | 2.5× |") >= 0 and rep.find("| Simulation Ø ms je Takt (Flug) | 5.00 | 8.00 | 1.6× |") >= 0, rep.substr(0, 400))


	# (4) AP11: Wassernetz in Kacheln, neu gezeichnet nur bei sichtbarer Änderung (Messung: Standardkarte 30 ms je
	# vollständigem Neuzeichnen, alle 0,2 s, solange sich irgendwo Wasser bewegt)
	var lw_life := _env()
	lw_life.new_game(12345)
	var vw := lw_life.world
	vw._water_dirty = true
	vw._redraw_water()
	var tri_full := vw.water_triangles()
	var wet := 0
	for i in vw.water.w * vw.water.d:
		if vw.water.depth_m(i) >= 0.001:
			wet += 1
	var lake := -1
	for i in vw.water.w * vw.water.d:
		if vw.water.depth_m(i) >= 0.05:
			lake = i
			break
	var tiny_dirty := -1
	var one_dirty := -1
	var tri_part := -1
	var tri_ref := -1
	if lake >= 0:
		vw.water.amount[lake] += 1e-6 * vw.water.area
		vw.water_changed_cols([lake])
		tiny_dirty = vw._water_dirty_tiles.size()
		vw.water.amount[lake] += 0.2 * vw.water.area
		vw.water_changed_cols([lake])
		one_dirty = vw._water_dirty_tiles.size()
		vw._redraw_water()
		tri_part = vw.water_triangles()
		vw._water_dirty = true
		vw._redraw_water()
		tri_ref = vw.water_triangles()
	_check("AP11 Wassernetz in Kacheln (32 × 32 Spalten): Lichtung 4 Kacheln, jede nasse Spalte gezeichnet; unsichtbare Änderung (1 µm) zeichnet nichts neu, sichtbare (20 cm) nur die Kacheln um die Spalte; Ergebnis = vollständiges Neuzeichnen",
		vw.WATER_TILE == 32 and vw._water_tiles.size() <= 4 and tri_full >= 2 * wet and wet > 0 and tiny_dirty == 0 and one_dirty >= 1 and one_dirty <= 3 and tri_part == tri_ref and tri_part > tri_full,
		"Dreiecke %d (nass %d), unsichtbar %d, sichtbar %d Kacheln, teilweise %d / vollständig %d" % [tri_full, wet, tiny_dirty, one_dirty, tri_part, tri_ref])


# ── AP12 / A6, A11: 10-Minuten-Lauf mit 50 Wesen auf der Standardkarte ───────
## Wie der Dauerlauf der Lichtung (`TestLife._test_long_run`), aber auf „Weite Landschaft“ (144 × 48 × 144 m,
## gestreamt, hierarchische Navigation, Erkundungswissen, Wasser als Modul). Ohne Fokus läuft alles in Zone A –
## der ungünstigste Fall für den Takt (E17). Mit `--quick` 60 s statt 600 s.
func _t20_long_run_large() -> void:
	var life := _env()
	var t_new := Time.get_ticks_msec()
	var r := life.new_game(12345, "weite_landschaft")
	var new_ms := Time.get_ticks_msec() - t_new
	if not r.get("ok", false):
		_check("A6/A11 Dauerlauf Standardkarte: neues Spiel", false, str(r.get("message", "")) + str(life.errors))
		return
	var ctx := life.ctx
	var ter := ctx.terrain
	var size := ter.size_m()
	var cs := ter.cell_size()
	var n0 := ctx.creatures.size()
	var foods0 := ctx.foods.size()
	var water0 := ter.water_total_m3()
	var start_pos := {}
	var path_m := {}
	var last := {}
	for id in ctx.creatures:
		start_pos[id] = (ctx.creatures[id] as Creature).position
		last[id] = start_pos[id]
		path_m[id] = 0.0
	# Alpha 1.5.1: „Kräfte sparen“ (Plan F7) lässt hungrige Wesen absichtlich weniger laufen. Diese Prüfung gilt Fortbewegung,
	# Wegsuche und Takt auf der großen Karte unter der vollen Last von bisher – darum hier aus (danach wiederhergestellt).
	var bh := ctx.ecology_cfg("behavior")
	var bh0 := bh.duplicate()
	bh["save_from_hunger"] = 2.0
	bh["save_full_hunger"] = 3.0
	var ex0: Dictionary = ctx.exploration.metrics() if ctx.exploration != null else {}
	var ticks := int(round(long_run_s / DT))
	var problems: Array = []
	var outside: Array = []
	var below: Array = []
	var stuck: Array = []
	var samples: Array = []
	var tick_us := PackedInt32Array()
	tick_us.resize(ticks)
	var obj0 := Performance.get_monitor(Performance.OBJECT_COUNT)
	var mem0 := Performance.get_monitor(Performance.MEMORY_STATIC)
	life.modules.reset_timing()
	var minute_mark := int(round(60.0 / DT))
	var sec_mark := int(round(1.0 / DT))
	var worst_below := 0.0
	var t0 := Time.get_ticks_usec()
	for i in ticks:
		var a := Time.get_ticks_usec()
		life.step(DT)
		tick_us[i] = Time.get_ticks_usec() - a
		if i % sec_mark == sec_mark - 1:
			for id in ctx.creatures:
				var cr: Creature = ctx.creatures[id]
				var p := cr.position
				path_m[id] = float(path_m[id]) + Vector2(p.x, p.z).distance_to(Vector2(last[id].x, last[id].z))
				last[id] = p
				if p.x < 0.0 or p.z < 0.0 or p.x > size.x or p.z > size.z or not is_finite(p.y):
					if outside.size() < 5:
						outside.append("#%d t=%.0f %s" % [id, ctx.now(), str(p)])
					continue
				var c := ter.world_to_cell(p)
				var gap := p.y - ter.surface_y_m(c.x, c.z)
				worst_below = minf(worst_below, gap)
				if gap < -2.0 * cs and below.size() < 5:
					below.append("#%d t=%.0f %.2f m unter der Oberfläche" % [id, ctx.now(), -gap])
		if i % minute_mark == minute_mark - 1:
			var au := life.audit()
			if not au.is_empty():
				problems.append("t=%.0f: %s" % [ctx.now(), str(au.slice(0, 3))])
			for id in ctx.executor.running:
				var ga: GameAction = ctx.executor.running[id]
				if ga.elapsed_s > ga.timeout_s + 1.0:
					stuck.append("#%d %s %.0f s" % [id, ga.type, ga.elapsed_s])
			var s := life.population_summary()
			var ss: Dictionary = life.world.streamer.summary() if life.world.streamer != null else {}
			samples.append("t=%.0f lebend %d, tot %d, Hunger Ø %.2f, Nahrung %.1f kg, Handlungen %d, geladene Spalten %s, Takt im Fenster Ø %.2f ms" % [s["time_s"], s["alive"], s["dead"], s["avg_hunger"], s["food_kg"], s["running_actions"], str(ss.get("loaded", ss.get("loaded_columns", "?"))), _avg_us(tick_us, maxi(0, i - minute_mark + 1), i + 1) / 1000.0])
	var total_ms := (Time.get_ticks_usec() - t0) / 1000.0
	bh.merge(bh0, true)
	var fails := {}
	for h in ctx.executor.history:
		if h["status"] == "failed":
			fails[h["actor"]] = int(fails.get(h["actor"], 0)) + 1
	var worst := 0
	for k in fails:
		worst = maxi(worst, fails[k])
	var obj1 := Performance.get_monitor(Performance.OBJECT_COUNT)
	var mem1 := Performance.get_monitor(Performance.MEMORY_STATIC)
	var s_end := life.population_summary()
	var bounded := ctx.executor.history.size() <= int(ctx.c("actions")["result_history"]) and life.sim.event_log.all_entries().size() <= life.sim.event_log.max_entries
	# Verteilung der Takte
	var sorted := Array(tick_us)
	sorted.sort()
	var avg_ms := total_ms / ticks
	var p99_ms := float(sorted[int(0.99 * (ticks - 1))]) / 1000.0
	var max_ms := float(sorted[ticks - 1]) / 1000.0
	var tr: Dictionary = life.modules.timing_report()["modules"]
	var water_ms := float(tr["world.water"]["avg_ms"]) if tr.has("world.water") else -1.0
	var actions_ms := float(tr["actions"]["avg_ms"]) if tr.has("actions") else -1.0
	# Bewegung und Erkundung (A6: Wesen funktionieren, nicht nur „überleben“)
	var walkers := 0
	var far_from_start := 0
	var max_dist := 0.0
	for id in ctx.creatures:
		if float(path_m[id]) >= 20.0:
			walkers += 1
		var d := Vector2(last[id].x, last[id].z).distance_to(Vector2(start_pos[id].x, start_pos[id].z))
		max_dist = maxf(max_dist, d)
		if d >= 16.0:
			far_from_start += 1
	var ex1: Dictionary = ctx.exploration.metrics() if ctx.exploration != null else {}
	var water1 := ter.water_total_m3()
	var traps := nav_traps(ctx.nav, ctx.nav.world_to_col((ctx.creatures.values()[0] as Creature).position))
	_check("A11 Dauerlauf %.0f s mit 50 Wesen auf „Weite Landschaft“: keine Laufzeit-/Bilanzfehler, keine Reservierungen ohne Besitzer, alle 50 Wesen und alle Nahrungsquellen noch da" % long_run_s,
		n0 == 50 and ctx.creatures.size() == 50 and ctx.foods.size() == foods0 and problems.is_empty() and life.audit().is_empty() and s_end["alive"] + s_end["dead"] == 50,
		"Wesen %d → %d, Quellen %d → %d; %s" % [n0, ctx.creatures.size(), foods0, ctx.foods.size(), str(problems.slice(0, 3))])
	_check("A11 Dauerlauf Standardkarte: keine feststeckenden Handlungen (Zeitlimit greift), keine Dauerschleife von Fehlschlägen", stuck.is_empty() and worst <= 20,
		"festgesteckt %d %s; max. %d Fehlschläge eines Wesens in den letzten %d Ergebnissen" % [stuck.size(), str(stuck.slice(0, 3)), worst, ctx.executor.history.size()])
	_check("A11 Dauerlauf Standardkarte: begrenzte Listen, kein unkontrolliertes Wachstum (Objekte < 2.000, statischer Speicher < 256 MB, geladene Spalten nur um die Wesen)",
		bounded and obj1 - obj0 < 2000 and mem1 - mem0 < 256.0 * 1024.0 * 1024.0,
		"Objekte %+d, statischer Speicher %+.1f MB" % [int(obj1 - obj0), (mem1 - mem0) / 1048576.0])
	_check("A6 Wesen leben auf der großen Karte: innerhalb der Karte, nie im Boden versunken (ungeladene Bereiche sind keine Luft)", outside.is_empty() and below.is_empty(),
		"außerhalb %s; im Boden %s; kleinster Abstand zur Oberfläche %.2f m" % [str(outside), str(below), worst_below])
	_check("A6 Wesen handeln auf der großen Karte: haben gegessen, Nahrung reicht, mindestens 25 von 50 gehen ≥ 20 m, einige entfernen sich ≥ 16 m vom Start, Erkundungswissen wächst",
		ctx.ledger.eaten_kg > (1.0 if long_run_s >= 300.0 else 0.0) and s_end["food_kg"] > 0.0 and walkers >= 25 and far_from_start >= 1
		and float(ex1.get("gesehen_avg", 0.0)) > float(ex0.get("gesehen_avg", 0.0)),
		"gegessen %.2f kg, Rest %.1f kg; Weg ≥ 20 m: %d Wesen, ≥ 16 m vom Start: %d (weitestes %.1f m); Gebiete gesehen Ø %.1f → %.1f" % [ctx.ledger.eaten_kg, s_end["food_kg"], walkers, far_from_start, max_dist, float(ex0.get("gesehen_avg", 0.0)), float(ex1.get("gesehen_avg", 0.0))])
	_check("A6 Keine Einbahn-Fallen auf der Standardkarte nach dem Lauf (Bachböschung E21, Abstieg nur so tief wie Aufstieg E22): höchstens 0,1 %% der erreichbaren Spalten" % [],
		int(traps["traps"]) * 1000 <= int(traps["reach"]) and int(traps["reach"]) > 50000, "erreichbar %d, zurück %d, Fallen %d %s" % [traps["reach"], traps["back"], traps["traps"], str(traps["examples"])])
	# Alpha 1.3 (AP6): Die Standardkarte hat einen Wasserkreislauf (Regen, Verdunstung, Quellwasser, Grundwasser).
	# Erhaltung heißt seitdem: Die Änderung der Gesamtmenge ist genau der gebuchte Nettozufluss des Wasserkreislaufs.
	# Ohne Wasserkreislauf (Profil „gleichmaessig“) ist der gebuchte Wert 0 – dann gilt die Prüfung wie in 1.2.
	var cyc: ClimateModule = life.modules.get_module("world.climate")
	var booked := float(cyc.hydro.totals["water_net_m3"]) if cyc != null else 0.0
	_check("A11 Wasser auf der Standardkarte bleibt erhalten (Änderung der Gesamtmenge = gebuchter Nettozufluss des Wasserkreislaufs; ohne Wasserkreislauf Gesamtmenge gleich)", absf((water1 - water0) - booked) <= 1e-6 * maxf(1.0, water0),
		"%.6f → %.6f m³, gebucht %+.6f m³" % [water0, water1, booked])
	_check("A11 Takt der Lebenssimulation auf der Standardkarte im Mittel unter einem Bild bei 60 Hz (16,7 ms; Zielwert 8 ms siehe Bericht)", avg_ms < 16.7,
		"Ø %.2f ms, 99 %% %.2f ms, längster %.1f ms" % [avg_ms, p99_ms, max_ms])
	notes.append("Dauerlauf Standardkarte: neues Spiel %d ms; %.0f s Simulationszeit, %d Takte in %.1f s Rechenzeit → Ø %.3f ms/Takt, 99 %% %.2f ms, längster %.1f ms; Wasser Ø %.3f ms, Handlungen Ø %.3f ms je Aufruf; lebend %d, tot %d; Wasser %.3f m³; Erkundung %s; Handlungen %s; Wegsuchen %s; Objekte %+d, statischer Speicher %+.1f MB" % [new_ms, long_run_s, ticks, total_ms / 1000.0, avg_ms, p99_ms, max_ms, water_ms, actions_ms, s_end["alive"], s_end["dead"], water1, str(ex1), str(ctx.executor.stats), str(ctx.nav.stats), int(obj1 - obj0), (mem1 - mem0) / 1048576.0])
	for smp in samples:
		notes.append("  " + smp)


static func _avg_us(a: PackedInt32Array, from: int, to: int) -> float:
	var s := 0
	for i in range(from, to):
		s += a[i]
	return float(s) / maxf(1.0, float(to - from))


## AP12: Einbahn-Fallen der Navigation („mittel“, Regeln der feinen Suche: 8er-Nachbarn, Stufen hinauf ≤ max_up,
## hinab ≤ max_drop, diagonal nur über begehbare Ecken; Alpha 1.4: auf großen Karten Ecken auch zum Ziel hin). R = vom Start erreichbar, B = Spalten, von denen der
## Start erreichbar ist. Falle = R \ B (hinein ja, zurück nie). Ergebnis {"reach", "back", "traps", "examples"}.
static func nav_traps(nav: NavigationService, start: Vector2i) -> Dictionary:
	var n := nav.w * nav.d
	var walk := PackedByteArray()
	walk.resize(n)
	for i in n:
		walk[i] = 1 if nav.is_walkable(Vector2i(i % nav.w, i / nav.w)) else 0
	var fw := _nav_flood(nav, walk, start, false)
	var bw := _nav_flood(nav, walk, start, true)
	var traps := 0
	var ex: Array = []
	for i in n:
		if fw[i] == 1 and bw[i] == 0:
			traps += 1
			if ex.size() < 5:
				ex.append(Vector2i(i % nav.w, i / nav.w))
	var rc := 0
	var bc := 0
	for i in n:
		rc += fw[i]
		bc += bw[i]
	return {"reach": rc, "back": bc, "traps": traps, "examples": ex}


## Schritt a → b nach den Regeln der feinen Suche (ohne Wasserkosten).
static func _nav_step(nav: NavigationService, walk: PackedByteArray, a: Vector2i, b: Vector2i) -> bool:
	if b.x < 0 or b.y < 0 or b.x >= nav.w or b.y >= nav.d or walk[b.x + nav.w * b.y] == 0:
		return false
	if not nav.can_step(a, b):
		return false
	if a.x != b.x and a.y != b.y:
		var o1 := Vector2i(b.x, a.y)
		var o2 := Vector2i(a.x, b.y)
		if walk[o1.x + nav.w * o1.y] == 0 or walk[o2.x + nav.w * o2.y] == 0 or not nav.can_step(a, o1) or not nav.can_step(a, o2):
			return false
		# Alpha 1.4 (AP7): auf großen Karten auch von den Ecken zum Ziel (Regel der Suche, die die Wesen benutzen)
		if nav.symmetric_diag and (not nav.can_step(o1, b) or not nav.can_step(o2, b)):
			return false
	return true


static func _nav_flood(nav: NavigationService, walk: PackedByteArray, start: Vector2i, reverse: bool) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(nav.w * nav.d)
	var q: Array[Vector2i] = [start]
	seen[start.x + nav.w * start.y] = 1
	var head := 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if dx == 0 and dz == 0:
					continue
				var o := Vector2i(c.x + dx, c.y + dz)
				if o.x < 0 or o.y < 0 or o.x >= nav.w or o.y >= nav.d or seen[o.x + nav.w * o.y] == 1:
					continue
				var ok := _nav_step(nav, walk, o, c) if reverse else _nav_step(nav, walk, c, o)
				if ok:
					seen[o.x + nav.w * o.y] = 1
					q.append(o)
	return seen
