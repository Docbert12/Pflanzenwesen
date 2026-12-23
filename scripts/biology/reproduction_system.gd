class_name ReproductionSystem
extends RefCounted
## Alpha 1.6 (Plan L4–L6, Prompt 7 §8, §15): Nachwuchs eines Lebensbaums.
## 1. Voraussetzungen prüfen (Vorrat, Jahreszeit, Nahrung der Karte je Wesen, Bevölkerungsgrenze, freier Platz);
## 2. Platz reservieren; 3. Bauplan festlegen (Grundbauplan des Baums = Erzeugung der Startwesen, eigener Startwert;
##    Vererbung und Mutation erst in 1.7) und daraus Zielmasse (Trockenmasse) und Stickstoff bestimmen;
## 4.–6. Gewebe je Phase aufbauen (DevelopmentSystem); 7. Freigabe als handlungsfähiges Jungwesen: neue ID, Geburtszeit,
## Ursprungsbaum, Abstammung, eigener Bauplan, eigene Persönlichkeit, leerer Erfahrungsspeicher, Jugendzeit.
## Masse und Ressourcen passen zusammen: das Gewebe des Platzes (= Körpermasse × dm_frac) und die Startenergie verlassen
## die Bilanz des Baums als „freigegeben“.

## Warum gerade kein Keim startet ("" = er kann starten).
static func start_blocker(tree: LifeTree, ctx: LifeContext, cfg: Dictionary, alive: int, food_kj: float, season: int) -> String:
	var sc: Dictionary = cfg.get("start", {})
	var limit := int(cfg.get("population_limit", 50))
	var growing := 0
	if ctx.life_trees != null:
		for t in ctx.life_trees.trees:
			growing += (t as LifeTree).busy_slots()
	else:
		growing = tree.busy_slots()
	if alive + growing >= limit:
		return "Bevölkerungsgrenze erreicht (%d lebende Wesen + %d Keimlinge ≥ %d, technisches Entwicklungslimit)" % [alive, growing, limit]
	var in_season := false
	for se in sc.get("seasons", [0, 1, 2]):
		if int(se) == season:
			in_season = true
	if not in_season:
		return "Winterruhe des Baums"
	if tree.busy_slots() >= tree.slots.size():
		return "alle %d Entwicklungsplätze belegt" % tree.slots.size()
	if tree.bio_dm < float(sc.get("min_pool_dm_kg", 1.0)) or tree.n_kg < float(sc.get("min_pool_n_kg", 0.03)):
		return "Vorrat zu klein (%.2f kg Biomasse, %.3f kg Stickstoff)" % [tree.bio_dm, tree.n_kg]
	var need := float(sc.get("food_kj_per_creature_min", 120.0))
	if alive > 0 and food_kj / float(alive) < need:
		return "Nahrung reicht nicht für mehr Wesen (%.0f kJ je Wesen, nötig %.0f)" % [food_kj / float(alive), need]
	return ""


## Keim starten: Platz reservieren, Bauplan festlegen. Rückgabe: Platznummer oder −1.
static func start(tree: LifeTree, ctx: LifeContext, cfg: Dictionary, seed_v: int, forced_mutation: String = "") -> int:
	var slot := -1
	for i in tree.slots.size():
		if (tree.slots[i] as Dictionary).is_empty():
			slot = i
			break
	if slot < 0:
		return -1
	# Alpha 1.7: Bauplan aus Grundbauplan, aufgenommenen Merkmalen und Mutation (InheritanceSystem); ungültig → kein Keim
	var comp := InheritanceSystem.compose(tree, seed_v, ctx, forced_mutation)
	if not comp["ok"]:
		tree.book["nonviable"] += 1.0
		ctx.log_event("seed_nonviable", [], {"tree": tree.id, "seed": seed_v, "reason": str(comp["reason"])})
		return -1
	var genes: Dictionary = comp["genes"]
	var mass := float(comp["mass_kg"])
	var bc: Dictionary = cfg.get("body", {})
	var tdm := mass * float(bc.get("dm_frac", 0.25))
	var gr := Genome.growth_rate(genes)
	tree.slots[slot] = {"seed": seed_v, "genes": genes.duplicate(true), "mass_kg": mass, "target_dm": tdm, "target_n": tdm * float(bc.get("n_frac_of_dm", 0.03)) * gr,
		"dm": 0.0, "n": 0.0, "started_t": snappedf(ctx.now(), 0.01), "paused_h": 0, "stage": "keim", "stage_label": "Keim", "status": "wächst",
		"sources": comp["sources"], "mutations": comp["mutations"], "growth_rate": gr}
	TreeMinerals.reserve(tree, tree.slots[slot], TreeMinerals.choose(tree, comp["plan"], seed_v, ctx, cfg))      # Alpha 1.9 (D23 a)
	tree.book["seedlings"] += 1.0
	return slot


