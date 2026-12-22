class_name ReligionSystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §8): Deutungen außergewöhnlicher Ereignisse. Jedes Wesen, das ein solches Ereignis wahrnimmt, deutet
## es selbst – aus dem, was es kurz vorher tat oder sah (eigene Erinnerung), dem Ort, dem Lebensbaum oder als Zufall; die Wesen
## wissen nichts vom Spieler und vom Göttermenü. Eine Deutung ist eine strukturierte Behauptung mit Erfahrungsquellen,
## Unsicherheit, Befürwortern und abweichenden Deutungen; gemeinsam wird sie erst, wenn sie weitergegeben und übernommen wird
## (CulturalTransmission) und mindestens min_supporters_shared Wesen sie vertreten. Ollama darf Deutungen vorschlagen, aber
## keine objektive Wahrheit eintragen – hier gibt es gar keinen Eintrag „wahre Ursache“.

var ctx: LifeContext
var cfg: Dictionary = {}
var interpretations: Dictionary = {}  # Deutung-ID → {id, claim: {event, cause, place}, sources: [{creature, event_seq, t}], supporters: [], doubters: [], practices: [], t}
var personal: Dictionary = {}         # Wesen-ID → {Deutung-ID: Sicherheit}
var next_id: int = 1


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not interpretations.is_empty()


func _rc() -> Dictionary:
	return cfg.get("religion", {})


## Außergewöhnliches Ereignis? (Eingriffe des Spielers erscheinen als Weltereignis; Blitzfeuer)
func extraordinary(ev: Dictionary) -> String:
	var t := str(ev.get("type", ""))
	if t == "fire_started" and str(ev.get("consequences", {}).get("why", "")).contains("Blitz"):
		return "blitz_feuer"
	return t if t in _rc().get("events", []) else ""


## Eigene Deutung eines Wesens: welche Ursache sieht es? Aus der eigenen jüngsten Handlung (Erinnerung), der Nähe zum Baum
## oder zum Ort; sonst Zufall. Unterschiedliche Beobachter kommen so zu unterschiedlichen Deutungen.
func interpret(cr: Creature, kind: String, ev: Dictionary) -> int:
	var cause := "zufall"
	var detail := ""
	var last: Array = cr.memory.recall({"since": ctx.now() - 30.0, "participant": cr.id}, ctx.now(), ctx.mind_cfg, 1)
	if not last.is_empty() and str(last[0].get("type", "")) != kind:
		cause = "handlung_vorher"
		detail = str(last[0].get("type", ""))
	elif ctx.distance_xz(cr.position, ctx.tree_center()) < 4.0:
		cause = "baum"
	elif cr.personality.v("neugier") > 0.6:
		cause = "ort"
		var p: Vector3 = ev.get("position", cr.position)
		detail = "%d,%d" % [int(p.x), int(p.z)]
	var iid := _find(kind, cause, detail)
	if iid == 0:
		iid = next_id
		next_id += 1
		interpretations[iid] = {"id": iid, "claim": {"event": kind, "cause": cause, "detail": detail}, "sources": [], "supporters": [], "doubters": [], "practices": [], "t": snappedf(ctx.now(), 0.1)}
	var it: Dictionary = interpretations[iid]
	(it["sources"] as Array).append({"creature": cr.id, "event_seq": int(ev.get("seq", 0)), "t": snappedf(ctx.now(), 0.1)})
	if not cr.id in it["supporters"]:
		(it["supporters"] as Array).append(cr.id)
	if not personal.has(cr.id):
		personal[cr.id] = {}
	personal[cr.id][iid] = snappedf(minf(0.9, float(personal[cr.id].get(iid, 0.0)) + 0.3), 0.001)
	# andere Deutungen desselben Ereignisses, die dieses Wesen vorher vertrat, bezweifelt es nun (abweichend)
	for oid in interpretations:
		if int(oid) != iid and str(interpretations[oid]["claim"]["event"]) == kind and cr.id in interpretations[oid]["supporters"]:
			(interpretations[oid]["supporters"] as Array).erase(cr.id)
			if not cr.id in interpretations[oid]["doubters"]:
				(interpretations[oid]["doubters"] as Array).append(cr.id)
	return iid


