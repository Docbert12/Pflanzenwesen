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
	for f in [_t01_calendar, _t02_profiles, _t03_new_game, _t04_save_date, _t05_fixtures_alpha12, _t06_sun, _t07_sun_in_game, _t08_moon, _t09_stars, _t10_temperature, _t11_temperature_in_game, _t12_weather, _t13_weather_in_game, _t14_water_cycle, _t14b_calm_lake, _t15_organisms, _t16_sky_view, _t17_sky_awareness, _t18_time_lapse, _t19_tides]:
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
	life.sim.settings["fixed_population"] = true      # Alpha 1.6 (D21): diese Prüfungen gelten ausdrücklich für 50 Wesen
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
	_check("E1 Neue Vorlage „Lichtung im Jahreslauf“: gelistet nach den Spielkarten und vor den Messvorlagen (Standardkarte bleibt an zweiter Stelle), gleiche Größe und gleicher Generator wie die Lichtung, Profil jahreslauf",
		lj != null and lj.errors.is_empty() and lj.climate_profile == "jahreslauf" and li != null and lj.size_cells == li.size_cells and lj.generator == li.generator
		and lj.default_seed == li.default_seed and listed.size() >= 3 and listed[0] == "lichtung" and listed[1] == "weite_landschaft"
		and listed.find("lichtung_jahreslauf") > listed.find("huegelland") and listed.find("lichtung_jahreslauf") < listed.find("tal_256"), str(listed))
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
		and (sec.get("calendar", {}).get("seasons", []) as Array).size() == 4 and float(sec.get("sky", {}).get("latitude_deg", 0.0)) == 50.0
		and float(sec.get("sky", {}).get("axial_tilt_deg", 0.0)) == 23.44, str(sec))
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


# ── AP2 / A2, M3a, E3: Sonnenstand ────────────────

func _sky(lat: float = 50.0) -> SkyModel:
	var sk := SkyModel.new()
	var d: Dictionary = (db.config("climate").get("sky", {}) as Dictionary).duplicate(true)
	d["latitude_deg"] = lat
	sk.setup(d)
	return sk


static func _legacy_light(tod: float) -> float:
	return maxf(0.0, sin(TAU * (tod - 0.25)))


func _t06_sun() -> void:
	var sk := _sky(50.0)
	var summer := sk.day_length_h(0.25)
	var winter := sk.day_length_h(0.75)
	var spring := sk.day_length_h(0.0)
	var autumn := sk.day_length_h(0.5)
	_check("A2 Tageslänge auf 50° Breite: Winter (7,9 h) kürzer als Tagundnachtgleiche (12 h) kürzer als Sommer (16,1 h)",
		absf(summer - 16.15) < 0.05 and absf(winter - 7.85) < 0.05 and absf(spring - 12.0) < 1e-6 and absf(autumn - 12.0) < 1e-6 and winter < spring and spring < summer,
		"Sommer %.2f h, Winter %.2f h, Frühling %.2f h, Herbst %.2f h" % [summer, winter, spring, autumn])
	var eq := _sky(0.0)
	var pol := _sky(70.0)
	var south := _sky(-50.0)
	var eq_ok := true
	for i in 32:
		if absf(eq.day_length_h(float(i) / 32.0) - 12.0) > 1e-6:
			eq_ok = false
	_check("M3a Breite wirkt: am Äquator immer 12 h; auf 70° Polartag im Sommer und Polarnacht im Winter; auf −50° sind die Jahreszeiten vertauscht",
		eq_ok and pol.day_fraction(0.25) == 1.0 and pol.day_fraction(0.75) == 0.0 and absf(south.day_length_h(0.25) - winter) < 1e-6 and absf(south.day_length_h(0.75) - summer) < 1e-6,
		"70°: Sommer %.1f h, Winter %.1f h" % [pol.day_length_h(0.25), pol.day_length_h(0.75)])
	_check("M3a Mittagshöhe = 90° − Breite + Deklination: Sommer 63,44°, Tagundnachtgleiche 40°, Winter 16,56°; Mitternacht unter dem Horizont",
		absf(sk.elevation_deg(0.25, 0.5) - 63.44) < 1e-6 and absf(sk.elevation_deg(0.0, 0.5) - 40.0) < 1e-6 and absf(sk.elevation_deg(0.75, 0.5) - 16.56) < 1e-6
		and sk.elevation_deg(0.25, 0.0) < 0.0 and sk.elevation_deg(0.75, 0.0) < 0.0,
		"%.3f° / %.3f° / %.3f°" % [sk.elevation_deg(0.25, 0.5), sk.elevation_deg(0.0, 0.5), sk.elevation_deg(0.75, 0.5)])
	# Auf- und Untergang liegen symmetrisch um den Mittag; dort steht die Sonne am Horizont
	var rise_ok := true
	for yf in [0.0, 0.1, 0.25, 0.4, 0.6, 0.75, 0.9]:
		var r := sk.sunrise_tod(yf)
		var u := sk.sunset_tod(yf)
		if absf((r + u) * 0.5 - 0.5) > 1e-9 or absf(sk.sin_elevation(yf, r)) > 1e-9 or absf(sk.sin_elevation(yf, u)) > 1e-9 or sk.sin_elevation(yf, 0.5) <= 0.0:
			rise_ok = false
	_check("M3a Sonnenaufgang und -untergang symmetrisch um den Mittag, Sonnenhöhe dort 0° (7 Tage des Jahres)", rise_ok,
		"Winter: Aufgang %.4f, Untergang %.4f" % [sk.sunrise_tod(0.75), sk.sunset_tod(0.75)])
	# E3: Tagundnachtgleiche auf 50° = der Tag bis Alpha 1.2 (gleiche Lichtkurve)
	var worst := 0.0
	var in_range := true
	for i in 400:
		var tod := (float(i) + 0.5) / 400.0
		worst = maxf(worst, absf(sk.light(0.0, tod) - _legacy_light(tod)))
		worst = maxf(worst, absf(sk.light(0.5, tod) - _legacy_light(tod)))
		for yf in [0.125, 0.25, 0.75]:
			var l := sk.light(yf, tod)
			if l < 0.0 or l > 1.0:
				in_range = false
	_check("E3 Tagundnachtgleiche auf 50° Breite = Lichtkurve bis Alpha 1.2 (400 Tageszeiten, Abweichung < 1e-12); Licht immer in 0…1",
		worst < 1e-12 and in_range, "größte Abweichung %s" % str(worst))
	var d_spring := sk.daily_light(0.0)
	var d_summer := sk.daily_light(0.25)
	var d_winter := sk.daily_light(0.75)
	_check("E3 Lichtsumme des Tages: Tagundnachtgleiche = bisheriger Tag (1/π); Sommer mehr, Winter etwa 30 % davon; Sommermittag gesättigt (1,0), Wintermittag 0,44",
		absf(d_spring - 1.0 / PI) < 1e-4 and d_summer > d_spring * 1.3 and d_winter > d_spring * 0.27 and d_winter < d_spring * 0.33
		and sk.light(0.25, 0.5) == 1.0 and absf(sk.light(0.75, 0.5) - 0.4434) < 1e-3,
		"Frühling %.4f, Sommer %.4f (%.0f %%), Winter %.4f (%.0f %%)" % [d_spring, d_summer, d_summer / d_spring * 100.0, d_winter, d_winter / d_spring * 100.0])
	notes.append("AP2 Sonne auf 50° Breite: Tageslicht Sommer %.2f h, Winter %.2f h; Lichtsumme je Tag relativ zum bisherigen Tag: Sommer %.0f %%, Winter %.0f %%" % [summer, winter, d_summer / d_spring * 100.0, d_winter / d_spring * 100.0])
	# Himmelsrichtung: Aufgang im Osten (−X), Mittag im Süden (+Z), Untergang im Westen (+X); im Sommer geht die Sonne nördlich von Osten auf
	var v_noon := sk.sun_vector(0.0, 0.5)
	var v_rise := sk.sun_vector(0.0, 0.25)
	var v_set := sk.sun_vector(0.0, 0.75)
	_check("M3b Sonnenrichtung: Aufgang im Osten (−X), Mittag im Süden (+Z), Untergang im Westen (+X); im Sommer Aufgang nördlich von Osten, im Winter südlich",
		absf(sk.azimuth_deg(0.0, 0.25) + 90.0) < 1e-6 and absf(sk.azimuth_deg(0.0, 0.5)) < 1e-6 and absf(sk.azimuth_deg(0.0, 0.75) - 90.0) < 1e-6
		and v_noon.z > 0.0 and absf(v_noon.x) < 1e-9 and v_rise.x < -0.99 and v_set.x > 0.99 and absf(v_noon.length() - 1.0) < 1e-9
		and sk.azimuth_deg(0.25, sk.sunrise_tod(0.25)) < -90.0 and sk.azimuth_deg(0.75, sk.sunrise_tod(0.75)) > -90.0,
		"Aufgang Sommer %.1f°, Winter %.1f°" % [sk.azimuth_deg(0.25, sk.sunrise_tod(0.25)), sk.azimuth_deg(0.75, sk.sunrise_tod(0.75))])
	var e := SkyModel.check({"latitude_deg": 91.0}) + SkyModel.check({"axial_tilt_deg": -1.0}) + SkyModel.check({"full_light_elevation_deg": 0.0})
	_check("M3a Ungültige Himmelswerte (Breite 91°, Achsneigung −1°, Sättigungshöhe 0°) werden abgewiesen", e.size() == 3, str(e))
	# DayNightSystem: gleichmäßig = alte Formel bitgleich; Jahreslauf = Sonnenstand; Tagesabschnitte folgen Auf- und Untergang
	var dn := DayNightSystem.new()
	dn.setup(db.config("life"))
	dn.setup_climate(db.config("climate"))
	var cal := dn.calendar
	var rng := RandomNumberGenerator.new()
	rng.seed = 1304
	var legacy_same := true
	for i in 500:
		var t := rng.randf() * 3.0 * cal.year_length_s()
		if dn.light(t) != _legacy_light(dn.time_of_day(t)) or dn.day_length_h(t) != 12.0:
			legacy_same = false
	var leg_phase := [dn.phase_name(cal.time_at(24, 0.3)), dn.phase_name(cal.time_at(24, 0.5)), dn.phase_name(cal.time_at(24, 0.7)), dn.phase_name(cal.time_at(24, 0.9))]
	_check("E1 Profil „gleichmaessig“: Licht bitgleich nach der Formel bis Alpha 1.2 (500 Zeiten über 3 Jahre), immer 12 h, Tagesabschnitte wie bisher",
		legacy_same and leg_phase == ["Morgen", "Tag", "Abend", "Nacht"], str(leg_phase))
	dn.apply_profile("jahreslauf", {"sky": {"latitude_deg": 50.0}})
	var noon_spring := dn.light(cal.time_at(0, 0.5))
	var noon_summer := dn.light(cal.time_at(8, 0.5))
	var noon_winter := dn.light(cal.time_at(24, 0.5))
	var win_phase := [dn.phase_name(cal.time_at(24, 0.3)), dn.phase_name(cal.time_at(24, 0.36)), dn.phase_name(cal.time_at(24, 0.5)), dn.phase_name(cal.time_at(24, 0.62)), dn.phase_name(cal.time_at(24, 0.72))]
	var sum_phase := [dn.phase_name(cal.time_at(8, 0.1)), dn.phase_name(cal.time_at(8, 0.2)), dn.phase_name(cal.time_at(8, 0.3)), dn.phase_name(cal.time_at(8, 0.8)), dn.phase_name(cal.time_at(8, 0.9))]
	_check("M3a Profil „jahreslauf“ (50°): Mittagslicht Frühling ≈ 1, Sommer 1, Winter 0,45 (Mittag des ersten Wintertags); Wintertag 07:12 noch Nacht, Sommertag 02:24 Nacht, 04:48 schon Morgen, 19:12 noch Abend",
		absf(noon_spring - 1.0) < 2e-3 and noon_summer == 1.0 and absf(noon_winter - 0.4463) < 2e-3
		and win_phase == ["Nacht", "Morgen", "Tag", "Abend", "Nacht"] and sum_phase == ["Nacht", "Morgen", "Tag", "Abend", "Nacht"]
		and absf(dn.day_length_h(cal.time_at(8, 0.5)) - 16.15) < 0.06 and absf(dn.day_length_h(cal.time_at(24, 0.5)) - 7.85) < 0.06,
		"Winter %s | Sommer %s | Licht %.3f / %.3f / %.3f" % [str(win_phase), str(sum_phase), noon_spring, noon_summer, noon_winter])
	var r_noon := dn.sun_rotation_deg(cal.time_at(24, 0.5))
	var r_sum := dn.sun_rotation_deg(cal.time_at(8, 0.5))
	var r_night := dn.sun_rotation_deg(cal.time_at(24, 0.0))
	_check("M3b Darstellung: Wintersonne mittags flach (≈ 17° → lange Schatten), Sommersonne steil (≈ 63°), Mittag aus Süden; nachts bleibt die Lichtrichtung knapp über dem Horizont",
		absf(r_noon.x + 16.56) < 0.3 and absf(r_sum.x + 63.44) < 0.3 and absf(r_noon.y) < 1.0 and r_night.x == -4.0,
		"Winter %s, Sommer %s, Nacht %s" % [str(r_noon), str(r_sum), str(r_night)])


# ── AP2 / X1, M3b: Sonne im Spiel ─────────────────

## Vorlage im Speicher: Gelände der Lichtung, Profil „jahreslauf“, Spielbeginn am Tag `start_day` des Jahres.
func _season_template(tid: String, start_day: int) -> MapTemplate:
	var li := MapTemplate.load_id("lichtung_jahreslauf")
	var t := MapTemplate.new()
	t.id = tid
	t.raw = li.raw.duplicate(true)
	t.raw["id"] = tid
	t.raw["listed"] = false
	t.raw["climate"] = {"profile": "jahreslauf", "calendar": {"start_day_of_year": start_day}}
	t._read()
	return t


func _light_energy(life: LifeSimulation) -> float:
	var sum := 0.0
	for cid in life.ctx.creatures:
		sum += float((life.ctx.creatures[cid] as Creature).metabolism.totals["light_energy_j"])
	return sum


func _t07_sun_in_game() -> void:
	var seed_v := int(db.config("world").get("seed", 12345))
	var secs := 180.0     # 07:12 bis 14:24 Uhr Spielzeit
	var su := _env()
	var wi := _env()
	var r1 := su.new_game(seed_v, "", _season_template("pruef_sommer", 8))
	var r2 := wi.new_game(seed_v, "", _season_template("pruef_winter", 24))
	if not (r1.get("ok", false) and r2.get("ok", false)):
		_check("X1 Sonne im Spiel", false, str(r1) + str(r2))
		return
	var start_ok := su.ctx.day_night.date_text(0.0) == "Jahr 1 · Sommer, Tag 1" and wi.ctx.day_night.date_text(0.0) == "Jahr 1 · Winter, Tag 1" \
		and su.ctx.day_night.light(0.0) > 0.5 and wi.ctx.day_night.light(0.0) == 0.0
	_run(su, secs)
	_run(wi, secs)
	var e_su := _light_energy(su)
	var e_wi := _light_energy(wi)
	_check("M3b Spielbeginn im Sommer bzw. Winter (Vorlage mit start_day_of_year): um 07:12 scheint im Sommer die Sonne, im Winter ist es dunkel", start_ok,
		"%s Licht %.2f | %s Licht %.2f" % [su.ctx.day_night.date_text(0.0), su.ctx.day_night.light(0.0), wi.ctx.day_night.date_text(0.0), wi.ctx.day_night.light(0.0)])
	_check("M3b Photosynthese nutzt das neue Licht: 50 Wesen nehmen am Sommervormittag (07:12–14:24) deutlich mehr Lichtenergie auf als am Wintervormittag",
		e_su > 0.0 and e_wi > 0.0 and e_wi < e_su * 0.5, "Sommer %.0f J, Winter %.0f J (%.0f %%)" % [e_su, e_wi, e_wi / maxf(e_su, 1.0) * 100.0])
	notes.append("AP2 Lichtenergie von 50 Wesen in %.0f s ab Spielbeginn (07:12): Sommer %.0f J, Winter %.0f J (%.0f %%)" % [secs, e_su, e_wi, e_wi / maxf(e_su, 1.0) * 100.0])
	# X1: Licht ist nur ein Energieeintrag – die Energiebilanz jedes Wesens geht auf, die Masse ändert sich durch Licht nicht
	var worst := 0.0
	var stats_ok := true
	for life in [su, wi]:
		for cid in life.ctx.creatures:
			var cr: Creature = life.ctx.creatures[cid]
			worst = maxf(worst, absf(cr.metabolism.energy_balance_error()))
			if absf(float(cr.stats.get("light_j", 0.0)) - float(cr.metabolism.totals["light_energy_j"])) > 1e-6 * maxf(1.0, float(cr.stats.get("light_j", 0.0))):
				stats_ok = false
	_check("X1 Sonnenlicht ist ein Energieeintrag: Energiebilanz jedes Wesens geht auf (Sommer und Winter), aufgenommenes Licht = gebuchte Lichtenergie; Konsistenzprüfung ohne Befund",
		worst < 1e-6 and stats_ok and su.audit().is_empty() and wi.audit().is_empty(), "größter Bilanzfehler %s J" % str(worst))


# ── AP3 / A3, M4: Mond ────────────────────────────

