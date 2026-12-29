class_name TestAnimals
extends RefCounted
## Abnahmetests Alpha 1.9 – Tiere, Jagd, tierische Werkstoffe (Plan: docs/plan_alpha_1_9.md).
## Die Datei wächst mit jedem Arbeitspaket. AP1: Akteursbasis, ein Pflanzenfresser vollständig (Weiden, Fressen,
## Stoffwechsel, Flucht, Fortpflanzung, Wachstum, Tod), Modul und Spielstand. AP2: Jagd unter Tieren, Kadaver, Aas, Zerfall.
## AP5: Wesen und Tiere (Gefahr, Flucht, Jagd mit Wurf und Stoß, Zerlegen mit der Schneide, Fleisch essen).
## AP6: tierische Werkstoffe (Knochen spalten, Ahle, Nadel, Picke, Haut schaben, Sehnenschnur, Nähen, Körperhülle).
## AP7: Bogen (Federmodell), Merkmale von Tieren über das Wurzelbeet. AP4: Herden in der Fernsimulation.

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
	for f in [_t01_actor_base, _t02_species, _t03_body, _t04_graze, _t05_feed_reserve, _t06_autonomous, _t07_flee, _t08_reproduction,
			_t09_growth_stage, _t10_death_carcass, _t11_hunt, _t12_save, _t13_creature_flee, _t14_creature_hunt, _t15_butcher,
			_t16_bone_tools, _t17_hide_garment, _t18_bow, _t19_animal_traits, _t20_herds, _t21_all_playable, _t22_predators_and_creatures, _t23_animal_parts, _t24_copper_tree, _t25_performance, _t26_no_way, _t27_winter_fodder, _t28_migration, _t29_balance]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Tier-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		f.call()
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Tiere] " + name, "ok": ok, "detail": detail})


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


## „Lichtung im Jahreslauf“ (Profil kreislauf, ohne Startbestand an Tieren); Tiere werden von Hand gesetzt.
func _game(behavior: bool = false) -> LifeSimulation:
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	for cid in life.ctx.creatures:
		(life.ctx.creatures[cid] as Creature).behavior_enabled = behavior
	life.ctx.animals_sys.enabled = true
	return life


func _animal(life: LifeSimulation, key: String, pos: Vector3, stage: int = 0, size: float = 1.0, sex: String = "f", energy: float = 0.6) -> Animal:
	var ctx := life.ctx
	var col := ctx.nav.world_to_col(pos)
	pos.y = ctx.nav.ground_y(col)
	var a: Animal = ctx.animals_sys.make_animal(key, stage, size, {"size_factor": 1.0, "speed_factor": 1.0}, pos, sex, 777 + ctx.animals.size(), energy)
	ctx.animals_sys.book["start_kg"] += a.mass_kg
	return a


## Ebene, begehbare Bahn der Länge len_m entlang +x (gleiche Bodenhöhe), für Schuss- und Wurfprüfungen.
func _flat_lane(life: LifeSimulation, len_m: float) -> Vector3:
	var ctx := life.ctx
	for k in 600:
		var p := Vector3(3.0 + float(k % 30) * 1.0, 0, 3.0 + float(k / 30) * 1.0)
		var c0 := ctx.nav.world_to_col(p)
		if not ctx.nav.in_bounds(c0) or not ctx.nav.is_walkable(c0):
			continue
		var g0 := ctx.nav.ground_y(c0)
		var ok := true
		var x := 0.0
		while x <= len_m + 0.6 and ok:
			var c := ctx.nav.world_to_col(p + Vector3(x, 0, 0))
			if not ctx.nav.in_bounds(c) or not ctx.nav.is_walkable(c) or absf(ctx.nav.ground_y(c) - g0) > 0.01:
				ok = false
			x += 0.25
		if ok:
			var cc := ctx.nav.col_center(c0)
			cc.y = g0
			return cc
	return _free_spot(life, Vector3(5, 0, 5), 1.0)


## Wesen in eine Ecke stellen (Tiere fliehen sonst vor ihnen) – nur für Prüfungen, die ein Tier allein betrachten.
func _clear_creatures(life: LifeSimulation) -> void:
	var ctx := life.ctx
	var corner := _free_spot(life, Vector3(1.5, 0, 1.5), 1.0)
	for cid in ctx.creatures:
		(ctx.creatures[cid] as Creature).position = corner
		(ctx.creatures[cid] as Creature).behavior_enabled = false
	ctx.rebuild_spatial_hash()


## Futter während einer Wartezeit (zählt als gefressen): je Spielstunde so viel Blätter, dass der Speicher voll bleibt.
func _run_fed(life: LifeSimulation, seconds: float, fed: Array) -> void:
	var t := 0.0
	var step := 25.0
	while t < seconds:
		_run(life, minf(step, seconds - t))
		t += step
		for x in fed:
			var a: Animal = x
			if a.alive and a.metabolism.energy_fraction() < 0.95:
				var need := (a.metabolism.energy_capacity_j - a.metabolism.energy_j) / (0.6 * 60000.0)
				life.ctx.animals_sys.digest(a, need, life.ctx.animals_sys.leaf_props(), "plant")


func _run(life: LifeSimulation, seconds: float) -> void:
	var n := int(seconds / DT)
	for i in n:
		life.step(DT)


func _free_spot(life: LifeSimulation, near: Vector3, r: float) -> Vector3:
	var ctx := life.ctx
	for k in 200:
		var p := near + Vector3(cos(k * 2.399) * r * (0.3 + 0.7 * float(k % 7) / 7.0), 0, sin(k * 2.399) * r * (0.3 + 0.7 * float(k % 7) / 7.0))
		var c := ctx.nav.world_to_col(p)
		if ctx.nav.in_bounds(c) and ctx.nav.is_walkable(c) and ctx.terrain.water_depth_m(c.x, c.y) <= 0.0:
			return ctx.nav.col_center(c)
	return near


# ── Z1 Akteursbasis ───────────────────────────────

func _t01_actor_base() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var a := _animal(life, "grasfresser", _free_spot(life, cr.position + Vector3(4, 0, 0), 2.0))
	_check("Z1 Wesen und Tier sind Akteure derselben Basis; ctx.actor findet beide (%s, %s)" % [cr.actor_kind(), a.actor_kind()],
		cr is Actor and a is Actor and ctx.actor(cr.id) == cr and ctx.actor(a.id) == a and ctx.creature(a.id) == null)
	var r1 := ctx.executor.dry_run(a.id, "pick_up", ctx.foods.keys()[0] if not ctx.foods.is_empty() else 0)
	var r2 := ctx.executor.dry_run(cr.id, "graze", 0, null, {"plant": 1})
	var r3 := ctx.executor.request(a.id, "move_to", 0, a.position + Vector3(1.0, 0, 0))
	_check("Z1 Handlungen je Akteur: Tier darf nicht „aufnehmen“ (%s), Wesen nicht „weiden“ (%s); beide gehen über denselben Executor (%s)" % [r1.code, r2.code, str((r3["result"] as ActionResult).ok)],
		r1.code == "not_for_actor" and r2.code == "not_for_actor" and (r3["result"] as ActionResult).ok)
	_run(life, 3.0)
	_check("Z1 Das Tier bewegt sich mit der gemeinsamen Fortbewegung (%.2f m)" % float(a.stats.get("distance_m", 0.0)), float(a.stats.get("distance_m", 0.0)) > 0.5)


# ── Z2 Arten und Startbestand ────────────────────

func _t02_species() -> void:
	var cfg: Dictionary = db.config("animals")
	var sp: Dictionary = cfg.get("species", {})
	var counts := {"spielbar": 0, "darstellbar": 0, "importiert": 0}
	var excel_n := 0
	for k in sp:
		counts[str(sp[k]["status"])] = int(counts.get(str(sp[k]["status"]), 0)) + 1
		excel_n += (sp[k]["excel_family"] as Array).size()
	var fungi_open := true
	for k in sp:
		if str(sp[k]["diet"]) == "pilzwesen" and (str(sp[k]["status"]) != "importiert" or str(sp[k].get("open", "")) == ""):
			fungi_open = false
	_check("Z2 Arten aus der Excel: %d Familien mit %d Einträgen (spielbar %d, darstellbar %d, importiert %d); Pilzwesen ausdrücklich offen" % [sp.size(), excel_n, counts["spielbar"], counts["darstellbar"], counts["importiert"]],
		excel_n == 106 and fungi_open and int(counts["spielbar"]) > 0)
	var gs: Dictionary = sp["grasfresser"]
	_check("Z2 Stufen aus der Excel-Familie (Grasfresser: %s), höchstens 10" % str((gs["stages"] as Array).map(func(s): return s["excel"])),
		(gs["stages"] as Array).size() == 3 and str(gs["stages"][0]["excel"]) == "KR049" and float(gs["stages"][2]["size_cm"]) == 268.0)
	var life := _env()
	life.new_game(4242, "seenland")
	var ctx := life.ctx
	var by := {}
	var only_playable := true
	for id in ctx.animals:
		var a: Animal = ctx.animals[id]
		by[a.species_id] = int(by.get(a.species_id, 0)) + 1
		if not ctx.animals_sys.playable(a.species_id):
			only_playable = false
	_check("Z2 Seenland: Startbestand %d Tiere (%s), nur spielbare Arten, Massenbilanz geschlossen" % [ctx.animals.size(), str(by)],
		ctx.animals.size() > 10 and only_playable and absf(float(ctx.animals_sys.balance()["mass_err"])) < 1e-6)
	var lj := _env()
	lj.new_game(12345, "lichtung")
	_check("Z2 Lichtung: keine Tiere, Abschnitt nur {animals_on: false}", lj.ctx.animals.is_empty() and lj.modules.get_module("ecology.animals").save_section() == {"animals_on": false})


# ── Z3 Körper ────────────────────────────────────

func _t03_body() -> void:
	var life := _game()
	var ctx := life.ctx
	var a := _animal(life, "grasfresser", _free_spot(life, Vector3(10, 0, 10), 3.0))
	var m := a.plan.total_mass(ctx.sim.materials)
	_check("Z3 Vierbeiner aus BodyPlan: %d Teile, Masse %.2f kg = Modellvolumen × 1.059,7 kg/m³ (Tiergewebe); geht" % [a.plan.parts.size(), m],
		absf(m - a.mass_kg) < 1e-9 and a.caps.get("can_walk", false) and a.plan.is_present("leg_fl_lower") and m > 5.0 and m < 40.0)
	a.plan.remove_part("leg_fl_upper", "Test")
	ctx.animals_sys.refresh(a)
	var three := bool(a.caps.get("can_walk", false))
	var loco3 := float(a.caps.get("locomotion", 0.0))
	a.plan.remove_part("leg_hr_upper", "Test")
	ctx.animals_sys.refresh(a)
	_check("Z3 Mit drei Beinen geht es noch (langsamer: Fortbewegung %.2f statt 1), mit zwei nicht (%s)" % [loco3, str(a.caps.get("walk_reason", ""))],
		three and loco3 > 0.5 and loco3 < 1.0 and not a.caps.get("can_walk", true))


# ── Z4 Weiden ────────────────────────────────────

func _t04_graze() -> void:
	var life := _game()
	var ctx := life.ctx
	var eco: EcologySystem = ctx.ecology
	# die blattreichste Gras- oder Krautpflanze (beim Spielbeginn im Frühling sind die Blätter klein; GrazeAction verlangt ≥ 5 g)
	var grass: Plant = null
	for pid in eco.plants:
		var pl: Plant = eco.plants[pid]
		if pl.alive() and str(eco.species(pl.species).get("form", "")) in ["gras", "kraut"] and (grass == null or pl.leaf > grass.leaf):
			grass = pl
	if grass == null or grass.leaf < 0.005:
		_check("Z4 Gras oder Kraut mit Blättern auf der Lichtung im Jahreslauf", false)
		return
	_clear_creatures(life)   # Wesen in der Nähe verscheuchen das Tier (Flucht bricht das Weiden ab)
	var a := _animal(life, "grasfresser", grass.position + Vector3(0.3, 0, 0), 0, 1.0, "f", 0.3)
	var leaf0 := grass.leaf
	var e0 := a.metabolism.energy_j
	var eb0 := eco.balance(ctx.foods)
	var r := ctx.executor.request(a.id, "graze", 0, null, {"plant": grass.id})
	_run(life, 8.0)
	var eb := eco.balance(ctx.foods)
	var took := leaf0 - grass.leaf
	_check("Z4 Weiden (%s): %.0f g Blätter von %s weg (Pflanze wächst nebenher), als Abfuhr gebucht (abgeweidet %.4f kg = vom Tier gefressen); beide Ökosystem-Bilanzen geschlossen (%.10f / %.10f)" % [(r["result"] as ActionResult).message, took * 1000.0, grass.species, float(eco.book["grazed_dm"]), float(eb["dm_err"]), float(eb["n_err"])],
		(r["result"] as ActionResult).ok and took > 0.0 and float(eco.book["grazed_dm"]) > 0.0 and absf(float(eco.book["grazed_dm"]) - float(ctx.animals_sys.book["grazed_dm"])) < 1e-12
		and absf(float(eb["dm_err"])) < 1e-6 and absf(float(eb["n_err"])) < 1e-7)
	_check("Z4 Das Tier hat Energie gewonnen (%.0f → %.0f J), Kot in den Boden (%.4f kg Trockenmasse, gebucht); Energiebilanz des Tiers geschlossen" % [e0, a.metabolism.energy_j, float(eco.book.get("dung_dm", 0.0))],
		a.metabolism.energy_j > e0 and float(eco.book.get("dung_dm", 0.0)) > 0.0 and absf(a.metabolism.energy_balance_error()) < 1e-6)


