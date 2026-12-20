class_name FeedAction
extends ActionImpl
## Alpha 1.9 (Plan T6/T13): ein Tier frisst an einer Nahrungsquelle (Reservierung über den ActionExecutor – kein Bissen
## doppelt), an einer am Boden liegenden Portion oder an einem Kadaver (Fleisch, Fett, Innereien).
## Nahrungsquellen und Portionen: Nahrungsbilanz „von Tieren gefressen“ (ResourceLedger.animal_eaten_kg).

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.animals_sys.bcfg().get("eat_s", 5.0)) if ctx.animals_sys != null else 5.0


func _want(an: Animal, ctx: LifeContext) -> float:
	return float(ctx.animals_sys.bcfg().get("eat_kg", 0.15)) * maxf(0.3, an.mass_kg / 15.0)


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var an: Animal = ctx.animal(a.actor_id)
	if ctx.animals_sys == null:
		return ActionResult.fail("no_animals", "Keine Tiere.")
	var p = ctx.position_of(a.target_id)
	if p == null:
		return ActionResult.fail("target_lost", "Ziel #%d fehlt." % a.target_id)
	if ctx.distance_xz(an.position, p) > 1.2:
		return ActionResult.fail("out_of_reach", "Ziel zu weit weg (%.1f m)." % ctx.distance_xz(an.position, p))
	if ctx.animals_sys.carcasses.has(a.target_id):
		if ctx.animals_sys.edible_kg(ctx.animals_sys.carcasses[a.target_id]) <= 0.001:
			return ActionResult.fail("unavailable", "Am Kadaver ist nichts Essbares mehr.")
		return ActionResult.success()
	var eats: Dictionary = ctx.animals_sys.species(an.species_id).get("eats", {})
	if ctx.foods.has(a.target_id):
		var f: FoodSource = ctx.foods[a.target_id]
		if not f.food_id in eats.get("foods", []):
			return ActionResult.fail("not_food", "%s frisst kein %s." % [an.species_id, f.food_id])
		return ActionResult.success()
	if ctx.items.has(a.target_id):
		var it: FoodItem = ctx.items[a.target_id]
		var meat := it.food_id in ["F005", "F006", "F007"]
		if it.carrier_id != 0:
			return ActionResult.fail("carried", "Die Portion wird getragen.")
		if (meat and not bool(eats.get("meat", false))) or (not meat and not it.food_id in eats.get("foods", [])):
			return ActionResult.fail("not_food", "%s frisst kein %s." % [an.species_id, it.food_id])
		return ActionResult.success()
	return ActionResult.fail("not_food", "Ziel ist keine Nahrung.")


func start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var an: Animal = ctx.animal(a.actor_id)
	if ctx.foods.has(a.target_id):
		var f: FoodSource = ctx.foods[a.target_id]
		var kg := minf(_want(an, ctx), f.available_kg())
		var res := ctx.executor.reserve(a.actor_id, a.id, a.target_id, kg)
		if res == 0:
			return ActionResult.fail("unavailable", "Nichts mehr frei (reserviert oder leer).")
		a.reservation_id = res
		a.state["kg"] = kg
	elif ctx.items.has(a.target_id):
		var res2 := ctx.executor.reserve(a.actor_id, a.id, a.target_id, (ctx.items[a.target_id] as FoodItem).mass_kg)
		if res2 == 0:
			return ActionResult.fail("unavailable", "Die Portion ist reserviert.")
		a.reservation_id = res2
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var an: Animal = ctx.animal(a.actor_id)
	var sys: AnimalSystem = ctx.animals_sys
	if sys.carcasses.has(a.target_id):
		var got := sys.eat_carcass(an, sys.carcasses[a.target_id], _want(an, ctx))
		var tot := 0.0
		for k in got:
			tot += float(got[k])
		if tot <= 0.0:
			return ActionResult.fail("unavailable", "Nichts mehr am Kadaver.")
		a.consumed = {"carcass": a.target_id, "parts": got}
		return ActionResult.success("%.0f g am Kadaver gefressen" % (tot * 1000.0), {"done": true})
	if ctx.foods.has(a.target_id):
		var f: FoodSource = ctx.foods[a.target_id]
		var kg := f.take_reserved(a.reservation_id, float(a.state.get("kg", 0.0)))
		if kg <= 0.0:
			return ActionResult.fail("unavailable", "Nichts entnommen.")
		ctx.ledger.taken_from_sources_kg += kg
		ctx.ledger.animal_eaten_kg += kg
		sys.book["eaten_food_kg"] += kg
		sys.digest(an, kg, sys.food_props(f.food_id), "plant")
		a.consumed = {"food": f.id, "kg": kg}
		return ActionResult.success("%.0f g %s gefressen" % [kg * 1000.0, f.food_id], {"done": true})
	if ctx.items.has(a.target_id):
		var it: FoodItem = ctx.items[a.target_id]
		var kg2 := it.mass_kg
		var meat := it.food_id in ["F005", "F006", "F007"]
		var fid := it.food_id
		ctx.executor.release(a.reservation_id, "gefressen")
		a.reservation_id = 0
		ctx.remove_item(it.id, "von Tier #%d gefressen" % an.id)
		ctx.ledger.animal_eaten_kg += kg2
		sys.book["eaten_meat_kg" if meat else "eaten_food_kg"] += kg2
		sys.digest(an, kg2, sys.food_props(fid), "meat" if meat else "plant")
		a.consumed = {"item": a.target_id, "kg": kg2}
		return ActionResult.success("Portion %s (%.0f g) gefressen" % [fid, kg2 * 1000.0], {"done": true})
	return ActionResult.fail("target_lost", "Nahrung weg.")


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 1.0
