class_name CopyingSystem
extends RefCounted
## Alpha 1.16 (Prompt 11 §13): Abschreiben. Braucht einen erreichbaren Ausgangstext, einen eigenen Träger mit freier Fläche,
## Werkzeug und Zeit; es entsteht nie ein kostenloser Träger. Die Quellenkette bleibt erhalten: Eine Abschrift trägt die
## Ursprungsaufzeichnung (origin) und die Kette der Zwischenstufen (chain) – zehn Abschriften sind kein zehnfacher Beleg.
## Fehler nach einem begrenzten, protokollierten Modell (writing.json → copy): Zeichen ausgelassen, mit einem ähnlichen Zeichen
## verwechselt, Menge um einen Strich falsch. Wer die Schrift nicht kennt, malt sie nach und irrt öfter. Unleserliches bleibt eine Lücke.

static func ccfg(ctx: LifeContext) -> Dictionary:
	return ctx.writing.cfg.get("copy", {})


## Zeichenfolge der Abschrift aus den lesbaren Zeichen der Vorlage: {"tokens", "errors" [{at, kind, from, to}]}.
static func transcribe(ctx: LifeContext, cr: Creature, sys: int, s: Dictionary) -> Dictionary:
	var c := ccfg(ctx)
	var sy: SymbolSystem = ctx.writing.symbols
	var kinds: Dictionary = c.get("kinds", {})
	var out: Array = []
	var errs: Array = []
	for i in (s["tokens"] as Array).size():
		var sid := int(s["tokens"][i])
		if not DocumentSystem.token_legible(ctx, s, i):
			out.append(0)
			errs.append({"at": i, "kind": "unleserlich", "from": sid, "to": 0})
			continue
		var known := LiteracySystem.knows(ctx, cr, sys, sid)
		if cr.rng.randf() >= float(c.get("p_known" if known else "p_unknown", 0.01)):
			out.append(sid)
			continue
		var roll := cr.rng.randf() * (float(kinds.get("ausgelassen", 0.4)) + float(kinds.get("verwechselt", 0.35)) + float(kinds.get("menge", 0.25)))
		var m := sy.meaning(sys, sid)
		if m == "zahl:1" and roll > float(kinds.get("ausgelassen", 0.4)) + float(kinds.get("verwechselt", 0.35)):
			out.append(sid)
			out.append(sid)
			errs.append({"at": i, "kind": "menge", "from": sid, "to": sid})
			continue
		if roll > float(kinds.get("ausgelassen", 0.4)):
			var other := _confusable(ctx, sys, sid)
			if other != 0:
				out.append(other)
				errs.append({"at": i, "kind": "verwechselt", "from": sid, "to": other})
				continue
		errs.append({"at": i, "kind": "ausgelassen", "from": sid, "to": 0})
	return {"tokens": out, "errors": errs}


## Ähnliches Zeichen desselben Systems (kleinster Formunterschied, höchstens similar_bits Striche; 0 = keins).
static func _confusable(ctx: LifeContext, sys: int, sid: int) -> int:
	var sy: SymbolSystem = ctx.writing.symbols
	var f := int(sy.sign_of(sys, sid).get("form", 0))
	var mb := int(ctx.writing.cfg.get("signs", {}).get("similar_bits", 2))
	var best := 0
	var bb := 99
	for k in SaveManager.sorted_keys(sy.systems[sys]["signs"]):
		var g := int(sy.systems[sys]["signs"][k]["form"])
		if int(k) != sid and SymbolSystem.similar(f, g, mb) and SymbolSystem.bits(f ^ g) < bb:
			bb = SymbolSystem.bits(f ^ g)
			best = int(k)
	return best