func _dn_year() -> DayNightSystem:
	var dn := DayNightSystem.new()
	dn.setup(db.config("life"))
	dn.setup_climate(db.config("climate"))
	dn.world_seed = 12345
	dn.apply_profile("jahreslauf", {"sky": {"latitude_deg": 50.0}})
	return dn


func _t08_moon() -> void:
	var sk := _sky(50.0)
	var dn := _dn_year()
	var cal := dn.calendar
	# Periodisch: nach 8 Spieltagen dieselbe Phase; über einen Umlauf Neumond → Vollmond → Neumond
	var per_ok := true
	var rng := RandomNumberGenerator.new()
	rng.seed = 1305
	for i in 200:
		var t := rng.randf() * 3.0 * cal.year_length_s()
		if absf(wrapf(dn.moon_phase(t + 8.0 * cal.day_length_s) - dn.moon_phase(t), -0.5, 0.5)) > 1e-9:
			per_ok = false
	var names: Array = []
	for d in 8:
		names.append(dn.moon_phase_name(cal.time_at(d, 0.0)))
	_check("A3 Mondphasen periodisch: Umlauf 8 Spieltage (200 Zeiten über 3 Jahre); an acht Mitternächten die acht Phasen von Neumond über Vollmond zurück",
		per_ok and names == SkyModel.MOON_PHASE_NAMES and names[0] == "Neumond" and names[4] == "Vollmond", str(names))
	var season_start := true
	for s_i in 8:
		if dn.moon_phase_name(cal.time_at(s_i * 8, 0.0)) != "Neumond" or dn.moon_phase_name(cal.time_at(s_i * 8 + 4, 0.0)) != "Vollmond":
			season_start = false
	_check("M4 Vier Mondumläufe je Jahr: jede Jahreszeit beginnt mit Neumond und hat in ihrer Mitte Vollmond (2 Jahre)", season_start)
	var illum_ok := absf(sk.moon_illumination(0.0)) < 1e-12 and absf(sk.moon_illumination(0.5) - 1.0) < 1e-12 and absf(sk.moon_illumination(0.25) - 0.5) < 1e-12 \
		and absf(sk.moon_illumination(0.75) - 0.5) < 1e-12 and sk.moon_illumination(0.1) < sk.moon_illumination(0.2) and sk.moon_illumination(0.9) < sk.moon_illumination(0.8)
	_check("M4 Beleuchteter Anteil: Neumond 0, Halbmond ½, Vollmond 1; zunehmend bis zum Vollmond, danach abnehmend", illum_ok)
	# Stellung: Neumond bei der Sonne, Vollmond gegenüber; der Vollmond steht um Mitternacht am höchsten – im Winter hoch, im Sommer tief
	var near_sun := true
	var opposite := true
	for yf in [0.0, 0.2, 0.25, 0.6, 0.75]:
		for tod in [0.1, 0.4, 0.5, 0.8]:
			if sk.moon_vector(yf, tod, 0.0).distance_to(sk.sun_vector(yf, tod)) > 1e-6 or absf(sk.moon_sin_elevation(yf, tod, 0.0) - sk.sin_elevation(yf, tod)) > 1e-12:
				near_sun = false
			# Vollmond: Stundenwinkel der Sonne + 180°, Deklination entgegengesetzt
			var want := sin(deg_to_rad(sk.latitude_deg)) * sin(-sk.declination_rad(yf)) + cos(deg_to_rad(sk.latitude_deg)) * cos(sk.declination_rad(yf)) * cos(TAU * tod)
			if absf(sk.moon_sin_elevation(yf, tod, 0.5) - want) > 1e-12 or absf(sk.moon_vector(yf, tod, 0.5).y - want) > 1e-6:
				opposite = false
	var full_winter := sk.moon_elevation_deg(0.75, 0.0, 0.5)
	var full_summer := sk.moon_elevation_deg(0.25, 0.0, 0.5)
	_check("M4 Stellung des Mondes: Neumond steht bei der Sonne, Vollmond ihr gegenüber; Vollmond um Mitternacht im Winter hoch (63,4°), im Sommer tief (16,6°)",
		near_sun and opposite and absf(full_winter - 63.44) < 1e-6 and absf(full_summer - 16.56) < 1e-6 and sk.moon_elevation_deg(0.0, 0.5, 0.5) < 0.0,
		"Winter %.2f°, Sommer %.2f°" % [full_winter, full_summer])
	# Mondlicht: nie über dem Höchstwert, bei Neumond 0, Vollmond um Mitternacht hell, am Mittag (unter dem Horizont) 0
	var max_l := 0.0
	for i in 2000:
		var t := float(i) * 0.016 * cal.year_length_s() / 32.0
		max_l = maxf(max_l, dn.moon_light(t))
	var t_full := cal.time_at(28, 0.0)      # Mitte des Winters, Mitternacht: Vollmond
	var t_new := cal.time_at(24, 0.0)       # Winteranfang, Mitternacht: Neumond
	_check("M4 Mondlicht in der Nacht: Vollmond um Mitternacht hell, Neumond dunkel, Vollmond am Mittag unter dem Horizont; nie über dem Höchstwert (0,12); Photosynthese-Licht bleibt nachts 0",
		dn.moon_phase_name(t_full) == "Vollmond" and dn.moon_light(t_full) > 0.09 and dn.moon_light(t_new) < 1e-9 and dn.moon_light(cal.time_at(28, 0.5)) == 0.0
		and max_l <= sk.moon_light_max + 1e-12 and max_l > 0.1 and dn.light(t_full) == 0.0 and dn.ambient_light(t_full) == dn.moon_light(t_full) and dn.ambient_light(cal.time_at(28, 0.5)) == dn.light(cal.time_at(28, 0.5)),
		"Vollmond Mitternacht %.3f, Neumond %.3f, Höchstwert im Jahr %.3f" % [dn.moon_light(t_full), dn.moon_light(t_new), max_l])
	var leg := DayNightSystem.new()
	leg.setup(db.config("life"))
	leg.setup_climate(db.config("climate"))
	leg.world_seed = 12345
	leg.apply_profile("gleichmaessig", {})
	_check("E1 Profil „gleichmaessig“: kein Mond, keine Sterne (Mondlicht 0, keine Sternbilder, Himmelstext leer)",
		leg.moon_light(t_full) == 0.0 and leg.moon_phase_name(t_full) == "" and leg.stars.stars.is_empty() and leg.visible_constellations(t_full).is_empty() and leg.sky_text(t_full) == ""
		and leg.star_visibility(t_full) == 0.0)
	var e := SkyModel.check({"moon_period_days": 0.0}) + SkyModel.check({"moon_light_max": 1.5}) + SkyModel.check({"star_background_count": -1})
	_check("M4 Ungültige Werte (Umlauf 0 Tage, Mondlicht 1,5, −1 Sterne) werden abgewiesen", e.size() == 3, str(e))


# ── AP3 / M5: Sterne ──────────────────────────────

func _t09_stars() -> void:
	var sk := _sky(50.0)
	var a := StarField.new()
	a.generate(12345, sk.axial_tilt_deg, sk.star_background_count)
	var b := StarField.new()
	b.generate(12345, sk.axial_tilt_deg, sk.star_background_count)
	var c := StarField.new()
	c.generate(2026, sk.axial_tilt_deg, sk.star_background_count)
	_check("M5 Fester Sternenhimmel je Welt: gleicher Startwert → gleiche Sterne; anderer Startwert → andere Sterne",
		a.fingerprint() == b.fingerprint() and a.fingerprint() != c.fingerprint() and a.stars.size() == b.stars.size(), "%s / %s" % [a.fingerprint(), c.fingerprint()])
	var names := {}
	var struct_ok := a.constellations.size() == 13
	var in_const := 0
	for ci in a.constellations.size():
		var con: Dictionary = a.constellations[ci]
		names[con["name"]] = true
		var n: int = (con["stars"] as Array).size()
		in_const += n
		if n < 4 or n > 7 or (con["lines"] as Array).size() != n - 1:
			struct_ok = false
		for li in con["lines"]:
			if not (con["stars"] as Array).has(li[0]) or not (con["stars"] as Array).has(li[1]) or li[0] == li[1]:
				struct_ok = false
		for si in con["stars"]:
			if int(a.stars[si]["c"]) != ci or float(a.stars[si]["mag"]) < 0.6:
				struct_ok = false
	var range_ok := true
	for st in a.stars:
		if float(st["ra"]) < 0.0 or float(st["ra"]) >= TAU or absf(float(st["dec"])) > PI * 0.5 or float(st["mag"]) <= 0.0 or float(st["mag"]) > 1.0:
			range_ok = false
	_check("M5 Sternbilder: 12 entlang der Sonnenbahn und eines am Himmelspol, eindeutige Namen, je 4–7 helle Sterne mit Linien nur zwischen eigenen Sternen; dazu 320 Hintergrundsterne",
		struct_ok and range_ok and names.size() == 13 and a.stars.size() == in_const + 320, "%d Sterne, %d in Sternbildern" % [a.stars.size(), in_const])
	# Polstern: immer im Norden, Höhe ≈ Breite; Drehung: ein Stern der Sonnenbahn geht auf und unter
	var ps: Dictionary = a.stars[a.pole_star]
	var pole_ok := true
	for tod in [0.0, 0.25, 0.5, 0.75]:
		for yf in [0.0, 0.3, 0.7]:
			var v := sk.star_vector(yf, tod, float(ps["ra"]), float(ps["dec"]))
			if absf(rad_to_deg(asin(v.y)) - 50.0) > 1.6 or v.z > 0.0:
				pole_ok = false
	var z0: Dictionary = a.constellations[6]      # Mitte bei λ = 195°: steht der Sonne im Frühling fast gegenüber
	var el_night := rad_to_deg(asin(sk.star_vector(0.0, 0.0, float(z0["ra"]), float(z0["dec"])).y))
	var el_evening := rad_to_deg(asin(sk.star_vector(0.0, 0.75, float(z0["ra"]), float(z0["dec"])).y))
	var el_noon := rad_to_deg(asin(sk.star_vector(0.0, 0.5, float(z0["ra"]), float(z0["dec"])).y))
	_check("M5 Drehung des Himmels: Polstern „Wipfelstern“ steht immer im Norden auf der Höhe der Breite (50° ± 1,6°); ein Sternbild der Sonnenbahn steigt über die Nacht und steht mittags unter dem Horizont",
		pole_ok and el_night > el_evening and el_night > 25.0 and el_noon < 0.0, "„%s“: 18 Uhr %.1f°, Mitternacht %.1f°, Mittag %.1f°" % [str(z0["name"]), el_evening, el_night, el_noon])
	# Sichtbarkeit nach Jahreszeit: das Sternbild, in dem die Sonne steht, ist in dieser Nacht nie sichtbar; ein halbes Jahr später steht es um Mitternacht am Himmel
	var season_ok := true
	var detail := ""
	for k in 12:
		var con: Dictionary = a.constellations[k]
		var yf_sun := float(con["ra"]) / TAU
		var yf_opp := fposmod(yf_sun + 0.5, 1.0)
		var seen_with_sun := false
		for i in 48:
			for vc in a.visible_constellations(sk, yf_sun, float(i) / 48.0):
				if vc["index"] == k:
					seen_with_sun = true
		var seen_opp := false
		for vc in a.visible_constellations(sk, yf_opp, 0.0):
			if vc["index"] == k:
				seen_opp = true
		if seen_with_sun or not seen_opp:
			season_ok = false
			detail = "%s: bei der Sonne sichtbar %s, gegenüber sichtbar %s" % [str(con["name"]), str(seen_with_sun), str(seen_opp)]
	_check("M5 Sichtbarkeit nach Jahreszeit: jedes der 12 Sternbilder der Sonnenbahn ist unsichtbar, solange die Sonne in ihm steht, und steht ein halbes Jahr später um Mitternacht am Himmel", season_ok, detail)
	var dn := _dn_year()
	var cal := dn.calendar
	var t_noon := cal.time_at(2, 0.5)
	var t_mid := cal.time_at(2, 0.0)
	var vis := dn.visible_constellations(t_mid)
	var sorted_ok := vis.size() >= 3
	for i in vis.size() - 1:
		if float(vis[i]["elevation_deg"]) < float(vis[i + 1]["elevation_deg"]):
			sorted_ok = false
	_check("M5 Sterne nur bei Nacht: mittags keine Sterne und keine Sternbilder; um Mitternacht volle Sichtbarkeit, sichtbare Sternbilder nach Höhe geordnet; Himmelstext nennt Mondphase und höchstes Sternbild",
		dn.star_visibility(t_noon) == 0.0 and dn.visible_constellations(t_noon).is_empty() and dn.star_visibility(t_mid) == 1.0 and sorted_ok
		and dn.sky_text(t_mid) == "%s · am Himmel: %s" % [dn.moon_phase_name(t_mid), str(vis[0]["name"]) if not vis.is_empty() else "?"] and dn.sky_text(t_noon) == dn.moon_phase_name(t_noon),
		"%s | sichtbar: %d" % [dn.sky_text(t_mid), vis.size()])
	# Im Spiel: der Sternenhimmel gehört zur Welt (Startwert) und ist nach dem Laden derselbe
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_klima_sterne.json"
	_remove_with_backups(path)
	var g := _env()
	var rg := g.new_game(777, "lichtung_jahreslauf")
	var g2 := _env()
	var rg2 := g2.new_game(778, "lichtung_jahreslauf")
	if not (rg.get("ok", false) and rg2.get("ok", false)):
		_check("M5 Sternenhimmel im Spiel", false, str(rg) + str(rg2))
		return
	_run(g, 1.0)
	var sv := SaveManager.save(g, path)
	var h := _env()
	var rh := SaveManager.load_into(h, path)
	_check("M5 Sternenhimmel im Spiel: Welten mit verschiedenem Startwert haben verschiedene Sterne; nach dem Laden derselbe Himmel, dieselbe Mondphase",
		sv["ok"] and rh["ok"] and g.ctx.day_night.stars.fingerprint() != g2.ctx.day_night.stars.fingerprint() and h.ctx.day_night.stars.fingerprint() == g.ctx.day_night.stars.fingerprint()
		and h.ctx.day_night.stars.constellations.size() == 13 and h.ctx.day_night.moon_phase(h.ctx.now()) == g.ctx.day_night.moon_phase(g.ctx.now()),
		"%s / %s / geladen %s" % [g.ctx.day_night.stars.fingerprint(), g2.ctx.day_night.stars.fingerprint(), h.ctx.day_night.stars.fingerprint() if rh["ok"] else str(rh.get("message", ""))])
	_remove_with_backups(path)


# ── AP4 / A5, M7a: Temperatur ─────────────────────

func _climate_model() -> ClimateModel:
	var m := ClimateModel.new()
	m.setup(db.config("climate").get("temperature", {}))
	return m


