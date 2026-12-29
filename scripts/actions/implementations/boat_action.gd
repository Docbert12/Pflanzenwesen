class_name BoatAction
extends ActionImpl
## Alpha 1.17: Boote bauen, ausrüsten, beladen, besteigen und fahren. Typ = Vorgang; alle Wirkungen entstehen in ctx.boats.
##   build_raft    target erster Stamm; params logs [IDs], cords [IDs]
##   hollow_log    target Stamm; Schneide in der Hand
##   launch_boat   target Boot (liegt an Land, höchstens 3 m vom Wasser)
##   board_boat    target Boot · leave_boat (kein Ziel) · stow_cargo target Boot (Gehaltenes verladen)
##   unload_cargo  target Boot; params object (an Land oder ins seichte Wasser legen)
##   sail_boat     target Boot; params pos [x, z] – fährt, bis das Boot dort ist; wer an Bord ist, paddelt mit
##   set_out       target Boot; params to (Insel), why – vom Kartenrand aus aufbrechen (Archipelago.depart, nur in einer Inselwelt)
##   rig_sail      target Boot; params mast, cloth, cord · fit_keel target Boot; params board, cord

func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var c: Dictionary = ctx.boats.cfg if ctx.boats != null else {}
	match a.type:
		"build_raft":
			return float(c.get("hull", {}).get("lash_s_per_log", 14.0)) * float((a.params.get("logs", []) as Array).size())
		"rig_sail":
			return float(c.get("sail", {}).get("rig_s", 40.0))
		"fit_keel":
			return 30.0
		"launch_boat":
			return 6.0
		"sail_boat":
			return 120.0
		"hollow_log":
			return float(c.get("hollow", {}).get("spell_s", 120.0))
	return 1.5


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var bs: BoatSystem = ctx.boats
	if bs == null:
		return ActionResult.fail("no_module", "Boote gibt es hier nicht.")
	match a.type:
		"build_raft":
			for id in (a.params.get("logs", []) as Array) + (a.params.get("cords", []) as Array):
				var p = ctx.position_of(int(id))
				if p == null or ctx.distance_xz(cr.position, p) > 2.6:
					return ActionResult.fail("out_of_reach", "#%d liegt zu weit weg." % int(id))
		"board_boat":
			var r := bs.can_board(cr, a.target_id)
			if not r["ok"]:
				return ActionResult.fail("cannot_board", str(r["message"]))
		"leave_boat":
			if bs.boat_of(cr) == 0:
				return ActionResult.fail("not_aboard", "Ist nicht an Bord.")
		"sail_boat":
			if bs.boat_of(cr) != a.target_id or a.target_id == 0:
				return ActionResult.fail("not_aboard", "Ist nicht an Bord.")
			var pp: Array = a.params.get("pos", [])
			if pp.size() != 2:
				return ActionResult.fail("no_target", "Kein Fahrtziel.")
		"set_out":
			if bs.boat_of(cr) != a.target_id or a.target_id == 0 or ctx.archipelago == null or not ctx.archipelago.on():
				return ActionResult.fail("not_aboard", "Ist nicht an Bord oder die Karte gehört zu keiner Inselwelt.")
			if not ctx.archipelago.at_edge(bs.pos3(bs.boats[a.target_id])):
				return ActionResult.fail("not_at_sea", "Das Boot ist noch nicht auf offener See.")
		"stow_cargo":
			if cr.held_object_id == 0 and cr.carried_item_id == 0:
				return ActionResult.fail("nothing_held", "Nichts zum Verladen in der Hand.")
		_:
			var p2 = ctx.position_of(a.target_id)
			if p2 == null or ctx.distance_xz(cr.position, p2) > 2.6:
				return ActionResult.fail("out_of_reach", "Zu weit weg.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var bs: BoatSystem = ctx.boats
	match a.type:
		"sail_boat":
			return _sail(a, ctx, cr, bs, dt)
		"hollow_log":
			var h := bs.hollow_step(cr, a.target_id, dt)
			if not h["ok"]:
				return ActionResult.fail("failed", str(h["message"]))
			a.progress = float(h["progress"])
			if h["done"]:
				return ActionResult.success(str(h["message"]), {"done": true})
			# in Abschnitten: danach entscheidet das Wesen neu (Hunger, Nacht, anderes); der Stamm bleibt, wie er ist
			return ActionResult.success("Stamm zu %.0f %% ausgehöhlt" % (a.progress * 100.0), {"done": true}) if a.elapsed_s >= float(bs.cfg.get("hollow", {}).get("spell_s", 120.0)) else ActionResult.success()
	var need := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / need, 0.0, 1.0)
	if a.elapsed_s < need:
		return ActionResult.success()
	var r: Dictionary = {"ok": false, "message": "unbekannter Vorgang"}
	match a.type:
		"build_raft":
			r = bs.build_raft(cr, a.params.get("logs", []), a.params.get("cords", []))
		"launch_boat":
			r = bs.launch(cr, a.target_id)
		"board_boat":
			r = bs.board(cr, a.target_id)
		"leave_boat":
			r = bs.leave(cr)
		"set_out":
			r = ctx.archipelago.depart(a.target_id, int(a.params.get("to", 0)), str(a.params.get("why", "erkunden")))
			if r["ok"]:
				r = {"ok": true, "id": a.target_id, "message": str(r["message"])}
		"stow_cargo":
			r = bs.stow(cr, a.target_id)
		"unload_cargo":
			r = {"ok": bs.unload(a.target_id, int(a.params.get("object", 0)), cr.position + Vector3(0.3, 0, 0)), "message": "ausgeladen"}
		"rig_sail":
			r = bs.rig(cr, a.target_id, int(a.params.get("mast", 0)), int(a.params.get("cloth", 0)), int(a.params.get("cord", 0)))
		"fit_keel":
			r = bs.fit_keel(cr, a.target_id, int(a.params.get("board", 0)), int(a.params.get("cord", 0)))
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"op": a.type, "boat": int(r.get("id", a.target_id))}
	return ActionResult.success(str(r.get("message", "")), {"done": true})


