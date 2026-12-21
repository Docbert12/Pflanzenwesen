class_name ProvisionBehavior
extends RefCounted
## Alpha 1.11 (D21): Gären, Salz und Bienen im Entscheider der Wesen – Optionen, kein zweiter Entscheider, kein Freischalter.
## Jede Option gründet auf Wahrnehmung oder eigenem Wissen:
##   raid_hive      – hungrig, ein Bienenvolk in Sicht (Umkreis radius_m) mit Honig → hingehen und Honig nehmen (Stiche!)
##   take_ferment   – hungrig, kennt die Gärung (selbst gekostet), ein Gäransatz mit Produkt in der Nähe → eine Portion nehmen
##   start_ferment  – satt, kennt die Gärung, trägt vergärbare Nahrung, ein dichtes Gefäß mit Wasser liegt in der Nähe → hineingeben
##   scrape_salt    – satt und neugierig, sieht Salzkristalle in einem Gefäß → abkratzen (Salz kennen)
##   salt_food      – trägt Fleisch oder Fisch und hält Salz (kennt Salz) → einsalzen
## Budget je Spieltag (bees/ferment → decision.budget_per_day).

const SALTABLE := ["F004", "F005", "F007", "F002"]


static func _budget_ok(cr: Creature, ctx: LifeContext, key: String, limit: int) -> bool:
	var day := ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	var b: Dictionary = cr.tech.get("provision_budget", {})
	return int(b.get("day", -1)) != day or int(b.get(key, 0)) < limit


static func _spend(cr: Creature, ctx: LifeContext, key: String) -> void:
	var day := ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	var b: Dictionary = cr.tech.get("provision_budget", {})
	if int(b.get("day", -1)) != day:
		b = {"day": day}
	b[key] = int(b.get(key, 0)) + 1
	cr.tech["provision_budget"] = b


static func _fm(ctx: LifeContext) -> FarmModule:
	return ctx.modules.get_module("ecology.farm") as FarmModule if ctx.modules != null else null


static func options(cr: Creature, ctx: LifeContext, food_u: float, free: float, hungry: bool) -> Array:
	var out: Array = []
	var fm := _fm(ctx)
	if fm == null or ctx.ferment == null:
		return out
	var ag: Dictionary = ctx.db.config("agriculture")
	var hunger := cr.metabolism.hunger()
	# ── Bienen: Honig rauben ──
	var bd: Dictionary = ag.get("bees", {}).get("decision", {})
	if not fm.bees.colonies.is_empty() and hunger >= float(bd.get("hunger", 0.45)) and cr.carried_item_id == 0 \
			and _budget_ok(cr, ctx, "hive", int(bd.get("budget_per_day", 2))):
		var c := fm.bees.colony_near(cr.position, float(bd.get("radius_m", 10.0)))
		if not c.is_empty() and float(c["honey"]) > 0.5:
			var smoke := ctx.fire != null and float(ctx.fire.power_near(c["pos"], 2.5)["power_w"]) >= 150.0
			var pr := {"hunger": 0.5 * food_u, "honig": 0.15, "stiche": 0.0 if smoke else -0.12 * float(c["bees"])}
			out.append({"id": "raid_hive", "goal": "food", "u": float(pr["hunger"]) + float(pr["honig"]) + float(pr["stiche"]), "parts": pr, "colony": int(c["id"])})
	var know := FermentSystem.knows(cr)
	var fd: Dictionary = ag.get("ferment", {}).get("decision", {})
	var radius := float(fd.get("radius_m", 12.0))
	# ── Gärgut nehmen (hungrig, kennt Gärung) ──
	if know and hungry and cr.carried_item_id == 0 and not ctx.ferment.batches.is_empty():
		var best := 0
		var bdist := INF
		for vid in SaveManager.sorted_keys(ctx.ferment.batches):
			var b: Dictionary = ctx.ferment.batches[vid]
			var prod: Dictionary = ctx.ferment.product_of(b)
			if str(prod["food_id"]) == "" or str(prod["food_id"]) == "verdorben":
				continue
			var d := ctx.distance_xz(cr.position, b["pos"])
			if d <= radius and d < bdist:
				bdist = d
				best = int(vid)
		if best != 0:
			var pt := {"hunger": 0.55 * food_u, "weg": -minf(0.15, 0.01 * bdist)}
			out.append({"id": "take_ferment", "goal": "food", "u": float(pt["hunger"]) + float(pt["weg"]), "parts": pt, "vessel": best})
	if hungry:
		return out
	# ── Gäransatz beginnen (satt, kennt Gärung, trägt vergärbare Nahrung) ──
	if know and cr.carried_item_id != 0 and ctx.items.has(cr.carried_item_id) and food_u < 0.4 \
			and _budget_ok(cr, ctx, "ferment", int(fd.get("budget_per_day", 3))):
		var it: FoodItem = ctx.items[cr.carried_item_id]
		var sub: String = ctx.ferment.substrate_of(it.food_id)
		if sub != "":
			var v := _vessel_near(cr, ctx, radius, sub, it.mass_kg * float(ag.get("ferment", {}).get("water_per_kg", {}).get(sub, 0.0)))
			if v != 0:
				var pf := {"vorrat": 0.3 * free * (0.5 + cr.personality.v("neugier"))}
				out.append({"id": "start_ferment", "goal": "work", "u": float(pf["vorrat"]), "parts": pf, "vessel": v})
	# ── Salz ──
	if not ctx.farm.salt_solid.is_empty() and _budget_ok(cr, ctx, "salt", 2):
		for vid in SaveManager.sorted_keys(ctx.farm.salt_solid):
			var p = ctx.position_of(int(vid))
			if p != null and ctx.distance_xz(cr.position, p) <= 8.0 and float(ctx.farm.salt_solid[vid]) >= 0.005:
				var ps := {"neugier": 0.2 * free * (0.3 + cr.personality.v("neugier"))}
				out.append({"id": "scrape_salt", "goal": "explore", "u": float(ps["neugier"]), "parts": ps, "vessel": int(vid)})
				break
	if cr.carried_item_id != 0 and ctx.items.has(cr.carried_item_id) and cr.held_object_id != 0 and bool(cr.tech.get("salt_known", false)):
		var it2: FoodItem = ctx.items[cr.carried_item_id]
		var mp: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
		if mp != null and mp.material_id == "salt" and it2.food_id in SALTABLE and it2.salt < 0.05:
			var pz := {"vorrat": 0.3 * free}
			out.append({"id": "salt_food", "goal": "work", "u": float(pz["vorrat"]), "parts": pz})
	return out


