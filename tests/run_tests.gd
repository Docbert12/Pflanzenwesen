extends SceneTree
## Kommandozeilen-Testlauf:
##   godot --headless --path . -s res://tests/run_tests.gd
## Führt die Logiktests (TestSuite) und Szenentests am echten Physiklabor aus.
## Exit-Code 0 = alle bestanden. Bericht: user://test_report.txt

var results: Array = []
var notes: Array = []


func _initialize() -> void:
	# Wächter: bricht ab, falls ein Skriptfehler den Testlauf anhält
	# Der Logikteil läuft in einem Bild; das Zeitlimit greift danach. 14.400 s (vorher 2.400 s): der Prüfumfang ist gewachsen,
	# und auf einem ausgelasteten Rechner mit zwei Kernen dauert der Logikteil länger als 2.400 s (Alpha 1.5.1).
	create_timer(14400.0, true, false, true).timeout.connect(func():
		printerr("ABBRUCH: Zeitlimit des Testlaufs überschritten.")
		quit(3))
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	if "--nur-grosse-welt-szene" in OS.get_cmdline_user_args():
		await _scene_tests_large_world()
		for r in results:
			print("%s %s%s" % ["PASS" if r["ok"] else "FAIL", r["name"], (" | " + str(r["detail"])) if str(r["detail"]) != "" else ""])
		for n in notes:
			print("- " + n)
		quit(0 if results.all(func(r): return r["ok"]) else 1)
		return
	if "--nur-lebenswelt-szene" in OS.get_cmdline_user_args():
		# Entwicklerschalter (Alpha 1.7): nur der Szenentest der Lebenswelt mit Göttermenü (kein vollständiger Lauf, kein Bericht)
		await _scene_tests_living()
		for r in results:
			print("%s %s%s" % ["PASS" if r["ok"] else "FAIL", r["name"], (" | " + str(r["detail"])) if str(r["detail"]) != "" else ""])
		quit(0 if results.all(func(r): return r["ok"]) else 1)
		return
	if "--nur-messszene" in OS.get_cmdline_user_args():
		await _scene_tests_benchmark()
		for r in results:
			print("%s %s%s" % ["PASS" if r["ok"] else "FAIL", r["name"], (" | " + str(r["detail"])) if str(r["detail"]) != "" else ""])
		for n in notes:
			print("- " + n)
		quit(0 if results.all(func(r): return r["ok"]) else 1)
		return
	if "--nur-werkzeugkette-szene" in OS.get_cmdline_user_args():
		await _scene_tests_work_chain()
		for r in results:
			print("%s %s%s" % ["PASS" if r["ok"] else "FAIL", r["name"], (" | " + str(r["detail"])) if str(r["detail"]) != "" else ""])
		quit(0 if results.all(func(r): return r["ok"]) else 1)
		return
	if "--nur-werkstatt-szene" in OS.get_cmdline_user_args():
		# Entwicklerschalter: nur der Szenentest der Testwerkstatt (kein vollständiger Lauf, kein Bericht)
		await _scene_tests_workshop()
		var ok := results.all(func(r): return r["ok"])
		for r in results:
			print("%s %s%s" % ["PASS" if r["ok"] else "FAIL", r["name"], (" | " + str(r["detail"])) if str(r["detail"]) != "" else ""])
		quit(0 if ok else 1)
		return
	if "--liste" in OS.get_cmdline_user_args():   # nur die Abschnitte nennen
		for i in _sections().size():
			print("%d %s" % [i + 1, _sections()[i][0]])
		quit(0)
		return
	var sections := _sections()
	var opt := _options()
	var stand := {}          # Nummer -> fertiger Abschnitt aus einem Zwischenstand
	for f in opt["stand"]:
		for e in _read_stand(str(f[0]), str(f[1])):
			stand[int(e["nr"])] = e
	var own: Array = []      # Abschnitte dieser Datei (die erste genannte wird geschrieben)
	if not (opt["stand"] as Array).is_empty():
		own = _read_stand(str(opt["stand"][0][0]), str(opt["stand"][0][1]))
	var total_ms := 0
	var missing: Array = []
	var resumed := 0
	for i in sections.size():
		var nr := i + 1
		var title := str(sections[i][0])
		if stand.has(nr) and str(stand[nr]["titel"]) == title:
			results.append_array(stand[nr]["ergebnisse"])
			notes.append_array(stand[nr]["notizen"])
			total_ms += int(stand[nr]["ms"])
			resumed += 1
			continue
		if nr < int(opt["von"]) or nr > int(opt["bis"]) or bool(opt["nur_bericht"]):
			missing.append(title)
			continue
		print("== %s ==" % title)
		var r0 := results.size()
		var n0 := notes.size()
		var ts := Time.get_ticks_msec()
		await (sections[i][1] as Callable).call()
		var ms := Time.get_ticks_msec() - ts
		total_ms += ms
		if not (opt["stand"] as Array).is_empty():
			own.append({"nr": nr, "titel": title, "ergebnisse": results.slice(r0), "notizen": notes.slice(n0), "ms": ms})
			_write_stand(str(opt["stand"][0][0]), str(opt["stand"][0][1]), own)
	if not missing.is_empty() and not bool(opt["nur_bericht"]):
		# nur ein Teil gerechnet: kein Bericht, der wie ein vollständiger aussieht
		for r in results:
			if not r["ok"]:
				print("FAIL %s | %s" % [r["name"], str(r["detail"]).left(600)])
		print("TEILLAUF: %d Prüfungen in den Abschnitten %d–%d, davon %d nicht bestanden" % [results.size(), int(opt["von"]), int(opt["bis"]), results.filter(func(r): return not r["ok"]).size()])
		quit(0 if results.all(func(r): return r["ok"]) else 1)
		return
	var passed := 0
	var lines: Array = []
	lines.append("Pflanzenwesen – Testbericht")
	lines.append("Godot %s · %s · %s" % [Engine.get_version_info()["string"], OS.get_name(), Time.get_datetime_string_from_system()])
	for r in results:
		if r["ok"]:
			passed += 1
		lines.append("%s %s%s" % ["PASS" if r["ok"] else "FAIL", r["name"], (" | " + r["detail"]) if r["detail"] != "" else ""])
	lines.append("")
	lines.append("Messwerte:")
	for n in notes:
		lines.append("- " + n)
	lines.append("")
	if resumed > 0:
		lines.append("Gerechnet in Abschnitten (%d von %d aus Zwischenständen desselben Codes; die Zeit ist die Summe der Abschnitte)." % [resumed, sections.size()])
	for t in missing:
		lines.append("FEHLT: Abschnitt „%s“ wurde nicht gerechnet." % t)
	lines.append("ERGEBNIS: %d von %d bestanden (%.1f s)" % [passed, results.size(), (float(total_ms) if resumed > 0 else float(Time.get_ticks_msec() - t0)) / 1000.0])
	var text := "\n".join(lines)
	print(text)
	var f := FileAccess.open("user://test_report.txt", FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()
	quit(0 if passed == results.size() and missing.is_empty() else 1)


## Abschnitte des Testlaufs in fester Reihenfolge: [Überschrift, Aufruf]. Jeder baut seine eigene Umgebung auf und lässt sich deshalb auch
## allein in einem eigenen Prozess rechnen (weniger Speicher, Fortsetzen nach einem Abbruch).
func _sections() -> Array:
	var quick := "--quick" in OS.get_cmdline_user_args()
	var long_s := 60.0 if quick else 600.0
	return [
		["Logiktests Physik", func(): _suite(TestSuite.new())],
		["Logiktests Welt", func(): _suite(TestWorld.new())],
		["Logiktests Wesen", func(): _suite(TestCreatures.new())],
		["Logiktests Lebenssimulation", func(): _suite(TestLife.new(), [long_s])],
		["Logiktests Geist, Soziales, Göttermenü, Migration", func(): _suite(TestMind.new())],
		["KI-Anbindung, Pläne, Gespräche (SIMULIERTER Testdienst – kein Ollama)", func(): _suite(TestAI.new())],
		["Experimente, Werkzeuge, praktisches Wissen (Testwerkstatt; Modell nur SIMULIERT)", func(): _suite(TestTechnology.new(), [quick])],
		["Arbeitsketten und Arbeitsposen (Prompt 6B, Testszene Werkzeugkette; Modell nur SIMULIERT)", func(): _suite(TestWorkChain.new(), [quick])],
		["Alpha 1.1: Module, Kartenvorlagen, Speicherformat 6, Migration 5 → 6", func(): _suite(TestModules.new())],
		["Alpha 1.2: Große Welt (Prüflinge Alpha 1.1, …)", func(): _suite(TestWorldLarge.new(), ["", long_s])],
		["Alpha 1.3: Zeit, Himmel und Klima (Prüflinge Alpha 1.2, …)", func(): _suite(TestClimate.new())],
		["Alpha 1.4: Gelände und Geologie (Prüflinge Alpha 1.3, …)", func(): _suite(TestTerrain.new())],
		["Alpha 1.5: Pflanzen und Pilze (Prüflinge Alpha 1.4, …)", func(): _suite(TestEcology.new())],
		["Alpha 1.5.1: Nahrung reicht (Prüflinge Alpha 1.5, …)", func(): _suite(TestFoodSupply.new())],
		["Alpha 1.6: Lebensbaum und Nachwuchs (Prüflinge Alpha 1.5.1, …)", func(): _suite(TestLifeTree.new())],
		["Alpha 1.7: Vererbung und Mutation", func(): _suite(TestInheritance.new())],
		["Alpha 1.7: Anderssein und Fremdteile (D22)", func(): _suite(TestAppearance.new())],
		["Alpha 1.8: Steinwerkzeuge, Fasern, Werfen, Chronik, Leiter", func(): _suite(TestStoneTools.new())],
		["Alpha 1.9: Tiere, Jagd, tierische Werkstoffe", func(): _suite(TestAnimals.new())],
		["Alpha 1.10: Feuer", func(): _suite(TestFire.new())],
		["Alpha 1.11: Zähmung, Zucht, Lastentragen, Landwirtschaft, Haltbarmachen", func(): _suite(TestHusbandry.new())],
		["Alpha 1.12: Siedlungen, gemeinsames Bauen, Besitz, Tausch, Hebel, Schlitten, Spinnen, Weben", func(): _suite(TestSettlement.new())],
		["Alpha 1.13: Ton, Keramik, Brennstellen, Kupfer im eigenen Ofen, Kalk", func(): _suite(TestCeramics.new())],
		["Alpha 1.13 (D19): Glas, Auszüge, Salzsieden", func(): _suite(TestGlass.new())],
		["Alpha 1.11 (D19): Gären, Salz, Bienen, Öl, Wachs", func(): _suite(TestProvisions.new())],
		["Alpha 1.14: Gemeinschaften, Regeln, Religion, Konflikte, Gefangenschaft, Zwang, Fürsorge", func(): _suite(TestSociety.new())],
		["Alpha 1.14 (D23): Einfluss, eigene Linie, Opferung, Rückkehr zum Ursprung", func(): _suite(TestPower.new())],
		["Alpha 1.15: Erz, Verhüttung, Legierungen, Metallwerkzeuge, Glasblasen", func(): _suite(TestMetallurgy.new())],
		["Alpha 1.15: Stollen, Etagen der Wegsuche, Bergbau", func(): _suite(TestTunnels.new())],
		["Alpha 1.16: Zeichen, Schrift, Bücher, Zählen, Maße, Kalender, Papier", func(): _suite(TestWriting.new())],
		["Alpha 1.17: Boote und Wasserwege", func(): _suite(TestBoats.new())],
		["Alpha 1.17: Weltkarte, Inselwelt, Reisen, Tausch und Überfälle", func(): _suite(TestArchipelago.new())],
		["Alpha 1.18: Rad, Karren, Rampe, Rollen, Seilaufzug, Winde", func(): _suite(TestMechanics.new())],
		["Prüflinge der Vorversionen ab Alpha 1.5.1 (tests/test_save_fixtures.gd)", func(): _suite(TestSaveFixtures.new())],
		["Szenentests (Physiklabor)", _scene_tests],
		["Szenentests (Startbildschirm, Welt, Kreaturen)", _scene_tests_step2],
		["Szenentests (Lebenssimulation)", _scene_tests_living],
		["Szenentests (Große Welt: Fernsicht, Übersichtskarte)", _scene_tests_large_world],
		["Szenentests (Messszene Leistungsprobe)", _scene_tests_benchmark],
		["Szenentests (Testwerkstatt)", _scene_tests_workshop],
		["Szenentests (Testszene Werkzeugkette)", _scene_tests_work_chain],
	]


func _suite(t, args: Array = []) -> void:
	results.append_array(t.callv("run_all", args))
	notes.append_array(t.notes)


## Schalter für Teilläufe: --abschnitte=von-bis · --stand=datei.json#kennung[,datei2.json#kennung2] (Zwischenstände: fertige Abschnitte werden
## übernommen, aber nur, wenn die Kennung passt – sie steht für den geprüften Code; die erste Datei wird fortgeschrieben) · --nur-bericht · --liste (nennt nur die Abschnitte)
func _options() -> Dictionary:
	var o := {"von": 1, "bis": 9999, "stand": [], "nur_bericht": false}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--abschnitte="):
			var v := a.substr(13).split("-")
			o["von"] = int(v[0])
			o["bis"] = int(v[1]) if v.size() > 1 else int(v[0])
		elif a.begins_with("--stand="):
			for t in a.substr(8).split(","):
				var q := t.split("#")
				(o["stand"] as Array).append([q[0], q[1] if q.size() > 1 else ""])
		elif a == "--nur-bericht":
			o["nur_bericht"] = true
	return o


static func _read_stand(path: String, kennung: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY or str(d.get("kennung", "")) != kennung:
		return []
	return d.get("abschnitte", [])


static func _write_stand(path: String, kennung: String, sections: Array) -> void:
	var f := FileAccess.open(path + ".neu", FileAccess.WRITE)
	if f == null:
		printerr("Zwischenstand nicht schreibbar: " + path)
		return
	f.store_string(JSON.stringify({"kennung": kennung, "abschnitte": sections}))
	f.close()
	DirAccess.rename_absolute(path + ".neu", path)


func _check(name: String, cond: bool, detail: String = "") -> void:
	results.append({"name": name, "ok": cond, "detail": detail})


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _scene_tests() -> void:
	var scene: PackedScene = load("res://scenes/tests/physics_lab.tscn")
	_check("Physiklabor-Szene lädt", scene != null)
	var main := scene.instantiate()
	root.add_child(main)
	await process_frame
	var lab: PhysicsLab = main
	var sim := lab.sim
	_check("Labor initialisiert ohne Fehler", sim.is_ready(), str(sim.init_errors))
	var n0 := sim.registry.count()
	_check("Labor enthält Testobjekte (erwartet 11)", n0 == 11 and lab.bodies.size() == n0, "Objekte %d, Körper %d" % [n0, lab.bodies.size()])
	_check("Physiklabor erzeugt keine Wesen (initial_population gilt nur für „Neues Spiel“)", int(sim.settings["initial_population"]) == 50 and n0 == 11)
	sim.initialize()
	_check("Doppelte Initialisierung wird ignoriert", sim.registry.count() == n0 and sim.init_order.size() == 7, "Reihenfolge %s" % str(sim.init_order))

	# Masse des Godot-Körpers = physikalische Masse
	var mass_ok := true
	for id in lab.bodies:
		if not is_equal_approx(lab.bodies[id].mass, sim.registry.get_entity(id).mass_kg):
			mass_ok = false
	_check("Godot-Körpermasse synchron mit physikalischer Masse", mass_ok)

	# Falltest
	lab.start_fall_test()
	await _frames(90)
	var times: Array = []
	for mid in PhysicsLab.FALL_MATERIALS:
		var b: PhysicalBody = lab.bodies[lab.roles["fall_" + mid]]
		times.append(b.fall_time_s)
	var expected := lab.expected_fall_time()
	var tick := 1.0 / Engine.physics_ticks_per_second
	var all_landed: bool = times.min() > 0.0
	var spread: float = float(times.max()) - float(times.min())
	_check("A Alle Würfel gelandet, gleiche Fallzeit unabhängig von der Masse", all_landed and spread <= tick + 1e-9, "Zeiten %s s, erwartet %.4f s" % [str(times), expected])
	_check("A Fallzeit entspricht √(2h/g) innerhalb von 2 Ticks", all_landed and absf(times[0] - expected) <= 2.0 * tick, "gemessen %.4f s, erwartet %.4f s" % [times[0], expected])
	notes.append("Falltest: gemessene Fallzeiten %s s, erwartet %.4f s, Tick %.4f s" % [str(times), expected, tick])

	# Pause stoppt Godot-Physik und eigene Simulation
	lab.reset_lab()
	await _frames(5)
	lab.start_fall_test()
	lab.toggle_heater()
	await _frames(10)
	lab.toggle_pause()
	await _frames(1)
	var t_p := sim.clock.sim_time_s
	var b_fall: PhysicalBody = lab.bodies[lab.roles["fall_copper"]]
	var pos_p := b_fall.global_position
	var e_p: float = sim.registry.get_entity(lab.roles["melt"]).thermal_energy_j
	await _frames(30)
	var paused_ok: bool = sim.clock.sim_time_s == t_p and b_fall.global_position.is_equal_approx(pos_p) and sim.registry.get_entity(lab.roles["melt"]).thermal_energy_j == e_p
	_check("9 Pause stoppt Godot-Körperphysik, Simulationszeit und Heizung", paused_ok and paused and sim.is_paused(), "t %.4f→%.4f, y %.4f→%.4f" % [t_p, sim.clock.sim_time_s, pos_p.y, b_fall.global_position.y])
	_check("9 Kamera/Oberfläche bleiben aktiv (PROCESS_MODE_ALWAYS)", lab.camera.can_process() and lab.ui.can_process() and not lab.samples_root.can_process())
	lab.toggle_pause()
	await _frames(5)
	_check("9 Fortsetzen: Zeit und Fall laufen weiter", sim.clock.sim_time_s > t_p and b_fall.global_position.y < pos_p.y)

	# Zurücksetzen: keine doppelten Objekte, keine fortlaufenden alten Berechnungen
	lab.toggle_contact("Kupfer–Stein")
	lab.selected_id = lab.roles["d_stone"]
	lab.load_j = 2000.0
	lab.apply_load_to_selection()
	await _frames(5)
	_check("D Bruch im Labor erzeugt Fragmente", sim.registry.count() > n0, "Objekte %d" % sim.registry.count())
	for i in 3:
		lab.reset_lab()
		await _frames(3)
	var proben := lab.samples_root.get_children().filter(func(c): return c is PhysicalBody and not c.is_queued_for_deletion())
	var ids := sim.registry.ids()
	var unique := true
	var seen := {}
	for id in ids:
		if seen.has(id):
			unique = false
		seen[id] = true
	_check("10 Zurücksetzen: gleiche Objektanzahl, keine doppelten Körper", sim.registry.count() == n0 and lab.bodies.size() == n0 and proben.size() == n0 and unique, "Objekte %d, Körper %d, Knoten %d" % [sim.registry.count(), lab.bodies.size(), proben.size()])
	_check("10 Zurücksetzen: IDs beginnen neu (1..%d)" % n0, ids == range(1, n0 + 1))
	var heater: Dictionary = sim.thermal.heaters[PhysicsLab.HEATER]
	var melt: PhysicalObject = sim.registry.get_entity(lab.roles["melt"])
	_check("10 Zurücksetzen: Heizung aus, keine alte Energiezufuhr", not heater["enabled"] and heater["supplied_j"] == 0.0 and absf(melt.temperature_k() - 293.15) < 1e-6)
	_check("10 Zurücksetzen: Kontakte frisch und deaktiviert", sim.thermal.contacts.size() == 2 and not lab.contact_enabled("Kupfer–Stein"))
	_check("10 Zurücksetzen: Uhr neu", sim.clock.sim_time_s < 0.1 and sim.generation >= 4)
	_check("10 Zurücksetzen: Startwert wiederhergestellt", sim.rng.seed == int(sim.settings["random_seed"]))

	# Bedienkette Schmelztest im Labor (kurz)
	lab.set_heater_power(3000.0)
	lab.toggle_heater()
	var t_on := sim.clock.sim_time_s
	await _frames(60)
	var supplied: float = sim.thermal.heaters[PhysicsLab.HEATER]["supplied_j"]
	var p_t := 3000.0 * (sim.clock.sim_time_s - t_on)
	_check("C Heizung im Labor: Leistung · Simulationszeit seit Einschalten", absf(supplied - p_t) < 1e-6, "zugeführt %.3f J, P·t %.3f J" % [supplied, p_t])
	lab.toggle_heater()

	# Zielobjekt entfernen → kontrolliertes Verhalten
	lab.selected_id = lab.roles["melt"]
	lab.split_selection(0.5)
	await _frames(3)
	lab.toggle_heater()
	await _frames(5)
	_check("Fehlerfall: Heizungsziel entfernt → Heizung meldet es, kein Absturz", sim.thermal.heaters[PhysicsLab.HEATER]["status"] == "Ziel entfernt")
	var path := lab.write_snapshot()
	var snap = JSON.parse_string(FileAccess.get_file_as_string(path)) if path != "" else null
	_check("Schnappschuss als reines JSON lesbar", typeof(snap) == TYPE_DICTIONARY and snap["objects"].size() == sim.registry.count())

	main.queue_free()
	await process_frame
	paused = false


func _scene_tests_step2() -> void:
	# Startbildschirm
	var menu: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var buttons := menu.find_children("*", "Button", true, false)
	var all_exist := ResourceLoader.exists(Nav.LAB) and ResourceLoader.exists(Nav.WORLD) and ResourceLoader.exists(Nav.CREATURES) and ResourceLoader.exists(Nav.LIVING)
	var texts := []
	for b in buttons:
		texts.append(b.text.get_slice("\n", 0))
	_check("Startbildschirm: Neues Spiel, Fortsetzen/Laden, Vorschau-/Testbereiche (inkl. Geistlabor), Beenden", all_exist and "Neues Spiel" in texts and "Fortsetzen / Laden" in texts and "Physiklabor" in texts and "Weltvorschau" in texts and "Kreaturenvorschau" in texts and "Geistlabor (Testbereich)" in texts and "Beenden" in texts, str(texts))
	# Alpha 1.1: Neues-Spiel-Dialog mit Kartenwahl und Startwert
	var mm := menu as Control
	mm.call("open_new_game_dialog")
	await process_frame
	var dlg: ConfirmationDialog = mm.get("new_game_dialog")
	var sel: OptionButton = mm.get("map_select")
	var seed_edit: LineEdit = mm.get("seed_edit")
	var req0: Dictionary = mm.call("new_game_request")
	seed_edit.text = "777"
	var req1: Dictionary = mm.call("new_game_request")
	seed_edit.text = "kein Startwert"
	var req2: Dictionary = mm.call("new_game_request")
	var subtitle := ""
	for l in menu.find_children("*", "Label", true, false):
		if str(l.text).begins_with("Alpha 1."):
			subtitle = str(l.text)
	_check("Startbildschirm (Alpha 1.1): zeigt „Alpha 1.N“; Neues-Spiel-Dialog mit Kartenwahl (Lichtung) und Startwert; ungültiger Startwert → Standardwert der Karte",
		subtitle != "" and dlg != null and dlg.visible and sel.item_count >= 1 and sel.get_item_text(0) == "Lichtung (klein, wie v0.6)" and req0 == {"mode": "new", "map": "lichtung", "seed": 12345}
		and int(req1["seed"]) == 777 and int(req2["seed"]) == 12345, "%s | %s" % [subtitle.substr(0, 30), str(req0)])
	# Alpha 1.2 (AP4): Vorlagen zur Wahl mit Größe und Vorschau
	var prev_tex: TextureRect = mm.get("map_preview")
	var info_l: Label = mm.get("map_info")
	seed_edit.text = "12345"
	var lich_img: PackedByteArray = prev_tex.texture.get_image().get_data() if prev_tex.texture != null else PackedByteArray()
	var std_i := -1
	var names: Array = []
	for i in sel.item_count:
		names.append(sel.get_item_text(i))
		if sel.get_item_text(i).begins_with("Weite Landschaft"):
			std_i = i
	var std_ok := std_i >= 0
	var req3 := {}
	var std_info := ""
	var std_img := PackedByteArray()
	var seed_img := PackedByteArray()
	if std_ok:
		sel.select(std_i)
		sel.item_selected.emit(std_i)
		req3 = mm.call("new_game_request")
		std_info = info_l.text
		std_img = prev_tex.texture.get_image().get_data() if prev_tex.texture != null else PackedByteArray()
		seed_edit.text = "4711"
		seed_edit.text_changed.emit("4711")
		seed_img = prev_tex.texture.get_image().get_data() if prev_tex.texture != null else PackedByteArray()
	_check("Neues-Spiel-Dialog (Alpha 1.2): Waldtal, Seenland, Hügelland zur Wahl; „Weite Landschaft“ zeigt Größe (144 × 144 m, 20,25-fache Fläche) und eine Vorschau; Startwert ändert die Vorschau",
		std_ok and "Waldtal" in names and "Seenland" in names and "Hügelland" in names and req3.get("map", "") == "weite_landschaft" and int(req3.get("seed", 0)) == 2026
		and std_info.find("144 × 144 m") >= 0 and std_info.find("20,25-fache") >= 0 and not lich_img.is_empty() and not std_img.is_empty() and std_img != lich_img
		and not seed_img.is_empty() and seed_img != std_img, "%s | %s" % [str(names), std_info.get_slice("\n", 1)])
	# Alpha 1.6 (D21): Startwesen wählbar (Standard 3), nur bei Karten im Profil „kreislauf“
	var spin: SpinBox = mm.get("start_spin")
	var spin_ok := spin != null and int(spin.value) == int(JsonUtil.load_json("res://data/config/life_tree.json")["data"].get("start_population", 3))
	var req4 := {}
	if spin != null:
		spin.value = 7
		req4 = mm.call("new_game_request")
		spin.value = 3
	_check("Neues-Spiel-Dialog (Alpha 1.6, D21): Startwesen wählbar (Standard %s), Wahl 7 → Auftrag 7; Prüfkarte „Lichtung“ ohne Startzahl" % (str(spin.value) if spin != null else "fehlt"),
		spin_ok and std_ok and int(req3.get("start_population", -1)) == 3 and int(req4.get("start_population", -1)) == 7 and not req0.has("start_population"), "%s | %s" % [str(req3), str(req4)])
	dlg.hide()
	menu.queue_free()
	await process_frame
	# Weltvorschau: Bearbeitung aktualisiert Kollision (echte Physik-Strahlabfrage)
	var wp: WorldPreview = load("res://scenes/world_preview.tscn").instantiate()
	root.add_child(wp)
	await process_frame
	_check("Weltvorschau startet ohne Fehler", wp.errors.is_empty() and wp.world.data != null and wp.plant_count > 0 and wp.tree_info.get("height_m", 0.0) == 8.0)
	var w := wp.world
	var x := 10
	var z := 50
	var top := w.data.column_top(x, z, w.palette.solid)
	var cs := w.data.cell_size
	var from := Vector3((x + 0.5) * cs, 30.0, (z + 0.5) * cs)
	await physics_frame
	await physics_frame
	var space := wp.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0)
	var h0 = space.intersect_ray(q)
	wp.mode = "add"
	wp.place_type = w.palette.id_of("stone")
	wp.apply_tool(from, Vector3.DOWN)
	w.flush_rebuilds()
	await physics_frame
	await physics_frame
	var h1 = space.intersect_ray(q)
	wp.mode = "remove"
	wp.apply_tool(from, Vector3.DOWN)
	wp.apply_tool(from, Vector3.DOWN)
	w.flush_rebuilds()
	await physics_frame
	await physics_frame
	var h2 = space.intersect_ray(q)
	_check("Weltbearbeitung aktualisiert die Kollision (Physik-Strahl)", not h0.is_empty() and absf(h0["position"].y - top * cs) < 1e-3
		and absf(h1["position"].y - (top + 1) * cs) < 1e-3 and absf(h2["position"].y - (top - 1) * cs) < 1e-3,
		"Treffer y: %.2f → %.2f → %.2f m (erwartet %.2f / %.2f / %.2f)" % [h0.get("position", Vector3.ZERO).y, h1.get("position", Vector3.ZERO).y, h2.get("position", Vector3.ZERO).y, top * cs, (top + 1) * cs, (top - 1) * cs])
	var seed_before := w.data.hash_sha256()
	wp.regenerate(w.world_seed)
	_check("Welt zurücksetzen mit gleichem Startwert stellt Ursprungszustand her", w.data.hash_sha256() != seed_before and w.fragments.is_empty())
	var fresh := w.data.hash_sha256()
	wp.regenerate(w.world_seed)
	_check("Erneutes Zurücksetzen liefert identische Daten, keine doppelten Weltobjekte", w.data.hash_sha256() == fresh and wp.object_entities.size() == wp.sim.registry.count())
	wp.queue_free()
	await process_frame
	paused = false
	# Kreaturenvorschau
	var cp: CreaturePreview = load("res://scenes/tools/creature_preview.tscn").instantiate()
	root.add_child(cp)
	await process_frame
	_check("Kreaturenvorschau startet mit einem Wesen", cp.views.size() == 1 and cp.sim.registry.count() == 1)
	cp.show_variants(10)
	_check("10 Varianten nebeneinander", cp.views.size() == 10 and cp.sim.registry.count() == 10)
	var t0 := Time.get_ticks_msec()
	cp.show_variants(50)
	var ms := Time.get_ticks_msec() - t0
	for i in 10:
		await process_frame
	_check("50 Figuren erzeugt, alte Entitäten entfernt", cp.views.size() == 50 and cp.sim.registry.count() == 50, "Aufbau %d ms" % ms)
	notes.append("50 Figuren (headless, ohne Grafik): Aufbau %d ms, %d Netze, %d Voxel" % [ms, cp.perf.get("mesh_instances", 0), cp.perf.get("voxels_total", 0)])
	cp.show_single(1001)
	cp.side = "l"
	cp.remove_forearm()
	cp.prosthesis_material = "copper"
	var pr := cp.attach_prosthesis()
	var saved := cp.save_config("user://test_preview_config.json")
	var mass_saved := cp.plan.total_mass(cp.sim.materials)
	cp.show_single(42)
	var loaded := cp.load_config("user://test_preview_config.json")
	_check("Vorschau: Konfiguration mit Prothese speichern und wiederherstellen", pr["ok"] and saved and loaded and absf(cp.plan.total_mass(cp.sim.materials) - mass_saved) < 1e-12 and cp.views[0].meshes.has(pr["id"]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_preview_config.json"))
	cp.queue_free()
	await process_frame


func _scene_tests_living() -> void:
	const TEST_PATH := "user://saves/_test_szene.json"
	LivingWorld.ai_service_override = AIService.disabled()     # Szenentests nie mit echtem Dienst
	var calls0 := PopulationSpawner.spawn_calls
	LivingWorld.pending = {"mode": "new"}
	var lw: LivingWorld = load(Nav.LIVING).instantiate()
	lw.save_path = TEST_PATH
	root.add_child(lw)
	await process_frame
	await process_frame
	var ctx := lw.life.ctx
	_check("Lebenswelt: Neues Spiel startet ohne Fehler mit 50 Wesen und 50 Darstellungen", lw.start_ok and ctx.creatures.size() == 50 and lw.views.size() == 50 and PopulationSpawner.spawn_calls == calls0 + 1,
		str(lw.errors))
	_check("Lebenswelt (Alpha 1.1): Startmeldung nennt die Kartenvorlage; Leistungsanzeige kennt die Zeit je Modul", lw.start_message.find("Lichtung") >= 0 and lw.life.map.id == "lichtung"
		and PerformanceMonitor.module_lines(lw.life).begins_with("Module (ms je Takt):"), lw.start_message)
	if not lw.start_ok:
		lw.queue_free()
		return
	var t0 := ctx.now()
	var walk_seen := false
	var walk_ok := true
	for i in 240:
		await physics_frame
		for id in lw.views:
			var e: Dictionary = lw.views[id]
			var cr: Creature = ctx.creatures[id]
			if e["anim"] == "walk":
				walk_seen = true
				# geprüft wird die Zuordnung im selben Bild (Handlung, aus der die Animation abgeleitet wurde);
				# zwischen Physiktakt und Bild kann eine Handlung bereits gewechselt haben
				if str(e.get("anim_src", "")) != "move_to":
					walk_ok = false
	_check("Lebenswelt: Simulation läuft im festen Physiktakt", ctx.now() > t0 + 3.0, "%.2f s → %.2f s" % [t0, ctx.now()])
	_check("Gehanimation nur bei tatsächlicher Bewegung (move_to)", walk_seen and walk_ok)
	var any_id: int = ctx.creatures.keys()[0]
	lw.select(any_id)
	await process_frame
	_check("Beobachtungsfenster zeigt ausgewähltes Wesen aus Systemdaten", lw._inspector.text.text.find("#%d" % any_id) >= 0 and lw._inspector.text.text.find("Energie") >= 0 and lw._inspector.text.text.find("Zustand") >= 0)
	_check("Populationsanzeige: lebend, gestorben, Nahrung, Zeit, Tagesphase", lw._population.summary.text.find("lebend") >= 0 and lw._population.summary.text.find("Nahrung") >= 0 and lw._population.summary.text.find("Zeit") >= 0)
	lw.toggle_ai_panel()
	lw.toggle_conversations()
	for i in 12:
		await process_frame
	_check("KI-Panel und Gesprächsansicht öffnen sich; Anzeige „AUS – Welt läuft lokal“, kein Dienst nötig", lw._ai_panel.visible and lw._conv.visible and lw._ai_panel._mode.text.begins_with("AUS")
		and lw._inspector.text.text.find("MODELLVORSCHLAG") >= 0 and lw._inspector.text.text.find("HÖRENSAGEN") >= 0, lw._ai_panel._mode.text)
	lw.toggle_ai_panel()
	lw.toggle_conversations()
	# Pause
	lw.toggle_pause()
	await physics_frame
	var tp := ctx.now()
	var pos: Vector3 = ctx.creatures[any_id].position
	var ui0 := lw._ui_accum
	var cam_yaw := lw.camera.yaw
	for i in 30:
		await physics_frame
	await process_frame
	_check("(11) Pause in der Szene: Zeit und Wesen stehen, Kamera/Oberfläche laufen weiter", ctx.now() == tp and ctx.creatures[any_id].position == pos and paused and lw.camera.can_process() and lw._inspector.can_process() and lw.can_process(),
		"t %.3f → %.3f" % [tp, ctx.now()])
	lw.toggle_pause()
	await physics_frame
	# Entwicklermodus: Unterarm entfernen → Darstellung neu aufgebaut
	ctx.dev_mode = true
	lw._side_opt.select(1)
	lw._dev("remove_forearm")
	await process_frame
	await process_frame
	var view: CreatureView = lw.views[any_id]["view"]
	_check("Entwicklermodus: Unterarm entfernt → Darstellung und Fähigkeiten aktualisiert", not view.meshes.has("hand_r") and float(ctx.creatures[any_id].caps["grasp_by_side"]["r"]) == 0.0, lw._msg.text)
	# Göttermenü: Nahrung beim ausgewählten Wesen, Material an angeklickter Position
	lw.toggle_god_menu()
	lw._god.set_kind("gift_food")
	lw._god._target_mode.select(0)
	var god0 := ctx.ledger.god_kg
	lw._god.execute()
	for i in 3:
		await process_frame
	_check("Göttermenü in der Szene: Gabe beim Wesen ausgeführt, bilanziert, sichtbar (Leuchten)", ctx.interventions.history.size() == 1 and ctx.ledger.god_kg > god0 and lw.effect_nodes.size() >= 1 and lw._god._status.text.begins_with("Eingriff #1"),
		lw._god._status.text)
	lw._god.set_kind("place_material")
	lw._god._pick_btn.button_pressed = true
	var tgt: Vector3 = ctx.creatures[any_id].position + Vector3(2.0, 0, 0)
	var colp := ctx.nav.world_to_col(tgt)
	lw._on_pick(Vector3(tgt.x, 30.0, tgt.z), Vector3.DOWN, false)
	var picked_ok: bool = lw._god.picked_position != null and absf((lw._god.picked_position as Vector3).y - ctx.nav.ground_y(colp)) < 0.6
	lw._god.execute()
	for i in 3:
		await process_frame
	_check("Göttermenü: Position per Klick (Strahl auf Gelände), Materialstück erscheint", picked_ok and ctx.material_pieces.size() == 1 and lw.piece_nodes.size() == 1, lw._god._status.text)
	# Alpha 1.7 (D22): Teil einbauen über das Menü – wirkt auf das ausgewählte Wesen, auch wenn „angeklickte Position“ gewählt ist
	lw.select(any_id)
	lw._god.selected_id = any_id
	lw._god.set_kind("build_in")
	var parts0: int = (ctx.creatures[any_id] as Creature).plan.foreign_ids().size()
	var rows_ok: bool = lw._god._slot_row.visible and lw._god._inlay_row.visible and not lw._god._mat_row.visible and lw._god._slot.item_count == BodyInlay.slot_ids(BodyInlay.cfg(ctx)).size() and lw._god._inlay_mat.item_count == (BodyInlay.cfg(ctx)["materials"] as Array).size()
	lw._god._slot.select(0)
	lw._god._inlay_mat.select(1)
	lw._god.refresh_preview()
	var pv_ok: bool = lw._god._preview.text.contains("Nutzen") and lw._god._preview.text.contains("Kosten")
	lw._god.execute()
	for i in 3:
		await process_frame
	var fids: Array = (ctx.creatures[any_id] as Creature).plan.foreign_ids()
	_check("Göttermenü: „Teil in ein Wesen einbauen“ mit Material und Stelle, Vorschau mit Nutzen und Kosten, Kupfer sitzt an der Brust und steht im Beobachtungsfenster",
		rows_ok and pv_ok and parts0 == 0 and fids.size() == 1 and str(ctx.creatures[any_id].plan.parts[fids[0]]["material_id"]) == "copper" and CreatureInspector.describe(lw.life, any_id).contains("Fremdteile"), lw._god._status.text)
	lw._god.set_kind("take_out")
	lw._god.execute()
	_check("Göttermenü: „Eingebautes Teil ausbauen“ legt das Teil neben das Wesen", (ctx.creatures[any_id] as Creature).plan.foreign_ids().is_empty() and ctx.material_pieces.size() == 2, lw._god._status.text)
	# Alpha 1.9 (D23 a): Metall in den Lebensbaum – eigene Zeile mit Material und Menge; auf der „Lichtung“ (kein Nachwuchs) mit Grund abgelehnt
	lw._god.set_kind("tree_material")
	lw._god.refresh_preview()
	var n_hist: int = ctx.interventions.history.size()
	lw._god.execute()
	_check("Göttermenü: „Metall oder Stein in den Lebensbaum geben“ mit Material und Menge; ohne Nachwuchs auf der Karte mit Grund abgelehnt",
		lw._god._tree_row.visible and not lw._god._slot_row.visible and lw._god._tree_mat.item_count == (TreeMinerals.cfg(lw.life.db.config("life_tree"))["materials"] as Array).size() and lw._god._preview.text.contains("Kupfer") and lw._god._status.text.contains("keinen Lebensbaum") and ctx.interventions.history.size() == n_hist, lw._god._status.text)
	lw.toggle_god_menu()
	# Vergleichsansicht
	var other_id: int = ctx.creatures.keys()[1]
	lw.compare_id = other_id
	lw.toggle_compare()
	lw.select(any_id)
	await process_frame
	_check("Vergleichsansicht zeigt zwei Wesen mit gerichteten Beziehungen", lw._compare.visible and lw._compare_a.text.find("#%d" % other_id) >= 0 and lw._compare_b.text.find("#%d" % any_id) >= 0 and lw._compare_a.text.find("→ #%d" % any_id) >= 0)
	lw.toggle_compare()
	_check("Beobachtungsfenster trennt Weltfakt, Beobachtung, Erinnerung, Vermutung, Entscheidung", lw._inspector.text.text.find("WELTFAKT") >= 0 and lw._inspector.text.text.find("BEOBACHTUNG") >= 0 and lw._inspector.text.text.find("ERINNERUNG") >= 0 and lw._inspector.text.text.find("VERMUTUNG") >= 0 and lw._inspector.text.text.find("ENTSCHEIDUNG") >= 0)
	# Speichern und Laden über die Szene
	for i in 30:
		await physics_frame
	lw.do_save()
	var saved_t := ctx.now()
	var saved_alive: int = lw.life.population_summary()["alive"]
	var saved_acts: int = ctx.interventions.history.size()       # seit Alpha 1.7 vier Eingriffe: Gabe, Material, Einbau, Ausbau
	var saved_pieces: int = ctx.material_pieces.size()
	_check("Speichern aus der Szene", FileAccess.file_exists(TEST_PATH) and lw._msg.text.begins_with("Gespeichert"), lw._msg.text)
	lw.queue_free()
	await process_frame
	var calls1 := PopulationSpawner.spawn_calls
	LivingWorld.pending = {"mode": "load", "path": TEST_PATH}
	var lw2: LivingWorld = load(Nav.LIVING).instantiate()
	root.add_child(lw2)
	await process_frame
	await process_frame
	_check("(12) Laden über die Szene: gleiche Wesen, keine zusätzlichen, Spawner nicht aufgerufen", lw2.start_ok and lw2.life.ctx.creatures.size() == 50 and PopulationSpawner.spawn_calls == calls1 and lw2.views.size() == 50 and lw2.life.population_summary()["alive"] == saved_alive,
		str(lw2.errors))
	_check("Keine Offline-Zeit beim Laden über die Szene", lw2.start_ok and absf(lw2.loaded_time_s - saved_t) < 1e-9, "%.4f / %.4f" % [lw2.loaded_time_s, saved_t])
	var hand_gone: bool = lw2.start_ok and not lw2.life.ctx.creatures[any_id].plan.is_present("hand_r") and not lw2.views[any_id]["view"].meshes.has("hand_r")
	_check("Körperveränderung übersteht Speichern/Laden (Darstellung)", hand_gone)
	_check("Eingriffe und Materialstück überstehen Speichern/Laden (Szene)", lw2.start_ok and saved_acts >= 4 and saved_pieces >= 2 and lw2.life.ctx.interventions.history.size() == saved_acts and lw2.life.ctx.material_pieces.size() == saved_pieces, "%d Eingriffe, %d Stücke" % [saved_acts, saved_pieces])
	lw2.queue_free()
	await process_frame
	# Beschädigter Spielstand: Szene meldet verständlich, startet nicht
	var f := FileAccess.open(TEST_PATH, FileAccess.READ_WRITE)
	f.seek(200)
	f.store_string("XXXX")
	f.close()
	LivingWorld.pending = {"mode": "load", "path": TEST_PATH}
	var lw3: LivingWorld = load(Nav.LIVING).instantiate()
	root.add_child(lw3)
	await process_frame
	_check("(14) Beschädigter Spielstand: Szene meldet Fehler verständlich, keine Wesen erzeugt", not lw3.start_ok and lw3.life.ctx.creatures.is_empty() and str(lw3.errors).find("beschädigt") >= 0,
		str(lw3.errors).substr(0, 120))
	lw3.queue_free()
	await process_frame
	paused = false
	for p2 in [TEST_PATH, TEST_PATH + ".bak", "user://saves/_test_spielstand.json", "user://saves/_test_spielstand.json.bak"]:
		if FileAccess.file_exists(p2):
			DirAccess.remove_absolute(p2)


## Alpha 1.2 (AP10): Spielszene auf der Standardkarte „Weite Landschaft“ – Fernsicht, Übersichtskarte, Weltanzeige.
func _scene_tests_large_world() -> void:
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": "weite_landschaft", "seed": 12345, "start_population": 50}      # D21: hier ausdrücklich 50 Wesen
	var t0 := Time.get_ticks_msec()
	var lw: LivingWorld = load(Nav.LIVING).instantiate()
	lw.save_path = "user://saves/_test_szene_gross.json"
	root.add_child(lw)
	await process_frame
	await process_frame
	var start_ms := Time.get_ticks_msec() - t0
	var w := lw.world
	_check("Große Welt (AP10): Spielszene startet auf „Weite Landschaft“ mit 50 Wesen, Fernsicht über die ganze Karte (18 × 18 Kacheln, ohne Kollision)",
		lw.start_ok and lw.life.ctx.creatures.size() == 50 and w.far != null and w.far.tiles.size() == 324
		and w.far.find_children("*", "CollisionObject3D", true, false).is_empty(), str(lw.errors))
	if not lw.start_ok or w.far == null:
		lw.queue_free()
		await process_frame
		return
	var view := float(w.far.p["far_view_m"])
	_check("Große Welt: Kamera sieht bis zur Sichtweite der Fernsicht, Zoom weiter, Dunst am Horizont",
		lw.camera.far >= view + 60.0 and lw.camera.max_distance == 120.0 and lw._env.fog_enabled and lw._env.fog_depth_end > view, "far %.0f, Nebel %.0f–%.0f m" % [lw.camera.far, lw._env.fog_depth_begin, lw._env.fog_depth_end])
	for i in 40:
		await process_frame
	var fs := w.far.summary()
	_check("Große Welt: genaue Darstellung um die Kamera, ringsum Fernsicht (Kacheln teils ausgeblendet, teils sichtbar)",
		int(fs["visible"]) > 0 and int(fs["hidden_detail"]) > 0 and w.chunks.size() > 0, str(fs))
	lw._refresh_ui()
	_check("W16 Leistungsanzeige nennt geladene Chunk-Spalten, Darstellungs-Chunks, Fernsicht und Zonen", lw._perf.label.text.find("Welt: Chunk-Spalten geladen") >= 0
		and lw._perf.label.text.find("/324") >= 0 and lw._perf.label.text.find("Fernsicht") >= 0, lw._perf.label.text.get_slice("Welt:", 1))
	lw.toggle_map()
	await process_frame
	var m := lw._map
	_check("M10b Übersichtskarte (Taste M) öffnet sich: 144 × 144 Bildpunkte, Weltgröße 144 × 144 m = 20.736 m², Blockgröße",
		m.visible and m.img_size == Vector2i(144, 144) and m._info.text.begins_with("144 × 144 m = 20.736 m² (20,25-fache Fläche der Lichtung) · 64 m hoch · Blockgröße 0,50 m")
		and m._title.text.find("Weite Landschaft") >= 0, "%s · %s · %.0f ms" % [m.img_size, m._info.text, m.build_ms])
	var kinds := {}
	for mk in m.markers():
		kinds[mk["kind"]] = true
	_check("M10b Spielmodus: Karte zeigt Lebensbaum, Wesen und Kamera, keine Entwickleranzeigen", kinds.has("baum") and kinds.has("wesen") and kinds.has("kamera") and not kinds.has("geladen") and not m._dev_label.visible, str(kinds.keys()))
	var p := m.choose(Vector2(20, 30))
	await process_frame
	_check("M10b Klick auf die Karte: Kamera springt an die Stelle", lw.camera.target.is_equal_approx(p + Vector3(0, 1, 0)), "%s / %s" % [lw.camera.target, p])
	lw.life.ctx.dev_mode = true
	lw._refresh_ui()
	kinds.clear()
	for mk in m.markers():
		kinds[mk["kind"]] = true
	_check("W16 Entwicklermodus getrennt: Karte zeigt zusätzlich geladene Chunk-Spalten und Sichtbereich, beschriftet als ENTWICKLERANSICHT",
		m.dev and kinds.has("geladen") and kinds.has("sicht") and m._dev_label.visible and m._dev_label.text.begins_with("ENTWICKLERANSICHT"))
	lw.life.ctx.dev_mode = false
	lw.toggle_map()
	notes.append("AP10 Spielszene „Weite Landschaft“ (headless): Start %d ms, Fernsicht %d Kacheln Aufbau %.0f ms, Übersichtskarte %d × %d Aufbau %.0f ms" % [start_ms, int(fs["tiles"]), float(fs["build_ms"]), m.img_size.x, m.img_size.y, m.build_ms])
	lw.queue_free()
	await process_frame
	paused = false
	LivingWorld.pending = {"mode": "new"}


## Alpha 1.2 (AP11, M12): Messszene „Leistungsprobe“ in der echten Spielszene, verkürzte Phasen (headless:
## Bildzeiten ohne Aussage, geprüft wird der Ablauf und der Bericht). Zwei Profile nacheinander (Lichtung, Standardkarte).
func _scene_tests_benchmark() -> void:
	LivingWorld.ai_service_override = AIService.disabled()
	var menu: Control = load(Nav.MENU).instantiate()
	root.add_child(menu)
	await process_frame
	var mb: Button = menu.find_child("Leistungsprobe", true, false)
	var dialog_ok := false
	if mb != null:
		menu.open_benchmark_dialog()
		dialog_ok = menu.benchmark_dialog.visible and menu.benchmark_select.item_count == BenchmarkScene.SETS.size()
	_check("M12 Startbildschirm: Eintrag „Leistungsprobe (Messszene)“ öffnet die Auswahl der Messreihen", mb != null and dialog_ok)
	menu.queue_free()
	await process_frame
	BenchmarkScene.results = []
	BenchmarkScene.queue = []
	BenchmarkScene.scale = 0.05
	BenchmarkScene.set_title = "Test (verkürzt)"
	var finished := [""]
	BenchmarkScene.on_finished = func(txt: String): finished[0] = txt
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BenchmarkScene.REPORT))
	var saves_before := DirAccess.get_files_at("user://saves").size() if DirAccess.dir_exists_absolute("user://saves") else 0
	for pid in ["lichtung", "weite_landschaft"]:
		LivingWorld.pending = {"mode": "messung", "profile": pid}
		var lw: LivingWorld = load(Nav.LIVING).instantiate()
		root.add_child(lw)
		await process_frame
		var ok_start := lw.start_ok and lw.benchmark != null and lw.life.ctx.creatures.size() == 50
		lw.do_save()
		_check("M12 Messszene startet „%s“ mit 50 Wesen; Speichern ist abgeschaltet" % pid, ok_start and lw._msg.text.find("nicht gespeichert") >= 0, str(lw.errors))
		if not ok_start:
			lw.queue_free()
			await process_frame
			break
		var t0 := Time.get_ticks_msec()
		var target0 := lw.camera.target
		var max_move := 0.0
		while not lw.benchmark.done and Time.get_ticks_msec() - t0 < 60000:
			await process_frame
			max_move = maxf(max_move, lw.camera.target.distance_to(target0))
		var r: Dictionary = BenchmarkScene.results.back() if not BenchmarkScene.results.is_empty() else {}
		var phases: Array = r.get("phases", [])
		var frames_ok := phases.size() == 3 and phases.all(func(p): return int(p["frames"]) > 0 and int(p["sim_ticks"]) > 0)
		_check("M12 Messszene „%s“: drei Phasen mit Bildern und Simulationstakten gemessen, Kamera fährt über die Karte, Wesen leben, Prüfung ohne Befund" % pid,
			lw.benchmark.done and r.get("profile", "") == pid and frames_ok and max_move > (5.0 if pid == "lichtung" else 30.0) and int(r.get("alive", 0)) == 50 and int(r.get("audit", 1)) == 0,
			"Phasen %d, Kamera bis %.0f m, %s" % [phases.size(), max_move, str(phases.map(func(p): return "%s %d Bilder" % [p["id"], p["frames"]]))])
		if pid == "weite_landschaft" and phases.size() == 3:
			_check("A7 Standardkarte im Flug: Darstellungs-Chunks und geladene Chunk-Spalten gemessen, Netze im Hintergrund gebaut und übergeben, Simulation getrennt gemessen",
				float(phases[1]["chunks"]["max"]) > 0 and float(phases[1]["cols"]["max"]) > 0 and int(phases[1]["mesh_commits"]) > 0 and float(phases[1]["sim_avg_ms"]) > 0.0,
				"Chunks max %.0f, Spalten max %.0f, Übergaben %d, Takt Ø %.2f ms" % [phases[1]["chunks"]["max"], phases[1]["cols"]["max"], phases[1]["mesh_commits"], phases[1]["sim_avg_ms"]])
			notes.append("AP11 Messszene headless (verkürzt 5 %%): %s" % BenchmarkScene._short_summary(BenchmarkScene.results).replace("\n", " | "))
		lw.queue_free()
		await process_frame
	var rep := FileAccess.get_file_as_string(BenchmarkScene.REPORT)
	var saves_after := DirAccess.get_files_at("user://saves").size() if DirAccess.dir_exists_absolute("user://saves") else 0
	_check("M12 Bericht user://benchmark_report.txt geschrieben: beide Profile, Hardware, Grafik und Simulation getrennt; kein Spielstand angelegt",
		finished[0] != "" and rep.find("Lichtung 32 m") >= 0 and rep.find("Weite Landschaft 144 m, Blockgröße 0,50 m") >= 0 and rep.find("Hardware:") >= 0
		and rep.find("Grafik: Bildzeit") >= 0 and rep.find("Simulation:") >= 0 and saves_after == saves_before, "%d Zeichen, Spielstände %d → %d" % [rep.length(), saves_before, saves_after])
	BenchmarkScene.on_finished = Callable()
	BenchmarkScene.scale = 1.0
	BenchmarkScene.results = []
	paused = false
	LivingWorld.pending = {"mode": "new"}


## Testwerkstatt in der echten Spielszene (Prompt 6): Darstellung aus den Daten, Oberflächen,
## getrennte Spielerdiagnose, keine „Erfindung“ durch bloße Modellhypothesen.
func _scene_tests_workshop() -> void:
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "workshop"}
	var lw: LivingWorld = load(Nav.LIVING).instantiate()
	lw.save_path = "user://saves/_test_werkstatt.json"
	root.add_child(lw)
	await process_frame
	await process_frame
	var ctx := lw.life.ctx
	var tops := 0
	for pid in ctx.material_pieces:
		if (ctx.material_pieces[pid] as MaterialPiece).assembly_id == 0:
			tops += 1
	tops += ctx.assemblies.size()
	_check("Werkstatt-Szene: startet mit 2 Testwesen, Testausrüstung, Heizung und Werkstattfeld", lw.start_ok and ctx.creatures.size() == 2 and not lw.life.workshop.is_empty()
		and lw.heater_nodes.size() == 1 and lw._ws_panel.visible, str(lw.errors))
	if not lw.start_ok:
		lw.queue_free()
		return
	_check("Werkstatt-Szene: jedes Weltobjekt (Stück oder Verbund) hat genau ein Modell aus dem Generator", lw.piece_nodes.size() == tops and tops >= 12, "%d Modelle / %d Objekte" % [lw.piece_nodes.size(), tops])
	var a: Creature = ctx.creature(int(lw.life.workshop["a"]))
	var r := TestWorkshop.trigger(lw.life, 2)
	for i in 600:
		await physics_frame
		if ctx.experiments.active(a) == null:
			break
	for i in 3:
		await process_frame
	var aid := a.held_object_id
	var asm_node: Node3D = lw.piece_nodes.get(aid, null)
	var parts_drawn := 0
	if asm_node != null:
		parts_drawn = asm_node.get_child_count()
	var hp = ctx.position_of(aid)
	# Prompt 6B: Modell sitzt am Griffpunkt der tatsächlich animierten Hand (nicht an einem festen Punkt)
	var va: CreatureView = lw.views[a.id]["view"] if lw.views.has(a.id) else null
	var gf := va.animator.grip_frame(a.hold_side if a.hold_side != "" else "r") if va != null else {"ok": false}
	var grip_w: Vector3 = (va.global_transform * (gf["xform"] as Transform3D)).origin if gf["ok"] else Vector3(INF, INF, INF)
	_check("Werkstatt-Szene: Verbund aus Stiel, Kopf und Fasern wird mit allen Teilen gezeichnet und am Griffpunkt der Hand gehalten",
		r["ok"] and ctx.assemblies.has(aid) and parts_drawn >= 3 and hp != null and asm_node != null and asm_node.global_position.distance_to(grip_w) < 1e-3 and grip_w.distance_to(a.position) < 1.5,
		"Teile gezeichnet %d, Halter #%d, Abstand Griff %.4f m" % [parts_drawn, ConstructionSystem.carrier_of(ctx, aid), asm_node.global_position.distance_to(grip_w) if asm_node != null else -1.0])
	# Formänderung sichtbar: Signatur ändert sich, Modell wird neu aufgebaut
	var cu: MaterialPiece = ctx.material_pieces[int(lw.life.workshop["copper_sample3"])]
	var n0: Node3D = lw.piece_nodes.get(cu.id, null)
	var id0 := n0.get_instance_id() if n0 != null else 0
	var sig0 := str(n0.get_meta("signature", "")) if n0 != null else ""
	MaterialProcessSystem.work_piece(ctx, cu, 40.0)
	for i in 3:
		await process_frame
	var n1: Node3D = lw.piece_nodes.get(cu.id, null)
	_check("Werkstatt-Szene: Formänderung der Kupferprobe baut deren Modell neu auf (Darstellung folgt Daten)", id0 != 0 and is_instance_valid(n1) and n1.get_instance_id() != id0
		and str(n1.get_meta("signature", "")) == ObjectGenerator.signature(cu) and sig0 != ObjectGenerator.signature(cu),
		"ε %.3f, Signatur vorher %s, jetzt %s" % [cu.strain, sig0, ObjectGenerator.signature(cu)])
	lw.select(a.id)
	lw._exp.object_id = aid
	lw._exp.visible = true
	lw._know.visible = true
	ProceduralKnowledge.add_hypothesis(ctx, a, {"question": "Wird Kupfer flacher, wenn ich mit dem Stein darauf schlage?", "steps": [], "source": "Modell (SIMULIERT)", "status": "ungeprüft"})
	lw._refresh_ui()
	await process_frame
	var et: String = lw._exp.text.text
	var kt: String = lw._know.text.text
	_check("Werkstatt-Szene: Versuchsansicht zeigt Ausgangslage, Schritte, Ergebnis, Bauteile/Verbindungen und Bewertung",
		et.find("Versuch #") >= 0 and et.find("Schritte") >= 0 and et.find("Erwartung") >= 0 and et.find("Verbindung") >= 0 and et.find("Funktionale Bewertung") >= 0, et.substr(0, 200))
	_check("Werkstatt-Szene: Spielerdiagnose und Wahrnehmung des Wesens getrennt gekennzeichnet", et.find("SPIELERDIAGNOSE") >= 0 and et.find("WAHRNEHMUNG DES WESENS") >= 0)
	_check("Werkstatt-Szene: Wissensansicht zeigt Verfahren mit Stufe und Herkunft; Hypothese als ungeprüft, nirgends „erfunden“",
		kt.find("Praktisches Wissen") >= 0 and kt.find("Herkunft") >= 0 and kt.find("ungeprüft") >= 0 and et.find("HYPOTHESE") >= 0
		and et.find("erfunden") < 0 and kt.find("erfunden") < 0, kt.substr(0, 200))
	lw.queue_free()
	await process_frame
	LivingWorld.pending = {}


