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
## Entscheidung D23 (Macht, eigene Linie, Opferung – mögliche, nie zwingende Entwicklung):
##   propose_line   – die anerkannte Führung will eine Linie (IdealSystem.wish) → der Gemeinschaft vorschlagen (Budget)
##   feed_mineral   – Anhänger von „nur Wesen mit Kupfer“ sieht ein Stück davon → zum Lebensbaum tragen (er baut es in Nachwuchs ein)
##   demand_sacrifice – die Führung sieht jemanden, der nicht zur geltenden Linie passt und den sie ablehnt → Opferung fordern (Budget)
##   captor / evade / free_captive – beteiligt an einer offenen Opferung → nachlaufen und festhalten, fliehen, befreien
##   adopt_mark / shed_mark – ein Körpermal übernehmen (bewundert es an anderen, oder um zur geltenden Linie zu gehören) oder ein eingebautes
##                    Teil ablegen (um zum Ursprung zu gehören) – mit Werkzeug und Stück in Reichweite, Eingriff mit Risiko (D22 d)
##   leave_line     – von der geltenden Linie betroffen oder dagegen → mit anderen eine eigene Gemeinschaft gründen und wegziehen (Budget)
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
	# ── Opferung: Beteiligte (Flucht und Beistand auch bei Hunger) ──
	if soc.sacrifices.active():
		var sac: Dictionary = soc.sacrifices.open_case_of(cr.id)
		if not sac.is_empty() and str(sac["phase"]) != "gefordert":
			if int(sac["target"]) == cr.id:
				out.append({"id": "evade", "goal": "safety", "u": float(bc.get("evade_u", 1.4)), "parts": {"gefahr": float(bc.get("evade_u", 1.4))}, "case": int(sac["id"])})
			elif cr.id in sac["helpers"]:
				out.append({"id": "free_captive", "goal": "social", "u": float(bc.get("free_u", 1.1)), "parts": {"beistand": float(bc.get("free_u", 1.1))}, "case": int(sac["id"])})
			else:
				out.append({"id": "captor", "goal": "social", "u": float(bc.get("captor_u", 1.0)), "parts": {"linie": float(bc.get("captor_u", 1.0))}, "case": int(sac["id"])})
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
	_line_options(cr, ctx, free, soc, out)
	_adapt_options(cr, ctx, free, soc, out)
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


