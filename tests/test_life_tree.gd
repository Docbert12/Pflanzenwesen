class_name TestLifeTree
extends RefCounted
## Abnahmetests Alpha 1.6 – Lebensbaum und Nachwuchs (Plan und Aufgabenliste: docs/plan_alpha_1_6.md; Prompt 7 §18).
## Die Datei wächst mit jedem Arbeitspaket; jede Prüfung nennt die Nummer aus der Aufgabenliste.
## AP1: Baum als Datensatz (Vorräte, Licht, Bodenstickstoff, Bilanz). AP2: Wurzelbeet. AP3: Nachwuchs. AP4: Grenze.
## AP5: Gründungsprojekt (getrennte Testszene: eigenes Spiel, gekennzeichnete Testausführung). AP6: Speichern.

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
	for f in [_t02_tree_model, _t03_offspring, _t04_shortage_and_limit, _t05_root_bed, _t06_founding, _t07_save_load, _t08_feeding_option, _t09_start_choice, _t10_nutrient_return, _t11_out_of_reach]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Baum-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		f.call()
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Lebensbaum] " + name, "ok": ok, "detail": detail})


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


func _run(life: LifeSimulation, secs: float) -> void:
	for i in int(round(secs / DT)):
		life.step(DT)


func _remove_with_backups(path: String) -> void:
	TestClimate._remove_with_backups(path)


func _alive(life: LifeSimulation) -> int:
	var n := 0
	for cid in life.ctx.creatures:
		if (life.ctx.creatures[cid] as Creature).alive:
			n += 1
	return n


## Neues Spiel „Lichtung im Jahreslauf“ mit Baummodul; Verhalten der Wesen angehalten (Modelltests ohne Zufall des Verhaltens).
## fixed = true: ausdrücklich 50 Wesen (Einstellung fixed_population; nur wo die Prüfung so viele Wesen braucht, z. B. Gründung
## mit 50 Opfern). Sonst gilt Entscheidung D21: Start mit life_tree.json → start_population Wesen.
func _game(fixed := false) -> LifeSimulation:
	var life := _env()
	if fixed:
		life.sim.settings["fixed_population"] = true
	life.new_game(12345, "lichtung_jahreslauf")
	for cid in life.ctx.creatures:
		(life.ctx.creatures[cid] as Creature).behavior_enabled = false
	return life


## Testvorrat: setzt Vorrat und Anfangsbestand gleich (Bilanz bleibt geschlossen; Testaufbau).
static func _give_pool(t: LifeTree, dm: float, n: float) -> void:
	t.bio_dm += dm
	t.start_dm += dm
	t.n_kg += n
	t.start_n += n


# ── AP1 / M1: Baum als Datensatz ──────────────────

func _t02_tree_model() -> void:
	var life := _game()
	var tm: LifeTreeModule = life.ctx.life_trees
	var t: LifeTree = tm.trees[0] if not tm.trees.is_empty() else null
	var sp := int(db.config("life_tree").get("start_population", 3))
	_check("M1 Neues Spiel „Lichtung im Jahreslauf“: der Lebensbaum ist ein Datensatz mit Vorrat (%.1f kg TM, %.3f kg N), Krone %.0f m² über %d Rasterzellen des Bodens, 3 Entwicklungsplätzen; genau %d Wesen (Entscheidung D21, Ereignis „start_population“)" % [t.bio_dm if t else 0.0, t.n_kg if t else 0.0, t.crown_m2 if t else 0.0, t.crown_cells.size() if t else 0, life.ctx.creatures.size()],
		tm.enabled and t != null and t.crown_cells.size() > 0 and t.slots.size() == 3 and t.bio_dm > 0.0 and sp == 3 and life.ctx.creatures.size() == sp and _has_event(life, "start_population"))
	var eco: EcologySystem = life.ctx.ecology
	var n0 := t.n_kg
	var fixed0 := float(t.book["fixed"])
	for h in 48:
		tm._hour()
	var b := t.balance()
	var eb := eco.balance(life.ctx.foods)
	_check("M1 Zwei Spieltage: die Krone bindet Licht in den Vorrat (gebunden %.2f kg TM), Stickstoff kommt aus dem Boden unter der Krone (%.4f kg, in der Bilanz des Ökosystems als Abfuhr); Bilanz des Baums und beider Bilanzen des Ökosystems geschlossen" % [float(t.book["fixed"]) - fixed0, t.n_kg - n0 + float(t.book["to_slots_n"])],
		float(t.book["fixed"]) > fixed0 and float(t.book["n_soil"]) > 0.0 and absf(float(b["dm_err"])) < 1e-9 and absf(float(b["n_err"])) < 1e-12
		and absf(float(eb["n_err"])) < 1e-9 and absf(float(eb["dm_err"])) < 1e-6, "Baum %s/%s, Öko %s/%s" % [str(b["dm_err"]), str(b["n_err"]), str(eb["dm_err"]), str(eb["n_err"])])
	# Lichtung (statisch): kein Baum-Datensatz, Abschnitt nur {"tree_on": false}
	var l2 := _env()
	l2.new_game(12345, "lichtung")
	var tm2: LifeTreeModule = l2.ctx.life_trees
	_check("L1 Karte „Lichtung“ (Profil statisch): Lebensbaum bleibt Weltobjekt wie bis 1.5.1 – kein Datensatz, kein Nachwuchs; Abschnitt nur {\"tree_on\": false}",
		not tm2.enabled and tm2.trees.is_empty() and tm2.save_section() == {"tree_on": false})


