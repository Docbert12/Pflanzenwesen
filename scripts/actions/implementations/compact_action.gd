class_name CompactAction
extends ActionImpl
## Verbauen und Verdichten (Alpha 1.4): aus dem Schüttgut eines Haufens eine feste Geländezelle stampfen.
## Parameter: {"cell": [x, y, z]}; Ziel = Haufen (target_id). target_pos = Mitte der Zelle.
## Jeder Schlag bucht Stampfarbeit auf die Zelle (EarthworksSystem.apply_build) – mit der Hand oder dem gehaltenen
## Werkzeug. Ist die Arbeit voll, entsteht die Zelle und der Haufen wird um die Masse EINER Zelle leichter:
## das lose Volumen schrumpft auf das Zellvolumen, die Masse bleibt.

func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var sw := ToolUseSystem.swing(ctx, ctx.creature(a.actor_id), ctx.creature(a.actor_id).held_object_id)
	return float(ctx.earthworks.c("build").get("max_strikes_per_action", 40)) * float(sw.get("duration_s", 1.0)) + 1.0


func _check(a: GameAction, ctx: LifeContext) -> Dictionary:
	var cr := ctx.creature(a.actor_id)
	var ew: EarthworksSystem = ctx.earthworks
	var cell := DigAction.cell_of(a)
	var chk := ew.check_build_cell(cell)
	if not chk["ok"]:
		return chk
	var rr := ew.check_reach(cr, cell)
	if not rr["ok"]:
		return rr
	var heap: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
	if heap == null or heap.shape != "heap":
		return {"ok": false, "code": "target_lost", "message": "Hier liegt kein Haufen zum Verbauen."}
	if ew.heap_distance(cr, heap) > float(ew.c("build").get("heap_reach_m", 1.0)):
		return {"ok": false, "code": "out_of_reach", "message": "Der Haufen liegt zu weit weg (%.1f m bis zum Rand)." % ew.heap_distance(cr, heap)}
	var t := ew.mats.type_of_material(heap.material_id)
	if t == 0:
		return {"ok": false, "code": "not_ground", "message": "Aus %s entsteht kein Gelände." % heap.material().display_name}
	var need := ew.mats.cell_mass_kg(t, ew.cell_m())
	if heap.mass_kg + 1e-9 < need:
		return {"ok": false, "code": "not_enough", "message": "Das Material reicht nicht: der Haufen hat %.1f kg, eine Zelle %s braucht %.1f kg." % [heap.mass_kg, ctx.terrain.type_name(t), need]}
	return {"ok": true, "code": "ok", "message": "", "type": t}


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if ctx.earthworks == null:
		return ActionResult.fail("unavailable", "Erdarbeiten sind in dieser Welt nicht eingerichtet.")
	var c := _check(a, ctx)
	if not c["ok"]:
		return ActionResult.fail(str(c["code"]), str(c["message"]))
	if cr.held_object_id != 0 and cr.hold_mode == "two":
		return ActionResult.fail("hands_full", "Trägt #%d mit beiden Händen – erst ablegen." % cr.held_object_id)
	if cr.carried_item_id != 0 and cr.held_object_id == 0 and ToolUseSystem.free_hands(cr) <= 0:
		return ActionResult.fail("hands_full", "Keine freie Hand zum Stampfen.")
	var sw := ToolUseSystem.swing(ctx, cr, cr.held_object_id)
	if not sw["ok"]:
		return ActionResult.fail(str(sw["code"]), str(sw["message"]))
	return ActionResult.success()


func start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var sw := ToolUseSystem.swing(ctx, cr, cr.held_object_id)
	a.state["swing_s"] = float(sw["duration_s"])
	a.state["energy_j"] = float(sw["energy_j"])
	a.state["power_w"] = float(sw["power_w"])
	a.state["next_strike_at"] = float(sw["duration_s"])
	a.state["strikes"] = 0
	a.state["tool"] = cr.held_object_id
	a.state["side"] = cr.caps.get("grasp_side", "r")
	return ActionResult.success()


func validate_step(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if cr.held_object_id != int(a.state.get("tool", 0)):
		return ActionResult.fail("tool_changed", "Das Werkzeug hat gewechselt.")
	var rr: Dictionary = ctx.earthworks.check_reach(cr, DigAction.cell_of(a))
	if not rr["ok"]:
		return ActionResult.fail(str(rr["code"]), str(rr["message"]))
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var ew: EarthworksSystem = ctx.earthworks
	var cell := DigAction.cell_of(a)
	var swing_s := float(a.state["swing_s"])
	var next := float(a.state["next_strike_at"])
	var u := clampf(1.0 - (next - a.elapsed_s) / maxf(swing_s, 1e-6), 0.0, 1.0)
	WorkMotion.set_anim(a, "compact", "work", u, ctx.terrain.cell_center(cell), {"contacts": int(a.state["strikes"]), "side": a.state.get("side", "r")})
	a.progress = ew.build_progress(cell)
	if a.elapsed_s < next:
		return ActionResult.success()
	var joule := float(a.state["energy_j"])
	var r := ew.apply_build(cell, a.target_id, joule, a.actor_id)
	a.state["strikes"] = int(a.state["strikes"]) + 1
	a.state["next_strike_at"] = next + swing_s
	a.consumed["strikes"] = int(a.state["strikes"])
	if not r["ok"]:
		return ActionResult.fail(str(r["code"]), str(r["message"]))
	a.consumed["work_j"] = float(a.consumed.get("work_j", 0.0)) + joule
	if r.get("done", false):
		a.progress = 1.0
		a.consumed["placed"] = 1
		a.consumed["kg"] = float(r["kg"])
		a.consumed["material_id"] = str(r["material_id"])
		return ActionResult.success("%s verbaut: %.1f kg aus dem Haufen (noch %.1f kg)." % [ctx.terrain.type_name(int(r["type"])), float(r["kg"]), float(r["heap_left_kg"])], {"done": true})
	if int(a.state["strikes"]) >= int(ew.c("build").get("max_strikes_per_action", 40)):
		return ActionResult.success("Weiter gestampft (%.0f %% der Zelle)." % (100.0 * float(r["progress"])), {"done": true})
	return ActionResult.success()


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	return float(a.state.get("power_w", 0.0))
