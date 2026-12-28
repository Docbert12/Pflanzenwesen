class_name GatherBehavior
extends RefCounted
## Alpha 1.10 (Plan B15): Ast abbrechen – Option für den einen Entscheider. Anlass ist ein Mangel („für eine Spitze fehlt ein Stab“, Kälte ohne
## Brennholz am Feuer) oder einmal am Tag Neugier. Nur wer keinen freien Holzstab in der Nähe kennt, geht zu einem Strauch, den er sieht.

static func options(cr: Creature, ctx: LifeContext, free: float, hungry: bool) -> Array:
	if hungry or free <= 0.0 or cr.tech.is_empty() or not NatureFinds.active(ctx) or cr.held_object_id != 0 or float(cr.caps.get("grasp", 0.0)) <= 0.0:
		return []
	var c := NatureFinds.cfg(ctx)
	var day := ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	if int(cr.tech.get("branch_day", -1)) == day:
		return []
	var r := float(c.get("search_radius_m", 12.0))
	for id in cr.tech.get("objects", {}):
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp != null and mp.material_id == "wood" and mp.shape == "rod" and mp.is_free() and ctx.distance_xz(cr.position, mp.position) <= r:
			return []
	var need := ProblemSolver.need(cr, "stab", ctx)
	var u := free * (float(c.get("need_weight", 0.5)) * need + float(c.get("curiosity_weight", 0.07)) * (0.3 + 0.7 * cr.personality.v("neugier")))
	if u <= 0.01:
		return []
	var pls := NatureFinds.woody_plants(ctx, cr.position, r, 1 + cr.unreachable.size()).filter(func(q): return not cr.unreachable.has(q.id))
	if pls.is_empty():
		return []
	return [{"id": "break_branch", "goal": "work", "u": u, "parts": {"stab_fehlt": free * float(c.get("need_weight", 0.5)) * need, "neugier": u - free * float(c.get("need_weight", 0.5)) * need}, "plant": (pls[0] as Plant).id}]


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var pl: Plant = ctx.ecology.plants.get(int(o["plant"]), null)
	if pl == null:
		return {"ok": false, "state": "", "reason": "der Strauch ist weg"}
	if ctx.distance_xz(cr.position, pl.position) > 1.1:
		cr.goal = {"type": "plant", "id": pl.id}
		var r := ctx.executor.request(cr.id, "move_to", 0, pl.position, {"arrive_radius_m": 0.9})
		return {"ok": (r["result"] as ActionResult).ok, "state": "geht", "reason": "geht zu einem Strauch, um einen Ast zu brechen"}
	var r2 := ctx.executor.request(cr.id, "fiber_work", 0, null, {"op": "branch", "plant": pl.id})
	var ok: bool = (r2["result"] as ActionResult).ok
	if ok:
		cr.tech["branch_day"] = ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	return {"ok": ok, "state": "bricht_ast", "reason": "bricht einen Ast ab" if ok else "Ast brechen geht nicht: %s" % (r2["result"] as ActionResult).message}
