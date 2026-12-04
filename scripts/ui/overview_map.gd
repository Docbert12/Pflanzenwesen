class_name OverviewMap
extends PanelContainer
## Alpha 1.2 (AP10, M10b, E4): Übersichtskarte für den Spieler.
##
## Zeigt **Spielerwissen** (Weltarchitektur §13): die ganze Karte mit Biomfarben (wie die Vorschau im
## Neues-Spiel-Dialog, `MapPreview.BIOME_COLORS`), Relief aus der tatsächlichen Geländehöhe, Wasser aus dem
## Wassermodell, dazu Lebensbaum, Wesen und Kamera. Das Wissen der Wesen (`mind.exploration`) bleibt davon
## getrennt; es erscheint nur im Entwicklermodus für das ausgewählte Wesen.
##
## Spielmodus und Entwicklerwerkzeuge sind getrennt (W16): Im Entwicklermodus kommen geladene
## Speicher-Chunk-Spalten, der Sichtbereich der Darstellung, die Simulationszone je Wesen und das
## Erkundungswissen des ausgewählten Wesens hinzu – deutlich als ENTWICKLERANSICHT beschriftet.
## Klick auf die Karte: Kamera springt dorthin (`point_chosen`).

signal point_chosen(pos: Vector3)

const CREATURE_COLOR := Color(1.0, 0.92, 0.25)
const SELECTED_COLOR := Color(1, 1, 1)
const TREE_COLOR := MapPreview.START_COLOR
const CAMERA_COLOR := Color(1, 1, 1)
const ZONE_COLORS := {"A": Color(0.3, 1.0, 0.3), "B": Color(1.0, 0.75, 0.2), "C": Color(1.0, 0.3, 0.3)}
const LOADED_COLOR := Color(0.3, 0.9, 1.0, 0.22)
const KNOWN_COLOR := Color(1.0, 1.0, 1.0, 0.28)
const TOLD_COLOR := Color(0.7, 0.5, 1.0, 0.28)
const REFRESH_S := 2.0

var life: LifeSimulation
var dev := false
var selected_id := 0
var max_px := 192
var step := 1                        # Zellen je Bildpunkt
var img_size := Vector2i.ZERO
var display_px := 340.0              # Kantenlänge der Anzeige (größere Seite)
var image: Image
var biome_of_px := PackedInt32Array()   # Biomindex je Bildpunkt (-1 = keins/Lichtung)
var biome_names: Array = []
var water_level_cells := 0
var camera_pos := Vector3.ZERO
var camera_dir := Vector3.ZERO
var has_camera := false
var build_ms := 0.0
var _tex: ImageTexture
var _canvas: Control
var _title: Label
var _info: Label
var _dev_label: Label
var _accum := 0.0


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.1, 0.92)
	sb.set_content_margin_all(8)
	sb.set_corner_radius_all(4)
	add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	add_child(v)
	_title = Nav.label(v, "Übersichtskarte (M)", 14, false)
	_info = Nav.label(v, "", 11)
	_info.custom_minimum_size = Vector2(display_px, 0)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(display_px, display_px)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER   # Seitenverhältnis der Karte, nicht Breite des Panels
	_canvas.clip_contents = true
	_canvas.draw.connect(_on_draw)
	_canvas.gui_input.connect(_on_input)
	v.add_child(_canvas)
	Nav.label(v, "Spielerwissen: Biome, Wasser, Lebensbaum (rot), Wesen (gelb), Kamera (weiß). Klick: Kamera dorthin.", 10).custom_minimum_size = Vector2(display_px, 0)
	_dev_label = Nav.label(v, "", 10)
	_dev_label.custom_minimum_size = Vector2(display_px, 0)
	_dev_label.modulate = Color(1, 0.7, 0.4)


func _process(delta: float) -> void:
	if not visible or life == null:
		return
	_accum += delta
	if _accum >= REFRESH_S:
		_accum = 0.0
		refresh_terrain()
	if _canvas != null:
		_canvas.queue_redraw()


