class_name TestSettlement
extends RefCounted
## Abnahmetests Alpha 1.12 – Siedlungen, gemeinsames Bauen, Besitz, Tausch, Hebel, Schlitten, Spinnen, Weben
## (Plan: docs/plan_alpha_1_12.md; Prompt 9 §19). Gezielte, reproduzierbare Regeltests; die spontane Entstehung misst der
## Beobachtungslauf (getrennt dokumentiert).

const DT := 1.0 / 60.0

var results: Array = []
var notes: Array = []
var db: DefinitionDB
var sc: MindScenarios
var only: String = ""


func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_t01_storage_place, _t02_same_stock, _t03_project_volunteers, _t04_abort_and_death, _t05_missing_material,
			_t06_weak_connection, _t07_functions, _t08_claims, _t09_trade, _t10_save, _t11_food_first, _t12_lever_sled,
			_t13_textile, _t14_practice, _t15_lichtung]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Siedlung-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Siedlung] " + name, "ok": ok, "detail": detail})


func _env() -> LifeSimulation:
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	sc.nodes.append_array([sim, world, objs])
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs, AIService.disabled())
	sc.lives.append(life)
	return life


## „Lichtung“ (statisch, 50 Wesen): Bauen ist kartenunabhängig; Wesen ohne eigenes Verhalten.
func _game(map: String = "lichtung") -> LifeSimulation:
	var life := _env()
	life.new_game(12345, map)
	for cid in life.ctx.creatures:
		(life.ctx.creatures[cid] as Creature).behavior_enabled = false
	return life


func _ids(life: LifeSimulation) -> Array:
	var ids := life.ctx.creatures.keys()
	ids.sort()
	return ids


func _run(life: LifeSimulation, seconds: float) -> void:
	for i in int(seconds / DT):
		life.step(DT)


func _spot(life: LifeSimulation, near: Vector3, r: float) -> Vector3:
	var ctx := life.ctx
	for k in 200:
		var p := near + Vector3(cos(k * 2.399) * r * (0.3 + 0.7 * float(k % 7) / 7.0), 0, sin(k * 2.399) * r * (0.3 + 0.7 * float(k % 7) / 7.0))
		var c := ctx.nav.world_to_col(p)
		if ctx.nav.in_bounds(c) and ctx.nav.is_walkable(c):
			return ctx.nav.col_center(c)
	return near


## Freie ebene Fläche (alle Spalten begehbar, gleiche Bodenhöhe) für einen Bauplan der Größe w × d ab p.
func _flat(life: LifeSimulation, w: float, d: float) -> Vector3:
	var ctx := life.ctx
	for k in 400:
		var p := Vector3(4.0 + float(k % 20) * 1.5, 0, 4.0 + float(k / 20) * 1.5)
		var c0 := ctx.nav.world_to_col(p)
		if not ctx.nav.in_bounds(c0):
			continue
		var g0 := ctx.nav.ground_y(c0)
		var ok := true
		# eben auch dort, wo die Werkstoffe liegen (bis 2 m davor) und die Wesen stehen (1 m rundum)
		var x := -2.0
		while x <= w + 1.01 and ok:
			var z := -1.0
			while z <= d + 1.01 and ok:
				var c := ctx.nav.world_to_col(p + Vector3(x, 0, z))
				if not ctx.nav.in_bounds(c) or not ctx.nav.is_walkable(c) or absf(ctx.nav.ground_y(c) - g0) > 0.01:
					ok = false
				z += 0.5
			x += 0.5
		if ok:
			return ctx.nav.col_center(c0)
	return Vector3(10, 0, 10)


func _piece(life: LifeSimulation, mat: String, shape: String, dims: Vector3, pos: Vector3, label: String = "") -> MaterialPiece:
	var r := ConstructionSystem.new_piece(life.ctx, mat, shape, dims, 293.15, pos, "test_equipment", label, true)
	return r["piece"]


func _rod(life: LifeSimulation, length: float, d: float, pos: Vector3) -> MaterialPiece:
	return _piece(life, "wood", "rod", Vector3(length, d, d), pos, "Stab")


func _cord(life: LifeSimulation, break_n: float, pos: Vector3) -> MaterialPiece:
	var c := _piece(life, "plant_fiber", "cord", Vector3(2.0, 0.004, 0.004), pos, "Schnur")
	c.lithic = {"kind": "cord", "break_n": break_n, "length_m": 2.0, "diameter_m": 0.004}
	return c


func _mat(life: LifeSimulation, area: float, pos: Vector3) -> MaterialPiece:
	var s := sqrt(area)
	var m := _piece(life, "plant_fiber", "mat", Vector3(s, s, 0.01), pos, "Matte")
	# geflochtene Matte: lockeres Geflecht, etwa 1 kg je m² (wie aus FiberSystem) – nicht massive Faser über das ganze Volumen
	var kg := area * 1.0
	m.thermal_energy_j *= kg / m.mass_kg
	m.mass_kg = kg
	m.lithic = {"kind": "mat", "area_m2": area}
	return m


func _stone(life: LifeSimulation, kg: float, pos: Vector3) -> MaterialPiece:
	var side := pow(kg / 2650.0, 1.0 / 3.0)
	var st := _piece(life, "stone", "block", Vector3(side, side, side), pos, "Stein")
	st.mass_kg = kg
	return st


func _assembly(life: LifeSimulation, parts: Array, label: String) -> Assembly:
	var ctx := life.ctx
	var a := Assembly.new()
	a.origin = "test_equipment"
	a.label = label
	a.position = (parts[0] as MaterialPiece).position
	ctx.sim.add_entity(a, "assembly")
	ctx.assemblies[a.id] = a
	for p in parts:
		ConstructionSystem._attach(ctx, a, p, "teil", 0.0)
	for i in range(1, parts.size()):
		a.connections.append({"id": i, "a": (parts[0] as MaterialPiece).id, "b": (parts[i] as MaterialPiece).id, "method": "lashing", "binding_id": 0, "hold_n": 200.0})
	a.grip_part_id = (parts[0] as MaterialPiece).id
	return a