## D23 b–d: Linie vorschlagen, Metall zum Baum tragen, Opferung fordern, sich lösen.
static func _line_options(cr: Creature, ctx: LifeContext, free: float, soc, out: Array) -> void:
	if free < 0.3 or ctx.life_trees == null or not ctx.life_trees.enabled:
		return
	var bc := _bc(ctx)
	var ic: Dictionary = soc.cfg.get("ideal", {})
	for gid in soc.groups.groups_of(cr.id):
		if not soc.groups.is_member(cr.id, gid):
			continue
		var d: Dictionary = soc.ideals.of_group(gid)
		if d.is_empty():
			# nur die anerkannte Führung mit genug Einfluss bringt eine Linie ein; der Wunsch wird höchstens alle wish_s neu bedacht
			if int(soc.leadership.leader(gid)["id"]) != cr.id or soc.leadership.influence_of(cr.id, gid) < float(ic.get("min_influence", 0.3)) or not _budget_ok(cr, ctx, "line"):
				continue
			if (soc.groups.groups[gid]["members"] as Dictionary).size() < int(ic.get("min_members", 5)) or ctx.now() < float(cr.tech.get("wish_t", 0.0)):
				continue
			cr.tech["wish_t"] = snappedf(ctx.now() + float(ic.get("wish_s", 60.0)), 0.1)
			var w: Dictionary = soc.ideals.wish(cr)
			if not w.is_empty() and _members_in_sight(cr, soc, gid) >= 2:
				out.append({"id": "propose_line", "goal": "social", "u": 0.25 + float(bc.get("line_u", 0.4)) * float(w["strength"]) * cr.personality.v("beharrlichkeit"),
					"parts": {"linie": 0.25 + float(bc.get("line_u", 0.4)) * float(w["strength"]) * cr.personality.v("beharrlichkeit")}, "group": gid, "wish": w})
			continue
		if str(d["status"]) != "gilt":
			continue
		var mine := str(d["stances"].get(cr.id, {}).get("a", ""))
		if mine == IdealSystem.FOR:
			if str(d["kind"]) == IdealSystem.KIN and float(cr.caps.get("grasp", 0.0)) > 0.0 and cr.held_object_id == 0 and _budget_ok(cr, ctx, "mineral"):
				var pc := _mineral_piece(cr, ctx, d["marks"])
				if pc != null:
					out.append({"id": "feed_mineral", "goal": "social", "u": float(bc.get("mineral_u", 0.4)) * free, "parts": {"linie": float(bc.get("mineral_u", 0.4)) * free}, "piece": pc.id})
			elif cr.held_object_id != 0 and str(d["kind"]) == IdealSystem.KIN and _is_line_piece(ctx, cr.held_object_id, d["marks"]):
				out.append({"id": "feed_mineral", "goal": "social", "u": float(bc.get("mineral_u", 0.4)) + 0.2, "parts": {"linie": float(bc.get("mineral_u", 0.4)) + 0.2}, "piece": cr.held_object_id})
		if int(d["by"]) == cr.id and _budget_ok(cr, ctx, "sacrifice") and soc.sacrifices.open_case_of(cr.id).is_empty():
			var worst: Creature = null
			var wv := -float(ic.get("sacrifice_from", 0.25))
			for vc in cr.visible_creatures:
				var o: Creature = ctx.creatures.get(int(vc["id"]), null)
				if o == null or not o.alive or float(vc["d"]) > float(soc.cfg.get("sacrifice", {}).get("demand_range_m", 8.0)) or soc.ideals.fits(d, o):
					continue
				var v: float = soc.ideals.opinion(cr, o)
				if v < wv and soc.sacrifices.ring(o, d) >= int(soc.cfg.get("sacrifice", {}).get("min_captors", 2)):      # nur wenn Anhänger nah genug stehen
					wv = v
					worst = o
			if worst != null:
				var u: float = float(bc.get("sacrifice_u", 0.5)) * -wv + 0.2 * soc.leadership.influence_of(cr.id, gid)
				out.append({"id": "demand_sacrifice", "goal": "social", "u": u, "parts": {"linie": u}, "who": worst.id, "line": int(d["id"])})
		elif mine == IdealSystem.AGAINST and _budget_ok(cr, ctx, "leave") and (d["sacrificed"] as Array).size() + (0 if soc.ideals.fits(d, cr) else 1) > 0:
			var followers: Array = []
			for vc in cr.visible_creatures:
				var f: Creature = ctx.creatures.get(int(vc["id"]), null)
				if f != null and f.alive and soc.groups.is_member(f.id, gid) and str(d["stances"].get(f.id, {}).get("a", "")) == IdealSystem.AGAINST and f.relations.trust(cr.id) >= 0.5:
					followers.append(f.id)
			if not followers.is_empty():
				out.append({"id": "leave_line", "goal": "safety", "u": float(bc.get("leave_u", 0.6)), "parts": {"abspaltung": float(bc.get("leave_u", 0.6))}, "group": gid, "with": followers, "line": int(d["id"])})