# ── AP3 / M2, M3: Nachwuchs ────────────────────────

func _t03_offspring() -> void:
	var life := _game()
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	tm._cfg = tm._cfg.duplicate(true)
	tm._cfg["start"]["food_kj_per_creature_min"] = 0.0     # Nahrungsschwelle hier nicht prüfen (eigene Prüfung in _t04)
	_give_pool(t, 12.0, 0.4)
	var ids0 := ctx.creatures.keys()
	var started := false
	var stages := {}
	var born: Creature = null
	var pool_before := t.bio_dm
	for h in 24 * 12:
		tm._hour()
		for sl in t.slots:
			if not (sl as Dictionary).is_empty():
				started = true
				stages[str(sl["stage"])] = true
		for cid in ctx.creatures:
			if not cid in ids0:
				born = ctx.creatures[cid]
		if born != null:
			break
	var b := t.balance()
	_check("M2 Nachwuchs-Ablauf: Platz reserviert, Bauplan festgelegt, Gewebe je Phase aufgebaut (%s), dann freigegeben – kein sofortiger Körper; Vorrat sank (%.2f → %.2f kg TM); Bilanz des Baums geschlossen (§18.2)" % [str(stages.keys()), pool_before, t.bio_dm],
		started and stages.has("keim") and stages.has("spross") and stages.has("jungwesen") and born != null and absf(float(b["dm_err"])) < 1e-9 and absf(float(b["n_err"])) < 1e-12)
	if born == null:
		return
	var rec: Dictionary = tm.lineage.records.get(born.id, {})
	var bc: Dictionary = tm._cfg.get("body", {})
	var se := ReproductionSystem.start_energy(born.mass_kg, ctx, tm._cfg)
	# alle in derselben Stunde freigegebenen Jungwesen zählen (seit Alpha 1.7 können zwei Keime gleichzeitig reifen)
	var exp_dm := 0.0
	var n_new := 0
	for cid2 in ctx.creatures:
		if not cid2 in ids0:
			var nb: Creature = ctx.creatures[cid2]
			exp_dm += nb.mass_kg * float(bc.get("dm_frac", 0.25)) + float(ReproductionSystem.start_energy(nb.mass_kg, ctx, tm._cfg)["dm"])
			n_new += 1
	_check("A2 Masse und Ressourcen passen zusammen: Körper %.2f kg × Trockenanteil %.2f = %.3f kg TM Gewebe; freigegeben %.3f kg TM (Gewebe + Startenergie %.3f kg TM; %d Jungwesen, erwartet zusammen %.3f kg TM)" % [born.mass_kg, float(bc.get("dm_frac", 0.25)), born.mass_kg * float(bc.get("dm_frac", 0.25)), float(t.book["released_dm"]), float(se["dm"]), n_new, exp_dm],
		absf(float(t.book["released_dm"]) - exp_dm) < 1e-9)
	_check("M3/A5 Jungwesen: neue ID, Geburtszeit, Ursprungsbaum 1, Generation 1 in der Abstammung; eigene Persönlichkeit; leerer Erfahrungsspeicher (keine fremden Erinnerungen, kein Wissen); Jugendzeit mit geringeren Fähigkeiten (Wachstum %.2f)" % born.growth,
		born.alive and not born.id in ids0 and int(rec.get("tree", 0)) == 1 and int(rec.get("generation", 0)) == 1 and absf(float(rec.get("born_t", -1.0)) - ctx.now()) < 30.0
		and born.memory.to_dict().get("entries", []).size() == 0 and born.food_memory.is_empty() and born.growth < 1.0 and born.mind_since_t >= float(rec["born_t"]) - 1e-6
		and (born.tech.get("procedures", {}) as Dictionary).is_empty(), str(rec))
	var loco0 := float(born.caps.get("locomotion", 0.0))
	var jd := float(tm._cfg.get("juvenile", {}).get("days", 4.0))
	# Zeit vergehen lassen ohne den ganzen Simulationspfad: Geburtszeit in der Abstammung um die Jugendzeit zurücksetzen
	rec["born_t"] = float(rec["born_t"]) - jd * ctx.day_night.day_length_s - 1.0
	tm._juvenile_growth()
	_check("M3 Jugendzeit: nach %.0f Spieltagen erwachsen (Wachstum 1), Fortbewegung %.2f → %.2f" % [jd, loco0, float(born.caps.get("locomotion", 0.0))],
		born.growth == 1.0 and float(born.caps.get("locomotion", 0.0)) > loco0)
	_check("A1 Die Startbevölkerung ist beim neuen Spiel %d (D21); Nachwuchs zählt zusätzlich (%d Wesen)" % [ids0.size(), ctx.creatures.size()], ctx.creatures.size() > ids0.size() and ids0.size() == int(db.config("life_tree").get("start_population", 3)))


