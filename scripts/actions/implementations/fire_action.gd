class_name FireAction
extends ActionImpl
## Alpha 1.10 (Plan 1.10, FireSystem): Feuer machen und nutzen. params.op:
##   "drill"  – Feuerbohrer: Holzstab in der Hand (Spindel), Brett (params.board, Holz) und Zunder (target, Pflanzenfaser) in
##              Reichweite; mit einem Bogen in der Hand Bogenbohrer. Jeder Takt erwärmt das Bohrmehl mit der Reibleistung;
##              Glut → der Zunder brennt. Die Arbeit kommt aus dem Stoffwechsel (Leistung der Handlung). Abbruch nach drill.max_s.
##   "strike" – Schlagfeuer: Feuerstein in der Hand, Pyrit (params.pyrite) und Zunder (target) in Reichweite; ein Schlag je Sekunde.
##   "light"  – den gehaltenen brennbaren Gegenstand an einem brennenden Stück (target) anzünden (Fackel, Glut tragen).
##   "feed"   – den gehaltenen Brennstoff ins Feuer legen (target = brennendes Stück).

func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	match str(a.params.get("op", "")):
		"drill":
			return float(ctx.fire.cfg.get("drill", {}).get("max_s", 240.0))
		"strike":
			return float(a.params.get("strikes", 20))
		"light":
			return 3.0
		"feed":
			return 2.0
	return 2.0


func _near(cr: Creature, ctx: LifeContext, id: int, r: float = 1.3) -> bool:
	var p = ctx.position_of(id)
	return p != null and (ConstructionSystem.carrier_of(ctx, id) == cr.id or ctx.distance_xz(cr.position, p) <= r)


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if ctx.fire == null:
		return ActionResult.fail("no_fire_system", "Kein Feuer-Modul.")
	var cr := ctx.creature(a.actor_id)
	var held: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
	match str(a.params.get("op", "")):
		"drill":
			var tinder: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			if tinder == null or tinder.material_id != "plant_fiber" or not _near(cr, ctx, a.target_id):
				return ActionResult.fail("no_tinder", "Kein Zunder (Pflanzenfaser) in Reichweite.")
			var board: MaterialPiece = ctx.material_pieces.get(int(a.params.get("board", 0)), null)
			if board == null or board.material_id != "wood" or not _near(cr, ctx, board.id):
				return ActionResult.fail("no_board", "Kein Holzbrett in Reichweite.")
			var spindle_ok := held != null and held.material_id == "wood" and held.shape == "rod"
			var bow_ok := not BowSystem.info(ctx, cr.held_object_id).is_empty() and ctx.material_pieces.has(int(a.params.get("spindle", 0)))
			if not spindle_ok and not bow_ok:
				return ActionResult.fail("no_spindle", "Kein Holzstab (Spindel) oder Bogen mit Spindel.")
		"strike":
			if held == null or held.material_id != "flint":
				return ActionResult.fail("no_flint", "Kein Feuerstein in der Hand.")
			if not _near(cr, ctx, int(a.params.get("pyrite", 0))) or not _near(cr, ctx, a.target_id):
				return ActionResult.fail("out_of_reach", "Pyrit oder Zunder nicht in Reichweite.")
		"light":
			if held == null and WaxCraft.candle_wax(ctx, cr.held_object_id) != null:
				held = WaxCraft.candle_wax(ctx, cr.held_object_id)     # Alpha 1.11 (D19): Kerze – der Docht fängt Feuer
			if held == null or FireSystem.fuel(held).is_empty():
				return ActionResult.fail("not_fuel", "Nichts Brennbares in der Hand.")
			if not ctx.fire.is_burning(a.target_id) or not _near(cr, ctx, a.target_id, 1.0):
				return ActionResult.fail("no_fire", "Kein brennendes Stück in Reichweite.")
		"feed":
			if held == null or FireSystem.fuel(held).is_empty():
				return ActionResult.fail("not_fuel", "Kein Brennstoff in der Hand.")
			if not ctx.fire.is_burning(a.target_id) or not _near(cr, ctx, a.target_id, 1.2):
				return ActionResult.fail("no_fire", "Kein Feuer in Reichweite.")
		_:
			return ActionResult.fail("bad_op", "Unbekannt.")
	return ActionResult.success()


