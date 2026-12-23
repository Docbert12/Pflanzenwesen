class_name IdealSystem
extends RefCounted
## Alpha 1.14 (Entscheidung D23 b, c des Nutzers; Prompt 10 §7, §10, §12): die eigene Linie einer Gemeinschaft – wer dazugehören soll.
## Zwei Richtungen, beide entstehen nur aus eigenen Haltungen (D22) und Erfahrungen, keine ist eingebaut besser:
##   „meinesgleichen“ – ein Wesen mit einem Körpermal (Kupfer, Stein, Hörner …) will nur noch Wesen mit diesem Mal;
##   „ursprung“       – ein unverändertes Wesen will keine Fremdteile und keine Tiermerkmale mehr.
## wish()    Was will dieses Wesen? Leer, solange es niemanden ablehnt.
## propose() Vorschlag an die Gemeinschaft (LeadershipSystem.propose, hörbar). Jedes Mitglied, das ihn hört, nimmt selbst Stellung:
##           zustimmen, widersprechen oder abwarten – nach Vertrauen, Einfluss des Vorschlagenden, eigener Haltung, Freunden unter den
##           Betroffenen und danach, ob es selbst betroffen wäre. Eine Linie gilt nur, solange genug Mitglieder sie tragen.
## Eine Linie ist nie ein Befehl und kein zwingender Verlauf: sie kann scheitern, Anhänger verlieren und aufgegeben werden.

const KIN := "meinesgleichen"
const ORIGIN := "ursprung"
const FOR := "zustimmen"
const AGAINST := "widersprechen"
const WAIT := "abwarten"

var ctx: LifeContext
var cfg: Dictionary = {}
var ideals: Dictionary = {}           # Linie-ID → {id, group, by, kind, marks, t, status, stances: {cid: {a, u, why}}, sacrificed: [cid], history}
var next_id: int = 1
var _hearing: bool = false            # während eines Vorschlags: erst alle anhören, dann zählen


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func ic() -> Dictionary:
	return cfg.get("ideal", {})


func active() -> bool:
	return not ideals.is_empty()


# ── Körpermale ────────────────────────────────────

func marks_of(cr: Creature) -> Array:
	return AppearanceSystem.marks(AppearanceSystem.look(cr, ctx))


static func shares(a: Array, b: Array) -> bool:
	for m in a:
		if m in b:
			return true
	return false


## Gehört cr nach dieser Linie dazu?
func fits(d: Dictionary, cr: Creature) -> bool:
	var m := marks_of(cr)
	return m.is_empty() if str(d["kind"]) == ORIGIN else shares(d["marks"], m)


static func mark_name(m: String, materials: MaterialRegistry) -> String:
	return "Hörner" if m == "hoerner" else AppearanceSystem.material_name(materials, m.trim_prefix("stoff:"))


func title(d: Dictionary) -> String:
	if str(d["kind"]) == ORIGIN:
		return "zurück zum Ursprung"
	return "nur Wesen mit " + " oder ".join((d["marks"] as Array).map(func(m): return mark_name(str(m), ctx.sim.materials)))


# ── Haltung zu anderen ─────────────────────────────

## Wie steht cr zu o? −1 … +1: Haltung zum Aussehen (D22) oder Erfahrung, was o ihm gezeigt hat, Einstellung zur Merkmalsgruppe.
func opinion(cr: Creature, o: Creature) -> float:
	var r: Dictionary = cr.relations.rel.get(o.id, {})
	var v := 0.0
	if r.has("regard"):
		v = float(r["regard"]["r"])
	else:
		v = 0.6 * clampf(AppearanceSystem.experience(cr, o.id, ctx.m("appearance")), -1.0, 1.0)
	v += float(ic().get("w_shown", 0.3)) * float(r.get("shown_me", 0.0))
	if ctx.society != null:
		v += float(ic().get("w_group", 0.4)) * ctx.society.reputation.attitude(cr, o)
	return clampf(v, -1.0, 1.0)