# ── AP3/AP4 / A3, A8, L5 ────────────────────────────

func _t04_shortage_and_limit() -> void:
	var life := _game()
	var ctx := life.ctx
	var n_start := ctx.creatures.size()
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	tm._cfg = tm._cfg.duplicate(true)
	tm._cfg["start"]["food_kj_per_creature_min"] = 0.0
	tm._cfg["light"]["alloc_to_pool"] = 0.0          # kein Lichtzuwachs: nur der vorhandene Vorrat
	tm._cfg["pool"]["n_uptake_per_bioday"] = 0.0
	_give_pool(t, 1.2, 0.05)
	for h in 24 * 3:
		tm._hour()
	var sl: Dictionary = {}
	for s in t.slots:
		if not (s as Dictionary).is_empty():
			sl = s
	var dm_at := float(sl.get("dm", 0.0))
	for h in 24:
		tm._hour()
	_check("A3 Ressourcenmangel: ohne Vorrat pausiert der Keimling (%s, %d Pausenstunden), das aufgebaute Gewebe bleibt (%.3f kg TM), nichts wird negativ, kein Wesen entsteht" % [str(sl.get("status", "-")), int(sl.get("paused_h", 0)), float(sl.get("dm", 0.0))],
		not sl.is_empty() and str(sl.get("status", "")).begins_with("pausiert") and int(sl.get("paused_h", 0)) > 0 and absf(float(sl["dm"]) - dm_at) < 1e-9
		and t.bio_dm >= 0.0 and t.n_kg >= 0.0 and ctx.creatures.size() == n_start and absf(float(t.balance()["dm_err"])) < 1e-9)
	# Nahrung reicht nicht → kein neuer Keim (Auftrag 2 des Übergabe-Prompts); Baum mit freien Plätzen
	var tf := LifeTree.new()
	tf.slots = [{}, {}, {}]
	tf.bio_dm = 5.0
	tf.n_kg = 0.2
	var why := ReproductionSystem.start_blocker(tf, ctx, {"start": {"food_kj_per_creature_min": 1.0e9, "seasons": [0, 1, 2, 3]}, "population_limit": 80}, 50, tm.available_food_kj(), 0)
	_check("L5 Nachwuchs nur, wenn die Nahrung reicht: bei zu wenig Nahrung je Wesen startet kein Keim (Grund: %s)" % why, why.begins_with("Nahrung reicht nicht"))
	# Bevölkerungsgrenze
	var why2 := ReproductionSystem.start_blocker(tf, ctx, {"start": {"food_kj_per_creature_min": 0.0, "seasons": [0, 1, 2, 3], "min_pool_dm_kg": 0.0}, "population_limit": 50}, 50, 1.0e9, 0)
	t.slots[0] = {} if t.slots[0].is_empty() else t.slots[0]
	_check("A8 Bevölkerungsgrenze: beim Limit startet kein Keim, der technische Grund wird angezeigt (%s); kein Wesen wird gelöscht (%d)" % [why2, ctx.creatures.size()],
		why2.begins_with("Bevölkerungsgrenze") and ctx.creatures.size() == n_start)


