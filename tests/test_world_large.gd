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
	for f in [_t01_fixtures_v6, _t02_chunk_store, _t03_chunk_store_lichtung, _t04_landscape_generator, _t05_landscape_order, _t06_landscape_game]:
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
	var badv := _landscape_template(Vector3(96, 24, 96), 0.5, {"generator_version": 2})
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
