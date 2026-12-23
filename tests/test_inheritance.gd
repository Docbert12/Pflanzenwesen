class_name TestInheritance
extends RefCounted
## Abnahmetests Alpha 1.7 – Vererbung und Mutation (Plan und Aufgabenliste: docs/plan_alpha_1_7.md; Prompt 7 §9–11, §18.4–10).
## Getrennte Testszenen auf „Lichtung im Jahreslauf“ (Verhalten angehalten). Jede Prüfung nennt die Nummer aus der Aufgabenliste.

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
	for f in [_t01_traits, _t02_compose, _t03_mutation, _t04_part_uptake, _t05_visible_functional, _t06_invalid, _t07_save_load, _t08_start_population, _t09_measured, _t10_view_and_animation]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		print("  Vererbungs-Test: %s (%.1f s)" % [str(f.get_method()), Time.get_ticks_msec() / 1000.0])
		f.call()
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Vererbung] " + name, "ok": ok, "detail": detail})


## fixed = true: ausdrücklich 50 Wesen (Einstellung fixed_population), nur wo die Prüfung mehr als die Startbevölkerung von
## Entscheidung D21 braucht (z. B. tote Spender und Helfer bei der Merkmalsaufnahme).
func _game(map: String = "lichtung_jahreslauf", fixed := false) -> LifeSimulation:
	var life := _env()
	if fixed:
		life.sim.settings["fixed_population"] = true
	life.new_game(12345, map)
	for cid in life.ctx.creatures:
		(life.ctx.creatures[cid] as Creature).behavior_enabled = false
	return life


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


## Konfiguration der Genetik für eine Testszene ändern (Kopie, danach wiederherstellen).
func _with_genetics(change: Callable, body: Callable) -> void:
	var cfg: Dictionary = db.config("genetics")
	var saved := cfg.duplicate(true)
	change.call(cfg)
	body.call()
	cfg.clear()
	cfg.merge(saved)


# ── V1: Merkmale ───────────────────────────────────

func _t01_traits() -> void:
	var defs := TraitDefinition.load_all(db)
	var sup := TraitDefinition.supported(defs)
	var arm: Dictionary = defs.get("arm_anzahl", {})
	_check("V1 Merkmale aus genetics.json + Excel: %d unterstützt (%s); „Arm-Anzahl“ nicht aktiviert (Grund: %s) (§11)" % [sup.size(), ", ".join(sup), str(arm.get("reason", "")).substr(0, 60)],
		sup.size() >= 8 and not "arm_anzahl" in sup and str(arm.get("reason", "")) != "")
	var src_ok := true
	for tid in sup:
		var t: Dictionary = defs[tid]
		if str(t.get("effect", "")) == "" or str(t.get("costs", "")) == "" or not t.has("part_types"):
			src_ok = false
	_check("V1 Jedes unterstützte Merkmal nennt Wirkung, Kosten und zugehörige Teiltypen (kein Vorteil ohne Kosten; Merkmalsaufnahme je Teil)", src_ok)


# ── V2: Kombination ────────────────────────────────

func _t02_compose() -> void:
	var life := _game()
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	var a := InheritanceSystem.compose(t, 777, ctx)
	var b := InheritanceSystem.compose(t, 777, ctx)
	_check("V2 Gleicher Startwert → gleicher Bauplan (keine Mutation neu gewürfelt; bestimmt)", a["ok"] and b["ok"] and JSON.stringify(a["genes"]) == JSON.stringify(b["genes"]) and JSON.stringify(a["mutations"]) == JSON.stringify(b["mutations"]))
	var from_base := 0
	var n := 0
	for k in 20:
		var c := InheritanceSystem.compose(t, 1000 + k, ctx)
		if c["ok"]:
			n += 1
			for s in c["sources"]:
				if str(s["from"]) == "Grundbauplan":
					from_base += 1
	_check("V2 Grundbauplan des Baums prägt die Nachkommen: 20 Keime, %d lebensfähig, %d Merkmale aus dem Grundbauplan (Erblichkeit je Merkmal)" % [n, from_base], n == 20 and from_base > 20 * 3)
	# Aufgenommene Merkmale wirken nur mit trait_weight: nie alle Vorteile zugleich
	t.traits = [{"trait": "energiebedarf", "value": 0.8, "source": "Test A", "part": "torso", "t": 0.0},
		{"trait": "widerstandsfaehigkeit", "value": 1.3, "source": "Test B", "part": "torso", "t": 0.0},
		{"trait": "wachstum", "value": 1.25, "source": "Test C", "part": "torso", "t": 0.0}]
	var all3 := 0
	var some := 0
	for k in 40:
		var c := InheritanceSystem.compose(t, 2000 + k, ctx)
		var hit := 0
		for s in c.get("sources", []):
			if str(s["from"]).begins_with("Test"):
				hit += 1
		if hit > 0:
			some += 1
		if hit == 3:
			all3 += 1
	_check("V2 Drei aufgenommene Vorteile (Energiebedarf 0,8, Widerstandsfähigkeit 1,3, Wachstum 1,25): %d/40 Keime erhalten mindestens einen, %d alle drei – Gewicht %.2f, kein Nachkomme bekommt automatisch alle Vorteile; jeder hat seine Kosten" % [some, all3, float(db.config("genetics")["inheritance"]["trait_weight"])],
		some > 5 and all3 < 8)
	t.traits = []