# ── AP2 / M1, A4: Wurzelbeet ──────────────────────────

func _t05_root_bed() -> void:
	var life := _game()
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	var cr: Creature = ctx.creatures[SaveManager.sorted_keys(ctx.creatures)[0]]
	var src: FoodSource = null
	for fid in SaveManager.sorted_keys(ctx.foods):
		if (ctx.foods[fid] as FoodSource).amount_kg > 0.08:
			src = ctx.foods[fid]
			break
	cr.position = Vector3(src.position.x + 0.4, src.position.y, src.position.z)
	ctx.executor.request(cr.id, "pick_up", src.id)
	for i in 3 * 60:
		ctx.executor.step(DT)
	var it: FoodItem = ctx.items.get(cr.carried_item_id, null)
	var kg := it.mass_kg if it != null else 0.0
	var col := ctx.nav.world_to_col(t.position + Vector3(2.0, 0, 0))
	cr.position = Vector3(t.position.x + 2.0, ctx.nav.ground_y(col), t.position.z)
	ctx.rebuild_spatial_hash()
	var r := ctx.executor.request(cr.id, "bring_biomass_to_bed", 0, null, {"tree": t.id})
	for i in 3 * 60:
		ctx.executor.step(DT)
	var bed_dm := t.bed_dm()
	_check("M1/A4 Wurzelbeet: getragene Portion (%.2f kg) ins Beet gelegt – sie verlässt die Nahrungsbilanz („ins Beet“), existiert nicht mehr als Portion (nicht verdoppelt), ihre Trockenmasse (%.3f kg) wird verarbeitet; Nahrungsbilanz und Bilanz des Baums geschlossen" % [kg, bed_dm],
		r["result"].ok and it != null and not ctx.items.has(it.id) and cr.carried_item_id == 0 and absf(ctx.ledger.to_tree_kg - kg) < 1e-12 and bed_dm > 0.0
		and absf(ctx.ledger.balance_error(ctx)) < 1e-9 and absf(float(t.balance()["dm_err"])) < 1e-12, str(r["result"].message))
	var pool0 := t.bio_dm
	var cfg: Dictionary = tm._cfg
	var loss := float(cfg["bed"]["loss_frac"])
	for i in int(kg * float(cfg["bed"]["process_s_per_kg"]) / DT) + 10:
		tm.tick(DT, 0) if false else RootBed.process(t, DT, cfg)
	_check("M1 Verarbeitung: nach der Verarbeitungsdauer sind %.0f %% der Trockenmasse im Vorrat (+%.3f kg), %.0f %% Verlust gebucht; Bilanz geschlossen" % [100.0 * (1.0 - loss), t.bio_dm - pool0, 100.0 * loss],
		t.bed.is_empty() and absf(t.bio_dm - pool0 - bed_dm * (1.0 - loss)) < 1e-9 and absf(float(t.book["bed_loss_dm"]) - bed_dm * loss) < 1e-9 and absf(float(t.balance()["dm_err"])) < 1e-9)
	# Nicht-biologische Stoffe
	var water := FoodItem.new()
	water.food_id = "N003"
	water.mass_kg = 0.3
	var stone_ok := RootBed.accepts_food("stone") or RootBed.accepts_food("copper") or RootBed.accepts_food("prothese_kupfer")
	_check("A4 Ungeeignete Stoffe werden nicht zu Biomasse: Wasser, Stein, Kupfer, Prothesen abgewiesen (nur biologische Nahrung)", not RootBed.check_item(t, water, cfg).ok and not stone_ok)


# ── AP5 / M5, A6: Gründungsprojekt (getrennte Testszene, gekennzeichnete Testausführung) ──

