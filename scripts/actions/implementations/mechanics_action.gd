class_name MechanicsAction
extends ActionImpl
## Alpha 1.18: Räder, Karren und Rampen. Typ = Vorgang; alle Wirkungen entstehen in ctx.mechanics (MechanicsSystem).
##   slice_log     target Stamm; hackende Schneide in der Hand – eine Scheibe vom Ende (in Abschnitten, der Fortschritt bleibt im Stamm)
##   bore_wheel    target Scheibe; Schneide oder Spitze in der Hand; params d_m (Durchmesser der Achse + Spiel)
##   build_cart    target erstes Rad; params wheels, axles, poles, cords, deck [IDs]
##   hitch_cart    target Karren; params animal (Tier mit Geschirr) oder das Wesen selbst · unhitch_cart target Karren
##   push_cart     target Karren – mit anpacken, bis er steht oder ausgespannt wird
##   load_cart     target Karren; Gehaltenes, Getragenes oder params object · unload_cart target Karren; params object (0 = alles),
##                 storage (Lager in 3,5 m Umkreis: jedes Stück auf einen freien Platz, kostet Zeit je Stück)
##   grease_cart   target Karren; Fett oder Wachs in der Hand
##   place_ramp    target erster Stab; params pieces [IDs], low [x, z], high [x, z]
##   load_lift     target Hebewerk (Bauwerk): Gehaltenes oder params object auf die Plattform · unload_lift target Hebewerk; params object (0 = alles)
##   crank_lift    target Winde; params up – die Plattform hinauf- oder hinunterkurbeln
## Mit dem Seilaufzug fährt ein Wesen beim Gehen (move_to): er ist ein Weg wie eine Leiter.