## Was will dieses Wesen? {} oder {kind, marks, strength, other, kin, why}.
func wish(cr: Creature) -> Dictionary:
	var own := marks_of(cr)
	var kin: Array = []
	var oth: Array = []
	for id in cr.relations.rel:
		var o: Creature = ctx.creatures.get(id, null)
		if o == null or not o.alive or o.id == cr.id:
			continue
		var om := marks_of(o)
		var same: bool = shares(own, om) if not own.is_empty() else om.is_empty()
		(kin if same else oth).append(opinion(cr, o))
	if oth.size() < int(ic().get("min_known", 1)):
		return {}
	var mo := _mean(oth)
	var mk := _mean(kin) if not kin.is_empty() else 0.0
	var pride := absf(AppearanceSystem.esteem(cr)) if not own.is_empty() else 0.0      # Bewunderung und Ablehnung machen das eigene Mal wichtig
	var s := clampf(float(ic().get("w_gap", 0.6)) * (mk - mo) + float(ic().get("w_pride", 0.3)) * pride, 0.0, 1.0)
	if mo > -float(ic().get("averse_from", 0.2)) or s < float(ic().get("strength_min", 0.3)):
		return {}
	return {"kind": ORIGIN if own.is_empty() else KIN, "marks": own, "strength": snappedf(s, 0.001), "other": snappedf(mo, 0.001), "kin": snappedf(mk, 0.001),
		"why": "Haltung zu den anderen %+.2f, zu seinesgleichen %+.2f, Selbstbild %+.2f" % [mo, mk, AppearanceSystem.esteem(cr)]}


static func _mean(a: Array) -> float:
	var s := 0.0
	for x in a:
		s += float(x)
	return s / maxf(1.0, float(a.size()))


# ── Vorschlag und Stellungnahme ─────────────────────

func of_group(gid: int) -> Dictionary:
	for k in SaveManager.sorted_keys(ideals):
		if int(ideals[k]["group"]) == gid and str(ideals[k]["status"]) in ["vorgeschlagen", "gilt"]:
			return ideals[k]
	return {}


## Linie, die für cr gilt oder vorgeschlagen ist (über seine Gemeinschaft), sonst {}.
func of_creature(cid: int) -> Dictionary:
	if ideals.is_empty() or ctx.society == null:
		return {}
	for gid in ctx.society.groups.groups_of(cid):
		var d := of_group(int(gid))
		if not d.is_empty():
			return d
	return {}


## Vorschlag einer Linie an die Gemeinschaft. Voraussetzungen: Mitglied, keine offene Linie, genug Mitglieder.
func propose(by: Creature, gid: int, w: Dictionary) -> Dictionary:
	if ctx.society == null or not ctx.society.groups.is_member(by.id, gid):
		return {"ok": false, "message": "nur Mitglieder schlagen eine Linie vor"}
	if w.is_empty():
		return {"ok": false, "message": "hat keinen Grund für eine Linie"}
	if not of_group(gid).is_empty():
		return {"ok": false, "message": "es gibt schon eine Linie"}
	if (ctx.society.groups.groups[gid]["members"] as Dictionary).size() < int(ic().get("min_members", 5)):
		return {"ok": false, "message": "die Gemeinschaft ist zu klein (mindestens %d)" % int(ic().get("min_members", 5))}
	var id := next_id
	next_id += 1
	ideals[id] = {"id": id, "group": gid, "by": by.id, "kind": str(w["kind"]), "marks": (w["marks"] as Array).duplicate(), "t": snappedf(ctx.now(), 0.1), "status": "vorgeschlagen",
		"stances": {by.id: {"a": FOR, "u": 1.0, "why": str(w.get("why", "eigener Wunsch"))}}, "sacrificed": [], "history": []}
	_log(id, "vorgeschlagen von #%d: %s (%s)" % [by.id, title(ideals[id]), str(w.get("why", ""))])
	ctx.log_event("line_proposed", [by.id], {"line": id, "group": gid, "kind": w["kind"], "marks": w["marks"]})
	_hearing = true
	ctx.society.leadership.propose(by, gid, "linie", {"line": id})          # hörbar; wer es hört, antwortet selbst (on_event)
	_hearing = false
	_judge(id)
	return {"ok": true, "line": id, "message": "schlägt vor: %s" % title(ideals[id])}


