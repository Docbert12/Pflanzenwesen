class_name LadderAction
extends ActionImpl
## Alpha 1.8: Leiter bauen („build_ladder“: params rails, rungs, bindings – Teile in Reichweite) oder aufstellen
## („place_ladder“: gehaltene Leiter, params low und high = Spalten [x, z] unten/oben, benachbart).

func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.tc("ladder").get("build_s" if a.type == "build_ladder" else "place_s", 10.0))


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if a.type == "build_ladder":
		for key in ["rails", "rungs", "bindings"]:
			for id in a.params.get(key, []):
				var p: MaterialPiece = ctx.material_pieces.get(int(id), null)
				if p == null:
					return ActionResult.fail("no_part", "Teil #%d fehlt." % int(id))
				if p.carrier_id != 0 and p.carrier_id != cr.id:
					return ActionResult.fail("held_by_other", "#%d hält jemand anderes." % int(id))
				if p.carrier_id == 0 and ctx.distance_xz(cr.position, p.position) > 1.5:
					return ActionResult.fail("out_of_reach", "#%d liegt zu weit weg." % int(id))
		return ActionResult.success()
	if not ctx.assemblies.has(cr.held_object_id):
		return ActionResult.fail("no_ladder", "Keine Leiter in der Hand.")
	var chk := LadderSystem.check(ctx, cr.held_object_id)
	if not chk["ok"]:
		return ActionResult.fail("no_ladder", "Das Gehaltene ist keine Leiter: %s" % str(chk["why"]))
	var lo: Array = a.params.get("low", [])
	if lo.size() != 2 or ctx.distance_xz(cr.position, ctx.nav.col_center(Vector2i(int(lo[0]), int(lo[1])))) > 1.5:
		return ActionResult.fail("out_of_reach", "Der Fuß der Leiter ist zu weit weg.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var r: Dictionary
	if a.type == "build_ladder":
		r = LadderSystem.build(ctx, cr.id, a.params.get("rails", []), a.params.get("rungs", []), a.params.get("bindings", []))
	else:
		var lo: Array = a.params["low"]
		var hi: Array = a.params.get("high", [])
		r = LadderSystem.place(ctx, cr, cr.held_object_id, Vector2i(int(lo[0]), int(lo[1])), Vector2i(int(hi[0]), int(hi[1])))
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"assembly": int(r.get("id", 0)), "message": str(r.get("message", ""))}
	return ActionResult.success(str(r["message"]), {"done": true})


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 5.0
