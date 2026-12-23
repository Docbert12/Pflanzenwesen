class_name PlacePropAction
extends ActionImpl
## Holzstütze setzen (Alpha 1.4, AP5): den gehaltenen Holzstab unter eine Decke stellen.
## Parameter: {"cell": [x, y, z]} = die Bodenzelle, auf der die Stütze steht. Der Stab muss bis zur Decke reichen.
## Eine Stütze trägt die Deckenzelle über sich wie fester Boden (StabilitySystem) – solange sie stehen bleibt.

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.tc("motion").get("put_down_s", 0.7)) + float(ctx.tc("motion").get("prepare_s", 0.25)) + float(ctx.tc("motion").get("recover_s", 0.3)) + 0.5


func _check(a: GameAction, ctx: LifeContext) -> Dictionary:
	var cr := ctx.creature(a.actor_id)
	var ew: EarthworksSystem = ctx.earthworks
	var cell := DigAction.cell_of(a)
	var chk: Dictionary = ew.stability.check_prop_cell(cell)
	if not chk["ok"]:
		return chk
	var rr := ew.check_reach(cr, cell)
	if not rr["ok"]:
		return rr
	var p: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null) if cr.held_object_id != 0 else null
	if p == null:
		return {"ok": false, "code": "nothing_held", "message": "Hält keinen Stab."}
	return ew.stability.check_prop_piece(p, int(chk["gap"]))


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if ctx.earthworks == null:
		return ActionResult.fail("unavailable", "Erdarbeiten sind in dieser Welt nicht eingerichtet.")
	var c := _check(a, ctx)
	if not c["ok"]:
		return ActionResult.fail(str(c["code"]), str(c["message"]))
	a.target_id = ctx.creature(a.actor_id).held_object_id
	return ActionResult.success()


func validate_step(a: GameAction, ctx: LifeContext) -> ActionResult:
	if a.state.get("placed", false):
		return ActionResult.success()
	if ctx.creature(a.actor_id).held_object_id != a.target_id:
		return ActionResult.fail("target_lost", "Der Stab ist nicht mehr in der Hand.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var ew: EarthworksSystem = ctx.earthworks
	var cell := DigAction.cell_of(a)
	var mc := WorkMotion.mc(ctx)
	var work_s := float(mc.get("put_down_s", 0.7))
	var ph := WorkMotion.phase_at(a.elapsed_s, 0.0, float(mc.get("prepare_s", 0.25)), work_s, float(mc.get("recover_s", 0.3)))
	var pos := ctx.terrain.cell_center(cell)
	WorkMotion.set_anim(a, "put_down", str(ph["phase"]), float(ph["u"]), pos, {"object": a.target_id})
	a.progress = clampf(a.elapsed_s / (work_s + float(mc.get("prepare_s", 0.25)) + float(mc.get("recover_s", 0.3))), 0.0, 1.0)
	if str(ph["phase"]) == "recover" and not a.state.get("placed", false):
		var c := _check(a, ctx)
		if not c["ok"]:
			return ActionResult.fail(str(c["code"]), str(c["message"]))
		var p: MaterialPiece = ctx.material_pieces[a.target_id]
		ToolUseSystem.release_at(ctx, cr, pos, "als Stütze gesetzt")
		var r: Dictionary = ew.stability.add_prop(p, cell)
		if not r["ok"]:
			return ActionResult.fail(str(r["code"]), str(r["message"]))
		a.state["placed"] = true
		a.consumed = {"prop": p.id, "gap_cells": int(r["gap"])}
		ctx.publish({"type": "prop_set", "actor": cr.id, "target": p.id, "position": pos, "consequences": {"gap_cells": int(r["gap"])}, "visibility_m": 6.0})
	if not ph["done"]:
		return ActionResult.success()
	return ActionResult.success("Stütze gesetzt (#%d, %d Blöcke hoch)." % [int(a.consumed.get("prop", 0)), int(a.consumed.get("gap_cells", 0))], {"done": true})