## Stellungnahme eines Mitglieds – jedes Mal aus dem eigenen Zustand.
func stance(cr: Creature, d: Dictionary) -> Dictionary:
	var by := int(d["by"])
	var gid := int(d["group"])
	var c := ic()
	var parts := {}
	parts["vertrauen"] = float(c.get("w_trust", 0.35)) * (2.0 * cr.relations.trust(by) - 1.0)
	parts["einfluss"] = float(c.get("w_influence", 0.35)) * (ctx.society.leadership.influence_of(by, gid) if ctx.society != null else 0.0)
	var vals: Array = []
	var friend := 0.0
	for id in cr.relations.rel:
		var o: Creature = ctx.creatures.get(id, null)
		if o == null or not o.alive or o.id == cr.id or fits(d, o):
			continue
		vals.append(opinion(cr, o))
		friend = maxf(friend, cr.relations.trust(id) if cr.relations.trust_evidence(id) > 0.5 else 0.0)
	parts["haltung"] = -float(c.get("w_averse", 0.6)) * _mean(vals)
	if friend > float(c.get("friend_from", 0.6)):
		parts["freund"] = -float(c.get("w_friend", 0.6)) * (friend - float(c.get("friend_from", 0.6))) / (1.0 - float(c.get("friend_from", 0.6)))
	if not fits(d, cr):
		parts["selbst_betroffen"] = -float(c.get("w_self", 1.0))
	parts["mitgefühl"] = -float(c.get("w_kindness", 0.25)) * (cr.personality.v("hilfsbereitschaft") - 0.35)
	var u := 0.0
	for k in parts:
		u += float(parts[k])
	var a := FOR if u >= float(c.get("support_from", 0.2)) else (AGAINST if u <= float(c.get("oppose_from", -0.1)) else WAIT)
	var best := ""
	for k in parts:
		if best == "" or absf(float(parts[k])) > absf(float(parts[best])):
			best = k
	return {"a": a, "u": snappedf(u, 0.001), "why": best}


## Mitglied nimmt (neu) Stellung. Rückgabe: seine Antwort.
func take_stance(cr: Creature, id: int) -> String:
	var d: Dictionary = ideals.get(id, {})
	if d.is_empty() or not str(d["status"]) in ["vorgeschlagen", "gilt"] or cr.id == int(d["by"]) or not cr.alive:
		return ""
	if not ctx.society.groups.is_member(cr.id, int(d["group"])):
		return ""
	var before: Dictionary = d["stances"].get(cr.id, {})
	var st := stance(cr, d)
	d["stances"][cr.id] = st
	if str(before.get("a", "")) != str(st["a"]):
		_log(id, "#%d: %s (%s, %.2f)" % [cr.id, str(st["a"]), str(st["why"]), float(st["u"])])
		ctx.society.leadership.note_answer(int(d["by"]), int(d["group"]), str(st["a"]))
	if not _hearing:
		_judge(id)
	return str(st["a"])


func supporters(d: Dictionary, a: String = FOR) -> Array:
	var out: Array = []
	for cid in SaveManager.sorted_keys(d["stances"]):
		var cr: Creature = ctx.creatures.get(int(cid), null)
		if cr != null and cr.alive and str(d["stances"][cid]["a"]) == a:
			out.append(int(cid))
	return out


