class_name TestClimate
extends RefCounted
## Abnahmetests Alpha 1.3 – Zeit, Himmel und Klima (Plan und Aufgabenliste: docs/plan_alpha_1_3.md).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP0: ECHTE Spielstände aus Alpha 1.2 (Format 6, vor jeder Codeänderung von 1.3 erzeugt) bleiben ladbar
## und laufen mit dem Klimaprofil „gleichmaessig“ weiter (Plan E1).

const DT := 1.0 / 60.0
## [Datei, Bezeichnung, Kartenvorlage]
const FIXTURES_12 := [["save_v6_alpha12.json", "normales Spiel", "lichtung"], ["save_v6_alpha12_werkstatt.json", "Testwerkstatt", "lichtung"],
	["save_v6_alpha12_werkzeugkette.json", "Werkzeugkette mitten in einer Kette", "lichtung"], ["save_v6_alpha12_waldtal.json", "Landschaft Waldtal", "waldtal"]]
const LANDSCAPE_MAPS := ["weite_landschaft", "waldtal", "seenland", "huegelland", "tal_256", "experimentell_512"]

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
	for f in [_t01_calendar, _t02_profiles, _t03_new_game, _t04_save_date, _t05_fixtures_alpha12]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Klima-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		f.call()
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Zeit, Himmel, Klima] " + name, "ok": ok, "detail": detail})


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


func _calendar(overrides: Dictionary = {}) -> GameCalendar:
	var cal := GameCalendar.new()
	var c: Dictionary = (db.config("climate").get("calendar", {}) as Dictionary).duplicate(true)
	for k in overrides:
		c[k] = overrides[k]
	cal.setup(db.config("life").get("day_night", {}), c)
	return cal


static func _remove_with_backups(path: String) -> void:
	for ext in ["", ".bak", ".v6.vor_migration"]:
		if FileAccess.file_exists(path + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ext))


# ── AP1 / A1, M1a: Kalender ───────────────────────

