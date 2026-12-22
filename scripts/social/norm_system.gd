class_name NormSystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §6): gemeinsame Regeln als soziale Erwartungen, keine Naturgesetze.
## Regel: Gegenstand (Typ), erwartete oder untersagte Handlung, Geltungsbereich (Gemeinschaft, Ort), Ursprung, Befürworter,
## Gegner, Bekanntheit (je Wesen mit Quelle und Sicherheit, auch missverstanden), vorgeschlagene Reaktion auf Verstöße.
## Bekannt wird eine Regel nur durch Vorschlag in Hör-/Sichtweite, Gespräch (Weitergabe mit Herkunft) oder eine beobachtete
## Reaktion. Ein Verstoß wird nur erkannt, wenn ein Wesen, das die Regel kennt, die Handlung wahrnimmt (kein globaler Detektor).
## Verstöße je Typ: nahrung_teilen (eine Bitte um Nahrung abgelehnt), vorrat_schonen (aus dem Gemeinschaftsvorrat nehmen, ohne
## hungrig zu sein), anspruch_achten (ein beanspruchtes Stück eines anderen nehmen), projekt_helfen (eine zugesagte Aufgabe
## abbrechen), ort_achten (am besonderen Ort etwas wegnehmen).

var ctx: LifeContext
var cfg: Dictionary = {}
var norms: Dictionary = {}            # Regel-ID → Datensatz
var violations: Array = []            # wahrgenommene Verstöße {t, norm, actor, observers: [..], event}
var next_id: int = 1


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not norms.is_empty()


func c() -> Dictionary:
	return cfg.get("norms", {})


## Vorschlag einer Regel durch ein Wesen (eigener Handlungsvorgang). Wer ihn wahrnimmt, kennt sie (on_event).
func propose(cr: Creature, gid: int, type: String, detail: Dictionary, sanction: String = "missbilligen") -> Dictionary:
	if not type in c().get("types", []):
		return {"ok": false, "message": "unbekannter Regeltyp %s" % type}
	var nid := next_id
	next_id += 1
	var n := {"id": nid, "group": gid, "type": type, "detail": detail.duplicate(true), "expected": _expected(type), "scope": {"group": gid, "place": detail.get("place", [])},
		"origin": {"by": cr.id, "t": snappedf(ctx.now(), 0.1), "how": "vorschlag"}, "supporters": [cr.id], "opponents": [], "known_by": {},
		"sanction": sanction, "status": "vorgeschlagen"}
	n["known_by"][cr.id] = {"source": "eigener_vorschlag", "certainty": 1.0, "t": snappedf(ctx.now(), 0.1), "correct": true}
	norms[nid] = n
	if ctx.society != null and ctx.society.groups.groups.has(gid):
		(ctx.society.groups.groups[gid]["norms"] as Array).append(nid)
	ctx.publish({"type": "norm_proposed", "actor": cr.id, "target": 0, "position": cr.position, "consequences": {"norm": nid, "type": type, "group": gid}, "visibility_m": 6.0, "audible": true})
	return {"ok": true, "norm": nid, "message": "schlägt die Regel „%s“ vor" % _expected(type)}


static func _expected(type: String) -> String:
	return {"nahrung_teilen": "Nahrung mit Hungrigen teilen", "vorrat_schonen": "den Gemeinschaftsvorrat nur bei Hunger nutzen",
		"anspruch_achten": "anerkannte Besitzansprüche achten", "projekt_helfen": "bei vereinbarten Projekten helfen",
		"ort_achten": "am besonderen Ort nichts wegnehmen"}.get(type, type)


func knows(cid: int, nid: int) -> bool:
	var n: Dictionary = norms.get(nid, {})
	return not n.is_empty() and (n["known_by"] as Dictionary).has(cid)


## Ein Wesen erfährt die Regel (Quelle, Sicherheit). Missverstehen: mit misunderstand_chance (fest aus IDs) falsch verstanden.
func learn(cid: int, nid: int, source: String, certainty: float) -> bool:
	var n: Dictionary = norms.get(nid, {})
	if n.is_empty() or (n["known_by"] as Dictionary).has(cid):
		return false
	var key := posmod(cid * 2654435761 + nid * 97 + 13, 1000)
	var correct := float(key) / 1000.0 >= float(c().get("misunderstand_chance", 0.15)) or source == "eigener_vorschlag"
	n["known_by"][cid] = {"source": source, "certainty": snappedf(certainty, 0.001), "t": snappedf(ctx.now(), 0.1), "correct": correct}
	return true


