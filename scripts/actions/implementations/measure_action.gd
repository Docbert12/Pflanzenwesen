class_name MeasureAction
extends ActionImpl
## Alpha 1.16 (Roadmap: Messen, Papier, Buch): Typ = Vorgang; alle Wirkungen entstehen in ctx.writing (measures, paper, docs).
##   make_ruler     target Stab; params template (vorhandener Messstab, optional)
##   measure_length target Ding; Messstab in der Hand
##   build_balance  target Balken; params cord, pans [2]
##   weigh_items    target Waage; params a, b (vergleichen) oder object, unit (mit Gewichtssteinen auszählen)
##   notch_day      target Kerbholz (0 = nur im Kopf mitzählen ist nicht möglich); eine Kerbe für diesen Tag
##   mix_ink        target Farbpulver
##   soak_fibers, beat_pulp, make_papyrus   target Fasern
##   form_sheet     target Faserbrei; params mould, gsm
##   press_sheet    target Blatt; params stone
##   stretch_parchment target Haut; params frame
##   bind_book      target erste Seite; params pages [IDs in Reihenfolge], cord

func _w(ctx: LifeContext) -> WritingSystem:
	return ctx.writing


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var c: Dictionary = _w(ctx).cfg if _w(ctx) != null else {}
	match a.type:
		"make_ruler":
			return float(c.get("measure", {}).get("notch_s", 4.0)) * 4.0
		"measure_length":
			return float(c.get("measure", {}).get("measure_s", 6.0))
		"weigh_items":
			return float(c.get("measure", {}).get("weigh_s", 10.0))
		"build_balance":
			return 45.0
		"notch_day":
			return float(c.get("measure", {}).get("notch_s", 4.0))
		"mix_ink":
			return float(c.get("ink", {}).get("mix_s", 25.0))
		"soak_fibers":
			return 8.0
		"form_sheet":
			return float(c.get("paper", {}).get("sheet_s", 25.0))
		"press_sheet":
			return float(c.get("paper", {}).get("press_s", 60.0))
		"make_papyrus":
			return float(c.get("paper", {}).get("papyrus_s", 120.0))
		"stretch_parchment":
			return 40.0
		"bind_book":
			return float(c.get("book", {}).get("bind_s_per_page", 6.0)) * float((a.params.get("pages", []) as Array).size())
	return 30.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var w := _w(ctx)
	if w == null:
		return ActionResult.fail("no_module", "Messen und Papier sind hier nicht aktiv.")
	if a.target_id != 0 and not w.in_reach(cr, a.target_id, 1.5):
		return ActionResult.fail("out_of_reach", "#%d ist außer Reichweite." % a.target_id)
	match a.type:
		"measure_length":
			var r: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if r == null or not r.lithic.has("ruler"):
				return ActionResult.fail("no_ruler", "Kein Messstab in der Hand.")
		"weigh_items":
			if w.measures.balance_of(a.target_id).is_empty():
				return ActionResult.fail("no_balance", "Keine Waage.")
			for k in ["a", "b", "object", "unit"]:
				if a.params.has(k) and not w.in_reach(cr, int(a.params[k]), 1.5):
					return ActionResult.fail("out_of_reach", "#%d ist außer Reichweite." % int(a.params[k]))
		"beat_pulp":
			var r2 := w.paper.beat(cr, a.target_id, 0.0)
			if not r2["ok"]:
				return ActionResult.fail("not_ready", str(r2["message"]))
		"notch_day":
			if w.tool_ok(cr, "ritzen", ctx.material_pieces.get(a.target_id, null) as MaterialPiece)["ok"] == false:
				return ActionResult.fail("no_tool", "Kein Werkzeug zum Kerben in der Hand.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var w := _w(ctx)
	if a.type == "beat_pulp":
		var b := w.paper.beat(cr, a.target_id, dt)
		if not b["ok"]:
			return ActionResult.fail("failed", str(b["message"]))
		a.progress = float(b["pulp"])
		return ActionResult.success(str(b["message"]), {"done": true}) if b["done"] else ActionResult.success()
	var need := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / need, 0.0, 1.0)
	if a.elapsed_s < need:
		return ActionResult.success()
	var r: Dictionary = {"ok": false, "message": "unbekannter Vorgang"}
	match a.type:
		"make_ruler":
			r = w.measures.make_ruler(cr, a.target_id, int(a.params.get("template", 0)))
		"measure_length":
			r = w.measures.measure_length(cr, cr.held_object_id, a.target_id)
		"build_balance":
			r = w.measures.build_balance(cr, a.target_id, int(a.params.get("cord", 0)), a.params.get("pans", []))
		"weigh_items":
			if a.params.has("unit"):
				r = w.measures.count_weights(cr, a.target_id, int(a.params.get("object", 0)), int(a.params["unit"]))
			else:
				r = w.measures.compare(cr, a.target_id, int(a.params.get("a", 0)), int(a.params.get("b", 0)))
		"notch_day":
			r = w.notch_day_on(cr, a.target_id)
		"mix_ink":
			r = w.mix_ink(cr, a.target_id)
		"soak_fibers":
			r = w.paper.soak(cr, a.target_id)
		"form_sheet":
			r = w.paper.form_sheet(cr, a.target_id, int(a.params.get("mould", 0)), float(a.params.get("gsm", 100.0)))
		"press_sheet":
			r = w.paper.press(cr, a.target_id, int(a.params.get("stone", 0)))
		"make_papyrus":
			r = w.paper.make_papyrus(cr, a.target_id)
		"stretch_parchment":
			r = w.paper.stretch_parchment(cr, a.target_id, int(a.params.get("frame", 0)))
		"bind_book":
			r = w.bind_book(cr, a.params.get("pages", []), int(a.params.get("cord", 0)))
	if not r.get("ok", false):
		return ActionResult.fail("failed", str(r.get("message", "")))
	a.consumed = {"op": a.type, "result": r.duplicate(true)}
	return ActionResult.success(str(r.get("message", "")), {"done": true})


func power_w(a: GameAction, ctx: LifeContext) -> float:
	if a.type == "beat_pulp":
		return float(_w(ctx).cfg.get("paper", {}).get("beat_w", 60.0)) if _w(ctx) != null else 60.0
	return {"make_ruler": 12.0, "build_balance": 12.0, "press_sheet": 15.0, "make_papyrus": 20.0, "stretch_parchment": 18.0, "form_sheet": 15.0, "bind_book": 10.0}.get(a.type, 5.0)
