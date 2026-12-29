class_name CommunityAction
extends ActionImpl
## Alpha 1.12 (Prompt 9 §16, Plan S9–S19): Handlungen für Projekte, Bauen, Besitz, Tausch und schwere Arbeit. Typ = Vorgang:
##   propose_project (params.blueprint, target_pos), accept_project_task (params.project), connect_building_parts (target =
##   Bauwerk, params.joint; Schnur in der Hand), inspect_structure, repair_connection (Schnur in der Hand), put_on_shelf,
##   assert_claim (target = Gegenstand), propose_trade (target = Empfänger, params.give/want), accept_trade (params.offer;
##   der Empfänger entscheidet selbst), exchange_items (params.offer), lever_lift (target = Last, params.fulcrum, frac,
##   toward), drag (target = Last, params.sled, rollers [IDs], toward), spin (target = Faserbündel), weave (target = Webrahmen, params.yarns).
## Gesprochene Inhalte sind Darstellung; nur diese geprüften Vorgänge ändern die Welt.

func _sc(ctx: LifeContext) -> Dictionary:
	return BuildingSystem.scfg(ctx)


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var sc := _sc(ctx)
	var cr := ctx.creature(a.actor_id)
	var f := Practice.factor(ctx, cr, Practice.kind_of(a.type))
	match a.type:
		"connect_building_parts":
			return float(sc.get("joint", {}).get("connect_s", 20.0)) * f
		"repair_connection":
			return float(sc.get("build", {}).get("repair_s", 15.0)) * f
		"inspect_structure":
			return float(sc.get("build", {}).get("inspect_s", 5.0))
		"lever_lift":
			return float(sc.get("lever", {}).get("s", 8.0)) * f
		"drag":
			var rl: Array = a.params.get("rollers", [])
			return 4.0 if rl.is_empty() else 4.0 + float(HeavyWork.resets(ctx, a.target_id, rl.size(), float(a.params.get("dist_m", 1.0)))) * float(HeavyWork.rcfg(ctx).get("reset_s_per_roller", 4.0)) * f
		"spin":
			var fb: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			return maxf(10.0, (fb.mass_kg / 0.001 if fb != null else 10.0) * 0.5) * f if fb != null else 10.0
		"weave":
			return float(sc.get("textile", {}).get("weave_s_per_m2", 900.0)) * 0.1 * f
		"propose_project", "assert_claim", "propose_trade", "accept_trade":
			return 2.0
		"exchange_items", "put_on_shelf", "accept_project_task":
			return 2.0
	return 3.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	match a.type:
		"propose_project":
			if ctx.projects == null:
				return ActionResult.fail("no_module", "Keine Projekte möglich.")
			if not BuildingSystem.is_blueprint(ctx, str(a.params.get("blueprint", ""))):
				return ActionResult.fail("bad_blueprint", "Unbekannter Bauplan.")
		"connect_building_parts", "repair_connection", "inspect_structure", "put_on_shelf":
			var s: Structure = ctx.structures.get(a.target_id, null)
			if s == null:
				return ActionResult.fail("no_site", "Kein Bauwerk #%d." % a.target_id)
			if ctx.distance_xz(cr.position, s.position) > 6.0:
				return ActionResult.fail("out_of_reach", "Bauwerk zu weit weg.")
			if a.type in ["connect_building_parts", "repair_connection"]:
				var cid := cr.held_object_id
				var cp: MaterialPiece = ctx.material_pieces.get(cid, null)
				var mortar_ok := a.type == "connect_building_parts" and cp != null and cp.material_id == "lime_mortar" and str(BuildingSystem.bp(ctx, s.blueprint).get("joint_binding", "")) == "moertel"
				if (cp == null or not str(cp.lithic.get("kind", "")) in ["cord", "yarn"]) and not mortar_ok:
					return ActionResult.fail("no_cord", "Keine Schnur in der Hand." if str(BuildingSystem.bp(ctx, s.blueprint).get("joint_binding", "")) != "moertel" else "Kein Kalkmörtel in der Hand.")
				if a.type == "connect_building_parts":
					var k := int(a.params.get("joint", BuildingSystem.next_joint(ctx, s)))
					if k < 0:
						return ActionResult.fail("no_joint", "Keine offene Verbindung.")
					if ctx.distance_xz(cr.position, BuildingSystem.joint_world(ctx, s, k)) > 1.6:
						return ActionResult.fail("out_of_reach", "Verbindungsstelle nicht in Reichweite.")
					a.params["joint"] = k
		"assert_claim":
			if ctx.position_of(a.target_id) == null:
				return ActionResult.fail("bad_target", "Gegenstand fehlt.")
		"propose_trade":
			var to := ctx.creature(a.target_id)
			if to == null or not to.alive or ctx.distance_xz(cr.position, to.position) > 3.0:
				return ActionResult.fail("out_of_reach", "Empfänger nicht in Reichweite.")
		"lever_lift", "drag":
			if not ctx.material_pieces.has(a.target_id):
				return ActionResult.fail("bad_target", "Keine Last.")
		"spin":
			if not TextileSystem.is_spindle(ctx, cr.held_object_id):
				return ActionResult.fail("no_spindle", "Keine Spindel in der Hand.")
		"weave":
			if not TextileSystem.is_frame(ctx, a.target_id):
				return ActionResult.fail("no_frame", "Kein Webrahmen.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var r: Dictionary = {}
	var pos: Vector3 = a.target_pos if a.target_pos != null else cr.position
	match a.type:
		"propose_project":
			r = ctx.projects.propose(cr, str(a.params["blueprint"]), pos, float(a.params.get("heading", 0.0)))
		"accept_project_task":
			r = ctx.projects.accept(cr, int(a.params.get("project", 0)))
		"connect_building_parts":
			var s: Structure = ctx.structures[a.target_id]
			var cid := cr.held_object_id
			cr.held_object_id = 0
			cr.hold_mode = ""
			r = BuildingSystem.bind(ctx, s, int(a.params["joint"]), cid, cr.id)
			if not r.get("ok", false):
				cr.held_object_id = cid
			else:
				Practice.note(cr, "bauen")
				if ctx.projects != null:
					ctx.projects.progress(cr, "gebunden")
		"repair_connection":
			var s2: Structure = ctx.structures[a.target_id]
			var cid2 := cr.held_object_id
			cr.held_object_id = 0
			r = BuildingSystem.repair(ctx, s2, cid2, cr.id)
			if not r.get("ok", false):
				cr.held_object_id = cid2
		"inspect_structure":
			r = BuildingSystem.inspect(ctx, ctx.structures[a.target_id])
		"put_on_shelf":
			r = BuildingSystem.put_on_shelf(ctx, cr, ctx.structures[a.target_id], int(a.params.get("object", cr.carried_item_id if cr.carried_item_id != 0 else cr.held_object_id)))
		"assert_claim":
			r = ctx.claims.assert_claim(cr, a.target_id, str(a.params.get("reason", "")))
		"propose_trade":
			r = ctx.trades.propose(cr, ctx.creature(a.target_id), int(a.params.get("give", 0)), int(a.params.get("want", 0)))
		"accept_trade":
			var o: Dictionary = ctx.trades.offers.get(int(a.params.get("offer", 0)), {})
			if o.is_empty() or int(o["to"]) != cr.id:
				return ActionResult.fail("not_yours", "Kein Angebot an dieses Wesen.")
			r = ctx.trades.respond(int(a.params["offer"]))
		"exchange_items":
			r = ctx.trades.exchange(int(a.params.get("offer", 0)))
		"lever_lift":
			var tw = a.params.get("toward", null)
			r = HeavyWork.lever_lift(ctx, cr, a.target_id, int(a.params.get("fulcrum", 0)), float(a.params.get("frac", 0.2)), tw if tw is Vector3 else cr.position)
		"drag":
			var tw2 = a.params.get("toward", null)
			r = HeavyWork.drag(ctx, cr, a.target_id, int(a.params.get("sled", 0)), tw2 if tw2 is Vector3 else cr.position, float(a.params.get("dist_m", 1.0)), a.params.get("rollers", []))
		"spin":
			r = TextileSystem.spin(ctx, cr, a.target_id)
		"weave":
			r = TextileSystem.weave(ctx, cr, a.target_id, a.params.get("yarns", []))
	if not r.get("ok", false):
		return ActionResult.fail(str(r.get("code", "failed")), str(r.get("message", "")))
	a.consumed = {"op": a.type, "result": r.duplicate(true)}
	return ActionResult.success(str(r.get("message", "")), {"done": true, "result": r})


func power_w(a: GameAction, ctx: LifeContext) -> float:
	match a.type:
		"lever_lift", "drag":
			return 40.0
		"connect_building_parts", "repair_connection", "weave", "spin":
			return 6.0
	return 1.0
