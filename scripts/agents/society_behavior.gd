class_name SocietyBehavior
extends RefCounted
## Alpha 1.14 (Prompt 10, Fürsorge): soziale Optionen im Entscheider der Wesen – kein zweiter Entscheider, kein Freischalter.
## Jede Option gründet auf Wahrnehmung, eigenem Zustand oder einem Vorgang, an dem das Wesen beteiligt ist:
##   answer_invite  – eine offene Einladung an mich → selbst bewerten (annehmen oder ablehnen)
##   conflict_step  – ich bin in einem offenen Konflikt → nächster Schritt, jedes Mal neu bewertet (Abstand step_cooldown_s)
##   escape         – ich werde festgehalten und der Weg nach draußen ist offen (ohne Wache) → hinausgehen
##   push_gate      – eingeschlossen hinter einem verriegelten Tor in Reichweite → dagegen drücken (Schnur kann reißen)
##   coerced        – ein Zwangsverhältnis betrifft mich → eigene Entscheidung (befolgen, verweigern, fliehen, Hilfe suchen)
##   care_wound     – ein sichtbares Wesen (oder ich selbst) hat eine ungereinigte Wunde und Wasser ist nah → auswaschen
##   found_group    – satt, gesellig, kein Mitglied, mindestens zwei vertraute Wesen in Sicht → Gemeinschaft gründen (Budget)
##   invite_group   – Mitglied, ein vertrautes Nichtmitglied in Hörweite → einladen (Budget)
## Budgets je Spieltag (behavior.budget_per_day) verhindern Dauerschleifen. Hunger geht vor (keine Option bei kritischem Hunger
## außer Flucht).

static func _bc(ctx: LifeContext) -> Dictionary:
	return ctx.society.cfg.get("behavior", {})


static func _budget_ok(cr: Creature, ctx: LifeContext, key: String) -> bool:
	var day := ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	var b: Dictionary = cr.tech.get("society_budget", {})
	return int(b.get("day", -1)) != day or int(b.get(key, 0)) < int(_bc(ctx).get("budget_per_day", {}).get(key, 2))


static func _spend(cr: Creature, ctx: LifeContext, key: String) -> void:
	var day := ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	var b: Dictionary = cr.tech.get("society_budget", {})
	if int(b.get("day", -1)) != day:
		b = {"day": day}
	b[key] = int(b.get(key, 0)) + 1
	cr.tech["society_budget"] = b