## Karte für die aktuelle Welt aufbauen (einmal je Welt; Biome sind fest, Höhe und Wasser werden nachgeführt).
func build(p_life: LifeSimulation, p_max_px: int = -1) -> void:
	life = p_life
	if p_max_px > 0:
		max_px = p_max_px
	var t0 := Time.get_ticks_usec()
	var data := life.world.data
	step = maxi(1, ceili(float(maxi(data.size.x, data.size.z)) / float(max_px)))
	img_size = Vector2i(ceili(float(data.size.x) / step), ceili(float(data.size.z) / step))
	biome_of_px.resize(img_size.x * img_size.y)
	biome_of_px.fill(-1)
	biome_names.clear()
	var pl: Dictionary = life.world.generated.get("plan", {})
	water_level_cells = int(pl["wl"]) if pl.has("wl") else int(life.world.cfg.get("water_level_cells", 0))
	if pl.has("biomes"):
		for b in pl["biomes"]:
			biome_names.append(str(b["name"]))
		for pz in img_size.y:
			for px in img_size.x:
				var c := sample_cell(px, pz)
				biome_of_px[px + img_size.x * pz] = int(LandscapeGenerator.column(pl, c.x, c.y)["biome"])
	image = Image.create(img_size.x, img_size.y, false, Image.FORMAT_RGB8)
	refresh_terrain()
	build_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	var longer := float(maxi(img_size.x, img_size.y))
	if _canvas != null:
		_canvas.custom_minimum_size = Vector2(display_px * img_size.x / longer, display_px * img_size.y / longer)
	refresh_info()


## Spalte (Zelle x/z), die ein Bildpunkt zeigt (Mitte des Bildpunkts).
func sample_cell(px: int, pz: int) -> Vector2i:
	var data := life.world.data
	return Vector2i(mini(px * step + step / 2, data.size.x - 1), mini(pz * step + step / 2, data.size.z - 1))


## Farbe eines Bildpunkts aus Biom, tatsächlicher Höhe und Wasser (wie MapPreview.render).
func pixel_color(px: int, pz: int) -> Color:
	var w := life.world
	var data := w.data
	var c := sample_cell(px, pz)
	var bi := biome_of_px[px + img_size.x * pz]
	var bn: String = biome_names[bi] if bi >= 0 and bi < biome_names.size() else "Wiese"
	var col: Color = MapPreview.BIOME_COLORS.get(bn, Color.MAGENTA)
	var top := data.column_top(c.x, c.y, w.palette.solid)
	col = MapPreview._shade(col, top - water_level_cells, data.size.y)
	var i := c.x + w.water.w * c.y
	if w.water.amount.size() > i and w.water.depth_m(i) >= 0.05:
		col = MapPreview.WATER_COLOR.darkened(clampf(w.water.depth_m(i) / 8.0, 0.0, 0.45))
	return col


## Höhe und Wasser neu lesen (Geländeänderungen, fließendes Wasser).
func refresh_terrain() -> void:
	if life == null or image == null:
		return
	for pz in img_size.y:
		for px in img_size.x:
			image.set_pixel(px, pz, pixel_color(px, pz))
	if _tex == null:
		_tex = ImageTexture.create_from_image(image)
	else:
		_tex.update(image)
	refresh_info()


func refresh_info() -> void:
	if _info == null or life == null:
		return
	_info.text = WorldInfo.player_text(life)
	_title.text = "Übersichtskarte (M) – %s" % (life.map.name if life.map != null else "Welt")
	_dev_label.text = ("ENTWICKLERANSICHT: geladene Speicher-Chunk-Spalten (türkis), Sichtbereich der Darstellung (Kreis), Zone je Wesen (grün A, orange B, rot C), Wissen des ausgewählten Wesens (weiß gesehen, violett mitgeteilt).\n" + WorldInfo.chunk_text(life)) if dev else ""
	_dev_label.visible = dev


## Weltposition (m) → Bildpunkt (Fließkomma, in Bildkoordinaten img_size).
func world_to_map(p: Vector3) -> Vector2:
	var cs := life.world.data.cell_size
	return Vector2(p.x / cs / step, p.z / cs / step)


## Bildpunkt → Weltposition auf der Geländeoberfläche (m).
func map_to_world(m: Vector2) -> Vector3:
	var data := life.world.data
	var cs := data.cell_size
	var x := clampf(m.x * step * cs, 0.0, data.size.x * cs - 0.001)
	var z := clampf(m.y * step * cs, 0.0, data.size.z * cs - 0.001)
	var top := data.column_top(floori(x / cs), floori(z / cs), life.world.palette.solid)
	return Vector3(x, top * cs, z)


func set_camera(pos: Vector3, dir: Vector3) -> void:
	camera_pos = pos
	camera_dir = dir
	has_camera = true