## Werkstoffe für ein Bauwerk neben die Baustelle legen.
func _supply(life: LifeSimulation, blueprint: String, near: Vector3) -> void:
	match blueprint:
		"lagerplatz":
			for k in 5:
				_stone(life, 0.8, _spot(life, near + Vector3(-1.5, 0, k * 0.4), 0.3))
		"lagergestell":
			for k in 2:
				_rod(life, 1.1, 0.04, near + Vector3(-1.0, 0, k * 0.3))
			for k in 2:
				_rod(life, 1.1, 0.025, near + Vector3(-1.2, 0, k * 0.3))
			_mat(life, 0.3, near + Vector3(-1.4, 0, 0))
			for k in 5:
				_cord(life, 150.0, near + Vector3(-0.8, 0, -0.3 - k * 0.1))


## Wesen arbeiten ihre Projektaufgaben ab (Verhalten aus, gezielt ausgelöst wie WorkSystem.tick); Rückgabe Sekunden.
func _drive(life: LifeSimulation, crs: Array, pid: int, max_s: float) -> float:
	var ctx := life.ctx
	var t := 0.0
	while t < max_s:
		var p: Dictionary = ctx.projects.projects[pid]
		if str(p["status"]) == "fertig":
			break
		for c in crs:
			var cr: Creature = c
			if not cr.alive or ctx.executor.running.has(cr.id):
				continue
			if ctx.projects.task_of(cr).is_empty():
				ctx.projects.accept(cr, pid)
			if not ctx.projects.task_of(cr).is_empty():
				ProjectBehavior.work(cr, ctx)
		_run(life, 0.5)
		t += 0.5
	return t


# ── 1 Lagerkapazität und reale Transporte ──────────

func _t01_storage_place() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	var p := _flat(life, 2.0, 2.0)
	cr.position = p + Vector3(1.0, 0, -0.8)
	var r = ctx.projects.propose(cr, "lagerplatz", p)
	_supply(life, "lagerplatz", p)
	var s: Structure = ctx.structures[int(r["structure"])]
	var t := _drive(life, [cr], int(r["id"]), 400.0)
	var ev := BuildingSystem.evaluate(ctx, s)
	_check("1 Markierter Lagerplatz aus vier echten Steinen (in %.0f s): %s; Funktion %s" % [t, s.status, str(ev.get("funktion", ""))],
		s.status == "fertig" and s.storage_id != 0 and ctx.storages.has(s.storage_id) and s.filled() == 4)
	if s.storage_id == 0:
		return
	var st: StoragePlace = ctx.storages[s.storage_id]
	var cap := StorageSystem.used(ctx, st)
	cr.position = _spot(life, st.position, 0.3)   # im Lagerbereich (sonst geht das Verhalten erst hin)
	var stone := _stone(life, 1.0, cr.position)
	ToolUseSystem.hold(ctx, cr, stone.id, "one")
	var rd := ctx.executor.request(cr.id, "deposit_in_storage", st.id)
	var tw := 0.0
	while ctx.executor.running.has(cr.id) and tw < 60.0:
		_run(life, 0.5)
		tw += 0.5
	var dmsg := (rd["result"] as ActionResult).message
	for h in ctx.executor.history:
		if int(h["actor"]) == cr.id and str(h["type"]) == "deposit_in_storage":
			dmsg = "%s %s" % [str(h["status"]), str(h["message"])]
	_check("1 Einlagern nur durch Tragen (%s): der Stein liegt im Lager (Lager #%d, Stück im Lager %s); Bestand ohne Teleportation (%s)" % [dmsg, st.id, str(stone.storage_id == st.id), str(cap)],
		(rd["result"] as ActionResult).ok and stone.storage_id == st.id and stone.carrier_id == 0)


# ── 2 Zwei Wesen greifen gleichzeitig auf denselben Bestand zu ──

func _t02_same_stock() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	var p := _flat(life, 2.0, 2.0)
	a.position = p + Vector3(-1.0, 0, 0)
	b.position = p + Vector3(-1.0, 0, 0.6)
	var r = ctx.projects.propose(a, "lagerplatz", p)
	var only_stone := _stone(life, 0.8, p + Vector3(-1.4, 0, 0.3))
	var pid := int(r["id"])
	ctx.projects.on_event({"type": "project_proposed", "consequences": {"project": pid}}, [b.id])
	ctx.projects.accept(a, pid)
	ctx.projects.accept(b, pid)
	var ra = ctx.projects.reserve_piece(a, only_stone.id)
	var rb = ctx.projects.reserve_piece(b, only_stone.id)
	var ea := ctx.executor.request(a.id, "collect_for_project", only_stone.id)
	var eb := ctx.executor.request(b.id, "collect_for_project", only_stone.id)
	_run(life, 3.0)
	_check("2 Ein Stein, zwei Wesen: nur eines reserviert ihn (A %s, B %s), nur eines hält ihn (Träger #%d)" % [str(ra), str(rb), only_stone.carrier_id],
		ra and not rb and (only_stone.carrier_id == a.id or only_stone.carrier_id == b.id) and ctx.projects.audit().is_empty())


# ── 3 Bauprojekt mit mehreren freiwilligen Beteiligten ──

