class_name SacrificeSystem
extends RefCounted
## Alpha 1.14 (Entscheidung D23 d des Nutzers; Prompt 7 §7 „lebende Wesen nur über einen gesonderten, ausdrücklichen Vorgang“;
## Prompt 10 §10 „Verfolgung darf eine mögliche Entwicklung sein, aber kein zwingendes Ergebnis“, §12, §13, §16): Opferung am Lebensbaum.
## Betrifft ausschließlich die fiktiven Pflanzenwesen des Spiels. Kein Knopf, kein Statusfeld – jeder Schritt ist wirklich ausgeführt:
##  gefordert   Die Führung fordert hörbar. Wer es hört, entscheidet selbst: mitmachen, fernbleiben oder dem Ziel beistehen.
##  ergreifen   Festhalten heißt: mit einer Greifhand in Reichweite sein. Das Ziel kommt nur dann nicht weg, wenn die Kraft der
##              Haltenden größer ist als seine eigene und die seiner Helfer (gleiche Kraft wie beim Drücken gegen ein Tor, §13).
##  fuehren     Der Stärkste zieht es zum Baum; die Last macht ihn langsamer, alle zahlen Arbeit.
##  baum        offer_s lang festhalten; dann nimmt der Baum es auf (LifeTreeModule.take_body: Biomasse gebucht, Metall bleibt liegen).
## Reicht die Kraft nicht mehr (jemand lässt los, Helfer kommen, Erschöpfung), reißt es sich los. Gezählt wird eine Opferung für ein
## offenes Gründungsprojekt nur über den vorhandenen, einen Zähler (TreeFounding.register) – nie doppelt.

const OPEN := ["gefordert", "ergreifen", "fuehren", "baum"]

var ctx: LifeContext
var cfg: Dictionary = {}
var cases: Dictionary = {}            # Fall-ID → {id, line, target, by, captors, helpers, refused, tree, phase, t, phase_t, held_s, history}
var next_id: int = 1
var _acc: float = 0.0


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func sc() -> Dictionary:
	return cfg.get("sacrifice", {})


func active() -> bool:
	return not cases.is_empty()


func open_case_of(cid: int) -> Dictionary:
	for k in SaveManager.sorted_keys(cases):
		var c: Dictionary = cases[k]
		if str(c["phase"]) in OPEN and (int(c["target"]) == cid or cid in c["captors"] or cid in c["helpers"]):
			return c
	return {}


func _creature(id: int) -> Creature:
	return ctx.creatures.get(id, null)


## Zug- und Haltekraft [N]: wie beim Drücken gegen ein Tor (ConfinementSystem.push_gate); wer erschöpft ist, hält kaum noch.
func force_n(cr: Creature) -> float:
	if cr == null or not cr.alive:
		return 0.0
	var weak := float(ctx.c("metabolism").get("weakness_energy_fraction", 0.15))
	return float(sc().get("force_frac", 0.5)) * cr.living_kg() * 9.81 * cr.health.vitality() * maxf(0.2, float(cr.caps.get("grasp", 0.0))) \
		* (0.5 if cr.metabolism.energy_fraction() < weak else 1.0)


func _sum(ids: Array) -> float:
	var s := 0.0
	for id in ids:
		s += force_n(_creature(int(id)))
	return s


func holders(c: Dictionary) -> Array:
	return _near(c["captors"], int(c["target"]), float(sc().get("hold_m", 1.2)), true)


func helpers_near(c: Dictionary) -> Array:
	return _near(c["helpers"], int(c["target"]), float(sc().get("help_m", 1.5)), false)


func _near(ids: Array, target: int, r: float, hand: bool) -> Array:
	var t := _creature(target)
	return ids.filter(func(id):
		var cr := _creature(int(id))
		return cr != null and cr.alive and t != null and ctx.distance_xz(cr.position, t.position) <= r and absf(cr.position.y - t.position.y) < 1.2 \
			and (not hand or float(cr.caps.get("grasp", 0.0)) > 0.0))


