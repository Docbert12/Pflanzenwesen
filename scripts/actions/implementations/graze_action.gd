class_name GrazeAction
extends ActionImpl
## Alpha 1.9 (Plan T6): ein Tier weidet die Blätter einer Pflanze ab (params.plant = Pflanzen-ID des Ökosystems).
## Menge je Handlung behavior.graze_kg_dm Trockenmasse, höchstens die Hälfte der Blätter; Abfuhr aus dem Ökosystem
## (EcologySystem.graze, gebucht), Verdauung und Kot über AnimalSystem.digest.

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.animals_sys.bcfg().get("graze_s", 6.0)) if ctx.animals_sys != null else 6.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if ctx.ecology == null or ctx.animals_sys == null:
		return ActionResult.fail("no_ecology", "Kein Ökosystem.")
	if bool(a.params.get("litter", false)):          # Plan T31: dürres Gras und Laub, wo das Tier steht
		var c: int = ctx.ecology.cell_of(ctx.animal(a.actor_id).position)
		return ActionResult.success() if ctx.ecology.litter_free(c, float(ctx.animals_sys.bcfg().get("litter_min_kg_m2", 0.05))) > 0.005 else ActionResult.fail("unavailable", "Hier liegt kein dürres Futter.")
	var pl: Plant = ctx.ecology.plants.get(int(a.params.get("plant", 0)), null)
	if pl == null or not pl.alive():
		return ActionResult.fail("target_lost", "Pflanze fehlt.")
	var an: Animal = ctx.animal(a.actor_id)
	if ctx.distance_xz(an.position, pl.position) > 1.2:
		return ActionResult.fail("out_of_reach", "Pflanze zu weit weg (%.1f m)." % ctx.distance_xz(an.position, pl.position))
	if pl.leaf < 0.005:
		return ActionResult.fail("unavailable", "Keine Blätter mehr.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var an: Animal = ctx.animal(a.actor_id)
	var want := float(ctx.animals_sys.bcfg().get("graze_kg_dm", 0.05)) * maxf(0.3, an.mass_kg / 15.0)
	if bool(a.params.get("litter", false)):
		var l: Dictionary = ctx.ecology.graze_litter(an.position, want * 2.0, float(ctx.animals_sys.bcfg().get("litter_min_kg_m2", 0.05)))
		if float(l["dm"]) <= 0.0:
			return ActionResult.fail("unavailable", "Hier liegt kein dürres Futter.")
		ctx.animals_sys.book["litter_dm"] = float(ctx.animals_sys.book.get("litter_dm", 0.0)) + float(l["dm"])
		ctx.animals_sys.digest(an, float(l["dm"]), ctx.animals_sys.litter_props(float(l["n"]) / float(l["dm"])), "dry")
		a.consumed = {"plant": 0, "dm_kg": float(l["dm"]), "n_kg": float(l["n"])}
		return ActionResult.success("%.0f g dürres Gras und Laub gefressen" % (float(l["dm"]) * 1000.0), {"done": true})
	var pl: Plant = ctx.ecology.plants.get(int(a.params.get("plant", 0)), null)
	if pl == null or not pl.alive():
		return ActionResult.fail("target_lost", "Pflanze weg.")
	var g: Dictionary = ctx.ecology.graze(pl, want, 0.5)
	if float(g["dm"]) <= 0.0:
		return ActionResult.fail("unavailable", "Nichts abzuweiden.")
	ctx.animals_sys.book["grazed_dm"] += float(g["dm"])
	ctx.animals_sys.book["eaten_plant_kg"] += float(g["dm"])
	ctx.animals_sys.digest(an, float(g["dm"]), ctx.animals_sys.leaf_props(), "plant")
	a.consumed = {"plant": pl.id, "dm_kg": float(g["dm"]), "n_kg": float(g["n"])}
	return ActionResult.success("%.0f g Blätter von %s abgeweidet" % [float(g["dm"]) * 1000.0, pl.species], {"done": true})


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 1.0