# ── Z5 Fressen an einer Quelle: Reservierung, Nahrungsbilanz ──

func _t05_feed_reserve() -> void:
	var life := _game()
	var ctx := life.ctx
	var f: FoodSource = null
	for fid in ctx.foods:
		var ff: FoodSource = ctx.foods[fid]
		if ff.food_id == "F001" and ff.available_kg() > 0.05:
			f = ff
			break
	if f == null:
		for fid in ctx.foods:
			var ff2: FoodSource = ctx.foods[fid]
			if ff2.available_kg() > 0.05:
				f = ff2
				break
	var key := "samenfresser" if f.food_id == "F001" else ("beerenesser" if f.food_id == "N001" else "wurzelfresser")
	var a1 := _animal(life, key, f.position + Vector3(0.3, 0, 0), 0, 1.0, "f", 0.3)
	var a2 := _animal(life, key, f.position + Vector3(-0.3, 0, 0), 0, 1.0, "m", 0.3)
	f.amount_kg = 0.15
	var l0 := ctx.ledger.balance_error(ctx)
	var r1 := ctx.executor.request(a1.id, "feed", f.id)
	var r2 := ctx.executor.request(a2.id, "feed", f.id)
	_run(life, 6.0)
	_check("Z5 Zwei Tiere an derselben Quelle (%.2f kg): das zweite bekommt nur, was nicht reserviert ist (%s / %s); kein Bissen doppelt" % [0.15, (r1["result"] as ActionResult).message, (r2["result"] as ActionResult).message],
		(r1["result"] as ActionResult).ok and not (r2["result"] as ActionResult).ok and f.amount_kg >= -1e-12)
	_check("Z5 Nahrungsbilanz geschlossen mit dem Posten „von Tieren gefressen“ (%.3f kg; Fehler %.10f)" % [ctx.ledger.animal_eaten_kg, ctx.ledger.balance_error(ctx)],
		ctx.ledger.animal_eaten_kg > 0.0 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)


# ── Z6 Selbstständig: Hunger → Suche → Weiden ────

func _t06_autonomous() -> void:
	var life := _game()
	var ctx := life.ctx
	_clear_creatures(life)
	var a := _animal(life, "grasfresser", _free_spot(life, Vector3(16, 0, 16), 6.0), 0, 1.0, "f", 0.2)
	var e0 := float(a.book["eaten_kg"])
	_run(life, 60.0)
	_check("Z6 Hungriges Tier (Hunger %.0f %%) sucht und weidet selbst: %.0f g gefressen in 60 s, Zustand „%s“ (%s)" % [a.metabolism.hunger() * 100.0, (float(a.book["eaten_kg"]) - e0) * 1000.0, a.behavior_state, a.behavior_reason],
		float(a.book["eaten_kg"]) > e0)


# ── Z7 Flucht ────────────────────────────────────

func sys_hash(ctx: LifeContext) -> void:
	ctx.rebuild_spatial_hash()
	(ctx.animals_sys as AnimalSystem).rebuild_hash()


func _t07_flee() -> void:
	var life := _game()
	var ctx := life.ctx
	_clear_creatures(life)
	var p := _free_spot(life, Vector3(16, 0, 16), 3.0)
	var prey := _animal(life, "grasfresser", p, 0, 1.0, "f", 0.9)
	var wolf := _animal(life, "schattenwolf", _free_spot(life, p + Vector3(4, 0, 0), 1.0), 0, 1.0, "m", 0.9)
	wolf.behavior_enabled = false
	var d0 := ctx.distance_xz(prey.position, wolf.position)
	_run(life, 6.0)
	_check("Z7 Pflanzenfresser sieht einen Fleischfresser in %.1f m und flieht: jetzt %.1f m, Zustand „%s“ (%s)" % [d0, ctx.distance_xz(prey.position, wolf.position), prey.behavior_state, prey.behavior_reason],
		ctx.distance_xz(prey.position, wolf.position) > d0 + 1.0 and str(prey.behavior_reason).contains("Jäger"))
	# mit dem Rücken zum Wasser: der gerade Fluchtweg endet im See – das Tier weicht seitlich aus, statt gegen das Wasser anzulaufen
	life = _env()
	life.new_game(12345, "seenland")
	ctx = life.ctx
	_clear_creatures(life)
	for id in ctx.animals_sys.living_ids().duplicate():
		ctx.animals_sys.leave(ctx.animals[id], "Testaufbau")
	var nav := ctx.nav
	var spot := Vector3.INF
	var into := Vector2.ZERO
	for z in range(24, nav.d - 24, 2):
		for x in range(24, nav.w - 24, 2):
			var c := Vector2i(x, z)
			if spot != Vector3.INF or not nav.is_walkable(c) or ctx.terrain.water_depth_m(x, z) > 0.0:
				continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var ok := true
				for k in range(2, 22):
					for q in [-2, 0, 2]:
						ok = ok and not nav.is_walkable(c + o * k + Vector2i(o.y, o.x) * int(q))
				var land: Vector2i = c - o * 8
				if ok and nav.is_walkable(land) and bool(nav.find_path(c, land, 0.5)["ok"]):
					spot = nav.col_center(c)
					into = Vector2(o)
	if spot == Vector3.INF:
		_check("Z7 Prüfstelle am Ufer gefunden", false)
		return
	prey = _animal(life, "grasfresser", spot, 0, 1.0, "f", 0.9)
	wolf = _animal(life, "schattenwolf", nav.col_center(nav.world_to_col(spot - Vector3(into.x, 0, into.y) * 3.0)), 0, 1.0, "m", 0.9)
	wolf.behavior_enabled = false
	sys_hash(ctx)
	var n0 := ctx.executor.history.size()
	var d1 := ctx.distance_xz(prey.position, wolf.position)
	_run(life, 8.0)
	var failed := 0
	for h in ctx.executor.history:
		if int(h["actor"]) == prey.id and str(h["status"]) == "failed" and float(h["t"]) > ctx.now() - 8.0:
			failed += 1
	_check("Z7 Mit dem Rücken zum Wasser weicht es seitlich aus: %.1f → %.1f m vom Jäger, %d vergebliche Wege" % [d1, ctx.distance_xz(prey.position, wolf.position), failed],
		ctx.distance_xz(prey.position, wolf.position) > d1 + 1.0 and failed <= 3, "%s %s %s" % [prey.behavior_state, prey.behavior_reason, str(prey.no_way)] + str(n0))


# ── Z8 Fortpflanzung ─────────────────────────────

func _t08_reproduction() -> void:
	var life := _game()
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	var p := _free_spot(life, Vector3(16, 0, 16), 3.0)
	var f := _animal(life, "grasfresser", p, 0, 1.0, "f", 1.0)
	var m := _animal(life, "grasfresser", p + Vector3(0.8, 0, 0), 0, 1.0, "m", 1.0)
	var j := _animal(life, "grasfresser", p + Vector3(-0.8, 0, 0), 0, 0.5, "m", 1.0)
	var rj := sys.mate(f, j)
	var low := _animal(life, "grasfresser", p + Vector3(0, 0, 0.8), 0, 1.0, "m", 0.3)
	var rl := sys.mate(f, low)
	_check("Z8 Voraussetzungen: ein Jungtier (%s) und ein hungriges Männchen (%s) paaren sich nicht" % [rj["message"], rl["message"]], not rj["ok"] and not rl["ok"])
	for x in [f, m, j, low]:
		x.behavior_enabled = false
	sys.cfg["reproduction"]["gestation_days"] = 0.3     # Prüfung der Logik, nicht der Dauer (Vorgabe 3 Spieltage)
	var r := sys.mate(f, m)
	var e0 := f.metabolism.energy_j
	var n0 := ctx.animals.size()
	var due := float(f.repro["pregnant_until"])
	_run_fed(life, due - ctx.now() + 0.5, [f, m, j, low])
	var kids: Array = []
	for id in ctx.animals:
		if (ctx.animals[id] as Animal).parents.has(f.id):
			kids.append(ctx.animals[id])
	var kmass := 0.0
	for k in kids:
		kmass += (k as Animal).mass_kg
	_check("Z8 Paarung (%s), nach der Tragzeit (in der Prüfung %.1f Spieltage) %d Junge, zusammen %.2f kg; die Mutter bezahlt die Masse mit Energie (Speicher −%.0f J)" % [r["message"], float(sys.cfg["reproduction"]["gestation_days"]), kids.size(), kmass, e0 - f.metabolism.energy_j],
		r["ok"] and kids.size() >= 1 and ctx.animals.size() == n0 + kids.size() and float(f.book["birth_j"]) >= kmass * 4500.0 and absf(float(sys.balance()["mass_err"])) < 1e-6)
	_check("Z8 Junge mit eigener ID, eigenen Genen und Abstammung (Eltern %s, Generation %d)" % [str((kids[0] as Animal).parents) if not kids.is_empty() else "-", (kids[0] as Animal).generation if not kids.is_empty() else -1],
		not kids.is_empty() and (kids[0] as Animal).parents == [f.id, m.id] and (kids[0] as Animal).generation == 1 and (kids[0] as Animal).size < 0.6)
	# technische Grenze: keine Geburt, nichts gelöscht
	sys.cfg["population"]["max_animals"] = sys.alive_count()
	f.repro["ready_t"] = 0.0
	f.metabolism.energy_j = f.metabolism.energy_capacity_j
	m.repro["ready_t"] = 0.0
	m.metabolism.energy_j = m.metabolism.energy_capacity_j
	var before := ctx.animals.size()
	var r2 := sys.mate(f, m)
	_check("Z8 Technische Grenze erreicht: keine Paarung (%s), gezählt (%d), kein Tier gelöscht (%d → %d)" % [r2["message"], int(sys.stats["births_blocked_technical"]), before, ctx.animals.size()],
		not r2["ok"] and int(sys.stats["births_blocked_technical"]) >= 1 and ctx.animals.size() == before)
	sys.cfg["population"]["max_animals"] = 400


# ── Z9 Wachstum und Stufen nur mit Ressourcen ────

func _t09_growth_stage() -> void:
	var life := _game()
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	var p := _free_spot(life, Vector3(16, 0, 16), 3.0)
	var young := _animal(life, "grasfresser", p, 0, 0.5, "f", 1.0)
	var poor := _animal(life, "grasfresser", p + Vector3(1, 0, 0), 0, 0.5, "f", 0.2)
	for x in [young, poor]:
		x.behavior_enabled = false
	var s0 := young.size
	var m0 := young.mass_kg
	var pm0 := poor.mass_kg
	_run(life, 120.0)
	_check("Z9 Jungtier mit vollem Speicher wächst (Größe %.3f → %.3f, %.2f → %.2f kg) und bezahlt es mit Energie (%.0f J); hungriges Jungtier wächst nicht (%.2f kg)" % [s0, young.size, m0, young.mass_kg, float(young.book["growth_j"]), poor.mass_kg],
		young.mass_kg > m0 and float(young.book["growth_j"]) > 0.0 and absf(poor.mass_kg - pm0) < 1e-9 and absf(float(sys.balance()["mass_err"])) < 1e-6)
	var adult := _animal(life, "grasfresser", p + Vector3(0, 0, 1), 0, 1.0, "m", 1.0)
	adult.behavior_enabled = false
	_run(life, 30.0)
	var st0 := adult.stage
	var need := float(sys.species("grasfresser")["stages"][1]["xp_plant"]) * float(sys.cfg["growth"]["stage_xp_kg"])
	for k in 40:
		sys.digest(adult, 0.005, sys.leaf_props(), "plant")    # winzige Bissen zählen nicht
	_run(life, 5.0)
	var tiny_stage := adult.stage
	adult.metabolism.energy_j = adult.metabolism.energy_capacity_j
	sys.digest(adult, need + 0.1, sys.leaf_props(), "plant")
	adult.metabolism.energy_j = adult.metabolism.energy_capacity_j
	var mpre := adult.mass_kg
	_run(life, 5.0)
	_check("Z9 Stufe nur nach tatsächlich gefressener Menge (%.1f kg nötig): 40 winzige Bissen ändern nichts (Stufe %d), danach Stufe %d; die Masse wächst nicht auf einen Schlag (%.2f → %.2f kg)" % [need, tiny_stage, adult.stage, mpre, adult.mass_kg],
		st0 == 0 and tiny_stage == 0 and adult.stage == 1 and adult.mass_kg <= mpre * 1.05 and absf(float(sys.balance()["mass_err"])) < 1e-6)


# ── Z10 Tod, Kadaver, Zerfall ────────────────────

