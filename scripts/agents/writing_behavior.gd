class_name WritingBehavior
extends RefCounted
## Alpha 1.16 (Prompt 11): Lesen, Schreiben, Lehren, Kerben und Papier im Entscheider der Wesen – Optionen, kein zweiter Entscheider,
## kein Freischalter. Jede Option gründet auf dem, was das Wesen kennt (gesehene Gegenstände, eigenes Wissen) und hält:
##   read_doc     – ein beschriebenes Ding in der Nähe, das es noch nicht gelesen hat (oder dessen Zeichen es inzwischen besser kennt)
##   write_doc    – eigenes Wissen festhalten (writing_system.topics), wenn ein Träger und ein Werkzeug da sind
##   teach_signs  – einem Wesen in der Nähe Zeichen erklären (welche es schon kann, weiß der Lehrer nur aus Rückmeldungen)
##   notch_day    – einmal je Tag eine Kerbe ins Kerbholz
##   order_docs   – Aufzeichnungen an einem Lagerplatz ordnen
##   copy_doc     – eine fremde Aufzeichnung abschreiben, die man versteht und die wertvoll ist
##   ink, soak, pulp, sheet, press – die Schritte zu Tinte und Papier, wenn die Stoffe da sind
## Begrenztes Budget je Spieltag, damit Versorgung und Überleben weiterlaufen.

const IDS := ["read_doc", "write_doc", "teach_signs", "notch_day", "order_docs", "copy_doc", "make_ink", "soak_paper", "beat_paper", "sheet_paper", "press_paper"]


static func dcfg(ctx: LifeContext) -> Dictionary:
	return ctx.writing.cfg.get("decision", {}) if ctx.writing != null else {}


static func _day(ctx: LifeContext) -> int:
	return ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0


static func _budget_ok(cr: Creature, ctx: LifeContext, key: String) -> bool:
	var b: Dictionary = cr.tech.get("writing_budget", {})
	return int(b.get("day", -1)) != _day(ctx) or int(b.get(key, 0)) < int(dcfg(ctx).get("budget_per_day", 2))


static func _spend(cr: Creature, ctx: LifeContext, key: String) -> void:
	var b: Dictionary = cr.tech.get("writing_budget", {})
	if int(b.get("day", -1)) != _day(ctx):
		b = {"day": _day(ctx)}
	b[key] = int(b.get(key, 0)) + 1
	cr.tech["writing_budget"] = b


## Trägt das Wesen eine Aufzeichnung dieser Art schon gelesen mit sich? Neu lesen lohnt, wenn es inzwischen mehr Zeichen kennt.
static func _worth_reading(cr: Creature, ctx: LifeContext, doc: Dictionary) -> bool:
	if (doc["sections"] as Array).is_empty() or int(doc["author"]) == cr.id:
		return false
	for r in cr.tech.get("records", []):
		if int(r["doc"]) == int(doc["id"]):
			if int(r["known"]) >= int(r["total"]):
				return false
			var u: Dictionary = ctx.writing.understand(cr, doc, (doc["sections"] as Array)[mini(int(r["section"]), (doc["sections"] as Array).size() - 1)])
			return int(u["known"]) > int(r["known"])
	return true


static func _known_docs(cr: Creature, ctx: LifeContext, r: float) -> Array:
	var out: Array = []
	for d in ctx.writing.docs.open_docs():
		for ca in d["carriers"]:
			var pid := int(ca["piece"])
			if pid == 0:
				continue
			var top := ConstructionSystem.top_id(ctx, pid)
			if not (cr.tech["objects"].has(top) or cr.tech["objects"].has(pid) or cr.held_object_id == top):
				continue
			var by := ConstructionSystem.carrier_of(ctx, top)
			if by != 0 and by != cr.id:
				continue
			var p = ctx.position_of(top)
			if p != null and ctx.distance_xz(cr.position, p) <= r:
				out.append({"doc": d, "object": top, "pos": p, "d": ctx.distance_xz(cr.position, p)})
			break
	return out