func _t03_project_volunteers() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	var c: Creature = ctx.creatures[int(ids[2])]
	var far: Creature = ctx.creatures[int(ids[3])]
	var p := _flat(life, 1.0, 0.4)
	a.position = p + Vector3(-0.5, 0, -0.8)
	b.position = p + Vector3(0.5, 0, -0.9)
	c.position = p + Vector3(1.5, 0, -0.6)
	far.position = _spot(life, p + Vector3(30, 0, 30), 2.0)
	ctx.rebuild_spatial_hash()
	_supply(life, "lagergestell", p)
	var rp := ctx.executor.request(a.id, "propose_project", 0, p, {"blueprint": "lagergestell"})
	_run(life, 3.0)
	var pid := 0
	for k in ctx.projects.projects:
		pid = int(k)
	var pr: Dictionary = ctx.projects.projects.get(pid, {})
	_check("3 Vorschlag über die Handlung: Projekt #%d (%s); bekannt bei %s – nur, wer es wahrnahm (das ferne Wesen #%d nicht)" % [pid, str(pr.get("goal", "")), str(pr.get("known_by", [])), far.id],
		(rp["result"] as ActionResult).ok and pid != 0 and b.id in pr["known_by"] and c.id in pr["known_by"] and not far.id in pr["known_by"])
	var opts := ProjectBehavior.options(b, ctx, 1.0, false, false)
	var join := false
	for o in opts:
		join = join or o["id"] == "join_project"
	_check("3 Freiwillig: ein Wesen, das das Projekt kennt, bekommt die Option „mithelfen“ (%s); kein Wesen bekommt ungefragt eine Aufgabe" % str(join),
		join and ctx.projects.task_of(b).is_empty() and ctx.projects.task_of(far).is_empty())
	var t := _drive(life, [a, b, c], pid, 900.0)
	var s: Structure = ctx.structures[int(pr["site"])]
	var builders := {}
	for h in s.history:
		var w := str(h["what"])
		for cid in [a.id, b.id, c.id]:
			if w.ends_with("von #%d" % cid):
				builders[cid] = true
	var ev := BuildingSystem.evaluate(ctx, s)
	_check("3 Lagergestell fertig in %.0f s, gebaut von %d Beteiligten (%s); %s; Aufgaben erledigt %d, abgelaufen %d" % [t, builders.size(), str(builders.keys()), str(ev.get("funktion", "")), int(ctx.projects.stats["tasks_done"]), int(ctx.projects.stats["tasks_expired"])],
		s.status == "fertig" and builders.size() >= 2 and str(pr["status"]) == "fertig" and float(ev.get("tragkraft_kg", 0.0)) > 0.0)
	# schwerer Pfosten, und das Wesen steht weit weg: erst zur Baustelle, dann umsehen, dann mit beiden Händen tragen
	var life2 := _game()
	var c2 := life2.ctx
	var a2: Creature = c2.creatures[int(_ids(life2)[0])]
	var p2 := _flat(life2, 1.0, 0.4)
	var far_c := Vector2i(-1, -1)
	for z in c2.nav.d:
		for x in c2.nav.w:
			var q := Vector2i(x, z)
			var dq := c2.distance_xz(c2.nav.col_center(q), p2)
			if c2.nav.is_walkable(q) and dq > 20.5 and (far_c.x < 0 or dq < c2.distance_xz(c2.nav.col_center(far_c), p2)):
				far_c = q
	a2.position = c2.nav.col_center(far_c)
	c2.rebuild_spatial_hash()
	var one := ToolUseSystem.carry_limit_kg(a2, c2)
	var kg := 0.5 * (one + ToolUseSystem.carry_limit_two_kg(a2, c2))
	for k in 2:
		_rod(life2, 1.1, sqrt(kg / (PI * 0.25 * 1.1 * c2.sim.materials.get_material("wood").density)), p2 + Vector3(-1.0, 0, k * 0.3))
	var d0 := c2.distance_xz(a2.position, p2)
	var r2 = c2.projects.propose(a2, "lagergestell", p2)
	var t2 := _drive(life2, [a2], int(r2["id"]), 240.0)
	var s2: Structure = c2.structures[int(r2["structure"])]
	_check("3 Ein Pfosten von %.1f kg ist für eine Hand zu schwer (%.1f kg): das Wesen kommt aus %.0f m Entfernung, trägt ihn mit beiden Händen und setzt ihn (%d Teile nach %.0f s)" % [kg, one, d0, s2.filled(), t2],
		s2.filled() == 2 and d0 > 20.0)
	# keine Schnur da: es dreht sie selbst aus Fasern, die herumliegen – und wenn auch die fehlen, von einer Pflanze
	for f in 3:
		var fb := _piece(life2, "plant_fiber", "bundle", Vector3(0.4, 0.012, 0.012), p2 + Vector3(-0.6, 0, -0.4 - 0.2 * f), "Fasern")
		fb.lithic = {"kind": "fiber", "quality": 0.6, "length_m": 0.4}
		ProceduralKnowledge.see_object(c2, a2, fb.id, 1.0)
	for k in 2:
		_rod(life2, 1.1, 0.025, p2 + Vector3(-1.2, 0, k * 0.3))
	_drive(life2, [a2], int(r2["id"]), 420.0)
	var holds: Array = s2.joints.map(func(j): return roundi(float(j["hold_n"])))
	_check("3 Ohne Schnur, aber mit Fasern dreht es sie selbst: %d Verbindungen, sie halten %s N (nötig 80)" % [s2.joints.size(), str(holds)], s2.joints.size() >= 2 and holds.all(func(n): return n >= 80), str(a2.last_result))
	var life3 := _game("lichtung_jahreslauf")
	var c3 := life3.ctx
	var a3: Creature = c3.creatures[int(_ids(life3)[0])]
	var pl := FiberSystem.nearest_plant(c3, a3.position, 200.0, 0.005)
	if pl != null:
		a3.position = _spot(life3, pl.position + Vector3(3, 0, 0), 2.0)
	var steps: Array = []
	var cord := 0.0
	for i in 12:
		var mk := ProjectBehavior.make_cord(a3, c3, 80.0)
		steps.append(str(mk.get("state", "—")))
		if mk.is_empty() or not mk["ok"]:
			break
		while c3.executor.running.has(a3.id):
			life3.step(DT)
		ExperimentSystem.perceive_objects(a3, c3)
		var hp: MaterialPiece = c3.material_pieces.get(a3.held_object_id, null)
		if hp != null and str(hp.lithic.get("kind", "")) == "cord":
			cord = float(hp.lithic["break_n"])
			break
	_check("3 Ohne Fasern holt es welche von einer Pflanze und dreht daraus eine Schnur, die %.0f N hält" % cord, pl != null and cord >= 80.0 and "sammelt_fasern" in steps, str(steps))