func _sail(a: GameAction, ctx: LifeContext, cr: Creature, bs: BoatSystem, dt: float) -> ActionResult:
	var id := bs.boat_of(cr)
	if id == 0 or not bs.boats.has(id):
		return ActionResult.fail("not_aboard", "Ist nicht mehr an Bord.")
	var b: Dictionary = bs.boats[id]
	if not a.state.has("len"):
		var t: Array = a.params["pos"]
		var r := bs.find_path(id, Vector3(float(t[0]), 0, float(t[1])))
		if not r["ok"]:
			return ActionResult.fail("no_way", str(r["message"]))
		b["path"] = r["path"]
		b["i"] = 0
		a.state["len"] = maxf(0.1, float(r["length_m"]))
		a.state["went"] = 0.0
		a.state["still"] = 0.0
		bs.stats["trips"] = int(bs.stats["trips"]) + 1
	var s := bs.sail_step(id, dt)
	if not s["ok"]:
		return ActionResult.fail("failed", str(s["message"]))
	a.state["went"] = float(a.state["went"]) + float(s["moved_m"])
	a.progress = clampf(float(a.state["went"]) / float(a.state["len"]), 0.0, 1.0)
	if s["arrived"]:
		if float(a.state["went"]) >= 3.0:          # Chronik „Paddel“: mit etwas Flachem in der Hand gefahren, nicht mit einem geschenkten Boot
			var blade := bs.blade_in_hand(cr)
			ctx.publish({"type": "boat_landed", "actor": cr.id, "target": id, "position": cr.position,
				"consequences": {"m": snappedf(float(a.state["went"]), 0.1), "paddle": blade, "gift": bs.gifted(id) or bs.gifted(blade)}, "visibility_m": 8.0})
		return ActionResult.success("angekommen (%.0f m)" % float(a.state["went"]), {"done": true})
	a.state["still"] = float(a.state["still"]) + dt if float(s["moved_m"]) < 0.001 * dt else 0.0
	if float(a.state["still"]) > 30.0:
		return ActionResult.fail("no_drive", "Das Boot kommt nicht voran (kein Wind, kein Paddel).")
	return ActionResult.success()


func on_cancel(a: GameAction, ctx: LifeContext) -> void:
	if a.type == "sail_boat" and ctx.boats != null:
		var cr := ctx.creature(a.actor_id)
		var id: int = ctx.boats.boat_of(cr) if cr != null else 0
		if ctx.boats.boats.has(id):
			ctx.boats.boats[id]["path"] = []
			ctx.boats.boats[id]["i"] = 0


func power_w(a: GameAction, ctx: LifeContext) -> float:
	match a.type:
		"sail_boat":
			var cr := ctx.creature(a.actor_id)
			return float(ctx.boats.cfg.get("paddle", {}).get("w_per_kg", 1.8)) * cr.mass_kg if cr != null and ctx.boats != null else 0.0
		"hollow_log":
			return 35.0
		"build_raft", "launch_boat":
			return 25.0
	return 8.0