func _t10_death_carcass() -> void:
	var life := _game()
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	var a := _animal(life, "grasfresser", _free_spot(life, Vector3(16, 0, 16), 3.0), 0, 1.0, "f", 0.0)
	a.behavior_enabled = false
	a.health.starvation = 0.99
	var mass := a.mass_kg
	_run(life, 10.0)
	var c: Carcass = null
	for id in sys.carcasses:
		if (sys.carcasses[id] as Carcass).from_animal == a.id:
			c = sys.carcasses[id]
	var sum := 0.0
	if c != null:
		for k in c.start_parts:
			sum += float(c.start_parts[k])
	_check("Z10 Verhungert (%s): Kadaver mit Fleisch, Fett, Innereien, Knochen, Haut, Sehne, Rest – zusammen %.4f kg = Körpermasse %.4f kg" % [str(a.death.get("cause", "")), sum, mass],
		not a.alive and c != null and absf(sum - mass) < 1e-9 and float(c.start_parts.get("bone", 0.0)) > 0.0 and float(c.start_parts.get("hide", 0.0)) > 0.0)
	var eco: EcologySystem = ctx.ecology
	var day_s := float(ctx.c("day_night").get("day_length_s", 600.0))
	_run(life, day_s * 0.5)
	var b := sys.balance()
	var eb := eco.balance(ctx.foods)
	_check("Z10 Zerfall: der Kadaver geht in den Boden (%.4f kg zerfallen, Trockenmasse %.4f kg in der Streu gebucht); Kadaver-, Tier- und Ökosystem-Bilanzen geschlossen (%.10f / %.10f / %.10f)" % [float(sys.book["carcass_decayed_kg"]), float(eco.book.get("carcass_dm", 0.0)), float(b["carcass_err"]), float(b["mass_err"]), float(eb["dm_err"])],
		float(sys.book["carcass_decayed_kg"]) > 0.0 and absf(float(b["carcass_err"])) < 1e-6 and absf(float(b["mass_err"])) < 1e-6 and absf(float(eb["dm_err"])) < 1e-6)


# ── Z11 Jagd unter Tieren, Aas ───────────────────

func _t11_hunt() -> void:
	var life := _game()
	_clear_creatures(life)   # Tiere meiden die Wesen; hier wird nur Jäger und Beute betrachtet
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	var p := _free_spot(life, Vector3(16, 0, 16), 3.0)
	var prey := _animal(life, "grasfresser", p, 0, 0.6, "f", 0.9)
	prey.behavior_enabled = false
	var wolf := _animal(life, "schattenwolf", _free_spot(life, p + Vector3(3, 0, 0), 1.0), 1, 1.0, "m", 0.3)
	var t := 0.0
	while t < 120.0 and prey.alive:
		_run(life, 1.0)
		t += 1.0
	_check("Z11 Hungriger Fleischfresser jagt (Wahrnehmung, Verfolgung, Biss über das Schadensmodell): Beute nach %.0f s %s (%s)" % [t, "tot" if not prey.alive else "lebt", str(prey.death.get("cause", prey.health.causes.back() if not prey.health.causes.is_empty() else ""))],
		not prey.alive and str(prey.death.get("cause", "")).contains("getötet"))
	var eaten0 := float(wolf.book["eaten_meat_kg"])
	_run(life, 40.0)
	var b := sys.balance()
	_check("Z11 Der Jäger frisst am Kadaver (%.0f g Fleisch), kein Bissen doppelt: Kadaverbilanz geschlossen (%.10f)" % [(float(wolf.book["eaten_meat_kg"]) - eaten0) * 1000.0, float(b["carcass_err"])],
		float(wolf.book["eaten_meat_kg"]) > eaten0 and absf(float(b["carcass_err"])) < 1e-6)


# ── Z12 Spielstand ───────────────────────────────