## D22 d, D23: sich anpassen – das bewunderte Material einbauen, zur Linie gehören wollen oder ein Teil ablegen.
static func _adapt_options(cr: Creature, ctx: LifeContext, free: float, soc, out: Array) -> void:
	if free < 0.3 or float(cr.caps.get("grasp", 0.0)) <= 0.0 or not _budget_ok(cr, ctx, "adapt") or not AppearanceSystem.active(ctx):
		return
	var bc := _bc(ctx)
	var line: Dictionary = soc.ideals.of_creature(cr.id)
	var pressed: bool = not line.is_empty() and str(line["status"]) == "gilt" and not soc.ideals.fits(line, cr)
	var tool := str(soc.care.cc().get("procedures", {}).get("einbau", {}).get("tool", "schneiden"))
	if pressed and str(line["kind"]) == IdealSystem.ORIGIN:
		for slot in BodyInlay.cfg(ctx).get("slots", {}):
			if cr.plan.inlay_at(str(slot)) != "" and soc.care._tool_near(cr, tool):
				out.append({"id": "shed_mark", "goal": "safety", "u": float(bc.get("adapt_u", 0.7)), "parts": {"anpassen": float(bc.get("adapt_u", 0.7))}, "slot": str(slot)})
				return
		return
	var want: Array = []
	var u := 0.0
	if pressed:
		want = line["marks"]
		u = float(bc.get("adapt_u", 0.7))
	else:
		for vc in cr.visible_creatures:
			var g: Dictionary = cr.relations.rel.get(int(vc["id"]), {}).get("regard", {})
			if g.is_empty() or str(g["cat"]) != AppearanceSystem.ADMIRE:
				continue
			var o: Creature = ctx.creatures.get(int(vc["id"]), null)
			var v := float(bc.get("imitate_u", 0.35)) * float(g["r"]) * cr.personality.v("neugier") * free
			if o != null and v > u:
				want = soc.ideals.marks_of(o)
				u = v
	if want.is_empty() or IdealSystem.shares(want, soc.ideals.marks_of(cr)):
		return
	for m in want:
		if not str(m).begins_with("stoff:"):
			continue
		var pc := _inlay_piece(cr, ctx, str(m).trim_prefix("stoff:"))
		if not pc.is_empty() and soc.care._tool_near(cr, tool):
			out.append({"id": "adopt_mark", "goal": "safety" if pressed else "social", "u": u, "parts": {"anpassen" if pressed else "nachahmen": u}, "piece": int(pc["id"]), "slot": str(pc["slot"])})
			return


## Freies Stück des Materials in Reichweite und die erste Stelle, für die es schwer genug ist.
static func _inlay_piece(cr: Creature, ctx: LifeContext, mat: String) -> Dictionary:
	if not mat in BodyInlay.cfg(ctx).get("materials", []):
		return {}
	for id in SaveManager.sorted_keys(ctx.material_pieces):
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.material_id != mat or mp.assembly_id != 0 or mp.structure_id != 0 or (mp.carrier_id != 0 and mp.carrier_id != cr.id) or ctx.distance_xz(mp.position, cr.position) > 1.5:
			continue
		for slot in ["brust", "arm_l", "arm_r", "stirn"]:
			var pv := BodyInlay.preview(ctx, cr, slot, mat)
			if pv["ok"] and mp.mass_kg >= float(pv["kg"]):
				return {"id": mp.id, "slot": slot}
	return {}


static func _members_in_sight(cr: Creature, soc, gid: int) -> int:
	var n := 0
	for vc in cr.visible_creatures:
		if bool(vc.get("alive", true)) and soc.groups.is_member(int(vc["id"]), gid):
			n += 1
	return n


static func _is_line_piece(ctx: LifeContext, id: int, marks: Array) -> bool:
	var mp: MaterialPiece = ctx.material_pieces.get(id, null)
	return mp != null and mp.assembly_id == 0 and ("stoff:" + mp.material_id) in marks and TreeMinerals.accepts(mp.material_id, ctx.db.config("life_tree"))