# ── V3: Mutation ───────────────────────────────────

func _t03_mutation() -> void:
	var life := _game()
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	var defs := TraitDefinition.load_all(db)
	var muts := 0
	var in_range := true
	for k in 60:
		var c := InheritanceSystem.compose(t, 3000 + k, ctx)
		for m in c.get("mutations", []):
			muts += 1
			var td: Dictionary = defs[str(m["trait"])]
			if td.has("range") and str(td.get("kind", "")) in ["float", "int"]:
				var r: Array = td["range"]
				if float(m["to"]) < float(r[0]) - 1e-9 or float(m["to"]) > float(r[1]) + 1e-9:
					in_range = false
	_check("V3 Spontane Mutationen (Rate × %.1f): %d in 60 Bauplänen, alle innerhalb der Grenzen des Merkmals; Verteilung normal, symmetrisch (σ = %.2f × Bereich, bis „20+ / 20−“ geklärt ist)" % [float(db.config("genetics")["mutation"]["rate_factor"]), muts, float(db.config("genetics")["mutation"]["sigma_frac"])],
		muts > 0 and in_range)
	var r0 := tm.force_mutation("arm_anzahl")
	var r1 := tm.force_mutation("blattgroesse")
	var armed := false
	for e in ctx.sim.event_log.all_entries():
		if str(e.get("type", "")) == "mutation_armed" and str(e.get("severity", "")) == "warning" and str(e.get("data", {}).get("note", "")).contains("ENTWICKLERMODUS"):
			armed = true
	_check("V3 Entwicklermodus: nicht unterstütztes Merkmal abgewiesen (%s); „Blattgröße“ vorgemerkt und gekennzeichnet (Ereignis „warning“, „ENTWICKLERMODUS – keine Strahlung“)" % str(r0["message"]),
		not r0["ok"] and r1["ok"] and tm.forced_mutation == "blattgroesse" and armed)
	tm._cfg = tm._cfg.duplicate(true)
	tm._cfg["start"]["food_kj_per_creature_min"] = 0.0
	TestLifeTree._give_pool(t, 12.0, 0.4)
	var slot_m: Array = []
	for h in 24 * 3:
		tm._hour()
		for sl in t.slots:
			if not (sl as Dictionary).is_empty():
				slot_m = sl.get("mutations", [])
		if not slot_m.is_empty():
			break
	var forced_ok := false
	for m in slot_m:
		if str(m["trait"]) == "blattgroesse" and bool(m["forced"]):
			forced_ok = true
	_check("V3 Der nächste Keim trägt die ausgelöste Mutation, als ausgelöst gekennzeichnet (%s); danach ist der Schalter zurückgesetzt" % str(slot_m), forced_ok and tm.forced_mutation == "")


# ── V4: Merkmalsaufnahme über einen Körperteil ──────

func _dead_near_tree(life: LifeSimulation, cid: int) -> Creature:
	var ctx := life.ctx
	var t: LifeTree = ctx.life_trees.trees[0]
	var cr: Creature = ctx.creatures[cid]
	cr.position = ReproductionSystem.release_position(t, ctx, 0)
	cr.die("Test (Vererbung)", ctx)
	return cr


func _helper_near(life: LifeSimulation, cid: int, corpse: Creature) -> Creature:
	var cr: Creature = life.ctx.creatures[cid]
	cr.position = corpse.position + Vector3(0.6, 0, 0)
	return cr


