extends SceneTree
## Alpha 1.9 (D22 c, D23 a): Gruppenbild aus der Spielszene – Kupferwesen aus dem Lebensbaum, gewachsene Hörner, Körperhülle, Tierteile.
## GESTELLT für das Bild: Plätze, aufgefüllter Vorrat des Baums und das genähte Kleidungsstück sind gesetzt; Aufnahme von Kupfer und
## Horn, Nachwuchs, Einbau und Darstellung kommen aus dem Spiel.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 --path . -s res://tools/capture_animal_parts.gd -- <ziel.png>

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _open_spot(life: LifeSimulation) -> Vector3:
	var ctx := life.ctx
	var plants: Array = life.modules.get_module("ecology.plants").eco.plants.values()
	var best := Vector3.ZERO
	var bs := INF
	var size := ctx.terrain.size_cells()
	var cs := ctx.terrain.cell_size()
	for gx in range(10, size.x - 10, 2):
		for gz in range(10, size.z - 14, 2):
			var p := Vector3(gx * cs, 0, gz * cs)
			var h := ctx.terrain.surface_height(gx, gz)
			var bad := 0.0
			var tc := ctx.tree_center()
			if Vector2(tc.x - p.x, tc.z - p.z - 1.0).length() < 7.0:      # Stamm und Wurzeln nicht im Bild
				bad += 400.0
			for dx in range(-7, 8):
				for dz in range(-6, 10):
					bad += 2.0 * absf(ctx.terrain.surface_height(gx + dx, gz + dz) - h)
					if not ctx.nav.is_walkable(Vector2i(gx + dx, gz + dz)) or life.world.water.depth_m(gx + dx + size.x * (gz + dz)) > 0.01:
						bad += 6.0
			for pl in plants:
				if Vector2(pl.position.x - p.x, pl.position.z - p.z - 1.6).length() < 3.0:
					bad += 2.5
			if bad < bs:
				bs = bad
				best = p
	return best


## Nachwuchs aufziehen (Vorrat aufgefüllt), bis eines der Jungwesen die Bedingung erfüllt.
func _birth(life: LifeSimulation, want: Callable) -> Creature:
	var tm: LifeTreeModule = life.ctx.life_trees
	var t: LifeTree = tm.trees[0]
	for h in 24 * 90:
		for k in [["bio_dm", 20.0, "fixed"], ["n_kg", 0.8, "n_soil"]]:
			var add := float(k[1]) - float(t.get(k[0]))
			if add > 0.0:
				t.set(k[0], float(t.get(k[0])) + add)
				t.book[k[2]] += add
		tm._hour()
		for c in life.ctx.creatures:
			var cr: Creature = life.ctx.creatures[c]
			if cr.alive and tm.born_t(c) >= 0.0 and want.call(cr):
				return cr
	return null


## Stück mit Werkstoffangaben neben ein Wesen legen (Bildaufbau).
func _piece(ctx: LifeContext, cr: Creature, mat: String, shape: String, dims: Vector3, lithic: Dictionary) -> MaterialPiece:
	var p := MaterialPiece.make(ctx.sim.materials, mat, shape, dims, 293.15, [])
	p.position = cr.position
	p.lithic = lithic
	ConstructionSystem.add_piece(ctx, p)
	return p