func _t06_founding() -> void:
	var life := _game(true)   # Gründung braucht 50 Opfer: ausdrücklich 50 Wesen
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	# Standort: begehbar, mindestens 12 m vom Baum
	var site := Vector3.ZERO
	for k in 64:
		var a := float(k) * 0.4
		var p := t.position + Vector3(cos(a), 0, sin(a)) * 13.0
		if tm.site_problem(p) == "":
			site = p
			break
	var pr := tm.create_project(t.id, site, true)
	var pid := int(pr["id"])
	var ids := SaveManager.sorted_keys(ctx.creatures)
	# normaler Tod zählt nicht
	var dead: Creature = ctx.creatures[ids[0]]
	dead.alive = false
	dead.death = {"cause": "Verhungert (Energie leer)", "t": ctx.now()}
	var r_dead := tm.test_register(pid, [dead.id])
	_check("A6 Normale Todesfälle zählen nicht als Opfer (verhungertes Wesen abgewiesen, %d Opfer)" % (pr["victims"] as Array).size(), not bool(r_dead[0]["ok"]) and (pr["victims"] as Array).is_empty())
	# 49 Opfer: kein Baum
	tm.test_register(pid, ids.slice(1, 50))
	var f49 := tm.try_found(pid)
	_check("A6 49 Opfer erzeugen keinen Baum (fehlt: %s)" % "; ".join(f49["missing"]), not f49["ok"] and tm.trees.size() == 1 and (pr["victims"] as Array).size() == 49)
	# ein Opfer zählt nur einmal; Testwesen für das 50. Opfer (klar getrennt: zusätzliches Testwesen)
	var again := TreeFounding.register(tm.projects, pid, int(ids[1]), tm._cfg)
	var extra := PopulationSpawner.spawn(ctx, 1, 777001, t.position)
	var xid: int = extra["ids"][0] if extra["ok"] else 0
	var pr2 := tm.create_project(t.id, site + Vector3(0, 0, 30), true)
	var cross := TreeFounding.register(tm.projects, int(pr2["id"]), int(ids[2]), tm._cfg)
	_check("A6 Ein Opfer zählt höchstens einmal und nur für ein Projekt (zweimal derselbe abgewiesen: %s; für ein zweites Projekt abgewiesen: %s)" % [str(again["code"]), str(cross["code"])],
		not again["ok"] and str(again["code"]) == "already_counted" and not cross["ok"])
	tm.test_register(pid, [xid])
	var f50 := tm.try_found(pid)
	_check("A6 50 Opfer, aber fehlende Ressourcen verhindern die Gründung (fehlt: %s); das Projekt verlangt keine weiteren Opfer" % "; ".join(f50["missing"]),
		not f50["ok"] and tm.trees.size() == 1 and (pr["victims"] as Array).size() == 50 and str(pr["status"]) == "fehlt" and not "; ".join(f50["missing"]).contains("Opfer"))
	# Ressourcen übertragen (aus dem Vorrat des Baums, gebucht), dann atomare Gründung
	_give_pool(t, 25.0, 0.6)
	TreeFounding.transfer(t, pr, 21.0, 0.55)
	var f_ok := tm.try_found(pid)
	var f_again := tm.try_found(pid)
	var nt: LifeTree = tm.tree_by_id(int(f_ok["tree"])) if f_ok["ok"] else null
	_check("A6 50 Opfer plus Ressourcen und Standort erzeugen genau einen Baum (Baum %d, Vorrat %.1f kg TM aus dem Projekt); eine zweite Ausführung erzeugt keinen weiteren; Bilanzen geschlossen; Testausführung im Ereignisprotokoll gekennzeichnet" % [int(f_ok["tree"]), nt.bio_dm if nt else 0.0],
		f_ok["ok"] and not f_again["ok"] and tm.trees.size() == 2 and nt != null and absf(nt.bio_dm - 21.0) < 1e-9 and float(pr["dm"]) == 0.0
		and absf(float(t.balance()["dm_err"])) < 1e-9 and absf(float(nt.balance()["dm_err"])) < 1e-9 and tm.audit().is_empty())
	var trunk := life.ctx.nav.world_to_col(nt.position) if nt != null else Vector2i(-1, -1)
	_check("A6 Der neue Baum steht in der Welt: sein Stamm ist ein Hindernis für die Wegsuche; Baumfenster zeigt beide Bäume und das Projekt (gekennzeichnet als TEST)",
		nt != null and not life.ctx.nav.is_walkable(trunk) and TreeInspector.tree_text(life).contains("Lebensbaum 2") and TreeInspector.tree_text(life).contains("(TEST)"))
	# Kein Verhalten wählt das Opfern
	var chooses := false
	for cid in ctx.creatures:
		var c: Creature = ctx.creatures[cid]
		if not c.alive:
			continue
		for o in DecisionSystem.evaluate(c, ctx):
			if str(o["id"]).contains("found") or str(o["id"]).contains("opfer"):
				chooses = true
	_check("L7 Kein Verhalten wählt das Opfern (keine Option im DecisionSystem; nur ausdrückliche Handlung bzw. Testausführung)", not chooses)