func _t01_calendar() -> void:
	var cal := _calendar()
	var dn := DayNightSystem.new()
	dn.setup(db.config("life"))
	_check("A1 Kalender: Vorgabe 4 Jahreszeiten × 8 Spieltage = 32 Tage je Jahr, Jahr = 19.200 s; Spielbeginn = Jahr 1, Frühling, Tag 1",
		cal.days_per_year() == 32 and cal.season_count() == 4 and is_equal_approx(cal.year_length_s(), 19200.0) and cal.year(0.0) == 1
		and cal.season_name(0.0) == "Frühling" and cal.day_of_season(0.0) == 1 and cal.day_index(0.0) == 0 and cal.date_text(0.0) == "Jahr 1 · Frühling, Tag 1",
		cal.date_text(0.0))
	# Mittag jedes Tages über drei Jahre: Tag → Jahreszeit → Jahr ohne Lücke und ohne Sprung
	var bad := ""
	for d in 96:
		var t := cal.time_at(d, 0.5)
		if cal.day_index(t) != d or cal.day_of_year(t) != d % 32 or cal.year(t) != d / 32 + 1 or cal.season_index(t) != (d % 32) / 8 or cal.day_of_season(t) != d % 8 + 1:
			bad = "Tag %d: %s" % [d, str(cal.date(t))]
			break
	_check("A1 Kalender: Tag → Jahreszeit → Jahr über 3 Jahre (96 Spieltage) lückenlos", bad == "", bad)
	var names: Array = []
	for s in 4:
		names.append(cal.season_name(cal.time_at(s * 8 + 3, 0.5)))
	var t_mid := cal.time_at(8, 0.0)      # Mitternacht zwischen Frühling Tag 8 und Sommer Tag 1
	var t_year := cal.time_at(32, 0.0)    # Mitternacht zwischen Jahr 1 und Jahr 2
	_check("A1 Kalender: Reihenfolge Frühling, Sommer, Herbst, Winter; Wechsel der Jahreszeit und des Jahres um Mitternacht",
		names == ["Frühling", "Sommer", "Herbst", "Winter"]
		and cal.date_text(t_mid - 1.0) == "Jahr 1 · Frühling, Tag 8" and cal.date_text(t_mid + 1.0) == "Jahr 1 · Sommer, Tag 1"
		and cal.date_text(t_year - 1.0) == "Jahr 1 · Winter, Tag 8" and cal.date_text(t_year + 1.0) == "Jahr 2 · Frühling, Tag 1",
		"%s | %s → %s | %s → %s" % [str(names), cal.date_text(t_mid - 1.0), cal.date_text(t_mid + 1.0), cal.date_text(t_year - 1.0), cal.date_text(t_year + 1.0)])
	# Jahresanteil: 0 am Frühlingsanfang, ¼ am Sommeranfang, stetig steigend, Sprung nur am Jahreswechsel
	var yf_ok := absf(cal.year_fraction(cal.time_at(0, 0.0))) < 1e-9 and absf(cal.year_fraction(cal.time_at(8, 0.0)) - 0.25) < 1e-9 \
		and absf(cal.year_fraction(cal.time_at(16, 0.0)) - 0.5) < 1e-9 and absf(cal.year_fraction(cal.time_at(40, 0.0)) - 0.25) < 1e-9
	var prev := -1.0
	var mono := true
	for i in 320:
		var yf := cal.year_fraction(cal.time_at(0, 0.0) + (float(i) + 0.5) * 60.0)   # ein Jahr in Schritten von 60 s
		if yf <= prev or yf < 0.0 or yf >= 1.0:
			mono = false
		prev = yf
	_check("A1 Kalender: Jahresanteil 0 am Frühlingsanfang, ¼ am Sommeranfang, ½ am Herbstanfang; innerhalb des Jahres streng steigend in [0, 1)", yf_ok and mono,
		"Start %s" % str(cal.year_fraction(0.0)))
	# Dieselbe Tageszählung wie DayNightSystem (eine Quelle der Wahrheit): 500 feste Zufallszeiten über 5 Jahre
	var rng := RandomNumberGenerator.new()
	rng.seed = 1303
	var same := true
	for i in 500:
		var t := rng.randf() * 5.0 * cal.year_length_s()
		if cal.day_index(t) + 1 != dn.day_number(t):
			same = false
	_check("A1 Kalender zählt Tage wie DayNightSystem.day_number (500 Zeiten über 5 Jahre)", same)
	# Konfigurierbar: 3 Jahreszeiten × 5 Tage, Spielbeginn am 7. Tag des Jahres
	var c2 := _calendar({"days_per_season": 5, "seasons": ["Regenzeit", "Trockenzeit", "Kühle Zeit"], "start_day_of_year": 6})
	_check("M1a Kalender konfigurierbar: 3 Jahreszeiten × 5 Tage = 15 Tage; Spielbeginn am 7. Tag des Jahres = Trockenzeit, Tag 2; Jahr 2 nach 9 Tagen",
		c2.days_per_year() == 15 and c2.date_text(0.0) == "Jahr 1 · Trockenzeit, Tag 2" and c2.date_text(c2.time_at(9, 0.5)) == "Jahr 2 · Regenzeit, Tag 1"
		and absf(c2.year_fraction(c2.time_at(0, 0.0)) - 6.0 / 15.0) < 1e-9, "%s | %s" % [c2.date_text(0.0), c2.date_text(c2.time_at(9, 0.5))])
	# Ungültige Angaben: abgewiesen, nichts übernommen
	var c3 := _calendar()
	var e1 := c3.setup(db.config("life").get("day_night", {}), {"days_per_season": 0})
	var e2 := c3.setup(db.config("life").get("day_night", {}), {"seasons": []})
	var e3 := c3.setup(db.config("life").get("day_night", {}), {"seasons": ["Frühling", ""], "days_per_season": 3})
	var e4 := c3.setup(db.config("life").get("day_night", {}), {"start_day_of_year": -1})
	_check("M1a Kalender: ungültige Werte (0 Tage, keine Jahreszeit, leerer Name, negativer Starttag) werden abgewiesen und nicht übernommen",
		e1.size() == 1 and e2.size() == 1 and e3.size() == 1 and e4.size() == 1 and c3.days_per_year() == 32 and c3.season_names == ["Frühling", "Sommer", "Herbst", "Winter"],
		str(e1 + e2 + e3 + e4))


