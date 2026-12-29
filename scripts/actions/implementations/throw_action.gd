class_name ThrowAction
extends ActionImpl
## Alpha 1.8: den gehaltenen Gegenstand werfen (ThrowSystem). Ziel: ein Wesen oder Gegenstand (target_id) oder ein
## Punkt (target_pos). Ausholen und Abwurf dauern throw.duration_s; der Flug wird in einem Schritt gerechnet und das
## Stück liegt danach am Landepunkt.

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.tc("throw").get("duration_s", 0.9))


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if cr.held_object_id == 0:
		return ActionResult.fail("nothing_held", "Nichts zum Werfen in der Hand.")
	var rs := ThrowSystem.release_speed(ctx, cr)
	if not rs["ok"]:
		return ActionResult.fail("cannot_throw", str(rs["message"]))
	if a.target_id != 0 and ctx.position_of(a.target_id) == null:
		return ActionResult.fail("target_lost", "Ziel #%d gibt es nicht." % a.target_id)
	if a.target_id == 0 and a.target_pos == null:
		return ActionResult.fail("no_target", "Kein Ziel.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	if a.target_id != 0 and ctx.position_of(a.target_id) == null:
		return ActionResult.fail("target_lost", "Ziel #%d ist nicht mehr da." % a.target_id)      # Plan T32: ein Tier kann fortziehen
	var tp: Vector3 = ctx.position_of(a.target_id) if a.target_id != 0 else a.target_pos
	if a.target_id != 0 and ctx.creatures.has(a.target_id):
		tp += Vector3(0, 0.4, 0)
	elif a.target_id != 0 and not ctx.animals.is_empty() and ctx.animals.has(a.target_id):
		tp += Vector3(0, AnimalBody.height_m((ctx.animals[a.target_id] as Animal).plan) * 0.7, 0)   # Alpha 1.9
	var r := ThrowSystem.throw(ctx, cr, tp, a.target_id)
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"hit": int(r.get("hit", 0)), "impact_j": float(r.get("impact_j", 0.0)), "object": int(r.get("object", 0)), "spear": bool(r.get("spear", false))}
	return ActionResult.success(str(r["message"]), {"done": true, "result": r})


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 20.0
