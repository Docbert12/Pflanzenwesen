extends SceneTree
## Alpha 1.14 (D23): Bilder zu Einfluss, eigener Linie und Opferung aus der Spielszene. GESTELLT für das Bild: Kupfer, Vertrauen und Einfluss
## sind gesetzt; Wunsch, Stellungnahmen, Entscheidungen, Kräfte und Wege rechnet das Spiel.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_line.gd -- <vorschlag.png> <baum.png>

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _trust(a: Creature, b: Creature, good: int, bad: int, ctx: LifeContext) -> void:
	a.relations.ensure(a, b, ctx.now(), ctx.mind_cfg)
	for i in good:
		a.relations.trust_update(b.id, true, 1.0, ctx.mind_cfg)
	for i in bad:
		a.relations.trust_update(b.id, false, 1.0, ctx.mind_cfg)


## Blickrichtung mit freier Sicht vom Kameraplatz auf jeden der Punkte (kein Gelände dazwischen), möglichst mit der Sonne im Rücken.
func _free_yaw(ctx: LifeContext, target: Vector3, dist: float, pitch: float, points: Array, prefer: float) -> float:
	var best := prefer
	var bs := -INF
	for k in 32:
		var yaw := prefer + TAU * float(k) / 32.0
		var cam := target + Vector3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch)) * dist * 1.6
		var s := -0.15 * absf(wrapf(yaw - prefer, -PI, PI))
		for p in points:
			var to: Vector3 = p + Vector3(0, 0.5, 0) - cam
			var hit := ctx.terrain.raycast(cam, to, to.length())
			if not hit["hit"] or float(hit["distance"]) >= to.length() - 0.3:
				s += 1.0
		if ctx.terrain.is_solid_at(cam):
			s -= 20.0
		if s > bs:
			bs = s
			best = yaw
	return best


