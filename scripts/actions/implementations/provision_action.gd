class_name ProvisionAction
extends ActionImpl
## Alpha 1.11 (D19): Gären, Salz, Bienen, Öl, Wachs. Typ = Vorgang:
##   ferment_food  – die getragene Portion in ein dichtes Gefäß (target) geben (Gäransatz; params open, salt, salt_kg)
##   take_ferment  – eine Portion aus dem Gäransatz im Gefäß (target) nehmen (params kg)
##   salt_food     – die getragene Portion mit einem Salzstück (params salt, sonst Gehaltenes) einsalzen
##   scrape_salt   – auskristallisiertes Salz aus dem Gefäß (target) kratzen
##   harvest_hive  – Honig und Waben aus dem Bienenvolk in Reichweite nehmen (params colony; Stiche, Rauch beruhigt)
##   place_hive    – den gehaltenen Korb an target_pos hinstellen (freier Hohlraum für einen Schwarm)
##   press_oil     – ein Saatgut-Stück (target) mit dem gehaltenen Stein zerdrücken und pressen (Öl, Presskuchen)
##   make_candle   – Wachsstück (target) um eine Schnur (params cord) kneten → Kerze (Verbund „docht“)
##   coat_tablet   – warmes Wachs (params wax) auf ein flaches Holzstück (target) streichen → Wachstafel

func _farm_mod(ctx: LifeContext) -> FarmModule:
	return ctx.modules.get_module("ecology.farm") as FarmModule if ctx.modules != null else null


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	match a.type:
		"ferment_food", "take_ferment", "salt_food":
			return 6.0
		"scrape_salt":
			return float(ctx.db.config("agriculture").get("salt", {}).get("scrape_s", 20.0)) if ctx.db != null else 20.0
		"harvest_hive":
			return 30.0
		"place_hive":
			return 4.0
		"press_oil":
			var mp: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			return maxf(10.0, (mp.mass_kg if mp != null else 0.05) * float(ctx.db.config("agriculture").get("oil", {}).get("s_per_kg", 600.0)))
		"make_candle":
			return 60.0
		"coat_tablet":
			return 30.0
	return 5.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var fm := _farm_mod(ctx)
	if fm == null or ctx.ferment == null:
		return ActionResult.fail("no_module", "Landwirtschaft und Vorrat sind hier nicht aktiv.")
	match a.type:
		"ferment_food", "salt_food":
			if cr.carried_item_id == 0 or not ctx.items.has(cr.carried_item_id):
				return ActionResult.fail("no_food", "Keine Portion in der Hand.")
			if a.type == "ferment_food":
				if ctx.farm.capacity_l(a.target_id) <= 0.0:
					return ActionResult.fail("no_vessel", "Kein dichtes Gefäß als Ziel.")
				if not _near(ctx, cr, a.target_id, 1.3):
					return ActionResult.fail("out_of_reach", "Gefäß nicht in Reichweite.")
				if ctx.ferment.substrate_of((ctx.items[cr.carried_item_id] as FoodItem).food_id) == "":
					return ActionResult.fail("not_fermentable", "Diese Nahrung gärt nicht.")
			else:
				var sp := int(a.params.get("salt", cr.held_object_id))
				var mp: MaterialPiece = ctx.material_pieces.get(sp, null)
				if mp == null or mp.material_id != "salt":
					return ActionResult.fail("no_salt", "Kein Salz.")
				if ConstructionSystem.carrier_of(ctx, sp) != cr.id and ctx.distance_xz(cr.position, mp.position) > 1.3:
					return ActionResult.fail("out_of_reach", "Salz nicht in Reichweite.")
		"take_ferment":
			if not ctx.ferment.batches.has(a.target_id):
				return ActionResult.fail("no_batch", "Kein Gäransatz im Gefäß.")
			if cr.carried_item_id != 0:
				return ActionResult.fail("hands_full", "Die Hand trägt schon eine Portion.")
			if not _near(ctx, cr, a.target_id, 1.3):
				return ActionResult.fail("out_of_reach", "Gefäß nicht in Reichweite.")
		"scrape_salt":
			if float(ctx.farm.salt_solid.get(a.target_id, 0.0)) <= 0.0:
				return ActionResult.fail("no_salt", "Kein auskristallisiertes Salz im Gefäß.")
			if not _near(ctx, cr, a.target_id, 1.3):
				return ActionResult.fail("out_of_reach", "Gefäß nicht in Reichweite.")
		"harvest_hive":
			var c := _colony(a, ctx, cr)
			if c.is_empty():
				return ActionResult.fail("no_colony", "Kein Bienenvolk in Reichweite.")
			if cr.carried_item_id != 0:
				return ActionResult.fail("hands_full", "Die Hand trägt schon eine Portion.")
			a.params["colony"] = int(c["id"])
		"place_hive":
			var mp2: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if mp2 == null or str(mp2.lithic.get("kind", "")) != "basket" or bool(mp2.lithic.get("sealed", false)):
				return ActionResult.fail("no_basket", "Kein offener Korb in der Hand.")
		"press_oil":
			var sd: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			if sd == null or str(sd.lithic.get("kind", "")) != "seed":
				return ActionResult.fail("no_seed", "Kein Saatgut als Ziel.")
			if float(ctx.db.config("agriculture").get("oil", {}).get("species", {}).get(str(sd.lithic.get("species", "")), 0.0)) <= 0.0:
				return ActionResult.fail("no_oil", "Diese Samen geben kein Öl.")
			if ConstructionSystem.carrier_of(ctx, a.target_id) != cr.id and ctx.distance_xz(cr.position, sd.position) > 1.3:
				return ActionResult.fail("out_of_reach", "Saatgut nicht in Reichweite.")
			if cr.carried_item_id != 0:
				return ActionResult.fail("hands_full", "Die Hand trägt schon eine Portion.")
		"make_candle":
			var wx: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			var cd: MaterialPiece = ctx.material_pieces.get(int(a.params.get("cord", 0)), null)
			if wx == null or wx.material_id != "beeswax" or wx.assembly_id != 0:
				return ActionResult.fail("no_wax", "Kein freies Wachsstück.")
			if cd == null or cd.shape != "cord" or cd.assembly_id != 0:
				return ActionResult.fail("no_cord", "Keine freie Schnur als Docht.")
			if wx.mass_kg < float(ctx.db.config("agriculture").get("wax", {}).get("candle_min_kg", 0.02)):
				return ActionResult.fail("too_small", "Zu wenig Wachs für eine Kerze.")
		"coat_tablet":
			var bd: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			var wx2: MaterialPiece = ctx.material_pieces.get(int(a.params.get("wax", 0)), null)
			if bd == null or bd.material_id != "wood" or bd.assembly_id != 0:
				return ActionResult.fail("no_board", "Kein freies Holzstück.")
			if wx2 == null or wx2.material_id != "beeswax" or wx2.assembly_id != 0:
				return ActionResult.fail("no_wax", "Kein freies Wachsstück.")
	return ActionResult.success()


