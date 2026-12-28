class_name WritingAction
extends ActionImpl
## Alpha 1.16 (Prompt 11 §11): Schreiben, Lesen, Abschreiben, Zeichen lehren, Sammlungen ordnen. Typ = Vorgang; alle Wirkungen
## entstehen in ctx.writing. Schreiben und Abschreiben setzen Zeichen für Zeichen auf den Träger – was fertig ist, steht da,
## auch wenn die Handlung abbricht. Laufende Vorgänge stehen in a.state und werden nach dem Laden fortgesetzt.
##   mark_surface    target Träger; params statement+ref | stamp true | smooth true
##   write_record    target Träger; params statement, ref, ink, kind
##   read_record     target Aufzeichnung (Stück oder Verbund); liest alle erreichbaren, noch nicht gelesenen Abschnitte
##   copy_record     target Vorlage; params to (Träger), section, ink
##   teach_symbols   target Lernendes Wesen; params sys, signs
##   demonstrate_from_record  target Lernendes Wesen; params record (Gegenstand): vorlesen, Zeichen zeigen, Vorführung anbieten
##   organize_collection      target Lagerplatz

func _w(ctx: LifeContext) -> WritingSystem:
	return ctx.writing


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	match a.type:
		"teach_symbols":
			return float(_w(ctx).cfg.get("literacy", {}).get("s_per_sign", 6.0)) * float(maxi(1, (a.params.get("signs", []) as Array).size()))
		"organize_collection":
			return maxf(4.0, float(_w(ctx).cfg.get("collection", {}).get("organize_s_per_doc", 4.0)) * float(_w(ctx).collections.docs_at(a.target_id).size()))
		"mark_surface":
			return 3.0
		"read_record", "demonstrate_from_record":
			return 10.0
	return 60.0


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var w := _w(ctx)
	if w == null:
		return ActionResult.fail("no_module", "Schrift ist hier nicht aktiv.")
	var reach := float(w.cfg.get("read", {}).get("reach_m", 1.3))
	match a.type:
		"mark_surface", "write_record":
			if not w.in_reach(cr, a.target_id, reach):
				return ActionResult.fail("out_of_reach", "Der Träger ist außer Reichweite.")
			if bool(a.params.get("stamp", false)) or bool(a.params.get("smooth", false)):
				return ActionResult.success()
			var st: Dictionary = a.params.get("statement", {})
			if st.is_empty():
				return ActionResult.fail("no_content", "Nichts zu schreiben.")
			var p := w.prepare(cr, a.target_id, st, a.params)
			if not p["ok"]:
				return ActionResult.fail("not_writable", str(p["message"]))
			if w.light_at(cr.position) < float(w.cfg.get("read", {}).get("min_light", 0.12)):
				return ActionResult.fail("too_dark", "Zu dunkel zum Schreiben.")
		"read_record":
			var r := w.can_read(cr, a.target_id)
			if not r["ok"]:
				return ActionResult.fail("not_readable", str(r["message"]))
		"copy_record":
			var r2 := w.can_read(cr, a.target_id)
			if not r2["ok"]:
				return ActionResult.fail("not_readable", str(r2["message"]))
			var sf := w.surface(int(a.params.get("to", 0)), bool(a.params.get("ink", false)))
			if not sf["ok"]:
				return ActionResult.fail("not_writable", str(sf["message"]))
			if not w.in_reach(cr, int(a.params.get("to", 0)), reach):
				return ActionResult.fail("out_of_reach", "Der leere Träger ist außer Reichweite.")
		"teach_symbols", "demonstrate_from_record":
			var l := ctx.creature(a.target_id)
			if l == null or not l.alive or l.id == cr.id:
				return ActionResult.fail("no_learner", "Kein Lernender.")
			if ctx.distance_xz(cr.position, l.position) > float(ctx.m("communication").get("talk_range_m", 4.0)):
				return ActionResult.fail("out_of_reach", "Der Lernende ist zu weit weg.")
			if a.type == "teach_symbols" and (a.params.get("signs", []) as Array).is_empty():
				return ActionResult.fail("no_content", "Keine Zeichen zum Erklären.")
			if a.type == "demonstrate_from_record":
				var r3 := w.can_read(cr, int(a.params.get("record", 0)))
				if not r3["ok"]:
					return ActionResult.fail("not_readable", str(r3["message"]))
		"organize_collection":
			var s: StoragePlace = ctx.storages.get(a.target_id, null)
			if s == null or ctx.distance_xz(cr.position, s.position) > 2.5:
				return ActionResult.fail("out_of_reach", "Der Lagerplatz ist nicht in Reichweite.")
			if w.collections.docs_at(a.target_id).size() < int(w.cfg.get("collection", {}).get("min_docs", 2)):
				return ActionResult.fail("too_few", "Zu wenige Aufzeichnungen am Ort.")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, dt: float) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	var w := _w(ctx)
	match a.type:
		"mark_surface":
			if bool(a.params.get("stamp", false)) or bool(a.params.get("smooth", false)):
				a.progress = clampf(a.elapsed_s / 3.0, 0.0, 1.0)
				if a.elapsed_s < 3.0:
					return ActionResult.success()
				var r := w.stamp(cr, a.target_id) if bool(a.params.get("stamp", false)) else w.smooth(cr, a.target_id)
				return ActionResult.success(str(r["message"]), {"done": true}) if r["ok"] else ActionResult.fail("failed", str(r["message"]))
			return _write(a, ctx, cr, w, dt)
		"write_record":
			return _write(a, ctx, cr, w, dt)
		"copy_record":
			if not a.state.has("job"):
				var j := CopyingSystem.begin(ctx, cr, a.target_id, int(a.params.get("section", 0)), int(a.params.get("to", 0)), a.params)
				if not j["ok"]:
					return ActionResult.fail("failed", str(j["message"]))
				a.state["job"] = j
			var r2 := CopyingSystem.step(ctx, cr, a.state["job"], dt)
			if not r2["ok"]:
				return ActionResult.fail("failed", str(r2["message"]))
			a.progress = float(r2.get("progress", 0.0))
			if r2.get("done", false):
				a.consumed = {"doc": int(a.state["job"]["doc"])}
				return ActionResult.success(str(r2["message"]), {"done": true})
			return ActionResult.success()
		"read_record":
			return _read(a, ctx, cr, w, dt)
		"teach_symbols":
			var need := estimate_s(a, ctx)
			var l := ctx.creature(a.target_id)
			if l == null or not l.alive or ctx.distance_xz(cr.position, l.position) > float(ctx.m("communication").get("talk_range_m", 4.0)) + 1.0:
				return ActionResult.fail("learner_gone", "Der Lernende ist weggegangen.")
			a.progress = clampf(a.elapsed_s / need, 0.0, 1.0)
			if a.elapsed_s < need:
				return ActionResult.success()
			var t := LiteracySystem.teach(ctx, cr, l, int(a.params["sys"]), a.params["signs"])
			if not t["ok"]:
				return ActionResult.fail("failed", str(t["message"]))
			ctx.publish({"type": "symbols_taught", "actor": cr.id, "target": l.id, "position": cr.position,
				"consequences": {"sys": int(a.params["sys"]), "signs": (t["taught"] as Array).size(), "right": int(t["right"])}, "visibility_m": 4.0})
			return ActionResult.success(str(t["message"]), {"done": true})
		"demonstrate_from_record":
			return _read_aloud(a, ctx, cr, w, dt)
		"organize_collection":
			var n2 := estimate_s(a, ctx)
			a.progress = clampf(a.elapsed_s / n2, 0.0, 1.0)
			if a.elapsed_s < n2:
				return ActionResult.success()
			var o := w.collections.organize(cr, a.target_id)
			return ActionResult.success(str(o["message"]), {"done": true}) if o["ok"] else ActionResult.fail("failed", str(o["message"]))
	return ActionResult.fail("unknown", "unbekannter Vorgang")


