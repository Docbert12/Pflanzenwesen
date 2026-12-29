class_name TestHusbandry
extends RefCounted
## Abnahmetests Alpha 1.11 – Zähmung, Zucht, Lastentragen, Landwirtschaft, Haltbarmachen (Plan: docs/plan_alpha_1_11.md;
## Prompt 8 §21.7–17). Gezielte Regeltests; eigenständiges Verhalten misst der Beobachtungslauf.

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
	for f in [_t01_habituation, _t02_individual, _t03_bad_contact, _t04_follow, _t05_breeding, _t06_pack, _t07_seed_and_soil,
			_t08_sow_germinate, _t09_water, _t10_knowledge, _t11_preserve, _t12_tanning, _t13_save, _t14_lichtung, _t15_options, _t16_stays]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Haltung-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Haltung] " + name, "ok": ok, "detail": detail})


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


## „Lichtung im Jahreslauf“ (Profil kreislauf); Wesen ohne eigenes Verhalten, Tiere eingeschaltet, Wesen in die Ecke gestellt.
func _game() -> LifeSimulation:
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	for cid in life.ctx.creatures:
		(life.ctx.creatures[cid] as Creature).behavior_enabled = false
		# Testaufbau: satt beginnen – Wesen ohne eigenes Verhalten essen nicht und verhungerten sonst während langer Prüfungen
		var mb: Metabolism = (life.ctx.creatures[cid] as Creature).metabolism
		mb.energy_j = mb.energy_capacity_j
		mb.start_energy_j = mb.energy_j          # Startwert der Energiebilanz des Wesens (Spielbeginn, t = 0)
	life.ctx.animals_sys.enabled = true
	return life


func _ids(life: LifeSimulation) -> Array:
	var ids := life.ctx.creatures.keys()
	ids.sort()
	return ids


func _animal(life: LifeSimulation, key: String, pos: Vector3, stage: int = 0, size: float = 1.0, sex: String = "f", energy: float = 0.6, genes: Dictionary = {}) -> Animal:
	var ctx := life.ctx
	var col := ctx.nav.world_to_col(pos)
	pos.y = ctx.nav.ground_y(col)
	var g := {"size_factor": 1.0, "speed_factor": 1.0}
	g.merge(genes, true)
	var a: Animal = ctx.animals_sys.make_animal(key, stage, size, g, pos, sex, 777 + ctx.animals.size(), energy)
	ctx.animals_sys.book["start_kg"] += a.mass_kg
	return a


func _run(life: LifeSimulation, seconds: float) -> void:
	for i in int(seconds / DT):
		life.step(DT)


func _free_spot(life: LifeSimulation, near: Vector3, r: float) -> Vector3:
	var ctx := life.ctx
	for k in 200:
		var p := near + Vector3(cos(k * 2.399) * r * (0.3 + 0.7 * float(k % 7) / 7.0), 0, sin(k * 2.399) * r * (0.3 + 0.7 * float(k % 7) / 7.0))
		var c := ctx.nav.world_to_col(p)
		if ctx.nav.in_bounds(c) and ctx.nav.is_walkable(c) and ctx.terrain.water_depth_m(c.x, c.y) <= 0.0:
			return ctx.nav.col_center(c)
	return near


## Alle Wesen in eine Ecke (ohne Verhalten), außer den angegebenen.
func _park(life: LifeSimulation, keep: Array) -> void:
	var ctx := life.ctx
	var corner := _free_spot(life, Vector3(1.5, 0, 1.5), 1.0)
	for cid in ctx.creatures:
		if not cid in keep:
			(ctx.creatures[cid] as Creature).position = corner
	ctx.rebuild_spatial_hash()


func _item(life: LifeSimulation, food_id: String, kg: float, pos: Vector3, carrier: int = 0) -> FoodItem:
	var ctx := life.ctx
	var props: Dictionary = ctx.animals_sys.food_props(food_id)
	var it := ctx.create_item({"food_id": food_id, "kind": "test", "energy_j_per_kg": float(props["energy_j_per_kg"]), "nutrients_g_per_kg": float(props["nutrients_g_per_kg"])}, kg, carrier, pos, 0)
	ctx.ledger.god_kg += kg          # Testvorrat (göttlich gebucht, Nahrungsbilanz bleibt geschlossen)
	return it


func _wait_action(life: LifeSimulation, cid: int, max_s: float = 120.0) -> Dictionary:
	var t := 0.0
	while life.ctx.executor.running.has(cid) and t < max_s:
		_run(life, 0.5)
		t += 0.5
	var hist: Array = life.ctx.executor.history
	for i in range(hist.size() - 1, -1, -1):
		if int(hist[i]["actor"]) == cid:
			return hist[i]
	return {}


## Testaufbau: das Wesen bleibt während einer langen Handlung satt (gebucht als aufgenommene Nahrungsenergie, damit die
## Energiebilanz des Wesens geschlossen bleibt) – Wesen ohne eigenes Verhalten essen nicht.
func _feed(cr: Creature) -> void:
	var d := cr.metabolism.energy_capacity_j - cr.metabolism.energy_j
	if d > 0.0:
		cr.metabolism.energy_j += d
		cr.metabolism.totals["food_energy_j"] = float(cr.metabolism.totals["food_energy_j"]) + d


func _wait_action_fed(life: LifeSimulation, cid: int, max_s: float) -> Dictionary:
	var t := 0.0
	var cr: Creature = life.ctx.creatures[cid]
	while life.ctx.executor.running.has(cid) and t < max_s:
		if int(t) % 60 == 0:
			_feed(cr)
		_run(life, 0.5)
		t += 0.5
	var hist: Array = life.ctx.executor.history
	for i in range(hist.size() - 1, -1, -1):
		if int(hist[i]["actor"]) == cid:
			return hist[i]
	return {}


# ── Z1 Gewöhnung und Vertrauen (§21.8) ──────────────