static func options(cr: Creature, ctx: LifeContext, free: float, hungry: bool, critical: bool) -> Array:
	var out: Array = []
	var soc = ctx.society
	if soc == null or not soc.behavior_enabled():
		return out
	var bc := _bc(ctx)
	var now := ctx.now()
	# ── Gefangenschaft: Flucht (auch bei Hunger – gerade dann) ──
	var case_id: int = soc.confinement.case_of(cr.id)
	if case_id != 0:
		var st: String = soc.confinement.state(case_id)
		var c: Dictionary = soc.confinement.cases[case_id]
		var g: Dictionary = soc.confinement.gates.get(int(c["gate"]), {})
		if st == "weg_offen":
			out.append({"id": "escape", "goal": "safety", "u": float(bc.get("escape_u", 0.8)), "parts": {"freiheit": float(bc.get("escape_u", 0.8))}, "case": case_id})
		elif st == "bewacht":
			var gd: Creature = ctx.creatures.get(int(c["guard"]), null)
			var ratio: float = soc.conflicts.power_ratio(cr, gd) if gd != null else 2.0
			if ratio > 1.0 or cr.personality.v("vorsicht") < 0.3:
				out.append({"id": "escape", "goal": "safety", "u": 0.5 * float(bc.get("escape_u", 0.8)), "parts": {"freiheit": 0.4, "wache": -0.1}, "case": case_id})
		elif st == "eingeschlossen" and not g.is_empty() and int(g["latch"]) != 0 and now >= float(cr.tech.get("push_next_t", 0.0)) and not critical:
			out.append({"id": "push_gate", "goal": "safety", "u": float(bc.get("push_u", 0.35)), "parts": {"freiheit": float(bc.get("push_u", 0.35))}, "gate": int(c["gate"])})
	if critical:
		return out
	# ── Zwang: eigene Entscheidung ──
	var rid: int = soc.coercion.of_target(cr.id)
	if rid != 0 and now >= float(cr.tech.get("coerce_next_t", 0.0)):
		out.append({"id": "coerced", "goal": "social", "u": float(bc.get("coerced_u", 0.45)), "parts": {"forderung": float(bc.get("coerced_u", 0.45))}, "coercion": rid})
	# ── Konflikt: nächster Schritt ──
	for k in SaveManager.sorted_keys(soc.conflicts.conflicts):
		var cf: Dictionary = soc.conflicts.conflicts[k]
		if str(cf["status"]) != "offen" or not (int(cf["a"]) == cr.id or int(cf["b"]) == cr.id):
			continue
		var steps: Array = cf["steps"]
		if not steps.is_empty() and int(steps.back()["by"]) == cr.id:
			continue          # erst die andere Seite
		if now < float(cr.tech.get("conflict_next_t", 0.0)):
			continue
		out.append({"id": "conflict_step", "goal": "social", "u": float(bc.get("conflict_u", 0.5)), "parts": {"konflikt": float(bc.get("conflict_u", 0.5))}, "conflict": int(k)})
		break
	# ── Einladung beantworten ──
	for iid in SaveManager.sorted_keys(soc.groups.invites):
		var inv: Dictionary = soc.groups.invites[iid]
		if int(inv["to"]) == cr.id and str(inv["status"]) == "offen":
			if now - float(inv["t"]) > float(soc.cfg.get("groups", {}).get("invite_valid_s", 600.0)):
				inv["status"] = "verfallen"
				continue
			out.append({"id": "answer_invite", "goal": "social", "u": 0.3, "parts": {"einladung": 0.3}, "invite": int(iid)})
			break
	if hungry:
		return out
	# ── Fürsorge: Wunde auswaschen (eigene oder eines sichtbaren Wesens) ──
	if float(cr.caps.get("grasp", 0.0)) > 0.0 and _budget_ok(cr, ctx, "care") and AbrasionSystem.water_near(ctx, cr.position, float(bc.get("care_water_m", 12.0))):
		var best := {}
		var bu := 0.0
		var cand: Array = [cr.id]
		for vc in cr.visible_creatures:
			cand.append(int(vc["id"]))
		for pid in cand:
			var ws: Dictionary = soc.care.wounds.get(int(pid), {})
			for part in SaveManager.sorted_keys(ws):
				if bool(ws[part]["clean"]):
					continue
				var trust: float = 1.0 if int(pid) == cr.id else cr.relations.trust(int(pid))
				var u := float(bc.get("care_u", 0.3)) * (1.0 if int(pid) == cr.id else cr.personality.v("hilfsbereitschaft") * (0.5 + trust))
				if u > bu:
					bu = u
					best = {"patient": int(pid), "part": str(part)}
		if not best.is_empty() and bu > 0.08:
			out.append({"id": "care_wound", "goal": "social", "u": bu, "parts": {"pflege": bu}, "patient": int(best["patient"]), "part": str(best["part"])})
	# ── Gemeinschaft gründen / einladen (nur Ökokreislauf; aus Vertrauen und Geselligkeit) ──
	if ctx.ecology != null and ctx.ecology.enabled() and free > 0.3:
		var mine: Array = soc.groups.groups_of(cr.id)
		var trusted: Array = []
		for vc in cr.visible_creatures:
			if bool(vc.get("alive", true)) and cr.relations.trust(int(vc["id"])) >= float(bc.get("trust_min", 0.6)):
				trusted.append(int(vc["id"]))
		if mine.is_empty() and trusted.size() >= 2 and cr.personality.v("geselligkeit") >= float(bc.get("found_sociability", 0.6)) and _budget_ok(cr, ctx, "found"):
			out.append({"id": "found_group", "goal": "social", "u": 0.2 * cr.personality.v("geselligkeit"), "parts": {"gemeinschaft": 0.2 * cr.personality.v("geselligkeit")}})
		elif not mine.is_empty() and _budget_ok(cr, ctx, "invite"):
			for oid in trusted:
				if not soc.groups.is_member(oid, int(mine[0])) and not _invited(soc, oid, int(mine[0])):
					out.append({"id": "invite_group", "goal": "social", "u": 0.15 * cr.personality.v("geselligkeit"), "parts": {"einladen": 0.15}, "who": oid, "group": int(mine[0])})
					break
	return out