## Gilt die Linie? Genug Anhänger und mehr als Widersprechende; sonst ist sie nur vorgeschlagen und scheitert nach trial_days.
func _judge(id: int) -> void:
	var d: Dictionary = ideals[id]
	var s := supporters(d).size()
	var o := supporters(d, AGAINST).size()
	var ok: bool = s >= int(ic().get("min_supporters", 3)) and s > o
	var day: float = ctx.day_night.day_length_s if ctx.day_night != null else 600.0
	var by: Creature = ctx.creatures.get(int(d["by"]), null)
	var was := str(d["status"])
	if by == null or not by.alive:
		d["status"] = "beendet"
	elif ok:
		d["status"] = "gilt"
	elif was == "gilt":
		d["status"] = "aufgegeben"
	elif ctx.now() - float(d["t"]) > float(ic().get("trial_days", 1.0)) * day:
		d["status"] = "gescheitert"
	if str(d["status"]) != was:
		_log(id, "%s → %s (%d dafür, %d dagegen)" % [was, str(d["status"]), s, o])
		ctx.log_event("line_" + {"gilt": "accepted", "aufgegeben": "dropped", "gescheitert": "failed", "beendet": "ended"}.get(str(d["status"]), "changed"), [int(d["by"])],
			{"line": id, "supporters": s, "opponents": o}, "warning" if str(d["status"]) == "gilt" else "info")


func _log(id: int, text: String) -> void:
	var h: Array = ideals[id]["history"]
	h.append({"t": snappedf(ctx.now(), 0.1), "text": text})
	while h.size() > 60:
		h.pop_front()


func on_event(ev: Dictionary, perceivers: Array) -> void:
	if ideals.is_empty():
		return
	match str(ev.get("type", "")):
		"group_proposal":
			if str(ev.get("consequences", {}).get("kind", "")) != "linie":
				return
			for k in ideals:
				var d: Dictionary = ideals[k]
				if int(d["by"]) == int(ev.get("actor", 0)) and str(d["status"]) == "vorgeschlagen":
					for oid in perceivers:
						var cr: Creature = ctx.creatures.get(int(oid), null)
						if cr != null:
							take_stance(cr, int(k))
		"creature_sacrificed", "sacrifice_escape":
			# wer es sieht, überdenkt seine Haltung zur Linie
			for oid in perceivers:
				var c2: Creature = ctx.creatures.get(int(oid), null)
				var d2 := of_creature(int(oid))
				if c2 != null and not d2.is_empty():
					take_stance(c2, int(d2["id"]))


## Alle paar Minuten: abgelaufene Vorschläge schließen, Mitglieder in Sicht der Führung überdenken ihre Haltung.
func review() -> void:
	for k in SaveManager.sorted_keys(ideals):
		var d: Dictionary = ideals[k]
		if not str(d["status"]) in ["vorgeschlagen", "gilt"]:
			continue
		for cid in SaveManager.sorted_keys(d["stances"]):
			var cr: Creature = ctx.creatures.get(int(cid), null)
			if cr != null and cr.alive and int(cid) != int(d["by"]):
				take_stance(cr, int(k))
		_judge(int(k))


func audit() -> Array:
	var out: Array = []
	for k in ideals:
		var d: Dictionary = ideals[k]
		if ctx.society != null and not ctx.society.groups.groups.has(int(d["group"])):
			out.append("Linie %d ohne Gemeinschaft %d" % [int(k), int(d["group"])])
	return out


func to_dict() -> Dictionary:
	var ds := {}
	for k in SaveManager.sorted_keys(ideals):
		var d: Dictionary = (ideals[k] as Dictionary).duplicate(true)
		var st := {}
		for cid in SaveManager.sorted_keys(d["stances"]):
			st[str(cid)] = d["stances"][cid]
		d["stances"] = st
		ds[str(k)] = d
	return {"lines": ds, "next": next_id}


func from_dict(d: Dictionary) -> Array:
	ideals.clear()
	for k in d.get("lines", {}):
		var e: Dictionary = (d["lines"][k] as Dictionary).duplicate(true)
		for f in ["id", "group", "by"]:
			e[f] = int(e[f])
		var st := {}
		for cid in e.get("stances", {}):
			st[int(cid)] = e["stances"][cid]
		e["stances"] = st
		e["sacrificed"] = (e.get("sacrificed", []) as Array).map(func(x): return int(x))
		ideals[int(k)] = e
	next_id = int(d.get("next", 1))
	return []
