class_name PreserveAction
extends ActionImpl
## Alpha 1.11 (Plan H1–H5): Haltbarmachen über PreserveSystem. Typ = Vorgang:
##   dry_food   – die getragene Portion an target_pos dünn ausbreiten (trocknet an Luft und Sonne; auf einer Matte schneller)
##   smoke_food – die getragene Portion neben ein Feuer (target = brennendes Stück) in den Rauch legen
##   render_fat – die getragene Fett-Portion nahe ans Feuer legen (Fett auslassen)
##   tan_hide   – eine saubere Haut (target) mit einer Innereien-Portion (params.innards, sonst Getragenes) gerben

func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	if a.type == "tan_hide":
		var mp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
		var area := mp.dims_m.x * mp.dims_m.y if mp != null else 0.5
		return area * float(PreserveSystem.pcfg(ctx).get("tan_s_per_m2", 600.0))
	return 5.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	match a.type:
		"dry_food", "smoke_food", "render_fat":
			if cr.carried_item_id == 0 or not ctx.items.has(cr.carried_item_id):
				return ActionResult.fail("no_food", "Keine Portion in der Hand.")
			if a.type == "render_fat" and (ctx.items[cr.carried_item_id] as FoodItem).food_id != str(PreserveSystem.pcfg(ctx).get("render_food", "F006")):
				return ActionResult.fail("no_fat", "Keine Fett-Portion.")
			if a.type != "dry_food":
				if ctx.fire == null or not ctx.fire.burning.has(a.target_id):
					return ActionResult.fail("no_fire", "Kein Feuer als Ziel.")
				var fp = ctx.position_of(a.target_id)
				if fp == null or ctx.distance_xz(cr.position, fp) > 1.5:
					return ActionResult.fail("out_of_reach", "Feuer nicht in Reichweite.")
			else:
				var p: Vector3 = a.target_pos if a.target_pos != null else cr.position
				if ctx.distance_xz(cr.position, p) > 1.5:
					return ActionResult.fail("out_of_reach", "Stelle nicht in Reichweite.")
		"tan_hide":
			var mp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			if mp == null or str(mp.lithic.get("part", "")) != "hide":
				return ActionResult.fail("bad_target", "Keine Haut.")
			if ConstructionSystem.carrier_of(ctx, a.target_id) != cr.id and ctx.distance_xz(cr.position, mp.position) > 1.3:
				return ActionResult.fail("out_of_reach", "Haut nicht in Reichweite.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var r: Dictionary
	match a.type:
		"dry_food", "smoke_food", "render_fat":
			var iid := cr.carried_item_id
			if iid == 0 or not ctx.items.has(iid):
				return ActionResult.fail("no_food", "Portion weg.")
			var it: FoodItem = ctx.items[iid]
			var p: Vector3
			if a.type == "dry_food":
				p = a.target_pos if a.target_pos != null else cr.position
			else:
				var fp: Vector3 = ctx.position_of(a.target_id)
				var away := Vector3(cr.position.x - fp.x, 0, cr.position.z - fp.z)
				away = away.normalized() if away.length() > 0.01 else Vector3(1, 0, 0)
				p = fp + away * (0.4 if a.type == "render_fat" else 0.8)
			p = ctx.nav.near_ground(p, Vector3(cr.position.x, cr.position.y if not ctx.nav.decks.is_empty() else p.y, cr.position.z))
			cr.carried_item_id = 0
			it.carrier_id = 0
			it.position = p
			var rack := false
			if a.type == "dry_food":
				for mid in ctx.material_pieces:
					var m: MaterialPiece = ctx.material_pieces[mid]
					if (m.shape == "mat" or m.shape == "net") and str(m.lithic.get("kind", "")) in ["mat", "net"] and m.position.distance_to(p) <= 0.6 and m.carrier_id == 0:
						rack = true
						break
				if ctx.modules != null and ctx.modules.get_module("ecology.farm") != null:
					(ctx.modules.get_module("ecology.farm") as FarmModule).lay_out(iid, rack, cr.id)
			elif ctx.modules != null and ctx.modules.get_module("ecology.farm") != null:
				(ctx.modules.get_module("ecology.farm") as FarmModule).place(iid, cr.id)
			r = {"ok": true, "message": "%s %s (%.0f g)%s" % [it.food_id, {"dry_food": "zum Trocknen ausgebreitet", "smoke_food": "in den Rauch gelegt", "render_fat": "ans Feuer gelegt"}[a.type], it.mass_kg * 1000.0, " auf einer Matte" if rack else ""]}
		"tan_hide":
			var inn := int(a.params.get("innards", cr.carried_item_id))
			r = PreserveSystem.tan_with(ctx, cr, a.target_id, inn)
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"op": a.type, "result": r.duplicate(true)}
	return ActionResult.success(str(r.get("message", "")), {"done": true})


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	return 8.0 if a.type == "tan_hide" else 2.0
