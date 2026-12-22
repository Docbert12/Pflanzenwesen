class_name GroupSystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §4, §15): Gemeinschaften. Eine Gemeinschaft hat ID, Entstehungsereignis, Beteiligte, gemeinsame
## Interessen oder Praktiken, Zugehörigkeitsregel, anerkannte Rollen, gemeinsame Projekte und Beziehungen zu anderen.
## Vorgänge: gründen, einladen, beitreten (eigene Zusage), ablehnen, austreten, Ausschlussversuch (Streit über Zugehörigkeit),
## abspalten (neue Gemeinschaft mit Ortswechsel oder organisatorischer Trennung). Ein Ausschluss ändert nur die Anerkennung;
## niemand wird versetzt, es gibt keine unsichtbare Sperre.

var ctx: LifeContext
var cfg: Dictionary = {}
var groups: Dictionary = {}           # Gemeinschaft-ID → Datensatz
var invites: Dictionary = {}          # Einladung-ID → {id, group, from, to, t, status}
var disputes: Array = []              # Streit über Zugehörigkeit {id, group, target, by, t, support: [], oppose: [], status}
var next_group: int = 1
var next_invite: int = 1
var next_dispute: int = 1
var history: Array = []               # Vorgänge (begrenzt): {t, kind, group, actor, target, text}


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not groups.is_empty() or not invites.is_empty()


func _log(kind: String, gid: int, actor: int, target: int, text: String) -> void:
	history.append({"t": snappedf(ctx.now(), 0.1), "kind": kind, "group": gid, "actor": actor, "target": target, "text": text})
	while history.size() > 200:
		history.pop_front()


func found(cr: Creature, interests: Array, name: String = "", event: String = "gründung", parent: int = 0) -> Dictionary:
	var gid := next_group
	next_group += 1
	var g := {"id": gid, "name": name if name != "" else "Gemeinschaft %d" % gid, "origin": {"event": event, "t": snappedf(ctx.now(), 0.1), "by": cr.id},
		"members": {}, "interests": interests.duplicate(), "join_rule": "einladung", "roles": {}, "projects": [], "relations": {}, "status": "aktiv",
		"parent": parent, "norms": [], "excluded": []}
	g["members"][cr.id] = GroupMembership.record(cr.id, ctx.now(), "gründung", cr.id)
	groups[gid] = g
	_log("gegründet", gid, cr.id, 0, "%s gegründet von #%d (%s)" % [g["name"], cr.id, ", ".join(interests)])
	ctx.publish({"type": "group_founded", "actor": cr.id, "target": 0, "position": cr.position, "consequences": {"group": gid, "interests": interests.duplicate()}, "visibility_m": 8.0})
	return {"ok": true, "group": gid, "message": "%s gegründet" % g["name"]}


func is_member(cid: int, gid: int) -> bool:
	var g: Dictionary = groups.get(gid, {})
	return not g.is_empty() and (g["members"] as Dictionary).has(cid) and bool(g["members"][cid].get("recognized", true))


func groups_of(cid: int) -> Array:
	var out: Array = []
	for gid in SaveManager.sorted_keys(groups):
		if (groups[gid]["members"] as Dictionary).has(cid):
			out.append(int(gid))
	return out


## Einladung: nur ein Mitglied lädt ein; das Ziel muss in Hörweite sein (es erfährt davon nur so).
func invite(from: Creature, to_id: int, gid: int) -> Dictionary:
	if not is_member(from.id, gid):
		return {"ok": false, "message": "nur Mitglieder laden ein"}
	if is_member(to_id, gid):
		return {"ok": false, "message": "schon Mitglied"}
	var to: Creature = ctx.creatures.get(to_id, null)
	if to == null or not to.alive or ctx.distance_xz(from.position, to.position) > float(ctx.m("communication").get("talk_range_m", 4.0)) + 2.0:
		return {"ok": false, "message": "nicht in Hörweite"}
	var iid := next_invite
	next_invite += 1
	invites[iid] = {"id": iid, "group": gid, "from": from.id, "to": to_id, "t": snappedf(ctx.now(), 0.01), "status": "offen"}
	_log("eingeladen", gid, from.id, to_id, "#%d lädt #%d ein" % [from.id, to_id])
	ctx.publish({"type": "group_invite", "actor": from.id, "target": to_id, "position": from.position, "consequences": {"group": gid, "invite": iid}, "visibility_m": 6.0})
	return {"ok": true, "invite": iid, "message": "#%d eingeladen" % to_id}