# ── AP1 / E1: Klimaprofile ────────────────────────

func _t02_profiles() -> void:
	var cl: Dictionary = db.config("climate")
	var profs: Dictionary = cl.get("profiles", {})
	_check("E1 Klimadefinition: Profile „gleichmaessig“ (ohne Jahreszeiten) und „jahreslauf“ (mit); Vorgabe ohne Angabe = „gleichmaessig“",
		profs.has("gleichmaessig") and profs.has("jahreslauf") and not bool(profs["gleichmaessig"].get("seasons", true)) and bool(profs["jahreslauf"].get("seasons", false))
		and str(cl.get("default_profile", "")) == "gleichmaessig" and "res://data/config/climate.json" in SaveSchema.DEFINITION_FILES, str(profs.keys()))
	var dn := DayNightSystem.new()
	dn.setup(db.config("life"))
	dn.setup_climate(cl)
	var t3 := dn.calendar.time_at(2, 0.5)
	var legacy_ok := dn.profile == "gleichmaessig" and not dn.seasons and dn.date_text(0.0) == "Tag 1" and dn.date_text(t3) == "Tag 3"
	var e_ok := dn.apply_profile("jahreslauf", {})
	var year_ok := e_ok.is_empty() and dn.seasons and dn.profile == "jahreslauf" and dn.date_text(t3) == "Jahr 1 · Frühling, Tag 3"
	var e_bad := dn.apply_profile("gibt_es_nicht", {})
	var e_cal := dn.apply_profile("gleichmaessig", {"calendar": {"days_per_season": 0}})
	_check("E1 Profil wählen: „gleichmaessig“ zeigt „Tag N“ wie bisher, „jahreslauf“ zeigt Jahr, Jahreszeit und Tag; unbekanntes Profil und ungültiger Kalender werden abgewiesen, der Zustand bleibt",
		legacy_ok and year_ok and e_bad.size() == 1 and e_cal.size() == 1 and dn.profile == "jahreslauf" and dn.calendar.days_per_year() == 32,
		"%s | %s" % [str(e_bad), str(e_cal)])
	var e_over := dn.apply_profile("jahreslauf", {"calendar": {"days_per_season": 4}})
	_check("E1 Eine Vorlage darf Kalenderwerte überschreiben (4 Tage je Jahreszeit → Jahr 16 Tage)", e_over.is_empty() and dn.calendar.days_per_year() == 16 and dn.date_text(dn.calendar.time_at(4, 0.5)) == "Jahr 1 · Sommer, Tag 1")
	# Kartenvorlagen: jede nennt ein definiertes Profil; Lichtung gleichmäßig, Landschaften im Jahreslauf
	var all := {}
	var undefined: Array = []
	for t in MapTemplate.list_all(true):
		var mt: MapTemplate = t
		all[mt.id] = mt
		var p := mt.climate_profile if mt.climate_profile != "" else str(cl.get("default_profile", ""))
		if not profs.has(p):
			undefined.append(mt.id)
	var land_ok := true
	for id in LANDSCAPE_MAPS:
		if not all.has(id) or (all[id] as MapTemplate).climate_profile != "jahreslauf":
			land_ok = false
	var li: MapTemplate = all.get("lichtung", null)
	var lj: MapTemplate = all.get("lichtung_jahreslauf", null)
	var listed: Array = []
	for t in MapTemplate.list_all():
		listed.append((t as MapTemplate).id)
	_check("E1 Kartenvorlagen: jede nennt ein definiertes Klimaprofil; „Lichtung (klein, wie v0.6)“ = gleichmaessig; alle Landschaftskarten = jahreslauf",
		undefined.is_empty() and land_ok and li != null and li.climate_profile == "gleichmaessig", "ohne Profil: %s" % str(undefined))
	_check("E1 Neue Vorlage „Lichtung im Jahreslauf“: gelistet nach der Lichtung, gleiche Größe und gleicher Generator, Profil jahreslauf",
		lj != null and lj.errors.is_empty() and lj.climate_profile == "jahreslauf" and li != null and lj.size_cells == li.size_cells and lj.generator == li.generator
		and lj.default_seed == li.default_seed and listed.size() >= 2 and listed[0] == "lichtung" and listed[1] == "lichtung_jahreslauf", str(listed))
	var bad := MapTemplate.new()
	bad.id = "klima_falsch"
	bad.raw = (li.raw as Dictionary).duplicate(true) if li != null else {}
	bad.raw["id"] = "klima_falsch"
	bad.raw["climate"] = "jahreslauf"
	bad._read()
	_check("E1 Kartenvorlage mit „climate“ als Text statt Objekt wird abgewiesen", not bad.errors.is_empty(), str(bad.errors))