# ── Forderung ─────────────────────────────────────

## Die Führung fordert die Opferung eines Wesens, das nicht zur geltenden Linie passt. Sie sieht es, und die Linie muss gelten.
func demand(by: Creature, target_id: int, line_id: int) -> Dictionary:
	var t := _creature(target_id)
	var d: Dictionary = ctx.society.ideals.ideals.get(line_id, {}) if ctx.society != null else {}
	if t == null or not t.alive or t.id == by.id:
		return {"ok": false, "message": "kein lebendes Ziel"}
	if d.is_empty() or str(d["status"]) != "gilt":
		return {"ok": false, "message": "es gilt keine Linie der Gemeinschaft"}
	if ctx.society.ideals.fits(d, t):
		return {"ok": false, "message": "#%d gehört nach der Linie dazu" % t.id}
	if ctx.life_trees == null or not ctx.life_trees.enabled:
		return {"ok": false, "message": "kein Lebensbaum mit Wurzelbeet"}
	if not open_case_of(t.id).is_empty() or not open_case_of(by.id).is_empty():
		return {"ok": false, "message": "schon beteiligt"}
	if ctx.distance_xz(by.position, t.position) > float(sc().get("demand_range_m", 8.0)):
		return {"ok": false, "message": "zu weit weg"}
	var tree: LifeTree = ctx.life_trees.tree_near(t.position, INF)
	var id := next_id
	next_id += 1
	cases[id] = {"id": id, "line": line_id, "target": t.id, "by": by.id, "captors": [by.id], "helpers": [], "refused": [], "tree": tree.id, "phase": "gefordert",
		"t": snappedf(ctx.now(), 0.1), "phase_t": snappedf(ctx.now(), 0.1), "held_s": 0.0, "history": []}
	_log(id, "#%d fordert: #%d soll in den Baum (%s)" % [by.id, t.id, ctx.society.ideals.title(d)])
	ctx.log_event("sacrifice_demanded", [by.id, t.id], {"case": id, "line": line_id}, "warning")
	ctx.publish({"type": "sacrifice_demanded", "actor": by.id, "target": t.id, "position": by.position, "consequences": {"case": id, "line": line_id},
		"visibility_m": float(sc().get("hear_m", 10.0)), "audible": true}, "warning")
	_gather(id)
	return {"ok": true, "case": id, "message": "fordert die Opferung von #%d" % t.id}


## Wer die Forderung hört, entscheidet selbst (on_event). Danach: reicht die Kraft der Willigen? Sonst scheitert die Forderung.
func _gather(id: int) -> void:
	var c: Dictionary = cases[id]
	if str(c["phase"]) != "gefordert":
		return
	var fc := _sum(c["captors"])
	var ft := force_n(_creature(int(c["target"]))) + _sum(c["helpers"])
	var line: Dictionary = ctx.society.ideals.ideals.get(int(c["line"]), {})
	if (c["captors"] as Array).size() < int(sc().get("min_captors", 2)) or fc < float(sc().get("start_ratio", 1.2)) * ft:
		_end(id, "verweigert", "zu wenige machen mit (%d, Kraft %.0f gegen %.0f N)" % [(c["captors"] as Array).size(), fc, ft])
		if not line.is_empty():
			ctx.society.leadership.note_answer(int(c["by"]), int(line["group"]), "verweigern")
		return
	_phase(id, "ergreifen", "%d machen mit, %d stehen bei (Kraft %.0f gegen %.0f N)" % [(c["captors"] as Array).size(), (c["helpers"] as Array).size(), fc, ft])
	if not line.is_empty():
		ctx.society.leadership.note_answer(int(c["by"]), int(line["group"]), "zustimmen")
	for cid in c["captors"] + c["helpers"]:
		_rethink(int(cid))
	# Schrecksekunde: das Ziel begreift erst, was geschieht – wer vorsichtig ist, schneller
	var t := _creature(int(c["target"]))
	ctx.executor.cancel(t.id, "sacrifice", "Opferung gefordert")
	t.next_decision_t = snappedf(ctx.now() + float(sc().get("startle_s", 2.0)) * (1.3 - t.personality.v("vorsicht")), 0.001)