func _t01_habituation() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var an := _animal(life, "grasfresser", _free_spot(life, cr.position + Vector3(5, 0, 0), 1.0), 0, 1.0, "f", 0.4)
	an.behavior_enabled = false
	an.boldness = 0.5
	ctx.rebuild_spatial_hash()
	ctx.animals_sys.rebuild_hash()
	var one := AnimalRelation.positive(ctx, an, cr.id, "feed", 1.0).duplicate()
	_check("Z1 Ein einzelnes Füttern macht nicht zahm: Vertrautheit %.3f, Vertrauen %.3f (Schwelle %.1f)" % [float(one["fam"]), float(one["trust"]), float(AnimalRelation.rcfg(ctx).get("tame_trust", 0.6))],
		not AnimalRelation.is_tame(ctx, an, cr.id) and float(one["trust"]) > 0.0)
	var n := 1
	while not AnimalRelation.is_tame(ctx, an, cr.id) and n < 400:
		AnimalRelation.positive(ctx, an, cr.id, "feed", 1.0)
		n += 1
	_check("Z1 Wiederholte gute Kontakte (Füttern) machen das Tier zahm – nach %d Kontakten (%s)" % [n, AnimalRelation.describe(ctx, an, cr.id)],
		AnimalRelation.is_tame(ctx, an, cr.id) and n > 5 and n < 400)
	# Art und Temperament wirken: der Fleischfresser gewinnt mit denselben Kontakten viel weniger Vertrauen
	var wolf := _animal(life, "schattenwolf", _free_spot(life, cr.position + Vector3(-6, 0, 0), 1.0), 0, 1.0, "m", 0.4)
	wolf.behavior_enabled = false
	wolf.boldness = 0.5
	for k in n:
		AnimalRelation.positive(ctx, wolf, cr.id, "feed", 1.0)
	_check("Z1 Art wirkt: ein Schattenwolf mit denselben %d Kontakten hat Vertrauen %.2f statt %.2f – nicht zahm" % [n, AnimalRelation.value(wolf, cr.id, "trust"), AnimalRelation.value(an, cr.id, "trust")],
		AnimalRelation.value(wolf, cr.id, "trust") < AnimalRelation.value(an, cr.id, "trust") * 0.6 and not AnimalRelation.is_tame(ctx, wolf, cr.id))
	# Füttern über die Handlung: das Tier frisst wirklich (Nahrungsbilanz), Hunger stärkt den Kontakt
	var an2 := _animal(life, "grasfresser", cr.position + Vector3(0.9, 0, 0), 0, 1.0, "f", 0.3)
	an2.behavior_enabled = false
	var it := _item(life, "F002", 0.1, cr.position, cr.id)
	cr.carried_item_id = it.id
	var l0 := ctx.ledger.balance_error(ctx)
	var e0 := an2.metabolism.energy_j
	var r := ctx.executor.request(cr.id, "feed_animal", an2.id)
	var h := _wait_action(life, cr.id, 10.0)
	_check("Z1 Handlung feed_animal: das Tier frisst die Portion aus der Hand (%s), Energie %.0f → %.0f J, Nahrungsbilanz geschlossen (%.10f)" % [str(h.get("message", "")).substr(0, 90), e0, an2.metabolism.energy_j, ctx.ledger.balance_error(ctx) - l0],
		(r["result"] as ActionResult).ok and str(h.get("status", "")) == "succeeded" and not ctx.items.has(it.id) and an2.metabolism.energy_j > e0
		and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9 and AnimalRelation.value(an2, cr.id, "trust") > 0.0)
	# Gewöhnung: friedliche Nähe macht vertraut, aber nicht vertrauensvoll
	var an3 := _animal(life, "grasfresser", cr.position + Vector3(3.0, 0, 0), 0, 1.0, "f", 1.0)
	an3.behavior_enabled = false
	ctx.animals_sys.rebuild_hash()
	for k in 120:
		AnimalBehavior._perceive(an3, ctx, ctx.animals_sys, ctx.animals_sys.bcfg())
	_check("Z1 Gewöhnung: 120 s friedliche Nähe → Vertrautheit %.3f, Vertrauen %.3f (Gewöhnung ist nicht Vertrauen)" % [AnimalRelation.value(an3, cr.id, "fam"), AnimalRelation.value(an3, cr.id, "trust")],
		AnimalRelation.value(an3, cr.id, "fam") > 0.05 and AnimalRelation.value(an3, cr.id, "trust") == 0.0)


# ── Z2 zahm nur gegenüber einzelnen Wesen (§21.9) ───

func _t02_individual() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	_park(life, [a.id, b.id])
	var p := _free_spot(life, Vector3(18, 0, 14), 2.0)
	var an := _animal(life, "grasfresser", p, 0, 1.0, "f", 1.0)
	an.boldness = 0.3
	for k in 200:
		AnimalRelation.positive(ctx, an, a.id, "feed", 1.0)
	a.position = p + Vector3(1.5, 0, 0)
	b.position = _free_spot(life, p + Vector3(-25, 0, 0), 1.0)
	ctx.rebuild_spatial_hash()
	ctx.animals_sys.rebuild_hash()
	AnimalBehavior._perceive(an, ctx, ctx.animals_sys, ctx.animals_sys.bcfg())
	var t_a := AnimalBehavior._threat(an, ctx, ctx.animals_sys, ctx.animals_sys.bcfg(), ctx.animals_sys.species(an.species_id))
	a.position = _free_spot(life, p + Vector3(-25, 0, 0), 1.0)
	b.position = p + Vector3(1.5, 0, 0)
	ctx.rebuild_spatial_hash()
	AnimalBehavior._perceive(an, ctx, ctx.animals_sys, ctx.animals_sys.bcfg())
	var t_b := AnimalBehavior._threat(an, ctx, ctx.animals_sys, ctx.animals_sys.bcfg(), ctx.animals_sys.species(an.species_id))
	_check("Z2 Zahm gegenüber #%d (%s): in 1,5 m keine Flucht (%s); vor dem fremden #%d flieht es (%s)" % [a.id, AnimalRelation.describe(ctx, an, a.id), str(t_a.get("why", "–")), b.id, str(t_b.get("why", "–"))],
		AnimalRelation.is_tame(ctx, an, a.id) and not AnimalRelation.is_tame(ctx, an, b.id) and t_a.is_empty() and int(t_b.get("id", 0)) == b.id)
	_check("Z2 Zahm heißt nicht Eigentum: kein Besitzer am Tier, die Beziehung steht nur im Gedächtnis des Tieres",
		not an.to_dict().has("owner") and an.known.has(a.id))


# ── Z3 schlechte Behandlung (§21.10) ────────────────

func _t03_bad_contact() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	_park(life, [a.id])
	var p := _free_spot(life, Vector3(18, 0, 14), 2.0)
	var an := _animal(life, "grasfresser", p, 0, 1.0, "f", 1.0)
	for k in 200:
		AnimalRelation.positive(ctx, an, a.id, "feed", 1.0)
	var tr0 := AnimalRelation.value(an, a.id, "trust")
	AnimalEncounter.hurt(ctx, an, a, 0.05, "Schlag")
	var tr1 := AnimalRelation.value(an, a.id, "trust")
	a.position = _free_spot(life, p + Vector3(3.0, 0, 0), 0.5)   # auf dem Boden (sonst steckt es im Gelände und ist nicht zu sehen)
	ctx.rebuild_spatial_hash()
	AnimalBehavior._perceive(an, ctx, ctx.animals_sys, ctx.animals_sys.bcfg())
	var th := AnimalBehavior._threat(an, ctx, ctx.animals_sys, ctx.animals_sys.bcfg(), ctx.animals_sys.species(an.species_id))
	_check("Z3 Ein Schlag des Vertrauten: Vertrauen %.2f → %.2f, nicht mehr zahm, Flucht (%s); bedrohliche Kontakte %d" % [tr0, tr1, str(th.get("why", "–")), int(an.known[a.id].get("neg", 0))],
		tr0 >= 0.6 and tr1 < tr0 - 0.5 and not AnimalRelation.is_tame(ctx, an, a.id) and int(th.get("id", 0)) == a.id)
	# Jungtiere erben die Beziehung nicht
	var m := _animal(life, "grasfresser", p + Vector3(0.8, 0, 0), 0, 1.0, "m", 1.0)
	for k in 200:
		AnimalRelation.positive(ctx, m, a.id, "feed", 1.0)
	ctx.animals_sys.cfg["reproduction"]["gestation_days"] = 0.05
	an.metabolism.energy_j = an.metabolism.energy_capacity_j
	m.metabolism.energy_j = m.metabolism.energy_capacity_j
	an.behavior_enabled = false
	m.behavior_enabled = false
	var ok_mate = ctx.animals_sys.mate(an, m)
	var n0 := ctx.animals.size()
	_run(life, 60.0)
	var young: Animal = null
	for id in ctx.animals:
		var x: Animal = ctx.animals[id]
		if an.id in x.parents:
			young = x
	# geerbt würde Vertrauen oder Folgen; eigene Gewöhnung durch Sehen nach der Geburt ist erlaubt (höchstens habituate_per_s × Zeit)
	var yt := AnimalRelation.value(young, a.id, "trust") if young != null else -1.0
	var yf := AnimalRelation.value(young, a.id, "follow") if young != null else -1.0
	var yfam := AnimalRelation.value(young, a.id, "fam") if young != null else -1.0
	_check("Z3 Ein Jungtier zahmer Eltern beginnt ohne Beziehung zum Wesen: Vertrauen %.2f, Folgen %.2f, nicht zahm; nur eigene Gewöhnung durch Sehen (Vertrautheit %.3f)" % [yt, yf, yfam],
		ok_mate and young != null and yt == 0.0 and yf == 0.0 and not AnimalRelation.is_tame(ctx, young, a.id) and yfam <= float(AnimalRelation.rcfg(ctx).get("habituate_per_s", 0.0008)) * 61.0)