# ── AP1 / E1, M1b: neues Spiel ────────────────────

func _t03_new_game() -> void:
	var seed_v := int(db.config("world").get("seed", 12345))
	var a := _env()
	var ra := a.new_game(seed_v)
	var b := _env()
	var rb := b.new_game(seed_v, "lichtung_jahreslauf")
	var both: bool = ra.get("ok", false) and rb.get("ok", false)
	_check("E1 Neues Spiel „Lichtung“: Profil gleichmaessig, Anzeige „Tag 1“; Gelände bitgleich mit v0.6.1 (SHA-256 b54f3496…)",
		both and a.ctx.day_night.profile == "gleichmaessig" and not a.ctx.day_night.seasons and a.ctx.day_night.date_text(a.ctx.now()) == "Tag 1" and a.base_hash.begins_with("b54f34964bfa264b"),
		a.base_hash.substr(0, 16) if both else str(ra) + str(rb))
	_check("E1 Neues Spiel „Lichtung im Jahreslauf“: dasselbe Gelände, Profil jahreslauf, Spielbeginn Jahr 1 · Frühling, Tag 1",
		both and b.base_hash == a.base_hash and b.ctx.day_night.profile == "jahreslauf" and b.ctx.day_night.seasons and b.ctx.day_night.date_text(b.ctx.now()) == "Jahr 1 · Frühling, Tag 1"
		and b.ctx.creatures.size() == a.ctx.creatures.size(), b.ctx.day_night.date_text(b.ctx.now()) if both else "")
	if both:
		_run(b, 2.0)
		var s := b.population_summary()
		var tm: TimeModule = b.modules.get_module("time.sky")
		var m := tm.metrics()
		_check("M1b Datum in der Übersicht und in den Messwerten des Moduls „time.sky“ (Datum, Jahreszeit, Profil)",
			str(s.get("date", "")) == "Jahr 1 · Frühling, Tag 1" and str(m.get("datum", "")) == "Jahr 1 · Frühling, Tag 1" and str(m.get("jahreszeit", "")) == "Frühling" and str(m.get("profil", "")) == "jahreslauf",
			"%s | %s" % [str(s.get("date", "")), str(m)])
	# A8: gleicher Startwert → gleicher Zustand (zwei unabhängige Spiele, je 8 s)
	if both:
		var b2 := _env()
		var rb2 := b2.new_game(seed_v, "lichtung_jahreslauf")
		_run(b, 6.0)
		if rb2.get("ok", false):
			_run(b2, 8.0)
		var da := TestTechnology.first_diff(TestWorldLarge._n(SaveManager.snapshot(b).get("creatures")), TestWorldLarge._n(SaveManager.snapshot(b2).get("creatures")), "creatures")
		_check("A8 Determinismus: zwei Spiele „Lichtung im Jahreslauf“ mit gleichem Startwert haben nach 8 s denselben Zustand der Wesen und dasselbe Datum",
			rb2.get("ok", false) and da == "" and b.ctx.now() == b2.ctx.now() and b.ctx.day_night.date_text(b.ctx.now()) == b2.ctx.day_night.date_text(b2.ctx.now()), da.substr(0, 200))
	# Unbekanntes Profil in einer Vorlage: neues Spiel wird abgewiesen, nichts wird erzeugt
	var li := MapTemplate.load_id("lichtung")
	var t := MapTemplate.new()
	t.id = "klima_unbekannt"
	t.raw = li.raw.duplicate(true)
	t.raw["id"] = "klima_unbekannt"
	t.raw["climate"] = {"profile": "tropisch_gibt_es_nicht"}
	t._read()
	var c := _env()
	var rc := c.new_game(seed_v, "", t)
	_check("E1 Vorlage mit unbekanntem Klimaprofil: neues Spiel wird mit klarer Meldung abgewiesen, keine Wesen erzeugt",
		t.errors.is_empty() and not rc.get("ok", false) and c.ctx.creatures.is_empty() and str(rc.get("message", "")).contains("Klimaprofil"), str(rc.get("message", "")).substr(0, 200))