func _t10_temperature() -> void:
	var m := _climate_model()
	var sk := _sky(50.0)
	# Tagesmittel über das Jahr (32 Tage): Jahresmittel, wärmster und kältester Tag
	var means: Array = []
	var sum := 0.0
	for d in 32:
		var dm := m.day_mean_c(sk, (float(d) + 0.5) / 32.0)
		means.append(dm)
		sum += dm
	var warm := means.find(means.max())
	var cold := means.find(means.min())
	_check("A5 Jahresgang auf 50° Breite: Jahresmittel 10 °C, Sommermittel um 20 °C, Wintermittel um 0 °C; wärmster Tag kurz nach dem Sommeranfang (Tag 9–11), kältester kurz nach dem Winteranfang (Tag 25–27)",
		absf(sum / 32.0 - 10.0) < 0.05 and absf(float(means.max()) - 20.0) < 0.3 and absf(float(means.min())) < 0.3 and warm >= 9 and warm <= 11 and cold >= 25 and cold <= 27,
		"Mittel %.2f °C, wärmster Tag %d (%.1f °C), kältester Tag %d (%.1f °C)" % [sum / 32.0, warm + 1, means.max(), cold + 1, means.min()])
	# Tagesgang: wärmste Stunde am Nachmittag, kälteste vor Sonnenaufgang; im Sommer größere Schwankung als im Winter
	var best_tod := 0.0
	var worst_tod := 0.0
	var hi := -999.0
	var lo := 999.0
	for i in 96:
		var tod := float(i) / 96.0
		var v := m.air_base_c(sk, 0.3, tod)
		if v > hi:
			hi = v
			best_tod = tod
		if v < lo:
			lo = v
			worst_tod = tod
	var swing_su := m.day_swing_c(sk, 0.25)
	var swing_wi := m.day_swing_c(sk, 0.75)
	_check("A5 Tagesgang: wärmste Stunde 15 Uhr, kälteste 3 Uhr; halbe Tagesschwankung im Sommer 5,0 K, im Winter kleiner (3,3 K); unter geschlossener Wolkendecke 40 % davon",
		absf(best_tod - 0.625) < 0.011 and absf(worst_tod - 0.125) < 0.011 and absf(swing_su - 5.0) < 1e-9 and swing_wi < swing_su and absf(swing_wi - 3.33) < 0.05
		and absf(m.day_swing_c(sk, 0.25, 1.0) - 2.0) < 1e-9, "Sommer ±%.2f K, Winter ±%.2f K; %.1f … %.1f °C" % [swing_su, swing_wi, lo, hi])
	var frost := m.air_base_c(sk, 0.81, 0.125) < 0.0 and m.air_base_c(sk, 0.31, 0.625) > 22.0 and m.air_base_c(sk, 0.31, 0.625) < 30.0
	_check("A5 Plausible Grenzen auf 50° Breite: Frost in Winternächten, Sommernachmittag 22–30 °C; über ein ganzes Jahr ändert sie sich von Sekunde zu Sekunde nie um mehr als 0,1 K (kein Sprung an Tages- oder Jahresgrenzen)",
		frost and _max_step(m, sk) < 0.1, "Winternacht %.1f °C, Sommernachmittag %.1f °C, größter Schritt %.3f K" % [m.air_base_c(sk, 0.81, 0.125), m.air_base_c(sk, 0.31, 0.625), _max_step(m, sk)])
	# Breite
	var eq := _sky(0.0)
	var so := _sky(-50.0)
	var po := _sky(70.0)
	_check("M7a Breite: Äquator 28 °C ohne Jahresgang; 70° kälter als 50° mit größerem Jahresgang; auf −50° ist es warm, wenn es auf +50° kalt ist",
		absf(m.day_mean_c(eq, 0.3) - 28.0) < 1e-9 and absf(m.day_mean_c(eq, 0.8) - 28.0) < 1e-9 and m.mean_c(po) < m.mean_c(sk) and m.year_amplitude_c(po) > m.year_amplitude_c(sk)
		and absf(m.day_mean_c(so, 0.31) - m.day_mean_c(sk, 0.81)) < 1e-9 and m.day_mean_c(so, 0.81) > 19.0,
		"70°: Mittel %.1f °C ± %.1f K" % [m.mean_c(po), m.year_amplitude_c(po)])
	# Höhe und Gewässer
	var base := m.air_base_c(sk, 0.31, 0.625)
	var wat := m.water_c(sk, 0.31)
	var night := m.air_base_c(sk, 0.81, 0.125)
	var wat_w := m.water_c(sk, 0.81)
	var wmax := -999.0
	var wmin := 999.0
	var wmax_day := 0
	for d in 32:
		var wv := m.water_c(sk, (float(d) + 0.5) / 32.0)
		if wv > wmax:
			wmax = wv
			wmax_day = d
		wmin = minf(wmin, wv)
	_check("M7a Höhe: 20 m über dem Wasserspiegel 0,6 K kühler. Gewässer: Wasser schwankt halb so stark wie die Luft (5…15 °C) und ist später am wärmsten; am Ufer ist der Sommernachmittag kühler und die Winternacht milder",
		absf(m.local_c(base, wat, 20.0, 0.0) - (base - 0.6)) < 1e-9 and absf(wmax - 15.0) < 0.2 and absf(wmin - 5.0) < 0.2 and wmax_day > warm
		and m.local_c(base, wat, 0.0, 1.0) < base - 2.0 and m.local_c(night, wat_w, 0.0, 1.0) > night + 2.0 and m.local_c(base, wat, 0.0, 0.0) == base,
		"Sommer: fern %.1f °C, am Ufer %.1f °C; Winternacht: fern %.1f °C, am Ufer %.1f °C; Wasser %.1f…%.1f °C" % [base, m.local_c(base, wat, 0.0, 1.0), night, m.local_c(night, wat_w, 0.0, 1.0), wmin, wmax])
	# Boden: gedämpft und verspätet
	var g_hi := -999.0
	var g_lo := 999.0
	var g_best := 0.0
	for i in 96:
		var tod := float(i) / 96.0
		var gv := m.ground_base_c(sk, 0.3, tod)
		if gv > g_hi:
			g_hi = gv
			g_best = tod
		g_lo = minf(g_lo, gv)
	_check("M7a Bodentemperatur: Tagesschwankung 30 % der Luft, wärmste Stunde später als die der Luft; im Hochwinter wärmer, im Hochsommer kühler als das Tagesmittel der Luft",
		absf((g_hi - g_lo) - 0.3 * (hi - lo)) < 0.05 and g_best > best_tod + 0.05 and m.ground_base_c(sk, 0.81, 0.5) > m.day_mean_c(sk, 0.81) and m.ground_base_c(sk, 0.31, 0.2) < m.day_mean_c(sk, 0.31),
		"Luft %.1f…%.1f °C (wärmste Stunde %.3f), Boden %.1f…%.1f °C (%.3f)" % [lo, hi, best_tod, g_lo, g_hi, g_best])
	var e := ClimateModel.check({"gibt_es_nicht": 1.0}) + ClimateModel.check({"day_amplitude_c": -1.0}) + ClimateModel.check({"water_damping": 1.5}) + ClimateModel.check({"lapse_c_per_m": "viel"})
	_check("M7a Ungültige Temperaturwerte (unbekannter Name, negative Schwankung, Dämpfung 1,5, Text statt Zahl) werden abgewiesen", e.size() == 4, str(e))
	notes.append("AP4 Temperatur auf 50° Breite: Jahresmittel %.1f °C, Tagesmittel %.1f … %.1f °C, Wasser %.1f … %.1f °C" % [sum / 32.0, means.min(), means.max(), wmin, wmax])


## Größter Sprung der Lufttemperatur von einer Sekunde zur nächsten über ein Jahr (32 Tage zu 600 s).
func _max_step(m: ClimateModel, sk: SkyModel) -> float:
	var worst := 0.0
	var prev := m.air_base_c(sk, 0.0, 0.0)
	for i in range(1, 19201):
		var days := float(i) / 600.0
		var v := m.air_base_c(sk, fposmod(days / 32.0, 1.0), fposmod(days, 1.0))
		worst = maxf(worst, absf(v - prev))
		prev = v
	return worst


func _t11_temperature_in_game() -> void:
	var seed_v := int(db.config("world").get("seed", 12345))
	var li := _env()
	var rl := li.new_game(seed_v)
	var su := _env()
	var rs := su.new_game(seed_v, "", _season_template("pruef_sommer_t", 9))
	if not (rl.get("ok", false) and rs.get("ok", false)):
		_check("M7a Temperatur im Spiel", false, str(rl) + str(rs))
		return
	var cl: ClimateModule = li.modules.get_module("world.climate")
	var cs: ClimateModule = su.modules.get_module("world.climate")
	var tree: Vector3 = su.tree_node.position
	_check("E1 „Lichtung“ (gleichmaessig): Klima nicht aktiv, überall 20 °C wie bisher", cl != null and li.ctx.climate == cl and not cl.enabled and cl.air_c(tree) == 20.0 and cl.ground_c(tree) == 20.0 and cl.water_c() == 20.0)
	_run(su, 1.0)
	# nassester und trockenster Ort der Karte nach der Gewässernähe
	var near_best := 0.0
	var p_wet := tree
	var p_dry := tree
	var near_min := 2.0
	var size := su.ctx.terrain.size_m()
	var x := 2.0
	while x < size.x:
		var z := 2.0
		while z < size.z:
			var pp := Vector3(x, tree.y, z)
			var nv := cs.water_near(pp)
			if nv > near_best:
				near_best = nv
				p_wet = pp
			if nv < near_min:
				near_min = nv
				p_dry = pp
			z += 2.0
		x += 2.0
	var t_wet := cs.air_c(p_wet)
	var t_dry := cs.air_c(p_dry)
	var high := cs.air_c(p_dry + Vector3(0.0, 10.0, 0.0))
	_check("M7a Temperatur im Spiel (Lichtung im Jahreslauf, Sommer, 07:12): Klima aktiv; am See (Nähe 1) andere Lufttemperatur als fern vom Wasser (Nähe 0), zur Wassertemperatur hin; 10 m höher 0,3 K kühler; Boden und Wasser plausibel",
		cs.enabled and near_best > 0.99 and near_min < 0.01 and absf(t_wet - cs.water_c()) < absf(t_dry - cs.water_c()) and absf(t_dry - cs.base_air_c() + 0.03 * (p_dry.y - float(su.ctx.terrain.water_level_cells()) * su.ctx.terrain.cell_size())) < 1e-6
		and absf(high - (t_dry - 0.3)) < 1e-6 and cs.water_c() > 8.0 and cs.water_c() < 16.0 and cs.ground_c(p_dry) > 5.0 and cs.ground_c(p_dry) < 30.0 and su.audit().is_empty(),
		"Luft fern %.2f °C, am See %.2f °C, Wasser %.2f °C, Boden %.2f °C" % [t_dry, t_wet, cs.water_c(), cs.ground_c(p_dry)])
	# Spielstand: Werte des Modells im Abschnitt; nach dem Laden dieselbe Temperatur am selben Ort (auch die Gewässernähe)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_klima_temperatur.json"
	_remove_with_backups(path)
	var g := _env()
	var rg := g.new_game(seed_v, "lichtung_jahreslauf")
	_run(g, 2.0)
	var gc: ClimateModule = g.modules.get_module("world.climate")
	var sv := SaveManager.save(g, path)
	var text := FileAccess.get_file_as_string(path)
	var doc: Dictionary = JSON.parse_string(text.substr(text.find("\n") + 1))
	var sec: Dictionary = doc.get("modules", {}).get("world.climate", {})
	var h := _env()
	var rh := SaveManager.load_into(h, path)
	var hc: ClimateModule = h.modules.get_module("world.climate")
	# Zahlen im JSON können beim Lesen um 1 ulp abweichen (Godot 4.5, HANDOVER 9) → Temperaturen mit Toleranz 1e-9 K
	_check("A7 Spielstand: Abschnitt „world.climate“ trägt die Werte des Temperaturmodells; nach dem Laden dieselbe Luft-, Boden- und Wassertemperatur (1e-9 K) und dieselbe Gewässernähe",
		rg.get("ok", false) and sv["ok"] and rh["ok"] and float(sec.get("temperature", {}).get("year_amplitude_c_at_50", 0.0)) == 10.0 and hc.enabled
		and absf(hc.air_c(p_wet) - gc.air_c(p_wet)) < 1e-9 and absf(hc.air_c(p_dry) - gc.air_c(p_dry)) < 1e-9 and absf(hc.ground_c(p_dry) - gc.ground_c(p_dry)) < 1e-9
		and absf(hc.water_c() - gc.water_c()) < 1e-9 and hc.water_near(p_wet) == gc.water_near(p_wet),
		"%.3f °C / %.3f °C" % [gc.air_c(p_wet), hc.air_c(p_wet) if rh["ok"] else -999.0])
	_remove_with_backups(path)
	var bad := _season_template("pruef_temp_falsch", 0)
	bad.raw["climate"]["temperature"] = {"day_amplitude_c": -3.0}
	bad._read()
	var b := _env()
	var rb := b.new_game(seed_v, "", bad)
	_check("M7a Vorlage mit ungültigem Temperaturwert: neues Spiel wird abgewiesen", not rb.get("ok", false) and str(rb.get("message", "")).contains("Temperatur"), str(rb.get("message", "")).substr(0, 160))


# ── AP5 / M8, A7 (Wetter), A8: Wetter ─────────────

## Lässt ein Wetter `secs` Sekunden laufen (Schritt dt) und zeichnet die Wetterlagen auf.
## season_fn: Jahreszeit und Lufttemperatur aus dem Kalender auf 50° Breite (ohne Spiel).
func _weather_run(seed_v: int, secs: float, dt: float, log: Array, stats: Dictionary) -> WeatherSystem:
	var w := WeatherSystem.new()
	w.setup(db.config("climate").get("weather", {}))
	w.reset()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var cal := _calendar()
	var sk := _sky(50.0)
	var m := _climate_model()
	var hour_s := cal.day_length_s / 24.0
	var size := Vector3(144.0, 48.0, 144.0)
	var steps := int(round(secs / dt))
	for i in steps:
		var now := float(i + 1) * dt
		var yf := cal.year_fraction(now)
		var tod := fposmod(cal.start_time_of_day + now / cal.day_length_s, 1.0)
		var air := m.air_base_c(sk, yf, tod, w.cloud)
		var season := cal.season_index(now)
		var prev_cloud := w.cloud
		w.tick(rng, now, dt, hour_s, season, air, size)
		for ev in w.events:
			if ev["type"] == "weather_changed":
				log.append("%.3f:%s" % [float(ev["t"]), str(ev["to"])])
			elif ev["type"] == "lightning":
				stats["flash"] = int(stats.get("flash", 0)) + 1
				if w.kind != "gewitter" or (ev["pos"] as Vector3).x < 0.0 or (ev["pos"] as Vector3).x > size.x or (ev["pos"] as Vector3).z < 0.0 or (ev["pos"] as Vector3).z > size.z:
					stats["flash_bad"] = true
				if air < float(w.p["storm_min_c"]) - 6.0:
					stats["flash_cold"] = int(stats.get("flash_cold", 0)) + 1
		stats["t_" + w.kind] = float(stats.get("t_" + w.kind, 0.0)) + dt
		if w.kind == "gewitter":
			stats["storm_s%d" % season] = float(stats.get("storm_s%d" % season, 0.0)) + dt
		if w.rain_mm_h > 0.5:
			stats["rain_s"] = float(stats.get("rain_s", 0.0)) + dt
		if w.snowing and w.rain_mm_h > 0.5:
			stats["snow_s%d" % season] = float(stats.get("snow_s%d" % season, 0.0)) + dt
		stats["max_dcloud"] = maxf(float(stats.get("max_dcloud", 0.0)), absf(w.cloud - prev_cloud) / dt)
		if w.cloud < 0.0 or w.cloud > 1.0 or w.rain_mm_h < 0.0 or w.wind_m_s < 0.0 or absf(w.wind_dir_deg) > 180.0:
			stats["range_bad"] = true
	return w


func _t12_weather() -> void:
	var year_s := _calendar().year_length_s()
	var log_a: Array = []
	var log_b: Array = []
	var log_c: Array = []
	var st_a := {}
	var st_b := {}
	var st_c := {}
	var a := _weather_run(4711, 3.0 * year_s, 1.0, log_a, st_a)
	var b := _weather_run(4711, 3.0 * year_s, 1.0, log_b, st_b)
	var c := _weather_run(4712, 3.0 * year_s, 1.0, log_c, st_c)
	_check("A8 Wetter reproduzierbar: gleicher Zufallsstrom → gleiche Folge der Wetterlagen und gleicher Endzustand (3 Jahre); anderer Strom → anderes Wetter",
		log_a == log_b and JSON.stringify(a.to_dict()) == JSON.stringify(b.to_dict()) and log_a != log_c and log_a.size() > 60, "%d Wetterlagen in 3 Jahren" % log_a.size())
	var total := 3.0 * year_s
	var kinds_ok := true
	var shares: Array = []
	for k in WeatherSystem.KINDS:
		var sh := float(st_a.get("t_" + k, 0.0)) / total
		shares.append("%s %.0f %%" % [k, sh * 100.0])
		if sh <= 0.0:
			kinds_ok = false
	var rain_share := float(st_a.get("rain_s", 0.0)) / total
	var rain_year := float(a.totals["rain_mm"]) / 3.0
	var snow_year := float(a.totals["snow_mm"]) / 3.0
	_check("M8a Wetterlagen über 3 Jahre: jede kommt vor; es regnet 10–40 % der Zeit; Niederschlag 300–1.500 mm je Jahr; Werte immer gültig (Bewölkung 0…1, Regen und Wind ≥ 0)",
		kinds_ok and rain_share > 0.10 and rain_share < 0.40 and rain_year + snow_year > 300.0 and rain_year + snow_year < 1500.0 and not st_a.has("range_bad"),
		"%s; Regenzeit %.0f %%; Regen %.0f mm/Jahr, Schnee %.0f mm/Jahr" % [", ".join(shares), rain_share * 100.0, rain_year, snow_year])
	notes.append("AP5 Wetter (Strom 4711, 3 Jahre): %s; Regenzeit %.0f %%; Regen %.0f mm/Jahr, Schnee %.0f mm/Jahr; %d Blitze" % [", ".join(shares), rain_share * 100.0, rain_year, snow_year, int(st_a.get("flash", 0))])
	_check("M8a Stetig: Bewölkung ändert sich je Sekunde um höchstens 1/40 (Zeitkonstante 40 s), kein Sprung beim Wechsel der Wetterlage",
		float(st_a.get("max_dcloud", 1.0)) <= 1.0 / 40.0 + 1e-9, "größte Änderung %.4f je s" % float(st_a.get("max_dcloud", 0.0)))
	var storm_summer := float(st_a.get("storm_s1", 0.0))
	var storm_winter := float(st_a.get("storm_s3", 0.0))
	_check("M8b Gewitter und Blitz: Gewitter im Sommer, keines im Winter; Blitze nur während eines Gewitters, auf der Karte, nie bei Kälte",
		storm_summer > 0.0 and storm_winter == 0.0 and int(st_a.get("flash", 0)) > 10 and not st_a.has("flash_bad") and int(st_a.get("flash_cold", 0)) == 0 and a.flashes == int(st_a.get("flash", 0)),
		"Gewitter Sommer %.0f s, Winter %.0f s, Blitze %d" % [storm_summer, storm_winter, int(st_a.get("flash", 0))])
	_check("M8c Schnee: Niederschlag fällt im Winter zeitweise als Schnee, im Sommer nie",
		float(st_a.get("snow_s3", 0.0)) > 0.0 and float(st_a.get("snow_s1", 0.0)) == 0.0 and snow_year > 0.0,
		"Schneefall Winter %.0f s, Sommer %.0f s, %.0f mm/Jahr" % [float(st_a.get("snow_s3", 0.0)), float(st_a.get("snow_s1", 0.0)), snow_year])
	# Schrittweite: dieselbe Folge der Wetterlagen bei 1 s und bei 1/10 s (Zeitraffer-Vorstufe)
	var log_f: Array = []
	var st_f := {}
	var log_s: Array = []
	var st_s := {}
	var f := _weather_run(99, 6000.0, 0.1, log_f, st_f)
	var sl := _weather_run(99, 6000.0, 1.0, log_s, st_s)
	_check("A8 Unabhängig von der Schrittweite: bei Schritten von 0,1 s und 1 s dieselbe Folge und dieselben Zeitpunkte der Wetterlagen; Bewölkung am Ende gleich (± 0,02)",
		log_f == log_s and log_f.size() >= 8 and absf(f.cloud - sl.cloud) < 0.02 and absf(float(f.totals["rain_mm"]) - float(sl.totals["rain_mm"])) < 0.02 * maxf(1.0, float(sl.totals["rain_mm"])),
		"%d Wetterlagen; Bewölkung %.4f / %.4f; Regen %.2f / %.2f mm" % [log_f.size(), f.cloud, sl.cloud, float(f.totals["rain_mm"]), float(sl.totals["rain_mm"])])
	# Zustand als Daten: speichern → laden → weiterlaufen = ununterbrochen
	var w2 := WeatherSystem.new()
	var err := w2.from_dict(JSON.parse_string(JSON.stringify(sl.to_dict(), "", true, true)))
	_check("A7 Wetterzustand als Daten: nach Speichern und Laden derselbe Zustand (Wetterlage, Ende, Bewölkung, Regen, Wind, Summen, Werte)",
		err.is_empty() and JSON.stringify(TestWorldLarge._n(w2.to_dict())) == JSON.stringify(TestWorldLarge._n(sl.to_dict())), str(err))
	var e := WeatherSystem.check({"gibt_es_nicht": 1}) + WeatherSystem.check({"spell_min_s": 100.0, "spell_max_s": 50.0}) + WeatherSystem.check({"season_weights": [[1.0, 1.0]]}) + WeatherSystem.check({"start_kind": "hagel"}) + WeatherSystem.check({"cloud_light_loss": 2.0})
	_check("M8a Ungültige Wetterwerte (unbekannter Name, Höchstdauer unter Mindestdauer, zu wenige Gewichte, unbekannte Wetterlage, Lichtverlust 2) werden abgewiesen", e.size() == 5, str(e))
	_check("M8a Windrichtung in Worten: 0° = S, 90° = W, 180° = N, −90° = O, −45° = SO", WeatherSystem.compass(0.0) == "S" and WeatherSystem.compass(90.0) == "W" and WeatherSystem.compass(180.0) == "N"
		and WeatherSystem.compass(-90.0) == "O" and WeatherSystem.compass(-45.0) == "SO" and WeatherSystem.compass(-180.0) == "N")


