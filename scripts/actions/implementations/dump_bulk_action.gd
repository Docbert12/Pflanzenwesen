class_name DumpBulkAction
extends ActionImpl
## Schüttgut abladen (Alpha 1.4, „Aufschütten“): die getragene Ladung vor sich auf den Boden schütten. Sie geht
## mit ihrer Masse in einem Haufen desselben Materials auf (nahe der Stelle) oder bildet einen neuen.
## Gilt für jeden gehaltenen losen Klumpen aus Boden oder Gestein.

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.earthworks.c("carry").get("dump_s", 0.7)) + float(ctx.tc("motion").get("prepare_s", 0.25)) + float(ctx.tc("motion").get("recover_s", 0.3)) + 0.5


func _piece(a: GameAction, ctx: LifeContext) -> MaterialPiece:
	var cr := ctx.creature(a.actor_id)
	return ctx.material_pieces.get(cr.held_object_id, null) if cr.held_object_id != 0 else null


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if ctx.earthworks == null:
		return ActionResult.fail("unavailable", "Erdarbeiten sind in dieser Welt nicht eingerichtet.")
	var p := _piece(a, ctx)
	if p == null:
		return ActionResult.fail("nothing_held", "Trägt kein Schüttgut.")
	if p.shape == "basket":
		# Alpha 1.8: Korb ausschütten – der Inhalt (Schüttgut) geht auf den Haufen, der Korb bleibt in der Hand
		var bulk := 0
		for q in FiberSystem.contents(ctx, p):
			if ctx.earthworks.is_bulk_piece(q):
				bulk += 1
		if bulk == 0:
			return ActionResult.fail("basket_empty", "Im Korb ist kein Schüttgut.")
		a.state["basket"] = p.id
		a.target_id = p.id
		return ActionResult.success()
	if not ctx.earthworks.is_bulk_piece(p):
		return ActionResult.fail("not_bulk", "#%d ist kein Schüttgut (loser Klumpen aus Boden oder Gestein)." % p.id)
	a.target_id = p.id
	return ActionResult.success()


func validate_step(a: GameAction, ctx: LifeContext) -> ActionResult:
	if a.state.get("dumped", false):
		return ActionResult.success()
	var p := _piece(a, ctx)
	if p == null or p.id != a.target_id:
		return ActionResult.fail("target_lost", "Die Ladung ist nicht mehr in der Hand.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var ew: EarthworksSystem = ctx.earthworks
	var mc := WorkMotion.mc(ctx)
	var work_s := float(ew.c("carry").get("dump_s", 0.7))
	var ph := WorkMotion.phase_at(a.elapsed_s, 0.0, float(mc.get("prepare_s", 0.25)), work_s, float(mc.get("recover_s", 0.3)))
	if not a.state.has("pt"):
		var pt := DropAction.put_down_point(ctx, cr, a.target_id)
		a.state["pt"] = [pt.x, pt.y, pt.z]
		a.state["two"] = cr.hold_mode == "two"
	var pa: Array = a.state["pt"]
	var pos := Vector3(float(pa[0]), float(pa[1]), float(pa[2]))
	WorkMotion.set_anim(a, "put_down_two" if bool(a.state["two"]) else "put_down", str(ph["phase"]), float(ph["u"]), pos + Vector3(0, 0.08, 0), {"object": a.target_id})
	a.progress = clampf(a.elapsed_s / (work_s + float(mc.get("prepare_s", 0.25)) + float(mc.get("recover_s", 0.3))), 0.0, 1.0)
	if str(ph["phase"]) == "recover" and not a.state.get("dumped", false) and a.state.has("basket"):
		var b: MaterialPiece = ctx.material_pieces[int(a.state["basket"])]
		var kg_b := 0.0
		var hid := 0
		var mid_b := ""
		for q in FiberSystem.contents(ctx, b):
			var c: MaterialPiece = q
			if not ew.is_bulk_piece(c):
				continue
			kg_b += c.mass_kg
			mid_b = c.material_id
			c.container_id = 0
			c.carrier_id = 0
			var hh := ew.dump_piece(c, pos)
			if hh != null:
				hid = hh.id
		a.state["dumped"] = true
		a.consumed = {"kg": kg_b, "material_id": mid_b, "heap": hid, "from_basket": b.id}
	if str(ph["phase"]) == "recover" and not a.state.get("dumped", false):
		var p: MaterialPiece = ctx.material_pieces[a.target_id]
		var kg := p.mass_kg
		var mid := p.material_id
		ToolUseSystem.release_at(ctx, cr, pos, "abgeladen")
		var h := ew.dump_piece(p, pos)
		if h == null:
			return ActionResult.fail("not_bulk", "Die Ladung ließ sich nicht abladen.")
		a.state["dumped"] = true
		a.consumed = {"kg": kg, "material_id": mid, "heap": h.id, "heap_kg": h.mass_kg}
	if not ph["done"]:
		return ActionResult.success()
	return ActionResult.success("%.2f kg abgeladen (Haufen #%d: %.1f kg)." % [float(a.consumed.get("kg", 0.0)), int(a.consumed.get("heap", 0)), float(a.consumed.get("heap_kg", 0.0))], {"done": true})
