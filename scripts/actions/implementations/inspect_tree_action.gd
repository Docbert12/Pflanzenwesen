class_name InspectTreeAction
extends ActionImpl
## Alpha 1.6 (Prompt 7 §14 „inspect_tree“): einen Lebensbaum aus der Nähe ansehen (höchstens 4 m). Das Wesen nimmt nur
## Sichtbares wahr: Keimlinge an den Entwicklungsplätzen und ihre Größe, ob das Beet gerade verarbeitet – keine Zahlen
## zum Vorrat, keine Kenntnis von Fortpflanzung oder Bauplänen. Ergebnis als Erinnerung (Beobachtung).

func estimate_s(_a: GameAction, _ctx: LifeContext) -> float:
	return 3.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if ctx.life_trees == null or not ctx.life_trees.enabled:
		return ActionResult.fail("no_tree", "Kein Lebensbaum zum Ansehen (Profil „statisch“).")
	var t: LifeTree = ctx.life_trees.tree_near(ctx.creature(a.actor_id).position, 4.0)
	if t == null:
		return ActionResult.fail("out_of_reach", "Kein Lebensbaum in 4 m.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	a.progress = clampf(a.elapsed_s / 2.5, 0.0, 1.0)
	if a.elapsed_s < 2.5:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var t: LifeTree = ctx.life_trees.tree_near(cr.position, 4.5)
	if t == null:
		return ActionResult.fail("out_of_reach", "Baum außer Reichweite.")
	var seen: Array = []
	for sl in t.slots:
		if not (sl as Dictionary).is_empty():
			seen.append(str(sl.get("stage_label", "Keim")))
	var obs := Observation.new()
	obs.observer_id = cr.id
	obs.t = ctx.now()
	obs.event_type = "tree_inspected"
	obs.actor_id = cr.id
	obs.position = t.position
	obs.consequences = {"keimlinge": seen.size(), "stufen": seen, "beet_arbeitet": not t.bed.is_empty()}
	cr.memory.remember(obs, 0.3, ctx.now(), ctx.mind_cfg)
	return ActionResult.success("Baum angesehen: %d Keimling(e) sichtbar." % seen.size(), {"done": true, "seedlings": seen.size()})