func _ms(ctx: LifeContext) -> MechanicsSystem:
	return ctx.mechanics


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var ms := _ms(ctx)
	var c: Dictionary = ms.cfg if ms != null else {}
	match a.type:
		"slice_log", "bore_wheel":
			return float(c.get("wheel", {}).get("spell_s", 120.0))
		"build_cart":
			return float(c.get("cart", {}).get("build_s", 240.0)) * Practice.factor(ctx, ctx.creature(a.actor_id), "bauen")
		"push_cart":
			return 600.0
		"crank_lift":
			return 120.0
		"place_ramp":
			return float(c.get("ramp", {}).get("place_s", 10.0))
		"grease_cart":
			return 12.0
		"hitch_cart":
			return 8.0 if int(a.params.get("animal", 0)) != 0 else 2.0
		"unload_cart":
			return 2.0 + (4.0 * float((ms.carts[a.target_id]["load"] as Array).size()) if ms != null and int(a.params.get("storage", 0)) != 0 and ms.carts.has(a.target_id) else 0.0)
	return 2.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var ms := _ms(ctx)
	if ms == null or cr == null:
		return ActionResult.fail("no_module", "Karren gibt es hier nicht.")
	match a.type:
		"build_cart":
			for k in ["wheels", "axles", "poles", "cords", "deck"]:
				for id in a.params.get(k, []):
					var p = ctx.position_of(int(id))
					if p == null or ctx.distance_xz(cr.position, p) > 2.6:
						return ActionResult.fail("out_of_reach", "#%d liegt zu weit weg." % int(id))
		"place_ramp":
			for id in a.params.get("pieces", []):
				var p3 = ctx.position_of(int(id))
				if p3 == null or ctx.distance_xz(cr.position, p3) > 2.0:
					return ActionResult.fail("out_of_reach", "#%d liegt zu weit weg." % int(id))
			if (a.params.get("low", []) as Array).size() != 2 or (a.params.get("high", []) as Array).size() != 2:
				return ActionResult.fail("no_target", "Keine Stufe angegeben.")
		"load_lift", "unload_lift", "crank_lift":
			if not ms.lifts.has(a.target_id) or not ctx.structures.has(a.target_id):
				return ActionResult.fail("bad_target", "Kein Hebewerk #%d." % a.target_id)
			if ctx.distance_xz(cr.position, (ctx.structures[a.target_id] as Structure).position) > 1.8:
				return ActionResult.fail("out_of_reach", "Das Hebewerk ist zu weit weg.")
			if a.type == "crank_lift" and cr.position.y < float(ms.lift_spec(a.target_id).get("top", 0.0)) - 0.3:
				return ActionResult.fail("out_of_reach", "Die Kurbel ist oben.")
		"slice_log", "bore_wheel":
			var p2 = ctx.position_of(a.target_id)
			if p2 == null or ctx.distance_xz(cr.position, p2) > 1.8:
				return ActionResult.fail("out_of_reach", "Zu weit weg.")
		_:
			if not ms.carts.has(a.target_id):
				return ActionResult.fail("bad_target", "Kein Karren #%d." % a.target_id)
			if a.type != "unhitch_cart" and ctx.distance_xz(cr.position, ms.pos3(ms.carts[a.target_id])) > float(ms.cfg.get("cart", {}).get("reach_m", 1.6)) + 0.2:
				return ActionResult.fail("out_of_reach", "Der Karren steht zu weit weg.")
			if a.type == "push_cart":
				var r := ms.join_push(cr, a.target_id)
				if not r["ok"]:
					return ActionResult.fail("failed", str(r["message"]))
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var ms := _ms(ctx)
	match a.type:
		"slice_log", "bore_wheel":
			var h := ms.slice_step(cr, a.target_id, dt, float(a.params.get("thick_m", 0.0))) if a.type == "slice_log" else ms.bore_step(cr, a.target_id, float(a.params.get("d_m", 0.03)), dt)
			if not h["ok"]:
				return ActionResult.fail("failed", str(h["message"]))
			a.progress = float(h["progress"])
			if h["done"]:
				for nid in [h["id"], h.get("rest", 0)]:          # was es gerade gemacht hat, kennt es
					if ctx.material_pieces.has(int(nid)) and not cr.tech.is_empty():
						ProceduralKnowledge.see_object(ctx, cr, int(nid), 0.3)
				a.consumed = {"op": a.type, "piece": int(h["id"])}
				return ActionResult.success(str(h["message"]), {"done": true, "id": int(h["id"])})
			return ActionResult.success("%s zu %.0f %%" % ["Kerbe" if a.type == "slice_log" else "Loch", a.progress * 100.0], {"done": true}) if a.elapsed_s >= estimate_s(a, ctx) else ActionResult.success()
		"push_cart":
			return _push(a, ctx, cr, ms, dt)
		"crank_lift":
			var k := ms.crank(cr, a.target_id, bool(a.params.get("up", true)), dt)
			if not k["ok"]:
				return ActionResult.fail(str(k.get("code", "failed")), str(k["message"]))
			a.progress = clampf(a.elapsed_s / maxf(1.0, estimate_s(a, ctx)), 0.0, 0.99)
			if k["done"]:
				a.consumed = {"op": a.type, "id": a.target_id}
				return ActionResult.success(str(k["message"]), {"done": true, "id": a.target_id})
			return ActionResult.success()
	var need := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / need, 0.0, 1.0)
	if a.elapsed_s < need:
		return ActionResult.success()
	var r: Dictionary = {"ok": false, "message": "unbekannter Vorgang"}
	match a.type:
		"build_cart":
			r = ms.build_cart(cr, a.params.get("wheels", []), a.params.get("axles", []), a.params.get("poles", []), a.params.get("cords", []), a.params.get("deck", []))
			if r["ok"]:
				Practice.note(cr, "bauen")
		"hitch_cart":
			r = ms.hitch(cr, a.target_id, int(a.params.get("animal", 0)))
		"unhitch_cart":
			r = ms.unhitch(a.target_id)
		"load_cart":
			r = ms.stow(cr, a.target_id, int(a.params.get("object", 0)))
		"unload_cart":
			var got := ms.unload(a.target_id, int(a.params.get("object", 0)))
			var st: StoragePlace = ctx.storages.get(int(a.params.get("storage", 0)), null)
			if st != null and ctx.distance_xz(ms.pos3(ms.carts[a.target_id]), st.position) <= 3.5:
				for gid in got:
					var gp: MaterialPiece = ctx.material_pieces.get(int(gid), null)
					var slot = StorageSystem.free_slot(ctx, st)
					if gp != null and slot != null and StorageSystem.check_accept(ctx, st, gp.id).ok:
						StorageSystem.put_in(ctx, st, gp, slot, cr.id)
			r = {"ok": not got.is_empty(), "message": "%d Dinge abgeladen" % got.size() if not got.is_empty() else "nichts abzuladen", "objects": got}
		"grease_cart":
			r = ms.grease(cr, a.target_id)
		"load_lift":
			r = ms.stow_lift(cr, a.target_id, int(a.params.get("object", 0)))
		"unload_lift":
			var off := ms.unload_lift(cr, a.target_id, int(a.params.get("object", 0)))
			r = {"ok": not off.is_empty(), "message": "%d Dinge heruntergenommen" % off.size() if not off.is_empty() else "nichts herunterzunehmen"}
		"place_ramp":
			var lo: Array = a.params["low"]
			var hi: Array = a.params["high"]
			r = ms.place_ramp(cr, a.params.get("pieces", []), Vector2i(int(lo[0]), int(lo[1])), Vector2i(int(hi[0]), int(hi[1])))
	if not r.get("ok", false):
		return ActionResult.fail(str(r.get("code", "failed")), str(r.get("message", "")))
	a.consumed = {"op": a.type, "id": int(r.get("id", a.target_id))}
	return ActionResult.success(str(r.get("message", "")), {"done": true, "id": int(r.get("id", a.target_id))})