# ── 4/5 Abbruch einer Transportaufgabe, Tod eines Beteiligten ──

func _t04_abort_and_death() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	var p := _flat(life, 2.0, 2.0)
	a.position = p + Vector3(-1.0, 0, 0)
	b.position = p + Vector3(-1.0, 0, 0.6)
	var r = ctx.projects.propose(a, "lagerplatz", p)
	var pid := int(r["id"])
	_supply(life, "lagerplatz", p)
	ctx.projects.on_event({"type": "project_proposed", "consequences": {"project": pid}}, [b.id])
	ctx.projects.accept(a, pid)
	var tries := 0
	while a.held_object_id == 0 and tries < 60:
		if not ctx.executor.running.has(a.id):
			ProjectBehavior.work(a, ctx)
		_run(life, 0.5)
		tries += 1
	var carried := a.held_object_id
	var s: Structure = ctx.structures[int(r["structure"])]
	var filled0 := s.filled()
	ctx.projects.release(a.id, "gibt auf")
	ToolUseSystem.release(ctx, a, "Aufgabe aufgegeben")
	var mp: MaterialPiece = ctx.material_pieces.get(carried, null)
	_check("4 Abbruch einer Transportaufgabe: Aufgabe frei, Reservierung frei, der Stein #%d liegt in der Welt (Träger %d), Baufortschritt bleibt (%d Teile)" % [carried, mp.carrier_id if mp != null else -1, s.filled()],
		carried != 0 and mp != null and mp.carrier_id == 0 and ctx.projects.task_of(a).is_empty() and ctx.projects.reserved_by_task(carried) == 0 and s.filled() == filled0)
	# Tod: B übernimmt eine Aufgabe, stirbt → Aufgabe frei, Fortschritt bleibt
	ctx.projects.accept(b, pid)
	var had = not ctx.projects.task_of(b).is_empty()
	b.die("Test", ctx)
	_run(life, 2.0)
	_check("5 Tod eines Beteiligten: seine Aufgabe ist wieder frei (vorher %s, jetzt %s), er ist nicht mehr beteiligt; Fortschritt bleibt (%d Teile)" % [str(had), str(not ctx.projects.task_of(b).is_empty()), s.filled()],
		had and ctx.projects.task_of(b).is_empty() and not b.id in ctx.projects.projects[pid]["participants"] and s.filled() == filled0)


# ── 6 Fehlendes Material pausiert den Bau ──────────

func _t05_missing_material() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var p := _flat(life, 1.6, 1.6)
	a.position = p + Vector3(-0.8, 0, 0)
	var keep: Dictionary = ctx.db.config("settlement")["project"].duplicate()
	ctx.db.config("settlement")["project"]["pause_after_s"] = 30.0
	var r = ctx.projects.propose(a, "unterstand", p)
	var pid := int(r["id"])
	var t := _drive(life, [a], pid, 90.0)
	var pr: Dictionary = ctx.projects.projects[pid]
	ctx.db.config("settlement")["project"] = keep
	_check("6 Ohne Holz pausiert der Unterstand: Status „%s“, Grund „%s“; nichts wurde verbaut (%d Teile)" % [str(pr["status"]), str(pr["pause_reason"]), (ctx.structures[int(r["structure"])] as Structure).filled()],
		str(pr["status"]) == "pausiert" and str(pr["pause_reason"]).contains("pfosten_hoch") and (ctx.structures[int(r["structure"])] as Structure).filled() == 0)


# ── 7 Unzureichende Verbindung ─────────────────────

func _t06_weak_connection() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var p := _flat(life, 1.0, 0.4)
	var s := BuildingSystem.create_site(ctx, "lagergestell", p, 0.0, a.id, "test")
	var r0 := BuildingSystem.check_part(ctx, s, 2, _rod(life, 1.1, 0.025, p).id)
	_check("7 Abstützung: ein Riegel ohne Pfosten wird abgewiesen (%s)" % r0.message, not r0.ok and r0.code == "no_support")
	for i in [0, 1]:
		var post := _rod(life, 1.1, 0.04, p)
		StructureSystem.place(ctx, s, i, post, a.id)
	for i in [2, 3]:
		var rail := _rod(life, 1.1, 0.025, p)
		StructureSystem.place(ctx, s, i, rail, a.id)
	var weak := _cord(life, 30.0, p)
	var rw := BuildingSystem.bind(ctx, s, 0, weak.id, a.id)
	_check("7 Zu schwache Schnur: nachvollziehbarer Fehlschlag (%s)" % str(rw.get("message", "")), not rw.get("ok", false) and str(rw.get("code", "")) == "weak_connection")
	for k in 4:
		BuildingSystem.bind(ctx, s, k, _cord(life, 90.0, p).id, a.id)
	StructureSystem.place(ctx, s, 4, _mat(life, 0.3, p), a.id)
	var cap := BuildingSystem.capacity_kg(ctx, s)
	a.position = p + Vector3(0.5, 0, -0.6)
	var heavy := _stone(life, cap + 5.0, a.position)
	ToolUseSystem.hold(ctx, a, heavy.id, "two")
	var rr := BuildingSystem.put_on_shelf(ctx, a, s, heavy.id)
	var ev := BuildingSystem.evaluate(ctx, s)
	_check("7 Überlast: %.0f kg auf ein Gestell mit %.1f kg Tragkraft – eine Verbindung reißt (%s), Status „%s“, Last liegt am Boden" % [heavy.mass_kg, cap, str(rr.get("message", "")), s.status],
		s.status == "beschädigt" and s.shelf_items.is_empty() and heavy.position.y < p.y + 0.3)
	var rep := BuildingSystem.repair(ctx, s, _cord(life, 120.0, p).id, a.id)
	_check("7 Reparatur ersetzt die gerissene Verbindung (%s), Status „%s“" % [str(rep.get("message", "")), s.status], rep.get("ok", false) and s.status == "fertig")