func _t13_weather_in_game() -> void:
	var seed_v := int(db.config("world").get("seed", 12345))
	var li := _env()
	var rl := li.new_game(seed_v)
	var g := _env()
	# Sommer, kurze Wetterlagen, damit in 60 s mehrere Wechsel liegen
	var tpl := _season_template("pruef_wetter", 9)
	tpl.raw["climate"]["weather"] = {"spell_min_s": 6.0, "spell_max_s": 14.0, "relax_s": 3.0}
	tpl._read()
	var rg := g.new_game(seed_v, "", tpl)
	if not (rl.get("ok", false) and rg.get("ok", false)):
		_check("M8 Wetter im Spiel", false, str(rl) + str(rg))
		return
	_run(li, 5.0)
	var lc: ClimateModule = li.modules.get_module("world.climate")
	_check("E1 „Lichtung“ (gleichmaessig): kein Wetter – kein Zufallsstrom „world.climate“, Bewölkung 0, Licht ungedämpft, Wettertext leer",
		not li.ctx.rng_streams.streams.has("world.climate") and lc.cloud == 0.0 and li.ctx.day_night.cloud_dim == 1.0 and lc.weather_text() == "" and lc.weather.spells == 0)
	var gc: ClimateModule = g.modules.get_module("world.climate")
	_run(g, 30.0)
	var dn := g.ctx.day_night
	var now := g.ctx.now()
	_check("M8a Wetter im Spiel (Lichtung im Jahreslauf): Wetterlagen wechseln, eigener Zufallsstrom, Wolken dämpfen das Licht (Licht = Licht bei klarem Himmel × (1 − 0,5 × Bewölkung)), Wettertext für die Kopfzeile",
		gc.enabled and g.ctx.rng_streams.streams.has("world.climate") and gc.weather.spells >= 2 and absf(dn.light(now) - dn.clear_sky_light(now) * (1.0 - 0.5 * gc.weather.cloud)) < 1e-9
		and gc.weather_text().contains("Wind") and g.audit().is_empty(), "%s | %d Wetterlagen | Bewölkung %.2f" % [gc.weather_text(), gc.weather.spells, gc.weather.cloud])
	# Spielstand mitten im Wetter: laden und weiterlaufen ergibt dasselbe Wetter wie der ununterbrochene Lauf
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_klima_wetter.json"
	_remove_with_backups(path)
	var sv := SaveManager.save(g, path)
	var text := FileAccess.get_file_as_string(path)
	var doc: Dictionary = JSON.parse_string(text.substr(text.find("\n") + 1))
	var sec: Dictionary = doc.get("modules", {}).get("world.climate", {}).get("weather", {})
	# Die Vorlage liegt nur im Speicher: der Spielstand lässt sich nicht über SaveManager laden (Laden baut die Welt aus data/maps).
	# Geprüft wird deshalb der Abschnitt selbst und das Weiterlaufen über den Abschnitt und den gespeicherten Zufallsstrom.
	var h := _env()
	var rh := h.new_game(seed_v, "", tpl)
	var hc: ClimateModule = h.modules.get_module("world.climate")
	var lr := hc.load_section(JSON.parse_string(JSON.stringify(gc.save_section(), "", true, true)))
	h.ctx.rng_streams.from_dict(JSON.parse_string(JSON.stringify(g.ctx.rng_streams.to_dict(), "", true, true)))
	h.sim.clock.sim_time_s = g.sim.clock.sim_time_s
	h.sim.clock.tick_count = g.sim.clock.tick_count
	_check("A7 Wetter im Spielstand: Abschnitt „world.climate“ trägt Wetterlage, Ende der Wetterlage, Bewölkung, Regen, Wind, Summen und die Werte dieser Welt",
		sv["ok"] and str(sec.get("kind", "")) == gc.weather.kind and float(sec.get("until_t", -9.0)) == gc.weather.until_t and sec.has("cloud") and sec.has("rain_mm_h") and sec.has("wind_dir_deg")
		and sec.has("totals") and float(sec.get("params", {}).get("spell_min_s", 0.0)) == 6.0, str(sec.keys()))
	var same: bool = rh.get("ok", false) and lr.get("ok", false)
	var seq_g: Array = []
	var seq_h: Array = []
	if same:
		for i in int(round(40.0 / DT)):
			g.step(DT)
			h.step(DT)
			if i % 60 == 59:
				seq_g.append("%s %.6f %.6f %.3f" % [gc.weather.kind, gc.weather.cloud, gc.weather.rain_mm_h, gc.weather.until_t])
				seq_h.append("%s %.6f %.6f %.3f" % [hc.weather.kind, hc.weather.cloud, hc.weather.rain_mm_h, hc.weather.until_t])
	_check("A7/A8 Wetter nach dem Laden: aus Abschnitt und gespeichertem Zufallsstrom läuft das Wetter 40 s lang genau wie im ununterbrochenen Lauf weiter (Wetterlage, Bewölkung, Regen je Sekunde)",
		same and seq_g == seq_h and seq_g.size() == 40 and gc.weather.spells == hc.weather.spells and gc.weather.spells >= 4, "%d Wetterlagen" % gc.weather.spells)
	_remove_with_backups(path)
	# Gewitter im Spiel: Blitz als Ereignis im Protokoll, Ort auf dem Gelände
	var st := _env()
	var tpl2 := _season_template("pruef_gewitter", 9)
	tpl2.raw["climate"]["weather"] = {"spell_min_s": 40.0, "spell_max_s": 40.0, "storm_spell_factor": 1.0, "flash_min_s": 2.0, "flash_max_s": 4.0, "start_kind": "gewitter",
		"season_weights": [[0.0, 0.0, 0.0, 0.0, 1.0]], "storm_min_c": -50.0}
	tpl2._read()
	var rst := st.new_game(seed_v, "", tpl2)
	if rst.get("ok", false):
		_run(st, 20.0)
		var sc2: ClimateModule = st.modules.get_module("world.climate")
		var logged := 0
		for en in st.sim.event_log.all_entries():
			if str(en.get("type", "")) == "lightning":
				logged += 1
		var fp: Vector3 = sc2.last_flash.get("pos", Vector3(-1, -1, -1))
		var size := st.ctx.terrain.size_m()
		_check("M8b Gewitter im Spiel: Blitze stehen als Ereignis „lightning“ mit Ort im Ereignisprotokoll (Licht und Schall; zündet nichts), Ort auf dem Gelände der Karte; Regen kühlt die Luft",
			sc2.weather.kind == "gewitter" and sc2.weather.flashes >= 3 and logged == sc2.weather.flashes and fp.x >= 0.0 and fp.x <= size.x and fp.z >= 0.0 and fp.z <= size.z and fp.y > 0.0
			and sc2.weather.rain_cooling_c() > 1.0 and sc2.weather_text().begins_with("Gewitter"), "%d Blitze, letzter bei %s; %s" % [sc2.weather.flashes, str(fp), sc2.weather_text()])
	else:
		_check("M8b Gewitter im Spiel", false, str(rst))


# ── AP6 / M9, A6, X2, X3: Wasserkreislauf ─────────

## Spiel auf dem Gelände der Lichtung mit festem Wetter `kind` und eigenen Werten für Wasserkreislauf/Temperatur.
func _cycle_game(tid: String, start_day: int, kind: String, hydro: Dictionary, temp: Dictionary = {}) -> LifeSimulation:
	var w := [0.0, 0.0, 0.0, 0.0, 0.0]
	w[WeatherSystem.KINDS.find(kind)] = 1.0
	var tpl := _season_template(tid, start_day)
	tpl.raw["climate"]["weather"] = {"start_kind": kind, "season_weights": [w], "spell_min_s": 5000.0, "spell_max_s": 5000.0, "storm_min_c": -99.0}
	tpl.raw["climate"]["hydrology"] = hydro
	if not temp.is_empty():
		tpl.raw["climate"]["temperature"] = temp
	tpl._read()
	var life := _env()
	var r := life.new_game(int(db.config("world").get("seed", 12345)), "", tpl)
	return life if r.get("ok", false) else null


func _t14_water_cycle() -> void:
	# 1. Regen ohne Boden, Verdunstung und Grundwasser: der Wasserzuwachs ist genau die Regenmenge
	var off := {"soil_capacity_mm": 0.0, "soil_start_fraction": 0.0, "evap_mm_h_at_20c": 0.0, "groundwater_per_h": 0.0, "baseflow_per_h": 0.0}
	var a := _cycle_game("pruef_regen_a", 9, "regen", off)
	var d := _cycle_game("pruef_regen_d", 9, "regen", {})
	var dry := _cycle_game("pruef_trocken", 9, "klar", {})
	if a == null or d == null or dry == null:
		_check("A6 Wasserkreislauf", false, "Spiel nicht gestartet")
		return
	var ca: ClimateModule = a.modules.get_module("world.climate")
	var w0 := a.world.water.total()
	_run(a, 75.0)
	var gain := a.world.water.total() - w0
	var area := a.ctx.terrain.size_m().x * a.ctx.terrain.size_m().z
	var rain_m3 := float(ca.weather.totals["rain_mm"]) * 0.001 * area
	_check("A6 Regenmenge = Wasserzuwachs: 75 s Regen (4 mm je Spielstunde, drei Spielstunden) ohne Bodenspeicher, Verdunstung und Grundwasser – der Zuwachs der Gewässer ist genau die Regenmenge auf die ganze Karte (12 mm × 1.024 m²)",
		absf(float(ca.weather.totals["rain_mm"]) - 12.0) < 1e-6 and absf(gain - rain_m3) < 1e-6 and absf(float(ca.hydro.totals["precip_m3"]) - rain_m3) < 1e-9 and absf(float(ca.hydro.totals["water_net_m3"]) - gain) < 1e-6
		and absf(ca.hydro.balance_error_m3()) < 1e-9 and a.audit().is_empty(), "Regen %.4f m³, Zuwachs %.4f m³, Buchungsfehler %s m³" % [rain_m3, gain, str(ca.hydro.balance_error_m3())])
	# 2. Regen mit den Vorgabewerten: zuerst füllt sich der Boden, die Gewässer bekommen den direkten Regen und Quellwasser
	var cd: ClimateModule = d.modules.get_module("world.climate")
	var soil0 := cd.hydro.soil_mean_mm()
	var wd0 := d.world.water.total()
	_run(d, 75.0)
	var t: Dictionary = cd.hydro.totals
	_check("M9 Regen → Bodenfeuchte und Gewässer (Vorgabewerte, 75 s): Bodenfeuchte steigt (höchstens bis zur Kapazität 60 mm), die Gewässer steigen um den gebuchten Zufluss; Buchung geht auf",
		cd.hydro.soil_mean_mm() > soil0 + 5.0 and cd.hydro.soil_mean_mm() <= 60.0 + 1e-9 and absf((d.world.water.total() - wd0) - float(t["water_net_m3"])) < 1e-6 and float(t["water_net_m3"]) > 0.0
		and absf(cd.hydro.balance_error_m3()) < 1e-9 and d.audit().is_empty(),
		"Bodenfeuchte %.1f → %.1f mm; Gewässer %+.3f m³; Niederschlag %.3f m³, Verdunstung %.3f m³" % [soil0, cd.hydro.soil_mean_mm(), float(t["water_net_m3"]), float(t["precip_m3"]), float(t["evap_m3"]) + float(t["et_m3"])])
	# 3. Trockenes Sommerwetter: Verdunstung aus Gewässern und Boden, als Fluss in die Atmosphäre gebucht; nie negative Mengen
	var cdry: ClimateModule = dry.modules.get_module("world.climate")
	var s_dry0 := cdry.hydro.soil_mean_mm()
	_run(dry, 125.0)
	var td: Dictionary = cdry.hydro.totals
	var neg := false
	for am in dry.world.water.amount:
		if am < 0.0:
			neg = true
	_check("X2/X3 Verdunstung (klarer Sommertag, 125 s): Wasser verlässt Gewässer und Boden nur als gebuchter Fluss in die Atmosphäre; Bodenfeuchte sinkt; keine negative Wassermenge; Buchung geht auf",
		float(td["evap_m3"]) > 0.0 and float(td["et_m3"]) > 0.0 and float(td["precip_m3"]) == 0.0 and cdry.hydro.soil_mean_mm() < s_dry0 and not neg
		and absf(cdry.hydro.balance_error_m3()) < 1e-9 and dry.audit().is_empty(),
		"Verdunstung Gewässer %.4f m³, Boden %.4f m³; Bodenfeuchte %.2f → %.2f mm" % [float(td["evap_m3"]), float(td["et_m3"]), s_dry0, cdry.hydro.soil_mean_mm()])
	# 4. Grundwasser: ein zu hoher See sinkt zum Grundwasserspiegel, ein zu niedriger wird gespeist (äußerer Fluss, gebucht)
	var gw_cfg := {"evap_mm_h_at_20c": 0.0, "baseflow_per_h": 0.0, "groundwater_per_h": 0.3}
	var hi := _cycle_game("pruef_gw_hoch", 9, "klar", gw_cfg)
	var lo := _cycle_game("pruef_gw_tief", 9, "klar", gw_cfg)
	if hi != null and lo != null:
		var chi: ClimateModule = hi.modules.get_module("world.climate")
		var clo: ClimateModule = lo.modules.get_module("world.climate")
		for i in chi.hydro.all_wet:
			hi.world.water.amount[i] += 0.2 * hi.world.water.area
			hi.world.water.activate(i)
		for i in clo.hydro.all_wet:
			lo.world.water.amount[i] = maxf(0.0, lo.world.water.amount[i] - 0.2 * lo.world.water.area)
			lo.world.water.activate(i)
		var hi0 := hi.world.water.total()
		var lo0 := lo.world.water.total()
		_run(hi, 75.0)
		_run(lo, 75.0)
		_check("M9 Grundwasser als äußerer Fluss: ein um 0,2 m zu hoher See verliert Wasser an das Grundwasser, ein um 0,2 m zu niedriger wird gespeist – jeweils gebucht, Buchung geht auf",
			hi.world.water.total() < hi0 - 0.5 and float(chi.hydro.totals["ground_out_m3"]) > 0.5 and lo.world.water.total() > lo0 + 0.5 and float(clo.hydro.totals["ground_in_m3"]) > 0.5
			and absf(chi.hydro.balance_error_m3()) < 1e-9 and absf(clo.hydro.balance_error_m3()) < 1e-9,
			"hoch: %+.2f m³ (Grundwasser −%.2f); tief: %+.2f m³ (Grundwasser +%.2f)" % [hi.world.water.total() - hi0, float(chi.hydro.totals["ground_out_m3"]), lo.world.water.total() - lo0, float(clo.hydro.totals["ground_in_m3"])])
	# 5. Schnee: bei Frost bleibt der Niederschlag als Decke liegen, der Boden bekommt nichts; bei Tauwetter schmilzt er in den Boden
	var sn := _cycle_game("pruef_schnee", 26, "regen", {}, {"mean_equator_c": 8.0})
	if sn != null:
		var cs: ClimateModule = sn.modules.get_module("world.climate")
		var soil_s0 := cs.hydro.soil_mean_mm()
		_run(sn, 75.0)
		var snow_after := cs.hydro.snow_mm
		var soil_frost := cs.hydro.soil_mean_mm()
		var frost_c := cs.base_air_c()
		for i in 6:
			cs.hydro._step(sn.world.water, 1.0, 6.0, 0.0, 1.0)      # sechs Spielstunden Tauwetter bei 6 °C, bedeckt
		_check("M8c/M9 Schnee: bei Frost wächst die Schneedecke um den Niederschlag (12 mm), die Bodenfeuchte steigt nicht; bei Tauwetter schmilzt sie in den Boden; Buchung geht auf",
			frost_c < 0.0 and cs.weather.snowing and absf(snow_after - 12.0) < 1e-6 and soil_frost <= soil_s0 + 1e-9 and cs.hydro.snow_mm < 1e-9 and cs.hydro.soil_mean_mm() > soil_frost + 5.0
			and absf(cs.hydro.balance_error_m3()) < 1e-9 and cs.weather_text().begins_with("Schnee"),
			"%.1f °C; Schneedecke %.2f mm → %.2f mm; Bodenfeuchte %.1f → %.1f mm" % [frost_c, snow_after, cs.hydro.snow_mm, soil_frost, cs.hydro.soil_mean_mm()])
	# 6. Zustand als Daten und Determinismus
	var h2 := HydrologySystem.new()
	h2.setup(cd.hydro.p)
	h2.build(d.world.water, d.ctx.terrain.size_cells().x, d.ctx.terrain.size_cells().z, d.ctx.terrain.cell_size(), ClimateModule.GRID_M, ClimateModule.WET_DEPTH_M, cd.hydro.ref_level_m)
	var err := h2.from_dict(JSON.parse_string(JSON.stringify(cd.hydro.to_dict(), "", true, true)))
	var same_soil := err.is_empty() and h2.soil_mm.size() == cd.hydro.soil_mm.size()
	if same_soil:
		for i in h2.soil_mm.size():
			if h2.soil_mm[i] != cd.hydro.soil_mm[i]:
				same_soil = false
	var bad := HydrologySystem.new()
	bad.setup({})
	bad.gw = 3
	bad.gh = 3
	var err_bad := bad.from_dict(JSON.parse_string(JSON.stringify(cd.hydro.to_dict(), "", true, true)))
	var d2 := _cycle_game("pruef_regen_d2", 9, "regen", {})
	var det := false
	if d2 != null:
		_run(d2, 75.0)
		var cd2: ClimateModule = d2.modules.get_module("world.climate")
		det = JSON.stringify(cd2.hydro.to_dict(), "", true, true) == JSON.stringify(cd.hydro.to_dict(), "", true, true) and d2.world.water.total() == d.world.water.total()
	var tot_ok := absf(h2.snow_mm - cd.hydro.snow_mm) <= 1e-12 * maxf(1.0, cd.hydro.snow_mm)
	for k in cd.hydro.totals:
		# Zahlen im JSON können beim Lesen um 1 ulp abweichen (HANDOVER 9) → relative Toleranz 1e-12
		if absf(float(h2.totals[k]) - float(cd.hydro.totals[k])) > 1e-12 * maxf(1.0, absf(float(cd.hydro.totals[k]))):
			tot_ok = false
	_check("A7/A8 Wasserkreislauf im Spielstand und reproduzierbar: Bodenfeuchte je Rasterzelle nach Speichern und Laden bitgleich (Rohdaten), Schneedecke und Summen gleich (1e-12); Bodenfeuchte einer anderen Kartengröße wird abgewiesen; zwei gleiche Spiele ergeben denselben Zustand",
		same_soil and tot_ok and err_bad.size() == 1 and det, "Boden gleich %s, Summen gleich %s, zwei Spiele gleich %s %s%s" % [str(same_soil), str(tot_ok), str(det), str(err), str(err_bad)])
	var e := HydrologySystem.check({"gibt_es_nicht": 1.0}) + HydrologySystem.check({"soil_capacity_mm": -1.0}) + HydrologySystem.check({"step_s": 0.0})
	_check("M9 Ungültige Werte des Wasserkreislaufs (unbekannter Name, negative Kapazität, Schritt 0) werden abgewiesen", e.size() == 3, str(e))
	# 7. Lichtung (gleichmaessig): kein Wasserkreislauf
	var li := _env()
	var rl := li.new_game(int(db.config("world").get("seed", 12345)))
	if rl.get("ok", false):
		var wl0 := li.world.water.total()
		_run(li, 10.0)
		var cl: ClimateModule = li.modules.get_module("world.climate")
		_check("E1 „Lichtung“ (gleichmaessig): kein Wasserkreislauf – kein Schritt gerechnet, Wassermenge unverändert", cl.hydro.steps == 0 and li.world.water.total() == wl0 and float(cl.hydro.totals["precip_m3"]) == 0.0)
	notes.append("AP6 Wasserkreislauf, Lichtung im Jahreslauf, 75 s Regen (Vorgabewerte): Niederschlag %.3f m³, Bodenfeuchte %.1f → %.1f mm, Gewässer %+.3f m³" % [float(t["precip_m3"]), soil0, cd.hydro.soil_mean_mm(), float(t["water_net_m3"])])