## Wie viele Anhänger stehen so nah beim Ziel, dass sie es greifen könnten, bevor es davonläuft?
func ring(target: Creature, line: Dictionary) -> int:
	var n := 0
	for cid in ctx.society.ideals.supporters(line):
		var cr := _creature(int(cid))
		if cr != null and cr.id != target.id and ctx.distance_xz(cr.position, target.position) <= float(sc().get("ring_m", 2.5)) and float(cr.caps.get("grasp", 0.0)) > 0.0:
			n += 1
	return n


## Eigene Entscheidung eines Zuhörers: "mitmachen", "beistehen" oder "fernbleiben".
func choose_side(cr: Creature, c: Dictionary) -> String:
	var t := _creature(int(c["target"]))
	var d: Dictionary = ctx.society.ideals.ideals.get(int(c["line"]), {})
	if t == null or d.is_empty():
		return "fernbleiben"
	var s := sc()
	var hunger := cr.metabolism.hunger()
	if hunger > float(s.get("max_hunger", 0.6)) or cr.health.vitality() < 0.5:
		return "fernbleiben"          # eigene Not zuerst
	var tr := cr.relations.trust(t.id) if cr.relations.trust_evidence(t.id) > 0.3 else 0.5
	var op: float = ctx.society.ideals.opinion(cr, t)
	var fit: bool = ctx.society.ideals.fits(d, cr)
	var help := float(s.get("w_help_trust", 1.2)) * (tr - 0.5) + float(s.get("w_help_opinion", 0.4)) * op + float(s.get("w_help_kind", 0.4)) * (cr.personality.v("hilfsbereitschaft") - 0.4) \
		- float(s.get("w_help_caution", 0.5)) * (cr.personality.v("vorsicht") - 0.5) + (float(s.get("solidarity", 0.35)) if not fit else 0.0)
	if help >= float(s.get("help_from", 0.35)):
		return "beistehen"
	var st: Dictionary = d["stances"].get(cr.id, {})
	if str(st.get("a", "")) != IdealSystem.FOR or not fit:
		return "fernbleiben"
	var gid := int(d["group"])
	var u: float = float(st.get("u", 0.0)) - 0.5 * op + float(s.get("w_join_influence", 0.3)) * ctx.society.leadership.influence_of(int(c["by"]), gid) \
		- float(s.get("w_join_kind", 0.5)) * cr.personality.v("hilfsbereitschaft") - 0.6 * maxf(0.0, tr - 0.6)
	return "mitmachen" if u >= float(s.get("join_from", 0.15)) else "fernbleiben"


func on_event(ev: Dictionary, perceivers: Array) -> void:
	match str(ev.get("type", "")):
		"sacrifice_demanded":
			var c: Dictionary = cases.get(int(ev.get("consequences", {}).get("case", 0)), {})
			if c.is_empty():
				return
			for oid in perceivers:
				var cr := _creature(int(oid))
				if cr == null or not cr.alive or cr.id == int(c["target"]) or cr.id == int(c["by"]) or not open_case_of(cr.id).is_empty():
					continue
				var side := choose_side(cr, c)
				if side == "mitmachen" and (c["captors"] as Array).size() < int(sc().get("max_captors", 5)):
					(c["captors"] as Array).append(cr.id)
				elif side == "beistehen":
					(c["helpers"] as Array).append(cr.id)
				else:
					(c["refused"] as Array).append(cr.id)
		"creature_sacrificed":
			# Zeugen: wer die Linie nicht trägt, verliert Vertrauen zu denen, die es getan haben
			var case: Dictionary = cases.get(int(ev.get("consequences", {}).get("case", 0)), {})
			for oid in perceivers:
				var w := _creature(int(oid))
				if w == null or not w.alive or case.is_empty() or w.id in case["captors"]:
					continue
				var line: Dictionary = ctx.society.ideals.ideals.get(int(case["line"]), {})
				if not line.is_empty() and str(line["stances"].get(w.id, {}).get("a", "")) == IdealSystem.FOR:
					continue
				for cid in case["captors"]:
					w.relations.trust_update(int(cid), false, 1.0 if int(cid) == int(case["by"]) else 0.5, ctx.mind_cfg)
					ctx.society.reputation.experience(w, int(cid), -1.0 if int(cid) == int(case["by"]) else -0.5)


