class_name OwnershipClaims
extends RefCounted
## Alpha 1.12 (Prompt 9 §12, Plan S14): Besitzansprüche als soziale Behauptungen – getrennt von physischem Besitz (Tragen),
## Zugriff auf einen Ort und Anerkennung. Ein Anspruch: beanspruchendes Wesen, Gegenstand (oder Lagerplatz), Grund,
## Zeitpunkt, wer ihn gehört hat (known_by), Anerkennungen, Widersprüche. Er erzeugt keinen unsichtbaren Schutz: nur wer
## ihn kennt, kann ihn achten; wer einen bekannten Anspruch übergeht, löst einen hörbaren Widerspruch aus (keine Strafe).
## Gründe sind konfigurierbare soziale Regeln (settlement.json → claims.reasons).

var ctx: LifeContext
var claims: Dictionary = {}       # id → Anspruch
var next_id: int = 1


func setup(p_ctx: LifeContext) -> void:
	ctx = p_ctx


func ccfg() -> Dictionary:
	return BuildingSystem.scfg(ctx).get("claims", {})


func active() -> bool:
	return not claims.is_empty()


## Grund aus dem Weltzustand (nicht frei wählbar): hergestellt, gesammelt (trägt es), getauscht, für ein Projekt.
func reason_for(cr: Creature, obj_id: int) -> String:
	var mp: MaterialPiece = ctx.material_pieces.get(obj_id, null)
	var a: Assembly = ctx.assemblies.get(obj_id, null)
	if (a != null and a.created_by == cr.id) or (mp != null and str(mp.origin).ends_with("#%d" % cr.id)):
		return "selbst hergestellt"
	for cid in claims:
		var c: Dictionary = claims[cid]
		if int(c["object"]) == obj_id and int(c["claimant"]) == cr.id and str(c["reason"]) == "durch Tausch erhalten":
			return "durch Tausch erhalten"
	if (mp != null and mp.carrier_id == cr.id) or (a != null and a.carrier_id == cr.id) or (ctx.items.has(obj_id) and (ctx.items[obj_id] as FoodItem).carrier_id == cr.id):
		return "selbst gesammelt"
	return ""


## Anspruch äußern (hörbar in hear_m). Rückgabe mit ID.
func assert_claim(cr: Creature, obj_id: int, reason: String = "") -> Dictionary:
	var why := reason if reason != "" else reason_for(cr, obj_id)
	if why == "" or not why in ccfg().get("reasons", []):
		return {"ok": false, "message": "kein anerkannter Grund für einen Anspruch auf #%d" % obj_id}
	var pos = ctx.position_of(obj_id)
	if pos == null:
		return {"ok": false, "message": "Gegenstand #%d gibt es nicht" % obj_id}
	for cid in claims:
		var c0: Dictionary = claims[cid]
		if int(c0["object"]) == obj_id and int(c0["claimant"]) == cr.id and not bool(c0.get("ended", false)):
			return {"ok": false, "message": "Anspruch besteht schon (#%d)" % int(cid)}
	var c := {"id": next_id, "claimant": cr.id, "object": obj_id, "reason": why, "t": snappedf(ctx.now(), 0.1), "known_by": [cr.id],
		"ack": [], "disputed": [], "ended": false}
	claims[next_id] = c
	next_id += 1
	# Konkurrierende Ansprüche: wer selbst Anspruch auf denselben Gegenstand hat, widerspricht
	for cid2 in claims:
		var o: Dictionary = claims[cid2]
		if int(o["id"]) != int(c["id"]) and int(o["object"]) == obj_id and not bool(o.get("ended", false)):
			(c["disputed"] as Array).append(int(o["claimant"]))
			(o["disputed"] as Array).append(cr.id)
	ctx.publish({"type": "claim_asserted", "actor": cr.id, "target": obj_id, "position": pos,
		"consequences": {"claim": c["id"], "object": obj_id, "reason": why}, "visibility_m": float(ccfg().get("hear_m", 8.0))})
	return {"ok": true, "id": int(c["id"]), "message": "beansprucht #%d (%s)" % [obj_id, why]}