# ── Alpha 1.9 (Leistung): Der See kommt zur Ruhe ───

## Größtes Gefälle [m], über das Wasser fließen könnte, an Nachbarpaaren, die das Wassermodell nicht rechnet (beide ruhen).
static func _sleeping_slope(wa: WaterSystem) -> float:
	var worst := 0.0
	var fz := not wa.frozen.is_empty()
	for i in wa.amount.size():
		if wa.active.has(i):
			continue
		for n0 in [i + 1 if i % wa.w + 1 < wa.w else -1, i + wa.w]:
			var j: int = n0
			if j < 0 or j >= wa.amount.size() or wa.active.has(j) or fz and wa.frozen[i] == 1 and wa.frozen[j] == 1:
				continue
			var dl := wa.level_m(i) - wa.level_m(j)
			if dl > 0.0 and wa.amount[i] > 0.0 or dl < 0.0 and wa.amount[j] > 0.0:
				worst = maxf(worst, absf(dl))
	return worst


func _t14b_calm_lake() -> void:
	var a := _cycle_game("pruef_see_ruhe", 9, "regen", {})
	var b := _env()                          # zum Speichern eine ausgelieferte Karte („Lichtung im Jahreslauf“)
	var rb := b.new_game(12345, "lichtung_jahreslauf")
	if a == null or not rb.get("ok", false):
		_check("M9 Ruhe am See", false, "Spiel nicht gestartet")
		return
	var cb: ClimateModule = b.modules.get_module("world.climate")
	var ca: ClimateModule = a.modules.get_module("world.climate")
	var wa: WaterSystem = a.world.water
	_run(a, 145.0)         # sechs Spielstunden Regen (4 mm je Stunde), 20 s nach der letzten Buchung
	_run(b, 20.0)
	cb.hydro.add_precip(25.0, false)         # Platzregen: das Ufer wird überspült
	_run(b, 50.0)
	var act := wa.active.size()
	var worst := 0.0
	var lake_mm := 0.0
	var lake_n := 0
	var shore_mm := 0.0
	var shore_n := 0
	for i in ca.hydro.all_wet:
		if float(wa.ground[i]) * wa.cell < ca.hydro.ref_level_m - 1e-9:
			lake_mm += (wa.level_m(i) - ca.hydro.ref_level_m) * 1000.0
			lake_n += 1
	for i in wa.outside:
		if ca.hydro.shore_of[int(i)] != -1:
			shore_mm += (wa.level_m(int(i)) - ca.hydro.ref_level_m) * 1000.0
			shore_n += 1
	lake_mm /= maxf(float(lake_n), 1.0)
	shore_mm /= maxf(float(shore_n), 1.0)
	for i in wa.amount.size():
		if wa.amount[i] <= 0.0 or wa.active.has(i):
			continue
		for j in [i + 1 if i % wa.w + 1 < wa.w else -1, i + wa.w]:
			if int(j) >= 0 and int(j) < wa.amount.size() and wa.amount[int(j)] > 0.0 and not wa.active.has(int(j)):
				worst = maxf(worst, absf(wa.level_m(i) - wa.level_m(int(j))))
	_check("M9 See im Regen kommt zur Ruhe: nach sechs Spielstunden (See %.1f mm über dem Bezug) rechnet das Wassermodell %d von %d nassen Spalten; ruhende Nachbarn unterscheiden sich um höchstens %.2f mm (Ruheschwelle %.2f mm)" % [lake_mm, act, ca.hydro.all_wet.size() + shore_n, worst * 1000.0, wa.rest_m * 1000.0],
		lake_mm > 2.0 and float(act) < 0.25 * float(ca.hydro.all_wet.size() + shore_n) and worst <= wa.rest_m + 1e-9 and absf(wa.rest_m - 0.001) < 1e-12)
	_check("M9 Überspültes Ufer: %d Spalten auf Seehöhe stehen unter Wasser und folgen dem See (%.1f mm / See %.1f mm); Regen darauf zählt einmal; Buchung geht auf (%s m³)" % [shore_n, shore_mm, lake_mm, str(ca.hydro.balance_error_m3())],
		(shore_n == 0 or absf(shore_mm - lake_mm) <= 2.0) and absf(ca.hydro.balance_error_m3()) < 1e-9 and a.audit().is_empty(), str(a.audit()).left(200))
	# Alpha 1.9 (T29, Nachtrag): auch der Rand der überspülten Fläche – kein Paar (nass–trocken eingeschlossen) schläft mit
	# einem Gefälle, das in einem geladenen Spiel (dort ist jede nasse Spalte wach) sofort fließen würde
	var sa := _sleeping_slope(wa)
	var sb := _sleeping_slope(b.world.water)
	_check("M9 Kein schlafendes Gefälle: an keinem ruhenden Paar von Nachbarspalten – auch zwischen überspültem und trockenem Ufer – steht das Wasser um mehr als die Ruheschwelle höher (größte Differenz %.3f mm im See im Regen, %.3f mm nach dem Platzregen; Schwelle %.2f mm)" % [sa * 1000.0, sb * 1000.0, wa.rest_m * 1000.0],
		sa <= wa.rest_m + 1e-9 and sb <= b.world.water.rest_m + 1e-9 and b.world.water.outside.size() > 0)
	# Verzeichnis = Zustand: alles Wasser außerhalb der Gewässer und nur das
	var dir_ok := true
	for i in wa.amount.size():
		if wa.body_mask[i] == 0 and (wa.amount[i] > 0.0) != wa.outside.has(i):
			dir_ok = false
	_check("M9 Das Verzeichnis des Wassers außerhalb der Gewässer stimmt nach %d Wasserschritten mit den Mengen überein (%d Spalten)" % [wa.steps, wa.outside.size()], dir_ok)
	# geladen = ununterbrochen: gleiche Wassermengen, bitgleich, über weitere drei Buchungen
	var path := "user://saves/_see_ruhe.json"
	var sv := SaveManager.save(b, path)
	var c := _env()
	var ld := SaveManager.load_into(c, path)
	if sv.get("ok", false) and ld.get("ok", false):
		var out0 := b.world.water.outside.size()
		# Alpha 1.9 (T29, Nachtrag 2): der JSON-Leser der Engine verliert die letzten Stellen kleiner Zahlen – die Zahlen von Wetter und
		# Wasserkreislauf stehen deshalb zusätzlich als Bytes im Spielstand
		var c0: ClimateModule = c.modules.get_module("world.climate")
		var n1: Array = []
		var n2: Array = []
		SaveManager._numbers(cb.save_section().get("hydro", {}), n1)
		SaveManager._numbers(c0.save_section().get("hydro", {}), n2)
		SaveManager._numbers(cb.save_section().get("weather", {}), n1)
		SaveManager._numbers(c0.save_section().get("weather", {}), n2)
		var damaged: Dictionary = cb.save_section()
		damaged["weather"] = (damaged["weather"] as Dictionary).duplicate(true)
		damaged["weather"]["wind_m_s"] = 3.25
		_check("M9 Wetter und Wasserkreislauf: alle %d Zahlen sind nach dem Laden auf das letzte Bit gleich; eine von Hand geänderte Zahl gilt weiter" % n1.size(),
			n1 == n2 and n1.size() > 60 and float(SaveManager.from_exact(damaged)["weather"]["wind_m_s"]) == 3.25)
		_run(b, 75.0)
		_run(c, 75.0)
		var same := b.world.water.amount.size() == c.world.water.amount.size()
		var first := ""
		if same:
			for i in b.world.water.amount.size():
				if b.world.water.amount[i] != c.world.water.amount[i]:
					same = false
					first = "Spalte %d: %s / %s" % [i, str(b.world.water.amount[i]), str(c.world.water.amount[i])]
					break
		var cc: ClimateModule = c.modules.get_module("world.climate")
		_check("M9 Ruhender See mit überspültem Ufer (%d Spalten beim Speichern): geladenes Spiel = ununterbrochenes Spiel, jede Wassermenge nach drei weiteren Spielstunden bitgleich; Bodenfeuchte ebenso" % out0,
			out0 > 0 and same and cb.hydro.soil_mm == cc.hydro.soil_mm and cb.hydro.steps == cc.hydro.steps, first)
	else:
		_check("M9 Ruhender See: speichern und laden", false, str(sv.get("message", "")) + " / " + str(ld.get("message", "")))
	# Navigation: hebt der Regen den Spiegel über eine Tiefengrenze, erfährt es die Wegsuche (bis 1.8 nicht)
	var h: HydrologySystem = ca.hydro
	var col := -1
	for i in h.all_wet:
		if float(wa.ground[i]) * wa.cell < h.ref_level_m - 1e-9 and h.edge[i] == 0:
			col = i
			break
	if col >= 0 and not wa.depth_marks.is_empty():
		var keep := wa.depth_marks
		h._step(wa, 1.0, 0.0, 0.0, 1.0)              # vorgemerkten Regen verbrauchen (ein Schritt bei 0 °C: keine Verdunstung)
		var dep := wa.depth_m(col)
		wa.depth_marks = PackedFloat64Array([dep + 0.002])
		h.add_precip(20.0, false)
		h.crossed = PackedInt32Array()
		h._step(wa, 1.0, 0.0, 0.0, 1.0)
		_check("M9 Steigt der See durch Regen über eine Tiefengrenze der Navigation, meldet der Wasserkreislauf die Spalte (%.3f → %.3f m, Grenze %.3f m; %d Spalten gemeldet)" % [dep, wa.depth_m(col), dep + 0.002, h.crossed.size()],
			wa.depth_m(col) > dep + 0.002 and col in Array(h.crossed))
		wa.depth_marks = keep


# ── AP7 / M7b: Wirkung der Temperatur auf Wesen ───

