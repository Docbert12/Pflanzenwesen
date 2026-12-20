class_name AbradeAction
extends ActionImpl
## Alpha 1.8: Materialabtrag (AbrasionSystem). params.op: "cut" (Schneiden), "scrape" (Schaben), "drill" (Bohren) –
## das Wesen hält das Werkzeug, das Ziel ist das Werkstück am Boden; "grind" (Schleifen) – das Wesen hält das
## Werkstück und reibt es auf dem Ziel (Sandhaufen oder Stein). Weitere params: pos (Schnittstelle 0..1), end (Schaben
## am Stabende), edge (Kante des Werkstücks beim Schleifen), water (mit Wasser in der Nähe schleifen), max_s (Dauer),
## until (aufhören, sobald das Werkstück diese Funktion aus seiner Geometrie hat, z. B. „stechen“).
## Andruck aus abrasion.force_n × Greiffähigkeit. Jeder Schritt wirkt sofort; Abbruch behält den Zwischenstand.

func estimate_s(a: GameAction, _ctx: LifeContext) -> float:
	return float(a.params.get("max_s", 120.0))


func _pieces(a: GameAction, ctx: LifeContext) -> Array:
	var cr := ctx.creature(a.actor_id)
	var held: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
	var target: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
	if str(a.params.get("op", "cut")) == "grind":
		return [target, held]       # Werkzeug = Schleifmittel (Ziel), Werkstück = gehaltenes Stück
	return [held, target]


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var op := str(a.params.get("op", "cut"))
	if not op in AbrasionSystem.OPS:
		return ActionResult.fail("bad_op", "Unbekannter Vorgang „%s“." % op)
	if cr.held_object_id == 0 or not ctx.material_pieces.has(cr.held_object_id):
		return ActionResult.fail("nothing_held", "Nichts in der Hand.")
	if not ctx.material_pieces.has(a.target_id):
		return ActionResult.fail("target_lost", "Ziel #%d ist kein Materialstück." % a.target_id)
	var r := TechActionUtil.check_reach(ctx, cr, a.target_id)
	if not r.ok:
		return r
	var pp := _pieces(a, ctx)
	var ts := AbrasionSystem.tool_sharpness(pp[0], op, ctx)
	if not ts["ok"]:
		return ActionResult.fail("unsuitable_tool", str(ts["why"]))
	return ActionResult.success()


func start(a: GameAction, ctx: LifeContext) -> ActionResult:
	return TechActionUtil.reserve_objects(ctx, a, [a.target_id])


func step(a: GameAction, ctx: LifeContext, dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var pp := _pieces(a, ctx)
	if pp[0] == null or pp[1] == null:
		return ActionResult.fail("target_lost", "Werkzeug oder Werkstück nicht mehr da.")
	var force := float(ctx.tc("abrasion").get("force_n", 20.0)) * float(cr.caps.get("grasp", 0.0))
	var r := AbrasionSystem.work(ctx, str(a.params.get("op", "cut")), pp[0], pp[1], dt, force, a.params, cr.id)
	if not r.get("ok", false):
		return ActionResult.fail("no_effect", str(r.get("message", "")))
	a.params["_removed_kg"] = float(a.params.get("_removed_kg", 0.0)) + float(r.get("removed_kg", 0.0))
	a.consumed = {"op": str(a.params.get("op", "cut")), "removed_kg": a.params["_removed_kg"], "finished": bool(r.get("done", false)), "piece": pp[1].id if ctx.material_pieces.has(pp[1].id) else 0,
		"tool_material": pp[0].material_id, "work_material": pp[1].material_id, "tip_deg": float(r.get("tip_deg", 0.0)), "split": r.get("split", {}).get("ids", [])}
	var max_s := float(a.params.get("max_s", 120.0))
	a.progress = clampf(a.elapsed_s / maxf(1.0, max_s), 0.0, 1.0)
	# params.until: aufhören, sobald das Werkstück diese Funktion hat (z. B. „stechen“ beim Anspitzen)
	var until := str(a.params.get("until", ""))
	if until != "" and ctx.material_pieces.has(pp[1].id) and LithicForm.can(pp[1], until, ctx):
		a.consumed["finished"] = true
		return ActionResult.success("fertig: %s" % until, {"done": true, "removed_kg": a.params["_removed_kg"], "last": r})
	if r.get("done", false) or a.elapsed_s >= max_s:
		return ActionResult.success(str(r.get("message", "")), {"done": true, "removed_kg": a.params["_removed_kg"], "last": r})
	return ActionResult.success()


func cleanup(a: GameAction, ctx: LifeContext) -> void:
	TechActionUtil.release_objects(ctx, a)


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 6.0
