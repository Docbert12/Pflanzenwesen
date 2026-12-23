class_name DepositFoodAction
extends ActionImpl
## Alpha 1.5.1 (Plan F6): getragene Portion in einen Vorratsplatz (Lager mit kind „nahrung“) legen. Die Portion bleibt
## ein eigenes Weltobjekt und liegt danach am Boden im Bereich des Vorrats (Inhalt des Lagers); Kapazität geprüft.

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.ecology_cfg("stores").get("deposit_s", 1.0))


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var s: StoragePlace = ctx.storages.get(a.target_id, null)
	if s == null or s.kind != FoodStoreSystem.KIND:
		return ActionResult.fail("no_storage", "Kein Vorrat #%d." % a.target_id)
	var it: FoodItem = ctx.items.get(cr.carried_item_id, null) if cr.carried_item_id != 0 else null
	if it == null:
		return ActionResult.fail("nothing_held", "Trägt keine Portion.")
	if float(FoodStoreSystem.used(ctx, s)["kg"]) + it.mass_kg > s.capacity_kg + 1e-9:
		return ActionResult.fail("full", "Vorrat #%d ist voll." % s.id)
	if not StorageSystem.inside(s, cr.position, 0.6):
		return ActionResult.fail("out_of_reach", "Vorrat #%d außer Reichweite." % s.id)
	return ActionResult.success()


func start(a: GameAction, ctx: LifeContext) -> ActionResult:
	a.state["duration_s"] = float(ctx.ecology_cfg("stores").get("deposit_s", 1.0))
	return ActionResult.success()


func validate_step(a: GameAction, ctx: LifeContext) -> ActionResult:
	if not ctx.storages.has(a.target_id):
		return ActionResult.fail("no_storage", "Vorrat existiert nicht mehr.")
	if ctx.creature(a.actor_id).carried_item_id == 0:
		return ActionResult.fail("nothing_held", "Portion ist nicht mehr in der Hand.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := float(a.state.get("duration_s", 1.0))
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var s: StoragePlace = ctx.storages[a.target_id]
	var it: FoodItem = ctx.items.get(cr.carried_item_id, null)
	if it == null:
		return ActionResult.fail("nothing_held", "Portion ist weg.")
	# belegte Lagen, jede einmal (im vollen Vorrat liegen hunderte Portionen übereinander – Alpha 1.5.1, Leistung)
	var taken := {}
	for iid in s.contents:
		var o: FoodItem = ctx.items.get(int(iid), null)
		if o != null:
			taken[o.position] = true
	var k := 0
	while true:
		var p := FoodStoreSystem.slot_of(s, k)
		var busy := false
		for op in taken:
			if (op as Vector3).distance_to(p) < 0.05:
				busy = true
				break
		if not busy or k > 200:
			it.position = p
			break
		k += 1
	it.carrier_id = 0
	cr.carried_item_id = 0
	cr.social.erase("store_item")
	s.contents.append(it.id)
	s.add_history(ctx.now(), "Portion #%d (%.2f kg %s) eingelagert von #%d" % [it.id, it.mass_kg, it.food_id, cr.id])
	ctx.log_event("food_stored", [cr.id, s.id], {"item": it.id, "kg": it.mass_kg, "food": it.food_id})
	FoodStoreSystem.join_small(ctx, s)      # Alpha 1.9: kleine Portionen zu vollen Bissen zusammenlegen
	# Alpha 1.8: Anlass für die Problemlöse-Schleife – viele einzelne Gänge mit je einer Portion
	var season: int = ctx.day_night.calendar.season_index(ctx.now()) if ctx.day_night.seasons else 0
	var trips: Dictionary = cr.tech.get("store_trips", {})
	var key := str(season)
	trips = {key: int(trips.get(key, 0)) + 1}
	cr.tech["store_trips"] = trips
	if int(trips[key]) >= int(ctx.tc("problems").get("store_trips_need", 4)):
		ProblemSolver.note_need(cr, "behaelter", float(ctx.tc("problems").get("store_need", 0.5)), "viele einzelne Gänge zum Vorrat (%d)" % int(trips[key]), ctx)
	return ActionResult.success("Portion eingelagert.", {"done": true})