# ── AP6 / A7: Speichern mitten in der Entwicklung ─────

func _t07_save_load() -> void:
	var life := _game()
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	tm._cfg = tm._cfg.duplicate(true)
	tm._cfg["start"]["food_kj_per_creature_min"] = 0.0
	_give_pool(t, 3.0, 0.1)
	for h in 30:
		tm._hour()
	var pr := tm.create_project(t.id, t.position + Vector3(13, 0, 0), true)
	tm.test_register(int(pr["id"]), [SaveManager.sorted_keys(ctx.creatures)[-1]])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://saves"))
	var path := "user://saves/_test_tree.json"
	_remove_with_backups(path)
	var sv: Dictionary = SaveManager.save(life, path)
	var calls := PopulationSpawner.spawn_calls
	var life2 := _env()
	var lr := SaveManager.load_into(life2, path)
	var tm2: LifeTreeModule = life2.ctx.life_trees
	var same: bool = bool(lr["ok"]) and tm2.enabled and tm2.trees.size() == 1
	var t2: LifeTree = tm2.trees[0] if same else null
	if same:
		same = TestTechnology.first_diff(TestWorldLarge._n(t.to_dict()), TestWorldLarge._n(t2.to_dict()), "baum") == "" and tm2.projects.size() == 1
	_check("A7 Speichern und Laden mitten in einer Entwicklung: Vorräte, Keimlinge mit Bauplan und Wachstum, Beet, Buchungen, Abstammung und Gründungsprojekt mit gezähltem Opfer wie gespeichert; Laden erzeugt keine Wesen, zählt nichts doppelt (§17, §18.16)",
		sv["ok"] and same and PopulationSpawner.spawn_calls == calls and life2.ctx.creatures.size() == ctx.creatures.size()
		and (tm2.projects[0]["victims"] as Array).size() == 1 and life2.audit().is_empty(), str(lr.get("message", "")) + " " + "; ".join(life2.audit()))
	_remove_with_backups(path)


# ── AP2 / §14: Versorgungstendenz ─────────────────────

func _t08_feeding_option() -> void:
	var life := _game()
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	t.slots[0] = {"seed": 1, "genes": {}, "mass_kg": 15.0, "target_dm": 3.75, "target_n": 0.11, "dm": 0.5, "n": 0.015, "started_t": 0.0,
		"paused_h": 3, "stage": "spross", "stage_label": "Spross", "status": "pausiert: Biomasse fehlt"}
	t.start_dm += 0.5
	t.start_n += 0.015
	var cr: Creature = ctx.creatures[SaveManager.sorted_keys(ctx.creatures)[0]]
	cr.behavior_enabled = true
	cr.position = t.position + Vector3(3, 0, 0)
	cr.position.y = ctx.nav.ground_y(ctx.nav.world_to_col(cr.position))
	var known: FoodSource = null
	var bd := INF
	for fid in ctx.foods:
		var f: FoodSource = ctx.foods[fid]
		if f.amount_kg > 0.05 and ctx.distance_xz(f.position, cr.position) < bd:
			bd = ctx.distance_xz(f.position, cr.position)
			known = f
	cr.food_memory[known.id] = {"pos": [known.position.x, known.position.y, known.position.z], "available_kg": known.available_kg(), "seen_t": ctx.now(), "kind": known.kind}
	var e_keep := cr.metabolism.energy_j
	var n_keep := cr.metabolism.nutrients_g
	cr.metabolism.energy_j = cr.metabolism.energy_capacity_j * 0.95
	cr.metabolism.nutrients_g = cr.metabolism.nutrient_capacity_g * 0.95
	var opts := DecisionSystem.evaluate(cr, ctx)
	cr.metabolism.energy_j = e_keep
	cr.metabolism.nutrients_g = n_keep
	var ids := []
	for o in opts:
		ids.append(str(o["id"]))
	_check("§14 Versorgungstendenz: ein sattes Wesen sieht am Baum einen wartenden Keimling und bietet „feed_tree“ an (Nahrung ins Wurzelbeet bringen)", "feed_tree" in ids, str(ids))


# ── D21: Startzahl im Neues-Spiel-Dialog wählbar ──────

