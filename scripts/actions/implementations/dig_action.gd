class_name DigAction
extends ActionImpl
## Graben und Brechen (Alpha 1.4): eine Geländezelle mit der Hand oder dem gehaltenen Werkzeug abbauen.
## Parameter: {"cell": [x, y, z]}; target_pos = Mitte der Zelle.
## Jeder Schlag bucht Arbeit auf die Zelle (EarthworksSystem.apply_work): Schlagenergie des Schwungmodells
## (ToolUseSystem.swing – Hand, Stab, Hammer) × Wirkungsgrad (Härte von Werkzeug und Material). Ist die Arbeit
## der Zelle voll, wird sie abgebaut und ihr Material liegt als Haufen beim Wesen. Arbeiten mehrere Wesen an
## derselben Zelle, endet die Handlung der anderen mit „schon abgebaut“ – ohne zweite Menge.
## Bricht die Handlung ab, bleibt die geleistete Arbeit an der Zelle stehen (und verfällt langsam).

static func cell_of(a: GameAction) -> Vector3i:
	var c = a.params.get("cell", null)
	if typeof(c) == TYPE_ARRAY and c.size() == 3:
		return Vector3i(int(c[0]), int(c[1]), int(c[2]))
	return Vector3i(-1, -1, -1)


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var sw := ToolUseSystem.swing(ctx, ctx.creature(a.actor_id), ctx.creature(a.actor_id).held_object_id)
	return float(ctx.earthworks.c("dig").get("max_strikes_per_action", 40)) * float(sw.get("duration_s", 1.0)) + 1.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var ew: EarthworksSystem = ctx.earthworks
	if ew == null:
		return ActionResult.fail("unavailable", "Erdarbeiten sind in dieser Welt nicht eingerichtet.")
	var cell := cell_of(a)
	var chk := ew.check_cell(cell)
	if not chk["ok"]:
		return ActionResult.fail(str(chk["code"]), str(chk["message"]))
	var rr := ew.check_reach(cr, cell)
	if not rr["ok"]:
		return ActionResult.fail(str(rr["code"]), str(rr["message"]))
	if cr.carried_item_id != 0 and cr.held_object_id == 0 and ToolUseSystem.free_hands(cr) <= 0:
		return ActionResult.fail("hands_full", "Keine freie Hand zum Graben.")
	if cr.held_object_id != 0 and cr.hold_mode == "two":
		return ActionResult.fail("hands_full", "Trägt #%d mit beiden Händen – erst ablegen." % cr.held_object_id)
	var sw := ToolUseSystem.swing(ctx, cr, cr.held_object_id)
	if not sw["ok"]:
		return ActionResult.fail(str(sw["code"]), str(sw["message"]))
	var te := ew.tool_efficiency(sw, int(chk["type"]))
	if float(te["eff"]) <= 0.0:
		return ActionResult.fail(str(te["code"]), str(te["message"]))
	return ActionResult.success()


func start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var ew: EarthworksSystem = ctx.earthworks
	var cell := cell_of(a)
	var sw := ToolUseSystem.swing(ctx, cr, cr.held_object_id)
	var t := ctx.terrain.type_at(cell)
	var te := ew.tool_efficiency(sw, t)
	a.state["cell"] = [cell.x, cell.y, cell.z]
	a.state["type"] = t
	a.state["swing_s"] = float(sw["duration_s"])
	a.state["energy_j"] = float(sw["energy_j"])
	a.state["eff"] = float(te["eff"])
	a.state["power_w"] = float(sw["power_w"])
	a.state["head_piece"] = int(sw.get("head_piece", 0))
	a.state["next_strike_at"] = float(sw["duration_s"])
	a.state["strikes"] = 0
	a.state["work_j"] = 0.0
	a.state["tool"] = cr.held_object_id
	a.state["side"] = cr.caps.get("grasp_side", "r")
	return ActionResult.success()