## Eigene Haltung zur Regel (befürworten oder bestreiten), nach Persönlichkeit und Vertrauen zum Urheber.
func take_stance(cr: Creature, nid: int) -> String:
	var n: Dictionary = norms.get(nid, {})
	if n.is_empty() or not knows(cr.id, nid) or cr.id in n["supporters"] or cr.id in n["opponents"]:
		return ""
	var base := 0.5 * cr.personality.v("hilfsbereitschaft") + 0.3 * cr.relations.trust(int(n["origin"]["by"])) + 0.2 * cr.personality.v("geselligkeit")
	if str(n["type"]) == "vorrat_schonen":
		base -= 0.3 * cr.metabolism.hunger()          # Hunger macht eine Vorratsregel weniger annehmbar
	var side := "supporters" if base >= float(c().get("support_threshold", 0.5)) else "opponents"
	n[side].append(cr.id)
	if (n["supporters"] as Array).size() >= 2 and str(n["status"]) == "vorgeschlagen":
		n["status"] = "geteilt"
	return side


## Wahrgenommene Handlung prüfen: ist sie ein Verstoß gegen eine Regel, die der Beobachter kennt (und richtig verstanden hat)?
func on_event(ev: Dictionary, perceivers: Array) -> void:
	var t := str(ev.get("type", ""))
	var actor := int(ev.get("actor", 0))
	if t == "norm_proposed":
		var nid := int(ev.get("consequences", {}).get("norm", 0))
		for oid in perceivers:
			if int(oid) != actor and learn(int(oid), nid, "gesehen_gehört", float(c().get("see_certainty", 0.8))):
				var cr: Creature = ctx.creatures.get(int(oid), null)
				if cr != null:
					take_stance(cr, nid)
		return
	var vt := _violation(ev)
	var vtype := str(vt[0])
	actor = int(vt[1])
	if vtype == "" or actor == 0:
		return
	for nid in SaveManager.sorted_keys(norms):
		var n: Dictionary = norms[nid]
		if str(n["type"]) != vtype or str(n["status"]) == "aufgegeben":
			continue
		var gid := int(n["group"])
		if ctx.society != null and not ctx.society.groups.is_member(actor, gid):
			continue                                    # die Regel gilt im Geltungsbereich der Gemeinschaft
		var obs: Array = []
		for oid in perceivers:
			if int(oid) == actor or not knows(int(oid), int(nid)) or not bool(n["known_by"][int(oid)].get("correct", true)):
				continue
			obs.append(int(oid))
		if obs.is_empty():
			continue
		violations.append({"t": snappedf(ctx.now(), 0.1), "norm": int(nid), "actor": actor, "observers": obs, "event": t})
		while violations.size() > 200:
			violations.pop_front()
		for oid in obs:
			var o: Creature = ctx.creatures.get(int(oid), null)
			if o != null and ctx.society != null:
				ctx.society.reputation.violation_seen(o, actor, int(nid))
		ctx.publish({"type": "norm_violation_seen", "actor": obs[0], "target": actor, "position": ev.get("position", Vector3.ZERO),
			"consequences": {"norm": int(nid), "type": vtype, "observers": obs.size(), "reaction": str(n["sanction"])}, "visibility_m": 5.0})


## [Regeltyp, Verstoßender] einer wahrgenommenen Handlung oder ["", 0].
func _violation(ev: Dictionary) -> Array:
	var t := str(ev.get("type", ""))
	var cs: Dictionary = ev.get("consequences", {})
	match t:
		"request_declined":
			return ["nahrung_teilen", int(ev.get("actor", 0))]
		"store_taken":
			return ["vorrat_schonen", int(ev.get("actor", 0))] if not bool(cs.get("hungry", true)) else ["", 0]
		"claim_disputed":
			return ["anspruch_achten", int(ev.get("target", 0))]       # der Nehmende ist das Ziel des Widerspruchs
		"project_task_abandoned":
			return ["projekt_helfen", int(ev.get("actor", 0))]
		"special_place_taken":
			return ["ort_achten", int(ev.get("actor", 0))]
	return ["", 0]


func audit() -> Array:
	return []


func to_dict() -> Dictionary:
	var ns := {}
	for nid in SaveManager.sorted_keys(norms):
		var n: Dictionary = (norms[nid] as Dictionary).duplicate(true)
		var kb := {}
		for cid in SaveManager.sorted_keys(n["known_by"]):
			kb[str(cid)] = n["known_by"][cid]
		n["known_by"] = kb
		ns[str(nid)] = n
	return {"norms": ns, "violations": violations.duplicate(true), "next": next_id}


func from_dict(d: Dictionary) -> Array:
	norms.clear()
	for k in d.get("norms", {}):
		var n: Dictionary = (d["norms"][k] as Dictionary).duplicate(true)
		var kb := {}
		for ck in n.get("known_by", {}):
			kb[int(ck)] = n["known_by"][ck]
		n["known_by"] = kb
		n["id"] = int(n["id"])
		n["group"] = int(n["group"])
		var sup: Array = []
		for v in n.get("supporters", []):
			sup.append(int(v))
		n["supporters"] = sup
		var opp: Array = []
		for v in n.get("opponents", []):
			opp.append(int(v))
		n["opponents"] = opp
		norms[int(k)] = n
	violations = (d.get("violations", []) as Array).duplicate(true)
	next_id = int(d.get("next", 1))
	return []