func _t15_organisms() -> void:
	var cm := ClimateModule.new()
	cm._setup_bio(db.config("climate").get("organisms", {}))
	_check("M7b Kälte senkt den Stoffwechsel (Q10 = 2): Faktor 1 bei 20 °C, ½ bei 10 °C, ¼ bei 0 °C, 2 bei 30 °C; begrenzt auf 0,15 … 3",
		absf(cm.metabolic_factor_c(20.0) - 1.0) < 1e-12 and absf(cm.metabolic_factor_c(10.0) - 0.5) < 1e-12 and absf(cm.metabolic_factor_c(0.0) - 0.25) < 1e-12 and absf(cm.metabolic_factor_c(30.0) - 2.0) < 1e-12
		and cm.metabolic_factor_c(-40.0) == 0.15 and cm.metabolic_factor_c(60.0) == 3.0 and cm.metabolic_factor_c(5.0) < cm.metabolic_factor_c(6.0))
	_check("M7b Photosynthese und Temperatur: bei Frost 0, bei 6 °C die Hälfte, ab 12 °C voll, über 32 °C fallend bis 0 bei 45 °C",
		cm.photosynthesis_factor_c(-3.0) == 0.0 and cm.photosynthesis_factor_c(0.0) == 0.0 and absf(cm.photosynthesis_factor_c(6.0) - 0.5) < 1e-12 and cm.photosynthesis_factor_c(12.0) == 1.0
		and cm.photosynthesis_factor_c(25.0) == 1.0 and cm.photosynthesis_factor_c(38.5) < 1.0 and cm.photosynthesis_factor_c(38.5) > 0.0 and cm.photosynthesis_factor_c(45.0) == 0.0)
	var e := ClimateModule.check_organisms({"gibt_es_nicht": 1.0}) + ClimateModule.check_organisms({"q10": 0.0}) + ClimateModule.check_organisms({"photo_full_c": -5.0}) + ClimateModule.check_organisms({"rate_min": "kalt"})
	_check("M7b Ungültige Werte (unbekannter Name, Q10 = 0, volle Photosynthese unter dem Nullpunkt, Text statt Zahl) werden abgewiesen", e.size() == 4, str(e))
	# Im Spiel: Sommer gegen Winter bei klarem Himmel, je 150 s ab 07:12
	var su := _cycle_game("pruef_org_sommer", 9, "klar", {})
	var wi := _cycle_game("pruef_org_winter", 26, "klar", {})
	var li := _env()
	var rl := li.new_game(int(db.config("world").get("seed", 12345)))
	if su == null or wi == null or not rl.get("ok", false):
		_check("M7b Temperatur wirkt im Spiel", false, "Spiel nicht gestartet")
		return
	_run(su, 150.0)
	_run(wi, 150.0)
	_run(li, 5.0)
	var csu: ClimateModule = su.modules.get_module("world.climate")
	var cwi: ClimateModule = wi.modules.get_module("world.climate")
	var basal_cfg := float(db.config("life").get("metabolism", {}).get("basal_w_per_kg", 1.0))
	var fac_ok := true
	var bal := 0.0
	var f_su := 0.0
	var f_wi := 0.0
	var n := 0
	for pair in [[su, csu], [wi, cwi]]:
		var life: LifeSimulation = pair[0]
		var cmod: ClimateModule = pair[1]
		for cid in life.ctx.creatures:
			var cr: Creature = life.ctx.creatures[cid]
			if not cr.alive:
				continue
			var want := cmod.metabolic_factor_c(cmod.air_c(cr.position))
			var got := float(cr.metabolism.last_power["basal_w"]) / (basal_cfg * cr.mass_kg)
			if absf(got - want) > 1e-9 or absf(cr.metabolism.rate_factor - want) > 1e-12:
				fac_ok = false
			bal = maxf(bal, absf(cr.metabolism.energy_balance_error()))
			if life == su:
				f_su += got
				n += 1
			else:
				f_wi += got
	var legacy_ok := true
	for cid in li.ctx.creatures:
		if (li.ctx.creatures[cid] as Creature).metabolism.rate_factor != 1.0:
			legacy_ok = false
	var e_su := _light_energy(su)
	var e_wi := _light_energy(wi)
	_check("M7b Im Spiel: der Grundumsatz jedes Wesens folgt der Lufttemperatur an seinem Ort (Sommer und Winter, alle Wesen); im Winter deutlich niedriger als im Sommer (Winterruhe); Energiebilanz geht auf",
		fac_ok and n > 0 and f_wi / float(n) < 0.5 * f_su / float(n) and bal < 1e-6 and su.audit().is_empty() and wi.audit().is_empty(),
		"mittlerer Faktor Sommer %.2f (%.1f °C), Winter %.2f (%.1f °C)" % [f_su / float(maxi(n, 1)), csu.base_air_c(), f_wi / float(maxi(n, 1)), cwi.base_air_c()])
	_check("M7b Im Spiel: bei Frost und knapp darüber bringt auch die Wintersonne kaum Lichtenergie (Winter unter 10 % des Sommers, 150 s ab 07:12)",
		e_su > 0.0 and e_wi < 0.10 * e_su, "Sommer %.0f J, Winter %.0f J (%.1f %%)" % [e_su, e_wi, e_wi / maxf(e_su, 1.0) * 100.0])
	_check("E1 „Lichtung“ (gleichmaessig): Temperatur wirkt nicht – Faktor der Stoffwechselrate bleibt bei allen Wesen 1", legacy_ok)
	notes.append("AP7 Wirkung der Temperatur, 150 s ab 07:12, klarer Himmel: Sommer %.1f °C → Stoffwechselfaktor %.2f, Lichtenergie %.0f J; Winter %.1f °C → Faktor %.2f, Lichtenergie %.0f J" % [csu.base_air_c(), f_su / float(maxi(n, 1)), e_su, cwi.base_air_c(), f_wi / float(maxi(n, 1)), e_wi])
	var sec := csu.save_section()
	var bad := (sec.duplicate(true) as Dictionary)
	bad["organisms"]["q10"] = -1.0
	var probe := _cycle_game("pruef_org_laden", 9, "klar", {})
	if probe != null:
		var cp: ClimateModule = probe.modules.get_module("world.climate")
		var r_bad := cp.load_section(JSON.parse_string(JSON.stringify(bad, "", true, true)))
		var r_ok := cp.load_section(JSON.parse_string(JSON.stringify(sec, "", true, true)))
		_check("A7 Spielstand: Abschnitt „world.climate“ trägt die Werte für die Wirkung auf Lebewesen; ungültige Werte werden abgewiesen",
			float(sec.get("organisms", {}).get("q10", 0.0)) == 2.0 and not r_bad.get("ok", true) and r_ok.get("ok", false), str(r_bad.get("message", "")))


# ── AP11 / M1b, M5, M8: sichtbarer Himmel ─────────

func _t16_sky_view() -> void:
	# Drehung der Himmelskugel = SkyModel.star_vector (für jede Breite, Jahreszeit und Uhrzeit), echte Drehung
	var rng := RandomNumberGenerator.new()
	rng.seed = 1311
	var worst := 0.0
	var det_ok := true
	for i in 300:
		var sk := _sky([50.0, -30.0, 0.0, 70.0][i % 4])
		var ra := rng.randf() * TAU
		var dec := asin(rng.randf_range(-1.0, 1.0))
		var yf := rng.randf()
		var tod := rng.randf()
		var b := SkyView.dome_basis(sk.latitude_deg, yf, tod)
		var p := b * Vector3(cos(dec) * cos(ra), -cos(dec) * sin(ra), sin(dec))
		worst = maxf(worst, p.distance_to(sk.star_vector(yf, tod, ra, dec)))
		if absf(b.determinant() - 1.0) > 1e-4:
			det_ok = false
	_check("M5 Darstellung: die Drehung der Himmelskugel bildet jeden Stern auf dieselbe Richtung ab wie das Himmelsmodell (300 Fälle, vier Breiten, Abweichung < 1e-5) und ist eine echte Drehung",
		worst < 1e-5 and det_ok, "größte Abweichung %s" % str(worst))
	var view := SkyView.new()
	var leg := DayNightSystem.new()
	leg.setup(db.config("life"))
	leg.setup_climate(db.config("climate"))
	view.update(leg, null, 300.0, Vector3.ZERO, Vector3.ZERO, 200.0)
	var legacy_hidden := not view.active and not view.visible and view.star_alpha == 0.0
	var dn := _dn_year()
	var cal := dn.calendar
	var t_mid := cal.time_at(4, 0.0)      # Mitternacht, Vollmond
	var t_noon := cal.time_at(4, 0.5)
	view.update(dn, null, t_mid, Vector3(5, 3, 5), Vector3(5, 0, 5), 200.0)
	var night_ok := view.active and view.visible and view.star_alpha == 1.0 and view._stars.visible and view._lines.visible and view._stars.multimesh.instance_count == dn.stars.stars.size() \
		and view._lines.mesh != null and view._lines.mesh.get_surface_count() == 1 and not view._sun.visible and view._moon.visible and view.position == Vector3(5, 3, 5)
	var moon_dir := view._moon.position.normalized()
	var moon_ok := moon_dir.distance_to(dn.sky.moon_vector(cal.year_fraction(t_mid), dn.time_of_day(t_mid), dn.moon_phase(t_mid))) < 1e-4 and moon_dir.y > 0.3
	view.update(dn, null, t_noon, Vector3.ZERO, Vector3.ZERO, 200.0)
	var day_ok := view.star_alpha == 0.0 and not view._stars.visible and view._sun.visible and view._sun.position.normalized().distance_to(dn.sky.sun_vector(cal.year_fraction(t_noon), 0.5)) < 1e-4 and not view._moon.visible
	_check("E1 Darstellung: im Profil „gleichmaessig“ bleibt der Himmel wie bisher (Himmelsansicht aus)", legacy_hidden)
	_check("M5/M4 Darstellung bei Nacht: alle Sterne der Welt und die Sternbildlinien sichtbar, Vollmond hoch am Himmel in der Richtung des Modells, keine Sonne; der Himmel folgt der Kamera",
		night_ok and moon_ok, "Sterne %d, Mondhöhe %.2f" % [view._stars.multimesh.instance_count if view._stars.multimesh != null else 0, moon_dir.y])
	_check("M3b Darstellung am Tag: keine Sterne, Sonnenscheibe in der Richtung des Modells, Vollmond unter dem Horizont", day_ok)
	# Wetter: Wolken nach Bewölkung, Regen, Schnee, Blitz
	var cm := ClimateModule.new()
	cm.enabled = true
	cm.weather.setup(db.config("climate").get("weather", {}))
	cm.weather.cloud = 0.5
	cm.weather.rain_mm_h = 0.0
	view.update(dn, cm, t_noon, Vector3.ZERO, Vector3.ZERO, 200.0)
	var half := view.clouds_shown == 24 and not view.raining
	cm.weather.cloud = 1.0
	cm.weather.rain_mm_h = 5.0
	cm.weather.snowing = false
	cm.last_flash = {"t": t_noon - 0.1, "pos": Vector3.ZERO}
	view.update(dn, cm, t_noon, Vector3.ZERO, Vector3.ZERO, 200.0)
	var rain_ok := view.clouds_shown == 48 and view.raining and not view.snowing and absf(view.flash - 0.6) < 1e-6
	cm.weather.snowing = true
	cm.last_flash = {}
	view.update(dn, cm, t_mid, Vector3.ZERO, Vector3.ZERO, 200.0)
	var snow_ok := view.snowing and view.flash == 0.0 and not view._stars.visible     # geschlossene Wolkendecke verdeckt die Sterne
	cm.weather.cloud = 0.0
	cm.weather.rain_mm_h = 0.0
	view.update(dn, cm, t_mid, Vector3.ZERO, Vector3.ZERO, 200.0)
	var clear_ok := view.clouds_shown == 0 and not view.raining and not view._rain.emitting and view._stars.visible
	_check("M8 Darstellung des Wetters: Wolkenzahl folgt der Bewölkung (halb bedeckt = 24 von 48, bedeckt = 48, klar = 0); Regen und Schnee nur bei Niederschlag; Blitz hellt 0,25 s lang auf; geschlossene Wolken verdecken die Sterne",
		half and rain_ok and snow_ok and clear_ok, "halb %s, Regen %s, Schnee %s, klar %s" % [str(half), str(rain_ok), str(snow_ok), str(clear_ok)])
	view.free()


# ── AP8 / M10: Wesen nehmen Himmel und Wetter wahr ─

static func _percept(day: int, light: int, clouds: bool, precip: bool, cold: bool, moon: float) -> Dictionary:
	return {"t": 0.0, "tag": day, "licht": light, "niederschlag": precip, "schnee": false, "wolken": clouds, "wind": false, "kalt": cold, "blitz": false, "mond": moon}


func _t17_sky_awareness() -> void:
	var mc: Dictionary = db.config("mind")
	# 1. Vermutung „Auf dunkle Wolken folgt Regen“ aus der Folge der Wahrnehmungen
	var bs := BeliefStore.new()
	var rec := SkyAwarenessModule.new_record()
	SkyAwarenessModule.observe(rec, _percept(0, 2, true, false, false, -1.0), bs, 25.0, mc)
	var none_yet := not bs.has_belief("sky:wolken_regen")
	SkyAwarenessModule.observe(rec, _percept(0, 2, true, true, false, -1.0), bs, 50.0, mc)
	var after_rain: Dictionary = bs.items.get("sky:wolken_regen", {})
	var s1 := int(after_rain.get("n_support", 0))
	var conf1 := bs.confidence("sky:wolken_regen", mc)
	SkyAwarenessModule.observe(rec, _percept(0, 2, true, false, false, -1.0), bs, 75.0, mc)      # es regnete gerade: keine neue Aussage
	SkyAwarenessModule.observe(rec, _percept(0, 2, true, false, false, -1.0), bs, 100.0, mc)     # Wolken ohne Regen, danach wieder kein Regen
	var h: Dictionary = bs.items.get("sky:wolken_regen", {})
	_check("M10b Vermutung aus eigener Wahrnehmung: dunkle Wolken, dann Regen → „Auf dunkle Wolken folgt bald Regen oder Schnee“ (1 Beleg, Konfidenz höchstens 0,2); Wolken ohne Regen → 1 Gegenbeleg; vorher gibt es die Vermutung nicht",
		none_yet and s1 == 1 and conf1 > 0.0 and conf1 <= 0.2 + 1e-9 and int(h.get("n_support", 0)) == 1 and int(h.get("n_contra", 0)) == 1 and str(h.get("kind", "")) == "sky_pattern"
		and BeliefStore.statement(h) == "Auf dunkle Wolken folgt bald Regen oder Schnee", "%s | Konfidenz nach 1 Beleg %.3f" % [BeliefStore.statement(h) if not h.is_empty() else "–", conf1])
	# 2. „Nach der Dunkelheit wird es wieder hell“: nur beim Übergang, nicht in jeder hellen Stunde
	var b2 := BeliefStore.new()
	var r2 := SkyAwarenessModule.new_record()
	for l in [0, 0, 1, 2, 2, 2, 1, 0, 2]:
		SkyAwarenessModule.observe(r2, _percept(0, l, false, false, false, -1.0), b2, 0.0, mc)
	var hd: Dictionary = b2.items.get("sky:dunkel_hell", {})
	_check("M10b „Nach der Dunkelheit wird es wieder hell“: zwei Nächte erlebt → 2 Belege (nicht einer je heller Stunde)", int(hd.get("n_support", 0)) == 2 and int(hd.get("n_contra", 0)) == 0, str(hd.get("n_support", 0)))
	# 3. Kalte Tage und 4. Mond über mehrere Tage (Tageswechsel)
	var b3 := BeliefStore.new()
	var r3 := SkyAwarenessModule.new_record()
	var cold_days := [true, true, false, false, true]
	var moons := [0.1, 0.3, 0.6, 0.9, 0.7, 0.4]
	for d in 6:
		for i in 3:
			SkyAwarenessModule.observe(r3, _percept(d, 0, false, false, bool(cold_days[mini(d, 4)]), float(moons[d])), b3, 0.0, mc)
	var hk: Dictionary = b3.items.get("sky:kalt_bleibt", {})
	var hm: Dictionary = b3.items.get("sky:mond_waechst", {})
	_check("M10b Über mehrere Tage: „Auf einen kalten Tag folgt wieder ein kalter Tag“ (kalt, kalt, warm, warm, kalt → 1 Beleg, 1 Gegenbeleg); „Wird der Mond heller, ist er in der nächsten Nacht noch heller“ (0,1 → 0,3 → 0,6 → 0,9 → 0,7 → 2 Belege, 1 Gegenbeleg)",
		int(hk.get("n_support", 0)) == 1 and int(hk.get("n_contra", 0)) == 1 and int(hm.get("n_support", 0)) == 2 and int(hm.get("n_contra", 0)) == 1,
		"kalt %s/%s, Mond %s/%s" % [str(hk.get("n_support", 0)), str(hk.get("n_contra", 0)), str(hm.get("n_support", 0)), str(hm.get("n_contra", 0))])
	var keys_ok := true
	for k in r3:
		if str(k).contains("jahr") or str(k).contains("season") or str(k).contains("name"):
			keys_ok = false
	_check("M10b Kein vorgegebenes Kalenderwissen: die Aufzeichnung eines Wesens enthält nur Wahrgenommenes (hell/dunkel, Niederschlag, Wolken, Wind, Kälte, Blitz, Mondhelligkeit) und Zähler – keine Jahreszeit, kein Datum, keine Namen",
		keys_ok and not r3.has("jahreszeit") and not r3.has("datum") and SkyAwarenessModule.STATEMENTS.size() == 4)
	# 5. Im Spiel: Winter, bewölkt, dann Regen
	var g := _cycle_game("pruef_wahrnehmung", 26, "bewoelkt", {})
	var li := _env()
	var rl := li.new_game(int(db.config("world").get("seed", 12345)))
	if g == null or not rl.get("ok", false):
		_check("M10a Wahrnehmung im Spiel", false, "Spiel nicht gestartet")
		return
	var sm: SkyAwarenessModule = g.modules.get_module("mind.sky")
	_run(g, 50.0)
	var alive: Array = []
	for cid in g.ctx.creatures:
		if (g.ctx.creatures[cid] as Creature).alive:
			alive.append(cid)
	var first := int(alive[0])
	var txt := sm.sense_text(first)
	var sensed := sm.sense.size() == alive.size() and bool(sm.sense[first]["wolken"]) and bool(sm.sense[first]["kalt"]) and not bool(sm.sense[first]["niederschlag"])
	var ws: WeatherSystem = (g.modules.get_module("world.climate") as ClimateModule).weather
	ws.kind = "regen"
	ws.rain_mm_h = 4.0
	_run(g, 25.0)
	var with_belief := 0
	for cid in alive:
		var cr: Creature = g.ctx.creatures[cid]
		if cr.alive and cr.beliefs.has_belief("sky:wolken_regen") and int(cr.beliefs.items["sky:wolken_regen"]["n_support"]) == 1:
			with_belief += 1
	_check("M10a Im Spiel (Winter, bedeckt): jedes lebende Wesen nimmt je Spielstunde wahr – dunkle Wolken, Kälte, hell oder dunkel; Wahrnehmung in Worten für den Spieler",
		sensed and txt.contains("dunkle Wolken") and txt.contains("kalt") and int(sm.stats["proben"]) >= alive.size() * 3 - 3, "%s | Proben %d" % [txt, int(sm.stats["proben"])])
	_check("M10b Im Spiel: als es nach den dunklen Wolken regnet, bekommt jedes lebende Wesen die Vermutung „Auf dunkle Wolken folgt bald Regen oder Schnee“ mit einem Beleg",
		with_belief == alive.size() and with_belief > 40 and sm.sense_text(first).contains("Regen") and g.audit().is_empty(), "%d von %d Wesen" % [with_belief, alive.size()])
	# 6. Spielstand und Lichtung
	var sec := sm.save_section()
	var copy := SkyAwarenessModule.new()
	var lr := copy.load_section(JSON.parse_string(JSON.stringify(sec, "", true, true)))
	var same: bool = lr.get("ok", false) and JSON.stringify(TestWorldLarge._n(copy.save_section())) == JSON.stringify(TestWorldLarge._n(sec))
	_run(li, 30.0)
	var lsm: SkyAwarenessModule = li.modules.get_module("mind.sky")
	var legacy_ok := lsm != null and lsm.sense.is_empty() and int(lsm.stats["proben"]) == 0
	for cid in li.ctx.creatures:
		for key in (li.ctx.creatures[cid] as Creature).beliefs.items:
			if str(key).begins_with("sky:"):
				legacy_ok = false
	_check("A7 Spielstand: die Aufzeichnungen der Himmelswahrnehmung stehen im Abschnitt „mind.sky“ und sind nach dem Laden gleich", same and (sec["sky_sense"] as Dictionary).size() == sm.sense.size())
	_check("E1 „Lichtung“ (gleichmaessig): keine Himmelswahrnehmung, keine Vermutungen über Himmel und Wetter", legacy_ok)