func _t04_part_uptake() -> void:
	var life := _game("lichtung_jahreslauf", true)   # braucht 5 Wesen (Spender, Lebende, Helfer)
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	var ids := ctx.creatures.keys()
	ids.sort()
	var corpse := _dead_near_tree(life, int(ids[0]))
	var helper := _helper_near(life, int(ids[1]), corpse)
	var m0 := corpse.plan.total_mass(ctx.sim.materials)
	var leaf := ""
	for pid in corpse.plan.leaf_ids():
		leaf = pid
		break
	var pm := corpse.plan.part_mass(leaf, ctx.sim.materials) if leaf != "" else 0.0
	var bed0 := float(t.book["bed_dm"])
	var act := GameAction.new()
	act.type = "deposit_biological_part"
	act.actor_id = helper.id
	act.target_id = corpse.id
	act.params = {"part": leaf}
	var v := ctx.executor.impls["deposit_biological_part"].validate_start(act, ctx) as ActionResult
	var r := tm.take_part(t, corpse, leaf) if v.ok else {}
	var m1 := corpse.plan.total_mass(ctx.sim.materials)
	var got: Array = r.get("traits", [])
	_check("V4 Blatt (%s, %.3f kg) eines toten Wesens ins Wurzelbeet: am Körper entfernt (%.3f → %.3f kg), Biomasse im Beet (+%.4f kg TM) – nicht verdoppelt (§18.4)" % [leaf, pm, m0, m1, float(t.book["bed_dm"]) - bed0],
		v.ok and leaf != "" and absf((m0 - m1) - pm) < 1e-9 and not corpse.plan.is_present(leaf) and absf(float(t.book["bed_dm"]) - bed0 - pm * 0.25) < 1e-9, v.message)
	_check("V4 Ein Blatt überträgt nur Blatt-Merkmale (%s) – nicht Größe, Energiebedarf oder Hautfarbe des Wesens; Quelle in den Merkmalen des Baums" % ", ".join(got),
		not got.is_empty() and not "groesse" in got and not "energiebedarf" in got and not "hautfarbe" in got and str(t.traits[-1]["source"]).contains("#%d" % corpse.id))
	# §18.6: verlorener Arm wird nicht vererbt – ein Lebender verliert einen Unterarm, seine Gene bleiben
	var liv: Creature = ctx.creatures[int(ids[2])]
	var g0 := JSON.stringify(liv.base_genes)
	liv.plan.remove_forearm("l")
	liv.refresh_body(ctx)
	var child := InheritanceSystem.compose(null, liv.plan_seed, ctx)
	var arm_child := false
	if child["ok"]:
		arm_child = (child["plan"] as BodyPlan).is_present("arm_l_lower")
	_check("V4 Ein verlorener Arm wird nicht vererbt: Gene unverändert nach dem Verlust, ein Bauplan aus diesen Genen hat beide Unterarme (§18.6)", JSON.stringify(liv.base_genes) == g0 and arm_child)
	# §18.7: Prothese wird nicht als biologischer Arm aufgenommen
	var c2 := _dead_near_tree(life, int(ids[3]))
	c2.plan.remove_forearm("r")
	var pr := c2.plan.attach_prosthesis("r", "wood", ctx.sim.materials)
	var h2 := _helper_near(life, int(ids[4]), c2)
	var act2 := GameAction.new()
	act2.type = "deposit_biological_part"
	act2.actor_id = h2.id
	act2.target_id = c2.id
	act2.params = {"part": str(pr.get("id", ""))}
	var v2 := ctx.executor.impls["deposit_biological_part"].validate_start(act2, ctx) as ActionResult
	_check("V4 Eine Prothese (%s) wird nicht als biologischer Arm aufgenommen: %s (§18.7)" % [str(pr.get("id", "")), v2.message], pr.get("ok", false) and not v2.ok and v2.code == "not_biological")
	# Lebende Wesen nie
	var act3 := GameAction.new()
	act3.type = "deposit_biological_part"
	act3.actor_id = h2.id
	act3.target_id = liv.id
	act3.params = {"part": "leaf_0"}
	var v3 := ctx.executor.impls["deposit_biological_part"].validate_start(act3, ctx) as ActionResult
	_check("V4 Lebende Wesen werden nie aufgenommen: %s" % v3.message, not v3.ok and v3.code == "alive")
	var b := t.balance()
	var eb: Dictionary = ctx.ecology.balance(ctx.foods)
	_check("V4 Bilanz des Baums nach der Aufnahme geschlossen (TM %s, N %s); Ökosystem N %s" % [str(b["dm_err"]), str(b["n_err"]), str(eb["n_err"])], absf(float(b["dm_err"])) < 1e-9 and absf(float(b["n_err"])) < 1e-12)