# ── Z4 Folgen lernen ────────────────────────────────

func _t04_follow() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var an := _animal(life, "grasfresser", cr.position + Vector3(1.0, 0, 0), 0, 1.0, "f", 0.3)
	an.behavior_enabled = false
	var r0 := ctx.executor.request(cr.id, "signal_follow", an.id)
	_wait_action(life, cr.id, 5.0)
	_check("Z4 Signal an ein fremdes Tier: es folgt nicht, lernt nichts (Folgen %.2f)" % AnimalRelation.value(an, cr.id, "follow"),
		(r0["result"] as ActionResult).ok and an.goal.get("type", "") != "follow" and AnimalRelation.value(an, cr.id, "follow") == 0.0)
	for k in 200:
		AnimalRelation.positive(ctx, an, cr.id, "feed", 1.0)
	var rounds := 0
	while not AnimalRelation.follows(ctx, an, cr.id) and rounds < 30:
		ctx.executor.request(cr.id, "signal_follow", an.id)
		_wait_action(life, cr.id, 5.0)
		an.metabolism.energy_j = an.metabolism.energy_capacity_j * 0.5
		var it := _item(life, "F002", 0.05, cr.position, cr.id)
		cr.carried_item_id = it.id
		ctx.executor.request(cr.id, "feed_animal", an.id)
		_wait_action(life, cr.id, 8.0)
		rounds += 1
	_check("Z4 Signal und Belohnung: nach %d Runden folgt das zahme Tier auf das Signal (%s)" % [rounds, AnimalRelation.describe(ctx, an, cr.id)],
		AnimalRelation.follows(ctx, an, cr.id) and rounds > 1 and rounds < 30)
	an.behavior_enabled = true
	ctx.executor.request(cr.id, "signal_follow", an.id)
	_wait_action(life, cr.id, 5.0)
	var target := _free_spot(life, cr.position + Vector3(-8, 0, 3), 1.0)
	ctx.executor.request(cr.id, "move_to", 0, target, {"arrive_radius_m": 0.3})
	_wait_action(life, cr.id, 40.0)
	_run(life, 8.0)
	var d := ctx.distance_xz(an.position, cr.position)
	_check("Z4 Das Tier folgt dem Wesen 8 m weit: Abstand jetzt %.1f m (%s)" % [d, an.behavior_reason.substr(0, 70)],
		d <= 4.0 and an.behavior_state == "Folgt")


# ── Z5 Zucht über Generationen (§21.11) ─────────────

func _t05_breeding() -> void:
	var life := _game()
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var cfg := sys.cfg
	# Eltern unverändert: Paarung ändert die Gene der Eltern nicht
	var p := _free_spot(life, Vector3(18, 0, 14), 2.0)
	var f := _animal(life, "grasfresser", p, 0, 1.0, "f", 1.0, {"tameness": 1.3})
	var m := _animal(life, "grasfresser", p + Vector3(0.8, 0, 0), 0, 1.0, "m", 1.0, {"tameness": 0.9})
	var gf := f.genes.duplicate()
	var gm := m.genes.duplicate()
	var child := AnimalGenetics.child_genes(f.genes, m.genes, rng, cfg)
	_check("Z5 Nachkomme aus beiden Eltern (Zahmheit %.3f bei Eltern 1,3 und 0,9); die Gene der Eltern bleiben gleich" % float(child["tameness"]),
		f.genes == gf and m.genes == gm and absf(float(child["tameness"]) - 1.1) < 0.2)
	# Auslese über 6 Generationen: je Generation 12 Junge, Eltern = die beiden zahmsten → Mittel steigt; ohne Auslese nicht
	var sel := _generations(rng, cfg, true)
	var rnd := _generations(rng, cfg, false)
	_check("Z5 Auslese der zahmsten Tiere über 6 Generationen: mittlere Zahmheit %.3f → %.3f; ohne Auslese %.3f → %.3f" % [float(sel[0]), float(sel[1]), float(rnd[0]), float(rnd[1])],
		float(sel[1]) > float(sel[0]) + 0.05 and absf(float(rnd[1]) - float(rnd[0])) < float(sel[1]) - float(sel[0]))
	# Zahmheit wirkt auf die Zähmung (Domestikation getrennt von der Zähmung eines Einzeltiers)
	var tame_g := _animal(life, "grasfresser", p + Vector3(0, 0, 2), 0, 1.0, "f", 1.0, {"tameness": 1.4})
	var wild_g := _animal(life, "grasfresser", p + Vector3(0, 0, -2), 0, 1.0, "f", 1.0, {"tameness": 0.6})
	tame_g.boldness = 0.5
	wild_g.boldness = 0.5
	for k in 15:
		AnimalRelation.positive(ctx, tame_g, 1, "feed", 1.0)
		AnimalRelation.positive(ctx, wild_g, 1, "feed", 1.0)
	_check("Z5 Gezüchtete Zahmheit wirkt: nach denselben 15 Kontakten Vertrauen %.2f (Gen 1,4) gegenüber %.2f (Gen 0,6)" % [AnimalRelation.value(tame_g, 1, "trust"), AnimalRelation.value(wild_g, 1, "trust")],
		AnimalRelation.value(tame_g, 1, "trust") > AnimalRelation.value(wild_g, 1, "trust") * 1.5)


func _generations(rng: RandomNumberGenerator, cfg: Dictionary, select: bool) -> Array:
	var pop: Array = []
	for k in 12:
		pop.append({"size_factor": 1.0, "speed_factor": 1.0, "tameness": 1.0 + rng.randfn(0.0, 0.1)})
	var m0 := _mean(pop, "tameness")
	for g in 6:
		var parents: Array = pop.duplicate()
		if select:
			parents.sort_custom(func(x, y): return float(x["tameness"]) > float(y["tameness"]))
		else:
			parents.shuffle()
		var next: Array = []
		for k in 12:
			next.append(AnimalGenetics.child_genes(parents[0], parents[1], rng, cfg))
		pop = next
	return [m0, _mean(pop, "tameness")]


