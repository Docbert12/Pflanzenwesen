class_name TradeBehavior
extends RefCounted
## Alpha 1.17: Tausch im einen Entscheider. Das Tauschsystem (Angebot, Antwort, Übergabe in einem Schritt; TradeSystem) gibt es seit 1.12, bisher
## nutzten es nur ausdrückliche Aufträge. Jetzt bietet ein Wesen von sich aus etwas an, das es in der Hand hat, wenn ihm das Gehaltene eines
## anderen mehr nützt. Der Wert ist subjektiv (Hunger, fehlendes Werkzeug), es gibt keine Preise.

static func _c(ctx: LifeContext) -> Dictionary:
	return ctx.trades.tcfg()


## Was das Wesen anbieten kann bzw. was man von ihm haben will: Gehaltenes oder getragene Portion. 0 = nichts.
static func _thing(cr: Creature) -> int:
	return cr.held_object_id if cr.held_object_id != 0 else cr.carried_item_id


static func options(cr: Creature, ctx: LifeContext, free: float, critical: bool) -> Array:
	if ctx.trades == null or cr.tech.is_empty() or critical:
		return []
	var out: Array = []
	var now := ctx.now()
	for oid in SaveManager.sorted_keys(ctx.trades.offers):
		var o: Dictionary = ctx.trades.offers[oid]
		if now > float(o["until"]) or not int(o["to"]) == cr.id and not int(o["from"]) == cr.id:
			continue
		if str(o["status"]) == "offen" and int(o["to"]) == cr.id:
			out.append({"id": "answer_trade", "goal": "social", "u": 0.45, "parts": {"angebot": 0.45}, "offer": int(oid)})
			return out
		if str(o["status"]) == "angenommen" and int(o["from"]) == cr.id:
			out.append({"id": "hand_over", "goal": "social", "u": 0.6, "parts": {"übergabe": 0.6}, "offer": int(oid), "who": int(o["to"])})
			return out
		if str(o["status"]) == "angenommen":          # der andere kommt: kurz warten
			out.append({"id": "wait_trade", "goal": "social", "u": 0.5, "parts": {"übergabe": 0.5}, "offer": int(oid)})
			return out
		return out          # eigenes Angebot steht noch
	var mine := _thing(cr)
	if mine == 0 or free <= 0.1:
		return out
	var tcfg := _c(ctx)
	var guest: bool = str(cr.tech.get("sea", {}).get("why", "")) == "tauschen" and str(cr.tech.get("sea", {}).get("stage", "")) == "gast"
	if now - float(cr.tech.get("trade_t", -1e9)) < float(tcfg.get("pause_s", 300.0)) * (0.2 if guest else 1.0):
		return out
	var have: float = ctx.trades.value_for(cr, mine)
	var best := {}
	for v in cr.visible_creatures:
		if not v["alive"] or float(v["d"]) > 6.0:
			continue
		var w: Creature = ctx.creatures.get(int(v["id"]), null)
		if w == null or _thing(w) == 0 or cr.relations.trust(w.id) < 0.0 or int(w.tech.get("aboard", 0)) != 0:
			continue
		var gain: float = ctx.trades.value_for(cr, _thing(w)) - have
		if gain > float(tcfg.get("offer_margin", 0.15)) and (best.is_empty() or gain > float(best["gain"])):
			best = {"who": w.id, "want": _thing(w), "gain": gain}
	if best.is_empty():
		return out
	var u := float(tcfg.get("offer_u", 0.3)) * free * clampf(0.2 + float(best["gain"]), 0.0, 1.0) * (0.3 + 0.7 * cr.personality.v("geselligkeit")) * (2.0 if guest else 1.0)
	out.append({"id": "offer_trade", "goal": "social", "u": u, "parts": {"tausch": u}, "who": best["who"], "give": mine, "want": best["want"]})
	return out


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	match str(o["id"]):
		"offer_trade":
			cr.tech["trade_t"] = snappedf(ctx.now(), 0.1)
			return BoatBehavior._req(cr, ctx, "propose_trade", int(o["who"]), {"give": int(o["give"]), "want": int(o["want"])}, "bietet_an", "bietet #%d einen Tausch an" % int(o["who"]))
		"answer_trade":
			return BoatBehavior._req(cr, ctx, "accept_trade", 0, {"offer": int(o["offer"])}, "überlegt", "überlegt sich ein Tauschangebot")
		"wait_trade":
			return BoatBehavior._req(cr, ctx, "wait", 0, {"duration_s": 2.0}, "wartet", "wartet auf den Tausch")
		"hand_over":
			var w: Creature = ctx.creatures.get(int(o["who"]), null)
			if w == null or not w.alive:
				ctx.trades.abort(int(o["offer"]), "Beteiligter fehlt")
				return {"ok": false, "state": "", "reason": "der andere ist nicht mehr da"}
			if ctx.distance_xz(cr.position, w.position) > float(_c(ctx).get("reach_m", 1.5)) - 0.2:
				return WritingBehavior._go(cr, ctx, w.position, "geht zum Tauschen hin")
			return BoatBehavior._req(cr, ctx, "exchange_items", 0, {"offer": int(o["offer"])}, "tauscht", "tauscht Gegenstände")
	return {"ok": false, "state": "", "reason": "unbekannt"}