## Werkzeug zum Schreiben auf diesem Träger: das gehaltene, sonst ein bekanntes freies in der Nähe (0 = keins).
static func _tool_for(cr: Creature, ctx: LifeContext, sf: Dictionary, near: Array) -> int:
	if ctx.writing.tool_ok(cr, str(sf["method"]), sf["piece"])["ok"]:
		return cr.held_object_id if cr.held_object_id != 0 else -1
	for p in near:
		var mp := p as MaterialPiece
		if mp == sf["piece"] or mp.mass_kg > 1.0:
			continue
		match str(sf["method"]):
			"wachs", "tinte":
				if mp.shape == "rod" and minf(mp.dims_m.y, mp.dims_m.z) <= float(ctx.writing.cfg.get("pen_max_d_m", 0.02)):
					return mp.id
			"ritzen", "gravieren":
				if AbrasionSystem.engrave_sharpness(mp, ctx) > 0.1 and AbrasionSystem.hardness(mp) > AbrasionSystem.hardness(sf["piece"]) * 1.05:
					return mp.id
	return 0


static func _blank(cr: Creature, ctx: LifeContext, near: Array, need: int) -> Dictionary:
	for p in near:
		var mp := p as MaterialPiece
		if mp.mass_kg > 6.0 or mp.lithic.has("ruler"):
			continue
		var d: Dictionary = ctx.writing.docs.doc_on(mp.id)
		if not d.is_empty() and (int(d["author"]) != cr.id or ctx.writing.docs.free_places(d, 0) < need):
			continue
		var sf: Dictionary = ctx.writing.surface(mp.id)
		if not sf["ok"] or int(sf["cap"]) < need:
			continue
		if str(sf["method"]) == "tinte" and ctx.writing.ink_near(cr) == null:
			continue
		var t := _tool_for(cr, ctx, sf, near)
		if t != 0:
			return {"piece": mp.id, "tool": t}
	return {}


