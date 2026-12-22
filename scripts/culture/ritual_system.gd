class_name RitualSystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §9): Rituale aus tatsächlich verfügbaren Handlungen – an einem Ort zusammenkommen, Gegenstand oder
## Nahrung ablegen (Opfergabe: die Portion bleibt am Ort liegen und verdirbt; sie wird nicht gegessen und zählt nicht zur
## Baumgründung), eine Körperbewegung wiederholen (Geste), ein gemeinsames Zeichen. Definition: Ursprung, Teilnehmer,
## Schritte, Ressourcenbedarf, erwartete Folgen, beobachtete Ergebnisse. Ein Ritual kann scheitern, verändert oder aufgegeben
## werden. Keine automatische göttliche Belohnung. Opfergabe ≠ Biomasse im Wurzelbeet ≠ Opfer der Baumgründung.

var ctx: LifeContext
var cfg: Dictionary = {}
var rituals: Dictionary = {}          # Ritual-ID → Definition
var runs: Array = []                  # Ausführungen {ritual, t, participants, offered: [item], ok, why}
var offerings: Dictionary = {}        # Portion-ID → {ritual, by, t, place}
var next_id: int = 1


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not rituals.is_empty()


## Ein Ritual aus Schritten festlegen (Ursprung: ein Wesen, oft nach einer Deutung). Schritte: {do: "versammeln"|"ablegen"|
## "geste"|"zeichen", ...}.
func define(cr: Creature, place: Vector3, steps: Array, expected: String, interpretation: int = 0) -> Dictionary:
	if steps.is_empty() or steps.size() > int(cfg.get("rituals", {}).get("max_steps", 5)):
		return {"ok": false, "message": "1 bis %d Schritte" % int(cfg.get("rituals", {}).get("max_steps", 5))}
	for st in steps:
		if not str(st.get("do", "")) in ["versammeln", "ablegen", "geste", "zeichen"]:
			return {"ok": false, "message": "unbekannter Schritt %s" % str(st.get("do", ""))}
	var rid := next_id
	next_id += 1
	rituals[rid] = {"id": rid, "origin": {"by": cr.id, "t": snappedf(ctx.now(), 0.1), "interpretation": interpretation}, "place": [place.x, place.y, place.z],
		"steps": steps.duplicate(true), "expected": expected, "participants": [cr.id], "observed": [], "status": "neu", "runs": 0, "failures": 0}
	if interpretation != 0 and ctx.society != null and ctx.society.religion.interpretations.has(interpretation):
		(ctx.society.religion.interpretations[interpretation]["practices"] as Array).append(rid)
	return {"ok": true, "ritual": rid}


## Ausführung durch Teilnehmer am Ort: jeder Schritt mit echten Folgen. „ablegen“ braucht eine getragene Portion (sie wird
## am Ort hingelegt und als Opfergabe gemerkt). Scheitert, wenn ein Schritt nicht möglich ist (zu weit, nichts zum Ablegen).
func perform(rid: int, participants: Array) -> Dictionary:
	var r: Dictionary = rituals.get(rid, {})
	if r.is_empty():
		return {"ok": false, "message": "kein Ritual"}
	var place := Vector3(r["place"][0], r["place"][1], r["place"][2])
	var rad := float(cfg.get("rituals", {}).get("gather_radius_m", 4.0))
	var here: Array = []
	for cid in participants:
		var cr: Creature = ctx.creatures.get(int(cid), null)
		if cr != null and cr.alive and ctx.distance_xz(cr.position, place) <= rad:
			here.append(cr.id)
	var offered: Array = []
	var why := ""
	for st in r["steps"]:
		match str(st["do"]):
			"versammeln":
				if here.size() < int(st.get("min", 1)):
					why = "zu wenige am Ort (%d von %d)" % [here.size(), int(st.get("min", 1))]
			"ablegen":
				for cid in here:
					var cr2: Creature = ctx.creatures[int(cid)]
					if cr2.carried_item_id != 0 and ctx.items.has(cr2.carried_item_id):
						var it: FoodItem = ctx.items[cr2.carried_item_id]
						it.carrier_id = 0
						it.position = place + Vector3(0.1 * float(offered.size()), 0, 0)
						cr2.carried_item_id = 0
						offerings[it.id] = {"ritual": rid, "by": cr2.id, "t": snappedf(ctx.now(), 0.1), "place": r["place"].duplicate()}
						offered.append(it.id)
				if offered.is_empty() and why == "":
					why = "nichts zum Ablegen"
			"geste", "zeichen":
				for cid in here:
					var cr3: Creature = ctx.creatures[int(cid)]
					ctx.publish({"type": "ritual_gesture", "actor": cr3.id, "target": 0, "position": cr3.position, "consequences": {"ritual": rid, "step": str(st["do"]), "sign": str(st.get("sign", ""))}, "visibility_m": 8.0})
		if why != "":
			break
	var ok := why == ""
	r["runs"] = int(r["runs"]) + 1
	if not ok:
		r["failures"] = int(r["failures"]) + 1
	for cid in here:
		if not int(cid) in r["participants"]:
			(r["participants"] as Array).append(int(cid))
	r["status"] = "wiederholt" if int(r["runs"]) >= 2 else ("versucht" if ok else "gescheitert")
	runs.append({"ritual": rid, "t": snappedf(ctx.now(), 0.1), "participants": here.duplicate(), "offered": offered.duplicate(), "ok": ok, "why": why})
	while runs.size() > 200:
		runs.pop_front()
	ctx.publish({"type": "ritual_performed", "actor": int(here[0]) if not here.is_empty() else 0, "target": 0, "position": place,
		"consequences": {"ritual": rid, "ok": ok, "participants": here.size(), "offered": offered.size(), "why": why}, "visibility_m": 10.0})
	return {"ok": ok, "why": why, "offered": offered, "participants": here}


## Beobachtetes Ergebnis nach einem Ritual festhalten (was danach geschah – kein Urteil über Ursache).
func note_result(rid: int, text: String) -> void:
	var r: Dictionary = rituals.get(rid, {})
	if not r.is_empty():
		(r["observed"] as Array).append({"t": snappedf(ctx.now(), 0.1), "text": text})


func abandon(rid: int) -> void:
	if rituals.has(rid):
		rituals[rid]["status"] = "aufgegeben"


func is_offering(item_id: int) -> bool:
	return offerings.has(item_id)


func to_dict() -> Dictionary:
	var rs := {}
	for k in SaveManager.sorted_keys(rituals):
		rs[str(k)] = (rituals[k] as Dictionary).duplicate(true)
	var of := {}
	for k in SaveManager.sorted_keys(offerings):
		if ctx.items.has(int(k)):
			of[str(k)] = offerings[k]
	return {"rituals": rs, "runs": runs.duplicate(true), "offerings": of, "next": next_id}


func from_dict(d: Dictionary) -> Array:
	rituals.clear()
	offerings.clear()
	for k in d.get("rituals", {}):
		var r: Dictionary = (d["rituals"][k] as Dictionary).duplicate(true)
		r["id"] = int(r["id"])
		rituals[int(k)] = r
	runs = (d.get("runs", []) as Array).duplicate(true)
	for k in d.get("offerings", {}):
		offerings[int(k)] = d["offerings"][k]
	next_id = int(d.get("next", 1))
	return []