## Antwort des Eingeladenen: eigene Bewertung (GroupMembership.evaluate_invite) oder ausdrücklich (decide = "ja"/"nein").
func respond(cr: Creature, iid: int, decide: String = "") -> Dictionary:
	var inv: Dictionary = invites.get(iid, {})
	if inv.is_empty() or int(inv["to"]) != cr.id or str(inv["status"]) != "offen":
		return {"ok": false, "message": "keine offene Einladung"}
	var g: Dictionary = groups.get(int(inv["group"]), {})
	if g.is_empty() or str(g["status"]) != "aktiv":
		inv["status"] = "verfallen"
		return {"ok": false, "message": "Gemeinschaft gibt es nicht mehr"}
	var ev := GroupMembership.evaluate_invite(cr, int(inv["from"]), g, cfg)
	var accept: bool = bool(ev["accept"]) if decide == "" else decide == "ja"
	inv["status"] = "angenommen" if accept else "abgelehnt"
	inv["score"] = ev["score"]
	if accept:
		g["members"][cr.id] = GroupMembership.record(cr.id, ctx.now(), "einladung", int(inv["from"]))
		_log("beigetreten", int(g["id"]), cr.id, int(inv["from"]), "#%d tritt bei (Bewertung %.2f)" % [cr.id, float(ev["score"])])
	else:
		_log("abgelehnt", int(g["id"]), cr.id, int(inv["from"]), "#%d lehnt ab (Bewertung %.2f)" % [cr.id, float(ev["score"])])
	ctx.publish({"type": "group_joined" if accept else "group_declined", "actor": cr.id, "target": int(inv["from"]), "position": cr.position,
		"consequences": {"group": int(g["id"]), "score": ev["score"]}, "visibility_m": 6.0})
	return {"ok": true, "accepted": accept, "score": ev["score"], "parts": ev["parts"], "message": ("tritt %s bei" if accept else "lehnt %s ab") % g["name"]}


func leave(cr: Creature, gid: int, why: String = "") -> Dictionary:
	var g: Dictionary = groups.get(gid, {})
	if g.is_empty() or not (g["members"] as Dictionary).has(cr.id):
		return {"ok": false, "message": "kein Mitglied"}
	(g["members"] as Dictionary).erase(cr.id)
	_log("ausgetreten", gid, cr.id, 0, "#%d tritt aus%s" % [cr.id, (" (%s)" % why) if why != "" else ""])
	ctx.publish({"type": "group_left", "actor": cr.id, "target": 0, "position": cr.position, "consequences": {"group": gid, "why": why}, "visibility_m": 6.0})
	if (g["members"] as Dictionary).is_empty():
		g["status"] = "aufgelöst"
	return {"ok": true, "message": "verlässt %s" % g["name"]}


## Ausschlussversuch: Streit über Zugehörigkeit. Mitglieder, die ihn wahrnehmen (on_event), stimmen nach eigener Sicht.
func exclude_attempt(by: Creature, target_id: int, gid: int, reason: String) -> Dictionary:
	if not is_member(by.id, gid) or not (groups[gid]["members"] as Dictionary).has(target_id):
		return {"ok": false, "message": "beide müssen Mitglied sein"}
	var did := next_dispute
	next_dispute += 1
	disputes.append({"id": did, "group": gid, "target": target_id, "by": by.id, "t": snappedf(ctx.now(), 0.01), "reason": reason, "support": [by.id], "oppose": [target_id], "status": "offen"})
	_log("ausschlussversuch", gid, by.id, target_id, "#%d will #%d ausschließen (%s)" % [by.id, target_id, reason])
	ctx.publish({"type": "group_exclusion_attempt", "actor": by.id, "target": target_id, "position": by.position, "consequences": {"group": gid, "dispute": did, "reason": reason}, "visibility_m": 8.0})
	return {"ok": true, "dispute": did, "message": "Streit über die Zugehörigkeit von #%d" % target_id}


## Mitglied, das den Ausschlussversuch wahrnimmt: eigene Sicht (Vertrauen zum Ziel und zum Antragsteller, Ruf).
func vote(cr: Creature, did: int) -> String:
	for d in disputes:
		if int(d["id"]) != did or str(d["status"]) != "offen" or cr.id in d["support"] or cr.id in d["oppose"]:
			continue
		if not is_member(cr.id, int(d["group"])):
			return ""
		var t_target := cr.relations.trust(int(d["target"]))
		var t_by := cr.relations.trust(int(d["by"]))
		var rep := 0.0
		if ctx.society != null:
			rep = ctx.society.reputation.view(cr, int(d["target"]))
		var side := "support" if t_by - t_target - rep * 0.5 > 0.05 else "oppose"
		d[side].append(cr.id)
		return side
	return ""


func resolve(did: int) -> Dictionary:
	for d in disputes:
		if int(d["id"]) != did or str(d["status"]) != "offen":
			continue
		var g: Dictionary = groups[int(d["group"])]
		var s := (d["support"] as Array).size()
		var o := (d["oppose"] as Array).size()
		if s > o and s >= int(cfg.get("groups", {}).get("exclude_min", 2)):
			d["status"] = "ausgeschlossen"
			if (g["members"] as Dictionary).has(int(d["target"])):
				g["members"][int(d["target"])]["recognized"] = false
			(g["excluded"] as Array).append(int(d["target"]))
		else:
			d["status"] = "abgelehnt"
		_log("ausschluss_" + str(d["status"]), int(g["id"]), int(d["by"]), int(d["target"]), "Zustimmung %d, Widerspruch %d → %s" % [s, o, d["status"]])
		return {"ok": true, "status": d["status"], "support": s, "oppose": o}
	return {"ok": false}


