class_name BowAction
extends ActionImpl
## Alpha 1.9 (Plan T17, BowSystem): params.op
##   "build" – Holzstab (params.stave) und Schnur (params.string) in Reichweite zum Bogen bespannen
##   "shoot" – mit dem Bogen in der Hand einen Pfeil (params.arrow, in Reichweite) auf ein Ziel schießen (target_id oder target_pos)

func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	return float(BowSystem.cfg(ctx).get("build_s" if str(a.params.get("op", "")) == "build" else "duration_s", 1.5))


func _near(cr: Creature, ctx: LifeContext, id: int) -> bool:
	var p = ctx.position_of(id)
	return p != null and (ConstructionSystem.carrier_of(ctx, id) == cr.id or ctx.distance_xz(cr.position, p) <= 1.3)


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	match str(a.params.get("op", "")):
		"build":
			for k in ["stave", "string"]:
				if not _near(cr, ctx, int(a.params.get(k, 0))):
					return ActionResult.fail("out_of_reach", "%s #%d nicht in Reichweite." % [k, int(a.params.get(k, 0))])
		"shoot":
			if BowSystem.info(ctx, cr.held_object_id).is_empty():
				return ActionResult.fail("no_bow", "Kein Bogen in der Hand.")
			if not _near(cr, ctx, int(a.params.get("arrow", 0))):
				return ActionResult.fail("no_arrow", "Kein Pfeil in Reichweite.")
			if a.target_id == 0 and a.target_pos == null:
				return ActionResult.fail("no_target", "Kein Ziel.")
		_:
			return ActionResult.fail("bad_op", "Unbekannt.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var r: Dictionary
	if str(a.params.get("op", "")) == "build":
		r = BowSystem.build(ctx, cr.id, int(a.params["stave"]), int(a.params["string"]))
	else:
		if a.target_id != 0 and ctx.position_of(a.target_id) == null:
			return ActionResult.fail("target_lost", "Ziel #%d ist nicht mehr da." % a.target_id)      # Plan T32
		var tp: Vector3 = ctx.position_of(a.target_id) if a.target_id != 0 else a.target_pos
		if a.target_id != 0 and not ctx.animals.is_empty() and ctx.animals.has(a.target_id):
			tp += Vector3(0, AnimalBody.height_m((ctx.animals[a.target_id] as Animal).plan) * 0.7, 0)
		elif a.target_id != 0 and ctx.creatures.has(a.target_id):
			tp += Vector3(0, 0.4, 0)
		r = BowSystem.shoot(ctx, cr, int(a.params["arrow"]), tp, a.target_id)
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"op": str(a.params.get("op", "")), "hit": int(r.get("hit", 0)), "v": float(r.get("v", 0.0)), "id": int(r.get("id", 0))}
	return ActionResult.success(str(r.get("message", "")), {"done": true, "result": r})


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 6.0
