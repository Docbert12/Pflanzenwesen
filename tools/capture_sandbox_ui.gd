extends SceneTree
## Entwicklerwerkzeug (Alpha 1.5, AP11): Bildschirmfoto des Sandbox-Modus auf der „Lichtung im Jahreslauf“ – Göttermenü
## mit eingeschaltetem Schalter, Statuszeile „SANDBOX“, Ökosystem-Übersicht mit der Sandbox-Zeile und den ergänzten Pflanzen.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_sandbox_ui.gd -- [tag=6.4]
## Ausgabe: user://screenshot_sandbox.png

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var day := float(a[0]) if a.size() > 0 else 6.4
	root.size = Vector2i(1600, 900)
	LivingWorld.pending = {"mode": "new", "map": "lichtung_jahreslauf"}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture_sandbox.json"
	root.add_child(lw)
	for i in 30:
		await physics_frame
	var life := lw.life
	var ctx := life.ctx
	for id in ctx.creatures:
		ctx.creatures[id].behavior_enabled = false
	var t_end := day * ctx.day_night.day_length_s
	while ctx.now() < t_end:
		life.step(2.0)
	var pm: PlantsModule = life.modules.get_module("ecology.plants")
	var e := pm.eco
	# freie Stelle nahe der Kartenmitte
	var occ := e._occupancy()
	var mid := Vector3(e.map_w_m * 0.5, 0, e.map_d_m * 0.5)
	var best := Vector3.ZERO
	var bd := INF
	for c in e.gw * e.gh:
		var p := Vector3((float(c % e.gw) + 0.5) * e.grid_m, 0.0, (float(c / e.gw) + 0.5) * e.grid_m)
		if e.land_of(c) >= 0.99 and e._free_area(c, occ) >= 3.0 and p.distance_to(mid) < bd:
			bd = p.distance_to(mid)
			best = p
	lw.toggle_god_menu()
	pm.set_sandbox(true)
	var gi := ctx.interventions
	for cmd in [{"kind": "eco_plant", "species": "P018", "position": best + Vector3(-0.5, 0, -0.4)},
			{"kind": "eco_plant", "species": "P007", "position": best + Vector3(0.5, 0, 0.4)},
			{"kind": "eco_seed", "species": "P012", "position": best, "amount_kg": 0.01},
			{"kind": "eco_litter", "position": best, "amount_kg": 1.0}]:
		print(gi.execute(cmd)["message"])
	var cs := ctx.terrain.cell_size()
	var y := float(ctx.terrain.surface_height(int(best.x / cs), int(best.z / cs))) * cs
	lw.camera.target = Vector3(best.x, y + 0.2, best.z)
	lw.camera.distance = 5.0
	lw.camera.pitch = -0.55
	lw.camera.yaw = 0.7
	lw.camera._apply()
	lw._god.set_kind("eco_plant")
	lw._god._target_mode.select(1)
	lw._god.picked_position = best + Vector3(0.6, 0, -0.6)
	lw._god.refresh_preview()
	lw._god._status.text = "Eingriff #2 ausgeführt: Sandbox: Pflanze setzen."
	lw._population.visible = false
	lw._events.visible = false
	lw._eco_panel.visible = true
	lw._eco_panel.plant_id = e.next_id - 1
	lw.plant_views.refresh(lw.camera.target)
	root.warp_mouse(Vector2(800, 30))
	for i in 20:
		await process_frame
	lw._block_tip.visible = false
	lw._eco_panel.refresh(life, true)
	lw._refresh_ui()
	for i in 3:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://screenshot_sandbox.png")
	print("gespeichert, Tag %.1f" % (ctx.now() / ctx.day_night.day_length_s))
	quit(0)
