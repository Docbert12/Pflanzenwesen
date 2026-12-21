class_name HusbandryBehavior
extends RefCounted
## Alpha 1.11 (Prompt 8 §11–14, Plan Z5, L7): Zähmung und Anbau im Entscheider der Wesen – Optionen, kein zweiter Entscheider,
## kein Freischalter. Jede Option gründet auf dem eigenen Wissen des Wesens:
##   approach_animal – satt, neugierig, ein Pflanzen- oder Allesfresser in Sicht, der nicht flieht → ruhig hingehen
##   feed_animal     – trägt eine passende Portion, ein vertrautes Tier (Vertrautheit ≥ 0,2) in der Nähe → füttern
##   lead_animal     – ein Tier folgt diesem Wesen (gelernt) → Signal „folgen“ geben (es bleibt in der Nähe)
##   sow_seed        – trägt Körner einer Art, deren Keimung es selbst gesehen hat, Jahreszeit mit Keimung, nahe dem Lebensbaum
##                     → säen (auf vorbereitetem Boden, sonst erst Boden vorbereiten)
## Begrenztes Budget je Spieltag (agriculture.json → decision.budget_per_day), damit Versorgung und Überleben weiterlaufen.

static func hcfg(ctx: LifeContext) -> Dictionary:
	return AnimalRelation.cfg(ctx)


static func acfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("agriculture") if ctx.db != null else {}


static func _budget_ok(cr: Creature, ctx: LifeContext, key: String) -> bool:
	var day := ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	var b: Dictionary = cr.tech.get("husbandry_budget", {})
	if int(b.get("day", -1)) != day:
		return true
	return int(b.get(key, 0)) < int(acfg(ctx).get("decision", {}).get("budget_per_day", 3))


static func _spend(cr: Creature, ctx: LifeContext, key: String) -> void:
	var day := ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	var b: Dictionary = cr.tech.get("husbandry_budget", {})
	if int(b.get("day", -1)) != day:
		b = {"day": day}
	b[key] = int(b.get(key, 0)) + 1
	cr.tech["husbandry_budget"] = b


static func options(cr: Creature, ctx: LifeContext, food_u: float, free: float, hungry: bool) -> Array:
	var out: Array = []
	if hungry:
		return out
	# ── Tiere ──
	if ctx.animals_sys != null and ctx.animals_sys.enabled and not ctx.animals.is_empty():
		var sys: AnimalSystem = ctx.animals_sys
		var best: Animal = null
		var bd := 1e9
		for aid in sys.nearby_animals(cr.position, 12.0):
			var an: Animal = ctx.animals[aid]
			if not an.alive or str(sys.species(an.species_id).get("diet", "")) == "carnivore":
				continue
			if an.goal.get("type", "") == "flee":
				continue
			var d := ctx.distance_xz(cr.position, an.position)
			if d < bd:
				best = an
				bd = d
		if best != null:
			var fam := AnimalRelation.value(best, cr.id, "fam")
			if AnimalRelation.follows(ctx, best, cr.id) and best.goal.get("type", "") != "follow":
				out.append({"id": "lead_animal", "goal": "work", "u": 0.25 * free, "parts": {"tier_führen": 0.25 * free}, "animal": best.id})
			if cr.carried_item_id != 0 and ctx.items.has(cr.carried_item_id) and fam >= 0.2 and food_u < 0.5 \
					and TameAction._suits(ctx, best, (ctx.items[cr.carried_item_id] as FoodItem).food_id) and _budget_ok(cr, ctx, "feed"):
				var pf := {"füttern": 0.35 * free * (0.5 + cr.personality.v("neugier"))}
				out.append({"id": "feed_animal", "goal": "social", "u": float(pf["füttern"]), "parts": pf, "animal": best.id})
			elif bd <= 10.0 and _budget_ok(cr, ctx, "approach") and not AnimalRelation.is_tame(ctx, best, cr.id):
				var pa := {"neugier": 0.18 * free * (0.3 + cr.personality.v("neugier")), "weg": -minf(0.1, 0.01 * bd)}
				out.append({"id": "approach_animal", "goal": "explore", "u": float(pa["neugier"]) + float(pa["weg"]), "parts": pa, "animal": best.id})
	# ── Anbau ──
	if ctx.farm != null and ctx.farm.eco() != null and cr.carried_item_id != 0 and ctx.items.has(cr.carried_item_id):
		var it: FoodItem = ctx.items[cr.carried_item_id]
		var sid: String = ctx.farm.seed_species_of_food(it.food_id)
		if sid != "" and FarmSystem.level(cr, sid) >= 2 and _germ_season(ctx, sid) and food_u < 0.4 and _budget_ok(cr, ctx, "sow"):
			var home := ctx.tree_center()
			if ctx.distance_xz(cr.position, home) <= 25.0:
				var ps := {"säen": float(acfg(ctx).get("decision", {}).get("sow_weight", 0.35)) * free}
				out.append({"id": "sow_seed", "goal": "work", "u": float(ps["säen"]), "parts": ps, "species": sid})
	return out