func _find(kind: String, cause: String, detail: String) -> int:
	for iid in interpretations:
		var c: Dictionary = interpretations[iid]["claim"]
		if str(c["event"]) == kind and str(c["cause"]) == cause and str(c["detail"]) == detail:
			return int(iid)
	return 0


## Gehört: eine Deutung übernehmen (mit geringerer Sicherheit, abhängig vom Vertrauen) – keine neue Erfahrungsquelle.
func adopt(cr: Creature, iid: int, speaker: int) -> bool:
	var it: Dictionary = interpretations.get(iid, {})
	if it.is_empty():
		return false
	var trust := cr.relations.trust(speaker)
	if not personal.has(cr.id):
		personal[cr.id] = {}
	var own := _own_for_event(cr.id, str(it["claim"]["event"]))
	if own != 0 and own != iid and float(personal[cr.id][own]) > trust * 0.6:
		if not cr.id in it["doubters"]:
			(it["doubters"] as Array).append(cr.id)        # eigene, sicherere Deutung bleibt – abweichend
		return false
	personal[cr.id][iid] = snappedf(maxf(float(personal[cr.id].get(iid, 0.0)), trust * 0.6), 0.001)
	if not cr.id in it["supporters"]:
		(it["supporters"] as Array).append(cr.id)
	return true


func _own_for_event(cid: int, kind: String) -> int:
	var best := 0
	var bs := 0.0
	for iid in personal.get(cid, {}):
		if str(interpretations.get(iid, {}).get("claim", {}).get("event", "")) == kind and float(personal[cid][iid]) > bs:
			bs = float(personal[cid][iid])
			best = int(iid)
	return best


func shared(iid: int) -> bool:
	return (interpretations.get(iid, {}).get("supporters", []) as Array).size() >= int(_rc().get("min_supporters_shared", 2))


func on_event(ev: Dictionary, perceivers: Array) -> void:
	var kind := extraordinary(ev)
	if kind == "":
		return
	for oid in perceivers:
		var cr: Creature = ctx.creatures.get(int(oid), null)
		if cr != null and cr.alive:
			interpret(cr, kind, ev)


static func describe(it: Dictionary) -> String:
	var c: Dictionary = it["claim"]
	var cause: String = {"handlung_vorher": "kam nach der eigenen Handlung „%s“" % str(c["detail"]), "baum": "kam vom Lebensbaum", "ort": "gehört zu diesem Ort (%s)" % str(c["detail"]),
		"zufall": "war Zufall", "jemand_anderes": "kam von einem anderen Wesen"}.get(str(c["cause"]), str(c["cause"]))
	return "„%s“ %s" % [str(c["event"]), cause]


func to_dict() -> Dictionary:
	var its := {}
	for k in SaveManager.sorted_keys(interpretations):
		its[str(k)] = (interpretations[k] as Dictionary).duplicate(true)
	var pe := {}
	for k in SaveManager.sorted_keys(personal):
		var inner := {}
		for i in SaveManager.sorted_keys(personal[k]):
			inner[str(i)] = personal[k][i]
		pe[str(k)] = inner
	return {"interpretations": its, "personal": pe, "next": next_id}


func from_dict(d: Dictionary) -> Array:
	interpretations.clear()
	personal.clear()
	for k in d.get("interpretations", {}):
		var it: Dictionary = (d["interpretations"][k] as Dictionary).duplicate(true)
		for key in ["supporters", "doubters", "practices"]:
			var arr: Array = []
			for v in it.get(key, []):
				arr.append(int(v))
			it[key] = arr
		it["id"] = int(it["id"])
		interpretations[int(k)] = it
	for k in d.get("personal", {}):
		personal[int(k)] = {}
		for i in d["personal"][k]:
			personal[int(k)][int(i)] = float(d["personal"][k][i])
	next_id = int(d.get("next", 1))
	return []
