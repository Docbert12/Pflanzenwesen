class_name FiberWorkAction
extends ActionImpl
## Alpha 1.8: Faserarbeit (FiberSystem). params.op:
##   "gather" – Fasern von einer Pflanze mit Fasern nehmen (params.plant = ID im Ökosystem, in Reichweite; params.kg)
##              Alpha 1.18: params.add – das Neue zu dem Faserbündel legen, das das Wesen in der Hand hält
##   "branch" – Alpha 1.10: einen Ast von einer Holzpflanze brechen (params.plant; NatureFinds.break_branch)
##   "twist"  – das gehaltene Faser- oder (Alpha 1.9) Sehnenbündel zur Schnur drehen (params.diameter_m, Sorgfalt aus der Geschicklichkeit);
##              Alpha 1.18: params.parts – weitere Faserbündel in Reichweite vorher dazulegen (Seil)
##   "weave"  – aus Faser- und Schnurstücken in Reichweite flechten (params.kind basket|mat|net, params.parts = IDs)
## Dauer je Vorgang aus fiber.durations_s (Spielwerte); das Ergebnis entsteht am Ende.

func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.tc("fiber").get("durations_s", {}).get(str(a.params.get("op", "twist")), 30.0))


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var op := str(a.params.get("op", ""))
	match op:
		"gather":
			if ctx.ecology == null or not ctx.ecology.plants.has(int(a.params.get("plant", 0))):
				return ActionResult.fail("no_plant", "Keine solche Pflanze.")
			var pl: Plant = ctx.ecology.plants[int(a.params["plant"])]
			if ctx.distance_xz(cr.position, pl.position) > float(ctx.tc("fiber").get("reach_m", 1.2)):
				return ActionResult.fail("out_of_reach", "Die Pflanze ist zu weit weg.")
			if FiberSystem.fiber_of(ctx, pl.species).is_empty():
				return ActionResult.fail("no_fiber", "Diese Pflanze hat keine brauchbaren Fasern.")
		"branch":
			if ctx.ecology == null or not ctx.ecology.plants.has(int(a.params.get("plant", 0))):
				return ActionResult.fail("no_plant", "Keine solche Pflanze.")
			if ctx.distance_xz(cr.position, (ctx.ecology.plants[int(a.params["plant"])] as Plant).position) > float(ctx.tc("fiber").get("reach_m", 1.2)):
				return ActionResult.fail("out_of_reach", "Die Pflanze ist zu weit weg.")
			if (ctx.ecology.plants[int(a.params["plant"])] as Plant).wood < float(NatureFinds.cfg(ctx).get("branch_min_wood_kg", 0.3)):
				return ActionResult.fail("no_wood", "Diese Pflanze hat kein Holz zum Abbrechen.")
		"twist":
			var b: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if b == null or not b.material_id in ["plant_fiber", "sinew"] or b.shape != "bundle":
				return ActionResult.fail("no_fiber", "Kein Faser- oder Sehnenbündel in der Hand.")
		"weave":
			var parts: Array = _weave_ids(a, ctx, cr)
			if parts.is_empty():
				return ActionResult.fail("no_parts", "Keine Fasern zum Flechten angegeben.")
			for id in parts:
				var p: MaterialPiece = ctx.material_pieces.get(int(id), null)
				if p == null or p.material_id != "plant_fiber":
					return ActionResult.fail("no_fiber", "#%d ist keine Faser oder Schnur." % int(id))
				if p.carrier_id != 0 and p.carrier_id != cr.id:
					return ActionResult.fail("held_by_other", "#%d hält jemand anderes." % int(id))
				if p.carrier_id == 0 and ctx.distance_xz(cr.position, p.position) > float(ctx.tc("fiber").get("reach_m", 1.2)):
					return ActionResult.fail("out_of_reach", "#%d liegt zu weit weg." % int(id))
		_:
			return ActionResult.fail("bad_op", "Unbekannte Faserarbeit „%s“." % op)
	if float(cr.caps.get("grasp", 0.0)) <= 0.0:
		return ActionResult.fail("cannot_grasp", "Kann nicht greifen.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var r: Dictionary
	match str(a.params.get("op", "")):
		"gather":
			r = FiberSystem.gather(ctx, ctx.ecology.plants.get(int(a.params.get("plant", 0)), null), float(a.params.get("kg", 0.05)), cr.position + Vector3(0.2, 0, 0.1), cr.id)
			var hb: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if r.get("ok", false) and bool(a.params.get("add", false)) and hb != null and hb.material_id == "plant_fiber" and hb.shape == "bundle":
				FiberSystem.merge(ctx, [hb, ctx.material_pieces[int(r["piece_id"])]], hb.position)          # Alpha 1.18: gleich zu dem Bündel in der Hand
				r["piece_id"] = hb.id
		"branch":
			r = NatureFinds.break_branch(ctx, cr, ctx.ecology.plants.get(int(a.params.get("plant", 0)), null), cr.position + Vector3(0.25, 0, 0.1))
		"twist":
			# Sorgfalt: Übung im Drehen (Anzahl gedrehter Schnüre im praktischen Wissen) und Beharrlichkeit
			var done_n := int(cr.tech.get("fiber_counts", {}).get("twist", 0))
			var care := clampf(0.3 + 0.1 * float(mini(done_n, 5)) + 0.2 * cr.personality.v("beharrlichkeit"), 0.0, 1.0)
			var fc: Dictionary = cr.tech.get("fiber_counts", {})
			fc["twist"] = done_n + 1
			cr.tech["fiber_counts"] = fc
			var bundle: MaterialPiece = ctx.material_pieces[cr.held_object_id]
			var more: Array = []
			for id2 in a.params.get("parts", []):
				var m2: MaterialPiece = ctx.material_pieces.get(int(id2), null)
				if m2 != null and m2.id != bundle.id and m2.carrier_id == 0 and m2.shape == "bundle" and m2.material_id == "plant_fiber" and ctx.distance_xz(cr.position, m2.position) <= float(ctx.tc("fiber").get("reach_m", 1.2)):
					more.append(m2)
			if not more.is_empty() and bundle.material_id == "plant_fiber":
				FiberSystem.merge(ctx, [bundle] + more, bundle.position)          # Alpha 1.18
			if bundle.material_id == "sinew":
				r = AnimalCraft.twist_sinew(ctx, bundle, float(a.params.get("diameter_m", 0.003)), care, cr.id)   # Alpha 1.9
			else:
				r = FiberSystem.twist_cord(ctx, bundle, float(a.params.get("diameter_m", 0.004)), care, cr.id)
		"weave":
			var parts: Array = []
			for id in _weave_ids(a, ctx, cr):
				parts.append(ctx.material_pieces.get(int(id), null))
			r = FiberSystem.weave(ctx, parts, str(a.params.get("kind", "basket")), cr.position + Vector3(0.3, 0, 0), cr.id)
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"op": str(a.params.get("op", "")), "piece": int(r.get("piece_id", 0)), "kind": str(a.params.get("kind", "")), "kg": float(r.get("kg", 0.0))}
	return ActionResult.success(str(r.get("message", "")), {"done": true, "result": r})


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 4.0


## Teile zum Flechten: params.parts, oder mit params.auto alle freien Faserbündel in Reichweite (eigene Vorbereitung).
func _weave_ids(a: GameAction, ctx: LifeContext, cr: Creature) -> Array:
	if not bool(a.params.get("auto", false)):
		return a.params.get("parts", [])
	var out: Array = []
	var reach := float(ctx.tc("fiber").get("reach_m", 1.2))
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.material_id == "plant_fiber" and p.shape == "bundle" and (p.carrier_id == 0 or p.carrier_id == cr.id) and p.container_id == 0 and ctx.distance_xz(cr.position, p.position) <= reach:
			out.append(int(id))
	out.sort()
	return out
