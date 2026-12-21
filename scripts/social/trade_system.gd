class_name TradeSystem
extends RefCounted
## Alpha 1.12 (Prompt 9 §13, Plan S15): direkter Tausch vorhandener Gegenstände (Gegenstand gegen Gegenstand). Angebot:
## Anbieter, Empfänger, angebotene und gewünschte Gegenstände, Ort, Gültigkeit, Status. Bewertung subjektiv (eigener
## Bedarf, Vertrauen, praktischer Nutzen) – kein Marktpreis. Ablauf: offen → angenommen/abgelehnt → Übergabe (beide in
## Reichweite, beide Gegenstände noch beim jeweiligen Träger) → abgeschlossen. Die Übergabe tauscht in EINEM Schritt die
## Träger und Ansprüche; scheitert eine Voraussetzung, bleibt alles, wie es war (abgebrochen) – keine halben Tausche.

var ctx: LifeContext
var offers: Dictionary = {}
var next_id: int = 1
var stats := {"proposed": 0, "accepted": 0, "declined": 0, "completed": 0, "aborted": 0}


func setup(p_ctx: LifeContext) -> void:
	ctx = p_ctx


func tcfg() -> Dictionary:
	return BuildingSystem.scfg(ctx).get("trade", {})


func active() -> bool:
	return not offers.is_empty()


## Träger eines Gegenstands (Wesen-ID oder 0).
func holder(obj_id: int) -> int:
	if ctx.items.has(obj_id):
		return (ctx.items[obj_id] as FoodItem).carrier_id
	return ConstructionSystem.carrier_of(ctx, obj_id)


func propose(from: Creature, to: Creature, give: int, want: int) -> Dictionary:
	if holder(give) != from.id:
		return {"ok": false, "message": "#%d ist nicht in der Hand des Anbieters" % give}
	if holder(want) != to.id:
		return {"ok": false, "message": "#%d ist nicht beim Empfänger" % want}
	var o := {"id": next_id, "from": from.id, "to": to.id, "give": [give], "want": [want], "pos": [from.position.x, from.position.y, from.position.z],
		"until": snappedf(ctx.now() + float(tcfg().get("valid_s", 120.0)), 0.1), "status": "offen", "t": snappedf(ctx.now(), 0.1)}
	offers[next_id] = o
	next_id += 1
	stats["proposed"] = int(stats["proposed"]) + 1
	ctx.publish({"type": "trade_offered", "actor": from.id, "target": to.id, "position": from.position,
		"consequences": {"offer": o["id"], "give": give, "want": want}, "visibility_m": 6.0})
	return {"ok": true, "id": int(o["id"]), "message": "bietet #%d gegen #%d an" % [give, want]}


## Subjektiver Wert eines Gegenstands für ein Wesen (Bedarf, praktischer Nutzen): Nahrung nach Hunger und Energie,
## Werkzeug (Funktion aus der Geometrie) nach eigenem Fehlen, sonst klein. Keine Preise.
func value_for(cr: Creature, obj_id: int) -> float:
	if ctx.items.has(obj_id):
		var it: FoodItem = ctx.items[obj_id]
		return it.mass_kg * it.energy_j_per_kg / 3.0e4 * (0.3 + 1.5 * cr.metabolism.hunger())
	var top := ConstructionSystem.top_id(ctx, obj_id)
	var mp: MaterialPiece = ctx.material_pieces.get(top, null)
	if mp != null and not mp.lithic.is_empty():
		var fns := LithicForm.functions(mp, ctx)
		var have := cr.held_object_id != 0 and cr.held_object_id != top
		return (0.8 if not fns.is_empty() else 0.2) * (0.5 if have else 1.0)
	return 0.15


## Empfänger entscheidet: annehmen, wenn Gewinn ≥ accept_margin und Vertrauen nicht negativ.
func respond(o_id: int) -> Dictionary:
	var o: Dictionary = offers.get(o_id, {})
	if o.is_empty() or str(o["status"]) != "offen":
		return {"ok": false, "message": "kein offenes Angebot"}
	var to: Creature = ctx.creatures.get(int(o["to"]), null)
	var from: Creature = ctx.creatures.get(int(o["from"]), null)
	if to == null or from == null or not to.alive or not from.alive:
		return abort(o_id, "Beteiligter fehlt")
	var gain := value_for(to, int(o["give"][0])) - value_for(to, int(o["want"][0]))
	var trust := to.relations.trust(from.id)
	var accept := gain >= float(tcfg().get("accept_margin", 0.0)) and trust >= 0.0
	o["status"] = "angenommen" if accept else "abgelehnt"
	o["gain"] = snappedf(gain, 0.0001)
	stats["accepted" if accept else "declined"] = int(stats["accepted" if accept else "declined"]) + 1
	ctx.publish({"type": "trade_answered", "actor": to.id, "target": from.id, "position": to.position,
		"consequences": {"offer": o_id, "accepted": accept, "gain": snappedf(gain, 0.001)}, "visibility_m": 6.0})
	return {"ok": true, "accepted": accept, "message": "Angebot #%d %s (Nutzen %.2f, Vertrauen %.2f)" % [o_id, "angenommen" if accept else "abgelehnt", gain, trust]}