# ── AP10 / M2, A9, X4: Zeitraffer ─────────────────

## Vergleicht zwei Spiele bereichsweise (Wesen, Nahrung, Bilanz, Soziales, Wetter, Wasserkreislauf, Wasser). "" = gleich.
func _same_state(a: LifeSimulation, b: LifeSimulation) -> String:
	var sa := SaveManager.snapshot(a)
	var sb := SaveManager.snapshot(b)
	for k in ["creatures", "foods", "items", "ledger", "social", "material_pieces", "communication", "work", "experiments"]:
		var d := TestTechnology.first_diff(TestWorldLarge._n(sa.get(k)), TestWorldLarge._n(sb.get(k)), k)
		if d != "":
			return d
	if a.ctx.now() != b.ctx.now() or a.sim.clock.tick_count != b.sim.clock.tick_count:
		return "Zeit %s ≠ %s" % [str(a.ctx.now()), str(b.ctx.now())]
	var ca: ClimateModule = a.modules.get_module("world.climate")
	var cb: ClimateModule = b.modules.get_module("world.climate")
	if JSON.stringify(ca.save_section(), "", true, true) != JSON.stringify(cb.save_section(), "", true, true):
		return "Klima, Wetter oder Wasserkreislauf weichen ab"
	if a.world.water.total() != b.world.water.total():
		return "Wassermenge %s ≠ %s" % [str(a.world.water.total()), str(b.world.water.total())]
	var ma: SkyAwarenessModule = a.modules.get_module("mind.sky")
	var mb: SkyAwarenessModule = b.modules.get_module("mind.sky")
	if JSON.stringify(ma.save_section(), "", true, true) != JSON.stringify(mb.save_section(), "", true, true):
		return "Himmelswahrnehmung weicht ab"
	return ""


func _t18_time_lapse() -> void:
	var seed_v := int(db.config("world").get("seed", 12345))
	# Jahreslauf mit Regen (Wetter, Wasserkreislauf, Temperatur, Wahrnehmung aktiv): 60 s einzeln gegen 60 s im Zeitraffer 10× und 5×
	var one := _cycle_game("pruef_raffer_1", 9, "regen", {})
	var ten := _cycle_game("pruef_raffer_10", 9, "regen", {})
	var five := _cycle_game("pruef_raffer_5", 9, "regen", {})
	if one == null or ten == null or five == null:
		_check("A9 Zeitraffer", false, "Spiel nicht gestartet")
		return
	_run(one, 60.0)
	var n10 := 0
	for i in 360:
		n10 += ten.step_many(DT, 10)
	var n5 := 0
	for i in 720:
		n5 += five.step_many(DT, 5)
	var d10 := _same_state(one, ten)
	var d5 := _same_state(one, five)
	_check("A9 Zeitraffer ändert nichts: 60 s Simulationszeit mit 10× (360 Bilder zu je 10 Schritten) und mit 5× ergeben genau denselben Zustand wie 3.600 einzelne Schritte – Wesen, Nahrung, Bilanzen, Wetter, Wasserkreislauf, Wassermenge, Wahrnehmung",
		n10 == 3600 and n5 == 3600 and d10 == "" and d5 == "", (d10 + " " + d5).strip_edges().substr(0, 200))
	# Prüfung je Modul nach dem Zeitraffer: Konsistenzprüfung aller Module, Energiebilanz je Wesen, Buchung des Wasserkreislaufs, Stoffbilanz der Nahrung
	var worst := 0.0
	for cid in ten.ctx.creatures:
		worst = maxf(worst, absf((ten.ctx.creatures[cid] as Creature).metabolism.energy_balance_error()))
	var cm: ClimateModule = ten.modules.get_module("world.climate")
	var mod_problems: Array = []
	for mid in ten.modules.ids():
		var m: SimModule = ten.modules.get_module(mid)
		for pr in m.audit():
			mod_problems.append("%s: %s" % [mid, str(pr)])
	_check("M2/X4 Zeitraffer, Prüfung je Modul: nach 60 s mit 10× melden alle %d Module keine Unstimmigkeit; Energiebilanz jedes Wesens geht auf; Wasserkreislauf ohne Buchungsfehler; Gesamtprüfung ohne Befund" % ten.modules.ids().size(),
		mod_problems.is_empty() and worst < 1e-6 and absf(cm.hydro.balance_error_m3()) < 1e-9 and ten.audit().is_empty(), "; ".join(mod_problems).substr(0, 200))
	# Rechenbudget: bei zu wenig Zeit weniger Schritte – langsamer, nie größere Schritte
	var t_before := ten.ctx.now()
	var ticks_before: int = ten.sim.clock.tick_count
	var n := ten.step_many(DT, 10, 0.0)
	_check("M2 Kommt der Rechner nicht mit (Rechenbudget 0 ms), rechnet der Zeitraffer weniger Schritte statt größerer: mindestens einer, die Zeit rückt um genau Schritte × 1/60 s vor",
		n >= 1 and n < 10 and ten.sim.clock.tick_count - ticks_before == n and absf((ten.ctx.now() - t_before) - float(n) * DT) < 1e-9, "%d Schritt(e)" % n)
	# Auch die alte Karte: Zeitraffer = dieselbe Folge
	var la := _env()
	var lb := _env()
	var ra := la.new_game(seed_v)
	var rb := lb.new_game(seed_v)
	if ra.get("ok", false) and rb.get("ok", false):
		_run(la, 20.0)
		for i in 240:
			lb.step_many(DT, 5)
		var dl := TestTechnology.first_diff(TestWorldLarge._n(SaveManager.snapshot(la).get("creatures")), TestWorldLarge._n(SaveManager.snapshot(lb).get("creatures")), "creatures")
		_check("A9 Zeitraffer auf der „Lichtung“ (gleichmaessig): 20 s mit 5× = 1.200 einzelne Schritte (Zustand der Wesen gleich)", dl == "" and la.ctx.now() == lb.ctx.now(), dl.substr(0, 160))
	# Pause: kein Schritt
	one.sim.set_paused(true)
	var tp := one.ctx.now()
	var np := one.step_many(DT, 10)
	_check("M2 In der Pause rechnet der Zeitraffer nichts", np == 0 and one.ctx.now() == tp)


# ── AP9 / M6, A4, D13: Gezeiten und Insel ─────────

## Vorlage „Insel“ im Speicher: andere Seitenlänge, Starttag, Klimawerte (nicht gelistet).
func _island_template(tid: String, side_m: float, start_day: int, climate_extra: Dictionary = {}) -> MapTemplate:
	var base := MapTemplate.load_id("insel")
	var t := MapTemplate.new()
	t.id = tid
	t.raw = base.raw.duplicate(true)
	t.raw["id"] = tid
	t.raw["listed"] = false
	if side_m > 0.0:
		t.raw["size_m"] = [side_m, base.size_m.y, side_m]
	var cl: Dictionary = (t.raw.get("climate", {}) as Dictionary).duplicate(true)
	cl["calendar"] = {"start_day_of_year": start_day}
	for k in climate_extra:
		cl[k] = climate_extra[k]
	t.raw["climate"] = cl
	t._read()
	return t


func _tide(overrides: Dictionary = {}) -> TideSystem:
	var ts := TideSystem.new()
	var c: Dictionary = (db.config("climate").get("tides", {}) as Dictionary).duplicate(true)
	for k in overrides:
		c[k] = overrides[k]
	ts.setup(c)
	return ts