static func options(cr: Creature, ctx: LifeContext, free: float, hungry: bool) -> Array:
	var out: Array = []
	if hungry or ctx.writing == null or free <= 0.0:
		return out
	var w: WritingSystem = ctx.writing
	var dc := dcfg(ctx)
	var r := float(dc.get("radius_m", 10.0))
	var pers := cr.personality
	var bright := w.light_at(cr.position) >= float(w.cfg.get("read", {}).get("min_light", 0.12))
	# Lesen – auch unbekannte Zeichen sieht ein neugieriges Wesen einmal an
	if bright and not w.docs.docs.is_empty() and _budget_ok(cr, ctx, "read"):
		for k in _known_docs(cr, ctx, r):
			if not _worth_reading(cr, ctx, k["doc"]):
				continue
			var kn := LiteracySystem.known_signs(ctx, cr, int(k["doc"]["sys"])).size()
			var u := float(dc.get("read_weight", 0.32)) * free * (0.3 + 0.7 * pers.v("neugier")) * (1.0 if kn > 0 else 0.35)
			out.append({"id": "read_doc", "goal": "learn", "u": u, "parts": {"lesen": u}, "object": int(k["object"])})
			break
	# Schreiben – nur wer etwas zu sagen hat und schon Erfahrung hat
	var near := MetalBehavior.near_pieces(cr, ctx, r)
	if bright and _budget_ok(cr, ctx, "write"):
		var exp_n := int(cr.tech["stats"].get("successes", 0)) + (cr.tech.get("records", []) as Array).size()
		if exp_n >= int(dc.get("min_experience", 3)) or LiteracySystem.main_system(ctx, cr) != 0:
			var tp := w.topics(cr)
			if not tp.is_empty():
				var enc := DocumentContent.encode(tp[0]["statement"], [1])
				var bl := _blank(cr, ctx, near, (enc["meanings"] as Array).size())
				if not bl.is_empty():
					var u2 := float(dc.get("write_weight", 0.22)) * free * float(tp[0]["w"]) * (0.4 + 0.6 * pers.v("beharrlichkeit"))
					out.append({"id": "write_doc", "goal": "work", "u": u2, "parts": {"festhalten": u2}, "piece": int(bl["piece"]), "tool": int(bl["tool"]), "statement": tp[0]["statement"], "ref": tp[0]["ref"]})
	# Zeichen lehren
	var sys := LiteracySystem.main_system(ctx, cr)
	if sys != 0 and _budget_ok(cr, ctx, "teach"):
		for v in cr.visible_creatures:
			if not v["alive"] or float(v["d"]) > float(ctx.m("communication").get("talk_range_m", 4.0)):
				continue
			var les: Dictionary = (cr.tech.get("sign_lessons", {}) as Dictionary).get(str(int(v["id"])), {})
			if not les.is_empty() and (ctx.now() - float(les["t"]) < 300.0 or int(les["asked"]) >= 10 and float(les["right"]) / float(les["asked"]) > 0.9):
				continue
			var sg := _lesson(cr, ctx, sys, int(v["id"]))
			if sg.is_empty():
				continue
			var u3 := float(dc.get("teach_weight", 0.22)) * free * (0.4 + pers.v("hilfsbereitschaft")) * (0.5 + 0.5 * cr.relations.trust(int(v["id"])))
			out.append({"id": "teach_signs", "goal": "teach", "u": u3, "parts": {"zeichen_lehren": u3}, "target": int(v["id"]), "sys": sys, "signs": sg})
			break
	# Tageskerbe
	if bright and ctx.climate != null and ctx.climate.enabled and int((cr.tech.get("day_count", {}) as Dictionary).get("last_day", -1)) != _day(ctx):
		var st := _day_stick(cr, ctx, near)
		if st != 0 and w.tool_ok(cr, "ritzen", ctx.material_pieces[st])["ok"]:
			var started: bool = cr.tech.has("day_count")
			var u4 := float(dc.get("tally_weight", 0.12)) * free * (2.0 if started else 0.5 * pers.v("beharrlichkeit"))
			out.append({"id": "notch_day", "goal": "work", "u": u4, "parts": {"kerben": u4}, "piece": st})
	# Ordnen
	if not w.docs.docs.is_empty() and _budget_ok(cr, ctx, "order"):
		for sid in SaveManager.sorted_keys(ctx.storages):
			var sp: StoragePlace = ctx.storages[sid]
			if ctx.distance_xz(cr.position, sp.position) > r or not (cr.tech["objects"].has(int(sid)) or sp.created_by == cr.id):
				continue
			var ds := w.collections.docs_at(int(sid))
			var known: Dictionary = (cr.tech.get("collections", {}) as Dictionary)
			var c := w.collections.at_storage(int(sid))
			if ds.size() < int(w.cfg.get("collection", {}).get("min_docs", 2)):
				continue
			if not c.is_empty() and known.has(str(int(c["id"]))) and (known[str(int(c["id"]))]["docs"] as Dictionary).size() == ds.size():
				continue
			var u5 := float(dc.get("organize_weight", 0.12)) * free * (0.5 + pers.v("beharrlichkeit"))
			out.append({"id": "order_docs", "goal": "work", "u": u5, "parts": {"ordnen": u5}, "storage": int(sid)})
			break
	_paper_options(cr, ctx, free, near, out)
	return out