## Wahrnehmung: wer die Behauptung hört, kennt den Anspruch; mit Vertrauen zum Beanspruchenden erkennt er ihn an.
func on_event(ev: Dictionary, perceivers: Array) -> void:
	if str(ev.get("type", "")) != "claim_asserted":
		return
	var c: Dictionary = claims.get(int(ev.get("consequences", {}).get("claim", 0)), {})
	if c.is_empty():
		return
	for pid in perceivers:
		var cid := int(pid)
		if not cid in c["known_by"]:
			(c["known_by"] as Array).append(cid)
		var cr: Creature = ctx.creatures.get(cid, null)
		if cr != null and cid != int(c["claimant"]) and not cid in c["disputed"] and cr.relations.trust(int(c["claimant"])) >= float(ccfg().get("respect_trust", 0.0)):
			if not cid in c["ack"]:
				(c["ack"] as Array).append(cid)


## Kennt dieses Wesen einen fremden Anspruch auf den Gegenstand? (dann soll es ihn nicht einfach nehmen)
func known_foreign(cr: Creature, obj_id: int) -> Dictionary:
	for cid in claims:
		var c: Dictionary = claims[cid]
		if int(c["object"]) == obj_id and not bool(c.get("ended", false)) and int(c["claimant"]) != cr.id and cr.id in c["known_by"]:
			return c
	return {}


## Ein Wesen nimmt einen Gegenstand, auf den es einen fremden Anspruch kennt: der Beanspruchende widerspricht hörbar,
## wenn er es sieht (Vertrauen sinkt etwas). Kein Straf- oder Gewaltrecht.
func on_taken(taker: Creature, obj_id: int) -> void:
	var c := known_foreign(taker, obj_id)
	if c.is_empty():
		return
	var owner: Creature = ctx.creatures.get(int(c["claimant"]), null)
	if owner == null or not owner.alive or ctx.distance_xz(owner.position, taker.position) > float(ccfg().get("hear_m", 8.0)):
		return
	owner.relations.trust_update(taker.id, false, 0.5, ctx.mind_cfg)
	if not taker.id in c["disputed"]:
		(c["disputed"] as Array).append(taker.id)
	ctx.publish({"type": "claim_disputed", "actor": owner.id, "target": taker.id, "position": owner.position,
		"consequences": {"claim": c["id"], "object": obj_id, "words": "Das ist meins (%s)." % str(c["reason"])}, "visibility_m": float(ccfg().get("hear_m", 8.0))}, "warning")


## Anspruch übertragen (angenommener Tausch): alter endet, neuer mit Grund „durch Tausch erhalten“.
func transfer(obj_id: int, from_id: int, to_id: int) -> void:
	for cid in claims:
		var c: Dictionary = claims[cid]
		if int(c["object"]) == obj_id and int(c["claimant"]) == from_id and not bool(c.get("ended", false)):
			c["ended"] = true
	var to: Creature = ctx.creatures.get(to_id, null)
	if to != null:
		var c2 := {"id": next_id, "claimant": to_id, "object": obj_id, "reason": "durch Tausch erhalten", "t": snappedf(ctx.now(), 0.1),
			"known_by": [to_id, from_id], "ack": [from_id], "disputed": [], "ended": false}
		claims[next_id] = c2
		next_id += 1


func to_dict() -> Dictionary:
	var cs := {}
	for k in SaveManager.sorted_keys(claims):
		cs[str(k)] = (claims[k] as Dictionary).duplicate(true)
	return {"claims": cs, "next_id": next_id}


func from_dict(d: Dictionary) -> Array:
	claims.clear()
	for k in d.get("claims", {}):
		var c: Dictionary = (d["claims"][k] as Dictionary).duplicate(true)
		c["id"] = int(c["id"])
		c["claimant"] = int(c["claimant"])
		c["object"] = int(c["object"])
		for key in ["known_by", "ack", "disputed"]:
			var arr: Array = []
			for v in c.get(key, []):
				arr.append(int(v))
			c[key] = arr
		claims[int(k)] = c
	next_id = int(d.get("next_id", 1))
	return []