func _shot(lw: LivingWorld, target: Vector3, dist: float, yaw: float, pitch: float, texts: Dictionary, path: String) -> void:
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	for l3 in lw.find_children("*", "Label3D", true, false):
		(l3 as Label3D).visible = false
	var cam := lw.camera
	cam.target = target
	cam.distance = dist
	cam.yaw = yaw
	cam.pitch = pitch
	cam._apply()
	for i in 12:
		lw._process(0.05)
	for l3 in lw.find_children("*", "Label3D", true, false):
		(l3 as Label3D).visible = false
	var made: Array = []
	for id in texts:
		var lb := Label3D.new()
		lb.text = str(texts[id][0])
		lb.modulate = texts[id][1]
		lb.font_size = 34
		lb.outline_size = 12
		lb.pixel_size = 0.0019
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lw.add_child(lb)
		lb.global_position = (lw.life.ctx.creatures[id] as Creature).position + Vector3(0, 1.35 + float(texts[id][2]) if (texts[id] as Array).size() > 2 else 1.35, 0)
		made.append(lb)
	for n in lw.plant_views.nodes.values() + lw.plant_views.spot_nodes.values():
		var q: Vector3 = (n as Node3D).global_position - target
		(n as Node3D).visible = Vector2(q.x, q.z).length() > dist + 1.0
	for i in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(path)
	for lb in made:
		lb.queue_free()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": "lichtung_jahreslauf", "start_population": 8}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture.json"
	root.add_child(lw)
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	var life := lw.life
	var ctx := life.ctx
	var soc: SocietyModule = ctx.society
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	var crs: Array = ids.map(func(i): return ctx.creatures[i])
	var gid := int(soc.groups.found(crs[0], ["nahrung"], "Baumgruppe")["group"])
	for m in crs:
		m.behavior_enabled = false
		m.metabolism.energy_j = m.metabolism.energy_capacity_j
		soc.groups.groups[gid]["members"][m.id] = GroupMembership.record(m.id, ctx.now(), "bild", crs[0].id)
	for i in 5:
		for slot in ["brust", "arm_l", "arm_r", "stirn"]:
			BodyInlay.attach(ctx, crs[i], slot, "copper") if slot != "brust" else crs[i].plan.attach_inlay("brust", "copper", life.sim.materials, TreeMinerals.inlay_cfg(ctx, life.db.config("life_tree")))
		crs[i].refresh_body(ctx)
		crs[i].personality.values["hilfsbereitschaft"] = 0.2
		crs[i].personality.values["beharrlichkeit"] = 0.8
		for j in range(5, 8):
			_trust(crs[i], crs[j], 0, 4, ctx)
		for j in 5:
			if i != j:
				_trust(crs[i], crs[j], 4, 0, ctx)
	for i in range(5, 8):
		crs[i].personality.values["vorsicht"] = 0.95
		crs[i].personality.values["hilfsbereitschaft"] = 0.1
	soc.leadership.influence[gid] = {crs[0].id: 0.6}
	for i in range(1, 8):
		soc.leadership.reconsider(crs[i], gid)
	# Kreis neben dem Baum
	var c := ctx.tree_center() + Vector3(5, 0, 0)
	for turn in 24:
		var p := ctx.tree_center() + Vector3(5.5, 0, 0).rotated(Vector3.UP, TAU * float(turn) / 24.0)
		var ok := true
		for i in 8:
			var col := ctx.nav.world_to_col(p + Vector3(1.6, 0, 0).rotated(Vector3.UP, TAU * float(i) / 8.0))
			ok = ok and ctx.nav.in_bounds(col) and ctx.nav.is_walkable(col) and absf(ctx.nav.ground_y(col) - ctx.nav.ground_y(ctx.nav.world_to_col(p))) < 0.3
		if ok:
			c = p
			break
	for i in 8:
		var q := c + Vector3(1.6, 0, 0).rotated(Vector3.UP, TAU * float(i) / 8.0)
		q.y = ctx.nav.ground_y(ctx.nav.world_to_col(q))
		crs[i].position = q
		var to: Vector3 = crs[0].position - q if i > 0 else c - q
		crs[i].heading = atan2(to.x, to.z)
	ctx.rebuild_spatial_hash()
	life.step(DT)
	var r: Dictionary = soc.ideals.propose(crs[0], gid, soc.ideals.wish(crs[0]))
	var d: Dictionary = soc.ideals.ideals[int(r["line"])]
	print(r["message"], " → ", d["status"])
	var texts := {crs[0].id: ["schlägt vor:\n„%s“" % soc.ideals.title(d), Color(1, 0.85, 0.4)]}
	for m in crs.slice(1):
		var st := str(d["stances"][m.id]["a"])
		texts[m.id] = [st, Color(0.6, 1, 0.6) if st == "zustimmen" else Color(1, 0.6, 0.55)]
	var gy := ctx.nav.ground_y(ctx.nav.world_to_col(c))
	var out: Vector3 = (c - ctx.tree_center()).normalized()
	var yaw := atan2(out.x, out.z)
	var y1 := _free_yaw(ctx, Vector3(c.x, gy + 0.6, c.z), 3.4, -0.5, crs.map(func(m): return m.position), yaw)
	await _shot(lw, Vector3(c.x, gy + 0.6, c.z), 3.2, y1, -0.5, texts, str(a[0]) if a.size() > 0 else "user://alpha114_linie.png")
	# Opferung bis zum Baum
	for m in crs:
		m.behavior_enabled = true
	var dem: Dictionary = soc.sacrifices.demand(crs[0], crs[5].id, int(r["line"]))
	print(dem)
	var cs: Dictionary = soc.sacrifices.cases[int(dem["case"])]
	for i in 60 * 200:
		life.step(DT)
		if i % 30 == 0:
			lw._process(0.5)
		if str(cs["phase"]) == "baum" and float(cs["held_s"]) > 4.0 or not str(cs["phase"]) in SacrificeSystem.OPEN:
			break
	print(cs["phase"], " ", (cs["history"] as Array).map(func(h): return h["text"]))
	var t2 := {crs[5].id: ["wehrt sich", Color(1, 0.6, 0.55), 0.45]}
	var up := 0.0
	for cid in cs["captors"]:
		t2[int(cid)] = ["führt" if int(cid) == int(cs.get("lead", 0)) else ("fordert" if int(cid) == crs[0].id else "hält fest"), Color(1, 0.85, 0.4), up]
		up = fposmod(up + 0.16, 0.45)
	for m in [crs[6], crs[7]]:
		t2[m.id] = ["hält Abstand", Color(0.85, 0.9, 1)]
	var v: Vector3 = crs[5].position
	var y2 := _free_yaw(ctx, Vector3(v.x, v.y + 0.6, v.z), 3.2, -0.42, crs.map(func(m): return m.position), yaw)
	await _shot(lw, Vector3(v.x, v.y + 0.6, v.z), 2.8, y2, -0.42, t2, str(a[1]) if a.size() > 1 else "user://alpha114_opferung.png")
	print("gespeichert")
	quit(0)
