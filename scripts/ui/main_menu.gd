extends Control
## Startbildschirm: Neues Spiel, Fortsetzen/Laden (Lebenssimulation) sowie Physiklabor,
## Weltvorschau und Kreaturenvorschau (Vorschau- und Testbereiche).


func _ready() -> void:
	if FarMain.requested() != "":          # Alpha 1.17: dieser Prozess rechnet nur ferne Inseln, ohne Oberfläche
		add_child(FarMain.new())
		return
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.11, 0.14, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var title := Label.new()
	title.text = "Pflanzenwesen"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.modulate = Color(0.7, 0.95, 0.6)
	box.add_child(title)
	var sub := Label.new()
	sub.text = "%s – Lebenssimulation mit Persönlichkeit, Erinnerung, Lernen, Göttermenü, Gesprächen, ersten Werkzeugen und Arbeitsketten" % version_text()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.modulate = Color(0.8, 0.85, 0.8)
	box.add_child(sub)
	var ng := Button.new()
	ng.name = "NeuesSpiel"
	ng.text = "Neues Spiel\nKarte und Startwert wählen – Voxelwelt, Lebensbaum, 50 Pflanzenwesen, endliche Nahrung, Tag und Nacht"
	ng.custom_minimum_size = Vector2(560, 70)
	ng.add_theme_font_size_override("font_size", 17)
	ng.pressed.connect(open_new_game_dialog)
	box.add_child(ng)
	var iw := Button.new()          # Alpha 1.17
	iw.name = "Inselwelt"
	iw.text = "Inselwelt\nMehrere Inseln auf einer Weltkarte – Klimazonen, Boote, Reisen, Handel; Insel im Spiel wechseln"
	iw.custom_minimum_size = Vector2(560, 70)
	iw.add_theme_font_size_override("font_size", 17)
	iw.pressed.connect(open_world_dialog)
	box.add_child(iw)
	_load_entry(box)
	var sep := HSeparator.new()
	box.add_child(sep)
	_entry(box, "Physiklabor", "Fall, Wärme, Schmelzen, Bruch und Massenerhaltung", Nav.LAB)
	var ws := _entry(box, "Testwerkstatt (Testbereich)", "Werkzeuge, Verbinden, Kaltverformung, Gießen mit Testheizung, Vorführen – 2 Testwesen, gezielte Versuche", Nav.LIVING)
	ws.pressed.connect(func(): LivingWorld.pending = {"mode": "workshop"}, CONNECT_ONE_SHOT)
	var wk := _entry(box, "Testszene Werkzeugkette (Testbereich)", "Hammer bauen → Stein zerschlagen → Stücke tragen → lagern, verbauen oder im Testofen schmelzen; Fehlerfälle", Nav.LIVING)
	wk.pressed.connect(func(): LivingWorld.pending = {"mode": "werkzeugkette"}, CONNECT_ONE_SHOT)
	_entry(box, "Geistlabor (Testbereich)", "Kontrollierte Versuche zu Erfahrung, Hilfe, Belohnung, Widerspruch, Speichern", Nav.MIND_LAB)
	_entry(box, "Weltvorschau", "Voxelwelt bearbeiten, Wasser, abbrechende Teile, Lebensbaum, Pflanzen und Pilze", Nav.WORLD)
	_entry(box, "Kreaturenvorschau", "Pflanzenwesen erzeugen, verändern, animieren, speichern; 10er- und 50er-Ansicht", Nav.CREATURES)
	var bm := Button.new()
	bm.name = "Leistungsprobe"
	bm.text = "Leistungsprobe (Messszene)\nBildzeiten, Grafik- und Simulationskosten auf diesem PC messen – Bericht benchmark_report.txt"
	bm.custom_minimum_size = Vector2(560, 70)
	bm.add_theme_font_size_override("font_size", 17)
	bm.pressed.connect(open_benchmark_dialog)
	box.add_child(bm)
	var quit := Button.new()
	quit.text = "Beenden"
	quit.pressed.connect(func(): get_tree().quit())
	box.add_child(quit)


var world_dialog: WorldDialog


func open_world_dialog() -> void:
	if world_dialog == null:
		world_dialog = WorldDialog.new()
		add_child(world_dialog)
	else:
		world_dialog.reload_worlds()
	world_dialog.popup_centered()


static func version_text() -> String:
	return MainMenuVersion.text()


var new_game_dialog: ConfirmationDialog
var map_select: OptionButton
var seed_edit: LineEdit
var map_info: Label
var map_list: Array = []
var map_preview: TextureRect      # Alpha 1.2 (AP4): Vorschau der Karte (Biome, Wasser, Startgebiet)
var map_biomes: Label             # Alpha 1.2 (AP4): Anteile der Landschaften in der Vorschau
var _previews := {}               # "Vorlage|Startwert" → Ergebnis von MapPreview.render
var start_spin: SpinBox           # Alpha 1.6 (D21): Zahl der Startwesen (nur Profil „kreislauf“; mehr nur durch Nachwuchs)
var start_note: Label
var _world_cfg := {}


