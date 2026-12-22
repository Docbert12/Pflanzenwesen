class_name LeadershipSystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §7): Führung entsteht aus wahrgenommenen Eigenschaften (Erfahrung, gelungene Koordination,
## Vertrauen, Unterstützung anderer). Anerkennung gibt jedes Mitglied selbst und kann sie zurücknehmen. Ein Titel gibt keine
## Kontrolle: ein Vorschlag oder Befehl wird von jedem Empfänger selbst bewertet (zustimmen, verhandeln, verweigern, ausweichen).

var ctx: LifeContext
var cfg: Dictionary = {}
var support: Dictionary = {}          # Gemeinschaft-ID → {Mitglied-ID: anerkannte Person}
var proposals: Array = []             # {id, group, by, kind, detail, t, answers: {cid: antwort}}
var next_id: int = 1


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not support.is_empty() or not proposals.is_empty()


## Eigene Einschätzung, wie sehr cr das Wesen cand als Führung sieht (0…1).
func score(cr: Creature, cand_id: int) -> float:
	var lc: Dictionary = cfg.get("leadership", {})
	var cand: Creature = ctx.creatures.get(cand_id, null)
	if cand == null:
		return 0.0
	var exp := clampf(float((cand.tech.get("procedures", {}) as Dictionary).size()) / 10.0, 0.0, 1.0)
	var coord := 0.0
	if ctx.projects != null:
		var done := 0
		for pid in ctx.projects.projects:
			var p: Dictionary = ctx.projects.projects[pid]
			if int(p.get("proposer", 0)) == cand_id and str(p.get("status", "")) == "fertig":
				done += 1
		coord = clampf(float(done) / 3.0, 0.0, 1.0)
	return float(lc.get("w_trust", 0.5)) * cr.relations.trust(cand_id) + float(lc.get("w_experience", 0.3)) * exp + float(lc.get("w_coordination", 0.2)) * coord


## Mitglied überdenkt seine Anerkennung (je Gemeinschaft eine Person oder niemand).
func reconsider(cr: Creature, gid: int) -> int:
	if ctx.society == null or not ctx.society.groups.is_member(cr.id, gid):
		return 0
	var best := 0
	var bs := float(cfg.get("leadership", {}).get("recognize_threshold", 0.55))
	for mid in SaveManager.sorted_keys(ctx.society.groups.groups[gid]["members"]):
		if int(mid) == cr.id:
			continue
		var s := score(cr, int(mid))
		if s > bs:
			bs = s
			best = int(mid)
	if not support.has(gid):
		support[gid] = {}
	var before := int(support[gid].get(cr.id, 0))
	if best == 0:
		support[gid].erase(cr.id)
	else:
		support[gid][cr.id] = best
	if before != best:
		ctx.publish({"type": "leader_recognized" if best != 0 else "leader_unrecognized", "actor": cr.id, "target": best if best != 0 else before, "position": cr.position,
			"consequences": {"group": gid}, "visibility_m": 4.0})
	return best


## Wer wird von den meisten anerkannt? Rückgabe {id, supporters}.
func leader(gid: int) -> Dictionary:
	var cnt := {}
	for m in support.get(gid, {}):
		var l := int(support[gid][m])
		cnt[l] = int(cnt.get(l, 0)) + 1
	var best := 0
	var bn := 0
	for l in SaveManager.sorted_keys(cnt):
		if int(cnt[l]) > bn:
			bn = int(cnt[l])
			best = int(l)
	return {"id": best, "supporters": bn}


## Vorschlag einer Person (auch der anerkannten Führung) an die Gemeinschaft; jedes Mitglied antwortet selbst.
func propose(by: Creature, gid: int, kind: String, detail: Dictionary) -> int:
	var pid := next_id
	next_id += 1
	proposals.append({"id": pid, "group": gid, "by": by.id, "kind": kind, "detail": detail.duplicate(true), "t": snappedf(ctx.now(), 0.1), "answers": {}})
	ctx.publish({"type": "group_proposal", "actor": by.id, "target": 0, "position": by.position, "consequences": {"group": gid, "proposal": pid, "kind": kind}, "visibility_m": 6.0, "audible": true})
	return pid


## Antwort eines Empfängers: Vorteil für sich (Hunger, Last), Vertrauen, Anerkennung als Führung (follow_bonus), Persönlichkeit.
func answer(cr: Creature, pid: int) -> String:
	for p in proposals:
		if int(p["id"]) != pid:
			continue
		if (p["answers"] as Dictionary).has(cr.id):
			return str(p["answers"][cr.id])
		var u := 0.4 * cr.relations.trust(int(p["by"])) + 0.3 * cr.personality.v("hilfsbereitschaft") + 0.2 * cr.personality.v("geselligkeit")
		if int(support.get(int(p["group"]), {}).get(cr.id, 0)) == int(p["by"]):
			u += float(cfg.get("leadership", {}).get("follow_bonus", 0.15))
		u -= 0.5 * cr.metabolism.hunger() + 0.3 * (1.0 - cr.health.vitality())     # eigene Bedürfnisse zuerst
		var a := "zustimmen" if u >= 0.55 else ("verhandeln" if u >= 0.4 else ("ausweichen" if cr.personality.v("vorsicht") > 0.6 else "verweigern"))
		if str(p["kind"]) == "baumgruendung":
			# Prompt 10 §16: Zustimmung, Ablehnung, Streit über die Opfer, freiwillige Teilnahme – jedes Wesen für sich.
			# Die Antwort registriert NIEMANDEN als Opfer; das bleibt allein der Gründungsablauf des Lebensbaum-Moduls.
			var part := 0.5 * cr.personality.v("hilfsbereitschaft") + 0.5 * (1.0 - cr.health.vitality())
			if a == "zustimmen" and part >= 0.7:
				a = "teilnehmen"
			elif a in ["verweigern", "ausweichen"] and cr.personality.v("beharrlichkeit") > 0.6:
				a = "streiten"
		p["answers"][cr.id] = a
		return a
	return ""


func to_dict() -> Dictionary:
	var s := {}
	for g in SaveManager.sorted_keys(support):
		var inner := {}
		for m in SaveManager.sorted_keys(support[g]):
			inner[str(m)] = int(support[g][m])
		s[str(g)] = inner
	var ps: Array = []
	for p in proposals:
		var q: Dictionary = (p as Dictionary).duplicate(true)
		var an := {}
		for k in SaveManager.sorted_keys(q["answers"]):
			an[str(k)] = q["answers"][k]
		q["answers"] = an
		ps.append(q)
	return {"support": s, "proposals": ps, "next": next_id}


func from_dict(d: Dictionary) -> Array:
	support.clear()
	for g in d.get("support", {}):
		support[int(g)] = {}
		for m in d["support"][g]:
			support[int(g)][int(m)] = int(d["support"][g][m])
	proposals.clear()
	for p in d.get("proposals", []):
		var q: Dictionary = (p as Dictionary).duplicate(true)
		var an := {}
		for k in q.get("answers", {}):
			an[int(k)] = q["answers"][k]
		q["answers"] = an
		proposals.append(q)
	next_id = int(d.get("next", 1))
	return []