func _mean(pop: Array, k: String) -> float:
	var s := 0.0
	for g in pop:
		s += float(g[k])
	return s / float(pop.size())


# ── Z6 Lastentragen (§21.12) ────────────────────────

func _t06_pack() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var an := _animal(life, "grasfresser", cr.position + Vector3(1.0, 0, 0), 0, 1.0, "f", 1.0)
	an.behavior_enabled = false
	# Testausrüstung: Geschirr aus zwei Hautstücken und einer Sehnenschnur (gekennzeichnet)
	var hides: Array = []
	for k in 2:
		var r := ConstructionSystem.new_piece(ctx, "hide", "mat", Vector3(0.5, 0.4, 0.004), 293.15, cr.position, "test_equipment", "Haut", true)
		var h: MaterialPiece = r["piece"]
		h.lithic = {"kind": "tierisch", "part": "hide", "raw": false, "clean": true}
		hides.append(h.id)
	var cr2 := ConstructionSystem.new_piece(ctx, "sinew", "bundle", Vector3(0.3, 0.01, 0.01), 293.15, cr.position, "test_equipment", "Schnur", true)
	var cord: MaterialPiece = cr2["piece"]
	cord.lithic = {"kind": "cord", "length_m": 2.0, "break_n": 300.0}
	var rg := PackAnimal.build_gear(ctx, cr.id, hides, cord.id, true)
	var gid := int(rg.get("id", 0))
	_check("Z6 Tragegeschirr aus Haut und Schnur gebaut (%s), als Testausrüstung gekennzeichnet" % str(rg.get("message", "")),
		rg.get("ok", false) and (ctx.assemblies[gid] as Assembly).origin == "test_equipment" and PackAnimal.is_gear(ctx, gid))
	ToolUseSystem.hold(ctx, cr, gid, "two")
	var r0 := ctx.executor.request(cr.id, "attach_carrying_gear", an.id)
	var h0 := _wait_action(life, cr.id, 30.0)
	_check("Z6 Ein fremdes Tier lässt sich kein Geschirr anlegen (%s)" % str(h0.get("message", (r0["result"] as ActionResult).message)).substr(0, 100),
		int(an.carry.get("gear", 0)) == 0)
	for k in 200:
		AnimalRelation.positive(ctx, an, cr.id, "feed", 1.0)
	AnimalRelation.rel(an, cr.id)["follow"] = 0.8
	if cr.held_object_id != gid:
		ToolUseSystem.hold(ctx, cr, gid, "two")
	ctx.executor.request(cr.id, "attach_carrying_gear", an.id)
	var h1 := _wait_action(life, cr.id, 30.0)
	var cap := PackAnimal.capacity_kg(ctx, an)
	_check("Z6 Geschirr am zahmen, folgenden Tier (%s); Tragfähigkeit %.1f kg (Excel-Stufe %.0f kg, Gurt %.0f N)" % [str(h1.get("message", "")), cap, float(an.stage_def(ctx).get("carry_kg", 0.0)), 300.0],
		int(an.carry.get("gear", 0)) == gid and cr.held_object_id == 0 and cap > 0.0 and cap <= 300.0 / 9.81 + 1e-9)
	# Laden: Steine; zu schwer wird abgewiesen
	var stones: Array = []
	for k in 3:
		var rs := ConstructionSystem.new_piece(ctx, "stone", "block", Vector3(0.12, 0.12, 0.12), 293.15, cr.position, "test", "Stein", true)
		stones.append(rs["piece"])
	var big := ConstructionSystem.new_piece(ctx, "stone", "block", Vector3(0.3, 0.3, 0.3), 293.15, cr.position, "test", "Fels", true)["piece"] as MaterialPiece
	var speed0 := an.speed_m_s(ctx)
	var e_unloaded := PackAnimal.carry_power(ctx, an, 1.0)
	for st in stones:
		ctx.executor.request(cr.id, "load_animal", an.id, null, {"object": (st as MaterialPiece).id})
		_wait_action(life, cr.id, 10.0)
	var load := PackAnimal.load_kg(ctx, an)
	ctx.executor.request(cr.id, "load_animal", an.id, null, {"object": big.id})
	var hb := _wait_action(life, cr.id, 10.0)
	_check("Z6 Last %.1f kg geladen; ein Fels von %.0f kg wird abgewiesen (%s)" % [load, big.mass_kg, str(hb.get("message", "")).substr(0, 80)],
		load > 5.0 and str(hb.get("status", "")) == "failed" and big.carrier_id == 0)
	an.tick_moved_m = 1.0
	var p_load := PackAnimal.carry_power(ctx, an, 1.0)
	an.tick_moved_m = 0.0
	_check("Z6 Last wirkt: Tempo %.2f → %.2f m/s, Bewegungsleistung für die getragene Masse %.1f W je m/s (Masse %.1f kg)" % [speed0, an.speed_m_s(ctx), p_load, PackAnimal.carried_kg(ctx, an)],
		an.speed_m_s(ctx) < speed0 and p_load > 0.0 and absf(p_load - float(an.mcfg.get("move_cost_j_per_kg_m", 2.0)) * PackAnimal.carried_kg(ctx, an)) < 1e-9)
	# Last folgt dem Tier
	an.position += Vector3(2.0, 0, 0)
	PackAnimal.sync(ctx, an)
	var st0: MaterialPiece = stones[0]
	_check("Z6 Die Last liegt auf dem Rücken des Tieres (Abstand %.2f m), keine Teleportation" % ctx.distance_xz(st0.position, an.position),
		ctx.distance_xz(st0.position, an.position) < 0.01 and st0.carrier_id == an.id)
	an.position -= Vector3(2.0, 0, 0)
	ctx.executor.request(cr.id, "unload_animal", an.id, null, {"object": st0.id})
	_wait_action(life, cr.id, 10.0)
	_check("Z6 Abladen: der Stein liegt neben dem Tier am Boden (Träger %d)" % st0.carrier_id, st0.carrier_id == 0 and not st0.id in an.carry.get("load", []))
	var m_tot := 0.0
	for st in stones:
		m_tot += (st as MaterialPiece).mass_kg
	ctx.animals_sys.on_death(an, "Test")
	var all_free := true
	for st in stones:
		if (st as MaterialPiece).carrier_id != 0:
			all_free = false
	_check("Z6 Tod des Lasttiers: Last und Geschirr bleiben als Gegenstände liegen (frei: %s, Geschirr Träger %d)" % [str(all_free), (ctx.assemblies[gid] as Assembly).carrier_id],
		all_free and (ctx.assemblies[gid] as Assembly).carrier_id == 0 and an.carry.is_empty() and PackAnimal.audit(ctx).is_empty())


# ── L1/L2 Saat sammeln, Boden vorbereiten (§21.13) ──

