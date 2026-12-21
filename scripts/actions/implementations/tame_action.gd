class_name TameAction
extends ActionImpl
## Alpha 1.11 (Prompt 8 §11, §13; Plan Z1–Z5): Handlungen der Wesen mit einem Tier (target = Tier-ID). Typ = Vorgang:
##   approach_animal – sich langsam nähern und ruhig in der Nähe bleiben (params.seconds); gute Kontakte, solange das Tier
##                     nicht flieht; flieht es vor diesem Wesen, ist das ein (kleiner) bedrohlicher Kontakt
##   feed_animal     – dem Tier die getragene oder gehaltene Portion geben (es frisst sie wirklich: Nahrungsbilanz „von Tieren
##                     gefressen“); guter Kontakt, stärker bei Hunger; kurz nach dem Signal „folgen“ ist es eine Belohnung
##   signal_follow   – Signal „folgen“: ein zahmes Tier, das die Antwort gelernt hat, folgt dem Wesen (params.seconds);
##                     sonst übt das Tier die Antwort nur ein wenig (gelernt wird mit Belohnung)
## Kein Freischalter: alle Wirkungen laufen über AnimalRelation.

func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var hc := AnimalRelation.cfg(ctx)
	match a.type:
		"approach_animal":
			return float(a.params.get("seconds", 30.0))
		"feed_animal":
			return 3.0
		"signal_follow":
			return 1.5
	return 2.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var an: Animal = ctx.animal(a.target_id)
	if an == null or not an.alive:
		return ActionResult.fail("bad_target", "Kein lebendes Tier.")
	var d := ctx.distance_xz(cr.position, an.position)
	var hc := AnimalRelation.cfg(ctx)
	match a.type:
		"approach_animal":
			if d > 10.0:
				return ActionResult.fail("out_of_reach", "Tier zu weit weg (%.1f m)." % d)
		"feed_animal":
			if d > float(hc.get("feed", {}).get("reach_m", 1.2)):
				return ActionResult.fail("out_of_reach", "Tier nicht in Reichweite (%.1f m)." % d)
			var iid := _food_in_hand(cr, ctx)
			if iid == 0:
				return ActionResult.fail("no_food", "Keine Portion in der Hand.")
			if not _suits(ctx, an, (ctx.items[iid] as FoodItem).food_id):
				return ActionResult.fail("not_eaten", "%s frisst so etwas nicht." % str(an.species_def(ctx).get("name", an.species_id)))
		"signal_follow":
			if d > 12.0:
				return ActionResult.fail("out_of_reach", "Tier zu weit weg für das Signal (%.1f m)." % d)
	return ActionResult.success()


static func _food_in_hand(cr: Creature, ctx: LifeContext) -> int:
	if cr.carried_item_id != 0 and ctx.items.has(cr.carried_item_id):
		return cr.carried_item_id
	if cr.held_object_id != 0 and ctx.items.has(cr.held_object_id):
		return cr.held_object_id
	return 0


## Passt die Nahrung zur Art? Pflanzenfresser: Pflanzennahrung; Fleischfresser: Fleisch, Fett, Innereien, Fisch; Allesfresser: beides.
static func _suits(ctx: LifeContext, an: Animal, food_id: String) -> bool:
	var meat := food_id in ["F004", "F005", "F006", "F007"]
	var diet := str(an.species_def(ctx).get("diet", "herbivore"))
	return diet == "omnivore" or (diet == "carnivore" and meat) or (diet == "herbivore" and not meat)


func start(a: GameAction, ctx: LifeContext) -> ActionResult:
	a.state["last_contact"] = 0.0
	a.state["contacts"] = 0
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var an: Animal = ctx.animal(a.target_id)
	if an == null or not an.alive:
		return ActionResult.fail("target_lost", "Tier weg.")
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	match a.type:
		"approach_animal":
			return _approach_step(a, ctx, cr, an, dt, d)
		"feed_animal":
			if a.elapsed_s < d:
				return ActionResult.success()
			return _feed(a, ctx, cr, an)
		"signal_follow":
			if a.elapsed_s < d:
				return ActionResult.success()
			return _signal(a, ctx, cr, an)
	return ActionResult.fail("bad_op", "Unbekannter Vorgang.")


func _approach_step(a: GameAction, ctx: LifeContext, cr: Creature, an: Animal, dt: float, total: float) -> ActionResult:
	var hc := AnimalRelation.cfg(ctx)
	var ac: Dictionary = hc.get("approach", {})
	# Flieht das Tier gerade vor diesem Wesen? → bedrohlicher Kontakt, Abbruch
	if an.goal.get("type", "") == "flee" and int(an.goal.get("id", 0)) == cr.id:
		AnimalRelation.negative(ctx, an, cr.id, "flee_trigger")
		return ActionResult.fail("animal_fled", "Das Tier flieht (%s)." % an.behavior_reason)
	var dist := ctx.distance_xz(cr.position, an.position)
	var stop := float(ac.get("stop_m", 1.4))
	if dist > stop:
		# langsam und gerade auf das Tier zu (nur über begehbare Spalten)
		var v := maxf(0.05, cr.speed_m_s(ctx) * float(ac.get("speed_factor", 0.4)))
		var stepm := minf(v * dt, dist - stop)
		var dir := Vector3(an.position.x - cr.position.x, 0, an.position.z - cr.position.z).normalized()
		var np := cr.position + dir * stepm
		var col := ctx.nav.world_to_col(np)
		if ctx.nav.in_bounds(col) and ctx.nav.is_walkable(col):
			np.y = ctx.nav.ground_y(col)
			cr.position = np
			cr.heading = atan2(dir.z, dir.x)
			cr.tick_moved_m += stepm
	else:
		a.state["near_s"] = float(a.state.get("near_s", 0.0)) + dt
		if float(a.state["near_s"]) - float(a.state["last_contact"]) >= float(ac.get("contact_s", 3.0)):
			a.state["last_contact"] = float(a.state["near_s"])
			a.state["contacts"] = int(a.state["contacts"]) + 1
			AnimalRelation.positive(ctx, an, cr.id, "approach")
	if a.elapsed_s >= total:
		var e := AnimalRelation.rel(an, cr.id)
		_note(ctx, cr, an)
		a.consumed = {"animal": an.id, "contacts": int(a.state["contacts"]), "fam": float(e.get("fam", 0.0)), "trust": float(e.get("trust", 0.0))}
		return ActionResult.success("ruhig beim Tier (%d gute Kontakte; %s)" % [int(a.state["contacts"]), AnimalRelation.describe(ctx, an, cr.id)], {"done": true})
	return ActionResult.success()