func start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if str(a.params.get("op", "")) == "drill":
		var air := 288.15
		if ctx.climate != null:
			air = ctx.climate.air_c(ctx.creature(a.actor_id).position) + 273.15
		a.state["nest"] = {"air_k": air, "temp_k": air, "work_j": 0.0}
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var fs: FireSystem = ctx.fire
	match str(a.params.get("op", "")):
		"drill":
			var bow := not BowSystem.info(ctx, cr.held_object_id).is_empty()
			var pw := fs.friction_power(cr, bow)
			a.state["power_w"] = pw
			var r := fs.drill_step(a.state["nest"], pw, dt)
			a.progress = clampf(a.elapsed_s / estimate_s(a, ctx), 0.0, 1.0)
			if r["ember"]:
				var tinder: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
				var lit := tinder != null and fs.ember_to_tinder(tinder, cr.id)
				a.consumed = {"op": "drill", "lit": lit, "temp_k": float(r["temp_k"]), "work_j": float(a.state["nest"]["work_j"]), "power_w": pw, "bow": bow, "tinder": a.target_id}
				return ActionResult.success("Glut nach %.0f s (%.0f J Arbeit) – Zunder brennt" % [a.elapsed_s, float(a.state["nest"]["work_j"])], {"done": true}) if lit else ActionResult.fail("failed", "Glut, aber der Zunder fängt nicht")
			if a.elapsed_s >= estimate_s(a, ctx) - dt:
				a.consumed = {"op": "drill", "lit": false, "temp_k": float(r["temp_k"]), "work_j": float(a.state["nest"]["work_j"]), "power_w": pw, "bow": bow}
				return ActionResult.fail("no_ember", "Keine Glut: Bohrmehl nur %.0f °C (Reibleistung %.1f W reicht nicht)" % [float(r["temp_k"]) - 273.15, pw])
			return ActionResult.success()
		"strike":
			var n := int(a.state.get("n", 0))
			if a.elapsed_s >= float(n + 1):
				a.state["n"] = n + 1
				var r2 := fs.strike_spark(ctx.material_pieces.get(cr.held_object_id, null), ctx.material_pieces.get(int(a.params["pyrite"]), null), ctx.material_pieces.get(a.target_id, null), ctx.rng_streams.stream("fire"), cr.id)
				if bool(r2.get("lit", false)):
					a.consumed = {"op": "strike", "lit": true, "strikes": n + 1, "tinder": a.target_id}
					return ActionResult.success("Funke entzündet den Zunder nach %d Schlägen" % (n + 1), {"done": true})
				if not bool(r2.get("spark", false)):
					a.consumed = {"op": "strike", "lit": false, "strikes": n + 1}
					return ActionResult.fail("no_spark", str(r2.get("message", "")))
			a.progress = clampf(a.elapsed_s / estimate_s(a, ctx), 0.0, 1.0)
			if a.elapsed_s >= estimate_s(a, ctx):
				a.consumed = {"op": "strike", "lit": false, "strikes": int(a.state.get("n", 0))}
				return ActionResult.fail("not_lit", "Der Zunder fing nicht Feuer.")
			return ActionResult.success()
		"light":
			if a.elapsed_s < 3.0:
				return ActionResult.success()
			var held: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			var cw := WaxCraft.candle_wax(ctx, cr.held_object_id) if held == null else null
			var ok := (held != null and fs.ignite_piece(held, "am Feuer #%d entzündet" % a.target_id, cr.id)) \
				or (cw != null and fs.ignite_candle(cw, "Kerze am Feuer #%d entzündet" % a.target_id, cr.id))
			a.consumed = {"op": "light", "lit": ok, "piece": cr.held_object_id}
			return ActionResult.success("Fackel brennt", {"done": true}) if ok else ActionResult.fail("failed", "fängt nicht Feuer")
		"feed":
			if a.elapsed_s < 2.0:
				return ActionResult.success()
			var fp = ctx.position_of(a.target_id)
			var pid := cr.held_object_id
			ToolUseSystem.release_at(ctx, cr, fp + Vector3(0.05, 0, 0.05), "ins Feuer gelegt")
			a.consumed = {"op": "feed", "piece": pid}
			ctx.publish({"type": "fire_fed", "actor": cr.id, "target": a.target_id, "position": fp, "consequences": {"piece": pid}, "visibility_m": 6.0})
			return ActionResult.success("Brennstoff nachgelegt", {"done": true})
	return ActionResult.fail("bad_op", "Unbekannt.")


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	return float(a.state.get("power_w", 3.0)) / 0.25 if str(a.params.get("op", "")) == "drill" else 4.0