func _near(ctx: LifeContext, cr: Creature, id: int, r: float) -> bool:
	if ConstructionSystem.carrier_of(ctx, id) == cr.id:
		return true
	var p = ctx.position_of(ConstructionSystem.top_id(ctx, id))
	if p == null:
		p = ctx.position_of(id)
	return p != null and ctx.distance_xz(cr.position, p) <= r


func _colony(a: GameAction, ctx: LifeContext, cr: Creature) -> Dictionary:
	var fm := _farm_mod(ctx)
	if fm == null:
		return {}
	if a.params.has("colony"):
		var c: Dictionary = fm.bees.colonies.get(int(a.params["colony"]), {})
		return c if not c.is_empty() and ctx.distance_xz(cr.position, c["pos"]) <= 1.6 else {}
	return fm.bees.colony_near(cr.position, 1.6)


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var fm := _farm_mod(ctx)
	var r: Dictionary = {}
	match a.type:
		"ferment_food":
			var sp := int(a.params.get("salt", 0))
			r = ctx.ferment.add_food(cr, a.target_id, cr.carried_item_id, sp, float(a.params.get("salt_kg", 0.0)), bool(a.params.get("open", false)))
		"take_ferment":
			r = ctx.ferment.take(cr, a.target_id, float(a.params.get("kg", -1.0)))
		"salt_food":
			r = ctx.ferment.salt_food(cr, cr.carried_item_id, int(a.params.get("salt", cr.held_object_id)), float(a.params.get("kg", 0.0)))
		"scrape_salt":
			r = ctx.farm.scrape_salt(cr, a.target_id)
		"harvest_hive":
			r = fm.bees.harvest(cr, int(a.params["colony"]))
		"place_hive":
			var bid := cr.held_object_id
			var p: Vector3 = a.target_pos if a.target_pos != null else cr.position
			var mp: MaterialPiece = ctx.material_pieces[bid]
			mp.lithic["placed_by"] = cr.id
			ToolUseSystem.release_at(ctx, cr, p, "als Bienenkorb hingestellt")
			r = {"ok": true, "message": "Korb #%d als Bienenkorb hingestellt" % bid}
			ctx.publish({"type": "hive_placed", "actor": cr.id, "target": bid, "position": p, "consequences": {"l": snappedf(float(mp.lithic.get("cavity_m3", mp.cavity_m3)) * 1000.0, 0.1)}, "visibility_m": 5.0})
		"press_oil":
			r = PreserveSystem.press_oil(ctx, cr, a.target_id)
		"make_candle":
			r = WaxCraft.make_candle(ctx, cr, a.target_id, int(a.params["cord"]))
		"coat_tablet":
			r = WaxCraft.coat_tablet(ctx, cr, a.target_id, int(a.params["wax"]))
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"op": a.type, "result": r.duplicate(true)}
	return ActionResult.success(str(r.get("message", "")), {"done": true})


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	return {"press_oil": 30.0, "scrape_salt": 8.0, "make_candle": 5.0, "coat_tablet": 5.0, "harvest_hive": 10.0}.get(a.type, 2.0)