# ── Ablauf ────────────────────────────────────────

func tick(dt: float) -> void:
	var step := false
	_acc += dt
	if _acc >= 1.0:
		_acc = 0.0
		step = true
	for k in SaveManager.sorted_keys(cases):
		var c: Dictionary = cases[k]
		if not str(c["phase"]) in OPEN:
			continue
		var id := int(k)
		var t := _creature(int(c["target"]))
		if t == null or not t.alive:
			_end(id, "beendet", "das Ziel lebt nicht mehr")
			continue
		if step:
			_let_go(id)
		var hold := holders(c)
		var help := helpers_near(c)
		var fc := _sum(hold)
		var ft := force_n(t) + _sum(help)
		var held := not hold.is_empty() and fc > ft
		var since := ctx.now() - float(c["phase_t"])
		match str(c["phase"]):
			"ergreifen":
				if held and fc >= float(sc().get("hold_ratio", 1.1)) * ft:
					_phase(id, "fuehren", "ergriffen von %d (Kraft %.0f gegen %.0f N)" % [hold.size(), fc, ft])
					ctx.publish({"type": "creature_seized", "actor": int(c["by"]), "target": t.id, "position": t.position, "consequences": {"case": id}, "visibility_m": 12.0, "audible": true}, "warning")
					t.relations.trust_update(int(c["by"]), false, 1.0, ctx.mind_cfg)
					_rethink(t.id)
					for cid in c["captors"]:
						_rethink(int(cid))
				elif since > float(sc().get("chase_s", 60.0)):
					_end(id, "entkommen", "nicht eingeholt")
				elif step:
					_follow(c, t)
			"fuehren", "baum":
				if not held:
					_end(id, "losgerissen", "Kraft %.0f gegen %.0f N" % [fc, ft])
					ctx.publish({"type": "sacrifice_escape", "actor": t.id, "target": int(c["by"]), "position": t.position, "consequences": {"case": id}, "visibility_m": 12.0}, "warning")
					continue
				var lead := _strongest(hold)
				lead.drag_kg = t.mass_kg / maxf(1.0, float(hold.size()))
				for cid in c["captors"]:
					if int(cid) != lead.id and _creature(int(cid)) != null:
						_creature(int(cid)).drag_kg = 0.0
				c["lead"] = lead.id
				if step:
					for cid in hold + [t.id] + help:
						_work(_creature(int(cid)), 1.0)
				_pull(t, lead, dt)
				var tree: LifeTree = ctx.life_trees.tree_by_id(int(c["tree"]))
				if tree == null:
					_end(id, "beendet", "kein Baum mehr")
				elif str(c["phase"]) == "fuehren":
					if ctx.distance_xz(t.position, tree.position) <= float(ctx.db.config("life_tree").get("bed", {}).get("reach_m", 2.5)) + float(sc().get("pull_m", 0.7)) + 0.5:      # der Führende steht am Beet, das Ziel dicht hinter ihm
						_phase(id, "baum", "am Lebensbaum")
						for cid in c["captors"]:
							_rethink(int(cid))
					elif since > float(sc().get("lead_s", 300.0)):
						_end(id, "aufgegeben", "nicht bis zum Baum gekommen")
				else:
					c["held_s"] = float(c["held_s"]) + dt
					if float(c["held_s"]) >= float(sc().get("offer_s", 20.0)):
						_offer(id, t, tree, hold)