# ── AP1 / A7 (Datum), A8: Spielstand ──────────────

func _t04_save_date() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var seed_v := int(db.config("world").get("seed", 12345))
	var path := "user://saves/_test_klima_datum.json"
	_remove_with_backups(path)
	var a := _env()
	var ra := a.new_game(seed_v, "lichtung_jahreslauf")
	if not ra.get("ok", false):
		_check("A7 Datum im Spielstand", false, str(ra))
		return
	_run(a, 3.0)
	var sv := SaveManager.save(a, path)
	var text := FileAccess.get_file_as_string(path)
	var doc: Dictionary = JSON.parse_string(text.substr(text.find("\n") + 1))
	var sec: Dictionary = doc.get("modules", {}).get("time.sky", {})
	_check("A7 Spielstand: Abschnitt „time.sky“ trägt Klimaprofil und Kalenderwerte dieser Welt",
		sv["ok"] and int(sec.get("v", 0)) == 1 and str(sec.get("climate_profile", "")) == "jahreslauf" and int(sec.get("calendar", {}).get("days_per_season", 0)) == 8
		and (sec.get("calendar", {}).get("seasons", []) as Array).size() == 4, str(sec))
	var b := _env()
	var rb := SaveManager.load_into(b, path)
	_check("A7 Laden: Datum, Uhrzeit, Profil und Kalender wie beim Speichern",
		rb["ok"] and b.ctx.day_night.profile == "jahreslauf" and b.ctx.day_night.seasons and b.ctx.now() == a.ctx.now()
		and b.ctx.day_night.date_text(b.ctx.now()) == a.ctx.day_night.date_text(a.ctx.now()) and b.ctx.day_night.clock_text(b.ctx.now()) == a.ctx.day_night.clock_text(a.ctx.now())
		and JSON.stringify(b.ctx.day_night.calendar.to_dict()) == JSON.stringify(a.ctx.day_night.calendar.to_dict()), str(rb.get("message", "")).substr(0, 160))
	# Die Welt behält ihren eigenen Kalender, auch wenn die Datei andere Werte trägt als die heutige Vorgabe
	var doc2: Dictionary = doc.duplicate(true)
	doc2["modules"]["time.sky"]["calendar"]["days_per_season"] = 5
	doc2["modules"]["time.sky"]["calendar"]["start_day_of_year"] = 12
	var p2 := "user://saves/_test_klima_datum2.json"
	_remove_with_backups(p2)
	_write_doc(p2, doc2)
	var c := _env()
	var rc := SaveManager.load_into(c, p2)
	_check("A7 Der Kalender gehört zur Welt: Spielstand mit 5 Tagen je Jahreszeit und Spielbeginn am 13. Tag des Jahres lädt mit diesem Kalender (Herbst, Tag 3)",
		rc["ok"] and c.ctx.day_night.calendar.days_per_year() == 20 and c.ctx.day_night.date_text(c.ctx.now()) == "Jahr 1 · Herbst, Tag 3",
		(c.ctx.day_night.date_text(c.ctx.now()) if rc["ok"] else str(rc.get("message", "")).substr(0, 200)))
	var doc3: Dictionary = doc.duplicate(true)
	doc3["modules"]["time.sky"]["climate_profile"] = "gibt_es_nicht"
	var p3 := "user://saves/_test_klima_datum3.json"
	_remove_with_backups(p3)
	_write_doc(p3, doc3)
	var d := _env()
	var rd := SaveManager.load_into(d, p3)
	_check("A7 Spielstand mit unbekanntem Klimaprofil wird mit klarer Meldung abgewiesen (nicht stillschweigend ersetzt)",
		not rd["ok"] and str(rd.get("message", "")).contains("Klimaprofil"), str(rd.get("message", "")).substr(0, 200))
	for p in [path, p2, p3]:
		_remove_with_backups(p)