## Markierungen in Bildkoordinaten: {"kind", "pos": Vector2, "color", ...}. Spielmodus: Lebensbaum, Wesen
## (ausgewähltes hervorgehoben), Kamera. Entwicklermodus zusätzlich: "geladen" (Rechteck je geladener
## Speicher-Chunk-Spalte), "sicht" (Kreis Sichtbereich), Wesenfarbe nach Zone, "wissen" (Gebiete des
## ausgewählten Wesens).
func markers() -> Array:
	var out: Array = []
	if life == null:
		return out
	var ctx := life.ctx
	var cs := life.world.data.cell_size
	if dev:
		var st := life.world.streamer
		if st != null:
			var cc := life.world.data.column_chunk_count()
			var cd := life.world.data.chunk_dims
			for cz in cc.y:
				for cx in cc.x:
					if life.world.data.is_column_loaded(cx, cz):
						out.append({"kind": "geladen", "pos": Vector2(cx * cd.x, cz * cd.z) / step, "size": Vector2(cd.x, cd.z) / step, "color": LOADED_COLOR})
		var ex := ctx.exploration as ExplorationModule
		if ex != null and selected_id != 0 and ctx.creatures.has(selected_id):
			var gs := ex.area_m / cs / step
			var an := Vector2i(ceili(life.world.data.size.x * cs / ex.area_m), ceili(life.world.data.size.z * cs / ex.area_m))
			for az in an.y:
				for ax in an.x:
					var s := ex.status(selected_id, Vector2i(ax, az))
					if s == ExplorationModule.SEEN or s == ExplorationModule.TOLD:
						out.append({"kind": "wissen", "pos": Vector2(ax, az) * gs, "size": Vector2(gs, gs), "color": KNOWN_COLOR if s == ExplorationModule.SEEN else TOLD_COLOR})
		if has_camera and life.world.render_streamed:
			out.append({"kind": "sicht", "pos": world_to_map(camera_pos), "radius": float(life.world.render_p["render_radius_m"]) / cs / step, "color": Color(1, 1, 1, 0.6)})
	if life.tree_node != null:
		out.append({"kind": "baum", "pos": world_to_map(life.tree_node.position), "color": TREE_COLOR})
	var zm := ctx.zones as ZonesModule
	for id in ctx.creatures:
		var cr: Creature = ctx.creatures[id]
		if not cr.alive:
			continue
		var col := CREATURE_COLOR
		if dev and zm != null:
			col = ZONE_COLORS[ZonesModule.KEYS[zm.zone_of(id)]]
		if id == selected_id:
			col = SELECTED_COLOR
		out.append({"kind": "wesen", "id": id, "pos": world_to_map(cr.position), "color": col})
	if has_camera:
		out.append({"kind": "kamera", "pos": world_to_map(camera_pos), "dir": Vector2(camera_dir.x, camera_dir.z), "color": CAMERA_COLOR})
	return out


func _on_draw() -> void:
	if _tex == null:
		return
	var sz := _canvas.size
	_canvas.draw_texture_rect(_tex, Rect2(Vector2.ZERO, sz), false)
	var k := Vector2(sz.x / img_size.x, sz.y / img_size.y)
	for m in markers():
		var p: Vector2 = m["pos"] * k
		match str(m["kind"]):
			"geladen", "wissen":
				_canvas.draw_rect(Rect2(p, m["size"] * k), m["color"], true)
			"sicht":
				_canvas.draw_arc(p, float(m["radius"]) * k.x, 0.0, TAU, 48, m["color"], 1.0)
			"baum":
				_canvas.draw_circle(p, 5.0, m["color"])
			"wesen":
				_canvas.draw_circle(p, 3.0 if m["color"] != SELECTED_COLOR else 4.5, m["color"])
			"kamera":
				var d: Vector2 = m["dir"]
				if d.length() < 1e-6:
					d = Vector2(0, -1)
				d = d.normalized()
				var n := Vector2(-d.y, d.x)
				_canvas.draw_colored_polygon(PackedVector2Array([p + d * 9.0, p - d * 4.0 + n * 5.0, p - d * 4.0 - n * 5.0]), m["color"])


func _on_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or img_size.x == 0:
		return
	var sz := _canvas.size
	choose(Vector2(mb.position.x / sz.x * img_size.x, mb.position.y / sz.y * img_size.y))
	_canvas.accept_event()


## Klick (Bildkoordinaten) → Weltposition melden.
func choose(m: Vector2) -> Vector3:
	var p := map_to_world(m)
	point_chosen.emit(p)
	return p
