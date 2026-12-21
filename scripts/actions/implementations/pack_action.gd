class_name PackAction
extends ActionImpl
## Alpha 1.11 (Prompt 8 §12–13, Plan Z6): Lastentragen über PackAnimal. target = Tier.
##   attach_carrying_gear – das gehaltene Tragegeschirr anlegen (Tier zahm, folgt, trägt)
##   load_animal          – params.object (gehalten, getragen oder frei in Reichweite) aufladen; zu schwer → abgewiesen
##   unload_animal        – params.object (oder alles) neben dem Tier abladen

func estimate_s(a: GameAction, _ctx: LifeContext) -> float:
	match a.type:
		"attach_carrying_gear":
			return 15.0
		"load_animal":
			return 4.0
		"unload_animal":
			return 4.0
	return 4.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var an: Animal = ctx.animal(a.target_id)
	if an == null or not an.alive:
		return ActionResult.fail("bad_target", "Kein lebendes Tier.")
	if ctx.distance_xz(cr.position, an.position) > float(PackAnimal.cfg(ctx).get("reach_m", 1.3)):
		return ActionResult.fail("out_of_reach", "Tier nicht in Reichweite.")
	match a.type:
		"attach_carrying_gear":
			if not PackAnimal.is_gear(ctx, cr.held_object_id):
				return ActionResult.fail("no_gear", "Kein Tragegeschirr in der Hand.")
		"load_animal":
			if int(an.carry.get("gear", 0)) == 0:
				return ActionResult.fail("no_gear", "Das Tier trägt kein Geschirr.")
			if int(a.params.get("object", 0)) == 0:
				return ActionResult.fail("no_object", "Kein Gegenstand angegeben.")
		"unload_animal":
			if (an.carry.get("load", []) as Array).is_empty():
				return ActionResult.fail("empty", "Das Tier trägt nichts.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var an: Animal = ctx.animal(a.target_id)
	if an == null or not an.alive:
		return ActionResult.fail("target_lost", "Tier weg.")
	var r: Dictionary
	match a.type:
		"attach_carrying_gear":
			r = PackAnimal.attach(ctx, cr, an)
		"load_animal":
			r = PackAnimal.load_obj(ctx, cr, an, int(a.params.get("object", 0)))
		"unload_animal":
			r = PackAnimal.unload(ctx, cr, an, int(a.params.get("object", 0)))
	if not r.get("ok", false):
		return ActionResult.fail(str(r.get("code", "failed")), str(r.get("message", "")))
	a.consumed = {"op": a.type, "animal": an.id, "result": r.duplicate(true)}
	return ActionResult.success(str(r.get("message", "")), {"done": true})


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 6.0