## Testszene Werkzeugkette in der echten Spielszene (Prompt 6B): Bedienfeld, Lager/Baustelle sichtbar,
## Hammer am Griffpunkt, sichtbarer Kontakt am Ziel, Arbeitsanzeige im Wesenfenster und über dem Wesen.
func _scene_tests_work_chain() -> void:
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "werkzeugkette"}
	var lw: LivingWorld = load(Nav.LIVING).instantiate()
	lw.save_path = "user://saves/_test_werkzeugkette.json"
	root.add_child(lw)
	await process_frame
	await process_frame
	var ctx := lw.life.ctx
	_check("Werkzeugkette-Szene: startet mit einem Testwesen, Lager, Baustelle, Testofen und Bedienfeld", lw.start_ok and ctx.creatures.size() == 1
		and lw.life.workshop.has("work_scene") and lw._work_panel.visible and not lw._ws_panel.visible and lw.storage_nodes.size() == 1 and lw.site_nodes.size() == 1
		and lw.heater_nodes.size() == 1, str(lw.errors))
	if not lw.start_ok:
		lw.queue_free()
		return
	var a := WorkChainScene.actor(lw.life)
	lw.select(a.id)
	var r := WorkChainScene.trigger(lw.life, "lagern")
	var grip_err := -1.0
	var head_errs: Array = []
	var poses := {}
	var hud_ok := false
	var label_ok := false
	for i in 4800:
		await physics_frame
		var ra: GameAction = ctx.executor.running.get(a.id, null)
		var an: Dictionary = ra.state.get("anim", {}) if ra != null else {}
		if not an.is_empty():
			poses[str(an.get("pose", ""))] = true
		if a.held_object_id != 0 and ctx.assemblies.has(a.held_object_id) and str(an.get("phase", "")) == "contact" and head_errs.size() < 3:
			await process_frame
			var asm: Assembly = ctx.assemblies.get(a.held_object_id, null)
			var node: Node3D = lw.piece_nodes.get(a.held_object_id, null)
			var view: CreatureView = lw.views[a.id]["view"]
			var gf := view.animator.grip_frame(a.hold_side if a.hold_side != "" else "r")
			if asm != null and node != null and gf["ok"]:
				grip_err = node.global_position.distance_to((view.global_transform * (gf["xform"] as Transform3D)).origin)
				var head_w := node.global_transform * Vector3(float(asm.offsets.get(asm.head_part_id, 0.0)), 0.0, 0.0)
				var tg: Array = an["target"]
				head_errs.append(head_w.distance_to(Vector3(float(tg[0]), float(tg[1]), float(tg[2]))))
			lw._refresh_ui()
			var it: String = lw._inspector.text.text
			hud_ok = it.find("ARBEIT") >= 0 and it.find("Werkzeug:") >= 0 and it.find("#%d" % a.held_object_id) >= 0 and it.find("Fortschritt") >= 0
			label_ok = lw.work_labels.has(a.id)
		if head_errs.size() >= 3:
			break
	var worst := 0.0
	for e in head_errs:
		worst = maxf(worst, float(e))
	_check("Werkzeugkette-Szene: Hammer-Modell sitzt am Griffpunkt der animierten Hand; Hammerkopf trifft beim Kontakt das Ziel (≤ 8 cm)",
		r["ok"] and grip_err >= 0.0 and grip_err < 1e-3 and head_errs.size() == 3 and worst <= 0.08, "Griff %.4f m, Kopf %s" % [grip_err, str(head_errs)])
	_check("Werkzeugkette-Szene: Arbeitsposen aus der Handlung (Anlauf, Tragen/Ablegen, Verbinden, Greifen, Schlagen)",
		poses.has("walk_short") and poses.has("assemble") and poses.has("strike") and (poses.has("grasp") or poses.has("carry_two")), str(poses.keys()))
	_check("Werkzeugkette-Szene: Wesenfenster zeigt ARBEIT (Ziel, Handlung, Werkzeug-ID, Fortschritt); Arbeitsanzeige über dem Wesen", hud_ok and label_ok,
		lw._inspector.text.text.substr(lw._inspector.text.text.find("ARBEIT"), 200))
	lw.queue_free()
	await process_frame
	LivingWorld.pending = {}