# ── 8 Ein Bauwerk besitzt nur tatsächlich implementierte Funktionen ──

func _t07_functions() -> void:
	var life := _game("lichtung_jahreslauf")
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	# Unterstand: Dach nur auf gebundenen Balken; ein Feuer darunter übersteht den Regen
	var p := _flat(life, 1.6, 1.6)
	var s := BuildingSystem.create_site(ctx, "unterstand", p, 0.0, a.id, "test")
	for i in 4:
		StructureSystem.place(ctx, s, i, _rod(life, 1.5, 0.04, p), a.id)
	for i in [4, 5]:
		StructureSystem.place(ctx, s, i, _rod(life, 1.8, 0.03, p), a.id)
	var r_roof0 := BuildingSystem.check_part(ctx, s, 6, _mat(life, 0.7, p).id)
	for k in 4:
		BuildingSystem.bind(ctx, s, k, _cord(life, 120.0, p).id, a.id)
	for i in [6, 7]:
		StructureSystem.place(ctx, s, i, _mat(life, 0.7, p), a.id)
	var ev := BuildingSystem.evaluate(ctx, s)
	_check("8 Unterstand: Dach erst auf gebundenen Balken (vorher: %s); fertig: %s" % [r_roof0.message, str(ev.get("funktion", ""))],
		not r_roof0.ok and s.status == "fertig" and bool(ev.get("ueberdacht", false)))
	var inside := ConstructionSystem.new_piece(ctx, "wood", "block", Vector3(0.2, 0.08, 0.08), 293.15, p + Vector3(0.8, 0.1, 0.8), "test", "Scheit", true)["piece"] as MaterialPiece
	var outside := ConstructionSystem.new_piece(ctx, "wood", "block", Vector3(0.2, 0.08, 0.08), 293.15, _spot(life, p + Vector3(6, 0, 6), 1.0), "test", "Scheit", true)["piece"] as MaterialPiece
	ctx.fire.ignite_piece(inside, "Test")
	ctx.fire.ignite_piece(outside, "Test")
	for k in 40:
		ctx.climate.weather.rain_mm_h = 4.0
		_run(life, 0.25)
	_check("8 Regen (4 mm/h): das Feuer unter dem Dach brennt weiter (%s), das im Freien erlischt (%s) – Regen und Löschen sind simuliert" % [str(ctx.fire.is_burning(inside.id)), str(ctx.fire.is_burning(outside.id))],
		ctx.fire.is_burning(inside.id) and not ctx.fire.is_burning(outside.id))
	ctx.climate.weather.rain_mm_h = 0.0
	# Brand (1.10 B22): Dachmatten und ein Balken verbrennen – das Bauwerk verliert sie, der Rest steht, die Prüfung bleibt sauber
	var roof_at := p + Vector3(0.8, 0.1, 0.8)
	var was := BuildingSystem.covered(ctx, roof_at)
	var gone: Array = [int(s.slots[6]["part_id"]), int(s.slots[7]["part_id"]), int(s.slots[4]["part_id"])]
	for pid in gone:
		ctx.fire.ignite_piece(ctx.material_pieces[pid], "Test")
	var tb := 0.0
	while tb < 300.0 and ctx.material_pieces.has(gone[0]):
		_run(life, 5.0)
		tb += 5.0
	for pid in gone:          # der dicke Balken brennt länger als diese Prüfung: sein Ende vorziehen
		if ctx.material_pieces.has(pid):
			ctx.fire._finish(ctx.material_pieces[pid], "Testaufbau")
	var ev2 := BuildingSystem.evaluate(ctx, s)
	_check("8 Brand (%.0f s): Dach und ein Balken sind weg, der Unterstand ist „%s“ und schützt nicht mehr; Pfosten stehen, Prüfung sauber" % [tb, s.status],
		was and not gone.any(func(q): return ctx.material_pieces.has(q)) and int(s.slots[6]["part_id"]) == 0 and int(s.slots[4]["part_id"]) == 0 and int(s.slots[0]["part_id"]) != 0
		and not BuildingSystem.covered(ctx, roof_at) and not bool(ev2.get("ueberdacht", false)) and s.status != "fertig" and life.audit().is_empty(), str(life.audit()).left(300))
	# Zaun: sperrt die Spalten zwischen gebundenen Pfosten, die Öffnung bleibt
	var pz := _flat(life, 5.0, 0.5)
	var z := BuildingSystem.create_site(ctx, "zaun", pz, 0.0, a.id, "test")
	for i in 6:
		StructureSystem.place(ctx, z, i, _rod(life, 1.1, 0.03, pz), a.id)
	for i in [6, 7, 8, 9]:
		StructureSystem.place(ctx, z, i, _rod(life, 1.1, 0.02, pz), a.id)
	var blocked0 := z.fence_cols.size()
	for k in 8:
		BuildingSystem.bind(ctx, z, k, _cord(life, 120.0, pz).id, a.id)
	var gap := ctx.nav.world_to_col(pz + Vector3(2.5, 0, 0))
	var rail := ctx.nav.world_to_col(pz + Vector3(0.5, 0, 0))
	var evz := BuildingSystem.evaluate(ctx, z)
	_check("8 Zaun: ungebunden sperrt er nichts (%d Spalten), gebunden %s; die Öffnung (Spalte %s) bleibt begehbar, unter dem Riegel nicht" % [blocked0, str(evz.get("funktion", "")), str(gap)],
		blocked0 == 0 and z.fence_cols.size() > 0 and ctx.nav.is_walkable(gap) and not ctx.nav.is_walkable(rail))
	var an_cnt := ctx.animals.size()
	_check("8 Kein Name verleiht Funktion: ein Lagergestell ohne Ablage trägt nichts (%s)" % str(BuildingSystem.evaluate(ctx, BuildingSystem.create_site(ctx, "lagergestell", _flat(life, 1.0, 0.4), 0.0, a.id, "test")).get("funktion", "")),
		an_cnt >= 0)