## Schieben: das Wesen geht hinter dem Karren her. Steht er länger als push_wait_s, hört es auf.
func _push(a: GameAction, ctx: LifeContext, cr: Creature, ms: MechanicsSystem, dt: float) -> ActionResult:
	if not ms.carts.has(a.target_id) or not cr.id in ms.carts[a.target_id]["team"]:
		return ActionResult.success("fertig geschoben", {"done": true})
	var c: Dictionary = ms.carts[a.target_id]
	var h := float(c["heading"])
	var q := ms.pos3(c) - Vector3(sin(h), 0, cos(h)) * 0.7
	var d := ctx.distance_xz(cr.position, q)
	if d > 0.05:
		var mv := minf(d, 1.6 * dt)
		var np := cr.position + Vector3(q.x - cr.position.x, 0, q.z - cr.position.z).normalized() * mv
		var col := ctx.nav.world_to_col(np)
		if ctx.nav.in_bounds(col) and ctx.nav.is_walkable(col):
			cr.position = Vector3(np.x, ctx.nav.stand_y(col, cr.position.y), np.z)
			cr.tick_moved_m += mv
	cr.heading = h
	var last := float(a.state.get("m", -1.0))
	a.state["still"] = 0.0 if float(c["m"]) > last + 1.0e-6 else float(a.state.get("still", 0.0)) + dt
	a.state["m"] = float(c["m"])
	a.progress = 0.5
	if float(a.state["still"]) > float(ms.cfg.get("cart", {}).get("push_wait_s", 20.0)):
		return ActionResult.success("der Karren steht", {"done": true})
	return ActionResult.success()


func cleanup(a: GameAction, ctx: LifeContext) -> void:
	if a.type == "push_cart" and _ms(ctx) != null:
		_ms(ctx).leave_push(a.actor_id, a.target_id)


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	match a.type:
		"slice_log":
			return 35.0
		"bore_wheel", "build_cart", "place_ramp":
			return 20.0
		"push_cart", "crank_lift":
			return 2.0          # die Arbeit am Karren rechnet MechanicsSystem (pull_w)
	return 8.0
