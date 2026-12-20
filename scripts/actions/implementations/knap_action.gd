class_name KnapAction
extends ActionImpl
## Alpha 1.8: Steinbearbeitung durch Schlagen. Das Wesen hält einen Schlagstein (gehaltenes Stück) und schlägt auf ein
## Steinstück am Boden in Reichweite (Ziel). params: mode "strike" (Abschlag vom Kern: edge, depth_m) oder "retouch"
## (Retusche einer Kante: edge, face "A"/"B"; leichter Schlag), strikes (Anzahl, Standard 1).
## Schlagenergie aus dem Schwung (ToolUseSystem.swing): Abschlag mit dem vollen Schwung, Retusche mit retouch_frac davon.
## Jeder ausgeführte Schlag wirkt sofort (KnappingSystem); Abbruch behält den Zwischenstand.

func _n(a: GameAction) -> int:
	return clampi(int(a.params.get("strikes", 1)), 1, 20)


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	return 1.2 * _n(a) + 0.5


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if not ctx.material_pieces.has(a.target_id):
		return ActionResult.fail("target_lost", "Ziel #%d ist kein Materialstück." % a.target_id)
	if cr.held_object_id == 0 or not ctx.material_pieces.has(cr.held_object_id):
		return ActionResult.fail("no_hammer", "Kein Schlagstein in der Hand.")
	var t: MaterialPiece = ctx.material_pieces[a.target_id]
	if t.carrier_id != 0:
		return ActionResult.fail("held_by_other", "Ziel wird gehalten.")
	var r := TechActionUtil.check_reach(ctx, cr, a.target_id)
	if not r.ok:
		return r
	var sw := ToolUseSystem.swing(ctx, cr, cr.held_object_id)
	if not sw["ok"]:
		return ActionResult.fail(str(sw["code"]), str(sw["message"]))
	var ham: MaterialPiece = ctx.material_pieces[cr.held_object_id]
	if AbrasionSystem.hardness(ham) < AbrasionSystem.hardness(t) * float(ctx.tc("knapping").get("hammer_min_ratio", 0.7)):
		return ActionResult.fail("hammer_soft", "Der Schlagstein ist zu weich für dieses Stück.")
	return ActionResult.success()


func start(a: GameAction, ctx: LifeContext) -> ActionResult:
	return TechActionUtil.reserve_objects(ctx, a, [a.target_id])


func step(a: GameAction, ctx: LifeContext, dt: float) -> ActionResult:
	var done := int(a.params.get("_done", 0))
	a.progress = float(done) / float(_n(a))
	if a.elapsed_s < 1.2 * float(done + 1):
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var t: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
	if t == null:
		return ActionResult.fail("target_lost", "Das Stück ist nicht mehr da (zersprungen?).")
	var sw := ToolUseSystem.swing(ctx, cr, cr.held_object_id)
	var e := float(sw.get("energy_j", 0.0)) * float(a.params.get("force_frac", 1.0))
	var r: Dictionary
	if str(a.params.get("mode", "strike")) == "retouch":
		r = KnappingSystem.retouch(ctx, t, int(a.params.get("edge", 0)), str(a.params.get("face", "A")), e * float(ctx.tc("knapping").get("retouch_frac", 0.08)), cr.id)
	else:
		KnappingSystem.ensure_core(ctx, t)
		r = KnappingSystem.strike(ctx, t, int(a.params.get("edge", 0)), float(a.params.get("depth_m", 0.005)), e, cr.id)
	done += 1
	a.params["_done"] = done
	var results: Array = a.params.get("_results", [])
	results.append(str(r.get("result", "")))
	a.params["_results"] = results
	var flakes: Array = a.consumed.get("flakes", [])
	if int(r.get("flake_id", 0)) != 0:
		flakes.append(int(r["flake_id"]))
	var ham: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
	a.consumed = {"mode": str(a.params.get("mode", "strike")), "results": results, "flakes": flakes, "target": a.target_id,
		"hammer_material": ham.material_id if ham != null else "", "target_material": t.material_id if ctx.material_pieces.has(a.target_id) else "", "last_message": str(r.get("message", ""))}
	if done >= _n(a) or not ctx.material_pieces.has(a.target_id):
		return ActionResult.success(str(r.get("message", "")), {"done": true, "results": results, "last": r})
	return ActionResult.success(str(r.get("message", "")))


func cleanup(a: GameAction, ctx: LifeContext) -> void:
	TechActionUtil.release_objects(ctx, a)


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 8.0
