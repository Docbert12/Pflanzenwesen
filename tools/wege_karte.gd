extends SceneTree
## Draufsicht zu Alpha 1.4, AP7 (Navigation): Versuchsfläche aus Stein mit einer Grube (3 Blöcke tief) und einer
## Treppe aus zwei Stufen, einer Wand (3 Blöcke hoch) mit einer schmalen (1 Spalte) und einer breiten Lücke
## (2 Spalten) und einem Tunnel. Zeichnet Standhöhen und die Wege, die die Wegsuche für „mittel“ und „groß“ findet.
## Misst und zeichnet – stellt nichts ein.
## godot --headless --path . -s res://tools/wege_karte.gd -- [--scale=16]
## Ausgabe: user://wege_offen.png, user://wege_tunnel.png, user://wege.txt

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return def


func _draw(nav: NavigationService, x0: int, z0: int, w: int, d: int, h: int, sc: int, paths: Array, name: String, tunnel: Vector2i) -> void:
	var img := Image.create(w * sc, d * sc, false, Image.FORMAT_RGB8)
	for z in d:
		for x in w:
			var g := nav.ground[(x0 + x) + nav.w * (z0 + z)]
			var col := Color("#B9B4A8")
			if g > h:
				col = Color("#5B5750").darkened(clampf(float(g - h - 1) * 0.15, 0.0, 0.5))
			elif g < h:
				col = Color("#D9D3C4").lerp(Color("#3E6B8A"), clampf(float(h - g) / 3.0, 0.0, 1.0))
			img.fill_rect(Rect2i(x * sc, z * sc, sc, sc), col)
			img.fill_rect(Rect2i(x * sc, z * sc, sc, 1), col.darkened(0.12))
			img.fill_rect(Rect2i(x * sc, z * sc, 1, sc), col.darkened(0.12))
			if Vector2i(x0 + x, z0 + z) == tunnel:
				for k in sc:
					if k % 4 < 2:
						img.fill_rect(Rect2i(x * sc + k, z * sc + sc / 2 - 1, 1, 3), Color("#E8E2D0"))
	for pe in paths:
		var path: Array = pe["path"]
		var col: Color = pe["color"]
		var wc: int = pe["width"]
		for c in path:
			var lx: int = c.x - x0
			var lz: int = c.y - z0
			if lx < 0 or lz < 0 or lx >= w or lz >= d:
				continue
			var cx := lx * sc + (wc * sc) / 2
			var cz := lz * sc + (wc * sc) / 2
			var r := maxi(2, sc / 5) if wc == 1 else maxi(3, sc / 3)
			img.fill_rect(Rect2i(cx - r, cz - r, 2 * r, 2 * r), col)
	img.save_png("user://wege_%s.png" % name)


func _run() -> void:
	var db := DefinitionDB.new()
	db.load_all()
	var sc := MindScenarios.new(db)
	var life := sc.env(4711, 1)
	var ctx := life.ctx
	var ta := ctx.terrain
	var nav := ctx.nav
	var stone := life.world.palette.id_of("stone")
	var px := int(_arg("scale", "16"))
	var ox := 3
	var oz := 3
	var top := 0
	for z in range(oz, oz + 20):
		for x in range(ox, ox + 30):
			top = maxi(top, ta.surface_height(x, z))
	for z in range(oz, oz + 20):
		for x in range(ox, ox + 30):
			for y in range(ta.surface_height(x, z), top):
				ta.set_material(Vector3i(x, y, z), stone, "bild")
	var h := top
	# Grube 3 × 3, 3 tief, Treppe aus zwei Stufen
	var gx := ox + 5
	var gz := oz + 4
	for z in range(gz - 1, gz + 2):
		for x in range(gx - 1, gx + 2):
			for y in [h - 1, h - 2, h - 3]:
				ta.set_material(Vector3i(x, y, z), 0, "bild")
	var no_stairs := nav.find_path(Vector2i(gx, gz), Vector2i(gx + 3, gz + 1))
	ta.set_material(Vector3i(gx, h - 3, gz + 1), stone, "bild")
	ta.set_material(Vector3i(gx + 1, h - 3, gz + 1), stone, "bild")
	ta.set_material(Vector3i(gx + 1, h - 2, gz + 1), stone, "bild")
	var stairs := nav.find_path(Vector2i(gx, gz), Vector2i(gx + 3, gz + 1))
	# Wand mit zwei Lücken quer über die Karte
	var wz := oz + 13
	var g1 := ox + 8
	var g2 := ox + 22
	for x in range(0, nav.w):
		if x == g1 or x == g2 or x == g2 + 1:
			continue
		for y in range(ta.surface_height(x, wz), h + 3):
			ta.set_material(Vector3i(x, y, wz), stone, "bild")
	var s_from := Vector2i(g1, wz + 4)
	var s_to := Vector2i(g1, wz - 3)
	var pm := nav.find_path(s_from, s_to, 0.0, "mittel")
	var pg := nav.find_path(s_from, s_to, 0.0, "groß")
	var yellow := Color("#E8C547")
	var red := Color("#C0392B")
	var green := Color("#3FA34D")
	var paths := [{"path": stairs.get("path", []), "color": green, "width": 1}, {"path": pg.get("path", []), "color": red, "width": 2}, {"path": pm.get("path", []), "color": yellow, "width": 1}]
	_draw(nav, ox - 1, oz - 1, 32, 22, h, px, paths, "offen", Vector2i(-1, -1))
	ta.set_material(Vector3i(g1, h + 2, wz), stone, "bild")
	var pm2 := nav.find_path(s_from, s_to, 0.0, "mittel")
	_draw(nav, ox - 1, oz - 1, 32, 22, h, px, [{"path": pm2.get("path", []), "color": yellow, "width": 1}], "tunnel", Vector2i(g1, wz))
	var lines: Array = []
	lines.append("ohne_treppe=%s mit_treppe=%d mittel=%d gross=%d mittel_tunnel=%d flaeche=%d" % [str(no_stairs["code"]), (stairs.get("path", []) as Array).size(), (pm.get("path", []) as Array).size(),
		(pg.get("path", []) as Array).size(), (pm2.get("path", []) as Array).size(), h])
	var f := FileAccess.open("user://wege.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	print("\n".join(lines))
	sc.cleanup()
	quit(0)
