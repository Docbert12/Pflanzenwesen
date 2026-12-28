class_name SignTexture
extends RefCounted
## Alpha 1.16 (Prompt 11 §10): Zeichen sichtbar machen – eine Textur je beschriebener Fläche statt Geometrie je Zeichen. Gezeichnet
## werden genau die Zeichen der Aufzeichnung an ihren Plätzen; Unleserliches ist blass oder fehlt. Sichtbarer Zustand = Lesbarkeit.
## Eine Form ist ein Strichmuster (12 mögliche Striche zwischen den Punkten eines 3 × 3-Rasters, SymbolSystem).

const STROKES := [[1, 0, 1, 2], [0, 1, 2, 1], [0, 0, 2, 2], [2, 0, 0, 2], [0, 0, 0, 2], [2, 0, 2, 2], [0, 0, 2, 0], [0, 2, 2, 2], [1, 0, 0, 1], [1, 0, 2, 1], [0, 1, 1, 2], [2, 1, 1, 2]]
const CELL_PX := 14


## Striche einer Form in einem Quadrat der Kantenlänge s um (x, y): [[Vector2, Vector2], …].
static func lines(form: int, x: float, y: float, s: float) -> Array:
	var out: Array = []
	var pad := s * 0.18
	var g := (s - 2.0 * pad) * 0.5
	for i in STROKES.size():
		if form & (1 << i):
			var k: Array = STROKES[i]
			out.append([Vector2(x + pad + float(k[0]) * g, y + pad + float(k[1]) * g), Vector2(x + pad + float(k[2]) * g, y + pad + float(k[3]) * g)])
	return out


## Bild der beschriebenen Fläche eines Trägers: Spalten entlang der Länge, je Spalte von oben nach unten. aspect = Breite ÷ Höhe.
static func image(ctx: LifeContext, doc: Dictionary, carrier: int, aspect: float, ink: Color) -> Image:
	var cap := maxi(1, int(doc["carriers"][carrier]["cap"]))
	var rows := maxi(1, int(round(sqrt(float(cap) / maxf(0.1, aspect)))))
	var cols := maxi(1, int(ceil(float(cap) / float(rows))))
	var img := Image.create(cols * CELL_PX, rows * CELL_PX, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for s in doc["sections"]:
		if int(s["carrier"]) != carrier:
			continue
		for i in (s["tokens"] as Array).size():
			var sid := int(s["tokens"][i])
			var leg := float(s["legible"][i])
			if sid == 0 or leg <= 0.05:
				continue
			var place := int(s["at"]) + i
			var form := int(ctx.writing.symbols.sign_of(int(doc["sys"]), sid).get("form", 0))
			var c := ink
			c.a = clampf(leg, 0.0, 1.0)
			for l in lines(form, float(place / rows) * CELL_PX, float(place % rows) * CELL_PX, CELL_PX):
				_line(img, l[0], l[1], c)
	return img


static func _line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var n := maxi(1, int(ceil(a.distance_to(b) * 1.5)))
	for i in n + 1:
		var p := a.lerp(b, float(i) / float(n))
		for dx in 2:
			var q := Vector2i(int(p.x) + dx, int(p.y))
			if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
				img.set_pixel(q.x, q.y, c)


## Farbe der Zeichen: Tinte schwarz; Rillen und Eindrücke dunkel auf hellem, hell (frischer Bruch, frisches Holz) auf dunklem Stoff.
static func ink_color(mp: MaterialPiece, method: String, materials: MaterialRegistry = null) -> Color:
	if method == "tinte":
		return Color(0.12, 0.08, 0.07)
	var c := MaterialVisuals.color(materials, mp.material_id) if materials != null else Color(0.6, 0.5, 0.4)
	return c.lerp(Color(1.0, 0.95, 0.82), 0.72) if c.get_luminance() < 0.33 else c.darkened(0.78)


## Beschriftung an das Modell eines Gegenstands hängen (Stück oder Verbund). Nichts, wenn nichts darauf steht.
static func attach(n: Node3D, ctx: LifeContext, object_id: int) -> void:
	if ctx.writing == null or ctx.writing.docs.docs.is_empty():
		return
	var doc: Dictionary = ctx.writing.docs.doc_on(object_id)
	if doc.is_empty() or (doc["sections"] as Array).is_empty():
		return
	var carrier := -1
	var a: Assembly = ctx.assemblies.get(object_id, null)
	for k in (doc["carriers"] as Array).size():
		var pid := int(doc["carriers"][k]["piece"])
		if pid == object_id or a != null and pid in a.part_ids:
			carrier = k
			break
	if carrier < 0:
		return
	var mp: MaterialPiece = ctx.material_pieces.get(int(doc["carriers"][carrier]["piece"]), null)
	if mp == null:
		return
	var box := _bounds(n)
	if box.size.x <= 0.0 or box.size.z <= 0.0:
		return
	var flat := mp.shape in ObjectGenerator.FLAT_SHAPES
	var w := minf(box.size.x, mp.dims_m.x) * 0.92            # die beschriebene Seite, nicht der ganze Verbund (Buch mit Schnur)
	var h := minf(box.size.z, mp.dims_m.y if flat else mp.dims_m.z) * 0.92
	var tex := ImageTexture.create_from_image(image(ctx, doc, carrier, w / h, ink_color(mp, str(doc["carriers"][carrier]["method"]), ctx.sim.materials)))
	var mi := MeshInstance3D.new()
	mi.name = "Schrift"
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, h)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.roughness = 1.0
	mi.material_override = m
	mi.position = Vector3(box.get_center().x, box.end.y + 0.0015, box.get_center().z)
	n.add_child(mi)


static func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != n:
			if p is Node3D:
				t = (p as Node3D).transform * t
			p = p.get_parent()
		var b := t * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	if first and n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out = (n as MeshInstance3D).mesh.get_aabb()
	return out