func _t12_save() -> void:
	var life := _game()
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	var p := _free_spot(life, Vector3(16, 0, 16), 3.0)
	var f := _animal(life, "grasfresser", p, 0, 1.0, "f", 1.0)
	var m := _animal(life, "grasfresser", p + Vector3(0.8, 0, 0), 0, 1.0, "m", 1.0)
	var y := _animal(life, "grasfresser", p + Vector3(0, 0, 0.8), 0, 0.5, "f", 1.0)
	for x in [f, m, y]:
		x.behavior_enabled = false
	sys.cfg["reproduction"]["gestation_days"] = 0.3
	sys.mate(f, m)
	var dead := _animal(life, "grasfresser", p + Vector3(-0.8, 0, 0), 0, 1.0, "f", 0.0)
	dead.health.starvation = 1.0
	_run(life, 5.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_animals.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var c2 := life2.ctx
	var s2: AnimalSystem = c2.animals_sys
	var f2: Animal = c2.animals.get(f.id, null)
	var same: bool = bool(lr.get("ok", false)) and c2.animals.size() == ctx.animals.size() and s2.carcasses.size() == sys.carcasses.size() and f2 != null
	if same:
		same = absf(f2.mass_kg - f.mass_kg) < 1e-12 and absf(f2.metabolism.energy_j - f.metabolism.energy_j) < 1e-9 and absf(float(f2.repro["pregnant_until"]) - float(f.repro["pregnant_until"])) < 1e-9 \
			and f2.plan.parts.size() == f.plan.parts.size() and absf(float(s2.book["to_carcass_kg"]) - float(sys.book["to_carcass_kg"])) < 1e-12
	_check("Z12 Speichern/Laden: %d Tiere, %d Kadaver, Trächtigkeit, Körper, Energie und Bücher gleich (%s)" % [c2.animals.size(), s2.carcasses.size(), str(lr.get("message", "")).substr(0, 100)],
		sv.get("ok", false) and same)
	# nach dem Laden: die Geburt kommt genau einmal
	var n0 := c2.animals.size()
	var due := float(f2.repro["pregnant_until"]) if f2 != null else 0.0
	var fed: Array = []
	for x in c2.animals:
		(c2.animals[x] as Animal).behavior_enabled = false
		fed.append(c2.animals[x])
	_run_fed(life2, due - c2.now() + 1.0, fed)
	var kids := 0
	for id in c2.animals:
		if (c2.animals[id] as Animal).parents.has(f.id):
			kids += 1
	_check("Z12 Nach dem Laden kommt die Geburt genau einmal (%d Junge, Wurf %d), Bilanzen geschlossen (%s)" % [kids, int(f2.repro.get("litter", 0)) if f2 != null else -1, str(s2.audit())],
		kids >= 1 and c2.animals.size() == n0 + kids and s2.audit().is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# ── Z13 Wesen fliehen vor Jägern und merken sich Angriffe ──

func _t13_creature_flee() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	cr.behavior_enabled = true
	var wolf := _animal(life, "schattenwolf", _free_spot(life, cr.position + Vector3(4, 0, 0), 1.0), 1, 1.0, "m", 1.0)
	wolf.behavior_enabled = false
	ctx.rebuild_spatial_hash()
	ctx.animals_sys.rebuild_hash()
	var opts := DecisionSystem.evaluate(cr, ctx)
	var fl := {}
	for o in opts:
		if str(o["id"]) == "flee_animal":
			fl = o
	var best: Dictionary = opts[0]
	for o in opts:
		if float(o["u"]) > float(best["u"]):
			best = o
	_check("Z13 Ein Wesen sieht einen Jäger (%s): Option Flucht mit Nutzwert %.2f im selben Entscheider; gewählt: „%s“" % [str(fl.get("threat", {}).get("why", "-")), float(fl.get("u", 0.0)), str(best["id"])],
		not fl.is_empty() and str(best["id"]) == "flee_animal")
	var d0 := ctx.distance_xz(cr.position, wolf.position)
	_run(life, 6.0)
	_check("Z13 Das Wesen läuft weg: %.1f m → %.1f m (%s)" % [d0, ctx.distance_xz(cr.position, wolf.position), cr.behavior_reason.substr(0, 80)],
		ctx.distance_xz(cr.position, wolf.position) > d0 + 1.5)
	# ein Biss: Schaden über das Schadensmodell, das Wesen merkt sich den Angreifer
	var c2: Creature = ctx.creatures[int(ids[1])]
	wolf.position = c2.position + Vector3(0.6, 0, 0)
	var dmg0 := c2.health.damage_of("torso")
	var rb := ctx.executor.request(wolf.id, "bite", c2.id)
	_run(life, 1.5)
	_check("Z13 Biss eines Tiers: Schaden am Rumpf %.3f → %.3f, das Wesen merkt sich den Angreifer (%s)" % [dmg0, c2.health.damage_of("torso"), str(c2.tech.get("threats", {}).keys())],
		(rb["result"] as ActionResult).ok and c2.health.damage_of("torso") > dmg0 and (c2.tech.get("threats", {}) as Dictionary).has(str(wolf.id)))


# ── Z14 Jagd der Wesen: Wurf und Stoß ──

func _t14_creature_hunt() -> void:
	var life := _game()
	var ctx := life.ctx
	var st := TestStoneTools.new()
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var prey := _animal(life, "grasfresser", cr.position + Vector3(2.0, 0, 0), 0, 0.6, "f", 1.0)
	prey.behavior_enabled = false
	var stone := st._nodule(ctx, "stone", 0.25, cr.position)
	ToolUseSystem.hold(ctx, cr, stone.id, "one")
	cr.tech["throw_count"] = 2000   # geübter Werfer wie in W2 (kleiner Zielfehler); Ziel in 2 m
	ctx.animals_sys.rebuild_hash()
	var dmg0 := prey.health.damage_of("torso")
	var r := ThrowSystem.throw(ctx, cr, prey.position + Vector3(0, AnimalBody.height_m(prey.plan) * 0.7, 0), prey.id, ctx.rng_streams.stream("test"))
	_check("Z14 Wurf auf ein Tier (Physik aus 1.8): %s, Schaden %.3f (Verteidigung der Stufe dämpft); das Tier merkt sich den Werfer" % [str(r.get("message", "")), prey.health.damage_of("torso") - dmg0],
		int(r.get("hit", 0)) == prey.id and prey.health.damage_of("torso") > dmg0 and prey.known.has(cr.id))
	# Stoß mit einem Speer (Stab mit Spitze) bis zum Erlegen
	var spear := st._rod(ctx, "wood", 0.9, 0.025, cr.position)
	spear.lithic = {"kind": "worked", "tip_deg": 30.0}
	ToolUseSystem.hold(ctx, cr, spear.id, "one")
	prey.position = cr.position + Vector3(0.8, 0, 0)
	var n := 0
	while prey.alive and n < 60:
		ctx.executor.request(cr.id, "attack_animal", prey.id)
		_run(life, 1.2)
		prey.position = cr.position + Vector3(0.8, 0, 0)
		n += 1
	var c: Carcass = null
	for id in ctx.animals_sys.carcasses:
		if (ctx.animals_sys.carcasses[id] as Carcass).from_animal == prey.id:
			c = ctx.animals_sys.carcasses[id]
	_check("Z14 Stöße mit dem Speer erlegen das Tier nach %d Stößen (%s); es bleibt ein Kadaver" % [n, str(prey.death.get("cause", "lebt"))],
		not prey.alive and str(prey.death.get("cause", "")).contains("Pflanzenwesen") and c != null)


# ── Z15 Zerlegen mit der Schneide, Fleisch essen ──

func _t15_butcher() -> void:
	var life := _game()
	var ctx := life.ctx
	var st := TestStoneTools.new()
	var sys: AnimalSystem = ctx.animals_sys
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var a := _animal(life, "grasfresser", _free_spot(life, cr.position + Vector3(0.8, 0, 0), 0.5), 0, 1.0, "f", 0.5)
	sys.on_death(a, "Test")
	var cc: Carcass = null
	for id in sys.carcasses:
		cc = sys.carcasses[id]
	var rock := st._nodule(ctx, "stone", 0.3, cr.position)
	ToolUseSystem.hold(ctx, cr, rock.id, "one")
	var r0 := ctx.executor.request(cr.id, "butcher", cc.id)
	_check("Z15 Ohne Schneide kein Zerlegen (%s)" % (r0["result"] as ActionResult).message, not (r0["result"] as ActionResult).ok)
	ToolUseSystem.release(ctx, cr, "Test")
	var fl := st._flake(ctx, cr.position + Vector3(0.2, 0, 0))
	ToolUseSystem.hold(ctx, cr, fl.id, "one")
	var parts0 := cc.parts.duplicate()
	var l0 := ctx.ledger.balance_error(ctx)
	var r := ctx.executor.request(cr.id, "butcher", cc.id)
	var t := 0.0
	while ctx.executor.running.has(cr.id) and t < 600.0:
		_run(life, 2.0)
		t += 2.0
	var food := 0.0
	var mat := 0.0
	var res: Dictionary = {}
	for h in ctx.executor.history:
		if int(h["actor"]) == cr.id and str(h["type"]) == "butcher" and str(h["status"]) == "succeeded":
			res = h["consumed"]
	food = float(res.get("food_kg", 0.0))
	mat = float(res.get("material_kg", 0.0))
	var want_food := float(parts0.get("meat", 0.0)) + float(parts0.get("fat", 0.0)) + float(parts0.get("innards", 0.0))
	var want_mat := float(parts0.get("bone", 0.0)) + float(parts0.get("hide", 0.0)) + float(parts0.get("sinew", 0.0))
	_check("Z15 Mit dem Feuersteinabschlag zerlegt in %.0f s: %d Portionen (%.3f kg = Fleisch+Fett+Innereien des Kadavers %.3f kg, etwas zerfiel während der Arbeit), %d Werkstoff-Stücke (Knochen, Haut, Sehne %.3f kg)" % [t, (res.get("items", []) as Array).size(), food, want_food, (res.get("pieces", []) as Array).size(), mat],
		(r["result"] as ActionResult).ok and food > 0.9 * want_food and food <= want_food + 1e-9 and mat > 0.9 * want_mat and (res.get("pieces", []) as Array).size() == 3)
	var b := sys.balance()
	_check("Z15 Bilanzen: Nahrung mit „aus Kadavern“ (%.3f kg) geschlossen (%.10f), Kadaverbilanz geschlossen (%.10f)" % [ctx.ledger.from_carcass_kg, ctx.ledger.balance_error(ctx) - l0, float(b["carcass_err"])],
		absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9 and absf(float(b["carcass_err"])) < 1e-6 and absf(ctx.ledger.from_carcass_kg - food) < 1e-9)
	# Die Haut verrottet während der Arbeit wie der Kadaver (3× langsamer, AnimalSystem): sie hat genau die Masse, die der Kadaver
	# beim Zerlegen noch hatte – zwischen Ausgangsmasse und Ausgangsmasse minus Verrottung über die Arbeitszeit.
	var hide_ok := false
	var hide_kg := 0.0
	var rot_max := float(cc.start_parts.get("hide", parts0.get("hide", 0.0))) * t / (maxf(0.1, float(sys.cfg.get("carcass", {}).get("decay_days", 4.0))) * 3.0 * ctx.day_night.day_length_s)
	for pid in (res.get("pieces", []) as Array):
		var mp: MaterialPiece = ctx.material_pieces.get(int(pid), null)
		if mp != null and mp.material_id == "hide":
			hide_kg = mp.mass_kg
			if mp.mass_kg <= float(parts0["hide"]) + 1e-9 and mp.mass_kg >= float(parts0["hide"]) - rot_max - 1e-9:
				hide_ok = true
	_check("Z15 Die Haut ist ein Stück „hide“ mit der Masse aus dem Kadaver beim Zerlegen (%.4f kg; vorher %.4f kg, Verrottung während der Arbeit höchstens %.4f kg)" % [hide_kg, float(parts0["hide"]), rot_max], hide_ok)
	# Fleisch essen wie Fisch (Wesen essen Portionen)
	var it_id := int((res.get("items", []) as Array)[0]) if not (res.get("items", []) as Array).is_empty() else 0
	ToolUseSystem.release(ctx, cr, "Test")
	var e0: float = float(cr.metabolism.totals["food_energy_j"])
	if it_id != 0:
		(ctx.items[it_id] as FoodItem).position = cr.position
		var rp := ctx.executor.request(cr.id, "pick_up", it_id)
		_run(life, 4.0)
		var re := ctx.executor.request(cr.id, "eat", cr.carried_item_id)
		_run(life, 20.0)
	_check("Z15 Ein Wesen isst eine Fleischportion (Energie +%.0f J), Nahrungsbilanz geschlossen" % (float(cr.metabolism.totals["food_energy_j"]) - float(e0)),
		float(cr.metabolism.totals["food_energy_j"]) > float(e0) and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)


## Kadaver eines Grasfressers zerlegt (für AP6/AP7): Rückgabe {"pieces": {part: MaterialPiece}, "items": [...]}.
func _butchered(life: LifeSimulation, pos: Vector3, stage: int = 0) -> Dictionary:
	var ctx := life.ctx
	var a := _animal(life, "grasfresser", pos, stage, 1.0, "f", 0.5)
	ctx.animals_sys.on_death(a, "Test")
	var cc: Carcass = null
	for id in ctx.animals_sys.carcasses:
		if (ctx.animals_sys.carcasses[id] as Carcass).from_animal == a.id:
			cc = ctx.animals_sys.carcasses[id]
	var r := ButcherAction.butcher(ctx, ctx.animals_sys, cc, 0)
	var out := {}
	for pid in r["pieces"]:
		var mp: MaterialPiece = ctx.material_pieces[int(pid)]
		out[str(mp.lithic.get("part", ""))] = mp
	return {"pieces": out, "items": r["items"], "carcass": cc}


# ── Z16 Knochenwerkzeuge ─────────────────────────

func _t16_bone_tools() -> void:
	var life := _game()
	var ctx := life.ctx
	var st := TestStoneTools.new()
	var bt := _butchered(life, _free_spot(life, Vector3(16, 0, 16), 2.0))
	var bone: MaterialPiece = bt["pieces"]["bone"]
	var m0 := bone.mass_kg
	var r1 := AnimalCraft.split_lengthwise(ctx, bone, 8)
	var tot := 0.0
	for id in r1["ids"]:
		tot += (ctx.material_pieces[int(id)] as MaterialPiece).mass_kg
	_check("Z16 Knochen der Länge nach gespalten: %s; Masse bleibt (%.4f = %.4f kg)" % [str(r1["message"]), tot, m0], r1["ok"] and absf(tot - m0) < 1e-9)
	var spl: MaterialPiece = ctx.material_pieces[int(r1["ids"][0])]
	var r2 := AnimalCraft.split_lengthwise(ctx, spl, 8)
	var spl2: MaterialPiece = ctx.material_pieces[int(r2["ids"][0])]
	var r3 := AnimalCraft.split_lengthwise(ctx, spl2, 2)
	var needle: MaterialPiece = ctx.material_pieces[int(r3["ids"][0])]
	var fl := st._flake(ctx, needle.position)
	var k := 0
	while float(needle.lithic.get("tip_deg", 180.0)) > 30.0 and k < 4000:
		AbrasionSystem.work(ctx, "scrape", fl, needle, 5.0, 20.0, {"end": true})
		k += 1
	var awl_ok := LithicForm.can(needle, "stechen", ctx) and not LithicForm.can(needle, "nähen", ctx)
	var drill := st._nodule(ctx, "flint", 0.06, needle.position)
	drill.lithic = {"kind": "flake", "tip_deg": 30.0}
	var k2 := 0
	while int(needle.lithic.get("holes", 0)) < 1 and k2 < 4000:
		AbrasionSystem.work(ctx, "drill", drill, needle, 5.0, 20.0)
		k2 += 1
	_check("Z16 Splitter %.1f mm: angespitzt (%.0f°, %d × 5 s) ist es eine Ahle (stechen); mit gebohrtem Öhr (%d × 5 s) eine Nadel (%s)" % [minf(needle.dims_m.y, needle.dims_m.z) * 1000.0, float(needle.lithic.get("tip_deg", 0.0)), k, k2, str(LithicForm.functions(needle, ctx).map(func(f): return f["function"]))],
		awl_ok and LithicForm.can(needle, "nähen", ctx))
	var antler := st._rod(ctx, "bone", 0.3, 0.03, needle.position)
	antler.lithic = {"kind": "worked", "tip_deg": 40.0}
	_check("Z16 Ein kräftiger Knochenstab mit Spitze ist eine Picke (%s)" % str(LithicForm.functions(antler, ctx).map(func(f): return f["function"])), LithicForm.can(antler, "picken", ctx))


# ── Z17 Haut, Sehne, Nähen, Körperhülle ──────────

func _t17_hide_garment() -> void:
	var life := _game()
	var ctx := life.ctx
	var st := TestStoneTools.new()
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var b1 := _butchered(life, _free_spot(life, cr.position + Vector3(1, 0, 0), 0.5))
	var b2 := _butchered(life, _free_spot(life, cr.position + Vector3(-1, 0, 0), 0.5))
	var h1: MaterialPiece = b1["pieces"]["hide"]
	var h2: MaterialPiece = b2["pieces"]["hide"]
	var scraper := st._flake(ctx, cr.position)
	for e in scraper.lithic["edges"]:   # Kratzer: retuschierte steile Kante von mindestens 3 cm (Testaufbau)
		e["angle_deg"] = 70.0
		e["retouch"] = 3
		e["len_m"] = maxf(float(e["len_m"]), 0.03)
	var r0 := AnimalCraft.sew(ctx, cr, [h1.id], 0)
	var k := 0
	var rs := {}
	while not bool(h1.lithic.get("clean", false)) and k < 400:
		rs = AnimalCraft.scrape_hide(ctx, scraper, h1, 10.0)
		k += 1
	k = 0
	# zweiter Kratzer für die zweite Haut: der erste ist nach einer Haut stumpf (Verschleiß der Kante, AbrasionSystem)
	var scraper2 := st._flake(ctx, cr.position)
	for e2 in scraper2.lithic["edges"]:
		e2["angle_deg"] = 70.0
		e2["retouch"] = 3
		e2["len_m"] = maxf(float(e2["len_m"]), 0.03)
	var rs2 := {}
	while not bool(h2.lithic.get("clean", false)) and k < 400:
		rs2 = AnimalCraft.scrape_hide(ctx, scraper2, h2, 10.0)
		k += 1
	_check("Z17 Haut schaben mit dem Schaber: %s / %s; danach Funktion „haut“" % [str(rs.get("message", "")), str(rs2.get("message", ""))], bool(h1.lithic.get("clean", false)) and bool(h2.lithic.get("clean", false)) and LithicForm.can(h1, "haut", ctx))
	var sinew: MaterialPiece = b1["pieces"]["sinew"]
	var rc := AnimalCraft.twist_sinew(ctx, sinew, 0.002, 0.8)
	var pf := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), 293.15, [])
	pf.position = cr.position
	ConstructionSystem.add_piece(ctx, pf)
	pf.mass_kg = sinew.mass_kg
	pf.lithic = {"kind": "fiber", "quality": 0.5}
	var rp := FiberSystem.twist_cord(ctx, pf, 0.002, 0.8)
	_check("Z17 Sehnenschnur: %s – fester als eine gleich schwere Pflanzenschnur (%.0f N)" % [str(rc["message"]), float(rp.get("break_n", 0.0))],
		rc["ok"] and float(rc["break_n"]) > float(rp.get("break_n", 0.0)))
	var needle := st._rod(ctx, "bone", 0.06, 0.003, cr.position)
	needle.lithic = {"kind": "worked", "tip_deg": 25.0, "holes": 1}
	var r1 := AnimalCraft.sew(ctx, cr, [h1.id, h2.id], sinew.id)
	ToolUseSystem.hold(ctx, cr, needle.id, "one")
	var r2 := AnimalCraft.sew(ctx, cr, [h1.id, h2.id], sinew.id)
	_check("Z17 Ohne Nadel kein Nähen (%s); mit Nadel genäht: %s" % [str(r1.get("message", "")), str(r2.get("message", ""))], not r1["ok"] and r2["ok"])
	ToolUseSystem.release(ctx, cr, "Test")
	var gid := int(r2.get("id", 0))
	var t_air := 2.0
	cr.metabolism.last_power["basal_w"] = cr.mass_kg * 1.0
	var t0 := AnimalCraft.body_temp_c(ctx, cr, t_air)
	var rw := AnimalCraft.wear(ctx, cr, gid)
	var t1 := AnimalCraft.body_temp_c(ctx, cr, t_air)
	var g := AnimalCraft.garment_info(ctx, gid, cr)
	_check("Z17 Körperhülle angezogen (%s): bei %.0f °C Luft wirkt am Körper %.2f °C (Dämmung %.3f K·m²/W, Bedeckung %.0f %%) – Stoffwechsel und Photosynthese laufen weniger gedämpft" % [str(rw["message"]), t_air, t1, float(g.get("insulation", 0.0)), float(g.get("coverage", 0.0)) * 100.0],
		rw["ok"] and t0 == t_air and t1 > t_air and float(ctx.climate.metabolic_factor_c(t1)) > float(ctx.climate.metabolic_factor_c(t_air)) if ctx.climate != null else rw["ok"] and t1 > t_air)
	# D22: Kleidung ist am Körper zu sehen, fällt anderen auf, übersteht Speichern und Laden und verschwindet beim Ablegen
	var witness: Creature = ctx.creatures[int(ids[1])]
	var acfg := ctx.m("appearance")
	witness.looks = AppearanceSystem.new_looks(600.0)
	var bare := AppearanceSystem.look(witness, ctx)
	for i in 100:
		AppearanceSystem.learn(witness.looks, bare, 3.0, true, acfg)
	var worn_ds := AppearanceSystem.distinct(witness.looks, AppearanceSystem.look(cr, ctx), true, acfg, ctx.sim.materials)
	var c_torso := CreatureGenerator.part_colors(cr.plan.parts["torso"], cr.plan.display_genes(), ctx.sim.materials)
	var c_bare := CreatureGenerator.part_colors(cr.plan.parts["torso"], cr.plan.genes, ctx.sim.materials)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_kleidung.json"
	var ws: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var wl: Dictionary = SaveManager.load_into(life2, path)
	var cr2: Creature = life2.ctx.creatures.get(cr.id, null)
	var same: bool = cr2 != null and cr2.plan.wrap == cr.plan.wrap and cr2.plan.wrap != "" and life2.ctx.foreign_bodies.has(cr.id)
	var ga: Assembly = ctx.assemblies[gid]
	ga.carrier_id = 0
	AnimalCraft.body_temp_c(ctx, cr, t_air)
	_check("Z17 Die Körperhülle ist zu sehen und fällt auf (%s); nach Speichern und Laden noch da: %s; nach dem Ablegen weg: %s" % [", ".join(worn_ds["why"]), str(same), str(cr.plan.wrap == "")],
		", ".join(worn_ds["why"]).contains("Kleidung aus Haut") and c_torso != c_bare and ws["ok"] and wl["ok"] and same and cr.plan.wrap == "" and not cr.tech.has("worn"))