static func _germ_season(ctx: LifeContext, sid: String) -> bool:
	var e: EcologySystem = ctx.farm.eco()
	var sname: String = EcologySystem.SEASONS[clampi(ctx.day_night.calendar.season_index(ctx.now()), 0, 3)] if ctx.day_night != null and ctx.day_night.seasons else "Frühling"
	return float(e.species(sid).get("seed", {}).get("germ_seasons", {}).get(sname, 0.0)) > 0.0


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	match str(o["id"]):
		"approach_animal", "feed_animal", "lead_animal":
			var an: Animal = ctx.animal(int(o["animal"]))
			if an == null:
				return {"ok": false, "state": "", "reason": "Tier weg"}
			var d := ctx.distance_xz(cr.position, an.position)
			var t := "signal_follow" if o["id"] == "lead_animal" else str(o["id"])
			var reach := 1.1 if t == "feed_animal" else (11.0 if t == "signal_follow" else 9.0)
			if d > reach:
				var r0 := ctx.executor.request(cr.id, "move_to", 0, an.position, {"arrive_radius_m": reach * 0.8})
				return {"ok": (r0["result"] as ActionResult).ok, "state": "geht_zum_tier", "reason": "geht zu %s #%d (%.1f m)" % [str(an.species_def(ctx).get("name", an.species_id)), an.id, d]}
			var r := ctx.executor.request(cr.id, t, an.id, null, {"seconds": 30.0} if t == "approach_animal" else {})
			if (r["result"] as ActionResult).ok:
				_spend(cr, ctx, "feed" if t == "feed_animal" else "approach")
			return {"ok": (r["result"] as ActionResult).ok, "state": {"approach_animal": "nähert_sich", "feed_animal": "füttert", "signal_follow": "führt"}[t],
				"reason": "%s %s #%d" % [{"approach_animal": "nähert sich ruhig", "feed_animal": "füttert", "signal_follow": "ruft"}[t], str(an.species_def(ctx).get("name", an.species_id)), an.id]}
		"sow_seed":
			var home := ctx.tree_center()
			var spot = _sow_spot(cr, ctx, home)
			if spot == null:
				return {"ok": false, "state": "", "reason": "kein Platz zum Säen"}
			var sp: Vector3 = spot
			if ctx.distance_xz(cr.position, sp) > 1.2:
				var r1 := ctx.executor.request(cr.id, "move_to", 0, sp, {"arrive_radius_m": 0.8})
				return {"ok": (r1["result"] as ActionResult).ok, "state": "geht_säen", "reason": "geht zu einer Stelle zum Säen (%.1f m)" % ctx.distance_xz(cr.position, sp)}
			var cell: int = ctx.farm.eco().cell_of(sp)
			if not ctx.farm.prepared(cell):
				var r2 := ctx.executor.request(cr.id, "prepare_soil", 0, sp, {"keep": str(o["species"])})
				return {"ok": (r2["result"] as ActionResult).ok, "state": "bereitet_vor", "reason": "lockert den Boden zum Säen"}
			var r3 := ctx.executor.request(cr.id, "sow_seed", 0, sp, {"object": cr.carried_item_id})
			if (r3["result"] as ActionResult).ok:
				_spend(cr, ctx, "sow")
			return {"ok": (r3["result"] as ActionResult).ok, "state": "sät", "reason": "sät %s (selbst gesehene Keimung)" % str(o["species"])}
	return {"ok": false, "state": "", "reason": "unbekannt"}


## Stelle zum Säen: eigenes Feld (schon vorbereitet) oder freie begehbare Landstelle 4–8 m vom Lebensbaum.
static func _sow_spot(cr: Creature, ctx: LifeContext, home: Vector3):
	var e: EcologySystem = ctx.farm.eco()
	for cell in SaveManager.sorted_keys(ctx.farm.fields):
		var fd: Dictionary = ctx.farm.fields[cell]
		if cr.id in fd.get("sown_by", []) or int(fd.get("prepared_by", 0)) == cr.id:
			return Vector3((float(int(cell) % e.gw) + 0.5) * e.grid_m, cr.position.y, (float(int(cell) / e.gw) + 0.5) * e.grid_m)
	for k in 16:
		var a := float(k) * 0.785 + float(cr.id % 7) * 0.3
		var r := 4.0 + float(k % 3) * 2.0
		var p := home + Vector3(cos(a) * r, 0, sin(a) * r)
		var col := ctx.nav.world_to_col(p)
		if ctx.nav.in_bounds(col) and ctx.nav.is_walkable(col) and ctx.terrain.water_depth_m(col.x, col.y) <= 0.0 and e.land_of(e.cell_of(p)) >= 0.5:
			p.y = ctx.nav.ground_y(col)
			return p
	return null
