class_name WorldDialog
extends ConfirmationDialog
## Alpha 1.17: Startbildschirm → „Inselwelt“. Eine vorhandene Welt fortsetzen oder eine neue anlegen (Name, Startwert, erste Insel).

var world_select: OptionButton
var worlds: Array = []
var name_edit: LineEdit
var seed_edit: LineEdit
var island_select: OptionButton
var pop_spin: SpinBox
var map_rect: TextureRect
var info: Label
var new_box: VBoxContainer
const SCALE := 6


func _ready() -> void:
	title = "Inselwelt"
	ok_button_text = "Starten"
	cancel_button_text = "Abbrechen"
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(620, 0)
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = "Mehrere Inseln auf einer Weltkarte. Du spielst eine Insel, die anderen laufen mit. Wechseln kannst du im Spiel im Fenster „Welt“ (Taste N)."
	v.add_child(l)
	world_select = OptionButton.new()
	world_select.item_selected.connect(func(_i): _refresh())
	v.add_child(world_select)
	new_box = VBoxContainer.new()
	v.add_child(new_box)
	name_edit = _line(new_box, "Name der Welt", "Meine Inselwelt")
	seed_edit = _line(new_box, "Startwert (gleicher Startwert = gleiche Welt)", "4711")
	seed_edit.text_changed.connect(func(_t): _refresh())
	map_rect = TextureRect.new()
	map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map_rect.stretch_mode = TextureRect.STRETCH_KEEP
	map_rect.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	map_rect.custom_minimum_size = Vector2(96 * SCALE, 48 * SCALE)
	map_rect.draw.connect(_draw_marks)
	v.add_child(map_rect)
	var h := HBoxContainer.new()
	new_box.add_child(h)
	var l2 := Label.new()
	l2.text = "Erste Insel"
	h.add_child(l2)
	island_select = OptionButton.new()
	island_select.item_selected.connect(func(_i): map_rect.queue_redraw())
	h.add_child(island_select)
	var l3 := Label.new()
	l3.text = "  Startwesen"
	h.add_child(l3)
	pop_spin = SpinBox.new()
	pop_spin.min_value = 1
	pop_spin.max_value = 50
	pop_spin.value = 3
	h.add_child(pop_spin)
	info = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.modulate = Color(0.75, 0.8, 0.9)
	v.add_child(info)
	confirmed.connect(_start)
	reload_worlds()


func _line(box: Control, text: String, value: String) -> LineEdit:
	var l := Label.new()
	l.text = text
	box.add_child(l)
	var e := LineEdit.new()
	e.text = value
	box.add_child(e)
	return e


func reload_worlds() -> void:
	worlds = WorldStore.list()
	world_select.clear()
	world_select.add_item("Neue Welt anlegen")
	for w in worlds:
		world_select.add_item("Fortsetzen: %s (%d Inseln begonnen)" % [str(w["name"]), (w["islands"] as Dictionary).size()])
	world_select.selected = 1 if not worlds.is_empty() else 0
	_refresh()


func seed_value() -> int:
	var t := seed_edit.text.strip_edges()
	return absi(int(t)) if t.is_valid_int() and int(t) != 0 else 4711


func _map() -> WorldMap:
	var i := world_select.selected
	return WorldStore.map_of(worlds[i - 1]) if i > 0 and i <= worlds.size() else WorldMap.of(seed_value())


func _refresh() -> void:
	var fresh := world_select.selected <= 0
	new_box.visible = fresh
	var m := _map()
	map_rect.texture = ImageTexture.create_from_image(m.image(SCALE))
	if fresh:
		var keep := maxi(0, island_select.selected)
		island_select.clear()
		for e in m.islands:
			island_select.add_item("%s – %s, %.0f° %s, %d m" % [e["name"], WorldMap.zone_at_lat(float(e["lat"]))["name"], absf(float(e["lat"])), "Nord" if float(e["lat"]) >= 0.0 else "Süd", int(e["size_m"])])
		island_select.selected = mini(keep, m.islands.size() - 1)
		info.text = "Der Ordner der Welt liegt unter „welten“ bei deinen Spielständen. Jede Insel hat ihren eigenen Spielstand."
	else:
		var w: Dictionary = worlds[world_select.selected - 1]
		info.text = "Zuletzt gespielt: „%s“, Spieltag %.0f." % [str(m.island(int(w["played"])).get("name", "–")), float(w.get("time_s", 0.0)) / 600.0]
	map_rect.queue_redraw()


func _draw_marks() -> void:
	var m := _map()
	var sel := island_select.selected + 1 if world_select.selected <= 0 else int((worlds[world_select.selected - 1] as Dictionary)["played"])
	for e in m.islands:
		var p := Vector2((float(e["x"]) + 0.5) * SCALE, (float(e["y"]) + 0.5) * SCALE)
		var here := int(e["nr"]) == sel
		map_rect.draw_arc(p, 9.0 if here else 6.0, 0.0, TAU, 24, Color("ffe27a") if here else Color(1, 1, 1, 0.6), 2.0)
		if here:
			var f := ThemeDB.fallback_font
			var w := f.get_string_size(str(e["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			map_rect.draw_string(f, p + Vector2(-13.0 - w if p.x + 13.0 + w > 96.0 * SCALE else 13.0, 4), str(e["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ffe27a"))


## Auswahl als Startauftrag der Spielszene; legt eine neue Welt an. {} = geht nicht (Ordner nicht beschreibbar).
func request() -> Dictionary:
	if world_select.selected > 0:
		var w: Dictionary = worlds[world_select.selected - 1]
		return {"mode": "welt", "slug": str(w["slug"]), "nr": maxi(1, int(w["played"]))}
	var d := WorldStore.create(name_edit.text, seed_value())
	if d.is_empty():
		return {}
	return {"mode": "welt", "slug": str(d["slug"]), "nr": island_select.selected + 1, "start_population": int(pop_spin.value)}


func _start() -> void:
	var r := request()
	if r.is_empty():
		info.text = "Der Ordner für die Welt konnte nicht angelegt werden."
		return
	LivingWorld.pending = r
	Nav.go(get_tree(), Nav.LIVING)