## Nächstes freies Stück eines Materials der Linie in Sichtweite, das ein Wesen tragen kann.
static func _mineral_piece(cr: Creature, ctx: LifeContext, marks: Array) -> MaterialPiece:
	var best: MaterialPiece = null
	var bd := float(ctx.society.cfg.get("ideal", {}).get("mineral_range_m", 12.0))
	var lim := ToolUseSystem.carry_limit_two_kg(cr, ctx)
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.carrier_id != 0 or mp.structure_id != 0 or mp.storage_id != 0 or mp.container_id != 0 or mp.mass_kg > lim or not _is_line_piece(ctx, mp.id, marks):
			continue
		var d := ctx.distance_xz(mp.position, cr.position)
		if d < bd or (d == bd and best != null and mp.id < best.id):
			bd = d
			best = mp
	return best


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
		"propose_line":
			_spend(cr, ctx, "line")
			var r11 := ctx.executor.request(cr.id, "propose_line", 0, null, {"group": int(o["group"]), "wish": o["wish"]})
			return {"ok": (r11["result"] as ActionResult).ok, "state": "schlägt_linie_vor", "reason": "schlägt der Gemeinschaft eine Linie vor (%s)" % str(o["wish"]["why"])}
		"feed_mineral":
			return _feed_mineral(cr, ctx, int(o["piece"]))
		"demand_sacrifice":
			_spend(cr, ctx, "sacrifice")
			var r12 := ctx.executor.request(cr.id, "demand_sacrifice", int(o["who"]), null, {"line": int(o["line"])})
			return {"ok": (r12["result"] as ActionResult).ok, "state": "fordert_opferung", "reason": "fordert die Opferung von #%d" % int(o["who"])}
		"leave_line":
			_spend(cr, ctx, "leave")
			var sp: Dictionary = soc.groups.split(cr, o["with"], int(o["group"]), "gegen die Linie", cr.position)
			for fid in [cr.id] + (o["with"] as Array):
				(ctx.creatures[int(fid)] as Creature).tech["away_from"] = {"id": int(soc.ideals.ideals[int(o["line"])]["by"]), "until": snappedf(ctx.now() + float(bc.get("away_s", 300.0)), 0.1)}
			return {"ok": bool(sp["ok"]), "state": "zieht_weg", "reason": "gründet mit %d anderen eine eigene Gemeinschaft (gegen die Linie)" % (o["with"] as Array).size()}
		"adopt_mark":
			_spend(cr, ctx, "adapt")
			var r13 := ctx.executor.request(cr.id, "care_procedure", cr.id, null, {"kind": "einbau", "slot": str(o["slot"]), "piece": int(o["piece"])})
			return {"ok": (r13["result"] as ActionResult).ok, "state": "baut_sich_teil_ein", "reason": "baut sich Stück #%d ein (%s)" % [int(o["piece"]), ", ".join((o["parts"] as Dictionary).keys())]}
		"shed_mark":
			_spend(cr, ctx, "adapt")
			var r14 := ctx.executor.request(cr.id, "care_procedure", cr.id, null, {"kind": "ausbau", "slot": str(o["slot"])})
			return {"ok": (r14["result"] as ActionResult).ok, "state": "legt_teil_ab", "reason": "nimmt sich das Teil an der Stelle „%s“ heraus" % str(o["slot"])}
		"evade", "captor", "free_captive":
			return _sacrifice_step(cr, str(o["id"]), int(o["case"]), ctx)
	return {"ok": false, "state": "", "reason": "unbekannte Option"}


