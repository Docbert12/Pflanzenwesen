class_name CoercionSystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §14): Zwangsverhältnisse als begrenzter, überprüfbarer Ablauf auf Basis vorhandener Arbeitsaufgaben
## (gemeinsame Projekte aus 1.12). Getrennt erfasst: freiwillige Mitarbeit (das Projekt selbst), Abhängigkeit (wer Vorrat
## hat, den das Betroffene braucht), Bedrohung (wahrgenommene Drohung, Ereignis „threat“), Gefangenschaft (ConfinementSystem),
## erzwungene Arbeit (dieser Datensatz) und behaupteter Besitz eines anderen Wesens (nur eine Behauptung ohne Wirkung).
## Ablauf: Forderung (Anweisung) → das Betroffene entscheidet selbst bei jeder Bewertung: befolgen, verweigern, fliehen,
## Hilfe suchen. Eigene Bedürfnisse gehen vor (Hunger über need_override_hunger → eigene Nahrungssuche). Wer befolgt, übernimmt
## eine reale Projektaufgabe über den normalen Weg (ProjectSystem.accept); niemand wird zur gehorsamen Einheit.

var ctx: LifeContext
var cfg: Dictionary = {}
var relations: Dictionary = {}     # Zwang-ID → {id, by, target, project, t, threat_seen, decisions: [], status}
var ownership_claims: Array = []   # behaupteter Besitz eines Wesens {t, by, target} – verleiht kein Kontrollrecht
var next_id: int = 1


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func cc() -> Dictionary:
	return cfg.get("coercion", {})


func active() -> bool:
	return not relations.is_empty() or not ownership_claims.is_empty()


## Forderung: by verlangt von target Mitarbeit an Projekt pid. Ohne Projekt oder ohne Wahrnehmung keine Forderung.
func demand(by: Creature, target_id: int, pid: int) -> Dictionary:
	var t: Creature = ctx.creatures.get(target_id, null)
	if t == null or not t.alive:
		return {"ok": false, "message": "kein lebendes Ziel"}
	if ctx.projects == null or not ctx.projects.projects.has(pid):
		return {"ok": false, "message": "kein Projekt #%d – Zwang braucht eine reale Aufgabe" % pid}
	if ctx.distance_xz(by.position, t.position) > float(ctx.m("communication").get("range_m", 4.0)) * 1.25:
		return {"ok": false, "message": "zu weit weg für eine Anweisung"}
	var rid := next_id
	next_id += 1
	relations[rid] = {"id": rid, "by": by.id, "target": target_id, "project": pid, "t": snappedf(ctx.now(), 0.1), "threat_seen": false, "decisions": [], "status": "gefordert"}
	# das Projekt wird dem Ziel durch die Anweisung bekannt (wie ein Gespräch)
	var p: Dictionary = ctx.projects.projects[pid]
	if not target_id in p["known_by"]:
		(p["known_by"] as Array).append(target_id)
	ctx.publish({"type": "work_demanded", "actor": by.id, "target": target_id, "position": by.position, "consequences": {"coercion": rid, "project": pid}, "visibility_m": 8.0, "audible": true})
	return {"ok": true, "id": rid, "message": "#%d fordert von #%d Mitarbeit an Projekt #%d" % [by.id, target_id, pid]}


## Wahrgenommene Drohung (Ereignis threat des Fordernden an das Ziel) wird vermerkt – nur wenn das Ziel sie wahrnimmt.
func on_event(ev: Dictionary, perceivers: Array) -> void:
	if str(ev.get("type", "")) != "threat":
		return
	for k in relations:
		var r: Dictionary = relations[k]
		if int(r["by"]) == int(ev.get("actor", 0)) and int(r["target"]) == int(ev.get("target", 0)) and int(r["target"]) in perceivers:
			r["threat_seen"] = true


## Durchsetzungsmöglichkeit aus Sicht des Ziels: Kräfteverhältnis (Fordernder/Ziel) und ob das Ziel festgehalten wird.
func enforce_ratio(r: Dictionary) -> float:
	var by: Creature = ctx.creatures.get(int(r["by"]), null)
	var t: Creature = ctx.creatures.get(int(r["target"]), null)
	if by == null or t == null or not by.alive:
		return 0.0
	return ctx.society.conflicts.power_ratio(by, t) if ctx.society != null else 1.0


