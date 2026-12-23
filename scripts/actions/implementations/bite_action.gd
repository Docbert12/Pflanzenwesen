class_name BiteAction
extends ActionImpl
## Alpha 1.9 (Plan T10, Prompt 8 §8): ein Tier beißt ein Lebewesen in Reichweite – über das vorhandene Schadensmodell
## (Health.damage_part). Schaden = damage_per_attack × Angriff/10 (Stufe des Angreifers) ÷ Verteidigung/10 (Tier) bzw. ÷ 1
## (Pflanzenwesen; ihre Widerstandsfähigkeit wirkt in damage_part). Getroffen wird der Rumpf, bei Tieren manchmal ein Bein.
## Das Opfer merkt sich den Angreifer als Gefahr (Tier) bzw. nimmt den Angriff wahr (Wesen: Ereignis „attacked“).

func estimate_s(_a: GameAction, ctx: LifeContext) -> float:
	return float(ctx.animals_sys.bcfg().get("bite_s", 1.2)) if ctx.animals_sys != null else 1.2


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var an: Animal = ctx.animal(a.actor_id)
	var v: Actor = ctx.actor(a.target_id)
	if v == null or not v.alive:
		return ActionResult.fail("target_lost", "Ziel lebt nicht mehr.")
	var reach := float(ctx.animals_sys.bcfg().get("attack_range_m", 1.0)) + 0.3
	if ctx.distance_xz(an.position, v.position) > reach:
		return ActionResult.fail("out_of_reach", "Ziel zu weit weg (%.1f m)." % ctx.distance_xz(an.position, v.position))
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var an: Animal = ctx.animal(a.actor_id)
	var v: Actor = ctx.actor(a.target_id)
	if v == null or not v.alive:
		return ActionResult.fail("target_lost", "Ziel lebt nicht mehr.")
	if ctx.distance_xz(an.position, v.position) > float(ctx.animals_sys.bcfg().get("attack_range_m", 1.0)) + 0.5:
		return ActionResult.fail("out_of_reach", "Ziel entkommen.")
	var sys: AnimalSystem = ctx.animals_sys
	var att := float(an.stage_def(ctx).get("attack", 10.0)) * float(an.genes.get("size_factor", 1.0)) * an.size
	var dmg := float(sys.bcfg().get("damage_per_attack", 0.06)) * att / 10.0
	var part := "torso"
	if v is Animal:
		dmg /= maxf(0.5, float((v as Animal).stage_def(ctx).get("defense", 5.0)) / 10.0)
		if an.rng.randf() < 0.3:
			var legs := ["leg_fl_lower", "leg_fr_lower", "leg_hl_lower", "leg_hr_lower"]
			var lp: String = legs[an.rng.randi_range(0, 3)]
			if v.plan.is_present(lp):
				part = lp
		var vk: Dictionary = (v as Animal).known
		var e: Dictionary = vk.get(an.id, {"threat": 0.0})
		e["threat"] = minf(1.0, float(e.get("threat", 0.0)) + 0.5)
		e["t"] = ctx.now()
		vk[an.id] = e
	else:
		if not v.plan.is_present("torso"):
			part = str(v.plan.present_ids()[0])
		AnimalEncounter.note_attack(ctx, v as Creature, an)
		AnimalBehavior.taste_creature(an, ctx, sys)
		sys.stats["creature_bites"] += 1
	var hr: Dictionary = v.health.damage_part(v.plan, part, dmg, "Biss von %s #%d" % [str(sys.species(an.species_id).get("name", an.species_id)), an.id], ctx.now(), true)
	if v is Creature:
		BodyInlay.drop_broken(ctx, v as Creature, hr.get("broken", []))        # D22: eingebaute Teile und Hörner fangen Bisse ab
	dmg -= float(hr.get("absorbed", 0.0))
	v.refresh_body(ctx)
	if ctx.society != null and v is Creature:
		ctx.society.care.note_wound(v as Creature, part)       # Alpha 1.14: Wunde erfasst (heilt im Gesundheitsmodell)
	ctx.publish({"type": "attacked", "actor": an.id, "target": v.id, "position": v.position,
		"consequences": {"part": part, "damage": snappedf(dmg, 0.0001), "by_species": an.species_id}, "visibility_m": 10.0}, "warning")
	a.consumed = {"target": v.id, "part": part, "damage": dmg}
	if v.health.is_dead():
		if v is Animal:
			sys.on_death(v as Animal, "getötet von %s #%d" % [str(sys.species(an.species_id).get("name", an.species_id)), an.id])
		else:
			v.die("getötet von %s #%d" % [str(sys.species(an.species_id).get("name", an.species_id)), an.id], ctx)
		sys.stats["kills"] += 1
		if v is Creature:
			sys.stats["creature_kills"] += 1
		return ActionResult.success("Beute #%d getötet" % v.id, {"done": true, "killed": true})
	return ActionResult.success("Biss: %s %.3f" % [part, dmg], {"done": true})


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 6.0
