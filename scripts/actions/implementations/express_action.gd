class_name ExpressAction
extends ActionImpl
## Alpha 1.8: Ausdruck (ExpressionSystem). type "paint": Farbpulver (params.powder, in Reichweite oder gehalten) auf das
## Ziel auftragen (Gegenstand oder Wesen, auch sich selbst), params.kg; type "drum": mit dem gehaltenen Gegenstand auf das
## Ziel (Holz) schlagen, params.beats Schläge. Bedeutung gibt das Spiel nicht vor.

func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	if a.type == "drum":
		return 0.6 * float(clampi(int(a.params.get("beats", 4)), 1, 32))
	return float(ctx.tc("expression").get("paint_s", 8.0))


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if a.type == "drum":
		if cr.held_object_id == 0:
			return ActionResult.fail("nothing_held", "Nichts zum Schlagen in der Hand.")
		if not ctx.material_pieces.has(a.target_id):
			return ActionResult.fail("target_lost", "Kein Gegenstand zum Daraufschlagen.")
		return TechActionUtil.check_reach(ctx, cr, a.target_id)
	var pw: MaterialPiece = ctx.material_pieces.get(int(a.params.get("powder", 0)), null)
	if pw == null or str(pw.lithic.get("kind", "")) != "pigment":
		return ActionResult.fail("no_pigment", "Kein Farbpulver.")
	if pw.carrier_id != cr.id and ctx.distance_xz(cr.position, pw.position) > 1.2:
		return ActionResult.fail("out_of_reach", "Das Farbpulver ist zu weit weg.")
	if not ctx.material_pieces.has(a.target_id) and not ctx.creatures.has(a.target_id):
		return ActionResult.fail("target_lost", "Kein Ziel für die Farbe.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if a.type == "drum":
		var n := clampi(int(a.params.get("beats", 4)), 1, 32)
		var done := int(a.params.get("_done", 0))
		a.progress = float(done) / float(n)
		if a.elapsed_s < 0.6 * float(done + 1):
			return ActionResult.success()
		var r := ExpressionSystem.drum(ctx, cr, ctx.material_pieces.get(a.target_id, null))
		if not r.get("ok", false):
			return ActionResult.fail("failed", str(r.get("message", "")))
		a.params["_done"] = done + 1
		if done + 1 >= n:
			return ActionResult.success(str(r["message"]), {"done": true, "result": r})
		return ActionResult.success()
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var r2 := ExpressionSystem.paint(ctx, cr, ctx.material_pieces.get(int(a.params.get("powder", 0)), null), ctx.material_pieces.get(a.target_id, null), ctx.creatures.get(a.target_id, null), float(a.params.get("kg", 0.002)))
	if not r2.get("ok", false):
		return ActionResult.fail("failed", str(r2.get("message", "")))
	return ActionResult.success(str(r2["message"]), {"done": true, "result": r2})


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	return 10.0 if a.type == "drum" else 2.0