# ── Z18 Bogen ────────────────────────────────────

func _t18_bow() -> void:
	var life := _game()
	var ctx := life.ctx
	var st := TestStoneTools.new()
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	# leichter Bogen passend zur Zugkraft eines Wesens (~73 N): 11-mm-Stab, Schnur 4 mm (hält mehr als die Zugkraft)
	var stave := st._rod(ctx, "wood", 1.2, 0.011, cr.position)
	var cord := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), 293.15, [])
	cord.position = cr.position
	ConstructionSystem.add_piece(ctx, cord)
	cord.lithic = {"kind": "fiber", "quality": 0.5}
	FiberSystem.twist_cord(ctx, cord, 0.004, 0.8)
	var rb := BowSystem.build(ctx, cr.id, stave.id, cord.id)
	var bi := BowSystem.info(ctx, int(rb.get("id", 0)), BowSystem.pull_n(ctx, cr))
	_check("Z18 Bogen bespannt (%s): k = 48·E·I/L³ = %.0f N/m, Auszug %.2f m, Zugkraft %.0f N, Spannenergie %.1f J" % [str(rb.get("message", "")), float(bi.get("k", 0.0)), float(bi.get("x", 0.0)), float(bi.get("force_n", 0.0)), float(bi.get("energy_j", 0.0))],
		rb["ok"] and float(bi.get("energy_j", 0.0)) > 1.0 and absf(float(bi["energy_j"]) - 0.5 * float(bi["k"]) * pow(float(bi["x"]), 2.0)) < 1e-9)
	ToolUseSystem.hold(ctx, cr, int(rb["id"]), "two")
	cr.tech["bow_count"] = 2000   # geübter Schütze (kleiner Zielfehler), wie W2 beim Werfen
	# ebene Schussbahn (eine Geländestufe von 0,5 m dazwischen finge den flach fliegenden Pfeil ab)
	var lane := _flat_lane(life, 5.0)
	cr.position = lane
	ConstructionSystem.sync_positions(ctx)
	var arrow := st._rod(ctx, "wood", 0.6, 0.008, cr.position)
	arrow.lithic = {"kind": "worked", "tip_deg": 30.0}
	var prey := _animal(life, "grasfresser", lane + Vector3(5, 0, 0), 0, 0.6, "f", 1.0)
	prey.behavior_enabled = false
	ctx.animals_sys.rebuild_hash()
	var r := BowSystem.shoot(ctx, cr, arrow.id, prey.position + Vector3(0, AnimalBody.height_m(prey.plan) * 0.7, 0), prey.id, ctx.rng_streams.stream("test"))
	var v_throw := float(ThrowSystem.release_speed(ctx, cr).get("v", 0.0)) if false else 0.0
	_check("Z18 Pfeil (%.0f g) vom Bogen: v = √(2·η·E/m) = %.1f m/s; %s" % [arrow.mass_kg * 1000.0, float(r.get("v", 0.0)), str(r.get("message", ""))],
		r.get("ok", false) and float(r.get("v", 0.0)) > 10.0 and int(r.get("hit", 0)) == prey.id)
	# zu schwache Sehne reißt beim Spannen
	var stave2 := st._rod(ctx, "wood", 1.4, 0.03, cr.position)
	var weak := MaterialPiece.make(ctx.sim.materials, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), 293.15, [])
	weak.position = cr.position
	ConstructionSystem.add_piece(ctx, weak)
	weak.lithic = {"kind": "fiber", "quality": 0.5}
	FiberSystem.twist_cord(ctx, weak, 0.002, 0.2)
	weak.lithic["length_m"] = 2.0
	weak.lithic["break_n"] = 5.0
	ToolUseSystem.release(ctx, cr, "Test")
	var rb2 := BowSystem.build(ctx, cr.id, stave2.id, weak.id)
	ToolUseSystem.hold(ctx, cr, int(rb2.get("id", 0)), "two")
	var arrow2 := st._rod(ctx, "wood", 0.6, 0.008, cr.position)
	arrow2.lithic = {"kind": "worked", "tip_deg": 30.0}
	var r2 := BowSystem.shoot(ctx, cr, arrow2.id, cr.position + Vector3(5, 0.5, 0), 0, ctx.rng_streams.stream("test"))
	_check("Z18 Steifer Bogen mit schwacher Schnur (5 N): %s" % str(r2.get("message", "")), not r2.get("ok", true) and bool(r2.get("broken", false)))


# ── Z19 Merkmale von Tieren über das Wurzelbeet ──

func _t19_animal_traits() -> void:
	var life := _game()
	var ctx := life.ctx
	if ctx.life_trees == null or not ctx.life_trees.enabled or ctx.life_trees.trees.is_empty():
		_check("Z19 Lebensbaum mit Wurzelbeet auf der Lichtung im Jahreslauf", false)
		return
	var t: LifeTree = ctx.life_trees.trees[0]
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var tp: Vector3 = ctx.tree_center()
	cr.position = _free_spot(life, tp + Vector3(2.5, 0, 0), 1.0)
	var bt := _butchered(life, cr.position + Vector3(0.3, 0, 0), 2)
	var hide: MaterialPiece = bt["pieces"]["hide"]
	var bone: MaterialPiece = bt["pieces"]["bone"]
	var n0 := t.traits.size()
	var bed0 := float(t.book["bed_dm"])
	var hkg := hide.mass_kg
	var r1 := ctx.executor.request(cr.id, "deposit_biological_part", hide.id)
	_run(life, 5.0)
	var tr: Dictionary = t.traits.back() if t.traits.size() > n0 else {}
	_check("Z19 Haut eines Grasfressers (Stufe L12) ins Wurzelbeet: Merkmal %s = %s mit Herkunft „%s“; Masse als Biomasse (%.3f kg TM), das Stück ist weg" % [str(tr.get("trait", "-")), str(tr.get("value", "-")), str(tr.get("source", "")), float(t.book["bed_dm"]) - bed0],
		(r1["result"] as ActionResult).ok and str(tr.get("trait", "")) == "widerstandsfaehigkeit" and str(tr.get("origin", "")) == "tier" and float(tr["value"]) > 1.0 and not ctx.material_pieces.has(hide.id) and absf(float(t.book["bed_dm"]) - bed0 - hkg * 0.25) < 1e-9)
	var n1 := t.traits.size()
	var r2 := ctx.executor.request(cr.id, "deposit_biological_part", bone.id)
	_run(life, 5.0)
	var last: Dictionary = {}
	for h in ctx.executor.history:
		if int(h["actor"]) == cr.id and str(h["type"]) == "deposit_biological_part":
			last = h
	_check("Z19 Knochen: kein passendes Merkmal – gemeldet, nicht aktiviert (%s)" % str(last.get("message", "")).substr(0, 140),
		(r2["result"] as ActionResult).ok and t.traits.size() == n1 and str(last.get("message", "")).contains("nicht unterstützt"))


# ── Z20 Fernsimulation: Herden ───────────────────

func _t20_herds() -> void:
	var life := _game()
	var ctx := life.ctx
	_clear_creatures(life)
	var sys: AnimalSystem = ctx.animals_sys
	var z = ctx.zones
	z._cfg["mode"] = "an"
	z._cfg["a_radius_m"] = 3.0
	z._cfg["b_radius_m"] = 5.0
	z._cfg["hysteresis_m"] = 1.0
	sys.cfg["herd"]["margin_m"] = 2.0
	z.set_focus([Vector3(1, 0, 1)])
	var p := _free_spot(life, Vector3(24, 0, 24), 2.0)
	var herd: Array = []
	for k in 4:
		herd.append(_animal(life, "grasfresser", _free_spot(life, p + Vector3(k * 0.7, 0, 0), 0.5), 0, 1.0, "f" if k % 2 == 0 else "m", 0.4))
	var b0 := sys.balance()
	_run(life, 70.0)
	var in_herd := 0
	for a in herd:
		if (a as Animal).herd_id != 0:
			in_herd += 1
	var eco_b: Dictionary = ctx.ecology.balance(ctx.foods)
	var b1 := sys.balance()
	_check("Z20 Fern von der Kamera (Zone C): %d Tiere einer Art bilden eine Herde (%d Herde(n)), weiden gemeinsam (%.0f g gebucht), Bilanzen geschlossen (Tiere %.10f, Ökosystem %.10f)" % [in_herd, sys.herds.size(), float(sys.book["grazed_dm"]) * 1000.0, float(b1["mass_err"]), float(eco_b["dm_err"])],
		in_herd == 4 and sys.herds.size() == 1 and absf(float(b1["mass_err"])) < 1e-6 and absf(float(eco_b["dm_err"])) < 1e-6)
	var mass_h := 0.0
	for a in herd:
		mass_h += (a as Animal).mass_kg
	z.set_focus([p])
	_run(life, 2.0)
	var back := 0
	var near := true
	for a in herd:
		if (a as Animal).herd_id == 0:
			back += 1
		if ctx.distance_xz((a as Animal).position, p) > 6.0:
			near = false
	var mass_b := 0.0
	for a in herd:
		mass_b += (a as Animal).mass_kg
	_check("Z20 Kamera kommt näher: die Herde löst sich wieder in %d Einzeltiere an ihrer Lage auf (Masse %.3f = %.3f kg), nichts verschwindet" % [back, mass_b, mass_h],
		back == 4 and sys.herds.is_empty() and near and absf(mass_b - mass_h) < 1e-9)


# ── Z21 Alle spielbaren Arten laufen (Prompt 8 §3, §20 Schritt 9) ──

func _t21_all_playable() -> void:
	var life := _game()
	var ctx := life.ctx
	_clear_creatures(life)
	var sys: AnimalSystem = ctx.animals_sys
	var keys: Array = []
	for k in sys.cfg["species"]:
		if sys.playable(str(k)):
			keys.append(str(k))
	keys.sort()
	var made: Array = []
	var k2 := 0
	for k in keys:
		var a := _animal(life, k, _free_spot(life, Vector3(8 + (k2 % 5) * 4.0, 0, 8 + (k2 / 5) * 4.0), 1.5), 0, 1.0, "f", 0.3)
		made.append(a)
		k2 += 1
	_run(life, 40.0)
	var moved := 0
	var acted := 0
	var bad: Array = []
	for a in made:
		var an: Animal = a
		if float(an.stats.get("distance_m", 0.0)) > 0.3:
			moved += 1
		if int(an.stats.get("decisions", 0)) > 0:
			acted += 1
		if not an.caps.get("can_walk", false) or an.mass_kg <= 0.0:
			bad.append(an.species_id)
	_check("Z21 Alle %d spielbaren Arten leben auf der Karte: %d entscheiden, %d bewegen sich; Körper gültig (Fehler: %s); Prüfung der Tiere ohne Befund (%s)" % [keys.size(), acted, moved, str(bad), str(sys.audit())],
		acted == keys.size() and moved >= keys.size() - 2 and bad.is_empty() and sys.audit().is_empty())
	_check("Z21 Nicht spielbare Familien sind ausdrücklich gekennzeichnet (Grund angegeben): %s" % str(sys.cfg["species"].keys().filter(func(k): return not sys.playable(str(k)))),
		sys.cfg["species"].keys().filter(func(k): return not sys.playable(str(k)) and str(sys.cfg["species"][k].get("open", "")) == "").is_empty())


# ── Z22 Raubtiere und Pflanzenwesen (Plan T21) ───

