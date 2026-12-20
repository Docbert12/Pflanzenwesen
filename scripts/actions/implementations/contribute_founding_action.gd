class_name ContributeFoundingAction
extends ActionImpl
## Alpha 1.6 (Prompt 7 §12/§14 „contribute_to_founding“, Plan L7): ein Wesen gibt sich ausdrücklich einem
## Gründungsprojekt (params.project). Es zählt genau einmal und nur für dieses Projekt; danach ist es tot (Leiche bleibt).
## Kein Verhalten wählt diese Handlung von sich aus – sie kommt nur aus ausdrücklichen Anfragen (Tests, Göttermenü,
## später geprüfte Pläne). Am Standort des Projekts (höchstens 4 m).

func estimate_s(_a: GameAction, _ctx: LifeContext) -> float:
	return 3.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	if ctx.life_trees == null or not ctx.life_trees.enabled:
		return ActionResult.fail("no_tree", "Keine Lebensbäume mit Gründungsprojekten (Profil „statisch“).")
	var pid := int(a.params.get("project", 0))
	var p := TreeFounding.find(ctx.life_trees.projects, pid)
	if p.is_empty():
		return ActionResult.fail("no_project", "Kein Gründungsprojekt #%d." % pid)
	var other := TreeFounding.counted_anywhere(ctx.life_trees.projects, a.actor_id)
	if other != 0:
		return ActionResult.fail("already_counted", "Zählt schon für Projekt #%d." % other)
	var site := Vector3(float(p["site"][0]), float(p["site"][1]), float(p["site"][2]))
	if ctx.distance_xz(ctx.creature(a.actor_id).position, site) > 4.0:
		return ActionResult.fail("out_of_reach", "Standort des Projekts #%d ist zu weit." % pid)
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	a.progress = clampf(a.elapsed_s / 2.0, 0.0, 1.0)
	if a.elapsed_s < 2.0:
		return ActionResult.success()
	var pid := int(a.params.get("project", 0))
	var r: Dictionary = TreeFounding.register(ctx.life_trees.projects, pid, a.actor_id, ctx.db.config("life_tree"))
	if not r["ok"]:
		return ActionResult.fail(str(r["code"]), str(r["message"]))
	var cr := ctx.creature(a.actor_id)
	ctx.life_trees._sacrifice(cr, pid, false)
	return ActionResult.success(str(r["message"]), {"done": true})
