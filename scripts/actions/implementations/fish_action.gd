class_name FishAction
extends ActionImpl
## Alpha 1.5.1 (Plan F5): am Ufer fischen. Ziel ist eine Wasserspalte eines Gewässers (target_pos), das Wesen steht
## höchstens reach_m davon entfernt und hat eine freie Hand. Nach der Dauer fish_s entscheidet ein Zufallszug aus dem
## eigenen Strom des Fischmoduls über den Fang (Wahrscheinlichkeit nach der Fischdichte, FishSystem.catch_chance);
## ein Fang nimmt reale Masse aus dem Bestand (gebucht) und wird eine getragene Portion (Nahrungsbilanz „gefangen“).
## Kein Fang ist kein Fehler der Handlung, sondern ein Ergebnis (data.caught = 0); das Wesen merkt sich beides.

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.ecology_cfg("fish").get("fish_s", 8.0))


func _body(a: GameAction, ctx: LifeContext) -> int:
	if ctx.fish == null or not ctx.fish.enabled or a.target_pos == null:
		return -1
	var p: Vector3 = a.target_pos
	var col := ctx.nav.world_to_col(p)
	if not ctx.nav.in_bounds(col):
		return -1
	return ctx.fish.body_at_col(col.x + col.y * ctx.fish.size_x)


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if ctx.fish == null or not ctx.fish.enabled:
		return ActionResult.fail("unsupported", "Auf dieser Karte gibt es keine Fische (Profil „statisch“).")
	if cr.carried_item_id != 0:
		return ActionResult.fail("hands_full", "Trägt bereits etwas.")
	if cr.held_object_id != 0 and ToolUseSystem.free_hands(cr) <= 0:
		return ActionResult.fail("hands_full", "Hält #%d – keine freie Hand zum Fischen." % cr.held_object_id)
	var b := _body(a, ctx)
	if b < 0:
		return ActionResult.fail("no_water", "Am Ziel ist kein Gewässer mit Fischen.")
	var reach := float(ctx.ecology_cfg("fish").get("reach_m", 1.3))
	var tp: Vector3 = a.target_pos
	if ctx.distance_xz(cr.position, tp) > reach:
		return ActionResult.fail("out_of_reach", "Wasser ist weiter als %.1f m entfernt." % reach)
	return ActionResult.success()


func start(a: GameAction, ctx: LifeContext) -> ActionResult:
	a.state["body"] = _body(a, ctx)
	a.state["duration_s"] = float(ctx.ecology_cfg("fish").get("fish_s", 8.0)) / maxf(0.3, float(ctx.creature(a.actor_id).caps.get("grasp", 1.0)))
	return ActionResult.success()


func validate_step(a: GameAction, ctx: LifeContext) -> ActionResult:
	var reach := float(ctx.ecology_cfg("fish").get("reach_m", 1.3))
	var tp: Vector3 = a.target_pos
	if ctx.distance_xz(ctx.creature(a.actor_id).position, tp) > reach + 0.3:
		return ActionResult.fail("out_of_reach", "Vom Wasser weggekommen.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := float(a.state.get("duration_s", 8.0))
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	if cr.carried_item_id != 0:
		return ActionResult.fail("hands_full", "Trägt inzwischen etwas (#%d)." % cr.carried_item_id)
	var b := int(a.state.get("body", -1))
	var fc: Dictionary = ctx.ecology_cfg("fish")
	var rng: RandomNumberGenerator = ctx.rng_streams.stream("ecology.fish")
	var chance: float = ctx.fish.catch_chance(b, d, 1.0)
	var kg := 0.0
	if rng.randf() < chance:
		var pk: Array = fc.get("catch_kg", [0.15, 0.35])
		kg = ctx.fish.take(b, rng.randf_range(float(pk[0]), float(pk[1])))
	ctx.fish.record(cr.id, kg > 0.0)
	if kg > 0.0:
		var fm = ctx.fish_module
		var it: FoodItem = fm.make_catch(cr, kg)
		ctx.log_event("fish_caught", [cr.id], {"kg": kg, "item": it.id, "body": b})
		return ActionResult.success("Fisch gefangen (%.2f kg)." % kg, {"done": true, "caught": kg, "item": it.id})
	ctx.log_event("fish_missed", [cr.id], {"body": b, "chance": chance})
	return ActionResult.success("Kein Fisch gefangen.", {"done": true, "caught": 0.0})
