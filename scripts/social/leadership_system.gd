class_name LeadershipSystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §7): Führung entsteht aus wahrgenommenen Eigenschaften (Erfahrung, gelungene Koordination,
## Vertrauen, Unterstützung anderer). Anerkennung gibt jedes Mitglied selbst und kann sie zurücknehmen. Ein Titel gibt keine
## Kontrolle: ein Vorschlag oder Befehl wird von jedem Empfänger selbst bewertet (zustimmen, verhandeln, verweigern, ausweichen).
## Entscheidung D23 b: **Einfluss** (0 … 1 je Gemeinschaft) – wessen Vorschläge angenommen werden, dessen Wort zählt beim nächsten Mal
## mehr; Ablehnung und Zeit lassen ihn wieder schwinden. Einfluss gewichtet nur die Antworten der anderen, er entscheidet nichts.

var ctx: LifeContext
var cfg: Dictionary = {}
var support: Dictionary = {}          # Gemeinschaft-ID → {Mitglied-ID: anerkannte Person}
var proposals: Array = []             # {id, group, by, kind, detail, t, answers: {cid: antwort}}
var influence: Dictionary = {}        # D23 b: Gemeinschaft-ID → {Wesen-ID: 0 … 1}
var next_id: int = 1


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not support.is_empty() or not proposals.is_empty() or not influence.is_empty()


# ── Einfluss (D23 b) ──────────────────────────────

func influence_of(cid: int, gid: int) -> float:
	return float(influence.get(gid, {}).get(cid, 0.0))


## Jede Antwort auf einen Vorschlag verändert den Einfluss des Vorschlagenden: Zustimmung hebt ihn (immer langsamer), Ablehnung senkt ihn.
func note_answer(by: int, gid: int, a: String) -> void:
	var lc: Dictionary = cfg.get("leadership", {})
	var v := influence_of(by, gid)
	if a in ["zustimmen", "teilnehmen", "angenommen"]:
		v += float(lc.get("influence_gain", 0.08)) * (1.0 - v)
	elif a in ["verweigern", "streiten", "widersprechen", "abgelehnt"]:
		v -= float(lc.get("influence_loss", 0.12)) * v
	else:
		return
	if not influence.has(gid):
		influence[gid] = {}
	influence[gid][by] = snappedf(clampf(v, 0.0, 1.0), 0.0001)


## Antwort auf ein gemeinsames Vorhaben (ProjectSystem): zählt in jeder Gemeinschaft, in der beide Mitglied sind.
func note_project(by: int, cid: int, accepted: bool) -> void:
	if ctx.society == null or by == 0 or by == cid:
		return
	for gid in ctx.society.groups.groups_of(by):
		if ctx.society.groups.is_member(cid, int(gid)):
			note_answer(by, int(gid), "angenommen" if accepted else "abgelehnt")


## Einfluss schwindet mit der Zeit (Zeitkonstante influence_days).
func decay(days: float) -> void:
	var f := exp(-days / maxf(0.1, float(cfg.get("leadership", {}).get("influence_days", 16.0))))
	for gid in influence.keys():
		for cid in (influence[gid] as Dictionary).keys():
			var v := float(influence[gid][cid]) * f
			if v < 0.002:
				influence[gid].erase(cid)
			else:
				influence[gid][cid] = snappedf(v, 0.0001)
		if (influence[gid] as Dictionary).is_empty():
			influence.erase(gid)


## Eigene Einschätzung, wie sehr cr das Wesen cand als Führung sieht (0…1).
func score(cr: Creature, cand_id: int, gid: int = 0) -> float:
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
	return float(lc.get("w_trust", 0.5)) * cr.relations.trust(cand_id) + float(lc.get("w_experience", 0.3)) * exp + float(lc.get("w_coordination", 0.2)) * coord \
		+ float(lc.get("w_influence", 0.25)) * influence_of(cand_id, gid)


## Mitglied überdenkt seine Anerkennung (je Gemeinschaft eine Person oder niemand).
func reconsider(cr: Creature, gid: int) -> int:
	if ctx.society == null or not ctx.society.groups.is_member(cr.id, gid):
		return 0
	var best := 0
	var bs := float(cfg.get("leadership", {}).get("recognize_threshold", 0.55))
	for mid in SaveManager.sorted_keys(ctx.society.groups.groups[gid]["members"]):
		if int(mid) == cr.id:
			continue
		var s := score(cr, int(mid), gid)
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
		if str(p["kind"]) == "linie":      # D23 c: eigene Stellungnahme (IdealSystem), hier nur vermerkt
			var la: String = ctx.society.ideals.take_stance(cr, int(p["detail"].get("line", 0))) if ctx.society != null else ""
			p["answers"][cr.id] = la
			return la
		var u := 0.4 * cr.relations.trust(int(p["by"])) + 0.3 * cr.personality.v("hilfsbereitschaft") + 0.2 * cr.personality.v("geselligkeit")
		u += float(cfg.get("leadership", {}).get("answer_influence", 0.2)) * influence_of(int(p["by"]), int(p["group"]))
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
		note_answer(int(p["by"]), int(p["group"]), a)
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
	var out := {"support": s, "proposals": ps, "next": next_id}
	if not influence.is_empty():
		var inf := {}
		for g in SaveManager.sorted_keys(influence):
			var one := {}
			for m in SaveManager.sorted_keys(influence[g]):
				one[str(m)] = influence[g][m]
			inf[str(g)] = one
		out["influence"] = inf
	return out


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
		for f in ["id", "group", "by"]:
			q[f] = int(q.get(f, 0))
		if (q.get("detail", {}) as Dictionary).has("line"):
			q["detail"]["line"] = int(q["detail"]["line"])
		proposals.append(q)
	next_id = int(d.get("next", 1))
	influence.clear()
	for g in d.get("influence", {}):
		influence[int(g)] = {}
		for m in d["influence"][g]:
			influence[int(g)][int(m)] = float(d["influence"][g][m])
	return []
