class_name TakeBulkAction
extends ActionImpl
## Schüttgut aufnehmen (Alpha 1.4): eine Ladung von einem Haufen in die Hände nehmen. Ziel = Haufen.
## Die Ladung ist höchstens so schwer, wie das Wesen tragen kann (beide Hände frei → beide Hände; eine frei →
## eine Hand); params.kg begrenzt sie zusätzlich. Wer schon etwas in der Hand hält, muss es erst ablegen.
## Am Ende der Greifbewegung wird die Ladung vom Haufen genommen (Masse und Wärme anteilig) und gehalten.

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.earthworks.c("carry").get("take_s", 1.2)) + float(ctx.tc("motion").get("prepare_s", 0.25)) + float(ctx.tc("motion").get("recover_s", 0.3)) + 0.5


func _load(a: GameAction, ctx: LifeContext) -> Dictionary:
	var cr := ctx.creature(a.actor_id)
	var ew: EarthworksSystem = ctx.earthworks
	var heap: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
	if heap == null or heap.shape != "heap":
		return {"ok": false, "code": "target_lost", "message": "Hier liegt kein Haufen."}
	if not heap.is_free():
		return {"ok": false, "code": "not_free", "message": "Der Haufen ist nicht frei."}
	if ew.heap_distance(cr, heap) > float(ew.c("carry").get("reach_m", 0.8)):
		return {"ok": false, "code": "out_of_reach", "message": "Zu weit vom Haufen weg (%.1f m bis zum Rand)." % ew.heap_distance(cr, heap)}
	# Alpha 1.8: wer einen Korb hält, füllt den Korb (begrenzt durch freien Hohlraum, Traglast des Korbs und Tragegrenze)
	var basket: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null) if cr.held_object_id != 0 else null
	if basket != null and basket.shape == "basket":
		var mat0 := heap.material()
		var bulk_rho := mat0.density / (1.0 + float(mat0.raw.get("ground", {}).get("bulking_factor", {}).get("value", 0.0)) if mat0.raw.get("ground", {}).get("bulking_factor", {}) is Dictionary else 0.0)
		var by_vol := FiberSystem.free_volume_m3(ctx, basket) * bulk_rho
		var inside := 0.0
		for q in FiberSystem.contents(ctx, basket):
			inside += (q as MaterialPiece).mass_kg
		var by_carry := ToolUseSystem.carry_limit_two_kg(cr, ctx) - basket.mass_kg - inside
		var by_strength := float(basket.lithic.get("carry_n", 0.0)) / 9.81 - inside
		var kgb := minf(minf(by_vol, by_carry), minf(by_strength, heap.mass_kg))
		if a.params.has("kg"):
			kgb = minf(kgb, float(a.params["kg"]))
		if kgb < float(ew.c("carry").get("min_load_kg", 0.05)) and kgb < heap.mass_kg:
			return {"ok": false, "code": "basket_full", "message": "Der Korb ist voll (frei %.1f l, Traglast noch %.2f kg)." % [FiberSystem.free_volume_m3(ctx, basket) * 1000.0, by_strength]}
		return {"ok": true, "code": "ok", "message": "", "kg": kgb, "mode": cr.hold_mode, "limit": kgb, "basket": basket.id}
	if cr.held_object_id != 0:
		return {"ok": false, "code": "hands_full", "message": "Hält schon #%d – erst ablegen." % cr.held_object_id}
	var lim := ew.load_limit(cr)
	if float(lim["kg"]) <= 0.0:
		return {"ok": false, "code": "hands_full", "message": "Keine freie Hand zum Tragen."}
	var kg := minf(float(lim["kg"]), heap.mass_kg)
	if a.params.has("kg"):
		kg = minf(kg, float(a.params["kg"]))
	if kg < float(ew.c("carry").get("min_load_kg", 0.05)) and kg < heap.mass_kg:
		return {"ok": false, "code": "too_little", "message": "Die Ladung wäre zu klein (%.2f kg)." % kg}
	if heap.temperature_k() > ToolUseSystem.safe_k(ctx):
		return {"ok": false, "code": "too_hot", "message": "Zu heiß zum Anfassen."}
	return {"ok": true, "code": "ok", "message": "", "kg": kg, "mode": str(lim["mode"]), "limit": float(lim["kg"])}


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if ctx.earthworks == null:
		return ActionResult.fail("unavailable", "Erdarbeiten sind in dieser Welt nicht eingerichtet.")
	var l := _load(a, ctx)
	if not l["ok"]:
		return ActionResult.fail(str(l["code"]), str(l["message"]))
	a.state["mode"] = str(l["mode"])
	return ActionResult.success()


func validate_step(a: GameAction, ctx: LifeContext) -> ActionResult:
	if a.state.get("taken", false):
		return ActionResult.success()
	var heap: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
	if heap == null or heap.shape != "heap":
		return ActionResult.fail("target_lost", "Der Haufen ist nicht mehr da.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var ew: EarthworksSystem = ctx.earthworks
	var mc := WorkMotion.mc(ctx)
	var work_s := float(ew.c("carry").get("take_s", 1.2))
	var ph := WorkMotion.phase_at(a.elapsed_s, 0.0, float(mc.get("prepare_s", 0.25)), work_s, float(mc.get("recover_s", 0.3)))
	var two := str(a.state.get("mode", "two")) == "two"
	if not a.state.has("grip"):
		var heap0: MaterialPiece = ctx.material_pieces[a.target_id]
		var dir := heap0.position - cr.position
		dir.y = 0.0
		var gp := cr.position + (dir.normalized() * minf(0.3, dir.length()) if dir.length() > 1e-6 else Vector3.ZERO) + Vector3(0, 0.12, 0)
		a.state["grip"] = [gp.x, gp.y, gp.z]
	var g: Array = a.state["grip"]
	WorkMotion.set_anim(a, "carry_two" if two else "grasp", str(ph["phase"]), float(ph["u"]), Vector3(float(g[0]), float(g[1]), float(g[2])), {"object": int(a.state.get("load", 0))})
	a.progress = clampf(a.elapsed_s / (work_s + float(mc.get("prepare_s", 0.25)) + float(mc.get("recover_s", 0.3))), 0.0, 1.0)
	if str(ph["phase"]) == "recover" and not a.state.get("taken", false):
		var l := _load(a, ctx)
		if not l["ok"]:
			return ActionResult.fail(str(l["code"]), str(l["message"]))
		var heap: MaterialPiece = ctx.material_pieces[a.target_id]
		var mid := heap.material_id
		var p := ew.take_load(heap, float(l["kg"]))
		if p == null:
			return ActionResult.fail("target_lost", "Vom Haufen ließ sich nichts nehmen.")
		if l.has("basket"):
			p.container_id = int(l["basket"])          # liegt im Korb, wird mit ihm getragen
			p.carrier_id = cr.id
			p.position = cr.position
		else:
			ToolUseSystem.hold(ctx, cr, p.id, str(l["mode"]))
		a.state["taken"] = true
		a.state["load"] = p.id
		a.consumed = {"load": p.id, "kg": p.mass_kg, "material_id": mid, "mode": cr.hold_mode, "heap": a.target_id}
	if not ph["done"]:
		return ActionResult.success()
	return ActionResult.success("%.2f kg %s aufgenommen%s." % [float(a.consumed.get("kg", 0.0)), str(a.consumed.get("material_id", "")), " (beide Hände)" if cr.hold_mode == "two" else ""], {"done": true})