func _write(a: GameAction, ctx: LifeContext, cr: Creature, w: WritingSystem, dt: float) -> ActionResult:
	if not a.state.has("job"):
		var j := w.begin(cr, a.target_id, a.params["statement"], a.params)
		if not j["ok"]:
			return ActionResult.fail("failed", str(j["message"]))
		a.state["job"] = j
	var r := w.write_step(cr, a.state["job"], dt)
	if not r["ok"]:
		return ActionResult.fail("failed", str(r["message"]))
	a.progress = float(r.get("progress", 0.0))
	if not r.get("done", false):
		return ActionResult.success()
	w.note_recorded(cr, a.params["statement"], a.params.get("ref", {}))
	a.consumed = {"doc": int(a.state["job"]["doc"])}
	return ActionResult.success(str(r["message"]), {"done": true})


## Abschnitt für Abschnitt lesen; nur Seiten, deren Träger in Reichweite ist. Der Fortschritt bleibt im Zustand.
func _read(a: GameAction, ctx: LifeContext, cr: Creature, w: WritingSystem, dt: float) -> ActionResult:
	var ok := w.can_read(cr, a.target_id)
	if not ok["ok"]:
		return ActionResult.fail("interrupted", str(ok["message"]))
	var doc: Dictionary = w.docs.docs[int(ok["doc"])]
	if not a.state.has("si"):
		a.state["si"] = 0
		a.state["t"] = 0.0
		a.state["understood"] = 0
		a.state["read"] = 0
	var secs: Array = doc["sections"]
	while int(a.state["si"]) < secs.size() and not w.section_here(cr, doc, secs[int(a.state["si"])]):
		a.state["si"] = int(a.state["si"]) + 1
	if int(a.state["si"]) >= secs.size():
		if int(a.state["read"]) == 0:
			return ActionResult.fail("nothing", "Hier ist nichts zu lesen.")
		return ActionResult.success("%d Abschnitte gelesen, %d verstanden" % [int(a.state["read"]), int(a.state["understood"])], {"done": true})
	var si := int(a.state["si"])
	a.state["t"] = float(a.state["t"]) + dt
	var need := w.read_s(cr, doc, secs[si])
	a.progress = clampf((float(si) + float(a.state["t"]) / need) / float(secs.size()), 0.0, 1.0)
	if float(a.state["t"]) < need:
		return ActionResult.success()
	var r := w.take_in(cr, doc, si)
	a.state["read"] = int(a.state["read"]) + 1
	if r["understood"]:
		a.state["understood"] = int(a.state["understood"]) + 1
	else:
		LiteracySystem.decipher(ctx, cr, int(doc["sys"]), secs[si])       # begrenztes Entschlüsseln aus eigenem Wissen
	a.state["si"] = si + 1
	a.state["t"] = 0.0
	return ActionResult.success()