func _feed(a: GameAction, ctx: LifeContext, cr: Creature, an: Animal) -> ActionResult:
	var hc := AnimalRelation.cfg(ctx)
	var iid := _food_in_hand(cr, ctx)
	if iid == 0:
		return ActionResult.fail("no_food", "Portion weg.")
	var hunger := an.metabolism.hunger()
	if hunger < float(hc.get("feed", {}).get("hunger_min", 0.15)):
		return ActionResult.fail("not_hungry", "Das Tier ist satt (Hunger %.0f %%) und frisst nicht." % (hunger * 100.0))
	if an.goal.get("type", "") == "flee" and int(an.goal.get("id", 0)) == cr.id:
		AnimalRelation.negative(ctx, an, cr.id, "flee_trigger")
		return ActionResult.fail("animal_fled", "Das Tier flieht.")
	var it: FoodItem = ctx.items[iid]
	var kg := it.mass_kg
	var fid := it.food_id
	var meat := fid in ["F004", "F005", "F006", "F007"]
	if cr.carried_item_id == iid:
		cr.carried_item_id = 0
	if cr.held_object_id == iid:
		cr.held_object_id = 0
	it.carrier_id = 0
	ctx.remove_item(iid, "von Tier #%d aus der Hand gefressen" % an.id)
	ctx.ledger.animal_eaten_kg += kg
	var sys: AnimalSystem = ctx.animals_sys
	sys.book["eaten_meat_kg" if meat else "eaten_food_kg"] += kg
	sys.digest(an, kg, sys.food_props(fid), "meat" if meat else "plant")
	var e := AnimalRelation.positive(ctx, an, cr.id, "feed", 0.5 + 1.5 * hunger)
	var rewarded := ctx.now() - float(e.get("sig_t", -1e9)) <= float(hc.get("follow", {}).get("signal_s", 30.0))
	var fl := AnimalRelation.learn_follow(ctx, an, cr.id, true) if rewarded else float(e.get("follow", 0.0))
	_note(ctx, cr, an)
	ctx.publish({"type": "animal_fed", "actor": cr.id, "target": an.id, "position": an.position,
		"consequences": {"food": fid, "kg": snappedf(kg, 0.001), "trust": float(e.get("trust", 0.0)), "fam": float(e.get("fam", 0.0)), "rewarded": rewarded}, "visibility_m": 8.0})
	a.consumed = {"item": iid, "kg": kg, "trust": float(e.get("trust", 0.0)), "follow": fl}
	return ActionResult.success("Tier frisst %.0f g %s aus der Hand (%s)" % [kg * 1000.0, fid, AnimalRelation.describe(ctx, an, cr.id)], {"done": true})


func _signal(a: GameAction, ctx: LifeContext, cr: Creature, an: Animal) -> ActionResult:
	var e := AnimalRelation.rel(an, cr.id)
	e["sig_t"] = snappedf(ctx.now(), 0.1)
	if AnimalRelation.follows(ctx, an, cr.id):
		an.goal = {"type": "follow", "id": cr.id, "since": ctx.now()}
		an.next_decision_t = ctx.now()
		a.consumed = {"animal": an.id, "follows": true}
		return ActionResult.success("%s folgt (%s)" % [str(an.species_def(ctx).get("name", an.species_id)), AnimalRelation.describe(ctx, an, cr.id)], {"done": true})
	var f := AnimalRelation.learn_follow(ctx, an, cr.id, false)
	a.consumed = {"animal": an.id, "follows": false, "follow": f}
	return ActionResult.success("Signal gegeben – das Tier folgt noch nicht (%s)" % AnimalRelation.describe(ctx, an, cr.id), {"done": true})


## Wissen des Wesens (nur Wahrgenommenes): mit welchen Tieren es Kontakt hatte und wie sie reagierten.
static func _note(ctx: LifeContext, cr: Creature, an: Animal) -> void:
	var kn: Dictionary = cr.tech.get("animals", {})
	kn[str(an.id)] = {"species": an.species_id, "t": snappedf(ctx.now(), 0.1), "calm": AnimalRelation.value(an, cr.id, "trust") >= 0.3,
		"follows": AnimalRelation.follows(ctx, an, cr.id)}
	cr.tech["animals"] = kn


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	return 2.0 if a.type == "approach_animal" else 1.0