## Beginn einer Abschrift: Abschnitt si der Aufzeichnung auf src_object → neuer Abschnitt auf target_object. Rückgabe job wie WritingSystem.begin.
static func begin(ctx: LifeContext, cr: Creature, src_object: int, si: int, target_object: int, opts: Dictionary = {}) -> Dictionary:
	var w: WritingSystem = ctx.writing
	var cr_ok := w.can_read(cr, src_object)
	if not cr_ok["ok"]:
		return cr_ok
	var src: Dictionary = w.docs.docs[int(cr_ok["doc"])]
	if si < 0 or si >= (src["sections"] as Array).size():
		return {"ok": false, "message": "diesen Abschnitt gibt es nicht"}
	var s: Dictionary = src["sections"][si]
	var sf := w.surface(target_object, bool(opts.get("ink", false)))
	if not sf["ok"]:
		return sf
	var tl := w.tool_ok(cr, str(sf["method"]), sf["piece"])
	if not tl["ok"]:
		return tl
	if str(sf["method"]) == "tinte" and w.ink_near(cr) == null:
		return {"ok": false, "message": "keine Tinte in Reichweite"}
	var mp: MaterialPiece = sf["piece"]
	if w.docs.by_piece.has(mp.id) and int(w.docs.docs[w.docs.by_piece[mp.id]]["id"]) == int(src["id"]):
		return {"ok": false, "message": "Vorlage und Abschrift sind dasselbe Stück"}
	var tr := transcribe(ctx, cr, int(src["sys"]), s)
	var toks: Array = tr["tokens"]
	var doc := w.docs.doc_on(target_object)
	if not doc.is_empty() and int(doc["sys"]) != int(src["sys"]):
		return {"ok": false, "message": "auf dem Träger steht schon eine andere Schrift"}
	var free := int(sf["cap"]) if doc.is_empty() else w.docs.free_places(doc, w._carrier_index(doc, mp.id))
	if toks.size() > free:
		return {"ok": false, "message": "zu wenig freie Fläche (%d Zeichen, Platz für %d)" % [toks.size(), free]}
	if doc.is_empty():
		doc = w.docs.create(int(src["sys"]), cr.id, mp, int(sf["cap"]), str(sf["method"]), str(opts.get("kind", "blatt" if PaperSystem.is_sheet(mp) else "tafel")), "Abschrift")
		doc["carriers"][0]["mat"] = str(sf["mat"])
		doc["origin"] = (src["origin"] as Dictionary).duplicate()
		doc["chain"] = [{"doc": int(src["id"]), "by": int(src["author"]), "t": float(src["t"])}] + (src["chain"] as Array).duplicate(true)
	var k := w._carrier_index(doc, mp.id)
	var ns := w.docs.add_section(doc, k, str(s["type"]), str(s["fmt"]), [], {}, cr.id, (s["src"] as Dictionary), 1.0, (s["ref"] as Dictionary), tr["errors"])
	ns["open"] = true
	if s.has("broken"):
		ns["broken"] = s["broken"]
	var sm: Array = []
	for t in toks:
		sm.append(w.symbols.meaning(int(src["sys"]), int(t)) if int(t) != 0 else "")
	return {"ok": true, "doc": int(doc["id"]), "section": (doc["sections"] as Array).size() - 1, "tokens": toks, "done": 0,
		"statement": DocumentContent.decode(str(s["type"]), str(s["fmt"]), sm, s["ref"]), "method": str(sf["method"]), "object": target_object, "piece": mp.id,
		"sign_m": float(sf["sign_m"]), "depth_m": float(sf["depth_m"]), "vol": 0.0, "time": 0.0, "mat": str(sf["mat"]), "adh": 1.0, "copy_of": int(src["id"]), "src_object": src_object}


## Ein Schritt: die Vorlage muss die ganze Zeit in Reichweite und lesbar bleiben (Blick zurück kostet Zeit je Zeichen).
static func step(ctx: LifeContext, cr: Creature, job: Dictionary, dt: float) -> Dictionary:
	var w: WritingSystem = ctx.writing
	var ok := w.can_read(cr, int(job["src_object"]))
	if not ok["ok"]:
		return {"ok": false, "message": "die Vorlage ist nicht mehr zu sehen (%s)" % str(ok["message"])}
	var look := float(ccfg(ctx).get("look_back_s", 0.8))
	job["look"] = float(job.get("look", 0.0)) + dt
	if float(job["look"]) < look * float(int(job["done"]) + 1) * 0.5:
		return {"ok": true, "done": false, "progress": float(job["done"]) / float(maxi(1, (job["tokens"] as Array).size())), "message": "sieht auf die Vorlage"}
	if (job["tokens"] as Array).is_empty():
		return {"ok": false, "message": "auf der Vorlage ist nichts mehr zu erkennen"}
	# Lücken (Zeichen 0) kosten Platz, aber keine Arbeit
	var toks: Array = job["tokens"]
	var doc: Dictionary = w.docs.docs[int(job["doc"])]
	var s: Dictionary = doc["sections"][int(job["section"])]
	while int(job["done"]) < toks.size() and int(toks[int(job["done"])]) == 0:
		(s["tokens"] as Array).append(0)
		(s["legible"] as Array).append(0.0)
		job["done"] = int(job["done"]) + 1
	var r: Dictionary
	if int(job["done"]) < toks.size():
		r = w.write_step(cr, job, dt)
	else:
		s["statement"] = (job["statement"] as Dictionary).duplicate(true)
		s.erase("open")
		r = {"ok": true, "done": true, "progress": 1.0, "message": "Abschrift fertig"}
	if r.get("ok", false) and r.get("done", false):
		w.docs.stats["copied"] = int(w.docs.stats["copied"]) + 1
		ctx.publish({"type": "record_copied", "actor": cr.id, "target": int(job["object"]), "position": cr.position,
			"consequences": {"doc": int(doc["id"]), "from": int(job["copy_of"]), "origin": int(doc["origin"]["doc"]), "errors": (s["errors"] as Array).size()}, "visibility_m": 4.0})
	return r
