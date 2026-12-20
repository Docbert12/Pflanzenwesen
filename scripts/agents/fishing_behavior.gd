class_name FishingBehavior
extends RefCounted
## Alpha 1.5.1 (Plan F5): Option „Fischen“ für den DecisionSystem und ihre Umsetzung in Handlungen (move_to, fish).
## Ein Wesen kennt ein Gewässer, wenn dessen Ufer im Umkreis see_water_m liegt (Wasserflächen sieht man weit) oder es
## sich an einen Wasserort erinnert (Erkundungswissen, große Karten). Die erwartete Erfolgsrate ist eigene Erfahrung
## (FishSystem.expected_rate: Laplace aus Versuchen und Fängen) – kein Wissen über den Bestand.

static func spot(cr: Creature, ctx: LifeContext) -> Dictionary:
	if ctx.fish == null or not ctx.fish.enabled:
		return {}
	var fc: Dictionary = ctx.ecology_cfg("fish")
	var s: Dictionary = ctx.fish.nearest_shore(cr.position, float(fc.get("see_water_m", 30.0)))
	if not s.is_empty() or ctx.exploration == null:
		return s
	# erinnerte Wasserorte (Erkundungswissen)
	var e: Dictionary = ctx.exploration.know.get(cr.id, {})
	var best := {}
	for k in (e.get("places", {}) as Dictionary):
		var pl: Dictionary = e["places"][k]
		if str(pl.get("kind", "")) != "wasser":
			continue
		var pp: Array = pl["pos"]
		var s2: Dictionary = ctx.fish.nearest_shore(Vector3(float(pp[0]), float(pp[1]), float(pp[2])), 6.0)
		if s2.is_empty():
			continue
		var x: int = int(s2["shore"]) % int(ctx.fish.size_x)
		var z: int = int(s2["shore"]) / int(ctx.fish.size_x)
		s2["dist"] = Vector2((float(x) + 0.5) * ctx.fish.cell_m - cr.position.x, (float(z) + 0.5) * ctx.fish.cell_m - cr.position.z).length()
		if best.is_empty() or float(s2["dist"]) < float(best["dist"]):
			best = s2
	return best


## Option „fish“ oder {} (nur wenn hungrig, Hände frei, Greifhand und ein bekanntes Gewässer mit Ufer).
static func option(cr: Creature, ctx: LifeContext, food_u: float, surv: float) -> Dictionary:
	if float(cr.caps.get("grasp", 0.0)) <= 0.0:
		return {}
	var s := spot(cr, ctx)
	if s.is_empty() or not s.has("water"):
		return {}
	var dc: Dictionary = ctx.m("decision")
	var fc: Dictionary = ctx.ecology_cfg("fish")
	var rate: float = ctx.fish.expected_rate(cr.id)
	var parts := {"bedarf": food_u * float(fc.get("weight", 0.85)) * (0.4 + rate), "überleben": surv * 0.8,
		"weg": -minf(float(dc.get("walk_cost_max", 0.3)), float(dc.get("walk_cost_per_m", 0.015)) * float(s["dist"]))}
	var u := 0.0
	for k in parts:
		u += float(parts[k])
	return {"id": "fish", "goal": "food", "u": u, "parts": parts, "spot": s}


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var s: Dictionary = o.get("spot", {})
	if s.is_empty():
		return {"ok": false, "state": "", "reason": "kein Gewässer bekannt"}
	var sx: int = int(s["shore"]) % int(ctx.fish.size_x)
	var sz: int = int(s["shore"]) / int(ctx.fish.size_x)
	var wx: int = int(s["water"]) % int(ctx.fish.size_x)
	var wz: int = int(s["water"]) / int(ctx.fish.size_x)
	var cs: float = ctx.fish.cell_m
	var stand := Vector3((float(sx) + 0.5) * cs, ctx.nav.ground_y(Vector2i(sx, sz)), (float(sz) + 0.5) * cs)
	var water := Vector3((float(wx) + 0.5) * cs, stand.y, (float(wz) + 0.5) * cs)
	cr.goal = {"type": "food", "id": 0}
	var reach := float(ctx.ecology_cfg("fish").get("reach_m", 1.3))
	if ctx.distance_xz(cr.position, water) <= reach:
		var r := ctx.executor.request(cr.id, "fish", 0, water)
		if r["result"].ok:
			return {"ok": true, "state": "fischt", "reason": "fischt am Ufer (Gewässer %d, eigene Erfolgsrate %.0f %%)" % [int(s["body"]), 100.0 * ctx.fish.expected_rate(cr.id)]}
		return {"ok": false, "state": "", "reason": r["result"].message}
	var r2 := ctx.executor.request(cr.id, "move_to", 0, stand, {"arrive_radius_m": 0.45})
	if r2["result"].ok:
		return {"ok": true, "state": "geht_zum_ufer", "reason": "geht zum Ufer (%.1f m), um zu fischen" % float(s["dist"])}
	return {"ok": false, "state": "", "reason": r2["result"].message}