## Startposition eines Jungwesens: begehbare Spalte im Ring 1,5–4 m um den Stamm, fest aus dem Platz.
static func release_position(tree: LifeTree, ctx: LifeContext, slot: int) -> Vector3:
	for k in 32:
		var a := TAU * (float(slot) / 3.0 + float(k) * 0.137)
		var r := 1.5 + 0.08 * float(k)
		var p := tree.position + Vector3(cos(a) * r, 0, sin(a) * r)
		var col := ctx.nav.world_to_col(p)
		if ctx.nav.in_bounds(col) and ctx.nav.is_walkable(col):
			return Vector3(p.x, ctx.nav.ground_y(col), p.z)
	return tree.position


## Energie [J] und dafür nötige Trockenmasse [kg] für den Start eines Jungwesens der Masse mass_kg.
static func start_energy(mass_kg: float, ctx: LifeContext, cfg: Dictionary) -> Dictionary:
	var bc: Dictionary = cfg.get("body", {})
	var cap := mass_kg * float(ctx.c("metabolism").get("energy_capacity_j_per_kg", 1500.0))
	var e := cap * float(bc.get("release_energy_frac", 0.5))
	return {"j": e, "dm": e / 1000.0 / maxf(1e-9, float(bc.get("energy_kj_per_kg_dm", 70.0))), "frac": float(bc.get("release_energy_frac", 0.5))}


## Freigabe eines fertigen Keimlings als Wesen. Rückgabe: Wesen oder null (z. B. Vorrat reicht nicht für die Startenergie).
static func release(tree: LifeTree, slot: int, ctx: LifeContext, cfg: Dictionary, lineage: LineageRegistry, generation: int, number: int) -> Creature:
	var s: Dictionary = tree.slots[slot]
	var se := start_energy(float(s["mass_kg"]), ctx, cfg)
	if tree.bio_dm < float(se["dm"]):
		s["status"] = "bereit, wartet auf Vorrat für die Startenergie"
		return null
	var cr := Creature.new()
	var seed_v := int(s["seed"])
	cr.plan_seed = seed_v
	cr.base_genes = (s["genes"] as Dictionary).duplicate(true)
	cr.plan = Genome.build_plan(cr.base_genes, seed_v, ctx.db)
	cr.position = release_position(tree, ctx, slot)
	cr.heading = float(posmod(seed_v, 628)) / 100.0
	cr.rng.seed = seed_v ^ 0x5bd1e995
	ctx.sim.add_entity(cr, "creature")
	cr.display_name = "Wesen %02d" % number
	var jc: Dictionary = cfg.get("juvenile", {})
	cr.growth = float(jc.get("growth_start", 0.6))
	var built := TreeMinerals.build(tree, s, cr, ctx, cfg)      # Alpha 1.9 (D23 a): Metall und Stein aus dem Vorrat des Baums
	cr.refresh_body(ctx)
	cr.personality = Personality.generate(seed_v, ctx.mind_cfg)
	cr.mind_since_t = ctx.now()          # leerer Erfahrungsspeicher: eigene Vergangenheit beginnt jetzt
	cr.learning["base_window_t"] = ctx.now()
	cr.metabolism.setup(cr.living_kg(), float(se["frac"]), ctx.cfg)
	cr.next_perception_t = ctx.now() + 0.05
	cr.next_decision_t = ctx.now() + 0.2
	cr.behavior_state = "neu"
	cr.behavior_reason = "Aus dem Lebensbaum freigegeben."
	ctx.creatures[cr.id] = cr
	# Bilanz: Gewebe und Startenergie verlassen den Baum
	tree.bio_dm -= float(se["dm"])
	tree.book["released_dm"] += float(s["dm"]) + float(se["dm"])
	tree.book["released_n"] += float(s["n"])
	tree.book["released"] += 1.0
	lineage.add_child(cr.id, cr.display_name, tree.id, generation, ctx.now(), "Grundbauplan des Baums (Startwert %d), Gewebe %.2f kg TM" % [seed_v, float(s["dm"])], s.get("sources", []))
	lineage.records[cr.id]["mutations"] = (s.get("mutations", []) as Array).duplicate(true)
	if not built.is_empty():
		lineage.note_change(cr.id, ctx.now(), "Aus dem Vorrat des Baums eingebaut: %s (nicht in den Genen)" % TreeMinerals.text(built, ctx.sim.materials))
	tree.slots[slot] = {}
	ctx.log_event("creature_born", [cr.id], {"tree": tree.id, "slot": slot, "mass_kg": cr.mass_kg, "dm": float(s["dm"]), "seed": seed_v})
	return cr
