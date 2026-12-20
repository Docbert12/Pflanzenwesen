class_name HideWorkAction
extends ActionImpl
## Alpha 1.9 (Plan T16, AnimalCraft): Arbeit mit tierischen Werkstoffen. params.op:
##   "split"  – einen Knochen-/Geweih-/Holzstab (target) mit dem gehaltenen Schlagstein der Länge nach spalten (params.n Splitter)
##   "scrape" – eine Haut (target) mit dem gehaltenen Schaber schaben (params.seconds)
##   "sew"    – mit der Nadel in der Hand saubere Häute (params.hides) und eine Schnur (params.cord) zur Körperhülle nähen
##   "wear"   – eine Körperhülle (target) anziehen
## Dauer aus animals.json → craft (Spielwerte).

func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var c := AnimalCraft.cfg(ctx)
	match str(a.params.get("op", "")):
		"split":
			return float(c.get("split_s", 20.0))
		"scrape":
			return float(a.params.get("seconds", c.get("scrape_s", 60.0)))
		"sew":
			return float(c.get("sew_s", 120.0))
		"wear":
			return float(c.get("wear_s", 10.0))
	return 10.0


func _reach(cr: Creature, ctx: LifeContext, id: int) -> bool:
	var p = ctx.position_of(id)
	return p != null and (ConstructionSystem.carrier_of(ctx, id) == cr.id or ctx.distance_xz(cr.position, p) <= 1.3)


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	match str(a.params.get("op", "")):
		"split":
			var rod: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			if rod == null or rod.shape != "rod" or not rod.material_id in ["bone", "antler", "wood"]:
				return ActionResult.fail("bad_target", "Kein Stab aus Knochen, Geweih oder Holz.")
			if not _reach(cr, ctx, a.target_id):
				return ActionResult.fail("out_of_reach", "Zu weit weg.")
			if cr.held_object_id == 0 or ConstructionSystem.mass_of(ctx, cr.held_object_id) < 0.15:
				return ActionResult.fail("no_hammer", "Kein Schlagstein (mindestens 150 g) in der Hand.")
		"scrape":
			var h: MaterialPiece = ctx.material_pieces.get(a.target_id, null)
			if h == null or str(h.lithic.get("part", "")) != "hide":
				return ActionResult.fail("bad_target", "Keine Haut.")
			if not _reach(cr, ctx, a.target_id):
				return ActionResult.fail("out_of_reach", "Zu weit weg.")
			if cr.held_object_id == 0 or not ctx.material_pieces.has(cr.held_object_id):
				return ActionResult.fail("no_tool", "Kein Schaber in der Hand.")
		"sew":
			for id in a.params.get("hides", []) + [a.params.get("cord", 0)]:
				if not _reach(cr, ctx, int(id)):
					return ActionResult.fail("out_of_reach", "#%d ist nicht in Reichweite." % int(id))
		"wear":
			if AnimalCraft.garment_info(ctx, a.target_id, cr).is_empty():
				return ActionResult.fail("bad_target", "Keine Körperhülle.")
			if not _reach(cr, ctx, a.target_id):
				return ActionResult.fail("out_of_reach", "Zu weit weg.")
		_:
			return ActionResult.fail("bad_op", "Unbekannte Arbeit.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var r: Dictionary
	match str(a.params.get("op", "")):
		"split":
			r = AnimalCraft.split_lengthwise(ctx, ctx.material_pieces[a.target_id], int(a.params.get("n", 4)), cr.id)
		"scrape":
			r = AnimalCraft.scrape_hide(ctx, ctx.material_pieces[cr.held_object_id], ctx.material_pieces[a.target_id], d, cr.id)
		"sew":
			r = AnimalCraft.sew(ctx, cr, a.params.get("hides", []), int(a.params.get("cord", 0)))
		"wear":
			r = AnimalCraft.wear(ctx, cr, a.target_id)
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"op": str(a.params.get("op", "")), "result": r.duplicate(true)}
	return ActionResult.success(str(r.get("message", "")), {"done": true, "result": r})


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 4.0
