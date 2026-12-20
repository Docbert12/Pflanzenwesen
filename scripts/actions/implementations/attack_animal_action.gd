class_name AttackAnimalAction
extends ActionImpl
## Alpha 1.9 (Plan T15): ein Wesen stößt oder schlägt mit dem gehaltenen Gegenstand nach einem Tier in Reichweite
## (Verteidigung oder Jagd). Wucht = Schwungenergie des Schlagmodells (ToolUseSystem.swing), Schaden = Wucht ×
## throw.damage_per_j × Speerfaktor, wenn ein Teil stechen kann – dasselbe Schadensmodell wie beim Wurf (1.8).

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.animals_sys.cfg.get("creatures", {}).get("attack_s", 1.0)) if ctx.animals_sys != null else 1.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var an: Animal = ctx.animal(a.target_id)
	if an == null or not an.alive:
		return ActionResult.fail("target_lost", "Kein lebendes Tier.")
	if cr.held_object_id == 0:
		return ActionResult.fail("nothing_held", "Nichts in der Hand.")
	if ctx.distance_xz(cr.position, an.position) > float(ctx.animals_sys.cfg.get("creatures", {}).get("melee_m", 1.1)) + 0.3:
		return ActionResult.fail("out_of_reach", "Tier zu weit weg (%.1f m)." % ctx.distance_xz(cr.position, an.position))
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var an: Animal = ctx.animal(a.target_id)
	if an == null or not an.alive:
		return ActionResult.fail("target_lost", "Tier weg.")
	if ctx.distance_xz(cr.position, an.position) > float(ctx.animals_sys.cfg.get("creatures", {}).get("melee_m", 1.1)) + 0.6:
		return ActionResult.fail("out_of_reach", "Tier entkommen.")
	var sw := ToolUseSystem.swing(ctx, cr, cr.held_object_id)
	if not sw["ok"]:
		return ActionResult.fail("cannot_swing", str(sw["message"]))
	var tc := ctx.tc("throw")
	var pointed := ThrowSystem._is_spear(ctx, cr.held_object_id)
	var dmg := float(sw["energy_j"]) * float(tc.get("damage_per_j", 0.01)) * (float(tc.get("spear_factor", 3.0)) if pointed else 1.0)
	var got := AnimalEncounter.hurt(ctx, an, cr, dmg, "Stoß" if pointed else "Schlag")
	cr.tech["hunt_tries"] = int(cr.tech.get("hunt_tries", 0)) + 1
	a.consumed = {"target": an.id, "damage": got, "energy_j": float(sw["energy_j"]), "pointed": pointed, "killed": not an.alive}
	return ActionResult.success("%s auf Tier #%d: Schaden %.3f%s" % ["Stoß" if pointed else "Schlag", an.id, got, " – erlegt" if not an.alive else ""], {"done": true})


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 8.0
