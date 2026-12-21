class_name PreserveSystem
extends RefCounted
## Alpha 1.11 (Roadmap 1.11 „Haltbarmachen“, Plan H1–H5): Trocknen an Luft und Sonne, Räuchern am Feuer, Fett auslassen,
## Gerben. Wasser verdampft (Nahrungsbilanz „getrocknet“), die Energie der Portion bleibt (mehr Energie je kg); der
## Verderb sinkt mit dem Zustand (FoodItem.preserve_factor). Ohne Haltbarmachen verdirbt ein Vorrat wie bisher.
## Trocknen nur für ausgebreitete Portionen (Handlung dry_food: dünn ausgelegt; ein Haufen im Lager trocknet nicht).
## Rohe Haut verrottet (Abnutzung je Tag), gegerbte nicht.

static func pcfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("agriculture").get("preserve", {}) if ctx.db != null else {}


static func food_water(ctx: LifeContext, food_id: String) -> float:
	var d: Dictionary = ctx.db.get_def("food", food_id) if ctx.db != null else {}
	if d.is_empty():
		d = ctx.ecology_cfg("foods").get(food_id, {})
	return float(d.get("water_content", 0.5))


## Wasser verdampft (Masse sinkt, Energie und Nährstoffe bleiben).
static func _lose_water(ctx: LifeContext, it: FoodItem, loss: float) -> void:
	if loss <= 0.0 or it.mass_kg - loss <= 1e-6:
		return
	var e_tot := it.energy_j_per_kg * it.mass_kg
	var n_tot := it.nutrients_g_per_kg * it.mass_kg
	it.mass_kg -= loss
	it.energy_j_per_kg = e_tot / it.mass_kg
	it.nutrients_g_per_kg = n_tot / it.mass_kg
	ctx.ledger.dried_loss_kg += loss