## Abspaltung (§15): neue Gemeinschaft aus Wesen, die selbst zugestimmt haben; braucht Gespräch (vorher) und einen Ortswechsel
## um min_move_m (geprüft mit split_check) oder ausdrückliche organisatorische Trennung. Mitgeführt wird nur, was getragen wird.
func split(founder: Creature, followers: Array, from_gid: int, reason: String, start_pos: Vector3) -> Dictionary:
	var r := found(founder, groups.get(from_gid, {}).get("interests", []), "", "abspaltung", from_gid)
	var gid := int(r["group"])
	groups[gid]["split"] = {"from": from_gid, "reason": reason, "start": [start_pos.x, start_pos.y, start_pos.z], "moved": false, "t": snappedf(ctx.now(), 0.1)}
	leave(founder, from_gid, "Abspaltung")
	for fid in followers:
		var f: Creature = ctx.creatures.get(int(fid), null)
		if f == null:
			continue
		groups[gid]["members"][f.id] = GroupMembership.record(f.id, ctx.now(), "abspaltung", founder.id)
		leave(f, from_gid, "Abspaltung")
	_log("abspaltung", gid, founder.id, from_gid, "Abspaltung von %s (%s), %d Wesen" % [groups.get(from_gid, {}).get("name", "?"), reason, followers.size() + 1])
	ctx.publish({"type": "group_split", "actor": founder.id, "target": 0, "position": founder.position, "consequences": {"group": gid, "from": from_gid, "reason": reason, "n": followers.size() + 1}, "visibility_m": 10.0})
	return {"ok": true, "group": gid}


## Ortswechsel der Abspaltung prüfen: Mittelpunkt der Mitglieder mindestens min_move_m vom Ausgangspunkt.
func split_check(gid: int) -> bool:
	var g: Dictionary = groups.get(gid, {})
	if g.is_empty() or not g.has("split"):
		return false
	var c := Vector3.ZERO
	var n := 0
	for cid in g["members"]:
		var cr: Creature = ctx.creatures.get(int(cid), null)
		if cr != null and cr.alive:
			c += cr.position
			n += 1
	if n == 0:
		return false
	c /= float(n)
	var s: Array = g["split"]["start"]
	var moved := ctx.distance_xz(c, Vector3(s[0], s[1], s[2])) >= float(cfg.get("split", {}).get("min_move_m", 6.0))
	g["split"]["moved"] = bool(g["split"]["moved"]) or moved
	return bool(g["split"]["moved"])


func on_event(ev: Dictionary, perceivers: Array) -> void:
	if str(ev.get("type", "")) == "group_exclusion_attempt":
		var did := int(ev.get("consequences", {}).get("dispute", 0))
		for oid in perceivers:
			var cr: Creature = ctx.creatures.get(int(oid), null)
			if cr != null:
				vote(cr, did)


func audit() -> Array:
	var p: Array = []
	for gid in groups:
		var g: Dictionary = groups[gid]
		if str(g["status"]) == "aktiv" and (g["members"] as Dictionary).is_empty():
			p.append("Gemeinschaft %d ohne Mitglieder, aber aktiv" % int(gid))
	return p


func to_dict() -> Dictionary:
	var gs := {}
	for gid in SaveManager.sorted_keys(groups):
		var g: Dictionary = (groups[gid] as Dictionary).duplicate(true)
		var ms := {}
		for cid in SaveManager.sorted_keys(g["members"]):
			ms[str(cid)] = g["members"][cid]
		g["members"] = ms
		gs[str(gid)] = g
	var iv := {}
	for iid in SaveManager.sorted_keys(invites):
		iv[str(iid)] = invites[iid]
	return {"groups": gs, "invites": iv, "disputes": disputes.duplicate(true), "next": [next_group, next_invite, next_dispute], "history": history.duplicate(true)}


func from_dict(d: Dictionary) -> Array:
	groups.clear()
	invites.clear()
	var errs: Array = []
	for k in d.get("groups", {}):
		var g: Dictionary = (d["groups"][k] as Dictionary).duplicate(true)
		var ms := {}
		for ck in g.get("members", {}):
			var rec: Dictionary = g["members"][ck]
			rec["id"] = int(rec.get("id", int(ck)))
			if not ctx.creatures.has(int(ck)):
				errs.append("Gemeinschaft %s: Mitglied #%s fehlt (nicht übernommen)" % [str(k), str(ck)])
				continue
			ms[int(ck)] = rec
		g["members"] = ms
		g["id"] = int(g["id"])
		groups[int(k)] = g
	for k in d.get("invites", {}):
		invites[int(k)] = (d["invites"][k] as Dictionary).duplicate(true)
	disputes = (d.get("disputes", []) as Array).duplicate(true)
	var nx: Array = d.get("next", [1, 1, 1])
	next_group = int(nx[0])
	next_invite = int(nx[1])
	next_dispute = int(nx[2])
	history = (d.get("history", []) as Array).duplicate(true)
	return errs