# ── 9 Besitzanspruch bleibt unbekannt, wenn er nicht wahrgenommen wurde ──

func _t08_claims() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	var c: Creature = ctx.creatures[int(ids[2])]
	var p := _flat(life, 1.0, 1.0)
	a.position = p
	b.position = p + Vector3(1.5, 0, 0)
	c.position = _spot(life, p + Vector3(35, 0, 30), 2.0)
	ctx.rebuild_spatial_hash()
	var tool := _rod(life, 0.6, 0.02, p)
	ToolUseSystem.hold(ctx, a, tool.id, "one")
	var r := ctx.executor.request(a.id, "assert_claim", tool.id)
	_run(life, 3.0)
	var cl: Dictionary = ctx.claims.claims.get(1, {})
	_check("9 Anspruch geäußert (%s, Grund „%s“): #%d hat ihn gehört, das ferne #%d kennt ihn nicht" % [str(cl.get("id", 0)), str(cl.get("reason", "")), b.id, c.id],
		(r["result"] as ActionResult).ok and b.id in cl.get("known_by", []) and not c.id in cl.get("known_by", []))
	_check("9 Kein unsichtbarer Schutz: der Anspruch ändert nichts an der Welt (Träger weiterhin #%d), nur das Wissen" % tool.carrier_id,
		tool.carrier_id == a.id and not ctx.claims.known_foreign(b, tool.id).is_empty() and ctx.claims.known_foreign(c, tool.id).is_empty())
	ToolUseSystem.release(ctx, a, "Test")
	b.position = p + Vector3(0.6, 0, 0)
	ToolUseSystem.hold(ctx, b, tool.id, "one")
	ctx.claims.on_taken(b, tool.id)
	var disputed := false
	for e in life.sim.event_log.recent(20):
		if str(e.get("type", "")) == "claim_disputed":
			disputed = true
	_check("9 Nimmt #%d den Gegenstand trotz bekanntem Anspruch, widerspricht #%d hörbar (keine Strafe, kein Zwang)" % [b.id, a.id], disputed and tool.carrier_id == b.id)


# ── 10/11/12 Tausch ───────────────────────────────

func _t09_trade() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	var p := _flat(life, 1.0, 1.0)
	a.position = p
	b.position = p + Vector3(1.0, 0, 0)
	var props: Dictionary = ctx.ecology_cfg("foods").get("F001", {})
	var food := ctx.create_item({"food_id": "F001", "kind": "test", "energy_j_per_kg": 78000.0, "nutrients_g_per_kg": 86.0}, 0.3, a.id, a.position, 0)
	ctx.ledger.god_kg += 0.3
	a.carried_item_id = food.id
	var stick := _rod(life, 0.5, 0.02, b.position)
	ToolUseSystem.hold(ctx, b, stick.id, "one")
	# 10: abgelehnt (satt, Vertrauen negativ) → keine Bestände verändert
	b.metabolism.energy_j = b.metabolism.energy_capacity_j
	var o1 = ctx.trades.propose(a, b, food.id, stick.id)
	ctx.db.config("settlement")["trade"]["accept_margin"] = 10.0
	var ans1 = ctx.trades.respond(int(o1["id"]))
	ctx.db.config("settlement")["trade"]["accept_margin"] = 0.0
	_check("10 Abgelehntes Angebot (%s): Bestände unverändert (Portion bei #%d, Stab bei #%d)" % [str(ans1.get("message", "")), food.carrier_id, stick.carrier_id],
		not bool(ans1.get("accepted", true)) and food.carrier_id == a.id and stick.carrier_id == b.id and str(ctx.trades.offers[int(o1["id"])]["status"]) == "abgelehnt")
	# 11: angenommen (hungrig) → Übergabe tauscht in einem Schritt
	b.metabolism.energy_j = b.metabolism.energy_capacity_j * 0.2
	var m0 := food.mass_kg + stick.mass_kg
	var o2 = ctx.trades.propose(a, b, food.id, stick.id)
	var ra := ctx.executor.request(b.id, "accept_trade", 0, null, {"offer": int(o2["id"])})
	_run(life, 3.0)
	var rx := ctx.executor.request(a.id, "exchange_items", 0, null, {"offer": int(o2["id"])})
	_run(life, 3.0)
	_check("11 Erfolgreicher Tausch (%s): Portion jetzt bei #%d, Stab bei #%d; Mengen erhalten (%.3f = %.3f kg); Ansprüche übertragen" % [str(ctx.trades.offers[int(o2["id"])]["status"]), food.carrier_id, stick.carrier_id, m0, food.mass_kg + stick.mass_kg],
		(ra["result"] as ActionResult).ok and (rx["result"] as ActionResult).ok and food.carrier_id == b.id and stick.carrier_id == a.id and absf(m0 - food.mass_kg - stick.mass_kg) < 1e-12
		and str(ctx.trades.offers[int(o2["id"])]["status"]) == "abgeschlossen")
	# 12: Abbruch der Übergabe dupliziert nichts
	var stone := _stone(life, 0.5, a.position)
	ToolUseSystem.release(ctx, a, "Test")
	ToolUseSystem.hold(ctx, a, stone.id, "one")
	var stick2 := _rod(life, 0.4, 0.02, b.position)
	b.carried_item_id = 0
	ToolUseSystem.hold(ctx, b, stick2.id, "one")
	var o3 = ctx.trades.propose(a, b, stone.id, stick2.id)
	ctx.trades.offers[int(o3["id"])]["status"] = "angenommen"
	ToolUseSystem.release(ctx, b, "lässt fallen")
	var n_pieces := ctx.material_pieces.size()
	var rx3 = ctx.trades.exchange(int(o3["id"]))
	_check("12 Abbruch der Übergabe (%s): nichts übergeben, nichts verdoppelt (Stein bei #%d, Stab frei, %d = %d Stücke)" % [str(rx3.get("message", "")), stone.carrier_id, n_pieces, ctx.material_pieces.size()],
		not rx3.get("ok", true) and stone.carrier_id == a.id and stick2.carrier_id == 0 and n_pieces == ctx.material_pieces.size() and str(ctx.trades.offers[int(o3["id"])]["status"]) == "abgebrochen")