# ── V5: sichtbar und funktional ─────────────────────

func _t05_visible_functional() -> void:
	var life := _game()
	var ctx := life.ctx
	var t: LifeTree = ctx.life_trees.trees[0]
	var g := t.base_genes.duplicate(true)
	var big := g.duplicate(true)
	big["leaf_size_mut"] = 1.4
	var p0 := Genome.build_plan(g, 5, db)
	var p1 := Genome.build_plan(big, 5, db)
	var c0 := BodyCapabilities.compute(p0, Health.new(), ctx.cfg)
	var c1 := BodyCapabilities.compute(p1, Health.new(), ctx.cfg)
	_check("V5 Blattgröße 1,4 verändert den Nachkommen sichtbar (Blattfläche %.4f → %.4f m²) und funktional (mehr Licht; Blattpflege × %.2f)" % [float(c0["leaf_area_m2"]), float(c1["leaf_area_m2"]), Genome.upkeep_factor(big)],
		float(c1["leaf_area_m2"]) > float(c0["leaf_area_m2"]) * 1.5 and absf(Genome.upkeep_factor(big) - 1.96) < 1e-9 and Genome.upkeep_factor(g) == 1.0)
	# Nachkomme mit aufgenommenem Merkmal (Gewicht 1 in dieser Testszene)
	t.traits = [{"trait": "blattgroesse", "value": 1.4, "source": "Testwesen (#999, leaf_0)", "part": "leaf_0", "t": 0.0}]
	var comp := {}     # Lambdas sehen lokale Variablen als Kopie – Ergebnis über merge in das Wörterbuch
	_with_genetics(func(cfg): cfg["inheritance"]["trait_weight"] = 1.0; cfg["mutation"]["rate_factor"] = 0.0, func(): comp.merge(InheritanceSystem.compose(t, 4242, ctx)))
	var from_src := false
	for s in comp.get("sources", []):
		if str(s["from"]).begins_with("Testwesen"):
			from_src = true
	_check("V5 Kompatibles aufgenommenes Merkmal erreicht den Nachkommen (Gewicht 1 in der Testszene): Blattgröße %s, Quelle in der Abstammung (§18.8)" % str(comp.get("genes", {}).get("leaf_size_mut", "–")),
		comp.get("ok", false) and absf(float(comp["genes"].get("leaf_size_mut", 0.0)) - 1.4) < 1e-9 and from_src)
	# Funktionale Folgen am lebenden Körper: Energiebedarf und Widerstandsfähigkeit
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[int(ids[0])]
	var sp0 := cr.speed_m_s(ctx)
	cr.base_genes["basal_factor"] = 0.8
	cr.base_genes["toughness"] = 1.25
	cr.refresh_body(ctx)
	var sp1 := cr.speed_m_s(ctx)
	_check("V5 Gene wirken im Stoffwechsel: Grundumsatz-Faktor %.3f (= 0,8 × 1,25), Widerstandsfähigkeit %.2f (Schaden ÷ 1,25); Kosten: Geschwindigkeit %.3f → %.3f m/s (× √0,8)" % [cr.metabolism.basal_factor, cr.health.toughness, sp0, sp1],
		absf(cr.metabolism.basal_factor - 1.0) < 1e-9 and absf(cr.health.toughness - 1.25) < 1e-9 and sp0 > 0.0 and absf(sp1 / sp0 - sqrt(0.8)) < 1e-6)
	var arm := "arm_l_upper"
	var hp0 := 1.0 - cr.health.damage_of(arm)
	cr.health.damage_part(cr.plan, arm, 0.25, "Test", ctx.now())
	var hp1 := 1.0 - cr.health.damage_of(arm)
	_check("V5 Widerstandsfähigkeit 1,25: Schaden 0,25 wirkt als 0,20 (Gesundheit %.2f → %.2f)" % [hp0, hp1], absf((hp0 - hp1) - 0.2) < 1e-6)


# ── V6: ungültige Kombinationen ─────────────────────

