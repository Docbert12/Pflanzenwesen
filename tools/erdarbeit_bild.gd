extends SceneTree
## Seitenansichten zu Alpha 1.4, AP8 (autonome Erdarbeiten): (1) ein Wesen, eingeschlossen in einer Grube von
## 3 Blöcken, gräbt sich selbst eine Treppe hinaus; (2) ein Wesen gräbt eine flache Grube und stampft daraus einen
## Erdwall. Läuft wie im Spiel (Entscheider bzw. Option „Erdwall“), Karte „Lichtung“ mit eingeschaltetem
## terrain_work. Misst und zeichnet – stellt nichts ein.
## godot --headless --path . -s res://tools/erdarbeit_bild.gd -- [--scale=18]
## Ausgabe: user://erd_{treppe,wall}_{vorher,nachher}.png, user://erd.txt

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % name):
			return str(a).substr(name.length() + 3)
	return def


## Seitenansicht entlang einer Linie: Spalten from + d·k (k = 0..n−1), Höhen y0..y1. Wesen als Figur.
func _slice(life: LifeSimulation, from: Vector2i, d: Vector2i, n: int, y0: int, y1: int, sc: int, name: String, crs: Array) -> void:
	var ta := life.ctx.terrain
	var pal := life.world.palette
	var cs := ta.cell_size()
	var img := Image.create(n * sc, (y1 - y0) * sc, false, Image.FORMAT_RGB8)
	img.fill(Color("#E8F1F8"))
	for k in n:
		var c: Vector2i = from + d * k
		for y in range(y0, y1):
			var t := ta.type_at(Vector3i(c.x, y, c.y))
			if t != 0:
				var col: Color = pal.colors[t]
				img.fill_rect(Rect2i(k * sc, (y1 - 1 - y) * sc, sc, sc), col)
				img.fill_rect(Rect2i(k * sc, (y1 - 1 - y) * sc, sc, 1), col.darkened(0.25))
				img.fill_rect(Rect2i(k * sc, (y1 - 1 - y) * sc, 1, sc), col.darkened(0.25))
	for cr in crs:
		var cc := ta.world_to_cell(cr.position)
		for k in n:
			var c: Vector2i = from + d * k
			if c.x == cc.x and c.y == cc.z:
				var fy: float = float(y1) - cr.position.y / cs
				var top := int((fy - 1.9) * sc)
				img.fill_rect(Rect2i(k * sc + sc / 4, top, sc / 2, int(1.9 * sc)), Color("#3F8A3A"))
				img.fill_rect(Rect2i(k * sc + sc / 4 - 1, top - sc / 3, sc / 2 + 2, sc / 3), Color("#6FBF5A"))
	img.save_png("user://erd_%s.png" % name)


