class_name GlassExtractAction
extends ActionImpl
## Alpha 1.13 (D19): Glas und Auszüge. Typ = Vorgang:
##   mix_glass_batch – Stücke (params pieces: Sand, Pottasche, Kalk) zu einem Glasgemenge mischen
##   apply_glaze     – das gehaltene Gemenge dünn auf Keramik (target) streichen
##   shape_glass     – heißes Glas (target) formen: params product "perle" (Stab in der Hand), "kern" (params helper: Tonkern),
##                     "form" (params helper: gebrannte Gussform)
##   extract_add     – die getragene Portion oder das gehaltene Stück (Asche) in ein Tongefäß mit Wasser (target) legen
##   extract_take    – eine Portion Auszug aus dem Gefäß (target) nehmen (trinkbar)
##   dye             – ein Stück (params piece) im Gefäß (target) färben
##   tan_bark        – eine Haut (params hide) in der Gerbbrühe des Gefäßes (target) gerben
##   coat_poison     – die gehaltene Spitze (Pfeil, Speer) im Gefäß (target) mit Gift bestreichen
##   scrape_potash   – trockene Pottasche aus dem Gefäß (target) kratzen

func _ex(ctx: LifeContext) -> ExtractSystem:
	return ctx.kilns.extract if ctx.kilns != null else null


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	match a.type:
		"mix_glass_batch":
			return 30.0
		"apply_glaze":
			return 40.0
		"shape_glass":
			return 6.0 if str(a.params.get("product", "")) == "perle" else 15.0
		"tan_bark":
			var h: MaterialPiece = ctx.material_pieces.get(int(a.params.get("hide", 0)), null)
			return maxf(30.0, (h.dims_m.x * h.dims_m.y if h != null else 0.5) * float(ctx.db.config("ceramics").get("extract", {}).get("tan_s_per_m2", 1800.0)))
		"dye":
			return 20.0
		"scrape_potash":
			return 15.0
	return 5.0


func _near(ctx: LifeContext, cr: Creature, id: int, r: float) -> bool:
	if ConstructionSystem.carrier_of(ctx, id) == cr.id:
		return true
	var p = ctx.position_of(ConstructionSystem.top_id(ctx, id))
	return p != null and ctx.distance_xz(cr.position, p) <= r


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if ctx.kilns == null:
		return ActionResult.fail("no_module", "Keramik ist hier nicht aktiv.")
	match a.type:
		"mix_glass_batch":
			var ids: Array = a.params.get("pieces", [])
			if ids.size() < 2:
				return ActionResult.fail("too_few", "Mindestens Sand und ein Flussmittel.")
			for id in ids:
				if not ctx.material_pieces.has(int(id)) or not _near(ctx, cr, int(id), 1.3):
					return ActionResult.fail("out_of_reach", "Stück #%d nicht in Reichweite." % int(id))
		"apply_glaze":
			if not GlassSystem.is_batch(ctx.material_pieces.get(cr.held_object_id, null)):
				return ActionResult.fail("no_batch", "Kein Glasgemenge in der Hand.")
			if not _near(ctx, cr, a.target_id, 1.3):
				return ActionResult.fail("out_of_reach", "Keramik nicht in Reichweite.")
		"shape_glass":
			if not GlassSystem.is_glass(ctx.material_pieces.get(a.target_id, null)):
				return ActionResult.fail("no_glass", "Kein Glas als Ziel.")
			if not _near(ctx, cr, a.target_id, 1.5):
				return ActionResult.fail("out_of_reach", "Glas nicht in Reichweite.")
		"extract_add":
			var obj := cr.carried_item_id if cr.carried_item_id != 0 else cr.held_object_id
			if obj == 0 or _ex(ctx).content_of(obj).is_empty():
				return ActionResult.fail("nothing", "Nichts zum Auslaugen in der Hand.")
			if not _near(ctx, cr, a.target_id, 1.3):
				return ActionResult.fail("out_of_reach", "Gefäß nicht in Reichweite.")
		"extract_take", "dye", "tan_bark", "coat_poison", "scrape_potash":
			if not _ex(ctx).vessels.has(a.target_id):
				return ActionResult.fail("no_extract", "Kein Auszug in diesem Gefäß.")
			if not _near(ctx, cr, a.target_id, 1.3):
				return ActionResult.fail("out_of_reach", "Gefäß nicht in Reichweite.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / d, 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var ex := _ex(ctx)
	var r: Dictionary = {}
	match a.type:
		"mix_glass_batch":
			r = GlassSystem.make_batch(ctx, cr, a.params.get("pieces", []))
		"apply_glaze":
			r = GlassSystem.apply_glaze(ctx, cr, a.target_id, cr.held_object_id)
		"shape_glass":
			r = GlassSystem.shape(ctx, cr, a.target_id, str(a.params.get("product", "perle")), int(a.params.get("helper", 0)))
		"extract_add":
			r = ex.add(cr, a.target_id, cr.carried_item_id if cr.carried_item_id != 0 else cr.held_object_id)
		"extract_take":
			r = ex.take_drink(cr, a.target_id)
		"dye":
			r = ex.dye(cr, a.target_id, int(a.params.get("piece", 0)))
		"tan_bark":
			r = ex.tan(cr, a.target_id, int(a.params.get("hide", 0)))
		"coat_poison":
			r = ex.coat_poison(cr, a.target_id, cr.held_object_id)
		"scrape_potash":
			r = ex.scrape_potash(cr, a.target_id)
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"op": a.type, "result": r.duplicate(true)}
	return ActionResult.success(str(r.get("message", "")), {"done": true})


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	return {"mix_glass_batch": 15.0, "apply_glaze": 6.0, "shape_glass": 8.0, "tan_bark": 6.0, "dye": 4.0, "scrape_potash": 6.0}.get(a.type, 2.0)