func _t09_start_choice() -> void:
	var life := _env()
	life.start_choice = 5
	life.new_game(12345, "lichtung_jahreslauf")
	var n5 := life.ctx.creatures.size()
	var ev := {}
	for e in life.sim.event_log.all_entries():
		if str(e.get("type", "")) == "start_population":
			ev = e.get("data", e)
	var life2 := _env()
	life2.start_choice = 999
	life2.new_game(12345, "lichtung_jahreslauf")
	var lim := int(db.config("life_tree").get("population_limit", 50))
	var cap := -1
	for e in life2.sim.event_log.all_entries():
		if str(e.get("type", "")) == "carrying_capacity":
			cap = int(e.get("data", e).get("count", -1))
	var life3 := _env()
	life3.new_game(12345, "lichtung")
	_check("D21 Startzahl wählbar: Wahl 5 → %d Wesen (Ereignis „start_population“, gewählt %s); Wahl 999 → %d Wesen (höchstens Grenze %d und Tragfähigkeit %d); die Wahl gilt nur einmal (danach %d); Prüfkarte „Lichtung“ unverändert %d Wesen" % [n5, str(ev.get("chosen", "?")), life2.ctx.creatures.size(), lim, cap, life.start_choice, life3.ctx.creatures.size()],
		n5 == 5 and bool(ev.get("chosen", false)) and life2.ctx.creatures.size() <= lim and (cap < 0 or life2.ctx.creatures.size() <= cap)
		and life2.ctx.creatures.size() > int(db.config("life_tree").get("start_population", 3)) and life.start_choice == -1 and life2.start_choice == -1
		and life3.ctx.creatures.size() == int(life3.sim.settings.get("initial_population", 50)), str(ev))


func _has_event(life: LifeSimulation, type: String) -> bool:
	for e in life.sim.event_log.all_entries():
		if str(e.get("type", "")) == type:
			return true
	return false


# ── L11: Stickstoffkreislauf, Wurzelraum ──────────

func _t10_nutrient_return() -> void:
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	var m: LifeTreeModule = ctx.life_trees
	var eco: EcologySystem = ctx.ecology
	var t: LifeTree = m.trees[0]
	var waited := 0
	while waited < 25 and float(eco.book["n_returned"]) <= 0.0:      # bis zur ersten Mahlzeit und der nächsten Buchung
		_run(life, 60.0)
		waited += 1
	var b := eco.balance(ctx.foods)
	var got := float(eco.book["n_returned"])
	_check("L11 Gegessener und verdorbener Stickstoff kehrt in den Boden zurück: geerntet %.5f kg, zurück %.5f kg, noch in Nahrung %.5f kg; Stickstoffbilanz geschlossen (%s)" % [float(eco.book["n_harvested"]), got, float(m.food_n["pool_n"]), str(b["n_err"])],
		got > 0.0 and got <= float(eco.book["n_harvested"]) + 1e-12 and absf(float(b["n_err"])) < 1e-8 and absf(float(b["dm_err"])) < 1e-6)
	var path := "user://saves/_test_l11.json"
	_remove_with_backups(path)
	SaveManager.save(life, path)
	var life2 := _env()
	var r := SaveManager.load_into(life2, path)
	_check("L11 Vorrat „Stickstoff in geernteter Nahrung“ steht im Spielstand", r["ok"] and absf(float((life2.ctx.life_trees as LifeTreeModule).food_n.get("pool_n", -1.0)) - float(m.food_n["pool_n"])) < 1e-12, str(r.get("message", "")))
	_remove_with_backups(path)
	# Kontrollrechnung eines Schritts: 2 kg gegessen, 1 kg verdorben, keine weitere Menge vorhanden → alles kehrt zurück, ortsgetreu
	for iid in ctx.items.keys():
		ctx.items.erase(iid)
	var s := NutrientReturn.fresh(ctx, 0.0)
	s["pool_n"] = 0.03
	ctx.ledger.eaten_kg += 2.0
	ctx.ledger.spoiled_kg += 1.0
	var before := eco.soil_n.duplicate()
	var back := NutrientReturn.step(ctx, s, 0.0)
	var cells := {}
	for cid in ctx.creatures:
		if (ctx.creatures[cid] as Creature).alive:
			cells[eco.cell_of((ctx.creatures[cid] as Creature).position)] = true
	var outside := 0.0
	var sum := 0.0
	for i in before.size():
		var d := eco.soil_n[i] - before[i]
		sum += d
		if not cells.has(i):
			outside += absf(d)
	_check("L11 Ein Schritt: 0,03 kg N in 3 kg Nahrung, alles gegessen oder verdorben → %.4f kg zurück, nur in Rasterzellen mit Wesen (daneben %.6f kg), Vorrat %.6f kg" % [back, outside, float(s["pool_n"])],
		absf(back - 0.03) < 1e-12 and absf(sum - 0.03) < 1e-9 and outside == 0.0 and absf(float(s["pool_n"])) < 1e-12)
	s["pool_n"] = 0.03
	ctx.ledger.animal_eaten_kg += 2.0
	ctx.ledger.eaten_kg += 1.0
	var back2 := NutrientReturn.step(ctx, s, 0.0)
	_check("L11 (Alpha 1.9) Fressen Tiere 2 von 3 kg, kehrt nur der Anteil der Wesen zurück (%.4f kg), der Rest verlässt den Vorrat (%.6f kg übrig) – Tiere düngen selbst" % [back2, float(s["pool_n"])],
		absf(back2 - 0.01) < 1e-12 and absf(float(s["pool_n"])) < 1e-12)
	_check("L11 Ohne Essen und Verderb kehrt nichts zurück", NutrientReturn.step(ctx, s, 0.0) == 0.0)
	var rc := m.root_cells(t)
	var inside := true
	for c in t.crown_cells:
		if not c in rc:
			inside = false
	_check("L11 Wurzelraum: %d Rasterzellen, darin alle %d unter der Krone" % [rc.size(), t.crown_cells.size()], inside and rc.size() > t.crown_cells.size() * 2)