## Dichtes Gefäß am Boden im Umkreis mit genug Wasser (oder Ansatz derselben Art), frei von anderem Gärgut.
static func _vessel_near(cr: Creature, ctx: LifeContext, r: float, sub: String, water_need_l: float) -> int:
	var best := 0
	var bd := INF
	var ids: Array = SaveManager.sorted_keys(ctx.farm.water_in)
	for vid in SaveManager.sorted_keys(ctx.ferment.batches):
		if not vid in ids:
			ids.append(vid)
	for vid in ids:
		var b: Dictionary = ctx.ferment.batches.get(int(vid), {})
		if not b.is_empty() and str(b["substrate"]) != sub:
			continue
		if b.is_empty() and float(ctx.farm.water_in.get(vid, 0.0)) < water_need_l * 0.5:
			continue
		if ConstructionSystem.carrier_of(ctx, int(vid)) != 0:
			continue
		var p = ctx.position_of(ConstructionSystem.top_id(ctx, int(vid)))
		if p == null:
			continue
		var d := ctx.distance_xz(cr.position, p)
		if d <= r and d < bd:
			bd = d
			best = int(vid)
	return best


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var fm := _fm(ctx)
	match str(o["id"]):
		"raid_hive":
			var c: Dictionary = fm.bees.colonies.get(int(o["colony"]), {})
			if c.is_empty():
				return {"ok": false, "state": "", "reason": "Bienenvolk weg"}
			var d := ctx.distance_xz(cr.position, c["pos"])
			if d > 1.4:
				var r0 := ctx.executor.request(cr.id, "move_to", 0, c["pos"], {"arrive_radius_m": 1.0})
				return {"ok": (r0["result"] as ActionResult).ok, "state": "geht_zum_bienenvolk", "reason": "geht zum Bienenvolk (%.1f m)" % d}
			var r := ctx.executor.request(cr.id, "harvest_hive", 0, null, {"colony": int(c["id"])})
			if (r["result"] as ActionResult).ok:
				_spend(cr, ctx, "hive")
			return {"ok": (r["result"] as ActionResult).ok, "state": "nimmt_honig", "reason": "nimmt Honig aus dem Bienenvolk"}
		"take_ferment", "start_ferment", "scrape_salt":
			var vid := int(o["vessel"])
			var p = ctx.position_of(ConstructionSystem.top_id(ctx, vid))
			if p == null:
				return {"ok": false, "state": "", "reason": "Gefäß weg"}
			var d2 := ctx.distance_xz(cr.position, p)
			if d2 > 1.1:
				var r1 := ctx.executor.request(cr.id, "move_to", 0, p, {"arrive_radius_m": 0.8})
				return {"ok": (r1["result"] as ActionResult).ok, "state": "geht_zum_gefäß", "reason": "geht zum Gefäß #%d (%.1f m)" % [vid, d2]}
			var t: String = {"take_ferment": "take_ferment", "start_ferment": "ferment_food", "scrape_salt": "scrape_salt"}[str(o["id"])]
			var r2 := ctx.executor.request(cr.id, t, vid)
			if (r2["result"] as ActionResult).ok:
				_spend(cr, ctx, {"take_ferment": "take", "start_ferment": "ferment", "scrape_salt": "salt"}[str(o["id"])])
			return {"ok": (r2["result"] as ActionResult).ok, "state": {"take_ferment": "nimmt_gärgut", "ferment_food": "setzt_an", "scrape_salt": "kratzt_salz"}[t],
				"reason": {"take_ferment": "nimmt Gegorenes aus dem Gefäß", "ferment_food": "gibt Nahrung zum Gären ins Gefäß (selbst gekostet)", "scrape_salt": "kratzt Salzkristalle ab"}[t]}
		"salt_food":
			var r3 := ctx.executor.request(cr.id, "salt_food", 0, null, {"salt": cr.held_object_id})
			if (r3["result"] as ActionResult).ok:
				_spend(cr, ctx, "salt")
			return {"ok": (r3["result"] as ActionResult).ok, "state": "salzt_ein", "reason": "salzt die Portion ein"}
	return {"ok": false, "state": "", "reason": "unbekannt"}
