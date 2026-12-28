extends SceneTree
## Alpha 1.16: Bilder zu Schrift und Aufzeichnungen aus der Spielszene. GESTELLT für das Bild: Träger, Werkzeug, Tinte und Wesen sind hingelegt,
## die Aufzeichnungen aber mit dem Schreibsystem des Spiels geschrieben (Zeichen, Fläche, Lesbarkeit und Fenster sind echt).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_writing.gd -- <traeger.png> <fenster.png> [karte]

func _initialize() -> void:
	_run.call_deferred()


func _clean(lw: LivingWorld) -> void:
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	for l3 in lw.find_children("*", "Label3D", true, false):
		(l3 as Label3D).visible = false


func _view(lw: LivingWorld, target: Vector3, dist: float, yaw: float, pitch: float) -> void:
	var cam := lw.camera
	cam.target = target
	cam.distance = dist
	cam.yaw = yaw
	cam.pitch = pitch
	cam._apply()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": a[2] if a.size() > 2 else "lichtung", "start_population": 3}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture.json"
	root.add_child(lw)
	RenderingServer.render_loop_enabled = false
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	var ctx := lw.life.ctx
	var w: WritingSystem = ctx.writing
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	for id in ids:
		(ctx.creatures[id] as Creature).behavior_enabled = false
	# ebene Stelle suchen
	var nav := ctx.nav
	var c0 := nav.world_to_col((ctx.creatures[ids[0]] as Creature).position)
	var best := c0
	var bn := 1e9
	for z in range(maxi(6, c0.y - 30), mini(nav.d - 7, c0.y + 30)):
		for x in range(maxi(6, c0.x - 30), mini(nav.w - 7, c0.x + 30)):
			var g := nav.ground[x + nav.w * z]
			var bad := 0.0
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					bad += 10.0 * absf(float(nav.ground[x + dx + nav.w * (z + dz)] - g))
					if not nav.is_walkable(Vector2i(x + dx, z + dz)):
						bad += 20.0
			bad += 0.05 * Vector2(x - c0.x, z - c0.y).length()
			if bad < bn:
				bn = bad
				best = Vector2i(x, z)
	var o := Vector3((best.x + 0.5) * nav.cell, nav.ground[best.x + nav.w * best.y] * nav.cell, (best.y + 0.5) * nav.cell)
	print("STELLE ", best, " ", bn)
	var mk := func(mat: String, shape: String, dims: Vector3, off: Vector3, label: String) -> MaterialPiece:
		return ConstructionSystem.new_piece(ctx, mat, shape, dims, 293.15, o + off, "bild", label, true)["piece"]
	var cr: Creature = ctx.creatures[ids[0]]
	var cr2: Creature = ctx.creatures[ids[1]]
	ProceduralKnowledge.record_own(ctx, cr, "verbinden:lashing:wood+stone", true, ["wood", "stone"], 0, "Bild")
	var graver: MaterialPiece = mk.call("flint", "flake", Vector3(0.06, 0.008, 0.03), Vector3(0.3, 0, 0.5), "Stichel")
	graver.lithic = {"kind": "flake", "edges": [{"name": "links", "len_m": 0.05, "angle_deg": 30.0, "retouch": 0, "faces": []}], "tip_deg": 30.0}
	var pen: MaterialPiece = mk.call("wood", "rod", Vector3(0.18, 0.008, 0.008), Vector3(0.62, 0, 0.42), "Schreibrohr")
	var ink: MaterialPiece = mk.call("ink", "lump", Vector3(0.03, 0.02, 0.03), Vector3(0.7, 0, 0.3), "Tinte")
	ink.lithic = {"kind": "ink", "color": "schwarz", "adhesion": 0.9}
	var write := func(piece: MaterialPiece, tool: MaterialPiece, st: Dictionary) -> void:
		if cr.held_object_id != 0:
			ConstructionSystem.set_carrier(ctx, cr.held_object_id, 0)
		cr.held_object_id = tool.id
		ConstructionSystem.set_carrier(ctx, tool.id, cr.id)
		cr.position = piece.position + Vector3(0.3, 0, 0)
		var j := w.begin(cr, piece.id, st, {})
		var n := 0
		while j.get("ok", false) and n < 6000:
			var r := w.write_step(cr, j, 1.0)
			n += 1
			if not r["ok"] or r.get("done", false):
				if not r["ok"]:
					print("ABBRUCH ", piece.label, " ", r["message"])
				break
		if not j.get("ok", false):
			print("NICHT BEGONNEN ", piece.label, " ", j.get("message", ""))
	var board: MaterialPiece = mk.call("wood", "block", Vector3(0.4, 0.02, 0.22), Vector3(0.0, 0, 0.0), "Holztafel")
	write.call(board, graver, {"type": "verfahren", "key": "verbinden:lashing:wood+stone", "result": "gut"})
	write.call(board, graver, {"type": "ort", "what": "nahrung:P007", "pos": [6.0, 6.0]})
	for n1 in [7, 12, 23]:
		write.call(board, graver, {"type": "zahl", "what": "stoff:wood", "n": n1})
	write.call(board, graver, {"type": "verfahren", "key": "abschlagen:stone>flint", "result": "gut"})
	write.call(board, graver, {"type": "verfahren", "key": "anspitzen:flint>wood", "result": "gut"})
	write.call(board, graver, {"type": "warnung", "what": "wasser", "pos": [14.0, 4.0]})
	var clay: MaterialPiece = mk.call("clay", "block", Vector3(0.16, 0.025, 0.12), Vector3(0.38, 0, 0.0), "Tontafel")
	clay.lithic["water"] = 0.25
	clay.lithic["kind"] = "clay"
	write.call(clay, pen, {"type": "zahl", "what": "stoff:wood", "n": 23})
	write.call(clay, pen, {"type": "ort", "what": "stoff:clay", "pos": [8.0, 4.0]})
	var slab: MaterialPiece = mk.call("limestone", "block", Vector3(0.36, 0.05, 0.24), Vector3(0.0, 0, 0.32), "Kalksteinplatte")
	write.call(slab, graver, {"type": "kalender", "pattern": "vollmond", "days": 8})
	write.call(slab, graver, {"type": "warnung", "what": "wasser", "pos": [4.0, 4.0]})
	write.call(slab, graver, {"type": "mass", "what": "stoff:wood", "n": 6, "unit": "stab"})
	write.call(slab, graver, {"type": "zahl", "what": "stoff:stone", "n": 34})
	write.call(slab, graver, {"type": "ort", "what": "stoff:clay", "pos": [8.0, 10.0]})
	var sheet: MaterialPiece = mk.call("paper", "mat", Vector3(0.28, 0.2, 0.0002), Vector3(0.66, 0, 0.0), "Blatt")
	sheet.lithic = {"kind": "paper", "gsm": 100.0, "wet": 0.05, "quality": 0.7, "press": 1.0}
	write.call(sheet, pen, {"type": "verfahren", "key": "verbinden:lashing:wood+stone", "result": "gut"})
	write.call(sheet, pen, {"type": "zahl", "what": "stoff:stone", "n": 12})
	write.call(sheet, pen, {"type": "ort", "what": "nahrung:P007", "pos": [12.0, 8.0]})
	for q1 in 4:
		write.call(sheet, pen, {"type": "verfahren", "key": ["abschlagen:stone>flint", "anspitzen:flint>wood", "schlagen:stone:Brocken>flint", "flechten:korb"][q1], "result": "gut" if q1 != 2 else "schlecht"})
		write.call(sheet, pen, {"type": "ort", "what": ["stoff:clay", "stoff:flint", "wasser", "nahrung:P007"][q1], "pos": [6.0 + 4.0 * q1, 8.0]})
		write.call(sheet, pen, {"type": "zahl", "what": "stoff:stone", "n": 11 + 9 * q1})
	# Buch aus drei Tafeln
	var pages: Array = []
	for i in 3:
		var pg: MaterialPiece = mk.call("wood", "block", Vector3(0.2, 0.008, 0.14), Vector3(0.38, 0.0, 0.3), "Seite")
		write.call(pg, graver, {"type": "zahl", "what": "stoff:wood", "n": 5 + i})
		write.call(pg, graver, {"type": "ort", "what": "stoff:flint", "pos": [6.0, 4.0 + 2.0 * i]})
		pg.lithic["holes"] = 1
		pages.append(pg.id)
	var cord: MaterialPiece = mk.call("plant_fiber", "cord", Vector3(0.6, 0.004, 0.004), Vector3(0.38, 0, 0.3), "Schnur")
	cord.lithic = {"kind": "cord", "length_m": 0.6, "break_n": 80.0}
	cr.position = o + Vector3(0.5, 0, 0.5)
	var bk := w.bind_book(cr, pages, cord.id)
	print("BUCH ", bk.get("message", bk))
	# zerbrochene Tafel: beschädigte Aufzeichnung
	var old: MaterialPiece = mk.call("earthenware", "block", Vector3(0.18, 0.02, 0.13), Vector3(0.68, 0, 0.32), "alte Scherbe")
	write.call(old, graver, {"type": "ort", "what": "nahrung:P007", "pos": [6.0, 6.0]})
	write.call(old, graver, {"type": "zahl", "what": "stoff:clay", "n": 9})
	var od := w.docs.doc_on(old.id)
	if not od.is_empty():
		w.docs._hurt(od, 0, 0.8, 0.02, 0.09)
	for d in w.docs.open_docs():
		print("AUFZEICHNUNG ", d["id"], " ", d["kind"], " lesbar ", snappedf(w.docs.legibility(d), 0.01), " Abschnitte ", (d["sections"] as Array).size())
	# das zweite Wesen lernt einen Teil der Zeichen
	var sys := int((w.docs.doc_on(board.id) as Dictionary)["sys"])
	var k := 0
	for sid in w.symbols.systems[sys]["signs"]:
		if k % 2 == 0:
			LiteracySystem.learn(ctx, cr2, sys, int(sid), 1.0, "Lehrer", cr.id)
		k += 1
	ConstructionSystem.set_carrier(ctx, cr.held_object_id, 0)
	cr.held_object_id = graver.id
	ConstructionSystem.set_carrier(ctx, graver.id, cr.id)
	cr.position = o + Vector3(-0.62, 0, 0.1)
	cr.heading = PI * 0.5
	cr2.position = o + Vector3(1.42, 0, 0.2)
	cr2.heading = -PI * 0.5
	(ctx.creatures[ids[2]] as Creature).position = o + Vector3(0.4, 0, -1.15)
	for id4 in ids.slice(3):
		if (ctx.creatures[id4] as Creature).position.distance_to(o) < 4.0:
			(ctx.creatures[id4] as Creature).position = o + Vector3(3.0 + 0.4 * (int(id4) % 5), 0, -4.0)
	pen.position = o + Vector3(0.6, 0, 0.22)
	ink.position = o + Vector3(0.78, 0, 0.17)
	ctx.rebuild_spatial_hash()
	lw.selected_id = cr2.id
	_view(lw, o + Vector3(0.36, 0.02, 0.15), 0.86, 0.0, -1.2)
	RenderingServer.render_loop_enabled = false
	for i in 30:
		lw._process(0.05)
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	_clean(lw)
	for i in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(a[0])
	for pid in [clay.id, old.id]:
		var nd: Node3D = lw.piece_nodes.get(pid, null)
		print("MODELL ", pid, " ", nd != null and nd.has_node("Schrift"), " ", nd.position if nd != null else "", " ", w.docs.doc_on(pid).get("id", 0), " ", w.docs.doc_on(pid).get("carriers", []))
	# Fenster
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = true
	lw._doc_panel.compare_id = cr.id
	lw.toggle_documents()
	lw._doc_panel.compare_id = cr.id
	lw._doc_panel.refresh(true)
	_view(lw, o + Vector3(0.5, 0.05, 0.14), 1.9, 0.0, -0.8)
	RenderingServer.render_loop_enabled = false
	for i in 30:
		lw._process(0.05)
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(a[1])
	print("FERTIG")
	quit()
