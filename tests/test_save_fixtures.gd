class_name TestSaveFixtures
extends RefCounted
## Echte Prüflinge der Vorversionen ab Alpha 1.5.1 (HANDOVER Abschnitt 3 Regel 9): je Version drei Spielstände aus deren
## unverändertem Code (Lichtung, Lichtung im Jahreslauf, Seenland). Jede neue Version ergänzt eine Zeile in FIXTURES.
## Geprüft: lädt ohne Migration der Formatversion, kein Spawner-Aufruf, geladener Zustand = Datei, läuft ohne Befund weiter.

const DT := 1.0 / 60.0
const FIXTURES := [["alpha-1.5.1", "alpha151"], ["alpha-1.6", "alpha16"], ["alpha-1.7", "alpha17"], ["alpha-1.8", "alpha18"], ["alpha-1.9", "alpha19"], ["alpha-1.10", "alpha110"]]
## Zusätzliche Prüflinge einer Version mit Inhalten, die das normale Spiel selten erzeugt.
## alpha17_einbau: Kupfer-, Stein- und Holzteile in Wesen, Haltungen dazu (Bewunderung, Abscheu), aufgenommenes Merkmal.
## alpha18_steinzeit: Feuersteinkern und Abschlag, Schnur, Korb, Leiter in einem Schacht, Bemalung, offener Bedarf, Einträge der Chronik.
## alpha19_tiere: Kadaver, geschabte Häute, Körperhülle am Körper, Bogen, Sehnenschnur, Kupfer im Lebensbaum, Bissgefahr, Stelle ohne Weg, überspültes Ufer.
## alpha110_feuer: brennende Feuerstelle, Fackel in der Hand, glimmendes Holz unter Erde (Holzkohle, Asche), brennendes Gras, angegarte Portion,
## Verbrennung, gebrochener Ast, ruhendes Vorhaben ohne Weg.
const EXTRA := [["alpha-1.7", "alpha17", "save_v6_alpha17_einbau.json", "lichtung_jahreslauf", "Einbauten"],
	["alpha-1.8", "alpha18", "save_v6_alpha18_steinzeit.json", "lichtung_jahreslauf", "Steinzeit"],
	["alpha-1.9", "alpha19", "save_v6_alpha19_tiere.json", "lichtung_jahreslauf", "Tiere"],
	["alpha-1.10", "alpha110", "save_v6_alpha110_feuer.json", "lichtung_jahreslauf", "Feuer"]]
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
	for ex in EXTRA:
		if only != "" and not str(ex[1]).contains(only):
			continue
		print("  Prüfling: %s (%.1f s)" % [str(ex[2]), Time.get_ticks_msec() / 1000.0])
		_one(sc, db, str(ex[0]), str(ex[2]), str(ex[3]), str(ex[4]))
		sc.cleanup()
	return results


## Einbauten und Haltungen eines Dokuments: {Wesen: [Einbauten], "haltung": {Wesen>Wesen: Art}} – aus Datei bzw. Schnappschuss.
static func _marks(creatures: Array) -> Dictionary:
	var out := {"inlays": {}, "haltung": {}}
	for c in creatures:
		var cid := int(c.get("id", 0))
		var inl: Array = []
		for part in (c.get("plan", {}) as Dictionary).get("parts", []):
			if str(part.get("function", "")) == "einlage" or str(part.get("function", "")) == "prothese" or str(part.get("status", "")) == "replaced":
				inl.append(TestWorldLarge._n(part))
		if not inl.is_empty():
			out["inlays"][cid] = inl
		var rel: Dictionary = (c.get("mind", {}) as Dictionary).get("relations", {})
		for o in rel:
			var rg: Dictionary = (rel[o] as Dictionary).get("regard", {})
			if str(rg.get("cat", "")) != "":
				out["haltung"]["%d>%s" % [cid, str(o)]] = str(rg["cat"])
	return out


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Prüflinge] " + name, "ok": ok, "detail": detail})