## Wer selbst in Not gerät oder seine Haltung geändert hat, lässt los.
func _let_go(id: int) -> void:
	var c: Dictionary = cases[id]
	var line: Dictionary = ctx.society.ideals.ideals.get(int(c["line"]), {})
	for cid in (c["captors"] as Array).duplicate():
		var cr := _creature(int(cid))
		var why := ""
		if cr == null or not cr.alive:
			why = "lebt nicht mehr"
		elif cr.metabolism.hunger() > float(sc().get("quit_hunger", 0.8)):
			why = "Hunger"
		elif cr.health.vitality() < 0.5:
			why = "verletzt"
		elif int(cid) != int(c["by"]) and not line.is_empty() and str(line["stances"].get(int(cid), {}).get("a", "")) == IdealSystem.AGAINST:
			why = "trägt die Linie nicht mehr"
		if why != "":
			(c["captors"] as Array).erase(cid)
			if cr != null:
				cr.drag_kg = 0.0
			_log(id, "#%d lässt los (%s)" % [int(cid), why])


## Verfolger laufen dem Ziel nach: hat es sich entfernt, wird der Weg neu gesucht.
func _follow(c: Dictionary, t: Creature) -> void:
	for cid in c["captors"] + c["helpers"]:
		var cr := _creature(int(cid))
		if cr == null or not cr.moving or cr.path_target == null:
			continue
		if ctx.distance_xz(cr.path_target, t.position) > 1.0 and ctx.distance_xz(cr.position, t.position) > float(sc().get("hold_m", 1.2)):
			_rethink(cr.id)


func _rethink(cid: int) -> void:
	var cr := _creature(cid)
	if cr == null or not cr.alive:
		return
	ctx.executor.cancel(cid, "sacrifice", "Opferung: neue Lage")
	cr.next_decision_t = minf(cr.next_decision_t, ctx.now())


func _strongest(ids: Array) -> Creature:
	var best: Creature = null
	for id in ids:
		var cr := _creature(int(id))
		if best == null or force_n(cr) > force_n(best):
			best = cr
	return best


## Das Ziel wird hinter dem Stärksten hergezogen: höchstens pull_m Abstand, nur über begehbaren Boden.
func _pull(t: Creature, lead: Creature, dt: float) -> void:
	var gap := float(sc().get("pull_m", 0.7))
	var d := Vector3(lead.position.x - t.position.x, 0.0, lead.position.z - t.position.z)
	if d.length() <= gap:
		return
	var v := maxf(0.4, lead.speed_m_s(ctx)) * 1.3 * dt
	var p := t.position + d.normalized() * minf(d.length() - gap, v)
	var col := ctx.nav.world_to_col(p)
	var cur := ctx.nav.world_to_col(t.position)
	if col != cur and (not ctx.nav.is_walkable(col) or not ctx.nav.can_step(cur, col)):
		return
	t.position = Vector3(p.x, lerpf(t.position.y, ctx.nav.ground_y(col), minf(1.0, 10.0 * dt)), p.z)
	t.heading = atan2(d.x, d.z)


func _work(cr: Creature, s: float) -> void:
	if cr == null:
		return
	var w := float(sc().get("work_w", 60.0)) * s
	cr.metabolism.energy_j = maxf(0.0, cr.metabolism.energy_j - w)
	cr.metabolism.totals["work_energy_j"] = float(cr.metabolism.totals.get("work_energy_j", 0.0)) + w