func _t19_tides() -> void:
	# ── 1. Modell (reine Funktion von Tageszeit und Mondphase) ──
	var ts := _tide()
	var am := float(ts.p["moon_amplitude_m"])
	var a_s := float(ts.p["sun_amplitude_m"])
	_check("M6 Gezeitenmodell bei Neumond (Sonne und Mond in einer Linie): Hochwasser mittags und um Mitternacht (+%.2f m), Niedrigwasser um 6 und 18 Uhr (−%.2f m)" % [am + a_s, am + a_s],
		absf(ts.offset_m(0.5, 0.0) - (am + a_s)) < 1e-12 and absf(ts.offset_m(0.0, 0.0) - (am + a_s)) < 1e-12
		and absf(ts.offset_m(0.25, 0.0) + (am + a_s)) < 1e-12 and absf(ts.offset_m(0.75, 0.0) + (am + a_s)) < 1e-12 and ts.max_amplitude_m() == am + a_s)
	# Zwei Hochwasser und zwei Niedrigwasser je Mondtag (8/7 Spieltag bei 8 Tagen Mondumlauf)
	var sky := _sky(50.0)
	var lunar_day := 1.0 / (1.0 - 1.0 / sky.moon_period_days)
	var highs := 0
	var lows := 0
	var steps := 4000
	var prev2 := 0.0
	var prev1 := 0.0
	for i in steps + 2:
		var day := lunar_day * float(i) / float(steps) + 0.013
		var v := ts.offset_m(fposmod(day, 1.0), sky.moon_phase(day))
		if i >= 2:
			if prev1 > prev2 and prev1 > v:
				highs += 1
			if prev1 < prev2 and prev1 < v:
				lows += 1
		prev2 = prev1
		prev1 = v
	_check("M6 Zwei Hochwasser und zwei Niedrigwasser je Mondtag (%.3f Spieltage)" % lunar_day, highs == 2 and lows == 2, "Hochwasser %d, Niedrigwasser %d" % [highs, lows])
	# Spring- und Nipptide: Tidenhub aus dem Tagesverlauf bei fester Mondphase
	var ranges := {}
	for ph in [0.0, 0.25, 0.5, 0.75]:
		var lo := INF
		var hi := -INF
		for i in 2000:
			var v := ts.offset_m(float(i) / 2000.0, ph)
			lo = minf(lo, v)
			hi = maxf(hi, v)
		ranges[ph] = hi - lo
	_check("M6 Springtide bei Neumond und Vollmond (Tidenhub %.2f m), Nipptide bei Halbmond (%.2f m); range_m liefert dieselben Werte" % [2.0 * (am + a_s), 2.0 * (am - a_s)],
		absf(float(ranges[0.0]) - 2.0 * (am + a_s)) < 1e-4 and absf(float(ranges[0.5]) - 2.0 * (am + a_s)) < 1e-4 and absf(float(ranges[0.25]) - 2.0 * (am - a_s)) < 1e-4
		and absf(float(ranges[0.75]) - 2.0 * (am - a_s)) < 1e-4 and absf(ts.range_m(0.0) - float(ranges[0.0])) < 1e-4 and absf(ts.range_m(0.25) - float(ranges[0.25])) < 1e-4, str(ranges))
	# Der Mond führt: ohne Sonnenanteil liegt das Hochwasser genau beim Höchststand des Mondes (und gegenüber)
	var moon_only := _tide({"sun_amplitude_m": 0.0})
	var lead_ok := true
	for ph in [0.1, 0.3, 0.62]:
		var tod_top: float = fposmod(0.5 + ph, 1.0)            # Mond im Süden am höchsten (Stundenwinkel 0)
		lead_ok = lead_ok and absf(moon_only.offset_m(tod_top, ph) - am) < 1e-12 and absf(moon_only.offset_m(fposmod(tod_top + 0.5, 1.0), ph) - am) < 1e-12 \
			and absf(moon_only.offset_m(fposmod(tod_top + 0.25, 1.0), ph) + am) < 1e-12 \
			and absf(sky.moon_elevation_deg(0.0, tod_top, ph) - rad_to_deg(asin(sky.sphere_sin_elevation(sky.declination_rad(ph), 0.0)))) < 1e-9
	var lag := _tide({"sun_amplitude_m": 0.0, "lag_h": 2.0})
	_check("M6 Das Hochwasser folgt dem Mond: ohne Sonnenanteil genau bei seinem Höchststand und 12 Mondstunden später; lag_h verschiebt es (2 h → 2 h später)",
		lead_ok and absf(lag.offset_m(0.5 + 2.0 / 24.0, 0.0) - am) < 1e-12 and lag.offset_m(0.5, 0.0) < am - 0.05)
	_check("M6 Prüfung der Gezeitenwerte: unbekannter Wert, negative Amplitude und cycle_s ≤ 0 werden abgewiesen; die gelieferten Werte sind gültig",
		not TideSystem.check({"quatsch": 1.0}).is_empty() and not TideSystem.check({"moon_amplitude_m": -0.1}).is_empty() and not TideSystem.check({"cycle_s": 0.0}).is_empty()
		and TideSystem.check(db.config("climate").get("tides", {})).is_empty())
	# ── 2. A4: Gezeiten nur mit Meer ──
	var all: Array = MapTemplate.list_all(true)
	var sea_ids: Array = []
	for t in all:
		if (t as MapTemplate).sea:
			sea_ids.append((t as MapTemplate).id)
	var seed_v := int(db.config("world").get("seed", 12345))
	var land := _env()
	var rl := land.new_game(seed_v, "lichtung_jahreslauf")
	var lcm: ClimateModule = land.modules.get_module("world.climate")
	var w_before := land.world.water.amount.duplicate()
	if rl.get("ok", false):
		_run(land, 2.0)
	_check("A4 Gezeiten nur mit Meer: von den gelieferten Karten hat nur „insel“ ein Meer; auf einer Karte ohne Meer (Lichtung im Jahreslauf, mit Mond) gibt es kein Gezeitengebiet, keine festgehaltenen Wasserspalten, keinen Eintrag im Spielstand und keine Anzeige",
		sea_ids == ["insel"] and rl.get("ok", false) and not lcm.tide.enabled and lcm.tide.domain_count == 0 and land.world.water.frozen.is_empty()
		and not lcm.save_section().has("tide") and lcm.tide_text() == "" and not land.sky_summary().contains("Pegel") and land.world.sea_mask.is_empty(), str(sea_ids))
	# Meer ohne Mond (Klimaprofil gleichmaessig): der Pegel bleibt stehen, nichts wird festgehalten
	var still := _env()
	var st := _island_template("pruef_insel_still", 112.0, 0, {"profile": "gleichmaessig"})
	var rs := still.new_game(st.default_seed, "", st)
	var scm: ClimateModule = still.modules.get_module("world.climate")
	_check("A4 Insel ohne Mond (Klimaprofil „gleichmaessig“): das Meer liegt ruhig auf Mittelwasser – keine Gezeiten", rs.get("ok", false) and not scm.tide.enabled and still.world.water.frozen.is_empty(), str(rs.get("message", "")))
	# ── 3. Die Insel (D13): Meer ringsum, Gezeitengebiet, Start auf dem Land ──
	var isl := _env()
	var t0 := Time.get_ticks_msec()
	var ri := isl.new_game(MapTemplate.load_id("insel").default_seed, "insel")
	if not ri.get("ok", false):
		_check("M6 Insel", false, str(ri.get("message", "")))
		return
	var ng_ms := Time.get_ticks_msec() - t0
	var cm: ClimateModule = isl.modules.get_module("world.climate")
	var wa: WaterSystem = isl.world.water
	var tide: TideSystem = cm.tide
	var w := wa.w
	var d := wa.d
	var edge_sea := true
	for x in w:
		edge_sea = edge_sea and tide.is_sea(x) and tide.is_sea(x + (d - 1) * w)
	for z in d:
		edge_sea = edge_sea and tide.is_sea(z * w) and tide.is_sea(w - 1 + z * w)
	var land_cols := w * d - tide.domain_count
	var tree: Vector3 = isl.tree_node.position
	var tree_cell := isl.ctx.terrain.world_to_cell(tree)
	var start_dry := not tide.is_sea(tree_cell.x + w * tree_cell.z) and tree.y - tide.mean_level_m >= 2.0 - 1e-6
	var wet_starts: Array = []
	for cid in isl.ctx.creatures:
		var c := isl.ctx.terrain.world_to_cell((isl.ctx.creatures[cid] as Creature).position)
		var ci: int = c.x + w * c.z
		if float(wa.ground[ci]) * wa.cell < tide.mean_level_m - 1e-9 or wa.amount[ci] > 0.0:
			wet_starts.append("%d bei (%d, %d) Boden %d" % [cid, c.x, c.z, wa.ground[ci]])
	start_dry = start_dry and wet_starts.is_empty()
	_check("D13 Karte „Insel“ (192 × 192 m): Meer an allen vier Kartenrändern, dazwischen Land (%d %% der Fläche); der Lebensbaum steht außerhalb des Gezeitengebiets mindestens 2 m über Mittelwasser, kein Wesen beginnt im Wasser oder unter Mittelwasser" % int(round(100.0 * land_cols / float(w * d))),
		edge_sea and tide.enabled and land_cols > int(0.25 * w * d) and land_cols < int(0.7 * w * d) and start_dry and isl.ctx.creatures.size() == 50,
		"neues Spiel %d ms, Land %d Spalten, Rand im Meer %s, Baum %.2f m über Mittelwasser (Zelle %s im Gezeitengebiet: %s), Wesen %d, im Wasser gestartet: %s" % [ng_ms, land_cols, str(edge_sea), tree.y - tide.mean_level_m, str(tree_cell), str(tide.is_sea(tree_cell.x + w * tree_cell.z)), isl.ctx.creatures.size(), str(wet_starts).substr(0, 200)])
	# Aufbau des Gezeitengebiets: tiefes Meer + Uferband, Schwellen, festgehaltene Spalten
	var frozen_ok := wa.frozen.size() == w * d
	var band_set := {}
	for i in tide.cols:
		band_set[i] = true
	var deep_checked := 0
	var deep_ok := true
	var deep_depth_min := INF
	var fill_ok := true
	for i in w * d:
		frozen_ok = frozen_ok and (wa.frozen[i] == 1) == tide.is_sea(i)
		if tide.is_sea(i) and not band_set.has(i):
			deep_checked += 1
			var depth_low := (tide.mean_level_m - tide.max_amplitude_m()) - float(wa.ground[i]) * wa.cell
			deep_depth_min = minf(deep_depth_min, depth_low)
			fill_ok = fill_ok and absf(wa.level_m(i) - tide.mean_level_m) < 1e-9       # Wassermenge aus der Kartenerzeugung
	deep_ok = deep_checked == tide.deep_count and deep_depth_min > 0.5 and tide.deep_count + tide.cols.size() == tide.domain_count
	_check("M6 Gezeitengebiet der Insel: %d Spalten = tiefes Meer %d + Uferband %d; das tiefe Meer ist auch beim tiefsten Niedrigwasser tiefer als jede Wattiefe der Navigation (mindestens %.2f m > 0,5 m) und behält seine Wassermenge; genau das Gezeitengebiet ist im Wassermodell festgehalten" % [tide.domain_count, tide.deep_count, tide.cols.size(), deep_depth_min],
		deep_ok and fill_ok and frozen_ok and tide.cols.size() > 1000 and tide.deep_count > tide.cols.size())
	# Schwellen: jede Spalte des Bands hat Schwelle ≥ Boden; über die Schwelle gibt es einen Weg zum Kartenrand, dessen Boden nirgends höher liegt
	var thr_ok := true
	var path_ok := true
	var rng := RandomNumberGenerator.new()
	rng.seed = 1909
	for n in 40:
		var k := rng.randi_range(0, tide.cols.size() - 1)
		var i := tide.cols[k]
		var thr_m: float = tide._thr_m[k]
		thr_ok = thr_ok and thr_m >= float(wa.ground[i]) * wa.cell - 1e-9 and thr_m < tide.mean_level_m + tide.max_amplitude_m()
		# Breitensuche über Spalten mit Boden ≤ Schwelle bis zum Kartenrand
		var seen := {i: true}
		var queue: Array = [i]
		var head := 0
		var reached := false
		while head < queue.size() and not reached:
			var c: int = queue[head]
			head += 1
			var cx := c % w
			var cz := c / w
			if cx == 0 or cz == 0 or cx == w - 1 or cz == d - 1:
				reached = true
				break
			for nb in [c - 1, c + 1, c - w, c + w]:
				if not seen.has(nb) and float(wa.ground[nb]) * wa.cell <= thr_m + 1e-9:
					seen[nb] = true
					queue.append(nb)
		path_ok = path_ok and reached
	_check("M6 Schwellen des Uferbands (40 Stichproben): Schwelle ≥ Boden und unter dem höchsten Hochwasser; über Spalten, deren Boden nicht über der Schwelle liegt, führt ein Weg zum Kartenrand (dem offenen Meer)", thr_ok and path_ok)
	# ── 4. Ebbe und Flut direkt am Gezeitenmodell der Insel (ohne die Wesen zu rechnen) ──
	var start_total := wa.total()
	var start_net := tide.net_m3()
	var hydro_net0 := float(cm.hydro.totals["water_net_m3"])
	var area := wa.area
	var flooded := {}
	var cross_ok := true
	var crossed_any := 0
	var book_ok := true
	var model_ok := true
	var pool_ok := true
	var pool_seen := 0
	for tod in [0.25, 0.3, 0.375, 0.44, 0.5]:       # Neumond: Niedrigwasser 6 Uhr → Hochwasser 12 Uhr
		var before := wa.amount.duplicate()
		var total_before := wa.total()
		var net_before := tide.net_m3()
		tide.primed = false                          # ganzes Band auf einmal (wie beim ersten Schritt einer Welt)
		tide.tick(DT, tod, 0.0, wa)
		var lv := tide.mean_level_m + tide.offset_m(tod, 0.0)
		model_ok = model_ok and tide.level_m == lv
		var n_wet := 0
		var want_cross := {}
		for k in tide.cols.size():
			var i := tide.cols[k]
			var g_m := float(wa.ground[i]) * wa.cell
			var thr_m: float = tide._thr_m[k]
			var want := (maxf(lv, thr_m) - g_m) * area
			model_ok = model_ok and absf(wa.amount[i] - want) < 1e-9
			if lv > thr_m:
				n_wet += 1
			elif thr_m > g_m + 1e-9:
				pool_seen += 1
				pool_ok = pool_ok and absf(wa.level_m(i) - thr_m) < 1e-9      # Tümpel bis zur Schwelle gefüllt
			else:
				pool_ok = pool_ok and wa.amount[i] == 0.0                     # trockener Strand
			for m in tide.depth_marks:
				if (before[i] / area > m) != (wa.amount[i] / area > m):
					want_cross[i] = true
					break
		flooded[tod] = n_wet
		var got: Array = Array(tide.last_crossed)
		var want_arr: Array = want_cross.keys()
		want_arr.sort()
		cross_ok = cross_ok and got == want_arr
		crossed_any += got.size()
		book_ok = book_ok and absf((wa.total() - total_before) - (tide.net_m3() - net_before)) < 1e-6
	_check("M6 Ebbe und Flut am Strand der Insel (Neumond, 6 → 12 Uhr, Pegel −%.2f → +%.2f m): überflutete Spalten des Uferbands steigen von %d auf %d; jede Spalte steht genau auf Pegelhöhe, liegt trocken oder ist als Tümpel bis zu ihrer Schwelle gefüllt (%d Tümpelstände geprüft)" % [am + a_s, am + a_s, int(flooded[0.25]), int(flooded[0.5]), pool_seen],
		model_ok and pool_ok and int(flooded[0.5]) > int(flooded[0.375]) and int(flooded[0.375]) > int(flooded[0.25]) and int(flooded[0.5]) == tide.cols.size() - (tide.cols.size() - tide.flooded_count(tide.mean_level_m + am + a_s)), str(flooded))
	_check("M6 Buchung und Navigation: der Wasserzuwachs im Band ist genau der gebuchte Zufluss aus dem offenen Meer; gemeldet werden genau die Spalten, deren Tiefe eine Wattiefe der Navigation (%s m) kreuzt (%d Meldungen)" % [str(Array(tide.depth_marks)), crossed_any],
		book_ok and cross_ok and crossed_any > 100 and tide.depth_marks.size() >= 2)
	# reihum: nach dem ersten Durchgang je Schritt nur ein Stück, ein Durchgang dauert cycle_s
	var per_tick := int(ceil(float(tide.cols.size()) * DT / float(tide.p["cycle_s"])))
	var pos0 := tide.pos
	tide.tick(DT, 0.5, 0.0, wa)
	var moved := posmod(tide.pos - pos0, tide.cols.size())
	var t_us := Time.get_ticks_usec()
	for i in 600:
		tide.tick(DT, 0.5 + 0.0002 * float(i), 0.0, wa)
	var tick_ms := float(Time.get_ticks_usec() - t_us) / 1000.0 / 600.0
	_check("M6 Kosten: nach dem ersten Durchgang setzt jeder Simulationsschritt nur ein Stück des Uferbands (%d von %d Spalten, ein Durchgang je %.1f s); das tiefe Meer kostet nichts – gemessen %.3f ms je Schritt (Grenze 2 ms)" % [per_tick, tide.cols.size(), float(tide.p["cycle_s"]), tick_ms],
		moved == per_tick and per_tick < tide.cols.size() / 20 and tick_ms < 2.0)
	# ── 5. Im Spiel: Pegel folgt dem Modell, Bilanz geht auf, das Meer bleibt ruhig ──
	var deep_before := {}
	for i in range(0, w * d, 97):
		if tide.is_sea(i) and not band_set.has(i):
			deep_before[i] = wa.amount[i]
	_run(isl, 20.0)
	var dn: DayNightSystem = isl.ctx.day_night
	var now := isl.ctx.now()
	var lv_now := tide.mean_level_m + tide.offset_m(dn.time_of_day(now), dn.moon_phase(now))
	var max_rate := absf(4.0 * TAU * (am + a_s)) / dn.day_length_s          # größte Pegeländerung [m/s]
	var tol := max_rate * (float(tide.p["cycle_s"]) + 2.0 * DT) + 1e-6
	var follow := tide.level_m == lv_now
	var worst := 0.0
	for k in tide.cols.size():
		var i := tide.cols[k]
		var thr_m: float = tide._thr_m[k]
		var free_nb := false                       # Spalten am Rand zum Land können gerade Bachwasser tragen
		for nb in [i - 1, i + 1, i - w, i + w]:
			if nb >= 0 and nb < w * d and not tide.is_sea(nb):
				free_nb = true
		if free_nb:
			continue
		var want_l := maxf(lv_now, thr_m)
		var err := absf(wa.level_m(i) - want_l) if wa.amount[i] > 0.0 else maxf(0.0, lv_now - thr_m)
		worst = maxf(worst, err)
	var deep_same := true
	for i in deep_before:
		deep_same = deep_same and wa.amount[i] == float(deep_before[i])
	var deep_active := 0
	for a in wa.active:
		if tide.is_sea(int(a)) and not band_set.has(int(a)):
			deep_active += 1
	var rest := (wa.total() - start_total) - (float(cm.hydro.totals["water_net_m3"]) - hydro_net0) - (tide.net_m3() - start_net)
	_check("M6 Im Spiel (20 s auf der Insel): der Pegel ist genau der des Modells; das Uferband folgt ihm mit höchstens einem Durchgang Verzug (größte Abweichung %.3f m, Grenze %.3f m); das tiefe Meer bleibt unberührt und rechnet im Wassermodell nicht mit (%d aktive Spalten dort)" % [worst, tol, deep_active],
		follow and worst <= tol and deep_same and deep_active == 0, "Pegel %.4f / Modell %.4f" % [tide.level_m, lv_now])
	_check("M6 Wasserbilanz mit Meer: Änderung der Wassermenge = Wasserkreislauf + Austausch mit dem offenen Meer (Rest %.9f m³); Buchung des Wasserkreislaufs ohne Fehler; Gesamtprüfung ohne Befund; 50 Wesen leben" % rest,
		absf(rest) < 1e-6 and absf(cm.hydro.balance_error_m3()) < 1e-6 and isl.audit().is_empty() and int(isl.population_summary()["alive"]) == 50, str(isl.audit()).substr(0, 200))
	var txt := cm.tide_text()
	var rate := tide.rate_m_per_day(dn.time_of_day(now), dn.moon_phase(now), 1.0 / dn.sky.moon_period_days)
	var num := (tide.offset_m(dn.time_of_day(now) + 1e-4, dn.moon_phase(now) + 1e-4 / dn.sky.moon_period_days) - tide.offset_m(dn.time_of_day(now), dn.moon_phase(now))) / 1e-4
	_check("M6 Anzeige: „%s“ – Flut heißt steigendes, Ebbe fallendes Wasser (Änderung %.2f m je Spieltag, rechnerisch geprüft); die Übersicht links zeigt den Pegel" % [txt, rate],
		txt.begins_with("Flut" if rate > 0.0 else "Ebbe") and txt.contains("Pegel") and absf(rate - num) < 0.05 * maxf(1.0, absf(rate)) and isl.sky_summary().contains(txt))
	# Darstellung: eine Meeresfläche statt Wasserkacheln, offenes Meer jenseits aller vier Ränder
	isl.world.call("_rebuild_sea")
	var sea_node: Node = isl.world.get_node_or_null("Meer")
	var vis_ok := true
	for i in range(0, w * d, 211):
		if isl.world.sea_mask[i] == 1:
			vis_ok = vis_ok and float(isl.world.call("_water_vis", i)) == -1.0
	_check("D13 Darstellung des Meers: eine Meeresfläche auf Pegelhöhe (%d Dreiecke) statt einzelner Wasserkacheln; jenseits aller vier Kartenränder reicht das Meer %d m weiter und hat einen Meeresgrund – die Insel wirkt nicht abgeschnitten" % [isl.world.sea_triangles(), int(VoxelWorld.SEA_OUTSIDE_M)],
		sea_node != null and isl.world.sea_triangles() > 100 and sea_node.get_node_or_null("Meeresgrund") != null and vis_ok and isl.world.sea_level_m == tide.level_m
		and ((sea_node as MeshInstance3D).mesh.get_aabb().size.x > float(w) * wa.cell + 2.0 * VoxelWorld.SEA_OUTSIDE_M - 1.0))
	# ── 6. Spielstand: Gezeiten im Abschnitt world.climate, nach dem Laden derselbe Pegel und dasselbe Gezeitengebiet ──
	var path := "user://saves/_pruef_gezeiten.json"
	_remove_with_backups(path)
	var sv := SaveManager.save(isl, path)
	var isl2 := _env()
	var r2 := SaveManager.load_into(isl2, path)
	var ok_load: bool = sv["ok"] and r2["ok"]
	if ok_load:
		var cm2: ClimateModule = isl2.modules.get_module("world.climate")
		var same_state := JSON.stringify(cm2.tide.to_dict(), "", true, true) == JSON.stringify(tide.to_dict(), "", true, true) and cm2.tide.domain == tide.domain \
			and cm2.tide.cols == tide.cols and isl2.world.water.frozen == wa.frozen and isl2.world.sea_mask == isl.world.sea_mask
		var same_water := isl2.world.water.amount.size() == wa.amount.size()
		var diff := 0.0
		for i in range(0, w * d, 7):
			diff = maxf(diff, absf(isl2.world.water.amount[i] - wa.amount[i]))
		_run(isl, 2.0)
		_run(isl2, 2.0)
		_check("A7/M6 Spielstand mit Meer: Abschnitt „world.climate“ trägt die Gezeiten (Werte, Stelle im Durchgang, Buchung); nach dem Laden dasselbe Gezeitengebiet, dieselben festgehaltenen Spalten, derselbe Wasserstand – und 2 s später derselbe Pegel und dieselbe Stelle",
			same_state and same_water and diff < 1e-9 and cm2.tide.level_m == tide.level_m and cm2.tide.pos == tide.pos and cm.save_section().has("tide"), "Unterschied Wasser %s" % str(diff))
	else:
		_check("A7/M6 Spielstand mit Meer", false, str(sv.get("message", "")) + str(r2.get("message", "")))
	_remove_with_backups(path)
	# ── 7. Regen auf der Insel: was vom Land ins Meer abfließt, verlässt die Karte und ist gebucht ──
	var w5 := [0.0, 0.0, 0.0, 0.0, 0.0]
	w5[WeatherSystem.KINDS.find("regen")] = 1.0
	var rain_t := _island_template("pruef_insel_regen", 112.0, 9, {"weather": {"start_kind": "regen", "season_weights": [w5], "spell_min_s": 5000.0, "spell_max_s": 5000.0, "storm_min_c": -99.0}})
	var rain := _env()
	var rr := rain.new_game(rain_t.default_seed, "", rain_t)
	if rr.get("ok", false):
		var rcm: ClimateModule = rain.modules.get_module("world.climate")
		var rt0 := rain.world.water.total()
		_run(rain, 76.0)
		var r_rest := (rain.world.water.total() - rt0) - float(rcm.hydro.totals["water_net_m3"]) - rcm.tide.net_m3()
		_check("M6 Regen auf einer Insel (drei Spielstunden): Abfluss vom Land ins Meer ist als Abgang gebucht (%.2f m³); Buchung des Wasserkreislaufs ohne Fehler (%.9f m³); Wasserbilanz mit Meer geht auf (Rest %.9f m³)" % [float(rcm.hydro.totals["ground_out_m3"]), rcm.hydro.balance_error_m3(), r_rest],
			rcm.tide.enabled and float(rcm.hydro.totals["ground_out_m3"]) > 0.0 and absf(rcm.hydro.balance_error_m3()) < 1e-6 and absf(r_rest) < 1e-6 and rain.audit().is_empty() and float(rcm.weather.totals["rain_mm"]) > 10.0)
	else:
		_check("M6 Regen auf einer Insel", false, str(rr.get("message", "")))