func validate_step(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if cr.held_object_id != int(a.state.get("tool", 0)):
		return ActionResult.fail("tool_changed", "Das Werkzeug hat gewechselt.")
	var rr: Dictionary = ctx.earthworks.check_reach(cr, cell_of(a))
	if not rr["ok"]:
		return ActionResult.fail(str(rr["code"]), str(rr["message"]))
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var ew: EarthworksSystem = ctx.earthworks
	var cell := cell_of(a)
	var swing_s := float(a.state["swing_s"])
	var next := float(a.state["next_strike_at"])
	var u := clampf(1.0 - (next - a.elapsed_s) / maxf(swing_s, 1e-6), 0.0, 1.0)
	WorkMotion.set_anim(a, "dig", "work", u, ctx.terrain.cell_center(cell), {"contacts": int(a.state["strikes"]), "side": a.state.get("side", "r")})
	a.progress = ew.progress(cell)
	if a.elapsed_s < next:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var joule := float(a.state["energy_j"]) * float(a.state["eff"])
	var r := ew.apply_work(cell, joule, a.actor_id, cr.position)
	a.state["strikes"] = int(a.state["strikes"]) + 1
	a.state["next_strike_at"] = next + swing_s
	a.consumed["strikes"] = int(a.state["strikes"])
	if r.get("gone", false):
		a.consumed["gone"] = 1
		return ActionResult.success("Die Zelle wurde schon abgebaut.", {"done": true, "dug": false, "gone": true})
	if not r["ok"]:
		return ActionResult.fail(str(r["code"]), str(r["message"]))
	a.state["work_j"] = float(a.state["work_j"]) + joule
	a.consumed["work_j"] = float(a.state["work_j"])
	_wear_tool(a, ctx, joule)
	if r.get("done", false):
		a.progress = 1.0
		a.consumed["dug"] = 1
		a.consumed["kg"] = float(r["kg"])
		a.consumed["material_id"] = str(r["material_id"])
		a.consumed["heap_id"] = int(r["heap_id"])
		a.consumed["find"] = str(r["find"])
		a.consumed["find_id"] = int(r["find_id"])
		if str(r["material_id"]) == "ore_rock" and ctx.nav.under_roof(ctx.nav.world_to_col(cr.position), cr.position.y):   # Alpha 1.15: Bergbau unter Tage
			ctx.publish({"type": "ore_mined", "actor": cr.id, "target": int(r["find_id"]), "position": cr.position,
				"consequences": {"kg": snappedf(float(r["kg"]), 0.1), "find": str(r["find"])}, "visibility_m": 6.0})
		return ActionResult.success("%s abgebaut: %.1f kg Schüttgut%s." % [ctx.terrain.type_name(int(a.state["type"])), float(r["heap_kg"]),
			(", Fund: %s" % str(GeologyModel.find_kinds().get(str(r["find"]), {}).get("name", r["find"]))) if str(r["find"]) != "" else ""],
			{"done": true, "dug": true, "heap_id": int(r["heap_id"]), "kg": float(r["kg"]), "find": str(r["find"]), "find_id": int(r["find_id"]), "material_id": str(r["material_id"])})
	if int(a.state["strikes"]) >= int(ew.c("dig").get("max_strikes_per_action", 40)):
		return ActionResult.success("Weiter gegraben (%.0f %% der Zelle)." % (100.0 * float(r["progress"])), {"done": true, "dug": false, "progress": float(r["progress"])})
	return ActionResult.success()


## Verschleiß am Arbeitskopf: wächst mit der Arbeit und mit der Härte des Materials gegenüber dem Werkzeug.
func _wear_tool(a: GameAction, ctx: LifeContext, joule: float) -> void:
	var hid := int(a.state.get("head_piece", 0))
	if hid == 0 or not ctx.material_pieces.has(hid):
		return
	var head: MaterialPiece = ctx.material_pieces[hid]
	var mat := ctx.sim.materials.get_material(ctx.earthworks.mats.material_id(int(a.state["type"])))
	if mat == null:
		return
	var ratio := clampf(mat.w("hardness", 1.0) / maxf(head.material().w("hardness", 1.0), 1e-6), 0.0, 1.0)
	head.wear = clampf(head.wear + float(ctx.earthworks.c("dig").get("tool_wear_per_j", 0.00005)) * joule * ratio, 0.0, 1.0)


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	return float(a.state.get("power_w", 0.0))