func _t07_seed_and_soil() -> void:
	var life := _game()
	var ctx := life.ctx
	var e: EcologySystem = ctx.ecology
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var cell := e.cell_of(cr.position)
	e._bank_add(cell, "W001", 0.03)
	e.book["added_dm"] += 0.03
	e.book["n_added"] += 0.03 * float(e.species("W001").get("n_frac", {}).get("fruit", 0.0))
	var b0 := e.balance(ctx.foods)
	var r := ctx.executor.request(cr.id, "collect_seed", 0, null, {"species": "W001"})
	var h := _wait_action(life, cr.id, 40.0)
	var seed_id := cr.held_object_id
	var b1 := e.balance(ctx.foods)
	_check("Z7/L1 Saat sammeln: %s; Saatgut in der Hand (%s: #%d, Ergebnis #%d), Samenbank weniger, beide Ökosystem-Bilanzen geschlossen (%.10f / %.10f)" % [str(h.get("message", "")), str(FarmSystem.is_seed(ctx, seed_id)), seed_id, int((h.get("consumed", {}) as Dictionary).get("result", {}).get("id", 0)), float(b1["dm_err"]), float(b1["n_err"])],
		(r["result"] as ActionResult).ok and FarmSystem.is_seed(ctx, seed_id) and absf(float(b1["dm_err"])) < 1e-9 and absf(float(b1["n_err"])) < 1e-10)
	var r2 := ctx.executor.request(cr.id, "collect_seed", 0, null, {"species": "W003"})
	var h2 := _wait_action(life, cr.id, 40.0)
	_check("Z7/L1 Wo keine Samen liegen, gibt es keine Saat (%s)" % str(h2.get("message", "")).substr(0, 80), str(h2.get("status", "")) == "failed")
	# Boden vorbereiten: Konkurrenz wird Streu, Keimvorteil
	var p := _free_spot(life, cr.position + Vector3(3, 0, 0), 1.0)
	var c2 := e.cell_of(p)
	var other := e.add_plant("W002", p, ctx.nav.world_to_col(p), RandomNumberGenerator.new(), null, "keimling", 0)
	e.book["added_dm"] += other.living_dm()
	e.book["n_added"] += other.n
	cr.position = p
	var r3 := ctx.executor.request(cr.id, "prepare_soil", 0, p, {"keep": "W001"})
	var h3 := _wait_action_fed(life, cr.id, 2000.0)   # mit den Händen dauert es lange; das Wesen bleibt satt (Testaufbau)
	var b2 := e.balance(ctx.foods)
	_check("Z7/L2 Boden vorbereitet (%s): Wildkohl gejätet (%s), Keimfaktor %.1f, Bilanzen geschlossen (%.10f / %.10f); mit den Händen %.0f s Arbeit" % [str(h3.get("message", "")).substr(0, 70), other.stage, float(e.germ_boost.get(c2, 1.0)), float(b2["dm_err"]), float(b2["n_err"]), float(h3.get("elapsed_s", 0.0))],
		str(h3.get("status", "")) == "succeeded" and not other.alive() and float(e.germ_boost.get(c2, 1.0)) > 1.0 and ctx.farm.prepared(c2)
		and absf(float(b2["dm_err"])) < 1e-9 and absf(float(b2["n_err"])) < 1e-10)


# ── L3 Säen und Keimung (§21.13) ────────────────────

func _t08_sow_germinate() -> void:
	var life := _game()
	var ctx := life.ctx
	var e: EcologySystem = ctx.ecology
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var grain := _item(life, "F001", 0.2, cr.position, cr.id)
	cr.carried_item_id = grain.id
	var p := _free_spot(life, cr.position + Vector3(1.0, 0, 0), 0.3)   # in Reichweite (sow_seed: höchstens 1,5 m)
	var cell := e.cell_of(p)
	var bank0 := float(e.seeds.get(cell, {}).get("W001", 0.0))
	var added0 := float(e.book["added_dm"])
	var l0 := ctx.ledger.balance_error(ctx)
	var r := ctx.executor.request(cr.id, "sow_seed", 0, p)
	var h := _wait_action(life, cr.id, 20.0)
	var bank1 := float(e.seeds.get(cell, {}).get("W001", 0.0))
	var b := e.balance(ctx.foods)
	# die Körner verderben während des Wartens ein wenig (Verderb je Biotag): verglichen wird mit der Masse beim Säen; die Zufuhr
	# ins Ökosystem ist genau gebucht, die Samenbank der Zelle verliert in derselben Zeit schon etwas Keimfähigkeit (höchstens 0,1 g)
	_check("Z8/L3 Säen verbraucht echte Körner: %s; Samenbank +%.1f g Trockenmasse (gesäte %.1f g Körner × 86 %%), Nahrungsbilanz („gesät“ %.3f kg) und Ökosystem geschlossen (%.10f / %.10f / %.10f)" % [str(h.get("message", "")).substr(0, 60), (bank1 - bank0) * 1000.0, ctx.ledger.sown_kg * 1000.0, ctx.ledger.sown_kg, ctx.ledger.balance_error(ctx) - l0, float(b["dm_err"]), float(b["n_err"])],
		(r["result"] as ActionResult).ok and not ctx.items.has(grain.id) and absf((float(e.book["added_dm"]) - added0) - ctx.ledger.sown_kg * 0.86) < 1e-12
		and absf((bank1 - bank0) - ctx.ledger.sown_kg * 0.86) < 1e-4 and ctx.ledger.sown_kg > 0.19
		and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9 and absf(float(b["dm_err"])) < 1e-9 and absf(float(b["n_err"])) < 1e-10)
	var r2 := ctx.executor.request(cr.id, "sow_seed", 0, p)
	_check("Z8/L3 Ohne Saat kein Säen (%s)" % (r2["result"] as ActionResult).message, not (r2["result"] as ActionResult).ok)
	# Keimung: gleiche Saat in einer vorbereiteten und einer unvorbereiteten Zelle, Frühjahrsbedingungen. Beide Zellen haben
	# Platz für mindestens vier Keimlinge (sonst begrenzt der Platz beide gleich), die Saat ist so bemessen, dass ohne
	# Vorbereitung etwa ein Keimling zu erwarten ist, und beide Aufrufe bekommen denselben Zufallszustand.
	var occ := e._occupancy()
	var sp := e.species("W001")
	var sd: Dictionary = sp.get("seed", {})
	var unit := float(sd.get("establish_kg", sd.get("kg", 0.002)))
	var gs := float(sd.get("germ_seasons", {}).get("Frühling", 1.0))
	var kg := unit / maxf(1e-9, float(sd.get("germ_per_bioday", 0.01)) * gs * 2.0)
	var cells: Array = []
	var c0 := e.cell_of(p)
	for dz in range(-6, 7):
		for dx in range(-6, 7):
			var cc := c0 + dx + dz * e.gw
			if cc < 0 or cc >= e.gw * e.gh or cc == c0:
				continue
			if e.land_of(cc) >= 0.99 and e._free_area(cc, occ) >= float(sp.get("space_m2", 1.5)) * 4.0:
				cells.append(cc)
	var ca := int(cells[0]) if cells.size() >= 2 else cell
	var cb := int(cells[1]) if cells.size() >= 2 else cell
	e.germ_boost[ca] = 3.0
	e.germ_boost.erase(cb)
	var st0 := e.rng.state
	var left_a := e._germinate(ca, "W001", sp, kg, 2.0, "Frühling", occ)
	e.rng.state = st0
	var left_b := e._germinate(cb, "W001", sp, kg, 2.0, "Frühling", occ)
	_check("Z8/L3 Vorbereiteter Boden keimt besser: gekeimt %.1f g gegenüber %.1f g aus derselben Saat (%.1f g, Zellen %d/%d mit Platz)" % [(kg - left_a) * 1000.0, (kg - left_b) * 1000.0, kg * 1000.0, ca, cb],
		cells.size() >= 2 and (kg - left_a) > (kg - left_b))