func _t22_predators_and_creatures() -> void:
	# a) Startbestand auf „Seenland“: kein Jäger von Pflanzenwesen hat sein Revier am Lebensbaum
	var big := _env()
	var r := big.new_game(12345, "seenland")
	var bsys: AnimalSystem = big.ctx.animals_sys
	var tc: Vector3i = big.world.generated["tree_cell"]
	var cs: float = big.ctx.terrain.cell_size()
	var tree := Vector3((float(tc.x) + 0.5) * cs, 0, (float(tc.z) + 0.5) * cs)
	var keep := float(bsys.cfg["start"]["predator_min_m"])
	var hunters := 0
	var nearest := 1e9
	for id in big.ctx.animals:
		var an: Animal = big.ctx.animals[id]
		if bsys.hunts_creatures(an.species_id):
			hunters += 1
			nearest = minf(nearest, big.ctx.distance_xz(an.home, tree))
	_check("Z22 Start auf „Seenland“: %d Jäger von Pflanzenwesen, der nächste hat sein Revier %.0f m vom Lebensbaum (mindestens %.0f m = Revier + Sichtweite + Umkreis der Wesen)" % [hunters, nearest, keep],
		r.get("ok", false) and hunters > 0 and nearest >= keep and keep >= float(bsys.bcfg()["territory_m"]) + float(bsys.bcfg()["sight_m"]))
	# b) Pflanzenwesen geben kein Fleisch: nach taste_bites Bissen lässt der Jäger ab
	var life := _game()
	_clear_creatures(life)
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	var p := _free_spot(life, Vector3(16, 0, 16), 3.0)
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	cr.position = p
	var wolf := _animal(life, "schattenwolf", _free_spot(life, p + Vector3(3, 0, 0), 1.0), 0, 1.0, "m", 0.3)
	_run(life, 60.0)
	_check("Z22 Hungriger Jäger beißt ein Pflanzenwesen, findet kein Fleisch und lässt ab: Rumpfschaden %.2f, Wesen lebt %s, Jäger meidet Wesen %s, gefressen %.3f kg (%s)" % [cr.health.damage_of("torso"), str(cr.alive), str(AnimalBehavior.avoids_creatures(wolf, ctx)), float(wolf.book["eaten_meat_kg"]), wolf.behavior_reason],
		cr.alive and cr.health.damage_of("torso") > 0.0 and AnimalBehavior.avoids_creatures(wolf, ctx) and float(wolf.book["eaten_meat_kg"]) == 0.0)
	_check("Z22 Bisse auf Pflanzenwesen werden gezählt (%d), keines getötet (%d)" % [int(sys.stats["creature_bites"]), int(sys.stats["creature_kills"])],
		int(sys.stats["creature_bites"]) >= int(sys.bcfg().get("taste_bites", 2)) and int(sys.stats["creature_kills"]) == 0)
	var back: Animal = Animal.from_dict(JSON.parse_string(JSON.stringify(wolf.to_dict())), ctx.sim.materials)["animal"]
	_check("Z22 Die Erfahrung steht im Spielstand des Tiers (bis %.1f s)" % float(back.taste.get("until_t", 0.0)),
		absf(float(back.taste.get("until_t", 0.0)) - float(wolf.taste["until_t"])) < 1e-3)
	# c) Tiere bleiben Beute – und gehen vor, auch wenn ein Wesen näher ist
	wolf.taste = {}
	wolf.goal = {}
	wolf.behavior_enabled = false
	var prey := _animal(life, "grasfresser", _free_spot(life, wolf.position + Vector3(5, 0, 0), 1.0), 0, 0.6, "f", 0.9)
	prey.behavior_enabled = false
	cr.position = _free_spot(life, wolf.position + Vector3(-1.5, 0, 0), 0.6)
	_run(life, 0.1)
	AnimalBehavior._perceive(wolf, ctx, sys, sys.bcfg())
	var started := AnimalBehavior._start_hunt(wolf, ctx, sys, sys.bcfg(), sys.species("schattenwolf")["eats"])
	_check("Z22 Sieht der Jäger Tier (%.1f m) und Pflanzenwesen (%.1f m), jagt er das Tier" % [ctx.distance_xz(wolf.position, prey.position), ctx.distance_xz(wolf.position, cr.position)],
		started and int(wolf.goal.get("id", 0)) == prey.id)


# ── Z23 Tierteile im Körper (Entscheidung D22 c) ─────────

func _t23_animal_parts() -> void:
	var life := _game()
	var ctx := life.ctx
	var t: LifeTree = ctx.life_trees.trees[0]
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var other: Creature = ctx.creatures[int(ids[1])]
	cr.position = _free_spot(life, ctx.tree_center() + Vector3(2.5, 0, 0), 1.0)
	# Waldkuh zerlegen: Horn als Werkstoff
	var cow := _animal(life, "waldkuh", cr.position + Vector3(0.3, 0, 0), 1, 1.0, "f", 0.5)
	var horn_kg := 0.0
	for pid in cow.plan.present_of_type("horn"):
		horn_kg += cow.plan.part_mass(pid, ctx.sim.materials)
	ctx.animals_sys.on_death(cow, "Test")
	var cc: Carcass = null
	for id in ctx.animals_sys.carcasses:
		if (ctx.animals_sys.carcasses[id] as Carcass).from_animal == cow.id:
			cc = ctx.animals_sys.carcasses[id]
	var horn: MaterialPiece = null
	for pid in ButcherAction.butcher(ctx, ctx.animals_sys, cc, 0)["pieces"]:
		if str((ctx.material_pieces[int(pid)] as MaterialPiece).lithic.get("part", "")) == "horn":
			horn = ctx.material_pieces[int(pid)]
	_check("Z23 Eine Waldkuh hat Hörner (%.2f kg); beim Zerlegen bleiben sie als Geweih übrig (%.2f kg)" % [horn_kg, horn.mass_kg if horn != null else 0.0], horn != null and horn.material_id == "antler" and absf(horn.mass_kg - horn_kg) < 1e-6 and horn_kg > 0.0)
	if horn == null:
		return
	# Horn ins Wurzelbeet → Merkmal Hörner; nie von selbst
	var before := 0
	for s in 40:
		var c0 := InheritanceSystem.compose(t, 5000 + s, ctx)
		if c0["ok"] and not (c0["plan"] as BodyPlan).present_of_type("horn").is_empty():
			before += 1
	var r := ctx.executor.request(cr.id, "deposit_biological_part", horn.id)
	_run(life, 5.0)
	var tr: Dictionary = t.traits.back() if not t.traits.is_empty() else {}
	var got := 0
	var kid: Dictionary = {}
	for s in 40:
		var c1 := InheritanceSystem.compose(t, 5000 + s, ctx)
		if c1["ok"] and (c1["plan"] as BodyPlan).present_of_type("horn").size() == 2:
			got += 1
			kid = c1
	_check("Z23 Horn ins Wurzelbeet: Merkmal %s = %s (Herkunft %s); danach tragen %d von 40 Keimen Hörner, vorher %d (nie von selbst)" % [str(tr.get("trait", "-")), str(tr.get("value", "-")), str(tr.get("source", "-")), got, before],
		(r["result"] as ActionResult).ok and str(tr.get("trait", "")) == "hoerner" and before == 0 and got >= 6 and got <= 24)
	if kid.is_empty():
		return
	# Hörner sind sichtbar, wiegen etwas, schützen den Kopf und fallen auf
	var plan: BodyPlan = kid["plan"]
	var view := CreatureGenerator.build_view(plan, ctx.sim.materials, 0.02)
	var hp := Health.new()
	hp.damage_part(plan, "head", 0.2, "Test: Biss", ctx.now(), true)
	var hp0 := Health.new()
	hp0.damage_part(other.plan, "head", 0.2, "Test: Biss", ctx.now(), true)
	other.plan = plan
	other.base_genes = (kid["genes"] as Dictionary).duplicate(true)
	other.refresh_body(ctx)
	cr.looks = AppearanceSystem.new_looks(600.0)
	var plain := AppearanceSystem.look(cr, ctx)
	for i in 100:
		AppearanceSystem.learn(cr.looks, plain, 3.0, true, ctx.m("appearance"))
	var ds := AppearanceSystem.distinct(cr.looks, AppearanceSystem.look(other, ctx), true, ctx.m("appearance"), ctx.sim.materials)
	_check("Z23 Gewachsene Hörner: sichtbar, fangen Bisse am Kopf ab (Schaden %.3f statt %.3f), fallen anderen auf (%s), gelten als eigenes Gewebe (Fremdteile %.1f kg)" % [hp.damage_of("head"), hp0.damage_of("head"), ", ".join(ds["why"]), other.foreign_kg],
		view.meshes.has("horn_l") and view.meshes.has("horn_r") and hp.damage_of("head") < hp0.damage_of("head") and "Hörner" in ds["why"] and other.foreign_kg == 0.0)
	view.free()
	# Einbauen über das Göttermenü: Geweih als Hörner UND Knochen an der Stirn (zwei Stellen am Kopf), Haut an der Brust
	var third: Creature = ctx.creatures[int(ids[2])]
	var ok := true
	for p in [["hoerner", "antler"], ["stirn", "bone"], ["brust", "hide"]]:
		ok = ok and bool(ctx.interventions.execute({"kind": "build_in", "target_id": third.id, "slot": p[0], "material_id": p[1]})["ok"])
	var h3 := Health.new()
	h3.damage_part(third.plan, "head", 0.2, "Test: Biss", ctx.now(), true)
	var out := ctx.interventions.execute({"kind": "take_out", "target_id": third.id, "slot": "stirn"})
	_check("Z23 Tierteile einbauen: Hörner aus Geweih, Knochen an der Stirn, Haut an der Brust; Schaden am Kopf %.3f; einzeln ausbaubar" % h3.damage_of("head"),
		ok and h3.damage_of("head") < 0.2 and out["ok"] and third.plan.inlay_at("hoerner") != "" and third.plan.inlay_at("stirn") == "" and third.plan.foreign_ids().size() == 2)


# ── Z24 Kupfer im Lebensbaum, Rückkehr zum Ursprung (Entscheidung D23 a) ─────────

## Lässt den Baum mit vollem Vorrat Nachwuchs aufziehen, bis n Jungwesen freigegeben sind.
func _births(life: LifeSimulation, n: int) -> Array:
	var tm: LifeTreeModule = life.ctx.life_trees
	var t: LifeTree = tm.trees[0]
	var known := life.ctx.creatures.keys()
	tm._cfg["population_limit"] = 400
	tm._cfg["start"]["food_kj_per_creature_min"] = 0.0
	tm._cfg["start"]["seasons"] = [0, 1, 2, 3]
	var out: Array = []
	for h in 24 * 60:
		for k in [["bio_dm", 20.0, "fixed"], ["n_kg", 0.8, "n_soil"]]:      # Vorrat auffüllen, sauber gebucht
			var add := float(k[1]) - float(t.get(k[0]))
			if add > 0.0:
				t.set(k[0], float(t.get(k[0])) + add)
				t.book[k[2]] += add
		tm._hour()
		out = life.ctx.creatures.keys().filter(func(c): return not c in known)
		if out.size() >= n:
			break
	out.sort()
	return out.map(func(c): return life.ctx.creatures[c])


func _t24_copper_tree() -> void:
	var life := _game()
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	tm._cfg = tm._cfg.duplicate(true)
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	cr.position = _free_spot(life, ctx.tree_center() + Vector3(2.5, 0, 0), 1.0)
	# ein Stück Kupfer und ein Stück Holz ans Wurzelbeet tragen
	var cu := MaterialPiece.make(ctx.sim.materials, "copper", "block", Vector3(0.1, 0.1, 0.1), 293.15, [])
	var wood := MaterialPiece.make(ctx.sim.materials, "wood", "block", Vector3(0.1, 0.1, 0.1), 293.15, [])
	for p in [cu, wood]:
		p.position = cr.position + Vector3(0.3, 0, 0)
		ConstructionSystem.add_piece(ctx, p)
	var dm0 := t.bio_dm + t.bed_dm()
	var rw: ActionResult = ctx.executor.request(cr.id, "deposit_biological_part", wood.id)["result"]
	var rc: ActionResult = ctx.executor.request(cr.id, "deposit_biological_part", cu.id)["result"]
	_run(life, 5.0)
	_check("Z24 Kupfer ins Wurzelbeet: %.2f kg im Vorrat des Baums, Stück weg, keine Biomasse daraus (%.4f → %.4f kg TM); Holz wird abgewiesen (%s)" % [float(t.minerals.get("copper", 0.0)), dm0, t.bio_dm + t.bed_dm(), rw.message],
		rc.ok and not rw.ok and absf(float(t.minerals.get("copper", 0.0)) - cu.mass_kg) < 1e-9 and not ctx.material_pieces.has(cu.id) and t.bio_dm + t.bed_dm() - dm0 < 0.01)
	# solange Kupfer da ist, kommen Kupferwesen; danach wieder normale
	var kids := _births(life, 6)
	var cu_kids := 0
	var order := ""
	var in_kids := 0.0
	var clean := true
	for k in kids:
		var kg := (k as Creature).foreign_kg
		in_kids += kg
		cu_kids += 1 if kg > 0.0 else 0
		order += "K" if kg > 0.0 else "n"
		for g in (k as Creature).base_genes:
			clean = clean and not str((k as Creature).base_genes[g]).contains("copper")
		clean = clean and str(tm.lineage.records[k.id].get("changes", [])).contains("Kupfer") == (kg > 0.0)
	var res := TreeMinerals.reserved(t)
	var total := in_kids + float(t.minerals.get("copper", 0.0)) + float(res.get("copper", 0.0))
	var first: Creature = kids[0]
	var parts: Array = first.plan.foreign_ids().map(func(p): return str(first.plan.parts[p]["slot"]))
	_check("Z24 Solange der Vorrat reicht, kommen Kupferwesen zur Welt, danach wieder normale (%s; das erste mit %.1f kg an %s); nichts davon steht in den Genen" % [order, first.foreign_kg, ", ".join(parts)],
		cu_kids >= 1 and cu_kids < kids.size() and order.begins_with("K") and order.ends_with("n") and clean)
	_check("Z24 Kein Gramm Kupfer geht verloren: %.6f kg gegeben, %.6f kg in Wesen und Baum; Bilanz des Baums stimmt" % [cu.mass_kg, total],
		absf(total - cu.mass_kg) < 1e-9 and TreeMinerals.balance_err(t) < 1e-9 and tm.audit().is_empty())
	# Kupfer ist von Geburt an am Körper zu sehen, wiegt, bremst und schützt; der Speicher hängt nur am lebenden Gewebe
	var plain: Creature = kids.filter(func(k): return (k as Creature).foreign_kg == 0.0)[0]
	plain.looks = AppearanceSystem.new_looks(600.0)
	for i in 100:
		AppearanceSystem.learn(plain.looks, AppearanceSystem.look(plain, ctx), 3.0, true, ctx.m("appearance"))
	var why := ", ".join(AppearanceSystem.distinct(plain.looks, AppearanceSystem.look(first, ctx), true, ctx.m("appearance"), ctx.sim.materials)["why"])
	_check("Z24 Ein Normaler bemerkt das Kupferwesen (%s); Speicher nach lebendem Gewebe (%.1f von %.1f kg)" % [why, first.living_kg(), first.mass_kg],
		why.contains("Kupfer") and absf(first.metabolism.energy_capacity_j - first.living_kg() * float(ctx.c("metabolism").get("energy_capacity_j_per_kg", 1500.0))) < 1.0)
	# Göttermenü: Kupfer in den Baum; Speichern und Laden mitten in der Entwicklung
	var g := ctx.interventions.execute({"kind": "tree_material", "material_id": "copper", "amount_kg": 8.0})
	var g2 := ctx.interventions.execute({"kind": "tree_material", "material_id": "wood", "amount_kg": 8.0})
	for h in 200:
		tm._hour()
		if not TreeMinerals.reserved(t).is_empty():
			break
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_kupferbaum.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr: Dictionary = SaveManager.load_into(life2, path)
	var same := false
	if lr["ok"]:
		var t2: LifeTree = life2.ctx.life_trees.trees[0]
		same = t2.minerals == t.minerals and t2.mineral_in == t.mineral_in and t2.mineral_out == t.mineral_out and TreeMinerals.reserved(t2) == TreeMinerals.reserved(t) and not TreeMinerals.reserved(t).is_empty()
	_check("Z24 Göttermenü gibt dem Baum 8 kg Kupfer (%s), Holz nicht (%s); Vorrat und Zurückgelegtes überstehen Speichern und Laden" % [str(g["message"]).substr(0, 60), str(g2["message"])],
		g["ok"] and not g2["ok"] and sv["ok"] and same)
	# Rückkehr zum Ursprung: ein Tiermerkmal bleibt, solange es jemand trägt – ohne Träger verblasst es
	t.minerals.clear()
	t.mineral_in.clear()
	t.mineral_out.clear()
	for s in t.slots:
		(s as Dictionary).erase("inlays")
	t.traits = [{"trait": "hoerner", "value": 0.7, "source": "Tier Test", "part": "horn", "t": ctx.now(), "origin": "tier"}, {"trait": "hautfarbe", "value": "#1b5e20", "source": "Wesen Test", "part": "arm_l", "t": ctx.now()}]
	tm.lineage.records[first.id]["sources"] = [{"trait": "hoerner", "from": "Tier Test"}]
	for h in 24 * 20:
		tm._fade_traits(t)
	var kept: bool = t.traits.size() == 2 and not t.traits[0].has("strength")
	first.alive = false
	for h in 24 * 8:
		tm._fade_traits(t)
	var half := float(t.traits[0].get("strength", 1.0))
	var n_half := 0
	var n_full := 0
	for s in 200:
		var c1 := InheritanceSystem.compose(t, 9000 + s, ctx)
		n_half += 1 if c1["ok"] and float(c1["genes"].get("horn_size", 0.0)) > 0.0 else 0
	t.traits[0].erase("strength")
	for s in 200:
		var c2 := InheritanceSystem.compose(t, 9000 + s, ctx)
		n_full += 1 if c2["ok"] and float(c2["genes"].get("horn_size", 0.0)) > 0.0 else 0
	t.traits[0]["strength"] = half
	for h in 24 * 9:
		tm._fade_traits(t)
	_check("Z24 Zurück zum Ursprung: getragen bleibt das Tiermerkmal; ohne lebenden Träger ist es nach 8 Tagen halb verblasst (%.2f; %d statt %d von 200 Keimen mit Hörnern) und nach 16 Tagen vergessen; das Merkmal eines Wesens bleibt" % [half, n_half, n_full],
		kept and absf(half - 0.5) < 0.02 and n_half < n_full * 0.75 and n_half > 0 and t.traits.size() == 1 and str(t.traits[0]["trait"]) == "hautfarbe")