func _t06_invalid() -> void:
	var life := _game()
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	var comp := {}
	_with_genetics(func(cfg): cfg["inheritance"]["min_mass_kg"] = 500.0, func(): comp.merge(InheritanceSystem.compose(t, 5151, ctx)))
	_check("V6 Ungültiger Bauplan (Masse außerhalb der Grenzen) wird neu gezogen und nach %d Versuchen als nicht lebensfähig behandelt: %s (§18.9)" % [int(db.config("genetics")["inheritance"]["max_reroll"]) + 1, str(comp.get("reason", ""))],
		not comp.get("ok", true) and str(comp.get("reason", "")).contains("Versuchen"))
	var pool0 := t.bio_dm
	var box := [0]
	var nv0 := float(t.book["nonviable"])
	_with_genetics(func(cfg): cfg["inheritance"]["min_mass_kg"] = 500.0, func(): box[0] = ReproductionSystem.start(t, ctx, tm._cfg, 6161))
	var slot: int = box[0]
	_check("V6 Nicht lebensfähig → kein Keim, kein Platz belegt, keine Ressourcen abgebucht (Vorrat %.3f = %.3f kg TM), gezählt (%d)" % [pool0, t.bio_dm, int(t.book["nonviable"])],
		slot == -1 and t.busy_slots() == 0 and t.bio_dm == pool0 and float(t.book["nonviable"]) == nv0 + 1.0)
	var g := t.base_genes.duplicate(true)
	g["leaf_count"] = 12
	var plan := Genome.build_plan(g, 3, db)
	_check("V6 Mehr als 8 Blätter sind nicht baubar: Generator begrenzt auf %d (BodyPlan.MAX_LEAVES)" % plan.leaf_ids().size(), plan.leaf_ids().size() <= BodyPlan.MAX_LEAVES)


# ── V7: Speichern und Laden ─────────────────────────

func _t07_save_load() -> void:
	var life := _game()
	var ctx := life.ctx
	var tm: LifeTreeModule = ctx.life_trees
	var t: LifeTree = tm.trees[0]
	tm._cfg = tm._cfg.duplicate(true)
	tm._cfg["start"]["food_kj_per_creature_min"] = 0.0
	TestLifeTree._give_pool(t, 12.0, 0.4)
	t.traits.append({"trait": "pigment", "value": "#66aa33", "source": "Testwesen (#998, leaf_1)", "part": "leaf_1", "t": 1.0})
	tm.force_mutation("wachstum")
	tm._hour()
	tm.force_mutation("proportionen")
	var path := "user://test_inheritance_save.json"
	SaveManager.save(life, path)
	var bd := {"base": t.base_genes.duplicate(true), "traits": t.traits.duplicate(true), "slots": t.slots.duplicate(true), "fm": tm.forced_mutation}
	var before := JSON.stringify(bd)
	var l2 := _env()
	var res: Dictionary = SaveManager.load_into(l2, path)
	var t2: LifeTree = l2.ctx.life_trees.trees[0] if not l2.ctx.life_trees.trees.is_empty() else null
	var ad := {"base": t2.base_genes, "traits": t2.traits, "slots": t2.slots, "fm": l2.ctx.life_trees.forced_mutation} if t2 else {}
	var after := JSON.stringify(ad)
	var ints_ok := t2 != null and t2.base_genes.get("leaf_count", 0) is int
	_check("V7 Speichern/Laden: Grundbauplan, aufgenommene Merkmale, Keim-Baupläne mit Mutationen und der vorgemerkte Entwicklerschalter bleiben gleich – keine Mutation neu gewürfelt (Prompt 7 §17)",
		bool(res.get("ok", false)) and _same(bd, ad) and ints_ok, str(res.get("message", "")) + ("" if _same(bd, ad) else " | vorher " + before.substr(0, 900) + " | nachher " + after.substr(0, 900)))
	TestClimate._remove_with_backups(path)
	# Migration 1.6 → 1.7: echter Prüfling der Vorversion (falls vorhanden)
	var fx := "res://tests/fixtures/save_v6_alpha16_jahreslauf.json"
	if FileAccess.file_exists(fx):
		var l3 := _env()
		var r3: Dictionary = SaveManager.load_into(l3, fx)
		var t3: LifeTree = l3.ctx.life_trees.trees[0] if l3.ctx.life_trees.enabled and not l3.ctx.life_trees.trees.is_empty() else null
		var same := t3 != null and JSON.stringify(t3.base_genes) == JSON.stringify(CreatureGenerator.make_genes(int(l3.world.world_seed) * 13 + 707, db))
		_check("V7 Migration 1.6 → 1.7 am echten Prüfling: Baum ohne Grundbauplan erhält den eines neuen Spiels (Startwert der Welt); Laden ok", bool(r3.get("ok", false)) and same, str(r3.get("message", "")))
	else:
		notes.append("Prüfling save_v6_alpha16_jahreslauf.json fehlt – Migration 1.6 → 1.7 nicht geprüft.")