## Neues-Spiel-Dialog (Alpha 1.1): Kartenvorlage aus data/maps und Startwert.
## Alpha 1.2 (AP4): dazu Größe (m, Grundfläche, Vielfaches der Lichtung) und eine kleine Vorschau.
func open_new_game_dialog() -> void:
	if new_game_dialog == null:
		new_game_dialog = ConfirmationDialog.new()
		new_game_dialog.title = "Neues Spiel"
		new_game_dialog.ok_button_text = "Starten"
		new_game_dialog.cancel_button_text = "Abbrechen"
		var v := VBoxContainer.new()
		v.custom_minimum_size = Vector2(640, 0)
		v.add_theme_constant_override("separation", 8)
		var l1 := Label.new()
		l1.text = "Karte"
		v.add_child(l1)
		map_select = OptionButton.new()
		map_list = MapTemplate.list_all()
		for t in map_list:
			map_select.add_item((t as MapTemplate).name)
		map_select.item_selected.connect(func(_i): _refresh_map_info(true))
		v.add_child(map_select)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		map_preview = TextureRect.new()
		map_preview.custom_minimum_size = Vector2(192, 192)
		map_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		map_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		map_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		map_preview.tooltip_text = "Vorschau aus dem Startwert der Karte: Wiese hellgrün, Wald dunkelgrün, Pilzwald braun, Berg grau, Seeufer hell, Wasser blau, Startgebiet rot."
		row.add_child(map_preview)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		map_info = Label.new()
		map_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		map_info.modulate = Color(0.8, 0.85, 0.8)
		map_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(map_info)
		map_biomes = Label.new()
		map_biomes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		map_biomes.modulate = Color(0.75, 0.8, 0.9)
		col.add_child(map_biomes)
		row.add_child(col)
		v.add_child(row)
		var l2 := Label.new()
		l2.text = "Startwert (gleicher Startwert + gleiche Karte = gleiche Welt)"
		v.add_child(l2)
		seed_edit = LineEdit.new()
		seed_edit.text_changed.connect(func(_t): _refresh_map_info(false))
		v.add_child(seed_edit)
		# Alpha 1.6 (Entscheidung D21): Startwesen wählbar, Standard aus life_tree.json → start_population (3)
		var ltc: Dictionary = JsonUtil.load_json("res://data/config/life_tree.json").get("data", {})
		var l3 := Label.new()
		l3.text = "Startwesen"
		v.add_child(l3)
		start_spin = SpinBox.new()
		start_spin.min_value = 1
		start_spin.max_value = int(ltc.get("population_limit", 50))
		start_spin.step = 1
		start_spin.value = int(ltc.get("start_population", 3))
		start_spin.tooltip_text = "So viele Wesen beginnen das Spiel. Mehr werden es nur durch Nachwuchs am Lebensbaum, höchstens %d." % int(start_spin.max_value)
		v.add_child(start_spin)
		start_note = Label.new()
		start_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		start_note.modulate = Color(0.75, 0.8, 0.9)
		v.add_child(start_note)
		new_game_dialog.add_child(v)
		new_game_dialog.confirmed.connect(start_new_game)
		add_child(new_game_dialog)
		_refresh_map_info(true)
	new_game_dialog.popup_centered()


func _refresh_map_info(set_seed: bool) -> void:
	if map_list.is_empty():
		map_info.text = "Keine Kartenvorlage in data/maps gefunden."
		return
	var t: MapTemplate = map_list[maxi(0, map_select.selected)]
	if set_seed:
		seed_edit.set_block_signals(true)
		seed_edit.text = str(t.default_seed)
		seed_edit.set_block_signals(false)
	map_info.text = "%s\n%s\n%s" % [t.name, MapPreview.info_text(t), t.description]
	if start_spin != null:
		var cyc := t.ecology_profile == EcologySystem.CYCLE
		start_spin.editable = cyc
		start_note.text = ("Mehr Wesen nur durch Nachwuchs (höchstens %d); kleine Karten begrenzen die Startzahl zusätzlich nach ihrer Tragfähigkeit." % int(start_spin.max_value)) if cyc \
			else "Diese Karte hat eine feste Startbevölkerung (Prüfkarte, Profil „statisch“)."
	var r := preview_for(t, int(new_game_request().get("seed", t.default_seed)))
	if r.get("ok", false):
		map_preview.texture = ImageTexture.create_from_image(r["image"])
		map_biomes.text = "Landschaft (Vorschau): " + MapPreview.shares_text(r)
	else:
		map_preview.texture = null
		map_biomes.text = "Keine Vorschau: " + "; ".join(r.get("errors", []))


