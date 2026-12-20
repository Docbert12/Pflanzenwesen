extends SceneTree
## Schnittbilder zu den Stabilitätsregeln (Alpha 1.4, AP5): baut auf einer Steinfläche Versuche auf (Türme aus
## Sand, Kies, Erde, Ton, Stein; Gänge unter Decken aus Erde, Ton, Stein, Sand; eine Holzstütze) und zeichnet je
## Versuchsreihe die Seitenansicht VOR und NACH dem Rechnen der Stabilität. Misst und zeichnet – stellt nichts ein.
## godot --headless --path . -s res://tools/stabilitaet_schnitt.gd -- [--scale=14] [--secs=6]
## Ausgabe: user://stabil_<reihe>_<vorher|nachher>.png und user://stabil.txt (Zähler, Farben)

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return def


func _tunnel(ta: WorldAccess, x0: int, z: int, h: int, width: int, wall: int, roof: int) -> void:
	ta.set_material(Vector3i(x0, h, z), wall, "bild")
	ta.set_material(Vector3i(x0 + width + 1, h, z), wall, "bild")
	for x in range(x0, x0 + width + 2):
		ta.set_material(Vector3i(x, h + 1, z), roof, "bild")


func _slice(life: LifeSimulation, z: int, x0: int, x1: int, y0: int, y1: int, sc: int, name: String, props: Dictionary) -> void:
	var ta := life.ctx.terrain
	var pal := life.world.palette
	var img := Image.create((x1 - x0) * sc, (y1 - y0) * sc, false, Image.FORMAT_RGB8)
	img.fill(Color("#E8F1F8"))
	for x in range(x0, x1):
		for y in range(y0, y1):
			var t := ta.type_at(Vector3i(x, y, z))
			if t != 0:
				img.fill_rect(Rect2i((x - x0) * sc, (y1 - 1 - y) * sc, sc, sc), pal.colors[t])
				img.fill_rect(Rect2i((x - x0) * sc, (y1 - 1 - y) * sc, sc, 1), pal.colors[t].darkened(0.25))
				img.fill_rect(Rect2i((x - x0) * sc, (y1 - 1 - y) * sc, 1, sc), pal.colors[t].darkened(0.25))
			elif props.has(Vector3i(x, y, z)):
				img.fill_rect(Rect2i((x - x0) * sc + sc / 2 - maxi(1, sc / 8), (y1 - 1 - y) * sc, maxi(2, sc / 4), sc), Color("#8A5A2B"))
	img.save_png("user://stabil_%s.png" % name)


func _run() -> void:
	var db := DefinitionDB.new()
	db.load_all()
	var sc := MindScenarios.new(db)
	var life := sc.env(4711, 1)
	var ctx := life.ctx
	var ta := ctx.terrain
	var st: StabilitySystem = ctx.earthworks.stability
	var pal := life.world.palette
	var px := int(_arg("scale", "14"))
	var soil := pal.id_of("soil")
	var sand := pal.id_of("sand")
	var clay := pal.id_of("clay")
	var stone := pal.id_of("stone")
	var gravel := pal.id_of("gravel")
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
	var cr: Creature = ctx.creatures[ctx.creatures.keys()[0]]
	cr.position = Vector3((ox + 29.5) * 0.5, float(top) * ta.cell_size(), (oz + 19.5) * 0.5)
	for i in 120:
		life.step(DT)
	var h := top
	var rows := {"tuerme": oz + 4, "erde": oz + 11, "material": oz + 14, "stuetze": oz + 17}
	# Türme: Sand (4), Kies (3), Erde, Ton, Stein (je 3)
	for y in range(h, h + 4):
		ta.set_material(Vector3i(ox + 4, y, rows["tuerme"]), sand, "bild")
	for y in range(h, h + 3):
		ta.set_material(Vector3i(ox + 12, y, rows["tuerme"]), gravel, "bild")
		ta.set_material(Vector3i(ox + 19, y, rows["tuerme"]), soil, "bild")
		ta.set_material(Vector3i(ox + 22, y, rows["tuerme"]), clay, "bild")
		ta.set_material(Vector3i(ox + 25, y, rows["tuerme"]), stone, "bild")
	# Decken aus Erde: 1, 2, 3 breit
	_tunnel(ta, ox + 1, rows["erde"], h, 1, soil, soil)
	_tunnel(ta, ox + 7, rows["erde"], h, 2, soil, soil)
	_tunnel(ta, ox + 14, rows["erde"], h, 3, soil, soil)
	_tunnel(ta, ox + 22, rows["erde"], h, 5, soil, soil)
	# Ton 3, Ton 5, Stein 3, Sand 2
	_tunnel(ta, ox + 0, rows["material"], h, 3, soil, clay)
	_tunnel(ta, ox + 6, rows["material"], h, 5, soil, clay)
	_tunnel(ta, ox + 14, rows["material"], h, 3, soil, stone)
	_tunnel(ta, ox + 20, rows["material"], h, 2, soil, sand)
	# Erde 3 breit mit Stütze unter der Mitte; daneben derselbe Gang ohne Stütze
	_tunnel(ta, ox + 4, rows["stuetze"], h, 3, soil, soil)
	_tunnel(ta, ox + 14, rows["stuetze"], h, 3, soil, soil)
	var rod: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.5, 0.04, 0.04), ctx.sim.thermal.ambient_temperature_k, cr.position, "bild", "Stab")
	var pr: Dictionary = st.add_prop(rod["piece"], Vector3i(ox + 6, h, rows["stuetze"]))
	for name in rows:
		_slice(life, rows[name], ox - 1, ox + 31, h - 1, h + 5, px, "%s_vorher" % name, st.props)
	var secs := float(_arg("secs", "6"))
	for i in int(secs * 60.0):
		life.step(DT)
	for name in rows:
		_slice(life, rows[name], ox - 1, ox + 31, h - 1, h + 5, px, "%s_nachher" % name, st.props)
	var lines: Array = []
	lines.append("gerutscht=%d eingestuerzt=%d offen=%d stuetze=%s sekunden=%s" % [st.totals["slumped"], st.totals["collapsed"], st.dirty.size(), str(pr["ok"]), str(secs)])
	for k in ["sand", "gravel", "soil", "clay", "stone"]:
		lines.append("farbe;%s;#%s" % [pal.display_name(pal.id_of(k)), pal.colors[pal.id_of(k)].to_html(false)])
	var f := FileAccess.open("user://stabil.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	print("\n".join(lines))
	sc.cleanup()
	quit(0)