## Ein Schritt über dt Sekunden (vom Modul je Spielminute aufgerufen).
static func step(ctx: LifeContext, dt: float, spread: Dictionary, placed_by: Dictionary = {}) -> Dictionary:
	var pc := pcfg(ctx)
	var h := dt / 3600.0 * (24.0 * 3600.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0
	var out := {"dried": 0, "smoked": 0, "rendered": 0, "tanned": 0}
	var sunny := false
	if ctx.climate != null and ctx.climate.enabled and ctx.day_night != null:
		sunny = ctx.day_night.light(ctx.now()) > 0.3 and float(ctx.climate.weather.rain_mm_h) <= 0.05 and not bool(ctx.climate.weather.snowing)
	var fire_on: bool = ctx.fire != null and ctx.fire.active()
	for iid in SaveManager.sorted_keys(ctx.items):
		var it: FoodItem = ctx.items[iid]
		if it.carrier_id != 0:
			continue
		var w := food_water(ctx, it.food_id)
		# Räuchern (und dabei trocknen) im Rauch eines Feuers
		if fire_on:
			var pn: Dictionary = ctx.fire.power_near(it.position, float(pc.get("smoke_radius_m", 1.2)))
			if float(pn["power_w"]) >= float(pc.get("smoke_min_w", 300.0)):
				if it.smoked < 1.0:
					var b := it.smoked
					it.smoked = minf(1.0, b + float(pc.get("smoke_per_hour", 0.15)) * h)
					_lose_water(ctx, it, it.mass_kg * w * float(pc.get("dry_water_loss", 0.6)) * 0.5 * (it.smoked - b))
					out["smoked"] += 1
					if b < 1.0 and it.smoked >= 1.0:
						ctx.publish({"type": "food_smoked", "actor": int(placed_by.get(iid, 0)), "target": it.id, "position": it.position, "consequences": {"food": it.food_id}, "visibility_m": 4.0})
				if it.food_id == str(pc.get("render_food", "F006")) and it.rendered < 1.0 and float(pn["dist_m"]) <= 0.7:
					var b2 := it.rendered
					it.rendered = minf(1.0, b2 + float(pc.get("render_per_hour", 0.5)) * h)
					_lose_water(ctx, it, it.mass_kg * w * (it.rendered - b2))
					out["rendered"] += 1
		# Trocknen an Luft und Sonne (nur ausgebreitete Portionen)
		if sunny and spread.has(iid) and it.dried < 1.0:
			var b3 := it.dried
			it.dried = minf(1.0, b3 + float(pc.get("dry_per_hour_sun", 0.03)) * h * float(spread[iid]))
			_lose_water(ctx, it, it.mass_kg * w * float(pc.get("dry_water_loss", 0.6)) * (it.dried - b3))
			out["dried"] += 1
			if b3 < 1.0 and it.dried >= 1.0:
				ctx.publish({"type": "food_dried", "actor": int(placed_by.get(iid, 0)), "target": it.id, "position": it.position,
					"consequences": {"food": it.food_id, "rack": float(spread[iid]) > 1.0}, "visibility_m": 4.0})
	# Häute: roh verrotten, im Rauch gerben
	var day := (ctx.day_night.day_length_s if ctx.day_night != null else 900.0)
	for mid in SaveManager.sorted_keys(ctx.material_pieces):
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if str(mp.lithic.get("part", "")) != "hide" or bool(mp.lithic.get("tanned", false)):
			continue
		if fire_on and float(ctx.fire.power_near(mp.position, float(pc.get("smoke_radius_m", 1.2)))["power_w"]) >= float(pc.get("smoke_min_w", 300.0)):
			mp.lithic["smoke_h"] = snappedf(float(mp.lithic.get("smoke_h", 0.0)) + h, 1e-6)
			if float(mp.lithic["smoke_h"]) >= float(pc.get("tan_smoke_hours", 6.0)):
				_tanned(ctx, mp, "Rauch")
				out["tanned"] += 1
				continue
		mp.wear = minf(1.0, mp.wear + float(pc.get("hide_rot_per_day", 0.04)) * dt / day)
	return out


static func _tanned(ctx: LifeContext, mp: MaterialPiece, how: String) -> void:
	mp.lithic["tanned"] = true
	mp.lithic["tan_how"] = how
	mp.label = "Leder (%s)" % ("rauchgegerbt" if how == "Rauch" else "hirngegerbt")
	ctx.publish({"type": "hide_tanned", "actor": 0, "target": mp.id, "position": mp.position, "consequences": {"how": how, "wear": snappedf(mp.wear, 0.001)}, "visibility_m": 4.0})


## Gerben mit Innereien (Hirngerbung): verbraucht tan_innards_kg_per_m2 × Fläche einer Innereien-Portion (F007).
static func tan_with(ctx: LifeContext, cr: Creature, hide_id: int, innards_id: int) -> Dictionary:
	var pc := pcfg(ctx)
	var mp: MaterialPiece = ctx.material_pieces.get(hide_id, null)
	if mp == null or str(mp.lithic.get("part", "")) != "hide":
		return {"ok": false, "message": "keine Haut"}
	if bool(mp.lithic.get("tanned", false)):
		return {"ok": false, "message": "schon gegerbt"}
	if not bool(mp.lithic.get("clean", false)):
		return {"ok": false, "message": "Haut ist roh – erst schaben"}
	var it: FoodItem = ctx.items.get(innards_id, null)
	var area := mp.dims_m.x * mp.dims_m.y
	var need := float(pc.get("tan_innards_kg_per_m2", 0.3)) * area
	if it == null or it.food_id != "F007" or it.mass_kg < need:
		return {"ok": false, "message": "zu wenig Innereien zum Gerben (%.0f g nötig)" % (need * 1000.0)}
	it.mass_kg -= need
	ctx.ledger.used_kg += need
	if it.mass_kg <= 1e-6:
		if cr.carried_item_id == innards_id:
			cr.carried_item_id = 0
		it.carrier_id = 0
		ctx.ledger.used_kg += it.mass_kg
		it.mass_kg = 0.0
		FoodStoreSystem.forget_item(ctx, innards_id)
		ctx.remove_item(innards_id, "zum Gerben verbraucht")
	_tanned(ctx, mp, "Innereien")
	return {"ok": true, "message": "Haut #%d gegerbt (%.0f g Innereien)" % [hide_id, need * 1000.0]}


## Alpha 1.11 (D21, Plan H11 behoben): Öl pressen. Ölhaltige Samen (Saatgut-Stück einer Art aus agriculture.json → oil.species,
## z. B. Wildkohl) zerdrücken und pressen: Öl = Masse × Ölanteil × Ausbeute (mit Stein in der Hand höher als mit bloßen Händen);
## der Rest wird Presskuchen. Beides sind Portionen (Nahrungsbilanz „aus Samen gepresst“); das Saatgut-Stück ist verbraucht,
## seine Wärme geht an die Umgebung.
static func press_oil(ctx: LifeContext, cr: Creature, seed_id: int) -> Dictionary:
	var oc: Dictionary = ctx.db.config("agriculture").get("oil", {})
	var sd: MaterialPiece = ctx.material_pieces.get(seed_id, null)
	if sd == null or str(sd.lithic.get("kind", "")) != "seed":
		return {"ok": false, "message": "kein Saatgut"}
	var frac := float(oc.get("species", {}).get(str(sd.lithic.get("species", "")), 0.0))
	if frac <= 0.0:
		return {"ok": false, "message": "keine Ölsaat"}
	var tool := false
	var held: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null) if cr.held_object_id != seed_id else null
	if held != null and held.material_id in oc.get("press_stones", ["stone", "flint", "blackstone", "deepstone", "limestone"]):
		tool = true
	var y := float(oc.get("yield_stone" if tool else "yield_hand", 0.3 if tool else 0.15))
	var m := sd.mass_kg
	var oil := m * frac * y
	var cake := m - oil
	if ConstructionSystem.carrier_of(ctx, seed_id) == cr.id and cr.held_object_id == seed_id:
		cr.held_object_id = 0
	ctx.sim.thermal.environment_energy_j += sd.thermal_energy_j
	sd.thermal_energy_j = 0.0
	ConstructionSystem.remove_piece(ctx, seed_id)
	var fo: Dictionary = ctx.ecology_cfg("foods")
	var f_oil: Dictionary = fo.get("F017", {})
	var f_cake: Dictionary = fo.get("F018", {})
	var it := ctx.create_item({"food_id": "F017", "kind": "oel", "energy_j_per_kg": float(f_oil.get("nutrition", 230.0)) * 3000.0, "nutrients_g_per_kg": 0.0},
		oil, cr.id, cr.position, 0)
	cr.carried_item_id = it.id
	var cake_it := ctx.create_item({"food_id": "F018", "kind": "presskuchen", "energy_j_per_kg": float(f_cake.get("nutrition", 20.0)) * 3000.0,
		"nutrients_g_per_kg": 1000.0 * (1.0 - float(f_cake.get("water_content", 0.1))) * 0.3}, cake, 0, cr.position + Vector3(0.2, 0, 0), 0)
	ctx.ledger.from_seed_kg += oil + cake
	ctx.publish({"type": "oil_pressed", "actor": cr.id, "target": it.id, "position": cr.position,
		"consequences": {"species": str(sd.lithic.get("species", "")), "oil_kg": snappedf(oil, 0.00001), "cake_kg": snappedf(cake, 0.00001), "stone": tool}, "visibility_m": 4.0})
	return {"ok": true, "item_id": it.id, "cake_id": cake_it.id, "oil_kg": oil,
		"message": "%.1f g Öl gepresst (%s), %.1f g Presskuchen" % [oil * 1000.0, "mit Stein" if tool else "mit den Händen", cake * 1000.0]}