func _run() -> void:
	var db := DefinitionDB.new()
	db.load_all()
	var sc := MindScenarios.new(db)
	var life := sc.env(4711, 2)
	var ctx := life.ctx
	var ta := ctx.terrain
	var ws: WorkSystem = ctx.work
	var cs := ta.cell_size()
	var px := int(_arg("scale", "18"))
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var a: Creature = ctx.creatures[ids[0]]
	var b: Creature = ctx.creatures[ids[1]]
	b.behavior_enabled = false
	sc.set_hunger(a, 0.6)
	sc.set_hunger(b, 0.0)
	sc.run(life, 1.0)
	# Erdblock wie in tests/test_terrain.gd (_soil_block)
	var ox := 3
	var oz := 3
	var top := 0
	for z in range(oz, oz + 16):
		for x in range(ox, ox + 24):
			top = maxi(top, ta.surface_height(x, z))
	var soil := life.world.palette.id_of("soil")
	var stone := life.world.palette.id_of("stone")
	for z in range(oz, oz + 16):
		for x in range(ox, ox + 24):
			for y in range(ta.surface_height(x, z), top - 4):
				ta.set_material(Vector3i(x, y, z), stone, "bild")
			for y in range(top - 4, top + 4):
				ta.set_material(Vector3i(x, y, z), soil, "bild")
	var h := top + 4
	var gx := ox + 8
	var gz := oz + 8
	for z in range(gz - 1, gz + 2):
		for x in range(gx - 1, gx + 2):
			for y in [h - 1, h - 2, h - 3]:
				ta.set_material(Vector3i(x, y, z), 0, "bild")
	a.position = Vector3((gx + 0.5) * cs, float(h - 3) * cs, (gz + 0.5) * cs)
	b.position = Vector3((ox + 20.5) * cs, float(h) * cs, (oz + 2.5) * cs)
	ctx.rebuild_spatial_hash()
	life.map.terrain_work = true
	a.behavior_enabled = true
	var r: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.6, 0.035, 0.035), ctx.sim.thermal.ambient_temperature_k, a.position + Vector3(0.2, 0, 0.1), "bild", "Grabstock")
	ProceduralKnowledge.see_object(ctx, a, (r["piece"] as MaterialPiece).id, 0.3)
	var snap := {"a": a.position}
	var t0 := ctx.now()
	var done0 := int(ws.stats["autonomous_completed"])
	var started0 := int(ws.stats["autonomous_started"])
	# Seitenansicht vorher: Richtung erst nach dem Plan bekannt – Ansicht in allen vier Richtungen vorbereiten
	var views := {}
	for d in DigPlanner.DIRS:
		views[d] = true
	for d in views:
		_slice(life, Vector2i(gx, gz) - d * 3, d, 11, h - 5, h + 3, px, "treppe_vorher_%d_%d" % [d.x + 1, d.y + 1], [a])
	var i := 0
	while i < int(600.0 / DT):
		life.step(DT)
		i += 1
		if int(ws.stats["autonomous_completed"]) > done0 or (int(ws.stats["autonomous_started"]) > started0 and ws.active(a) == null):
			break
	var secs := ctx.now() - t0
	var ch: WorkChain = ws.of_creature(a.id)[0] if not ws.of_creature(a.id).is_empty() else null
	var dirv := Vector2i(1, 0)
	var cells := 0
	if ch != null:
		for st in ch.steps:
			if str(st.get("op", "")) == "dig":
				cells += 1
				var cc := Vector2i(int(st["cell"][0]), int(st["cell"][2]))
				var sp := Vector2i(int(st["stand"][0]), int(st["stand"][1]))
				if cc != sp:
					dirv = Vector2i(signi(cc.x - sp.x), signi(cc.y - sp.y))
	_slice(life, Vector2i(gx, gz) - dirv * 3, dirv, 11, h - 5, h + 3, px, "treppe_nachher", [a])
	DirAccess.rename_absolute(ProjectSettings.globalize_path("user://erd_treppe_vorher_%d_%d.png" % [dirv.x + 1, dirv.y + 1]), ProjectSettings.globalize_path("user://erd_treppe_vorher.png"))
	# Erdwall
	if a.held_object_id != 0:
		ToolUseSystem.release_at(ctx, a, a.position + Vector3(0.3, 0, 0), "bild")
	a.behavior_enabled = false
	sc.set_hunger(a, 0.0)
	ws.last_end_t.erase(a.id)
	var wx := ox + 18
	var wz := oz + 12
	a.position = Vector3((wx + 0.5) * cs, float(h) * cs, (wz + 0.5) * cs)
	a.heading = 0.0
	ctx.rebuild_spatial_hash()
	a.personality.values["beharrlichkeit"] = 0.9
	var r2: Dictionary = ConstructionSystem.new_piece(ctx, "wood", "rod", Vector3(0.6, 0.035, 0.035), ctx.sim.thermal.ambient_temperature_k, a.position + Vector3(0.15, 0, -0.1), "bild", "Grabstock")
	ProceduralKnowledge.see_object(ctx, a, (r2["piece"] as MaterialPiece).id, 0.2)
	var need := {}
	for n in ws.needs(a, ctx):
		if str(n["goal"]) == "erdwall":
			need = n
	var wall_dir := Vector2i(0, 1)
	var wr := ws.execute_option(a, {"id": "work:start", "need": need}, ctx)
	var wch := ws.active(a)
	if wch != null:
		for st in wch.steps:
			if str(st.get("op", "")) == "compact":
				var wc := Vector2i(int(st["cell"][0]), int(st["cell"][2]))
				var sp2 := Vector2i(int(st["stand"][0]), int(st["stand"][1]))
				wall_dir = wc - sp2
				break
	var cc0 := Vector2i(wx, wz)
	_slice(life, cc0 - wall_dir * 2, wall_dir, 7, h - 3, h + 4, px, "wall_vorher", [a])
	var t1 := ctx.now()
	var j := 0
	while wch != null and ws.active(a) != null and j < int(900.0 / DT):
		life.step(DT)
		j += 1
	var wsecs := ctx.now() - t1
	_slice(life, cc0 - wall_dir * 2, wall_dir, 7, h - 3, h + 4, px, "wall_nachher", [a])
	var lines: Array = []
	lines.append("treppe_zellen=%d treppe_s=%.0f treppe_status=%s wall_status=%s wall_s=%.0f" % [cells, secs, ch.status if ch != null else "-", wch.status if wch != null else "-", wsecs])
	var f := FileAccess.open("user://erd.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	print("\n".join(lines))
	sc.cleanup()
	quit(0)