## Zeichen für eine Unterrichtseinheit: die häufigsten, die der Lehrer versteht – zuerst solche, die er diesem Wesen noch nicht gezeigt hat.
static func _lesson(cr: Creature, ctx: LifeContext, sys: int, lid: int) -> Array:
	var shown: Dictionary = (cr.tech.get("signs_shown", {}) as Dictionary).get(str(lid), {})
	var list: Array = []
	for sid in LiteracySystem.known_signs(ctx, cr, sys):
		var uses := int(ctx.writing.symbols.sign_of(sys, int(sid)).get("uses", 0))
		list.append([int(shown.get(str(int(sid)), 0)), -uses, int(sid)])
	list.sort()
	return list.slice(0, int(ctx.writing.cfg.get("literacy", {}).get("signs_per_lesson", 5))).map(func(e): return int(e[2]))


static func _day_stick(cr: Creature, ctx: LifeContext, near: Array) -> int:
	for p in near:
		var mp := p as MaterialPiece
		if mp.shape != "rod" or not mp.material_id in ["wood", "bone", "antler"] or mp.id == cr.held_object_id:
			continue
		var d: Dictionary = ctx.writing.docs.doc_on(mp.id)
		if d.is_empty():
			if not cr.tech.has("day_count") and mp.dims_m.x >= 0.25 and mp.dims_m.x <= 1.2:
				return mp.id
		elif int(d["author"]) == cr.id and str(d["kind"]) == "kerbholz" and ctx.writing.docs.free_places(d, 0) >= 1:
			return mp.id
	return 0


## Tinte und Papier: jeder Schritt nur, wenn die Stoffe dafür sichtbar da sind.
static func _paper_options(cr: Creature, ctx: LifeContext, free: float, near: Array, out: Array) -> void:
	var w: WritingSystem = ctx.writing
	if LiteracySystem.main_system(ctx, cr) == 0 or not _budget_ok(cr, ctx, "paper"):
		return
	var u := float(dcfg(ctx).get("paper_weight", 0.18)) * free * (0.4 + 0.6 * cr.personality.v("neugier"))
	var fibers: MaterialPiece = null
	var soaked: MaterialPiece = null
	var pulp: MaterialPiece = null
	var sieve: MaterialPiece = null
	var wet: MaterialPiece = null
	var stone: MaterialPiece = null
	var pigment: MaterialPiece = null
	for p in near:
		var mp := p as MaterialPiece
		var kind := str(mp.lithic.get("kind", ""))
		if kind == "fiber" and mp.lithic.has("soak_t"):
			soaked = mp if soaked == null and w.paper.soaked(mp) else soaked
		elif kind == "fiber" and mp.mass_kg >= 0.01:
			fibers = mp if fibers == null else fibers
		elif kind == "pulp":
			pulp = mp if pulp == null else pulp
		elif kind == "pigment" and mp.mass_kg >= float(w.cfg.get("ink", {}).get("min_pigment_kg", 0.002)):
			pigment = mp if pigment == null else pigment
		elif PaperSystem.is_sheet(mp) and PaperSystem.wetness(ctx, mp) > float(w.cfg.get("paper", {}).get("wet_after_press", 1.2)):
			wet = mp if wet == null else wet
		elif mp.shape == "net" or mp.shape == "mat" and kind == "mat":
			sieve = mp if sieve == null else sieve
		elif mp.mass_kg >= float(w.cfg.get("paper", {}).get("press_min_kg", 3.0)) and mp.shape in ["block", "lump"]:
			stone = mp if stone == null else stone
	var vessel := 0
	if ctx.farm != null:
		for v in SaveManager.sorted_keys(ctx.farm.water_in):
			var vp = ctx.position_of(int(v))
			if float(ctx.farm.water_in[v]) >= 0.3 and vp != null and ctx.distance_xz(cr.position, vp) <= 6.0:
				vessel = int(v)
				break
	if wet != null and stone != null:
		out.append({"id": "press_paper", "goal": "work", "u": u * 1.3, "parts": {"papier": u * 1.3}, "piece": wet.id, "other": stone.id})
	elif pulp != null and float(pulp.lithic.get("pulp", 0.0)) >= 0.99 and sieve != null and vessel != 0:
		out.append({"id": "sheet_paper", "goal": "work", "u": u * 1.2, "parts": {"papier": u * 1.2}, "piece": pulp.id, "other": sieve.id, "vessel": vessel})
	elif soaked != null or pulp != null and float(pulp.lithic.get("pulp", 0.0)) < 0.99:
		var t := MetalBehavior.hammer_id(cr, ctx, near)
		if t != 0:
			out.append({"id": "beat_paper", "goal": "work", "u": u * 1.1, "parts": {"papier": u * 1.1}, "piece": (soaked if soaked != null else pulp).id, "tool": t})
	elif fibers != null and vessel != 0 and sieve != null:
		out.append({"id": "soak_paper", "goal": "work", "u": u, "parts": {"papier": u}, "piece": fibers.id, "vessel": vessel})
	if pigment != null and w.ink_near(cr) == null and (vessel != 0 or AbrasionSystem.water_near(ctx, pigment.position, 1.5)):
		out.append({"id": "make_ink", "goal": "work", "u": u, "parts": {"tinte": u}, "piece": pigment.id})