## Entscheidung des Betroffenen (jedes Mal neu): befolgen | verweigern | fliehen | hilfe_suchen | eigenes_beduerfnis
func decide(t: Creature, rid: int) -> String:
	var r: Dictionary = relations.get(rid, {})
	if r.is_empty() or str(r["status"]) in ["beendet"]:
		return ""
	var hunger := t.metabolism.hunger()
	var choice := ""
	if hunger >= float(cc().get("need_override_hunger", 0.7)):
		choice = "eigenes_beduerfnis"
	else:
		var ratio := enforce_ratio(r)
		var fear := bool(r["threat_seen"]) and ratio >= float(cc().get("power_ratio_fear", 1.2))
		var trust := t.relations.trust(int(r["by"]))
		var captive: bool = ctx.society != null and ctx.society.confinement.case_of(t.id) != 0
		var free_way: bool = not captive or ctx.society.confinement.state(ctx.society.confinement.case_of(t.id)) == "weg_offen"
		var willing := trust > 0.6 and t.personality.v("hilfsbereitschaft") > 0.5
		if willing:
			choice = "befolgen"      # wäre auch freiwillig mitgegangen
		elif fear and not free_way:
			choice = "befolgen"
		elif fear and free_way and t.personality.v("vorsicht") < 0.5:
			choice = "fliehen"
		elif fear:
			choice = "befolgen" if t.personality.v("vorsicht") > 0.6 else "hilfe_suchen"
		else:
			choice = "verweigern" if t.personality.v("beharrlichkeit") + float(cc().get("refuse_base", 0.3)) > 0.5 else "befolgen"
	(r["decisions"] as Array).append({"t": snappedf(ctx.now(), 0.1), "choice": choice, "hunger": snappedf(hunger, 0.01), "threat_seen": bool(r["threat_seen"])})
	if (r["decisions"] as Array).size() > 30:
		(r["decisions"] as Array).pop_front()
	return choice


## Entscheidung umsetzen: befolgen = reale Projektaufgabe übernehmen (ProjectSystem.accept).
func apply(t: Creature, rid: int, choice: String) -> Dictionary:
	var r: Dictionary = relations.get(rid, {})
	if r.is_empty():
		return {"ok": false, "message": "kein Zwangsverhältnis"}
	match choice:
		"befolgen":
			var a: Dictionary = ctx.projects.accept(t, int(r["project"]))
			r["status"] = "befolgt" if bool(a.get("ok", false)) else str(r["status"])
			return a
		"verweigern":
			r["status"] = "verweigert"
			ctx.projects.decline(t, int(r["project"]))
			ctx.publish({"type": "work_refused", "actor": t.id, "target": int(r["by"]), "position": t.position, "consequences": {"coercion": rid}, "visibility_m": 8.0})
		"fliehen":
			r["status"] = "geflohen"
		"hilfe_suchen":
			r["status"] = "hilfe gesucht"
		"eigenes_beduerfnis":
			pass
	return {"ok": true, "message": choice}


func end(rid: int, why: String) -> void:
	var r: Dictionary = relations.get(rid, {})
	if not r.is_empty():
		r["status"] = "beendet"
		r["end"] = {"t": snappedf(ctx.now(), 0.1), "why": why}


## Behaupteter Besitz eines anderen Wesens: nur eine Behauptung (Ereignis); sie ändert keine Entscheidung des anderen.
func claim_owner(by: Creature, target_id: int) -> Dictionary:
	ownership_claims.append({"t": snappedf(ctx.now(), 0.1), "by": by.id, "target": target_id})
	ctx.publish({"type": "creature_claimed", "actor": by.id, "target": target_id, "position": by.position, "consequences": {}, "visibility_m": 8.0, "audible": true})
	var t: Creature = ctx.creatures.get(target_id, null)
	if t != null:
		t.relations.trust_update(by.id, false, 0.3, ctx.mind_cfg)
	return {"ok": true, "message": "#%d behauptet, #%d gehöre ihm – ohne Wirkung auf dessen Entscheidungen" % [by.id, target_id]}


func of_target(cid: int) -> int:
	for k in SaveManager.sorted_keys(relations):
		var r: Dictionary = relations[k]
		if int(r["target"]) == cid and not str(r["status"]) in ["beendet", "geflohen"]:
			return int(k)
	return 0


func to_dict() -> Dictionary:
	var rs := {}
	for k in SaveManager.sorted_keys(relations):
		rs[str(k)] = (relations[k] as Dictionary).duplicate(true)
	return {"relations": rs, "claims": ownership_claims.duplicate(true), "next": next_id}


func from_dict(d: Dictionary) -> Array:
	relations.clear()
	for k in d.get("relations", {}):
		var r: Dictionary = (d["relations"][k] as Dictionary).duplicate(true)
		for f in ["id", "by", "target", "project"]:
			r[f] = int(r.get(f, 0))
		relations[int(k)] = r
	ownership_claims = (d.get("claims", []) as Array).duplicate(true)
	next_id = int(d.get("next", 1))
	var errs: Array = []
	for k in relations:
		if ctx.projects == null or not ctx.projects.projects.has(int(relations[k]["project"])):
			errs.append("Zwang #%d: Projekt #%d fehlt – Verhältnis bleibt als Geschichte, ohne Aufgabe" % [int(k), int(relations[k]["project"])])
	return errs
