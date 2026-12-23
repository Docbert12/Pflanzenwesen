class_name InheritanceSystem
extends RefCounted
## Alpha 1.7 (Prompt 7 §9): Merkmalskombination für einen Nachwuchsbauplan eines Lebensbaums.
## Der Baum hat einen Grundbauplan (tree.base_genes) und verfügbare aufgenommene Merkmale (tree.traits, aus dem
## Wurzelbeet, mit Quelle). Je unterstütztem Merkmal: mit der Erblichkeit gilt der Wert des Grundbauplans, sonst die
## eigene Streuung des Keims (Startwert); liegt ein aufgenommenes Merkmal vor, ersetzt es mit trait_weight den Wert.
## Danach Mutationen (MutationSystem). Kein Nachkomme erhält alle Vorteile: jedes Merkmal hat seine Kosten (Genome),
## und aufgenommene Merkmale wirken nur mit trait_weight. Der Bauplan wird geprüft (Hierarchie, Masse, Gehen, Greifen,
## Nahrungsaufnahme, Blätter ≤ 8); ungültig → neu gezogen (bis max_reroll), danach nicht lebensfähig (kein Keim).

static func compose(tree, seed_v: int, ctx: LifeContext, forced_mutation: String = "") -> Dictionary:
	var defs := TraitDefinition.load_all(ctx.db)
	var cfg := ctx.db.config("genetics")
	var ic: Dictionary = cfg.get("inheritance", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 2654435761 + 97
	for attempt in int(ic.get("max_reroll", 4)) + 1:
		var genes := CreatureGenerator.make_genes(seed_v + attempt * 104729, ctx.db)
		var sf0 := float(genes.get("size_factor", 1.0))
		var sources: Array = []
		var base: Dictionary = tree.base_genes if tree != null else {}
		for tid in TraitDefinition.supported(defs):
			var t: Dictionary = defs[tid]
			var g := str(t["gene"])
			if not base.is_empty() and base.has(g) and rng.randf() < float(t.get("inherit", 0.7)):
				genes[g] = base[g]
				sources.append({"trait": tid, "from": "Grundbauplan"})
			elif t.has("default") and not genes.has(g):
				genes[g] = t["default"]
			# aufgenommene Merkmale des Baums
			var avail: Array = []
			var fresh := 0.0
			if tree != null:
				for a in tree.traits:
					if str(a["trait"]) == tid:
						avail.append(a)
						fresh = maxf(fresh, float(a.get("strength", 1.0)))      # Alpha 1.9 (D23 a): verblassende Tiermerkmale kommen seltener durch
			if not avail.is_empty() and rng.randf() < float(ic.get("trait_weight", 0.35)) * fresh:
				var pick: Dictionary = avail[rng.randi_range(0, avail.size() - 1)]
				genes[g] = pick["value"]
				sources.append({"trait": tid, "from": str(pick["source"])})
		var muts := MutationSystem.mutate(genes, defs, cfg, rng, forced_mutation)
		# Größe: der Generator baut aus height_m – Höhe mit dem Verhältnis neuer/alter Größenfaktor nachführen
		var sf := float(genes.get("size_factor", sf0))
		if absf(sf - sf0) > 1e-9:
			genes["height_m"] = clampf(float(genes["height_m"]) * sf / sf0, 0.5, 2.0)
		genes["traits_v"] = 1
		var chk := validate(genes, seed_v, ctx, ic)
		if chk["ok"]:
			return {"ok": true, "genes": genes, "sources": sources, "mutations": muts, "attempts": attempt + 1, "plan": chk["plan"], "mass_kg": chk["mass_kg"]}
		forced_mutation = ""
	return {"ok": false, "reason": "kein lebensfähiger Bauplan nach %d Versuchen" % (int(ic.get("max_reroll", 4)) + 1)}


## Prüft einen Bauplan vor der Geburt.
static func validate(genes: Dictionary, seed_v: int, ctx: LifeContext, ic: Dictionary) -> Dictionary:
	var plan := Genome.build_plan(genes, seed_v, ctx.db)
	var errs: Array = plan.validate(ctx.sim.materials) if plan.has_method("validate") else []
	if not errs.is_empty():
		return {"ok": false, "why": "Bauplan ungültig: " + str(errs[0])}
	var caps := BodyCapabilities.compute(plan, Health.new(), ctx.cfg)
	if not bool(caps.get("can_walk", false)) or float(caps.get("feeding", 0.0)) <= 0.0 or float(caps.get("grasp", 0.0)) <= 0.0:
		return {"ok": false, "why": "kann nicht gehen, greifen oder Nahrung aufnehmen"}
	var mass := plan.total_mass(ctx.sim.materials)
	if mass < float(ic.get("min_mass_kg", 6.0)) or mass > float(ic.get("max_mass_kg", 40.0)):
		return {"ok": false, "why": "Masse %.1f kg außerhalb der Grenzen" % mass}
	if int(genes.get("leaf_count", 0)) > BodyPlan.MAX_LEAVES:
		return {"ok": false, "why": "zu viele Blätter"}
	return {"ok": true, "plan": plan, "mass_kg": mass}