# ── Ausführen ─────────────────────────────────────

static func _go(cr: Creature, ctx: LifeContext, pos: Vector3, why: String) -> Dictionary:
	var r := ctx.executor.request(cr.id, "move_to", 0, pos, {"arrive_radius_m": 0.8})
	return {"ok": (r["result"] as ActionResult).ok, "state": "geht", "reason": why}


static func _do(cr: Creature, ctx: LifeContext, type: String, target: int, params: Dictionary, state: String, why: String, budget: String) -> Dictionary:
	var r := ctx.executor.request(cr.id, type, target, null, params)
	var ok: bool = (r["result"] as ActionResult).ok
	if ok and budget != "":
		_spend(cr, ctx, budget)
	return {"ok": ok, "state": state, "reason": why if ok else "%s – geht nicht: %s" % [why, (r["result"] as ActionResult).message]}


static func execute(cr: Creature, o: Dictionary, ctx: LifeContext) -> Dictionary:
	var pid := int(o.get("piece", o.get("object", 0)))
	var pos = ctx.position_of(ConstructionSystem.top_id(ctx, pid)) if pid != 0 else null
	match str(o["id"]):
		"read_doc":
			if pos == null:
				return {"ok": false, "state": "", "reason": "die Aufzeichnung ist weg"}
			if ctx.distance_xz(cr.position, pos) > 1.2:
				return _go(cr, ctx, pos, "geht zu einer Aufzeichnung")
			return _do(cr, ctx, "read_record", pid, {}, "liest", "liest eine Aufzeichnung", "read")
		"write_doc":
			if pos == null:
				return {"ok": false, "state": "", "reason": "der Träger ist weg"}
			var tool := int(o["tool"])
			if tool > 0 and cr.held_object_id != tool:
				var tp = ctx.position_of(ConstructionSystem.top_id(ctx, tool))
				if tp == null:
					return {"ok": false, "state": "", "reason": "das Werkzeug ist weg"}
				if ctx.distance_xz(cr.position, tp) > 0.9:
					return _go(cr, ctx, tp, "holt ein Werkzeug zum Schreiben")
				return _do(cr, ctx, "equip_tool", tool, {}, "nimmt", "nimmt ein Werkzeug zum Schreiben", "")
			if ctx.distance_xz(cr.position, pos) > 1.1:
				return _go(cr, ctx, pos, "geht zum Schreibträger")
			return _do(cr, ctx, "write_record", pid, {"statement": o["statement"], "ref": o["ref"]}, "schreibt", "hält fest: %s" % DocumentContent.text(o["statement"], ctx), "write")
		"teach_signs":
			var sh: Dictionary = cr.tech.get("signs_shown", {})
			var e: Dictionary = sh.get(str(int(o["target"])), {})
			for s in o["signs"]:
				e[str(int(s))] = int(e.get(str(int(s)), 0)) + 1
			sh[str(int(o["target"]))] = e
			cr.tech["signs_shown"] = sh
			return _do(cr, ctx, "teach_symbols", int(o["target"]), {"sys": int(o["sys"]), "signs": o["signs"]}, "lehrt", "erklärt Wesen #%d Zeichen" % int(o["target"]), "teach")
		"notch_day":
			if pos == null:
				return {"ok": false, "state": "", "reason": "das Kerbholz ist weg"}
			if ctx.distance_xz(cr.position, pos) > 1.2:
				return _go(cr, ctx, pos, "geht zu seinem Kerbholz")
			return _do(cr, ctx, "notch_day", pid, {}, "kerbt", "macht die Kerbe für heute", "")
		"order_docs":
			var sp: StoragePlace = ctx.storages.get(int(o["storage"]), null)
			if sp == null:
				return {"ok": false, "state": "", "reason": "der Lagerplatz ist weg"}
			if ctx.distance_xz(cr.position, sp.position) > 2.0:
				return _go(cr, ctx, sp.position, "geht zu den Aufzeichnungen")
			return _do(cr, ctx, "organize_collection", sp.id, {}, "ordnet", "ordnet Aufzeichnungen", "order")
		"beat_paper", "soak_paper", "sheet_paper", "press_paper", "make_ink":
			if pos == null:
				return {"ok": false, "state": "", "reason": "die Fasern sind weg"}
			if o.has("tool") and cr.held_object_id != int(o["tool"]):
				var hp = ctx.position_of(ConstructionSystem.top_id(ctx, int(o["tool"])))
				if hp == null:
					return {"ok": false, "state": "", "reason": "der Stein ist weg"}
				if ctx.distance_xz(cr.position, hp) > 0.9:
					return _go(cr, ctx, hp, "holt einen Stein zum Stampfen")
				return _do(cr, ctx, "equip_tool", int(o["tool"]), {}, "nimmt", "nimmt einen Stein", "")
			# alles muss an einer Stelle liegen: was fehlt, bringt das Wesen in die Nähe des Gefäßes bzw. Steins
			var hub: Vector3 = pos
			if o.has("vessel"):
				hub = ctx.position_of(int(o["vessel"]))
			elif o.has("other"):
				hub = ctx.position_of(int(o["other"]))
			for need in [pid, int(o.get("other", 0))]:
				if need == 0:
					continue
				var np = ctx.position_of(need)
				if np != null and ctx.distance_xz(np, hub) > 1.0 and cr.held_object_id != need:
					if ctx.distance_xz(cr.position, np) > 0.9:
						return _go(cr, ctx, np, "holt Stoff zum Papiermachen")
					return _do(cr, ctx, "equip_tool", need, {"carry": true}, "nimmt", "trägt Stoff zum Gefäß", "")
			if ctx.distance_xz(cr.position, hub) > 1.0:
				return _go(cr, ctx, hub, "geht zum Arbeitsplatz")
			match str(o["id"]):
				"soak_paper":
					return _do(cr, ctx, "soak_fibers", pid, {}, "weicht_ein", "weicht Fasern ein", "paper")
				"beat_paper":
					return _do(cr, ctx, "beat_pulp", pid, {}, "stampft", "zerstampft Fasern", "")
				"sheet_paper":
					return _do(cr, ctx, "form_sheet", pid, {"mould": int(o["other"]), "gsm": 100.0}, "schöpft", "schöpft ein Blatt", "paper")
				"press_paper":
					return _do(cr, ctx, "press_sheet", pid, {"stone": int(o["other"])}, "presst", "presst ein nasses Blatt", "")
				"make_ink":
					return _do(cr, ctx, "mix_ink", pid, {}, "rührt", "rührt Tinte an", "paper")
	return {"ok": false, "state": "", "reason": "unbekannt"}