# ── Z25 Leistung mit Tieren und 50 Wesen (Abnahme 1.9) ───

func _t25_performance() -> void:
	var life := _env()
	life.sim.settings["fixed_population"] = true          # 50 Wesen wie bis 1.5.1
	life.new_game(MapTemplate.load_id("seenland").default_seed, "seenland")
	var ctx := life.ctx
	_run(life, 20.0)
	life.modules.reset_timing()
	life.perf["ticks"] = 0
	life.perf["sum_us"] = 0
	_run(life, 40.0)
	var avg := float(life.perf["sum_us"]) / maxf(1.0, float(life.perf["ticks"])) / 1000.0
	var mods: Dictionary = life.modules.timing_report()["modules"]
	var an := float(mods["ecology.animals"]["avg_ms"])
	_check("Z25 „Seenland“ mit %d Wesen und %d Tieren: Takt im Mittel %.2f ms (unter 16,7 ms), davon Tiere %.2f ms; Prüfung ohne Befund" % [ctx.creatures.size(), ctx.animals.size(), avg, an],
		ctx.creatures.size() >= 50 and ctx.animals.size() >= 10 and avg < 16.7 and life.audit().is_empty(), "; ".join(life.audit()).substr(0, 300))
	notes.append("Z25 Takt mit 50 Wesen und %d Tieren auf „Seenland“: %.2f ms, Tiere %.2f ms (abhängig von Rechner und Auslastung)" % [ctx.animals.size(), avg, an])


# ── Z26 Unerreichbares Futter (Fund im Beobachtungslauf 1.9) ───

func _t26_no_way() -> void:
	var life := _game()
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	_clear_creatures(life)
	var cs := ctx.terrain.cell_size()
	var berries: Array = []
	for fid in ctx.foods:
		if (ctx.foods[fid] as FoodSource).food_id == "N001":
			berries.append(ctx.foods[fid])
	# Stelle im See, in deren Umkreis von 1,3 m nichts begehbar ist, und ein Uferplatz 3 bis 8 m davon entfernt
	var lake := Vector2i(-1, -1)
	var shore := Vector2i(-1, -1)
	var n := ceili(1.3 / cs)
	for z in range(n, ctx.nav.d - n):
		for x in range(n, ctx.nav.w - n):
			if lake.x >= 0 or ctx.terrain.water_depth_m(x, z) < 0.3:
				continue
			var wet := true
			for dz in range(-n, n + 1):
				for dx in range(-n, n + 1):
					wet = wet and not ctx.nav.is_walkable(Vector2i(x + dx, z + dz))
			if wet:
				lake = Vector2i(x, z)
	if lake.x >= 0:
		var best := 1e9
		for z in ctx.nav.d:
			for x in ctx.nav.w:
				var c := Vector2i(x, z)
				var dl := Vector2(c - lake).length() * cs
				if ctx.nav.is_walkable(c) and ctx.terrain.water_depth_m(x, z) <= 0.0 and dl >= 3.0 and dl < best:
					best = dl
					shore = c
	if lake.x < 0 or shore.x < 0 or berries.size() < 2:
		_check("Z26 Prüfstelle am See gefunden", false, "See %s, Ufer %s, Beeren %d" % [str(lake), str(shore), berries.size()])
		return
	for f in berries:
		(f as FoodSource).amount_kg = 0.0
	var far: FoodSource = berries[0]
	var near: FoodSource = berries[1]
	far.position = ctx.nav.col_center(lake)
	far.amount_kg = 1.0
	var a := _animal(life, "beerenesser", ctx.nav.col_center(shore), 0, 1.0, "f", 0.2)
	# das erreichbare Futter liegt weiter weg als das im See
	var d_lake := ctx.distance_xz(a.position, far.position)
	var spot := Vector2i(-1, -1)
	for z in ctx.nav.d:
		for x in ctx.nav.w:
			var c := Vector2i(x, z)
			var dd := ctx.distance_xz(a.position, ctx.nav.col_center(c))
			if spot.x < 0 and ctx.nav.is_walkable(c) and dd > d_lake + 2.5 and dd < 12.0 and bool(ctx.nav.find_path(shore, c, 0.3)["ok"]):
				spot = c
	near.position = ctx.nav.col_center(spot)
	near.position.y = ctx.nav.ground_y(spot)
	near.amount_kg = 1.0
	var failed0 := int(ctx.nav.stats["failed"])
	var exp0 := int(ctx.nav.stats["expansions"])
	var probe: Dictionary = ctx.nav.find_path(shore, lake, 0.8)
	var probe_exp := int(ctx.nav.stats["expansions"]) - exp0
	_run(life, 45.0)
	var tries := int(ctx.nav.stats["failed"]) - failed0 - 1
	_check("Z26 Futter im See (%.1f m) ist näher als das erreichbare (%.1f m): Das Tier versucht es %d-mal, merkt sich die Stelle und frisst dann vom erreichbaren (%.0f g gefressen)" % [d_lake, ctx.distance_xz(ctx.nav.col_center(shore), near.position), tries, float(a.book["eaten_kg"]) * 1000.0],
		not probe["ok"] and tries >= 1 and tries <= 4 and float(a.book["eaten_kg"]) > 0.1 and 1.0 - near.amount_kg > 0.1 and absf(far.amount_kg - 1.0) < 0.02 and a.no_way.size() >= 1,
		"im See noch %.4f kg, am anderen Platz %.4f kg / %s / %s / %s" % [far.amount_kg, near.amount_kg, a.behavior_state, a.behavior_reason, str(a.no_way)])
	_check("Z26 Ein Ziel, in dessen Ankunftskreis nichts begehbar ist, weist die Wegsuche der großen Karten ohne Suche ab (%d Knoten; Meldung „%s“)" % [_far_goal_expansions(life, lake), str(probe["reason"])],
		_far_goal_expansions(life, lake) == 0 and probe_exp >= 0)
	var back := Animal.from_dict(JSON.parse_string(JSON.stringify(a.to_dict(), "", true, true)), life.sim.materials)
	var b: Dictionary = sys.bcfg()
	var here := AnimalBehavior.no_way_to(a, far.position, ctx, b)
	for e in a.no_way:
		e[2] = ctx.now() - 1.0
	_check("Z26 Die Erinnerung steht im Spielstand und verfällt nach %.0f s; ohne Erinnerung steht nichts im Spielstand" % float(b["no_way_s"]),
		(back["errors"] as Array).is_empty() and (back["animal"] as Animal).no_way.size() == a.no_way.size() and here and not AnimalBehavior.no_way_to(a, far.position, ctx, b)
		and not _animal(life, "beerenesser", a.position).to_dict().has("no_way"))


## Knoten, die die Wegsuche der großen Karten für ein nicht begehbares Ziel aufwendet.


# ── Z27 Startbestand und Winterfutter (Plan T31) ─────────

func _t27_winter_fodder() -> void:
	# a) Startbestand: nur die erste Stufe, Paare, Bedarf unter dem, was die Karte trägt
	var big := _env()
	big.new_game(12345, "seenland")
	var bsys: AnimalSystem = big.ctx.animals_sys
	var by := {}
	var heavy := 0.0
	var need_j := 0.0
	var first := true
	for id in big.ctx.animals:
		var an: Animal = big.ctx.animals[id]
		if not by.has(an.species_id):
			by[an.species_id] = {"f": 0, "m": 0}
		by[an.species_id][an.sex] += 1
		first = first and an.stage == 0
		heavy = maxf(heavy, an.mass_kg)
		if bsys.eats_litter(an.species_id):
			need_j += float(an.mcfg["basal_w_per_kg"]) * an.mass_kg * 600.0
	var pairs := true
	for k in by:
		if int(by[k]["f"]) + int(by[k]["m"]) >= 2:
			pairs = pairs and absi(int(by[k]["f"]) - int(by[k]["m"])) <= 1
	var leaf := 0.0
	for pid in big.ctx.ecology.plants:
		leaf += (big.ctx.ecology.plants[pid] as Plant).leaf
	var m: Dictionary = bsys.cfg["metabolism"]
	var green := need_j / (float(m["leaf_energy_j_per_kg_dm"]) * float(m["digest"]["plant"]))
	_check("Z27 Start auf „Seenland“: %d Tiere, nur die erste Stufe (schwerstes %.0f kg), Geschlechter ausgeglichen; Pflanzen- und Allesfresser brauchen %.1f kg Blätter am Tag von %.1f kg vorhandenen" % [big.ctx.animals.size(), heavy, green, leaf],
		big.ctx.animals.size() >= 10 and first and heavy < 60.0 and pairs and green < 0.35 * leaf, str(by))
	# b) dürres Gras und Laub
	var life := _game()
	_clear_creatures(life)
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	var eco: EcologySystem = ctx.ecology
	var p := _free_spot(life, Vector3(16, 0, 16), 2.0)
	var a := _animal(life, "grasfresser", p, 0, 1.0, "f", 0.15)
	a.behavior_enabled = false
	var c := eco.cell_of(a.position)
	var l0 := eco.litter[c]
	var e0 := a.metabolism.energy_j
	var started := AnimalBehavior._litter_step(a, ctx, sys, sys.bcfg(), null)
	var why := a.behavior_reason
	var t0 := a.metabolism.totals["food_energy_j"] as float
	_run(life, 7.0)
	var took := float(eco.book.get("grazed_litter_dm", 0.0))
	var gain := (a.metabolism.totals["food_energy_j"] as float) - t0
	var eb := eco.balance(ctx.foods)
	_check("Z27 Ohne grüne Blätter frisst ein hungriges Tier dürres Gras und Laub (%.0f g, %.0f J = ein Viertel der Energie): %s" % [took * 1000.0, gain, why], started and took > 0.02 and absf(gain - took * float(m["leaf_energy_j_per_kg_dm"]) * float(m["digest"]["dry"])) < 1e-6 and a.metabolism.energy_j > e0 - 60.0
		and absf(took - float(sys.book.get("litter_dm", 0.0))) < 1e-12)
	_check("Z27 Beide Ökosystem-Bilanzen geschlossen (%.10f / %.10f), der Kot liegt wieder in der Streu (%.3f → %.3f kg)" % [float(eb["dm_err"]), float(eb["n_err"]), l0, eco.litter[c]], absf(float(eb["dm_err"])) < 1e-6 and absf(float(eb["n_err"])) < 1e-7 and eco.litter[c] < l0 and eco.litter[c] > l0 - took)
	var rest := eco.graze_litter(a.position, 1000.0, float(sys.bcfg()["litter_min_kg_m2"]))
	_check("Z27 Ein Rest bleibt immer liegen; satte Tiere und Fleischfresser fressen keine Streu", float(rest["dm"]) > 0.0 and absf(eco.litter[c] - float(sys.bcfg()["litter_min_kg_m2"]) * eco._cell_area_at(c % eco.gw, c / eco.gw)) < 1e-9
		and not sys.eats_litter("schattenwolf") and not AnimalBehavior._litter_step(_animal(life, "grasfresser", _free_spot(life, p + Vector3(4, 0, 0), 1.0), 0, 1.0, "m", 0.9), ctx, sys, sys.bcfg(), null))