## Gemeinsam lesen (§14): der Lehrer liest vor, was er versteht; der Lernende hört die Aussage und sieht dabei die Zeichen.
## Bei einem Verfahren, das der Lehrer selbst beherrscht, bietet er danach die Vorführung an (TeachingSystem).
func _read_aloud(a: GameAction, ctx: LifeContext, cr: Creature, w: WritingSystem, dt: float) -> ActionResult:
	var l := ctx.creature(a.target_id)
	var rec_id := int(a.params.get("record", 0))
	var ok := w.can_read(cr, rec_id)
	if not ok["ok"]:
		return ActionResult.fail("interrupted", str(ok["message"]))
	if l == null or not l.alive or ctx.distance_xz(cr.position, l.position) > float(ctx.m("communication").get("talk_range_m", 4.0)) + 1.0:
		return ActionResult.fail("learner_gone", "Der Lernende ist weggegangen.")
	var doc: Dictionary = w.docs.docs[int(ok["doc"])]
	var secs: Array = doc["sections"]
	var pick := -1
	for i in secs.size():
		if w.section_here(cr, doc, secs[i]) and not (w.understand(cr, doc, secs[i])["statement"] as Dictionary).is_empty():
			pick = i
			break
	if pick < 0:
		return ActionResult.fail("not_understood", "Der Lehrer versteht die Aufzeichnung selbst nicht.")
	var need := w.read_s(cr, doc, secs[pick]) * 2.0
	a.progress = clampf(a.elapsed_s / need, 0.0, 1.0)
	if a.elapsed_s < need:
		return ActionResult.success()
	var s: Dictionary = secs[pick]
	var st: Dictionary = w.understand(cr, doc, s)["statement"]
	var gain := float(w.cfg.get("literacy", {}).get("read_together_gain", 0.18))
	for t in s["tokens"]:
		if int(t) != 0 and LiteracySystem.knows(ctx, cr, int(doc["sys"]), int(t)):
			LiteracySystem.learn(ctx, l, int(doc["sys"]), int(t), gain, "gemeinsam gelesen", cr.id)
	var offered := false
	if str(st["type"]) == "verfahren" and str(st["result"]) == "gut":
		var key := str(st["key"])
		ProceduralKnowledge.record_heard(ctx, l, key, cr.id, int(s["src"].get("author", cr.id)), ProceduralKnowledge.level(cr, key))
		if ProceduralKnowledge.level(cr, key) == "erfolgreich":
			var top := TeachingSystem.offer_topic(cr, key, ctx)
			TeachingSystem.hear(l, {"intent": "offer_demo", "speaker": cr.id, "statement": top["statement"], "source": top["source"]}, ctx)
			offered = true
	ctx.publish({"type": "record_read_aloud", "actor": cr.id, "target": l.id, "position": cr.position,
		"consequences": {"doc": int(doc["id"]), "type": str(st["type"]), "demo": offered}, "visibility_m": 4.0, "audible": true})
	return ActionResult.success("vorgelesen: %s%s" % [DocumentContent.text(st, ctx), ", Vorführung angeboten" if offered else ""], {"done": true})


func power_w(a: GameAction, _ctx: LifeContext) -> float:
	return {"write_record": 14.0, "mark_surface": 8.0, "copy_record": 14.0, "organize_collection": 12.0}.get(a.type, 3.0)
