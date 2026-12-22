extends SceneTree
## Alpha 1.14: Messdaten für das Bild (keine Prüfung). Schreibt drei CSV-Dateien in den Zielordner:
##  heilung.csv  – Schaden am Rumpf je halben Spieltag für vier Versorgungen (CareSystem, Health.heal_part)
##  eingriff.csv – Trepanationen eines Wesens nacheinander: Risiko und Komplikation (eigener Zufallsstrom)
##  gehege.csv   – Draufsicht: Spalten (begehbar/gesperrt/Tor) und der Weg eines Gefangenen nach dem Öffnen
## godot --headless --path . -s res://tools/gesellschaft_verlauf.gd -- <zielordner>

func _initialize() -> void:
	_run.call_deferred()


func _life(db: DefinitionDB, map_id: String) -> LifeSimulation:
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	root.add_child(sim)
	root.add_child(world)
	root.add_child(objs)
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs)
	life.new_game(12345, map_id)
	for k in life.ctx.creatures:
		(life.ctx.creatures[k] as Creature).behavior_enabled = false
	return life


func _run() -> void:
	var out := str(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else "/tmp"
	var db := DefinitionDB.new()
	db.load_all()
	# ── Heilung ──
	var life := _life(db, "lichtung")
	var ctx := life.ctx
	var soc := ctx.society as SocietyModule
	var day := float(ctx.cfg.get("day_night", {}).get("day_length_s", 600.0))
	var ids := ctx.creatures.keys()
	ids.sort()
	var cases := [["unversorgt", {}], ["gereinigt, abgedeckt, geschont", {"clean": true, "covered": true}], ["Splitter steckt", {"foreign": true}], ["hungrig", {}]]
	var crs: Array = []
	for i in cases.size():
		var cr: Creature = ctx.creatures[int(ids[i])]
		cr.health.damage_part(cr.plan, "torso", 0.3, "Messung", ctx.now())
		soc.care.note_wound(cr, "torso", bool(cases[i][1].get("foreign", false)))
		var w: Dictionary = soc.care.wounds[cr.id]["torso"]
		for k in cases[i][1]:
			w[k] = cases[i][1][k]
		if i == 3:
			cr.metabolism.energy_j = cr.metabolism.energy_capacity_j * 0.1
		crs.append(cr)
	var f := FileAccess.open(out + "/heilung.csv", FileAccess.WRITE)
	f.store_line("tag;" + ";".join(cases.map(func(c): return str(c[0]))))
	var t := 0.0
	var next := 0.0
	while t <= 30.0 * day:
		if t >= next:
			next += day * 0.5
			var row: Array = ["%.2f" % (t / day)]
			for cr in crs:
				row.append("%.5f" % (cr as Creature).health.damage_of("torso"))
			f.store_line(";".join(row))
		# Ruhe: Wesen bewegen sich nicht (geschont); nur für Fall 1 gilt „geschont“ im Faktor, sonst Bewegung vorgetäuscht
		for i in crs.size():
			var cr2: Creature = crs[i]
			if soc.care.wounds.has(cr2.id) and soc.care.wounds[cr2.id].has("torso"):
				var w2: Dictionary = soc.care.wounds[cr2.id]["torso"]
				w2["t"] = minf(float(w2["t"]), ctx.now())
				if i != 1:
					w2["last_pos"] = [cr2.position.x + 5.0, cr2.position.z]     # bewegt sich (nicht geschont)
			if i == 3:
				cr2.metabolism.energy_j = cr2.metabolism.energy_capacity_j * 0.1
		soc.care.tick(60.0)
		t += 60.0
		ctx.sim.clock.sim_time_s += 60.0
	f.close()
	# ── Eingriffe ──
	var surgeon: Creature = ctx.creatures[int(ids[10])]
	var drill := ConstructionSystem.new_piece(ctx, "flint", "flake", Vector3(0.06, 0.04, 0.01), 293.15, surgeon.position, "test_equipment", "Bohrspitze", true)["piece"] as MaterialPiece
	drill.lithic = {"edges": [{"len_m": 0.05, "angle_deg": 30.0}], "tip_deg": 30.0}
	ToolUseSystem.hold(ctx, surgeon, drill.id, "one")
	var g := FileAccess.open(out + "/eingriff.csv", FileAccess.WRITE)
	g.store_line("nr;risiko;komplikation")
	var n := 0
	for i in 400:
		var p: Creature = ctx.creatures[int(ids[11 + (i % 30)])]
		if not p.alive:
			continue
		p.position = surgeon.position + Vector3(0.6, 0, 0)
		p.health.damage_part(p.plan, "head", 0.45, "Messung", ctx.now())
		var r: Dictionary = soc.care.procedure(surgeon, p, "trepanation", "head")
		if bool(r.get("ok", false)):
			n += 1
			g.store_line("%d;%.4f;%d" % [n, float(r["risk"]), 1 if bool(r["complication"]) else 0])
		p.health.part_damage.erase("head")
		if n >= 200:
			break
	g.close()
	# ── Gehege ──
	var life2 := _life(db, "lichtung")
	var c2 := life2.ctx
	var s2 := c2.society as SocietyModule
	var ter := c2.terrain
	var center := c2.tree_center() + Vector3(-7.0, 0, 6.0)
	var c := c2.nav.world_to_col(center)
	var stone := ter.type_id("stone")
	var r0 := 3
	for dz in range(-r0, r0 + 1):
		for dx in range(-r0, r0 + 1):
			if (absi(dx) != r0 and absi(dz) != r0) or (dx == r0 and dz == 0):
				continue
			var h := ter.surface_height(c.x + dx, c.y + dz)
			for k in 3:
				ter.set_material(Vector3i(c.x + dx, h + k, c.y + dz), stone, "Messung Gehege")
	var gate_col := Vector2i(c.x + r0, c.y)
	var inside := c2.nav.col_center(c)
	var outside := c2.nav.col_center(Vector2i(c.x + r0 + 4, c.y))
	var rod := ConstructionSystem.new_piece(c2, "wood", "rod", Vector3(1.2, 0.06, 0.06), 293.15, inside, "test_equipment", "Torstange", true)["piece"] as MaterialPiece
	var gid := int(s2.confinement.make_gate(rod.id, gate_col, inside, outside)["gate"])
	var cap: Creature = c2.creatures[int(c2.creatures.keys()[0])]
	cap.position = inside
	var guard: Creature = c2.creatures[int(c2.creatures.keys()[1])]
	guard.position = c2.nav.col_center(gate_col + Vector2i(1, 0))
	var kid: int = s2.confinement.open_case(cap.id, guard.id, gid, "Messung")
	var e := FileAccess.open(out + "/gehege.csv", FileAccess.WRITE)
	e.store_line("art;x;z;wert")
	for dz in range(-r0 - 2, r0 + 3):
		for dx in range(-r0 - 2, r0 + 6):
			var col := Vector2i(c.x + dx, c.y + dz)
			var gi := c2.nav.ground[col.x + c2.nav.w * col.y] - c2.nav.ground[c.x + c2.nav.w * c.y]
			var kind := "wand" if gi > c2.nav.max_up or not c2.nav.is_walkable(col) else "frei"
			if col == gate_col:
				kind = "tor"
			e.store_line("zelle;%d;%d;%s" % [dx, dz, kind])
	# 1) eingeschlossen: Versuch hinauszugehen
	c2.executor.request(cap.id, "move_to", 0, outside, {"arrive_radius_m": 0.5})
	for i in 300:
		life2.step(1.0 / 20.0)
		if i % 10 == 0:
			e.store_line("weg_zu;%.3f;%.3f;%s" % [(cap.position.x - inside.x) / c2.nav.cell, (cap.position.z - inside.z) / c2.nav.cell, s2.confinement.state(kid)])
	# 2) Tor geöffnet (Wache geht weg): Weg offen → Flucht
	guard.position = c2.nav.col_center(gate_col + Vector2i(1, 0))
	s2.confinement.open_gate(guard, gid)
	guard.position += Vector3(8, 0, 8)
	c2.executor.cancel(cap.id, "messung", "neu")
	c2.executor.request(cap.id, "move_to", 0, outside, {"arrive_radius_m": 0.5})
	for i in 400:
		life2.step(1.0 / 20.0)
		if i % 10 == 0:
			e.store_line("weg_offen;%.3f;%.3f;%s" % [(cap.position.x - inside.x) / c2.nav.cell, (cap.position.z - inside.z) / c2.nav.cell, s2.confinement.state(kid)])
	e.close()
	print("geschrieben: ", out)
	quit(0)
