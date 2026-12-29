extends SceneTree
## Alpha 1.17: Bilder der Inselwelt. GESTELLT für das Bild: drei Inseln werden begonnen, ein Floß mit zwei Wesen steht schon am Kartenrand; Weltkarte,
## Inseln, Überfahrt und Fenster kommen aus dem Spiel.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_world.gd -- <fenster.png> <menü.png> [klein]

func _initialize() -> void:
	_run.call_deferred()


func _wipe(path: String) -> void:
	if not path.begins_with("user://saves/_bild_welten"):
		return
	var da := DirAccess.open(path)
	if da == null:
		return
	for f in da.get_files():
		da.remove(f)
	for d in da.get_directories():
		_wipe(path + "/" + d)
		da.remove(d)


func _shot(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
	print("BILD ", path)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var small := a.size() > 2 and str(a[2]) == "klein"
	root.size = Vector2i(1600, 900)
	WorldStore.root = "user://saves/_bild_welten"
	_wipe(WorldStore.root)
	WorldSession.use_process = false
	LivingWorld.ai_service_override = AIService.disabled()
	var idx := WorldStore.create("Meine Inselwelt", 4711, small)
	var db := DefinitionDB.new()
	db.load_all()
	# zwei weitere Inseln begonnen: die nächste Nachbarin und eine im Süden
	var m := WorldStore.map_of(idx)
	var near := int(m.neighbours(1)[0]["nr"])
	var far := 0
	for e in m.islands:
		if float(e["lat"]) < -20.0 and far == 0:
			far = int(e["nr"])
	for n in [near, far]:
		var e := FarRunner.make_env(db)
		Archipelago.begin_island(e["life"], idx, n, 0.0, -1)
		for i in 40:
			(e["life"] as LifeSimulation).step(0.25)
		Archipelago.save_island(e["life"])
		FarRunner.free_env(e)
		(idx["islands"] as Dictionary)[str(n)] = {"started_t": 0.0, "by": "spieler"}
	WorldStore.save_index(idx)
	LivingWorld.pending = {"mode": "welt", "slug": str(idx["slug"]), "nr": 1, "start_population": 5}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	root.add_child(lw)
	RenderingServer.render_loop_enabled = false
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	var life := lw.life
	var ctx := life.ctx
	var ar: Archipelago = ctx.archipelago
	# ein Floß mit zwei Wesen am Kartenrand vor der Nachbarinsel
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var p: Vector3 = ar.edge_point(ar.dir_to(near), 0.4)
	var c1: Creature = ctx.creatures[ids[0]]
	var c2: Creature = ctx.creatures[ids[1]]
	var t := TestArchipelago.new()
	t.db = life.db
	var boat := t._boat_at_edge(life, near, [c1, c2])
	t._paddles(life, [c1, c2])
	ctx.boats.boats[boat]["load"] = [t._food(life, 6.0, p).id]
	print("FLOSS ", boat, " ", ar.depart(boat, near, "erkunden")["message"])
	lw.world_session.save()
	life.sim.clock.sim_time_s += 420.0
	lw.toggle_world()
	lw._world_panel.selected = near
	lw._world_panel.refresh(true)
	await _shot(str(a[0]))
	print(WorldPanel.world_text(lw.world_session, near).left(900))
	lw.world_session = null
	lw.queue_free()
	await process_frame
	paused = false
	if a.size() > 1:
		var menu: Control = load("res://scenes/main.tscn").instantiate()
		root.add_child(menu)
		for i in 4:
			await process_frame
		(menu as Node).call("open_world_dialog")
		var dlg: WorldDialog = menu.world_dialog
		dlg.world_select.selected = 0
		dlg._refresh()
		await _shot(str(a[1]))
	_wipe(WorldStore.root)
	quit(0)
