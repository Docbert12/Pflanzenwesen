class_name WorldPanel
extends PanelContainer
## Alpha 1.17: Fenster „Welt“ (Taste N) – Weltkarte mit den Inseln, Stand jeder Insel, Boote auf See, Wechsel auf eine andere Insel.
## Spielerwissen: die Wesen kennen nur, was sie selbst am Horizont gesehen oder besucht haben.

signal switch_wanted(nr: int, start_population: int)

const SCALE := 7
var session: WorldSession
var selected: int = 0
var map_rect: TextureRect
var info: RichTextLabel
var go_btn: Button
var pop_spin: SpinBox
var pop_row: HBoxContainer
var _last_ms: int = -100000


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.12, 0.96)
	sb.set_content_margin_all(10)
	sb.set_corner_radius_all(4)
	add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	Nav.label(v, "Welt (N)", 16, false)
	map_rect = TextureRect.new()
	map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map_rect.stretch_mode = TextureRect.STRETCH_KEEP
	map_rect.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	map_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	map_rect.gui_input.connect(_on_map_input)
	map_rect.draw.connect(_draw_marks)
	v.add_child(map_rect)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.custom_minimum_size = Vector2(660, 210)
	info.add_theme_font_size_override("normal_font_size", 12)
	info.add_theme_font_size_override("bold_font_size", 12)
	v.add_child(info)
	pop_row = HBoxContainer.new()
	v.add_child(pop_row)
	Nav.label(pop_row, "Wesen am Anfang (0 = leere Insel für Siedler): ", 12, false)
	pop_spin = SpinBox.new()
	pop_spin.min_value = 0
	pop_spin.max_value = 50
	pop_spin.value = 3
	pop_row.add_child(pop_spin)
	go_btn = Nav.button(v, "", func(): switch_wanted.emit(selected, int(pop_spin.value)))


func setup(s: WorldSession) -> void:
	session = s
	var im := WorldStore.map_of(s.index).image(SCALE)
	map_rect.texture = ImageTexture.create_from_image(im)
	map_rect.custom_minimum_size = Vector2(im.get_width(), im.get_height())
	selected = s.nr


func _island_pos(nr: int) -> Vector2:
	var e := WorldStore.map_of(session.index).island(nr)
	return Vector2((float(e["x"]) + 0.5) * SCALE, (float(e["y"]) + 0.5) * SCALE)


func _on_map_input(ev: InputEvent) -> void:
	var m := ev as InputEventMouseButton
	if m == null or not m.pressed or m.button_index != MOUSE_BUTTON_LEFT or session == null:
		return
	var best := 0
	var bd := 16.0
	for e in WorldStore.map_of(session.index).islands:
		var d := _island_pos(int(e["nr"])).distance_to(m.position)
		if d < bd:
			bd = d
			best = int(e["nr"])
	if best != 0:
		selected = best
		refresh(true)


func _draw_marks() -> void:
	if session == null:
		return
	var font := ThemeDB.fallback_font
	for o in session.overview():
		var p := _island_pos(int(o["nr"]))
		var c := {"bespielt": Color("ffe27a"), "begonnen": Color("8fe0ff")}.get(str(o["state"]), Color(1, 1, 1, 0.55)) as Color
		map_rect.draw_arc(p, 8.0 if int(o["nr"]) != selected else 11.0, 0.0, TAU, 24, c, 2.0)
		var w := font.get_string_size(str(o["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var left := p.x + 12.0 + w > map_rect.custom_minimum_size.x          # am rechten Rand steht der Name links vom Kreis
		map_rect.draw_string(font, p + Vector2(-12.0 - w if left else 12.0, 4), str(o["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c)
	var now := session.life.ctx.now()
	for b in session.at_sea():
		var a := _island_pos(int(b["from"]))
		var z := _island_pos(int(b["to"]))
		var f := clampf((now - float(b["t0"])) / maxf(1.0, float(b["t1"]) - float(b["t0"])), 0.0, 1.0)
		map_rect.draw_dashed_line(a, z, Color(1, 1, 1, 0.5), 1.0, 4.0)
		map_rect.draw_circle(a.lerp(z, f), 3.0, Color("ffffff"))


func refresh(force: bool = false) -> void:
	if session == null or info == null or (not force and Time.get_ticks_msec() - _last_ms < 1000):
		return
	_last_ms = Time.get_ticks_msec()
	info.text = world_text(session, selected)
	var st := "unberührt"
	for o in session.overview():
		if int(o["nr"]) == selected:
			st = str(o["state"])
	pop_row.visible = st == "unberührt"
	go_btn.disabled = st == "bespielt" or not session.switching.is_empty()
	go_btn.text = {"bespielt": "Diese Insel wird gerade bespielt", "begonnen": "Auf „%s“ wechseln" % session.island_name(selected)}.get(st, "„%s“ neu beginnen und dorthin wechseln" % session.island_name(selected))
	map_rect.queue_redraw()


## Text des Fensters (ohne Oberfläche prüfbar).
static func world_text(s: WorldSession, sel: int) -> String:
	var L: Array = []
	var day := s.life.ctx.day_night.day_length_s
	L.append("[b]%s[/b] – Weltzeit %s. Andere Inseln: %s." % [str(s.index["name"]), s.life.ctx.day_night.date_text(s.life.ctx.now()), s.far_note])
	for o in s.overview():
		var here := int(o["nr"]) == sel
		if str(o["state"]) == "unberührt" and not here:
			continue
		var line := "%s%s%s – %s, %.0f° %s, %d m" % ["[b]" if here else "", o["name"], "[/b]" if here else "", o["zone"], absf(float(o["lat"])), "Nord" if float(o["lat"]) >= 0.0 else "Süd", int(o["size_m"])]
		if str(o["state"]) != "bespielt":
			line += ", %.1f km entfernt" % (float(o["dist_m"]) / 1000.0)
		match str(o["state"]):
			"bespielt": line += " · [color=#ffe27a]bespielt[/color]: %d Wesen, %d Erfindungen" % [int(o["alive"]), int(o["development"])]
			"begonnen":
				var lag := (s.life.ctx.now() - float(o["t"])) / day
				line += " · [color=#8fe0ff]läuft mit[/color]: %d Wesen, %d Erfindungen%s" % [int(o["alive"]), int(o["development"]), " (Stand vor %.1f Tagen)" % lag if lag > 0.5 else ""]
			_: line += " · unberührt"
		L.append("• " + line)
	var sea := s.at_sea()
	if not sea.is_empty():
		L.append("[b]Auf See[/b]")
		for b in sea:
			L.append("• %s → %s: %d Wesen (%s), erwartet in %.1f Tagen" % [s.island_name(int(b["from"])), s.island_name(int(b["to"])), int(b["crew"]), str(b["why"]), maxf(0.0, (float(b["t1"]) - s.life.ctx.now()) / day)])
	L.append("[color=#9fb0bf]Nur die bespielte Insel wird in jedem Bild gerechnet, die anderen mit demselben Modell in groben Schritten. Überfälle treffen keine Insel im ersten Jahr, keine mit weniger als 8 Wesen und keine, die viel weniger weit ist (Vorschlag, einstellbar in voyages.json).[/color]")
	return "\n".join(L)