static func _invited(soc, cid: int, gid: int) -> bool:
	for k in soc.groups.invites:
		var inv: Dictionary = soc.groups.invites[k]
		if int(inv["to"]) == cid and int(inv["group"]) == gid and str(inv["status"]) in ["offen", "abgelehnt"]:
			return true
	return false


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var soc = ctx.society
	var bc := _bc(ctx)
	match str(o["id"]):
		"escape":
			var c: Dictionary = soc.confinement.cases[int(o["case"])]
			var g: Dictionary = soc.confinement.gates[int(c["gate"])]
			var out := ConfinementSystem._v3(g["outside"])
			var r := ctx.executor.request(cr.id, "move_to", 0, out, {"arrive_radius_m": 0.6})
			return {"ok": (r["result"] as ActionResult).ok, "state": "flieht", "reason": "Weg nach draußen ist offen – geht hinaus"}
		"push_gate":
			cr.tech["push_next_t"] = ctx.now() + float(bc.get("push_cooldown_s", 60.0))
			var g2: Dictionary = soc.confinement.gates[int(o["gate"])]
			var gp: Vector3 = soc.confinement._gate_pos(g2)
			if ctx.distance_xz(cr.position, gp) > 1.4:
				var r0 := ctx.executor.request(cr.id, "move_to", 0, gp, {"arrive_radius_m": 1.0})
				return {"ok": (r0["result"] as ActionResult).ok, "state": "geht_zum_tor", "reason": "geht zum Tor"}
			var r1 := ctx.executor.request(cr.id, "push_gate", 0, null, {"gate": int(o["gate"])})
			return {"ok": (r1["result"] as ActionResult).ok, "state": "drückt_tor", "reason": "drückt gegen das verriegelte Tor"}
		"coerced":
			cr.tech["coerce_next_t"] = ctx.now() + float(bc.get("coerce_cooldown_s", 60.0))
			var rid := int(o["coercion"])
			var choice: String = soc.coercion.decide(cr, rid)
			var res: Dictionary = soc.coercion.apply(cr, rid, choice)
			return {"ok": bool(res.get("ok", false)), "state": "zwang_" + choice, "reason": "Forderung #%d: entscheidet „%s“" % [rid, choice]}
		"conflict_step":
			cr.tech["conflict_next_t"] = ctx.now() + float(bc.get("step_cooldown_s", 10.0))
			var cid := int(o["conflict"])
			var step: String = soc.conflicts.choose_step(cr, cid)
			if step == "":
				return {"ok": false, "state": "", "reason": "Konflikt beendet"}
			if step == "fliehen" or step == "abstand":
				var cf: Dictionary = soc.conflicts.conflicts[cid]
				var other: Creature = ctx.creatures.get(int(cf["b"]) if int(cf["a"]) == cr.id else int(cf["a"]), null)
				soc.conflicts.do_step(cr, cid, step)
				if other != null:
					var away := cr.position + (cr.position - other.position).normalized() * (6.0 if step == "fliehen" else 3.0)
					var r3 := ctx.executor.request(cr.id, "move_to", 0, away, {"arrive_radius_m": 1.0})
					return {"ok": (r3["result"] as ActionResult).ok, "state": "konflikt_" + step, "reason": "Konflikt #%d: %s" % [cid, step]}
				return {"ok": true, "state": "konflikt_" + step, "reason": "Konflikt #%d: %s" % [cid, step]}
			var r2 := ctx.executor.request(cr.id, "conflict_step", 0, null, {"conflict": cid, "step": step})
			return {"ok": (r2["result"] as ActionResult).ok, "state": "konflikt_" + step, "reason": "Konflikt #%d: %s" % [cid, step]}
		"answer_invite":
			var r4 := ctx.executor.request(cr.id, "answer_invite", 0, null, {"invite": int(o["invite"])})
			return {"ok": (r4["result"] as ActionResult).ok, "state": "antwortet", "reason": "beantwortet Einladung #%d" % int(o["invite"])}
		"care_wound":
			var p: Creature = ctx.creatures.get(int(o["patient"]), null)
			if p == null:
				return {"ok": false, "state": "", "reason": "Wesen weg"}
			if p.id != cr.id and ctx.distance_xz(cr.position, p.position) > 1.3:
				var r5 := ctx.executor.request(cr.id, "move_to", 0, p.position, {"arrive_radius_m": 1.0})
				return {"ok": (r5["result"] as ActionResult).ok, "state": "geht_zum_verletzten", "reason": "geht zu #%d (Wunde)" % p.id}
			if not AbrasionSystem.water_near(ctx, cr.position, 2.0):
				var wpos = _water_pos(cr, ctx, float(bc.get("care_water_m", 12.0)))
				if wpos == null or p.id != cr.id:
					_spend(cr, ctx, "care")
					return {"ok": false, "state": "", "reason": "kein Wasser am Ort des Verletzten"}
				var r6 := ctx.executor.request(cr.id, "move_to", 0, wpos, {"arrive_radius_m": 1.0})
				return {"ok": (r6["result"] as ActionResult).ok, "state": "geht_zum_wasser", "reason": "geht zum Wasser (eigene Wunde)"}
			_spend(cr, ctx, "care")
			var r7 := ctx.executor.request(cr.id, "clean_wound", p.id, null, {"part": str(o["part"])})
			return {"ok": (r7["result"] as ActionResult).ok, "state": "pflegt", "reason": "wäscht die Wunde von #%d aus (%s)" % [p.id, str(o["part"])]}
		"found_group":
			_spend(cr, ctx, "found")
			var r8 := ctx.executor.request(cr.id, "found_group", 0, null, {"interests": ["nahrung"]})
			return {"ok": (r8["result"] as ActionResult).ok, "state": "gründet", "reason": "gründet eine Gemeinschaft mit vertrauten Wesen in Sicht"}
		"invite_group":
			_spend(cr, ctx, "invite")
			var w: Creature = ctx.creatures.get(int(o["who"]), null)
			if w != null and ctx.distance_xz(cr.position, w.position) > 3.5:
				var r9 := ctx.executor.request(cr.id, "move_to", 0, w.position, {"arrive_radius_m": 2.5})
				return {"ok": (r9["result"] as ActionResult).ok, "state": "geht_zu", "reason": "geht zu #%d (einladen)" % int(o["who"])}
			var r10 := ctx.executor.request(cr.id, "invite_group", int(o["who"]), null, {"group": int(o["group"])})
			return {"ok": (r10["result"] as ActionResult).ok, "state": "lädt_ein", "reason": "lädt #%d ein" % int(o["who"])}
	return {"ok": false, "state": "", "reason": "unbekannte Option"}


## Nächste Wasserstelle im Umkreis (Spalten mit Wasser), sonst null.
static func _water_pos(cr: Creature, ctx: LifeContext, r: float):
	var c0 := ctx.nav.world_to_col(cr.position)
	var rc := int(ceil(r / ctx.nav.cell))
	var best = null
	var bd := INF
	for dz in range(-rc, rc + 1, 2):
		for dx in range(-rc, rc + 1, 2):
			var c := Vector2i(c0.x + dx, c0.y + dz)
			if not ctx.nav.in_bounds(c) or ctx.nav.water_depth(c) < 0.05:
				continue
			var p := ctx.nav.col_center(c)
			var d := ctx.distance_xz(p, cr.position)
			if d < bd and d <= r:
				bd = d
				best = p
	return best