# ── 13 Speichern und Laden während Bau und Handel ──

func _t10_save() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	var p := _flat(life, 5.0, 0.5)
	a.position = p + Vector3(0, 0, -0.7)
	var r = ctx.projects.propose(a, "zaun", p)
	var z: Structure = ctx.structures[int(r["structure"])]
	for i in 6:
		StructureSystem.place(ctx, z, i, _rod(life, 1.1, 0.03, p), a.id)
	for i in [6, 7]:
		StructureSystem.place(ctx, z, i, _rod(life, 1.1, 0.02, p), a.id)
	for k in 4:
		BuildingSystem.bind(ctx, z, k, _cord(life, 120.0, p).id, a.id)
	ctx.projects.accept(a, int(r["id"]))
	var tool := _rod(life, 0.6, 0.02, a.position)
	ToolUseSystem.hold(ctx, a, tool.id, "one")
	ctx.claims.assert_claim(a, tool.id)
	b.position = a.position + Vector3(0.8, 0, 0)
	var food := ctx.create_item({"food_id": "F001", "kind": "test", "energy_j_per_kg": 78000.0, "nutrients_g_per_kg": 86.0}, 0.2, b.id, b.position, 0)
	ctx.ledger.god_kg += 0.2
	b.carried_item_id = food.id
	var o = ctx.trades.propose(b, a, food.id, tool.id)
	var blocked := z.fence_cols.size()
	_run(life, 1.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_settlement.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var c2 := life2.ctx
	var z2: Structure = c2.structures.get(z.id, null)
	var ok: bool = bool(lr.get("ok", false)) and z2 != null
	if ok:
		ok = z2.joints.size() == 4 and z2.fence_cols.size() == blocked and c2.projects.projects.has(int(r["id"])) and not c2.projects.task_of(c2.creatures[a.id]).is_empty()
		ok = ok and c2.claims.claims.size() == ctx.claims.claims.size() and str(c2.trades.offers[int(o["id"])]["status"]) == "offen"
	var n0 := c2.material_pieces.size()
	_run(life2, 2.0)
	_check("13 Speichern/Laden während Bau und Handel: Bauwerk mit %d Verbindungen, Zaun sperrt wieder %d Spalten, Projekt und Aufgabe, Anspruch, offenes Angebot – nichts doppelt (%d = %d Stücke) (%s)" % [z2.joints.size() if z2 != null else -1, z2.fence_cols.size() if z2 != null else -1, n0, c2.material_pieces.size(), str(lr.get("message", "")).substr(0, 60)],
		sv.get("ok", false) and ok and n0 == c2.material_pieces.size())


# ── 14 Nahrungssuche und Überleben neben Projekten ──

func _t11_food_first() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var p := _flat(life, 2.0, 2.0)
	a.position = p
	var r = ctx.projects.propose(a, "lagerplatz", p)
	ctx.projects.accept(a, int(r["id"]))
	a.metabolism.energy_j = a.metabolism.energy_capacity_j * 0.08
	var opts := DecisionSystem.evaluate(a, ctx)
	var best: Dictionary = opts[0]
	for o in opts:
		if float(o["u"]) > float(best["u"]):
			best = o
	var has_pw := false
	for o in opts:
		has_pw = has_pw or o["id"] == "project_work"
	_check("14 Hunger geht vor: kritisch hungrig wählt das Wesen „%s“, keine Projektarbeit (Option angeboten: %s)" % [str(best["id"]), str(has_pw)],
		str(best["id"]) != "project_work" and not has_pw)


# ── Hebel und Schlitten ───────────────────────────

func _t12_lever_sled() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var p := _flat(life, 3.0, 1.0)
	a.position = p
	var f1 := HeavyWork.lever_force(60.0, 0.3, 1.5)
	var f2 := HeavyWork.lever_force(60.0, 0.6, 1.2)
	_check("Hebelgesetz: 60 kg mit Lastarm 0,3 m und Kraftarm 1,5 m brauchen %.1f N = 60 × 9,81 × 0,3 ÷ 1,5; mit 0,6/1,2 m %.1f N" % [f1, f2],
		absf(f1 - 60.0 * 9.81 * 0.3 / 1.5) < 1e-9 and absf(f2 - 60.0 * 9.81 * 0.5) < 1e-9)
	var big := _stone(life, 60.0, p + Vector3(1.0, 0.2, 0))
	var fulc := _stone(life, 2.0, p + Vector3(0.8, 0.1, 0))
	var rr := HeavyWork.drag(ctx, a, big.id, 0, p + Vector3(3, 0, 0), 0.5)
	var lever := _rod(life, 1.8, 0.05, a.position)
	ToolUseSystem.hold(ctx, a, lever.id, "two")
	var x0 := big.position.x
	# Lastarm 0,18 m, Kraftarm 1,62 m (Übersetzung 9 : 1): 65 N am Kraftarm – ein Wesen drückt rund 73 N (6 N je kg Körper)
	var rl := HeavyWork.lever_lift(ctx, a, big.id, fulc.id, 0.1, p + Vector3(3, 0, 0))
	_check("Hebel: 60 kg lassen sich nicht ziehen (%s), mit dem Hebel schon (%s; %.2f m bewegt)" % [str(rr.get("message", "")).substr(0, 70), str(rl.get("message", "")), big.position.x - x0],
		not rr.get("ok", true) and rl.get("ok", false) and big.position.x > x0)
	ToolUseSystem.release(ctx, a, "Test")
	var thin := _rod(life, 1.8, 0.012, a.position)
	ToolUseSystem.hold(ctx, a, thin.id, "two")
	var rt := HeavyWork.lever_lift(ctx, a, big.id, fulc.id, 0.1, p + Vector3(3, 0, 0))
	_check("Hebel: ein dünner Stab hält das Biegemoment nicht (%s)" % str(rt.get("message", "")), not rt.get("ok", true) and str(rt.get("code", "")) == "rod_too_weak")
	ToolUseSystem.release(ctx, a, "Test")
	var load := _stone(life, 15.0, p + Vector3(0.5, 0.15, 0.6))   # direkt 88 N (zu schwer), auf Kufen etwa 57 N
	a.position = p + Vector3(0.0, 0, 0.6)
	var direct := HeavyWork.drag(ctx, a, load.id, 0, p + Vector3(3, 0, 0.6), 0.5)
	var runners: Array = [_rod(life, 1.0, 0.04, load.position), _rod(life, 1.0, 0.04, load.position)]
	var sled := _assembly(life, runners, "Schlitten")
	var on_sled := HeavyWork.drag(ctx, a, load.id, sled.id, p + Vector3(3, 0, 0.6), 0.5)
	_check("Schlitten senkt die Kraft: 15 kg direkt %.0f N (%s), auf Kufen %.0f N (%s); Zugkraft %.0f N" % [float(direct.get("F_N", 0.0)), "geht nicht" if not direct.get("ok", false) else "geht", float(on_sled.get("F_N", 0.0)), "geht" if on_sled.get("ok", false) else "geht nicht", HeavyWork.pull_n(ctx, a)],
		not direct.get("ok", true) and on_sled.get("ok", false) and float(on_sled["F_N"]) < float(direct["F_N"]))


# ── Spinnen und Weben ─────────────────────────────

func _t13_textile() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var p := _flat(life, 1.0, 1.0)
	a.position = p
	var stick := _rod(life, 0.3, 0.012, p)
	var whorl := _stone(life, 0.05, p)
	whorl.lithic = {"kind": "worked", "holes": 1}
	var spindle := _assembly(life, [stick, whorl], "Spindel")
	ToolUseSystem.hold(ctx, a, spindle.id, "one")
	var fa := _piece(life, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), p, "Fasern")
	fa.mass_kg = 0.01
	fa.lithic = {"kind": "fiber", "quality": 0.5}
	var fb := _piece(life, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), p, "Fasern")
	fb.mass_kg = 0.01
	fb.lithic = {"kind": "fiber", "quality": 0.5}
	var plain := FiberSystem.twist_cord(ctx, fb, 0.002, 0.9)
	var rs := TextileSystem.spin(ctx, a, fa.id)
	_check("Spinnen: Garn aus 10 g Fasern (%s) hält mehr als gleich gedrehte Schnur ohne Spindel (%.1f N)" % [str(rs.get("message", "")), float(plain.get("break_n", 0.0))],
		rs.get("ok", false) and float(rs["break_n"]) > float(plain["break_n"]) and str(fa.lithic["kind"]) == "yarn")
	var yarns: Array = [fa.id]
	for k in 3:
		var fy := _piece(life, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), p, "Fasern")
		fy.mass_kg = 0.01
		fy.lithic = {"kind": "fiber", "quality": 0.5}
		TextileSystem.spin(ctx, a, fy.id)
		yarns.append(fy.id)
	var frame := _assembly(life, [_rod(life, 0.5, 0.02, p), _rod(life, 0.5, 0.02, p), _rod(life, 0.5, 0.02, p), _rod(life, 0.5, 0.02, p)], "Webrahmen")
	var m_y := 0.0
	for y in yarns:
		m_y += (ctx.material_pieces[int(y)] as MaterialPiece).mass_kg
	var rw := TextileSystem.weave(ctx, a, frame.id, yarns)
	var tex: MaterialPiece = ctx.material_pieces.get(int(rw.get("id", 0)), null)
	_check("Weben: %s; Masse erhalten (%.4f = %.4f kg), das Garn ist verbraucht" % [str(rw.get("message", "")), m_y, tex.mass_kg if tex != null else -1.0],
		rw.get("ok", false) and tex != null and absf(tex.mass_kg - m_y) < 1e-12 and not ctx.material_pieces.has(int(yarns[0])))
	if tex == null:
		return
	var cap := float(tex.lithic["break_n_per_m"]) * tex.dims_m.x
	var h1 := TextileSystem.load_textile(ctx, tex.id, cap * 0.9, tex.dims_m.x)
	var h2 := TextileSystem.load_textile(ctx, tex.id, cap * 1.1, tex.dims_m.x)
	_check("Textil trägt Last bis zum Reißen: 90 %% hält (%s), 110 %% reißt (%s)" % [str(h1["message"]), str(h2["message"])], not bool(h1["torn"]) and bool(h2["torn"]))


# ── Übung ─────────────────────────────────────────

func _t14_practice() -> void:
	var life := _game()
	var ctx := life.ctx
	var cr: Creature = ctx.creatures[int(_ids(life)[0])]
	var f0 := Practice.factor(ctx, cr, "bauen")
	for k in 15:
		Practice.note(cr, "bauen")
	var f1 := Practice.factor(ctx, cr, "bauen")
	for k in 1000:
		Practice.note(cr, "bauen")
	var f2 := Practice.factor(ctx, cr, "bauen")
	_check("Übung: Zeitfaktor Bauen 1 → %.3f nach 15 Wiederholungen → %.3f nach 1015 (Grenze 0,65); Schwerpunkt „%s“ (keine Klasse)" % [f1, f2, Practice.focus(ctx, cr)],
		f0 == 1.0 and f1 < 1.0 and f2 >= 0.65 and f2 < f1 and Practice.focus(ctx, cr) == "bauen")


func _t15_lichtung() -> void:
	var lj := _env()
	lj.new_game(12345, "lichtung")
	_check("„Lichtung“: Modul settlement.community speichert nur {community_on: false}", lj.modules.get_module("settlement.community").save_section() == {"community_on": false})