## Schreibt ein Format-6-Dokument mit gültiger Kopfzeile (wie SaveManager.save).
static func _write_doc(path: String, doc: Dictionary) -> void:
	var text := JSON.stringify(doc, "", true, true)
	var header := {"magic": SaveSchema.MAGIC, "format_version": SaveSchema.FORMAT_VERSION, "sha256": SaveSchema.sha256_text(text), "bytes": text.to_utf8_buffer().size()}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(header) + "\n" + text)
	f.close()


# ── AP0 / Q1, E1: Spielstände aus Alpha 1.2 ───────

func _t05_fixtures_alpha12() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	for fx in FIXTURES_12:
		var label := str(fx[1])
		var path := "user://saves/_test_alpha12_%s.json" % label.replace(" ", "_")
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
		_check("Q1 Spielstand Alpha 1.2 (%s, echter Prüfling Format 6): lädt; Datei ohne Abschnitt „time.sky“; bei Migration Original unverändert gesichert; Spawner nicht aufgerufen" % label,
			r["ok"] and int(head["format_version"]) == 6 and str(raw["game_version"]) == "alpha-1.2" and not doc["modules"].has("time.sky") and backup_ok
			and PopulationSpawner.spawn_calls == calls and str(doc["meta"]["map_id"]) == str(fx[2]), str(r.get("message", "")).substr(0, 220))
		if not r["ok"]:
			_remove_with_backups(path)
			continue
		var ctx := life.ctx
		var hint := false
		for n in r.get("plans", []):
			if str(n).contains("gleichmäßig"):
				hint = true
		_check("E1 Spielstand Alpha 1.2 (%s): läuft mit Klimaprofil „gleichmaessig“ weiter (Vorlage „%s“), mit Hinweis im Ladeprotokoll; Zeit und Tag wie gespeichert" % [label, str(fx[2])],
			ctx.day_night.profile == "gleichmaessig" and not ctx.day_night.seasons and hint and ctx.now() == float(doc["modules"]["core"]["time_s"])
			and ctx.day_night.date_text(ctx.now()) == "Tag %d" % ctx.day_night.day_number(ctx.now()),
			"%s | %s" % [ctx.day_night.profile, str(r.get("plans", []))])
		var snap := SaveManager.snapshot(life)
		var diffs: Array = []
		for k in ["foods", "items", "ledger", "material_pieces", "assemblies", "heaters", "storages", "structures", "social", "interventions", "communication", "workshop"]:
			var d := TestTechnology.first_diff(TestWorldLarge._n(raw.get(k)), TestWorldLarge._n(snap.get(k)), k)
			if d != "":
				diffs.append(d)
		_check("Q1 Spielstand Alpha 1.2 (%s): geladener Zustand = Datei (Nahrung, Gegenstände, Bilanz, Material, Lager, Bauwerke, Soziales, Gespräche)" % label, diffs.is_empty(), "; ".join(diffs).substr(0, 300))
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
		_check("Q1 Spielstand Alpha 1.2 (%s): läuft 5 s weiter ohne Befund der Konsistenzprüfung" % label, problems.is_empty() and alive2 <= alive and alive2 >= alive - 1, "; ".join(problems).substr(0, 200))
		_remove_with_backups(path)