## Der Baum nimmt das festgehaltene Wesen auf; ein offenes Gründungsprojekt dieses Baums zählt es genau einmal.
func _offer(id: int, t: Creature, tree: LifeTree, hold: Array) -> void:
	var c: Dictionary = cases[id]
	var line: Dictionary = ctx.society.ideals.ideals.get(int(c["line"]), {})
	var r: Dictionary = ctx.life_trees.take_body(tree, t, "geopfert am %s (gefordert von #%d)" % [tree.label, int(c["by"])])
	if not line.is_empty():
		(line["sacrificed"] as Array).append(t.id)
	c["founding"] = int(r.get("project", 0))
	_end(id, "geopfert", "%s%s" % [str(r["message"]), " – zählt für Gründungsprojekt #%d" % int(r["project"]) if int(r.get("project", 0)) != 0 else ""])
	ctx.publish({"type": "creature_sacrificed", "actor": int(c["by"]), "target": t.id, "position": tree.position, "consequences": {"case": id, "captors": hold.size()},
		"visibility_m": 12.0}, "warning")
	ctx.log_event("creature_sacrificed", [t.id, int(c["by"])], {"case": id, "line": int(c["line"]), "captors": hold.duplicate(), "kg": r.get("kg", 0.0)}, "warning")


func _phase(id: int, p: String, why: String) -> void:
	cases[id]["phase"] = p
	cases[id]["phase_t"] = snappedf(ctx.now(), 0.1)
	_log(id, "%s: %s" % [p, why])


func _end(id: int, how: String, why: String) -> void:
	var c: Dictionary = cases[id]
	c["phase"] = how
	c["phase_t"] = snappedf(ctx.now(), 0.1)
	_log(id, "%s: %s" % [how, why])
	for cid in c["captors"] + c["helpers"] + [c["target"]]:
		var cr := _creature(int(cid))
		if cr != null:
			cr.drag_kg = 0.0
			_rethink(int(cid))
	ctx.log_event("sacrifice_" + {"verweigert": "refused", "entkommen": "evaded", "losgerissen": "escaped", "aufgegeben": "given_up", "geopfert": "done"}.get(how, "ended"),
		[int(c["by"]), int(c["target"])], {"case": id, "why": why}, "warning")
	while cases.size() > int(sc().get("keep_cases", 40)):          # nur abgeschlossene Fälle werden vergessen (Zähler stehen in der Linie)
		var old := -1
		for k in SaveManager.sorted_keys(cases):
			if not str(cases[k]["phase"]) in OPEN:
				old = int(k)
				break
		if old < 0:
			break
		cases.erase(old)


func _log(id: int, text: String) -> void:
	var h: Array = cases[id]["history"]
	h.append({"t": snappedf(ctx.now(), 0.1), "text": text})
	while h.size() > 40:
		h.pop_front()


func audit() -> Array:
	var out: Array = []
	var seen := {}
	for k in cases:
		var c: Dictionary = cases[k]
		if not str(c["phase"]) in OPEN:
			continue
		for cid in [c["target"]] + c["captors"] + c["helpers"]:
			if seen.has(cid):
				out.append("Wesen #%d in zwei offenen Opferungen" % int(cid))
			seen[cid] = true
	return out


func to_dict() -> Dictionary:
	var cs := {}
	for k in SaveManager.sorted_keys(cases):
		cs[str(k)] = (cases[k] as Dictionary).duplicate(true)
	return {"cases": cs, "next": next_id}


func from_dict(d: Dictionary) -> Array:
	cases.clear()
	for k in d.get("cases", {}):
		var c: Dictionary = (d["cases"][k] as Dictionary).duplicate(true)
		for f in ["id", "line", "target", "by", "tree", "lead", "founding"]:
			if c.has(f):
				c[f] = int(c[f])
		for f in ["captors", "helpers", "refused"]:
			c[f] = (c.get(f, []) as Array).map(func(x): return int(x))
		cases[int(k)] = c
	next_id = int(d.get("next", 1))
	return []