# ── Z28 Zu- und Abwanderung am Kartenrand (Plan T32) ─────

func _t28_migration() -> void:
	var life := _env()
	life.new_game(12345, "seenland")
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	_clear_creatures(life)
	var mc: Dictionary = sys.cfg["migration"]
	var mc0 := mc.duplicate(true)
	var edges := sys.edge_cells()
	var on_edge := true
	for c in edges:
		on_edge = on_edge and (c.x == 0 or c.y == 0 or c.x == ctx.nav.w - 1 or c.y == ctx.nav.d - 1) and ctx.nav.is_walkable(c)
	_check("Z28 „Seenland“ geht am Rand weiter: %d begehbare Randzellen; Maß für den Zuzug ist der Startbestand der Karte: %s" % [edges.size(), str(sys.wanted)],
		edges.size() > 40 and on_edge and sys.wanted.size() == 5 and float(sys.wanted["grasfresser"]) > float(sys.wanted["schattenwolf"]))
	# a) Zuzug: der Bestand fehlt, mit der Zeit kommen Tiere über den Rand
	for id in sys.living_ids().duplicate():
		sys.leave(ctx.animals[id], "Prüfung")
	var gone := sys.alive_count() == 0 and ctx.animals.is_empty()
	var au0 := sys.audit()
	mc["in_per_missing_day"] = {"herbivore": 2.0, "omnivore": 2.0, "carnivore": 2.0}
	var arrived: Array = []
	for k in 8:
		ctx.sim.clock.sim_time_s += 150.0
		var before := ctx.animals.keys()
		sys._migration_tick(600.0)
		for id in ctx.animals:
			if not id in before:
				arrived.append(ctx.animals[id])
	var at_rim := true
	for a in arrived:
		var col := ctx.nav.world_to_col((a as Animal).position)
		at_rim = at_rim and (col.x == 0 or col.y == 0 or col.x == ctx.nav.w - 1 or col.y == ctx.nav.d - 1) and (a as Animal).stage == 0
	var over := false
	for k in 40:
		ctx.sim.clock.sim_time_s += 150.0
		sys._migration_tick(600.0)
	var by: Dictionary = sys.metrics()["tiere_je_art"]
	for key in by:
		over = over or float(by[key]) > float(sys.wanted[key]) + 0.5
	_check("Z28 Alle Tiere fort, Massenbilanz geschlossen; danach kommen über den Rand neue (%d in zwei Tagen bei hoher Rate), nie mehr als der Startbestand der Karte: %s" % [arrived.size(), str(by)],
		gone and au0.is_empty() and arrived.size() >= 3 and at_rim and not over and by.size() == 5 and sys.audit().is_empty() and int(sys.stats["arrived"]) == sys.alive_count(), str(sys.audit()) + str(sys.balance()))
	# b) gleicher Stand, gleiche Zeit → gleicher Zuzug (auch nach dem Laden)
	mc["in_per_missing_day"] = mc0["in_per_missing_day"]
	var d := sys.save_section()
	_check("Z28 Der Startbestand als Maß und die Zeit der letzten Prüfung stehen im Spielstand", (d["animals_wanted"] as Dictionary).size() == 5 and float(d["animals_mig_t"]) > 0.0 and float(d["animals_book"]["arrived_kg"]) > 0.0)
	# c) Abzug: hungrig und nichts zu fressen in Sicht → zum Rand und fort, kein Kadaver
	for id in sys.living_ids().duplicate():
		sys.leave(ctx.animals[id], "Prüfung")
	mc["in_per_missing_day"] = {}
	sys._edges = edges
	var spot := Vector3.INF
	for c in edges:
		var q := ctx.nav.col_center(Vector2i(clampi(c.x, 10, ctx.nav.w - 11), clampi(c.y, 10, ctx.nav.d - 11)))
		if spot == Vector3.INF and ctx.nav.is_walkable(ctx.nav.world_to_col(q)) and bool(ctx.nav.find_path(ctx.nav.world_to_col(q), c, 0.5)["ok"]):
			spot = q
	var wolf := _animal(life, "schattenwolf", spot, 0, 1.0, "m", 0.05)
	var full := _animal(life, "schattenwolf", spot + Vector3(1.0, 0, 0), 0, 1.0, "f", 0.95)
	full.rng.seed = 5
	var kg := wolf.mass_kg
	var left0 := float(sys.book["left_kg"])
	var died0 := int(sys.stats["died"])
	var why := ""
	for i in 90:
		_run(life, 1.0)
		if ctx.animals.has(wolf.id):
			why = wolf.behavior_reason
		else:
			break
	_check("Z28 Ein hungriger Wolf ohne Beute zieht über den Rand fort (%s); ein satter bleibt; kein Kadaver, Masse gebucht" % why,
		not ctx.animals.has(wolf.id) and ctx.animals.has(full.id) and int(sys.stats["died"]) == died0 and absf(float(sys.book["left_kg"]) - left0 - kg) < 0.2 and sys.audit().is_empty() and life.audit().is_empty(),
		"%s %s" % [str(sys.audit()), str(life.audit()).left(200)])
	# d) eine Insel hat keinen begehbaren Rand; abgeschaltet gibt es nichts davon
	var isl := _env()
	isl.new_game(12345, "insel")
	mc["enabled"] = false
	var t0 := ctx.animals.size()
	sys._mig_t = -1.0
	for k in 20:
		ctx.sim.clock.sim_time_s += 150.0
		sys._migration_tick(600.0)
	_check("Z28 Eine Insel hat keinen begehbaren Rand (%d Zellen) – dort kommt und geht niemand; abgeschaltet kommt auch hier keines" % isl.ctx.animals_sys.edge_cells().size(),
		isl.ctx.animals_sys.edge_cells().is_empty() and ctx.animals.size() == t0)
	mc.clear()
	mc.merge(mc0, true)


# ── Z29 Bestand im Gleichgewicht (Alpha 1.11, Plan T34) ─────

func _t29_balance() -> void:
	# a) Notnahrung macht niemanden zur nächsten Stufe
	var life := _game()
	_clear_creatures(life)
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	var p := _free_spot(life, Vector3(16, 0, 16), 2.0)
	var a := _animal(life, "grasfresser", p, 0, 1.0, "f", 0.9)
	var b := _animal(life, "grasfresser", _free_spot(life, p + Vector3(5, 0, 0), 2.0), 0, 1.0, "f", 0.9)
	a.behavior_enabled = false
	b.behavior_enabled = false
	for i in 200:
		sys.digest(a, 0.1, sys.litter_props(0.01), "dry")
		sys.digest(b, 0.1, sys.leaf_props(), "plant")
	sys._grow(a, 1.0, 600.0)
	sys._grow(b, 1.0, 600.0)
	_check("Z29 20 kg dürres Gras: gefressen gezählt (%.0f kg), aber keine höhere Stufe (%d); 20 kg grüne Blätter: Stufe %d" % [float(a.book["eaten_plant_kg"]), a.stage, b.stage],
		a.stage == 0 and b.stage == 1 and absf(float(a.book["eaten_plant_kg"]) - 20.0) < 1e-9 and float(a.stage_progress["plant_kg"]) == 0.0)
	# b) ringsum abgefressen: weiter zur nächsten Stelle in Sicht, das Revier wandert mit
	var big := _env()
	big.new_game(12345, "seenland")
	var c2 := big.ctx
	var s2: AnimalSystem = c2.animals_sys
	var eco: EcologySystem = c2.ecology
	_clear_creatures(big)
	for id in s2.living_ids().duplicate():
		s2.leave(c2.animals[id], "Prüfung")
	var mc: Dictionary = s2.cfg["migration"]
	var mc0 := mc.duplicate(true)
	mc["in_per_missing_day"] = {}
	var lm := float(s2.bcfg()["litter_min_kg_m2"])
	var spot := Vector3.INF
	var edge := Vector3.INF
	for c in s2.edge_cells():
		var q := c2.nav.col_center(Vector2i(clampi(c.x, 50, c2.nav.w - 51), clampi(c.y, 50, c2.nav.d - 51)))
		if c2.nav.is_walkable(c2.nav.world_to_col(q)) and c2.nav.water_depth(c2.nav.world_to_col(q)) <= 0.0 and bool(c2.nav.find_path(c2.nav.world_to_col(q), c, 0.5)["ok"]):
			spot = q
			edge = c2.nav.col_center(c)
			break
	for pid in eco.plants_near(spot, 40.0):
		eco.graze(eco.plants[pid], 1000.0, 1.0)
	for fid in c2.foods.keys():          # auch keine Beeren in Sicht (Testaufbau)
		if c2.distance_xz((c2.foods[fid] as FoodSource).position, spot) < 40.0:
			c2.foods.erase(fid)
	for i in eco.litter.size():          # alles abgefressen bis auf den Rest …
		eco.graze_litter(Vector3((float(i % eco.gw) + 0.5) * eco.grid_m, 0, (float(i / eco.gw) + 0.5) * eco.grid_m), 1.0e6, lm)
	var there := Vector3.INF
	for k in 24:          # … nur an einer Stelle in rund 9 m Entfernung liegt noch etwas
		var q := spot + Vector3(cos(TAU * k / 24.0), 0, sin(TAU * k / 24.0)) * 9.0
		var way: Dictionary = c2.nav.find_path(c2.nav.world_to_col(spot), c2.nav.world_to_col(q), 0.5)
		if way["ok"] and (way["path"] as Array).size() < 40:
			there = q
			break
	eco.add_organic(there, 6.0, 0.06, "dung")
	var g := _animal(big, "grasfresser", spot, 0, 1.0, "f", 0.3)
	g.home = spot
	var why := ""
	for i in 60:
		_run(big, 1.0)
		if g.behavior_reason.contains("ringsum"):
			why = g.behavior_reason
		if float(eco.book.get("grazed_litter_dm", 0.0)) > 0.0 and g.metabolism.hunger() < 0.6:
			break
	_check("Z29 Ringsum abgefressen: es geht zur nächsten Stelle in Sicht und frisst dort (%s; Hunger danach %.0f %%); das Revier ist %.1f m mitgewandert" % [why, g.metabolism.hunger() * 100.0, c2.distance_xz(g.home, spot)],
		why != "" and c2.distance_xz(g.position, there) < 3.0 and g.metabolism.hunger() < 0.69 and c2.distance_xz(g.home, spot) > 2.0, "%s | %s" % [g.behavior_reason, str(there)])
	# c) leerer Speicher, nichts in Sicht, aber ein alter Futterplatz im Kopf: fortziehen statt dort zu verhungern
	s2.leave(g, "Prüfung")
	eco.graze_litter(there, 1.0e6, lm)
	var h := _animal(big, "grasfresser", spot, 0, 1.0, "f", 0.0)
	h.health.starvation = 0.06
	h.food_places = [{"pos": [spot.x + 12.0, spot.y, spot.z], "t": c2.now(), "kind": "gras"}]
	var died0 := int(s2.stats["died"])
	var t0 := c2.now()
	why = ""
	while c2.animals.has(h.id) and h.alive and c2.now() - t0 < 400.0:
		_run(big, 1.0)
		if c2.animals.has(h.id):
			why = h.behavior_reason
	_check("Z29 Mit leerem Speicher zieht ein Tier über den %.0f m entfernten Rand fort, bevor es stirbt (%.0f s; %s)" % [c2.distance_xz(spot, edge), c2.now() - t0, why],
		not c2.animals.has(h.id) and int(s2.stats["died"]) == died0 and s2.audit().is_empty(), "%s Verhungern %.2f" % [str(s2.audit()), h.health.starvation])
	mc.clear()
	mc.merge(mc0, true)


func _far_goal_expansions(life: LifeSimulation, goal: Vector2i) -> int:
	var nav: NavigationService = life.ctx.nav
	var from := nav.world_to_col(_free_spot(life, Vector3(3, 0, 3), 1.0))
	var r: Dictionary = nav._find_path_h(from, goal, 0.8, "mittel")
	return int(r["expansions"]) if not r["ok"] else -1