## Vorschau einer Vorlage für einen Startwert (zwischengespeichert).
func preview_for(t: MapTemplate, seed_value: int) -> Dictionary:
	var key := "%s|%d" % [t.id, seed_value]
	if not _previews.has(key):
		if _world_cfg.is_empty():
			_world_cfg = MapPreview.base_world_cfg()
		_previews[key] = MapPreview.render(t, _world_cfg, 96, seed_value)
	return _previews[key]


## Auswahl des Dialogs als Startauftrag der Spielszene. Ungültiger Startwert → Standardwert der Karte.
func new_game_request() -> Dictionary:
	if map_list.is_empty():
		return {"mode": "new"}
	var t: MapTemplate = map_list[maxi(0, map_select.selected)]
	var txt := seed_edit.text.strip_edges()
	var req := {"mode": "new", "map": t.id, "seed": int(txt) if txt.is_valid_int() else t.default_seed}
	# Alpha 1.6 (D21): Startzahl nur für Karten im Profil „kreislauf“ (Prüfkarten behalten ihre feste Bevölkerung)
	if start_spin != null and t.ecology_profile == EcologySystem.CYCLE:
		req["start_population"] = int(start_spin.value)
	return req


func start_new_game() -> void:
	LivingWorld.pending = new_game_request()
	Nav.go(get_tree(), Nav.LIVING)


func _entry(box: VBoxContainer, title: String, desc: String, path: String) -> Button:
	var b := Button.new()
	b.text = "%s\n%s" % [title, desc]
	b.custom_minimum_size = Vector2(560, 70)
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(func(): Nav.go(get_tree(), path))
	box.add_child(b)
	return b


## „Fortsetzen / Laden“: zeigt Zustand des Spielstands; bei beschädigter Datei ggf. Sicherung anbieten.
func _load_entry(box: VBoxContainer) -> void:
	var path := SaveManager.path_for()
	var b := Button.new()
	b.custom_minimum_size = Vector2(560, 70)
	b.add_theme_font_size_override("font_size", 17)
	box.add_child(b)
	if not FileAccess.file_exists(path):
		b.text = "Fortsetzen / Laden\nNoch kein Spielstand vorhanden (im Spiel mit F5 speichern)"
		b.disabled = true
		return
	var info := SaveManager.peek(path)
	if info["ok"]:
		b.text = "Fortsetzen / Laden\nSimulationszeit %.0f s · %d lebend, %d tot · gespeichert %s" % [info["time_s"], info["alive"], info["dead"], str(info["saved_at"]).replace("T", " ")]
		b.pressed.connect(func():
			LivingWorld.pending = {"mode": "load", "path": path}
			Nav.go(get_tree(), Nav.LIVING))
		return
	b.text = "Fortsetzen / Laden\nSpielstand nicht ladbar: %s" % str(info["message"]).substr(0, 90)
	b.disabled = true
	var bak := SaveManager.backup_path(path)
	if FileAccess.file_exists(bak) and SaveManager.read_file(bak)["ok"]:
		var bb := Button.new()
		bb.text = "Sicherung laden\nVorherige gültige Speicherung (%s)" % bak
		bb.custom_minimum_size = Vector2(560, 60)
		bb.add_theme_font_size_override("font_size", 15)
		bb.pressed.connect(func():
			LivingWorld.pending = {"mode": "load", "path": bak}
			Nav.go(get_tree(), Nav.LIVING))
		box.add_child(bb)


var benchmark_dialog: ConfirmationDialog
var benchmark_select: OptionButton


## Alpha 1.2 (AP11, M12): Auswahl der Messreihe; „Messen“ startet die Messszene (BenchmarkScene).
func open_benchmark_dialog() -> void:
	if benchmark_dialog == null:
		benchmark_dialog = ConfirmationDialog.new()
		benchmark_dialog.title = "Leistungsprobe"
		benchmark_dialog.ok_button_text = "Messen"
		benchmark_dialog.cancel_button_text = "Abbrechen"
		var v := VBoxContainer.new()
		v.custom_minimum_size = Vector2(640, 0)
		var info := Label.new()
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.text = "Die Messszene startet je Profil ein neues Spiel und fährt die Kamera fest über die Karte (Start, Flug, Übersicht). Bitte währenddessen nicht bedienen. Am Ende steht der Bericht in benchmark_report.txt im Benutzerordner von Pflanzenwesen (Windows: %APPDATA%\\Godot\\app_userdata\\Pflanzenwesen). Bitte die Datei an Claude schicken."
		v.add_child(info)
		benchmark_select = OptionButton.new()
		for st in BenchmarkScene.SETS:
			benchmark_select.add_item(str(st["title"]))
		v.add_child(benchmark_select)
		benchmark_dialog.add_child(v)
		benchmark_dialog.confirmed.connect(start_benchmark)
		add_child(benchmark_dialog)
	benchmark_dialog.popup_centered()


func start_benchmark() -> void:
	var st: Dictionary = BenchmarkScene.SETS[maxi(0, benchmark_select.selected)]
	BenchmarkScene.begin(get_tree(), st["profiles"], 1.0, str(st["title"]))