# ── Beobachtungslauf: Nahrung knapp außer Reichweite ──

## Die Lage aus dem Beobachtungslauf: Nahrung in der Ecke der schräg benachbarten Spalte, 1,12 m entfernt. Die Wegsuche misst von
## Spaltenmitte zu Spaltenmitte (0,71 m, „schon da“), die Reichweite (1,1 m) genau. Das Wesen darf nicht endlos dasselbe Ziel wählen.
func _t11_out_of_reach() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var c := Vector2i(0, 0)
	for z in range(8, ctx.nav.d - 8):              # ebene, freie Fläche 7 × 7 Spalten suchen
		for x in range(8, ctx.nav.w - 8):
			var g := ctx.nav.ground_y(Vector2i(x, z))
			var ok := true
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					var q := Vector2i(x + dx, z + dz)
					if not ctx.nav.is_walkable(q) or absf(ctx.nav.ground_y(q) - g) > 0.01:
						ok = false
			if ok and c == Vector2i(0, 0):
				c = Vector2i(x, z)
	var g0 := ctx.nav.ground_y(c)
	var center := ctx.nav.col_center(c)
	var it := FoodItem.new()
	it.id = 990001
	it.food_id = "F001"
	it.kind = "W001"
	it.mass_kg = 0.2
	it.energy_j_per_kg = 78000.0
	it.position = Vector3(center.x - 0.25, g0, center.z - 0.25)
	ctx.items[it.id] = it
	ctx.ledger.initial_kg += it.mass_kg
	var stand := ctx.nav.col_center(c + Vector2i(1, 1))
	cr.position = Vector3(stand.x - 0.087, g0, stand.z + 0.155)
	cr.food_memory = {it.id: {"pos": [it.position.x, it.position.y, it.position.z], "available_kg": it.mass_kg, "seen_t": ctx.now(), "kind": "item"}}
	var tries := 0
	var why := ""
	while tries < 20 and not cr.unreachable.has(it.id):
		var r := BasicBehavior.pursue_food(cr, ctx, "eat")      # das Wesen kennt nur diese eine Nahrung (food_memory unten)
		why = str(r["reason"])
		tries += 1
		_run(life, 0.5)
		cr.food_memory = {it.id: {"pos": [it.position.x, it.position.y, it.position.z], "available_kg": it.mass_kg, "seen_t": ctx.now(), "kind": "item"}}
	_check("Nahrung %.2f m entfernt und nicht erreichbar (Reichweite 1,1 m): nach %d Versuchen verworfen statt endlos gewählt (%s)" % [ctx.distance_xz(cr.position, it.position), tries, why],
		cr.unreachable.has(it.id) and tries >= 2 and tries <= 3 and BasicBehavior.choose_food(cr, ctx) != it.id and why.contains("nicht erreichbar"))