## Metall zum Baum tragen: hingehen, aufheben, zum Wurzelbeet, hineingeben (vorhandene Handlungen).
static func _feed_mineral(cr: Creature, ctx: LifeContext, pid: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(pid, null)
	if mp == null:
		return {"ok": false, "state": "", "reason": "Stück ist weg"}
	if cr.held_object_id != pid:
		if ctx.distance_xz(cr.position, mp.position) > 1.0:
			var r0 := ctx.executor.request(cr.id, "move_to", 0, mp.position, {"arrive_radius_m": 0.7})
			return {"ok": (r0["result"] as ActionResult).ok, "state": "holt_metall", "reason": "holt %s für den Lebensbaum" % AppearanceSystem.material_name(ctx.sim.materials, mp.material_id)}
		var r1 := ctx.executor.request(cr.id, "equip_tool", pid, null, {"carry": true})        # schwere Stücke mit beiden Händen
		if not (r1["result"] as ActionResult).ok:
			_spend(cr, ctx, "mineral")
		return {"ok": (r1["result"] as ActionResult).ok, "state": "holt_metall", "reason": "hebt Stück #%d auf" % pid if (r1["result"] as ActionResult).ok else (r1["result"] as ActionResult).message}
	var tree: LifeTree = ctx.life_trees.tree_near(cr.position, INF)
	if ctx.distance_xz(cr.position, tree.position) > float(ctx.db.config("life_tree").get("bed", {}).get("reach_m", 2.5)) + 0.5:
		var r2 := ctx.executor.request(cr.id, "move_to", 0, _tree_side(cr, tree, ctx), {"arrive_radius_m": 0.6})
		return {"ok": (r2["result"] as ActionResult).ok, "state": "bringt_metall", "reason": "bringt Stück #%d zum Lebensbaum" % pid}
	_spend(cr, ctx, "mineral")
	var r3 := ctx.executor.request(cr.id, "deposit_biological_part", pid)
	return {"ok": (r3["result"] as ActionResult).ok, "state": "gibt_metall", "reason": "gibt Stück #%d in den Lebensbaum" % pid if (r3["result"] as ActionResult).ok else (r3["result"] as ActionResult).message}


## Begehbarer Platz am Baum auf der Seite des Wesens.
static func _tree_side(cr: Creature, tree: LifeTree, ctx: LifeContext) -> Vector3:
	var d := cr.position - tree.position
	d.y = 0.0
	d = d.normalized() if d.length() > 0.01 else Vector3.RIGHT
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
		for r in [1.8, 2.1, 1.5]:
			var p: Vector3 = tree.position + d.rotated(Vector3.UP, float(turn)) * float(r)
			var col := ctx.nav.world_to_col(p)
			if ctx.nav.in_bounds(col) and ctx.nav.is_walkable(col):
				return Vector3(p.x, ctx.nav.ground_y(col), p.z)
	return tree.position


## Schritt eines Beteiligten an einer offenen Opferung (SacrificeSystem rechnet Kräfte und Ablauf, hier entsteht nur die Bewegung).
static func _sacrifice_step(cr: Creature, what: String, case_id: int, ctx: LifeContext) -> Dictionary:
	var sys: SacrificeSystem = ctx.society.sacrifices
	var c: Dictionary = sys.cases.get(case_id, {})
	var t: Creature = ctx.creatures.get(int(c.get("target", 0)), null)
	if c.is_empty() or t == null:
		return {"ok": false, "state": "", "reason": "vorbei"}
	var reach := float(sys.sc().get("hold_m", 1.2))
	if what == "evade":
		if not sys.holders(c).is_empty() and str(c["phase"]) in ["fuehren", "baum"]:
			var w := BasicBehavior.wait(cr, ctx, 1.5, "wehrt_sich", "wird festgehalten und wehrt sich")
			return {"ok": true, "state": w["state"], "reason": w["reason"]}
		var away := Vector3.ZERO
		for id in c["captors"]:
			var k: Creature = ctx.creatures.get(int(id), null)
			if k != null:
				var dv := cr.position - k.position
				dv.y = 0.0
				away += dv.normalized() / maxf(0.5, dv.length())
		away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
		for turn in [0.0, 0.5, -0.5, 1.1, -1.1, 1.8, -1.8]:
			var p := cr.position + away.rotated(Vector3.UP, turn) * float(_bc(ctx).get("evade_step_m", 6.0))
			var col := ctx.nav.world_to_col(p)
			if not ctx.nav.in_bounds(col) or not ctx.nav.is_walkable(col):
				continue
			var r := ctx.executor.request(cr.id, "move_to", 0, Vector3(p.x, cr.position.y, p.z), {"arrive_radius_m": 1.0})
			if (r["result"] as ActionResult).ok:
				return {"ok": true, "state": "flieht", "reason": "flieht vor der Opferung (gefordert von #%d)" % int(c["by"])}
		return {"ok": false, "state": "", "reason": "kein Fluchtweg"}
	# Festhaltende führen in der Phase „fuehren“ zum Baum; alle anderen bleiben beim Ziel
	if what == "captor" and str(c["phase"]) == "fuehren" and int(c.get("lead", 0)) == cr.id:
		var tree: LifeTree = ctx.life_trees.tree_by_id(int(c["tree"]))
		var r2 := ctx.executor.request(cr.id, "move_to", 0, _tree_side(cr, tree, ctx), {"arrive_radius_m": 0.6})
		return {"ok": (r2["result"] as ActionResult).ok, "state": "führt_zum_baum", "reason": "bringt #%d zum Lebensbaum" % t.id}
	if ctx.distance_xz(cr.position, t.position) > reach * 0.8:
		var r3 := ctx.executor.request(cr.id, "move_to", 0, t.position, {"arrive_radius_m": 0.7})
		return {"ok": (r3["result"] as ActionResult).ok, "state": "läuft_nach" if what == "captor" else "eilt_zu_hilfe", "reason": "%s #%d" % ["läuft nach:" if what == "captor" else "will befreien:", t.id]}
	var w2 := BasicBehavior.wait(cr, ctx, 1.5, "hält_fest" if what == "captor" else "befreit", "hält #%d fest" % t.id if what == "captor" else "zieht #%d weg" % t.id)
	return {"ok": true, "state": w2["state"], "reason": w2["reason"]}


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