## Übergabe: beide in Reichweite, beide Gegenstände noch bei ihren Trägern → Träger und Ansprüche in einem Schritt tauschen.
func exchange(o_id: int) -> Dictionary:
	var o: Dictionary = offers.get(o_id, {})
	if o.is_empty() or str(o["status"]) != "angenommen":
		return {"ok": false, "message": "Angebot nicht angenommen"}
	var from: Creature = ctx.creatures.get(int(o["from"]), null)
	var to: Creature = ctx.creatures.get(int(o["to"]), null)
	if from == null or to == null or not from.alive or not to.alive:
		return abort(o_id, "Beteiligter fehlt")
	var g := int(o["give"][0])
	var w := int(o["want"][0])
	if holder(g) != from.id or holder(w) != to.id:
		return abort(o_id, "ein Gegenstand ist nicht mehr beim Träger")
	if ctx.distance_xz(from.position, to.position) > float(tcfg().get("reach_m", 1.5)):
		return {"ok": false, "message": "zu weit auseinander für die Übergabe (%.1f m)" % ctx.distance_xz(from.position, to.position)}
	if ctx.now() > float(o["until"]):
		return abort(o_id, "abgelaufen")
	# Übergabe in einem Schritt
	var g_slot := _slot_of(from, g)
	var w_slot := _slot_of(to, w)
	_clear_slot(from, g_slot)
	_clear_slot(to, w_slot)
	_give(to, g, g_slot)
	_give(from, w, w_slot)
	if ctx.claims != null:
		ctx.claims.transfer(g, from.id, to.id)
		ctx.claims.transfer(w, to.id, from.id)
	o["status"] = "abgeschlossen"
	o["done_t"] = snappedf(ctx.now(), 0.1)
	stats["completed"] = int(stats["completed"]) + 1
	from.relations.trust_update(to.id, true, 0.5, ctx.mind_cfg)
	to.relations.trust_update(from.id, true, 0.5, ctx.mind_cfg)
	ctx.publish({"type": "trade_completed", "actor": from.id, "target": to.id, "position": from.position,
		"consequences": {"offer": o_id, "give": g, "want": w}, "visibility_m": 6.0})
	return {"ok": true, "message": "Tausch #%d abgeschlossen: #%d ↔ #%d" % [o_id, g, w]}


func _slot_of(cr: Creature, id: int) -> String:
	if cr.carried_item_id == id:
		return "carried"
	return "held"


func _clear_slot(cr: Creature, slot: String) -> void:
	if slot == "carried":
		cr.carried_item_id = 0
	else:
		cr.held_object_id = 0


func _give(cr: Creature, id: int, slot: String) -> void:
	if ctx.items.has(id):
		var it: FoodItem = ctx.items[id]
		it.carrier_id = cr.id
		if cr.carried_item_id == 0:
			cr.carried_item_id = id
		else:
			cr.held_object_id = id
	else:
		ConstructionSystem.set_carrier(ctx, ConstructionSystem.top_id(ctx, id), cr.id)
		if cr.held_object_id == 0:
			cr.held_object_id = ConstructionSystem.top_id(ctx, id)
			cr.hold_mode = "one"
		else:
			cr.carried_item_id = id
	ConstructionSystem.sync_positions(ctx)


func abort(o_id: int, reason: String) -> Dictionary:
	var o: Dictionary = offers.get(o_id, {})
	if o.is_empty():
		return {"ok": false, "message": "kein Angebot"}
	if str(o["status"]) in ["offen", "angenommen"]:
		o["status"] = "abgebrochen"
		o["reason"] = reason
		stats["aborted"] = int(stats["aborted"]) + 1
	return {"ok": false, "message": "Tausch #%d abgebrochen: %s (nichts übergeben)" % [o_id, reason]}


func tick() -> void:
	for k in SaveManager.sorted_keys(offers):
		var o: Dictionary = offers[k]
		if str(o["status"]) in ["offen", "angenommen"] and ctx.now() > float(o["until"]):
			abort(int(k), "abgelaufen")


func to_dict() -> Dictionary:
	var os := {}
	for k in SaveManager.sorted_keys(offers):
		os[str(k)] = (offers[k] as Dictionary).duplicate(true)
	return {"offers": os, "next_id": next_id, "stats": stats.duplicate()}


func from_dict(d: Dictionary) -> Array:
	offers.clear()
	for k in d.get("offers", {}):
		var o: Dictionary = (d["offers"][k] as Dictionary).duplicate(true)
		o["id"] = int(o["id"])
		o["from"] = int(o["from"])
		o["to"] = int(o["to"])
		o["give"] = [int(o["give"][0])]
		o["want"] = [int(o["want"][0])]
		offers[int(k)] = o
	next_id = int(d.get("next_id", 1))
	for k in d.get("stats", {}):
		stats[k] = d["stats"][k]
	return []
