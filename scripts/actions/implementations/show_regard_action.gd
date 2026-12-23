class_name ShowRegardAction
extends ActionImpl
## Alpha 1.7 (D22): einem sichtbaren Wesen zugewandt Bewunderung, Abscheu oder (neutral) Staunen zeigen (params: haltung, stärke, an). Reine
## Ausdruckshandlung ohne Wirkung auf den Körper des anderen. Wer sie sieht – auch das Gegenüber –, nimmt sie wahr
## (Ereignis „regard_shown“ → AppearanceSystem.on_shown).

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.m("appearance").get("show_duration_s", 2.5))


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if not str(a.params.get("haltung", "")) in AppearanceSystem.SHOWN:
		return ActionResult.fail("no_content", "Keine Haltung zu zeigen.")
	return _check(a, ctx, 1.0)


func validate_step(a: GameAction, ctx: LifeContext) -> ActionResult:
	return _check(a, ctx, 1.3)


func _check(a: GameAction, ctx: LifeContext, slack: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var t := ctx.creature(a.target_id)
	if t == null or not t.alive or t.id == cr.id:
		return ActionResult.fail("target_lost", "Kein lebendes Gegenüber.")
	var d := ctx.distance_xz(cr.position, t.position)
	var r := float(ctx.m("appearance").get("show_range_m", 6.0)) * slack
	if d > r:
		return ActionResult.fail("out_of_reach", "Gegenüber %.1f m entfernt (bis %.1f m)." % [d, r])
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	var cr := ctx.creature(a.actor_id)
	var t := ctx.creature(a.target_id)
	var to := t.position - cr.position
	if Vector2(to.x, to.z).length() > 0.01:
		cr.heading = atan2(to.x, to.z)
	if a.elapsed_s < d:
		return ActionResult.success()
	var now := ctx.now()
	var c := ctx.m("appearance")
	var r: Dictionary = cr.relations.rel.get(t.id, {})
	if r.has("regard"):
		r["regard"]["wondered"] = true          # über dasselbe Aussehen staunt man nur einmal
	if str(a.params["haltung"]) != AppearanceSystem.WONDER:
		cr.looks["show_t"] = snappedf(now + float(c.get("show_cooldown_s", 60.0)), 0.001)
		if r.has("regard"):
			r["regard"]["shown_t"] = snappedf(now, 0.1)
	ctx.publish({"type": "regard_shown", "actor": cr.id, "target": t.id, "position": cr.position,
		"consequences": {"haltung": str(a.params["haltung"]), "stärke": float(a.params.get("stärke", 0.5)), "an": a.params.get("an", [])},
		"visibility_m": float(c.get("show_visibility_m", 8.0))})
	return ActionResult.success("Zeigt #%d %s." % [t.id, AppearanceSystem.label(str(a.params["haltung"]))], {"done": true})


func power_w(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.m("appearance").get("show_energy_w", 3.0))