## Zwei saubere Häute mit Nadel und Sehnenschnur nähen und anziehen – über die Handlungen des Spiels (AnimalCraft).
func _garment(life: LifeSimulation, cr: Creature) -> void:
	var ctx := life.ctx
	var hides: Array = []
	for i in 2:
		hides.append(_piece(ctx, cr, "hide", "mat", Vector3(0.6, 0.004, 0.6), {"kind": "tierisch", "part": "hide", "from": "waldkuh", "stage": 1, "clean": true}).id)
	var cord := _piece(ctx, cr, "sinew", "bundle", Vector3(0.4, 0.01, 0.01), {"kind": "cord", "length_m": 20.0, "break_n": 100.0})
	var needle := _piece(ctx, cr, "bone", "rod", Vector3(0.06, 0.003, 0.003), {"kind": "worked", "tip_deg": 25.0, "holes": 1})
	ToolUseSystem.hold(ctx, cr, needle.id, "one")
	var s := AnimalCraft.sew(ctx, cr, hides, cord.id)
	ToolUseSystem.release(ctx, cr, "Bild")
	print(s["message"])
	if s["ok"]:
		print(AnimalCraft.wear(ctx, cr, int(s["id"]))["message"])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1600, 900)
	LivingWorld.ai_service_override = AIService.disabled()
	LivingWorld.pending = {"mode": "new", "map": "lichtung_jahreslauf", "start_population": 4}
	var lw: LivingWorld = load(LivingWorld.SCENE).instantiate()
	lw.save_path = "user://saves/_capture.json"
	root.add_child(lw)
	for i in 10:
		await process_frame
	lw.set_physics_process(false)
	var life := lw.life
	var ctx := life.ctx
	var sc := MindScenarios.new(life.db)
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	tm._cfg = tm._cfg.duplicate(true)
	tm._cfg["population_limit"] = 400
	tm._cfg["start"]["food_kj_per_creature_min"] = 0.0
	ctx.animals_sys.enabled = true
	var ids: Array = ctx.creatures.keys()
	ids.sort()
	# Kupfer in den Baum (Göttermenü), dann ein Horn (wie nach dem Zerlegen einer Waldkuh)
	print(ctx.interventions.execute({"kind": "tree_material", "material_id": "copper", "amount_kg": 9.0})["message"])
	var copper := _birth(life, func(c): return c.foreign_kg > 0.0)
	var horn := MaterialPiece.make(ctx.sim.materials, "antler", "rod", Vector3(0.3, 0.03, 0.03), 293.15, [])
	horn.position = t.position
	horn.lithic = {"kind": "tierisch", "part": "horn", "from": "waldkuh", "stage": 3}
	ConstructionSystem.add_piece(ctx, horn)
	print(tm.take_animal_piece(t, horn)["message"])
	var horned := _birth(life, func(c): return c.foreign_kg == 0.0 and float(c.base_genes.get("horn_size", 0.0)) > 0.0)
	var dressed: Creature = ctx.creatures[ids[0]]
	var built: Creature = ctx.creatures[ids[1]]
	var plain: Creature = ctx.creatures[ids[2]]
	for part in [["hoerner", "antler"], ["brust", "bone"], ["arm_l", "bone"], ["arm_r", "bone"]]:
		print(ctx.interventions.execute({"kind": "build_in", "target_id": built.id, "slot": part[0], "material_id": part[1]})["message"])
	_garment(life, dressed)
	var spot := _open_spot(life)
	print("Platz: ", spot)
	var row := [horned, copper, plain, dressed, built]
	for i in row.size():
		var c: Creature = row[i]
		if c == null:
			print("fehlt: ", i)
			continue
		c.behavior_enabled = false
		c.growth = 1.0
		c.refresh_body(ctx)
		sc.place(life, c, spot + Vector3((float(i) - 2.0) * 0.95, 0, -0.15 * absf(float(i) - 2.0)))
		c.heading = 0.0
	for cid in ctx.creatures:
		if not ctx.creatures[cid] in row:
			sc.place(life, ctx.creatures[cid], ctx.tree_center() + Vector3(2, 0, 2))
			ctx.creatures[cid].behavior_enabled = false
	var cow: Animal = ctx.animals_sys.make_animal("waldkuh", 1, 1.0, {"size_factor": 1.0, "speed_factor": 1.0}, spot + Vector3(0.6, 0, -2.6), "f", 4711, 0.6)
	cow.position.y = ctx.nav.ground_y(ctx.nav.world_to_col(cow.position))
	cow.behavior_enabled = false
	cow.heading = 1.1
	for i in 30:
		life.step(DT)
	for i in row.size():
		if row[i] != null:
			row[i].position = spot + Vector3((float(i) - 2.0) * 0.72, 0, -0.1 * absf(float(i) - 2.0))
			row[i].position.y = ctx.nav.ground_y(ctx.nav.world_to_col(row[i].position))
			row[i].heading = 0.0
			row[i].tick_moved_m = 0.0
	cow.position = spot + Vector3(-1.35, 0, -1.5)
	cow.position.y = ctx.nav.ground_y(ctx.nav.world_to_col(cow.position))
	cow.heading = 1.9
	for i in 30:          # stehen lassen: nur die Darstellung läuft weiter
		lw._process(0.05)
	for i in 6:
		await process_frame
	for l in lw.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	var cam := lw.camera
	cam.target = spot + Vector3(0, 0.62 + ctx.nav.ground_y(ctx.nav.world_to_col(spot)) - spot.y, 0)
	cam.distance = 2.1
	cam.yaw = 0.0
	cam.pitch = -0.16
	cam._apply()
	for n in lw.plant_views.nodes.values() + lw.plant_views.spot_nodes.values():
		var q: Vector3 = (n as Node3D).global_position - spot
		if absf(q.x) < 3.2 and q.z > -3.6 and q.z < 4.4:
			(n as Node3D).visible = false
	for l3 in lw.find_children("*", "Label3D", true, false):
		(l3 as Label3D).visible = false
	lw.set_process(false)
	var names := ["Hörner\ngewachsen", "Kupfer\naus dem Baum", "unverändert", "Hülle\naus Haut", "Geweih, Knochen\neingebaut"]
	for i in row.size():
		if row[i] == null:
			continue
		var lb := Label3D.new()
		lb.text = names[i]
		lb.font_size = 36
		lb.outline_size = 12
		lb.pixel_size = 0.0016
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lw.add_child(lb)
		lb.global_position = (row[i] as Creature).position + Vector3(0, 1.42, 0)
	for i in 4:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(str(a[0]) if a.size() > 0 else "user://alpha19_tierteile.png")
	print("gespeichert")
	quit(0)