# ── L4 Bewässern (§21.13) ───────────────────────────

func _t09_water() -> void:
	var life := _game()
	var ctx := life.ctx
	var hy = ctx.climate.hydro
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var wa: WaterSystem = ctx.world.water
	var wi := -1
	for i in wa.amount.size():
		if wa.amount[i] > 0.05:
			var x := i % wa.w
			var z := i / wa.w
			var shore := Vector3((x + 0.5) * ctx.terrain.cell_size(), 0, (z + 0.5) * ctx.terrain.cell_size())
			for dz in [-2, -1, 1, 2]:
				var q := shore + Vector3(0, 0, dz * ctx.terrain.cell_size())
				var qc := ctx.nav.world_to_col(q)
				if ctx.nav.in_bounds(qc) and ctx.nav.is_walkable(qc) and ctx.terrain.water_depth_m(qc.x, qc.y) <= 0.0:
					cr.position = ctx.nav.col_center(qc)
					wi = i
					break
		if wi >= 0:
			break
	if wi < 0:
		_check("Z9/L4 Ufer auf der Lichtung im Jahreslauf gefunden", false)
		return
	var basket := ConstructionSystem.new_piece(ctx, "plant_fiber", "basket", Vector3(0.3, 0.3, 0.2), 293.15, cr.position, "test_equipment", "Korb", true, 0.008)["piece"] as MaterialPiece
	basket.lithic = {"kind": "basket", "quality": 0.6, "cavity_m3": 0.008}
	ToolUseSystem.hold(ctx, cr, basket.id, "one")
	var r0 := ctx.executor.request(cr.id, "water_plant", 0, cr.position, {"op": "fill"})
	_check("Z9/L4 Ein offener Korb hält kein Wasser (%s)" % (r0["result"] as ActionResult).message, not (r0["result"] as ActionResult).ok)
	var fat := _item(life, "F006", 0.08, cr.position, cr.id)
	cr.carried_item_id = fat.id
	var l0 := ctx.ledger.balance_error(ctx)
	ctx.executor.request(cr.id, "seal_container", 0, null, {"sealant": fat.id})
	var hs := _wait_action(life, cr.id, 40.0)
	_check("Z9/L4 Korb mit Fett abgedichtet (%s); das Fett ist verbraucht (Nahrungsbilanz „als Werkstoff“ %.3f kg, geschlossen %.10f)" % [str(hs.get("message", "")), ctx.ledger.used_kg, ctx.ledger.balance_error(ctx) - l0],
		bool(basket.lithic.get("sealed", false)) and not ctx.items.has(fat.id) and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	var w0 := wa.total()
	var e0: float = hy.balance_error_m3()
	ctx.executor.request(cr.id, "water_plant", 0, cr.position, {"op": "fill"})
	var hf := _wait_action(life, cr.id, 20.0)
	var took := w0 - wa.total()
	_check("Z9/L4 Wasser geschöpft (%s): Gewässer −%.2f l, Wasserkreislauf geschlossen (%.3e → %.3e m³ Fehler)" % [str(hf.get("message", "")).substr(0, 60), took * 1000.0, e0, hy.balance_error_m3()],
		str(hf.get("status", "")) == "succeeded" and took > 0.001 and absf(hy.balance_error_m3() - e0) < 1e-9 and absf(ctx.farm.water_error_l()) < 1e-9)
	var p := _free_spot(life, cr.position + Vector3(0, 0, 3), 1.0)
	cr.position = p
	var col := ctx.nav.world_to_col(p)
	var m0: float = hy.soil_fraction_at(col.x, col.y)
	hy.soil_mm[clampi(col.x / hy.per, 0, hy.gw - 1) + clampi(col.y / hy.per, 0, hy.gh - 1) * hy.gw] *= 0.5
	m0 = hy.soil_fraction_at(col.x, col.y)
	var e1: float = hy.balance_error_m3()
	ctx.executor.request(cr.id, "water_plant", 0, p, {"op": "pour"})
	var hp := _wait_action(life, cr.id, 20.0)
	_check("Z9/L4 Gegossen (%s): Bodenfeuchte %.4f → %.4f; Wasserkreislauf geschlossen (Änderung des Fehlers %.3e m³), Gefäßbilanz %.10f l" % [str(hp.get("message", "")).substr(0, 50), m0, hy.soil_fraction_at(col.x, col.y), hy.balance_error_m3() - e1, ctx.farm.water_error_l()],
		str(hp.get("status", "")) == "succeeded" and hy.soil_fraction_at(col.x, col.y) > m0 and absf(hy.balance_error_m3() - e1) < 1e-6 and absf(ctx.farm.water_error_l()) < 1e-9)


# ── L5/L6 Wissen bleibt beim Wesen (§21.14) ─────────

func _t10_knowledge() -> void:
	var life := _game()
	var ctx := life.ctx
	var e: EcologySystem = ctx.ecology
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	_park(life, [a.id, b.id])
	var p := _free_spot(life, Vector3(18, 0, 14), 2.0)
	a.position = p
	b.position = _free_spot(life, p + Vector3(-20, 0, 0), 1.0)
	ctx.rebuild_spatial_hash()
	var pl := e.add_plant("W001", p + Vector3(1.0, 0, 0), ctx.nav.world_to_col(p + Vector3(1.0, 0, 0)), RandomNumberGenerator.new(), null, "keimling", 0)
	e.book["added_dm"] += pl.living_dm()
	e.book["n_added"] += pl.n
	FarmSystem.raise(ctx, a, "W001", 1, "Test: Körner gegessen")
	FarmSystem.raise(ctx, b, "W001", 1, "Test: Körner gegessen")
	ctx.farm._scan_acc = 30.0
	ctx.farm.scan(0.1)
	_check("Z10/L5 Wissen ist individuell: #%d hat die Keimung gesehen (Stufe %s), #%d nicht (%s)" % [a.id, FarmSystem.LEVELS[maxi(0, FarmSystem.level(a, "W001"))], b.id, FarmSystem.LEVELS[maxi(0, FarmSystem.level(b, "W001"))]],
		FarmSystem.level(a, "W001") == 2 and FarmSystem.level(b, "W001") == 1)
	# Option „säen“ nur mit eigenem Wissen, Körnern, passender Jahreszeit
	var ga := _item(life, "F001", 0.1, a.position, a.id)
	a.carried_item_id = ga.id
	var gb := _item(life, "F001", 0.1, b.position, b.id)
	b.carried_item_id = gb.id
	var spring := HusbandryBehavior._germ_season(ctx, "W001")
	var oa := HusbandryBehavior.options(a, ctx, 0.1, 1.0, false)
	var ob := HusbandryBehavior.options(b, ctx, 0.1, 1.0, false)
	var has_a := false
	var has_b := false
	for o in oa:
		has_a = has_a or o["id"] == "sow_seed"
	for o in ob:
		has_b = has_b or o["id"] == "sow_seed"
	_check("Z10/L5 Option „säen“ nur für das Wesen mit eigener Beobachtung (Keimzeit jetzt: %s): #%d %s, #%d %s" % [str(spring), a.id, str(has_a), b.id, str(has_b)],
		(has_a == spring) and not has_b)
	# Ein Modellvorschlag ist keine bestätigte Fähigkeit
	_check("Z10/L5 Ein Sprachmodell erzeugt kein Anbauwissen: die Stufen kommen nur aus Wahrnehmung und eigenen Erfolgen (keine KI-Einträge in tech.agri)",
		not str(b.tech.get("agri", {})).contains("modell"))


# ── H1–H3 Haltbarmachen ─────────────────────────────

func _t11_preserve() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var fm: FarmModule = life.modules.get_module("ecology.farm")
	var pc := PreserveSystem.pcfg(ctx)
	# Trocknen: zwei gleiche Portionen, eine ausgebreitet, eine im Haufen; Sonne erzwingen (Tag, kein Regen)
	var a := _item(life, "F005", 0.3, cr.position + Vector3(1, 0, 0))
	var b := _item(life, "F005", 0.3, cr.position + Vector3(-1, 0, 0))
	fm.lay_out(a.id, false)
	var ea := a.energy_j_per_kg * a.mass_kg
	var l0 := ctx.ledger.balance_error(ctx)
	ctx.climate.weather.rain_mm_h = 0.0
	var day_t := ctx.now()
	while ctx.day_night.light(day_t) <= 0.3:
		day_t += 60.0
	ctx.sim.clock.sim_time_s = day_t
	for k in 30:
		ctx.climate.weather.rain_mm_h = 0.0
		PreserveSystem.step(ctx, 600.0, fm.spread)
	_check("Z11/H1 Trocknen an Luft und Sonne: ausgebreitet %.0f → %.0f g (getrocknet %.2f), im Haufen unverändert %.0f g; Energie bleibt (%.0f = %.0f J); Nahrungsbilanz („getrocknet“ %.3f kg) geschlossen (%.10f)" % [300.0, a.mass_kg * 1000.0, a.dried, b.mass_kg * 1000.0, ea, a.energy_j_per_kg * a.mass_kg, ctx.ledger.dried_loss_kg, ctx.ledger.balance_error(ctx) - l0],
		a.dried > 0.3 and a.mass_kg < 0.29 and b.dried == 0.0 and absf(b.mass_kg - 0.3) < 1e-12 and absf(ea - a.energy_j_per_kg * a.mass_kg) < 1e-6 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	var ma := a.mass_kg
	var mb := b.mass_kg
	FoodStoreSystem.spoil(ctx, 2.0)
	var lost_a := (ma - a.mass_kg) / ma
	var lost_b := (mb - b.mass_kg) / mb
	_check("Z11/H1 Vorräte verderben ohne Haltbarmachen schneller: in 2 Biotagen verdirbt die getrocknete Portion %.1f %%, die frische %.1f %%" % [lost_a * 100.0, lost_b * 100.0],
		lost_a < lost_b * 0.8 and lost_b > 0.0)
	# Räuchern und Fett auslassen am Feuer
	var wood := ConstructionSystem.new_piece(ctx, "wood", "block", Vector3(0.2, 0.08, 0.08), 293.15, cr.position + Vector3(0, 0, 3), "test", "Scheit", true)["piece"] as MaterialPiece
	ctx.fire.ignite_piece(wood, "Test")
	var c := _item(life, "F005", 0.3, wood.position + Vector3(0.8, 0, 0))
	var f := _item(life, "F006", 0.2, wood.position + Vector3(0.4, 0, 0))
	for k in 12:
		PreserveSystem.step(ctx, 300.0, fm.spread)
	_check("Z11/H2 Räuchern im Rauch (Feuer %.0f W): geräuchert %.2f, %.0f g; Fett ausgelassen %.2f (Talg, %.0f g)" % [float(ctx.fire.power_near(c.position, 1.2)["power_w"]), c.smoked, c.mass_kg * 1000.0, f.rendered, f.mass_kg * 1000.0],
		c.smoked > 0.3 and c.mass_kg < 0.3 and f.rendered > 0.5 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	# Handlung dry_food: getragene Portion ausbreiten
	var d := _item(life, "F002", 0.2, cr.position, cr.id)
	cr.carried_item_id = d.id
	ctx.executor.request(cr.id, "dry_food", 0, cr.position + Vector3(0.5, 0, 0))
	var hd := _wait_action(life, cr.id, 10.0)
	_check("Z11/H1 Handlung dry_food: %s; die Portion liegt am Boden und trocknet (ausgebreitet: %s)" % [str(hd.get("message", "")), str(fm.spread.has(d.id))],
		str(hd.get("status", "")) == "succeeded" and d.carrier_id == 0 and fm.spread.has(d.id))


func _t12_tanning() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var raw := ConstructionSystem.new_piece(ctx, "hide", "mat", Vector3(0.5, 0.4, 0.004), 293.15, cr.position + Vector3(1, 0, 0), "test", "Haut", true)["piece"] as MaterialPiece
	raw.lithic = {"kind": "tierisch", "part": "hide", "raw": false, "clean": true}
	var h2 := ConstructionSystem.new_piece(ctx, "hide", "mat", Vector3(0.5, 0.4, 0.004), 293.15, cr.position + Vector3(0.6, 0, 0), "test", "Haut", true)["piece"] as MaterialPiece
	h2.lithic = {"kind": "tierisch", "part": "hide", "raw": false, "clean": true}
	var inn := _item(life, "F007", 0.2, cr.position, cr.id)
	cr.carried_item_id = inn.id
	var l0 := ctx.ledger.balance_error(ctx)
	var r := ctx.executor.request(cr.id, "tan_hide", h2.id)
	var h := _wait_action(life, cr.id, 400.0)
	_check("Z12/H3 Gerben mit Innereien (Hirngerbung): %s; Innereien verbraucht (%.0f g übrig), Nahrungsbilanz geschlossen (%.10f)" % [str(h.get("message", "")), inn.mass_kg * 1000.0, ctx.ledger.balance_error(ctx) - l0],
		(r["result"] as ActionResult).ok and bool(h2.lithic.get("tanned", false)) and inn.mass_kg < 0.2 and absf(ctx.ledger.balance_error(ctx) - l0) < 1e-9)
	var day := ctx.day_night.day_length_s
	var fm: FarmModule = life.modules.get_module("ecology.farm")
	var raw0 := raw.wear
	var tan0 := h2.wear   # während des Gerbens (bis zu 400 s) verrottet die noch rohe Haut ein wenig mit
	for k in 10:
		PreserveSystem.step(ctx, day, fm.spread)
	_check("Z12/H3 Rohe Haut verrottet (Abnutzung %.2f → %.2f in 10 Tagen), gegerbte nicht mehr (%.3f → %.3f)" % [raw0, raw.wear, tan0, h2.wear],
		raw.wear > raw0 + 0.2 and h2.wear == tan0)


# ── Spielstand (§21.16) ─────────────────────────────

func _t13_save() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var an := _animal(life, "grasfresser", cr.position + Vector3(1.0, 0, 0), 0, 1.0, "f", 1.0)
	an.behavior_enabled = false
	for k in 200:
		AnimalRelation.positive(ctx, an, cr.id, "feed", 1.0)
	AnimalRelation.rel(an, cr.id)["follow"] = 0.8
	var hides: Array = []
	for k in 2:
		var h := ConstructionSystem.new_piece(ctx, "hide", "mat", Vector3(0.5, 0.4, 0.004), 293.15, cr.position, "test_equipment", "Haut", true)["piece"] as MaterialPiece
		h.lithic = {"kind": "tierisch", "part": "hide", "raw": false, "clean": true}
		hides.append(h.id)
	var cord := ConstructionSystem.new_piece(ctx, "sinew", "bundle", Vector3(0.3, 0.01, 0.01), 293.15, cr.position, "test_equipment", "Schnur", true)["piece"] as MaterialPiece
	cord.lithic = {"kind": "cord", "length_m": 2.0, "break_n": 300.0}
	var gid := int(PackAnimal.build_gear(ctx, cr.id, hides, cord.id, true)["id"])
	ToolUseSystem.hold(ctx, cr, gid, "two")
	PackAnimal.attach(ctx, cr, an)
	var st := ConstructionSystem.new_piece(ctx, "stone", "block", Vector3(0.1, 0.1, 0.1), 293.15, cr.position, "test", "Stein", true)["piece"] as MaterialPiece
	PackAnimal.load_obj(ctx, cr, an, st.id)
	var meal := _item(life, "N001", 0.3, cr.position)
	var ml := PackAnimal.load_obj(ctx, cr, an, meal.id)
	var clean := life.audit()
	var grain := _item(life, "F001", 0.1, cr.position, cr.id)
	cr.carried_item_id = grain.id
	ctx.farm.sow(cr, grain.id, cr.position + Vector3(0.5, 0, 0))
	var dry := _item(life, "F005", 0.2, cr.position + Vector3(0, 0, 1))
	dry.dried = 0.4
	(life.modules.get_module("ecology.farm") as FarmModule).lay_out(dry.id, true)
	_run(life, 2.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_husbandry.json"
	var sv: Dictionary = SaveManager.save(life, path)
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var c2 := life2.ctx
	var an2: Animal = c2.animals.get(an.id, null)
	var fm2: FarmModule = life2.modules.get_module("ecology.farm")
	var ok: bool = bool(lr.get("ok", false)) and an2 != null
	if ok:
		ok = AnimalRelation.is_tame(c2, an2, cr.id) and AnimalRelation.follows(c2, an2, cr.id) and int(an2.carry.get("gear", 0)) == gid and st.id in an2.carry.get("load", []) and bool(ml["ok"]) and meal.id in an2.carry.get("load", []) and clean.is_empty()
		ok = ok and c2.farm.fields.size() == ctx.farm.fields.size() and c2.items.has(dry.id) and absf((c2.items[dry.id] as FoodItem).dried - 0.4) < 1e-12 and fm2.spread.has(dry.id)
		ok = ok and absf(c2.ledger.sown_kg - ctx.ledger.sown_kg) < 1e-12 and c2.ecology.germ_boost.size() == ctx.ecology.germ_boost.size()
	_check("Z13 Speichern/Laden: Beziehung (zahm, folgt), Geschirr und Last, Felder, Trocknung, Buchungen gleich (%s)" % str(lr.get("message", "")).substr(0, 80),
		sv.get("ok", false) and ok, str(clean) + str(ml.get("message", "")))


func _t14_lichtung() -> void:
	var lj := _env()
	lj.new_game(12345, "lichtung")
	_check("Z14 „Lichtung“: Modul ecology.farm speichert nur {farm_on: false}", lj.modules.get_module("ecology.farm").save_section() == {"farm_on": false})


# ── Optionen im Entscheider (kein Freischalter) ─────

func _t15_options() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	var an := _animal(life, "grasfresser", _free_spot(life, cr.position + Vector3(6, 0, 0), 1.0), 0, 1.0, "f", 0.5)
	an.behavior_enabled = false
	ctx.animals_sys.rebuild_hash()
	var o1 := HusbandryBehavior.options(cr, ctx, 0.1, 1.0, false)
	var o2 := HusbandryBehavior.options(cr, ctx, 0.9, 0.1, true)
	var ids1: Array = []
	for o in o1:
		ids1.append(o["id"])
	_check("Z15 Satt und neugierig: Option „sich nähern“ an ein Tier in Sicht (%s); hungrig keine Haltungsoption (%d)" % [str(ids1), o2.size()],
		"approach_animal" in ids1 and o2.is_empty())


# ── Zahme Tiere ziehen nicht fort (Zuzug und Abzug am Kartenrand seit 1.9, Plan T32) ─────

func _t16_stays() -> void:
	var life := _env()
	life.new_game(12345, "seenland")
	var ctx := life.ctx
	var sys: AnimalSystem = ctx.animals_sys
	var ids := _ids(life)
	var cr: Creature = ctx.creatures[int(ids[0])]
	_park(life, [cr.id])
	for id in sys.living_ids().duplicate():
		sys.leave(ctx.animals[id], "Testaufbau")
	var wild := _animal(life, "schattenwolf", _free_spot(life, cr.position + Vector3(6, 0, 0), 1.0), 0, 1.0, "m", 0.03)
	var tame := _animal(life, "schattenwolf", _free_spot(life, cr.position + Vector3(4, 0, 3), 1.0), 0, 1.0, "f", 0.03)
	for a in [wild, tame]:
		a.behavior_enabled = false
	AnimalRelation.rel(tame, cr.id)["trust"] = 0.8
	AnimalRelation.rel(tame, cr.id)["fam"] = 0.8
	var b: Dictionary = sys.bcfg()
	sys.nearest_edge(wild.position, 200.0)
	var goes := AnimalBehavior._leave_step(wild, ctx, sys, 0.97, null)
	var stays := not AnimalBehavior._leave_step(tame, ctx, sys, 0.97, null)
	_check("Z16 Hungrig und nichts zu fressen in Sicht: das wilde Tier zieht fort (%s), das zahme bleibt bei seinem Wesen" % wild.behavior_reason, goes and stays and not b.is_empty() and sys.may_leave(wild) and not sys.may_leave(tame))
	# Geschirr und Last bleiben liegen, wenn ein beladenes Tier doch geht
	var st: MaterialPiece = ConstructionSystem.new_piece(ctx, "stone", "block", Vector3(0.1, 0.1, 0.1), 293.15, wild.position, "test", "Stein", true)["piece"]
	wild.carry = {"gear": 0, "load": [st.id]}
	st.carrier_id = wild.id
	sys.leave(wild, "Test")
	_check("Z16 Die Last eines Tieres, das fortzieht, bleibt auf der Karte liegen; Bilanzen geschlossen", ctx.material_pieces.has(st.id) and st.carrier_id == 0 and not ctx.animals.has(wild.id) and sys.audit().is_empty() and ConstructionSystem.audit(ctx).is_empty(),
		str(sys.audit()) + str(ConstructionSystem.audit(ctx)))
