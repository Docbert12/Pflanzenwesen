extends SceneTree
## Alpha 1.10: Bild aus einem Spielstand – nichts gestellt, der Zustand ist der des Spiels (ältere Spielstände werden beim Laden übertragen).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_save.gd -- <bild.png> <spielstand.json> <blick> [abstand=6] [yaw=-0.7] [pitch=-0.35] [sekunden=0]
##   blick: wesen:<Nr.> | karren:<Nr.> | bauwerk:<Nr.> | feuer | baum | x,z     (Nr. 0 = das erste)
##   sekunden: so lange läuft das Spiel nach dem Laden noch weiter (1/60 s je Schritt)

func _initialize() -> void:
	_run.call_deferred()


func _look(ctx: LifeContext, what: String) -> Vector3:
	var p := what.split(":")
	var nr := int(p[1]) if p.size() > 1 else 0
	match p[0]:
		"wesen":
			var ids: Array = ctx.creatures.keys().filter(func(i): return (ctx.creatures[i] as Creature).alive)
			ids.sort()
			return (ctx.creatures[nr if ctx.creatures.has(nr) else int(ids[0])] as Creature).position
		"karren":          # Alpha 1.18
			return ctx.mechanics.pos3(ctx.mechanics.carts[nr if ctx.mechanics.carts.has(nr) else ctx.mechanics.carts.keys()[0]])
		"feuer":
			var h := FireBehavior._hearth(ctx)
			return h["pos"] if not h.is_empty() else FireBehavior.home(ctx)
		"bauwerk":
			return (ctx.structures[nr if ctx.structures.has(nr) else ctx.structures.keys()[0]] as Structure).position
		"baum":
			return ctx.tree_center()
	var c := what.split(",")
	var q := Vector3(float(c[0]), 0, float(c[1]))
	q.y = ctx.nav.ground_y(ctx.nav.world_to_col(q))
	return q


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 3:
		print("AUFRUF: <bild.png> <spielstand.json> <blick> [abstand] [yaw] [pitch] [sekunden]")
		quit(1)
		return
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "load", "path": a[1]}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	root.add_child(lw)
	RenderingServer.render_loop_enabled = false
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	lw.save_path = "user://saves/_capture.json"
	var ctx: LifeContext = lw.life.ctx
	print("GELADEN ", str(lw.start_message).left(160))
	for i in int((float(a[6]) if a.size() > 6 else 0.0) * 60.0):
		lw.life.step(1.0 / 60.0)
	var cam := lw.camera
	cam.target = _look(ctx, a[2]) + Vector3(0, 0.5, 0)
	cam.distance = float(a[3]) if a.size() > 3 else 6.0
	cam.yaw = float(a[4]) if a.size() > 4 else -0.7
	cam.pitch = float(a[5]) if a.size() > 5 else -0.35
	cam._apply()
	for i in 40:
		lw._process(0.05)
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	for l3 in lw.find_children("*", "Label3D", true, false):
		(l3 as Label3D).visible = false
	for i in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(a[0])
	print("FERTIG ", a[0])
	quit()