func _one(sc: MindScenarios, db: DefinitionDB, version: String, file: String, map_id: String, extra: String = "") -> void:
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
	var label := "%s, %s%s" % [version, map_id, " (%s)" % extra if extra != "" else ""]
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
		if extra == "Einbauten":
			var ma := _marks(raw["creatures"])
			var mb := _marks(snap["creatures"])
			_check("Spielstand %s: Einbauten und Haltungen (Bewunderung, Abscheu) wie gespeichert" % label,
				not (ma["inlays"] as Dictionary).is_empty() and not (ma["haltung"] as Dictionary).is_empty() and TestTechnology.first_diff(ma, mb, "") == "",
				"%d Wesen mit Einbauten, %d Haltungen; %s" % [(ma["inlays"] as Dictionary).size(), (ma["haltung"] as Dictionary).size(), TestTechnology.first_diff(ma, mb, "")])
		if extra == "Steinzeit":
			var sd: Array = []
			for k2 in ["chronicle", "ladders"]:
				var d2 := TestTechnology.first_diff(TestWorldLarge._n(raw.get(k2)), TestWorldLarge._n(snap.get(k2)), k2)
				if d2 != "":
					sd.append(d2)
			var painted := 0
			var needs := 0
			for c in snap["creatures"]:
				painted += 1 if not (c.get("mind", {}).get("social", {}).get("paint", {}) as Dictionary).is_empty() else 0
				needs += 1 if not (c.get("mind", {}).get("tech", {}).get("needs", {}) as Dictionary).is_empty() else 0
			_check("Spielstand %s: Chronik (%d Einträge), Leiter mit senkrechtem Weg (%d), Bemalung (%d) und offener Bedarf (%d) wie gespeichert" % [label, life.ctx.chronicle.entries.size(), life.ctx.nav.links.size(), painted, needs],
				sd.is_empty() and life.ctx.chronicle.entries.size() >= 3 and life.ctx.ladders.size() == 1 and not life.ctx.nav.links.is_empty() and painted >= 1 and needs >= 1, "; ".join(sd).substr(0, 300))
		if extra == "Feuer":
			var fd: Array = []
			for k3 in ["burning", "burnt", "cells", "fire_book", "smolders", "hours_since_rain"]:
				var d3 := TestTechnology.first_diff(TestWorldLarge._n(raw.get(k3)), TestWorldLarge._n(snap.get(k3)), k3)
				if d3 != "":
					fd.append(d3)
			var torch := 0
			var burned := 0
			var rests := 0
			for id in life.ctx.creatures:
				var cr: Creature = life.ctx.creatures[id]
				torch += int(cr.held_object_id != 0 and life.ctx.fire.burning.has(cr.held_object_id))
				burned += int(cr.health.damage_of("torso") > 0.0)
				rests += int(not cr.no_way.is_empty())
			var half := 0
			for iid in life.ctx.items:
				var ck: float = (life.ctx.items[iid] as FoodItem).cooked
				half += int(ck > 0.0 and ck < 1.0)
			_check("Spielstand %s: Feuer wie gespeichert (%d brennende Stücke, %d brennende Rasterzellen, Holzkohle und Asche gebucht), Fackel in der Hand (%d), Verbrennung (%d), angegarte Portion (%d), ruhendes Vorhaben (%d)" % [label, life.ctx.fire.burning.size(), life.ctx.fire.cells.size(), torch, burned, half, rests],
				fd.is_empty() and life.ctx.fire.burning.size() >= 6 and life.ctx.fire.cells.size() >= 1 and torch == 1 and burned >= 1 and half >= 1 and rests == 1, "; ".join(fd).substr(0, 300))
		for i in int(round(5.0 / DT)):
			life.step(DT)
		var problems := life.audit()
		_check("Spielstand %s: läuft 5 s weiter ohne Befund der Konsistenzprüfung" % label, problems.is_empty(), "; ".join(problems).substr(0, 300))
	TestClimate._remove_with_backups(path)
