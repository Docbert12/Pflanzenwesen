class_name BringBiomassAction
extends ActionImpl
## Alpha 1.6 (Prompt 7 §14 „bring_biomass_to_bed“, Plan L3): getragene Portion ins Wurzelbeet eines Lebensbaums legen.
## Ziel: Baum in Reichweite (bed.reach_m vom Stamm), params.tree = Baum-Nummer (sonst der nächste). Geprüft: Portion in der
## Hand, biologische Nahrung (RootBed.accepts_food), Platz im Beet. Die Portion verlässt die Nahrungsbilanz („ins Beet“)
## und wird verarbeitet (RootBed); sie wird nicht verdoppelt.

func estimate_s(_a: GameAction, _ctx: LifeContext) -> float:
	return 2.0


func _tree(a: GameAction, ctx: LifeContext) -> LifeTree:
	if ctx.life_trees == null or not ctx.life_trees.enabled:
		return null
	var cfg: Dictionary = ctx.db.config("life_tree")
	var reach := float(cfg.get("bed", {}).get("reach_m", 2.5))
	var cr := ctx.creature(a.actor_id)
	var t: LifeTree = ctx.life_trees.tree_near(cr.position, reach + 4.0)
	if a.params.has("tree"):
		t = ctx.life_trees.tree_by_id(int(a.params["tree"]))
	return t


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var t := _tree(a, ctx)
	if t == null:
		return ActionResult.fail("no_tree", "Kein Lebensbaum mit Wurzelbeet (Profil „statisch“ oder kein Baum in der Nähe).")
	var cfg: Dictionary = ctx.db.config("life_tree")
	var reach := float(cfg.get("bed", {}).get("reach_m", 2.5)) + 2.0
	if ctx.distance_xz(cr.position, t.position) > reach:
		return ActionResult.fail("out_of_reach", "Wurzelbeet von %s außer Reichweite (%.1f m)." % [t.label, ctx.distance_xz(cr.position, t.position)])
	var it: FoodItem = ctx.items.get(cr.carried_item_id, null) if cr.carried_item_id != 0 else null
	return RootBed.check_item(t, it, cfg)


func start(a: GameAction, _ctx: LifeContext) -> ActionResult:
	a.state["duration_s"] = 1.5
	return ActionResult.success()


func validate_step(a: GameAction, ctx: LifeContext) -> ActionResult:
	if ctx.creature(a.actor_id).carried_item_id == 0:
		return ActionResult.fail("nothing_held", "Portion ist nicht mehr in der Hand.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	a.progress = clampf(a.elapsed_s / float(a.state.get("duration_s", 1.5)), 0.0, 1.0)
	if a.elapsed_s < float(a.state.get("duration_s", 1.5)):
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var t := _tree(a, ctx)
	var it: FoodItem = ctx.items.get(cr.carried_item_id, null)
	var cfg: Dictionary = ctx.db.config("life_tree")
	var chk := RootBed.check_item(t, it, cfg)
	if t == null or not chk.ok:
		return chk if t != null else ActionResult.fail("no_tree", "Baum nicht mehr erreichbar.")
	var fp: Dictionary = ctx.life_trees.food_props(it.food_id)
	var e := RootBed.take(t, it, float(fp["water"]), float(fp["n_frac"]), cfg, ctx.ledger, ctx.now())
	cr.carried_item_id = 0
	cr.social.erase("tree_item")
	ctx.remove_item(it.id, "ins Wurzelbeet")
	ctx.log_event("bed_fed", [cr.id], {"tree": t.id, "kg": float(e["fresh_kg"]), "dm": float(e["dm"]), "food": str(e["food"])})
	return ActionResult.success("Ins Wurzelbeet gelegt (%.2f kg)." % float(e["fresh_kg"]), {"done": true})
