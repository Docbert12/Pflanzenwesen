class_name SocietyAction
extends ActionImpl
## Alpha 1.14 (Prompt 10, Fürsorge): soziale Handlungen. Jede Wirkung entsteht im zuständigen System (ctx.society.*);
## die Handlung liefert Zeit, Reichweite und Fähigkeit. Arbeitsenergie bucht das System selbst (power_w = 0, keine Doppelbuchung).
##   found_group (params interests, name) · invite_group (target, params group) · answer_invite (params invite, decide)
##   leave_group (params group) · propose_norm (params group, type, detail) · tell_norm (target, params norm)
##   tell_interpretation (target, params interpretation) · perform_ritual (params ritual, participants)
##   conflict_step (params conflict, step) · open_gate / close_gate / push_gate (params gate) · latch_gate (params gate, cord)
##   release_captive (params case) · demand_work (target, params project) · claim_creature (target)
##   propose_line (params group, wish) · demand_sacrifice (target, params line) – D23, IdealSystem und SacrificeSystem
##   clean_wound / cover_wound (target = Patient, params part) · care_procedure (target = Patient, params kind, part)

const TALK := ["invite_group", "tell_norm", "tell_interpretation", "demand_work", "claim_creature"]


func _soc(ctx: LifeContext):
	return ctx.society


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var soc = _soc(ctx)
	match a.type:
		"found_group", "propose_norm", "answer_invite", "leave_group", "demand_sacrifice":
			return 4.0
		"propose_line":
			return 8.0
		"invite_group", "tell_norm", "tell_interpretation", "demand_work", "claim_creature":
			return 6.0
		"perform_ritual":
			return 20.0
		"conflict_step":
			return float(soc.cfg.get("conflict", {}).get("attack_s", 2.0)) if str(a.params.get("step", "")) == "angreifen" else 4.0
		"open_gate", "close_gate", "push_gate", "latch_gate", "release_captive":
			return float(soc.cfg.get("confinement", {}).get("gate_s", 4.0))
		"clean_wound":
			return 30.0
		"cover_wound":
			return 20.0
		"care_procedure":
			return float(soc.cfg.get("care", {}).get("procedures", {}).get(str(a.params.get("kind", "")), {}).get("s", 60.0))
	return 4.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var soc = _soc(ctx)
	if soc == null:
		return ActionResult.fail("no_module", "Gemeinschaften sind hier nicht aktiv.")
	var cr := ctx.creature(a.actor_id)
	if a.type in TALK:
		var t := ctx.creature(a.target_id)
		if t == null or not t.alive:
			return ActionResult.fail("no_target", "Kein lebendes Gegenüber.")
		if ctx.distance_xz(cr.position, t.position) > float(ctx.m("communication").get("range_m", 4.0)) * 1.25:
			return ActionResult.fail("out_of_reach", "Zu weit weg zum Sprechen.")
	if a.type in ["clean_wound", "cover_wound", "care_procedure"]:
		var p := ctx.creature(a.target_id)
		if p == null or not p.alive:
			return ActionResult.fail("no_target", "Kein lebendes Wesen zum Versorgen.")
		if ctx.distance_xz(cr.position, p.position) > 1.5:
			return ActionResult.fail("out_of_reach", "Zu weit weg.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var soc = _soc(ctx)
	var t := ctx.creature(a.target_id) if a.target_id != 0 else null
	var r: Dictionary = {}
	match a.type:
		"found_group":
			r = soc.groups.found(cr, a.params.get("interests", []), str(a.params.get("name", "")))
		"invite_group":
			r = soc.groups.invite(cr, a.target_id, int(a.params.get("group", 0)))
		"answer_invite":
			r = soc.groups.respond(cr, int(a.params.get("invite", 0)), str(a.params.get("decide", "")))
		"leave_group":
			r = soc.groups.leave(cr, int(a.params.get("group", 0)), str(a.params.get("why", "")))
		"propose_norm":
			r = soc.norms.propose(cr, int(a.params.get("group", 0)), str(a.params.get("type", "")), a.params.get("detail", {}))
		"tell_norm":
			r = CulturalTransmission.tell_norm(ctx, cr, t, int(a.params.get("norm", 0)))
		"tell_interpretation":
			r = CulturalTransmission.tell_interpretation(ctx, cr, t, int(a.params.get("interpretation", 0)))
		"perform_ritual":
			r = soc.rituals.perform(int(a.params.get("ritual", 0)), a.params.get("participants", [cr.id]))
		"conflict_step":
			r = soc.conflicts.do_step(cr, int(a.params.get("conflict", 0)), str(a.params.get("step", "")))
		"open_gate":
			r = soc.confinement.open_gate(cr, int(a.params.get("gate", 0)))
		"close_gate":
			r = soc.confinement.close_gate(cr, int(a.params.get("gate", 0)))
		"push_gate":
			r = soc.confinement.push_gate(cr, int(a.params.get("gate", 0)))
		"latch_gate":
			r = soc.confinement.latch(cr, int(a.params.get("gate", 0)), int(a.params.get("cord", 0)))
		"release_captive":
			r = soc.confinement.release_case(cr, int(a.params.get("case", 0)))
		"demand_work":
			r = soc.coercion.demand(cr, a.target_id, int(a.params.get("project", 0)))
		"claim_creature":
			r = soc.coercion.claim_owner(cr, a.target_id)
		"propose_line":
			r = soc.ideals.propose(cr, int(a.params.get("group", 0)), a.params.get("wish", {}))
		"demand_sacrifice":
			r = soc.sacrifices.demand(cr, a.target_id, int(a.params.get("line", 0)))
		"clean_wound":
			r = soc.care.clean(cr, t, str(a.params.get("part", "torso")))
		"cover_wound":
			r = soc.care.cover(cr, t, str(a.params.get("part", "torso")))
		"care_procedure":
			match str(a.params.get("kind", "")):
				"einbau":        # Alpha 1.14 (D22 d): Fremdteil einbauen (params slot, piece) bzw. ausbauen (params slot)
					r = soc.care.build_in(cr, t, str(a.params.get("slot", "")), int(a.params.get("piece", 0)))
				"ausbau":
					r = soc.care.take_out(cr, t, str(a.params.get("slot", "")))
				_:
					r = soc.care.procedure(cr, t, str(a.params.get("kind", "")), str(a.params.get("part", "torso")))
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"op": a.type, "result": r.duplicate(true)}
	return ActionResult.success(str(r.get("message", "")), {"done": true})


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 0.0