## Gleichheit nach JSON (Zahlen: 2 == 2.0; Text, Listen, Wörterbücher genau).
static func _same(a, b) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return absf(float(a) - float(b)) <= 1e-12 * maxf(1.0, absf(float(a)))
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size():
			return false
		for k in a:
			if not b.has(k) or not _same(a[k], b[k]):
				return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _same(a[i], b[i]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b


# ── V8: Startbevölkerung unverändert ────────────────

func _t08_start_population() -> void:
	var life := _game()
	var ctx := life.ctx
	var plain := true
	for cid in ctx.creatures:
		var cr: Creature = ctx.creatures[cid]
		if cr.metabolism.basal_factor != 1.0 or cr.metabolism.upkeep_factor != 1.0 or cr.health.toughness != 1.0 or cr.base_genes.has("basal_factor"):
			plain = false
	var sp := int(db.config("life_tree").get("start_population", 3))
	_check("V8 Startbevölkerung: genau %d Wesen (Entscheidung D21), keine neuen Gene, alle Faktoren 1 – Verhalten und Stoffwechsel wie in Alpha 1.6" % ctx.creatures.size(), ctx.creatures.size() == sp and plain)
	var l50 := _env()
	l50.new_game(12345)
	var plain50 := true
	for cid in l50.ctx.creatures:
		var c5: Creature = l50.ctx.creatures[cid]
		if c5.metabolism.basal_factor != 1.0 or c5.metabolism.upkeep_factor != 1.0 or c5.health.toughness != 1.0 or c5.base_genes.has("basal_factor"):
			plain50 = false
	_check("V8 „Lichtung“ (Profil statisch): genau 50 Wesen ohne neue Gene, alle Faktoren 1 (§18.1, Gleichheitsnachweis)", l50.ctx.creatures.size() == 50 and plain50)


# ── V9: messbar in der Simulation ───────────────────

func _t09_measured() -> void:
	var life := _game()
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	# gleiche Gene und gleicher Ort (nebeneinander im Freien), A mit Blattgröße 1,4
	b.base_genes = a.base_genes.duplicate(true)
	b.plan = Genome.build_plan(b.base_genes, a.plan_seed, db)
	b.refresh_body(ctx)
	a.base_genes["leaf_size_mut"] = 1.4
	a.plan = Genome.build_plan(a.base_genes, a.plan_seed, db)
	a.refresh_body(ctx)
	b.position = a.position + Vector3(0.8, 0, 0)
	var la0 := float(a.metabolism.totals["light_energy_j"])
	var lb0 := float(b.metabolism.totals["light_energy_j"])
	var ua0 := float(a.metabolism.totals["leaf_upkeep_j"])
	var ub0 := float(b.metabolism.totals["leaf_upkeep_j"])
	var hour := 24.0 * ctx.day_night.time_of_day(ctx.now())
	for i in int(120.0 / DT):
		life.step(DT)
	var la := float(a.metabolism.totals["light_energy_j"]) - la0
	var lb := float(b.metabolism.totals["light_energy_j"]) - lb0
	var ua := float(a.metabolism.totals["leaf_upkeep_j"]) - ua0
	var ub := float(b.metabolism.totals["leaf_upkeep_j"]) - ub0
	_check("V9 Mutation wirkt messbar in der Simulation (120 s, zwei gleiche Wesen nebeneinander, Stunde %s): Blattgröße 1,4 bindet %.1f J Licht statt %.1f J, Blattpflege %.1f J statt %.1f J (× 1,96) – Nutzen und Kosten" % [str(snappedf(hour, 0.1)), la, lb, ua, ub],
		lb > 0.0 and la > lb * 1.5 and absf(ua / maxf(1e-9, ub) - 1.96) < 0.01)
	notes.append("Wasserbedarf der Wesen gibt es noch nicht (Plan 1.3 P2) – die Kosten größerer Blätter sind die Blattpflege, nicht Wasser.")


# ── V11: Darstellung und Animation ──────────────────

## Sichtbare Merkmale an ihren Grenzen: [Merkmal, Gen, Werte]. Auch das Bildwerkzeug tools/capture_inheritance.gd benutzt sie.
const VISIBLE_CASES := [
	["groesse", "size_factor", [0.8, 1.2]], ["proportionen", "leg_factor", [0.8, 1.2]], ["blattgroesse", "leaf_size_mut", [0.7, 1.5]],
	["kopfblaetter_anzahl", "leaf_count", [2, 8]], ["blattform", "leaf_shape", ["rund", "spitz"]],
	["pigment", "leaf_color", ["#c0ca33", "#00695c"]], ["hautfarbe", "skin_color", ["#8d6e63", "#1b5e20"]],
	["hoerner", "horn_size", [0.3, 1.0]]]          # Alpha 1.9 (D22): nur aus Tierteilen


## Gene mit genau einem geänderten Merkmal (Höhe folgt der Größe wie in InheritanceSystem.compose).
static func variant(base: Dictionary, gene: String, value) -> Dictionary:
	var g := base.duplicate(true)
	if gene == "size_factor":
		g["height_m"] = float(g["height_m"]) * float(value) / float(g["size_factor"])
	g[gene] = value
	return g


## Maße aus den gebauten Netzen (nicht aus den Genen): Höhe bis Scheitel, Beinlänge, Blattfläche der Hülle, Zahl der Blätter, Farben.
static func _measure(v: CreatureView) -> Dictionary:
	var leg := 0.0
	var horn := 0.0
	var leaves := 0.0
	var n := 0
	var leaf_verts := 0
	for pid in v.meshes:
		var bb: AABB = (v.meshes[pid] as MeshInstance3D).mesh.get_aabb()
		if str(pid).begins_with("leaf_"):
			n += 1
			leaves += bb.size.y * maxf(bb.size.x, bb.size.z)
			leaf_verts += ((v.meshes[pid] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		elif str(pid) in ["leg_l_upper", "leg_l_lower"]:
			leg += bb.size.y
		elif str(pid) == "horn_l":
			horn = bb.size.y
	return {"height": v.standing_height(), "leg": leg, "horn": horn, "leaf_m2": leaves, "leaves": n, "leaf_verts": leaf_verts,
		"leaf_col": _mean_color(v, str(v.plan.leaf_ids()[0]) if not v.plan.leaf_ids().is_empty() else ""), "skin_col": _mean_color(v, "torso")}


static func _mean_color(v: CreatureView, pid: String) -> Color:
	if not v.meshes.has(pid):
		return Color.BLACK
	var cols: PackedColorArray = (v.meshes[pid] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var s := Color(0, 0, 0, 0)
	for c in cols:
		s += c
	return s / maxf(1.0, cols.size())


## Tiefster Punkt der Fußsohlen über dem Boden: im Stand und über eine Gehperiode (Netzhülle, Lage aus der Gelenkkette).
static func _sole_y(v: CreatureView) -> float:
	var y := INF
	for s in ["l", "r"]:
		var pid := "foot_%s" % s
		var bb: AABB = (v.meshes[pid] as MeshInstance3D).mesh.get_aabb()
		var tf := v.chain_transform(pid)
		for k in 8:
			y = minf(y, (tf * bb.get_endpoint(k)).y)
	return y


func _t10_view_and_animation() -> void:
	var life := _game()
	var ctx := life.ctx
	var base: Dictionary = (ctx.life_trees.trees[0] as LifeTree).base_genes
	var mats := ctx.sim.materials
	var vox := float(db.config("world").get("voxel_sizes_m", {}).get("creature", 0.02))
	var defs := TraitDefinition.load_all(db)
	var visible: Array = []
	for tid in TraitDefinition.supported(defs):
		if not str(defs[tid].get("visible", "keine")).begins_with("keine"):
			visible.append(tid)
	var named: Array = VISIBLE_CASES.map(func(c): return c[0])
	named.sort()
	visible.sort()
	_check("V11 Alle als sichtbar geführten Merkmale werden an der Darstellung geprüft (%s)" % ", ".join(visible), named == visible)
	var made: Array = []
	var walk_ref := 0.0
	var ref := CreatureGenerator.build_view(Genome.build_plan(base, 5, db), mats, vox)
	made.append(ref)
	walk_ref = _walk_low(ref)
	# Maßstab: Körper der Startbevölkerung. Durch das Runden auf ganze Voxel stehen die Sohlen dort seit v0.2 bis etwa 3 cm über
	# dem Boden (Plan 1.7, O3) – die Vererbung darf das nicht verschlechtern.
	var start_stand := 0.0
	for k in 40:
		var sv := CreatureGenerator.build_view(CreatureGenerator.generate(1000 + k, db), mats, vox)
		made.append(sv)
		start_stand = maxf(start_stand, absf(_sole_y(sv)))
	var worst_stand := 0.0
	var worst_walk := 0.0
	var denied: Array = []
	for case in VISIBLE_CASES:
		var m: Array = []
		for val in case[2]:
			var v := CreatureGenerator.build_view(Genome.build_plan(variant(base, case[1], val), 5, db), mats, vox)
			made.append(v)
			m.append(_measure(v))
			worst_stand = maxf(worst_stand, absf(_sole_y(v)))
			for anim in ["idle", "walk", "grasp", "eat", "raise_arms", "carry_two", "strike", "dig"]:
				var r := v.animator.request(anim)
				if not r["ok"]:
					denied.append("%s/%s: %s" % [case[0], anim, r["message"]])
				for i in 6:
					v.animator.update(0.1)
			worst_walk = maxf(worst_walk, absf(_walk_low(v) - walk_ref))
		var a: Dictionary = m[0]
		var b: Dictionary = m[1]
		match str(case[0]):
			"groesse":
				_check("V11 Größe 0,8 / 1,2 im Netz: Scheitelhöhe %.2f / %.2f m" % [a["height"], b["height"]], absf(float(b["height"]) / float(a["height"]) - 1.5) < 0.1)
			"proportionen":
				_check("V11 Beinlänge 0,8 / 1,2 im Netz: %.2f / %.2f m" % [a["leg"], b["leg"]], float(b["leg"]) > float(a["leg"]) * 1.25)
			"blattgroesse":
				_check("V11 Blattgröße 0,7 / 1,5 im Netz: Blattfläche (Hülle) %.4f / %.4f m²" % [a["leaf_m2"], b["leaf_m2"]], float(b["leaf_m2"]) > float(a["leaf_m2"]) * 2.5)
			"kopfblaetter_anzahl":
				_check("V11 Zahl der Kopfblätter im Netz: %d / %d" % [a["leaves"], b["leaves"]], int(a["leaves"]) == 2 and int(b["leaves"]) == 8)
			"blattform":
				_check("V11 Blattform rund / spitz: anderer Umriss (%d / %d Eckpunkte)" % [a["leaf_verts"], b["leaf_verts"]], a["leaf_verts"] != b["leaf_verts"])
			"pigment":
				_check("V11 Blattpigment ändert die Farbe des Blattnetzes, nicht die Haut", _col_dist(a["leaf_col"], b["leaf_col"]) > 0.2 and _col_dist(a["skin_col"], b["skin_col"]) < 1e-6)
			"hoerner":
				_check("V11 Hörner 0,3 / 1,0 im Netz: Länge %.3f / %.3f m" % [a["horn"], b["horn"]], float(a["horn"]) > 0.0 and float(b["horn"]) > float(a["horn"]) * 2.0)
			"hautfarbe":
				_check("V11 Hautfarbe ändert die Farbe des Rumpfnetzes, nicht die Blätter", _col_dist(a["skin_col"], b["skin_col"]) > 0.2 and _col_dist(a["leaf_col"], b["leaf_col"]) < 1e-6)
	_check("V11 Animationen passen zu allen Varianten: 8 Bewegungen je Körper ohne Ablehnung", denied.is_empty(), "; ".join(denied))
	_check("V11 Füße am Boden wie bei der Startbevölkerung: Sohlen höchstens %.1f mm über dem Boden (40 Startkörper: %.1f mm); beim Gehen weicht der tiefste Punkt höchstens %.1f mm vom Grundbauplan ab (eine Voxelgröße = %.0f mm)" % [worst_stand * 1000.0, start_stand * 1000.0, worst_walk * 1000.0, vox * 1000.0],
		worst_stand <= start_stand + 1e-6 and worst_walk <= vox)
	for v in made:
		(v as Node).free()


static func _col_dist(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)


func _walk_low(v: CreatureView) -> float:
	v.animator.request("walk")
	var low := INF
	for i in 24:
		v.animator.update(CreatureAnimator.WALK_PERIOD / 24.0)
		low = minf(low, _sole_y(v))
	return low
