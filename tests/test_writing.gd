class_name TestWriting
extends TestCeramics
## Abnahmetests Alpha 1.16 – Zeichen, Schrift, Bücher, Zählen, Maße, Kalender, Papier (Plan: docs/plan_alpha_1_16.md; Prompt 11 §23).
##   W1 Schreiben braucht Werkzeug, Zeit und Fläche; Abtrag und Verschleiß sind wirklich
##   W2 Träger: Holz, Stein, Ton (nur formbar), Tinte wird verbraucht
##   W3 Unbekannte Zeichen werden nicht verstanden; Lesen braucht Zugang; Nähe zu einem Buch gibt kein Wissen
##   W4 Ablauf A schreibt – B lernt die Zeichen – A ist tot – B liest – B versucht es (Erfolg nur mit echten Stoffen)
##   W5 Falsche Aufzeichnung ändert die Welt nicht; Prüfung durch eigene Erfahrung
##   W6 Abschreiben: kein kostenloser Träger, Quellenkette, zehn Abschriften = ein Beleg
##   W7 Abschreibfehler: drei benannte Arten, protokolliert; geänderte Zeichen ändern die Aussage
##   W8 Beschädigung trifft die betroffenen Stellen; Schaben löscht; Wachs verläuft und lässt sich glätten
##   W9 Geteilte und zerbrochene Träger verdoppeln nichts
##   W10 Buch aus Tafeln: Masse, Reihenfolge, fehlende Seite
##   W11 Unterricht: nur Eigenes, Rückmeldung; gemeinsames Lesen und Vorführangebot
##   W12 Sammlung: wirklicher Ort, Ordnung kennt nur, wer ordnet; Verzeichnis veraltet; Zugang
##   W13 Schrift geht verloren; Entschlüsseln aus eigenem Wissen in Schritten; Vergleich zweier Schriften
##   W14 Zahlen: Striche und Bündelzeichen; Kerbholz
##   W15 Messstab und Einheit
##   W16 Balkenwaage: Vergleich richtig, falsche Waage fällt beim Vertauschen auf, Gewichtssteine
##   W17 Kalender aus eigenen Kerben: richtig beobachtet = Himmelsmodell, verpasste Tage bleiben falsch
##   W18 Papier: einweichen, stampfen, schöpfen, pressen, trocknen; Wasserbilanz; beschreiben; nass zerfällt es
##   W19 Papyrus, Pergament, Stempel
##   W20 Speichern und Laden mitten im Schreiben; nichts verdoppelt, nichts geschenkt
##   W21 „Lichtung“: nichts aktiv, leerer Abschnitt, keine Optionen
##   W22 Sprachmodell bekommt nur Verstandenes
##   W23 Von sich aus: ein Wesen hält Wissen fest, ein anderes liest es
##   W24 Chronik der Erfindungen
##   W25 Von sich aus: abschreiben, aufbewahren, Messstab kerben und messen; Warnungen und Bestandslisten
##   W26 Bekannte Aufzeichnungen sind kein Rohstoff; wer nichts davon weiß, nimmt sie; Anzeige (Zeichen, Fenster, Namen)
##   W28 Fassungen eines Verfahrens: Urteil nur aus eigenen Ergebnissen, aufschreiben, lesen, prüfen (§17)
##   W27 Göttermenü „Schreibplatz hinstellen“: alles da, Bilanzen geschlossen, nichts entdeckt; ein Wesen macht etwas daraus

const KEY := "verbinden:lashing:wood+stone"


func run_all(p_only: String = "") -> Array:
	only = p_only
	results.clear()
	notes.clear()
	db = DefinitionDB.new()
	db.load_all()
	sc = MindScenarios.new(db)
	for f in [_w01_needs, _w02_carriers, _w03_unknown, _w04_scenario, _w05_false, _w06_copies, _w07_errors, _w08_damage, _w09_split, _w10_book, _w11_teaching,
			_w12_collection, _w13_lost_script, _w14_numbers, _w15_ruler, _w16_balance, _w17_calendar, _w18_paper, _w19_papyrus, _w20_save, _w21_lichtung, _w22_model, _w23_autonomous, _w24_chronicle, _w25_more_behavior, _w26_kept_and_view, _w27_god_kit, _w28_variants]:
		if only != "" and not str(f.get_method()).contains(only):
			continue
		var t0 := Time.get_ticks_msec()
		f.call()
		print("  Schrift-Test: %s (%.1f s)" % [str(f.get_method()), float(Time.get_ticks_msec() - t0) / 1000.0])
		sc.cleanup()
	return results


func _check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": "[Schrift] " + name, "ok": ok, "detail": detail})


# ── Hilfen ────────────────────────────────────────

func _start(n: int = 2, map: String = "lichtung", feed: bool = true) -> Dictionary:
	var life := _game(map)
	var p := _flat(life, 2.0, 1.5)
	var out := {"life": life, "ctx": life.ctx, "w": life.ctx.writing, "p": p, "feed": feed}
	var ids := _ids(life)
	for i in n:
		var c: Creature = life.ctx.creatures[int(ids[i])]
		c.position = p + Vector3(0.45 * float(i), 0, 0)
		if feed:
			_feed(c)
		out["abcdef"[i]] = c
	for i in range(n, ids.size()):         # die übrigen Wesen stehen weit weg
		(life.ctx.creatures[int(ids[i])] as Creature).position = Vector3(1.5, p.y, 1.5)
	life.ctx.rebuild_spatial_hash()
	return out


func _board(e: Dictionary, off: Vector3 = Vector3(0, 0, 0.4), dims: Vector3 = Vector3(0.36, 0.02, 0.2), mat: String = "wood") -> MaterialPiece:
	return _piece(e["life"], mat, "block", dims, (e["p"] as Vector3) + off, "Tafel")


## Feuersteinstichel in der Hand.
func _graver(e: Dictionary, cr: Creature) -> MaterialPiece:
	var g := _piece(e["life"], "flint", "flake", Vector3(0.06, 0.008, 0.03), cr.position, "Stichel")
	g.lithic = {"kind": "flake", "edges": [{"name": "links", "len_m": 0.05, "angle_deg": 30.0, "retouch": 0, "faces": []}], "tip_deg": 30.0}
	_hold(e, cr, g.id)
	return g


func _hold(e: Dictionary, cr: Creature, id: int) -> void:
	if cr.held_object_id != 0:
		ConstructionSystem.set_carrier(e["ctx"], cr.held_object_id, 0)
	cr.held_object_id = id
	if id != 0:
		ConstructionSystem.set_carrier(e["ctx"], id, cr.id)


## Handlung anfordern und laufen lassen, bis sie endet (höchstens max_s Sekunden). Rückgabe {"ok", "message", "s"}.
func _act(e: Dictionary, cr: Creature, type: String, target: int, params: Dictionary = {}, max_s: float = 600.0) -> Dictionary:
	var ctx: LifeContext = e["ctx"]
	var r := ctx.executor.request(cr.id, type, target, null, params)
	var res: ActionResult = r["result"]
	if not res.ok:
		return {"ok": false, "message": res.message, "s": 0.0}
	var t0 := ctx.now()
	while ctx.executor.running.has(cr.id) and ctx.now() - t0 < max_s:
		(e["life"] as LifeSimulation).step(DT)
		if e["feed"]:
			_feed(cr)
	return {"ok": str(cr.last_result.get("status", "")) == ActionDefinition.STATUS_SUCCEEDED, "message": str(cr.last_result.get("message", "")), "s": ctx.now() - t0}


## Aussage ohne Handlung sofort fertig schreiben (Testaufbau für Prüfungen, die nicht das Schreiben selbst betreffen).
func _written(e: Dictionary, cr: Creature, piece: MaterialPiece, st: Dictionary, ref: Dictionary = {}) -> Dictionary:
	var w: WritingSystem = e["w"]
	var held := cr.held_object_id
	var pos := cr.position
	cr.position = piece.position + Vector3(0.3, 0, 0)
	if held == 0 or AbrasionSystem.engrave_sharpness((e["ctx"] as LifeContext).material_pieces.get(held, null), e["ctx"]) <= 0.0:
		_graver(e, cr)
	var j := w.begin(cr, piece.id, st, {"ref": ref})
	var n := 0
	while j.get("ok", false) and n < 4000:
		var r := w.write_step(cr, j, 1.0)
		n += 1
		if not r["ok"] or r.get("done", false):
			break
	cr.position = pos
	return w.docs.doc_on(piece.id)


func _knows_proc(e: Dictionary, cr: Creature, key: String = KEY) -> void:
	ProceduralKnowledge.record_own(e["ctx"], cr, key, true, ["wood", "stone"], 0, "Testaufbau")


# ── W1, W2 ────────────────────────────────────────

func _w01_needs() -> void:
	var e := _start(1)
	var a: Creature = e["a"]
	var w: WritingSystem = e["w"]
	_knows_proc(e, a)
	var b := _board(e)
	var st := {"type": "verfahren", "key": KEY, "result": "gut"}
	var r0 := _act(e, a, "write_record", b.id, {"statement": st})
	var g := _graver(e, a)
	var m0 := b.mass_kg
	var e0 := float(g.lithic["edges"][0]["angle_deg"])
	var tiny := _piece(e["life"], "wood", "block", Vector3(0.05, 0.02, 0.05), (e["p"] as Vector3) + Vector3(0.2, 0, 0.4), "Splitter")
	var r1 := _act(e, a, "write_record", tiny.id, {"statement": st})
	var r2 := _act(e, a, "write_record", b.id, {"statement": st})
	var d := w.docs.doc_on(b.id)
	var n: int = (d["sections"][0]["tokens"] as Array).size() if not d.is_empty() else 0
	_check("W1 Schreiben braucht ein Werkzeug („%s“), genug Fläche („%s“) und Zeit: %d Zeichen in %.0f s (%.1f s je Zeichen)" % [r0["message"], r1["message"], n, r2["s"], float(r2["s"]) / maxf(1.0, float(n))],
		not r0["ok"] and not r1["ok"] and r2["ok"] and n == 5 and float(r2["s"]) > 10.0 and float(r2["s"]) < 240.0, str(r2["message"]))
	_check("W1 Die Rillen sind wirklicher Abtrag: %.2f g Späne vom Träger, der Stichel wird stumpfer (%.4f° → %.4f°); Tätigkeit „schreiben“ zählt als Übung" % [(m0 - b.mass_kg) * 1000.0, e0, float(g.lithic["edges"][0]["angle_deg"])],
		b.mass_kg < m0 and float(g.lithic["edges"][0]["angle_deg"]) > e0 and int((a.tech["practice"] as Dictionary).get("schreiben", 0)) >= 1)
	# (das Testwesen wird satt gehalten; seine Energiebilanz zählt deshalb nicht mit)
	var au := (e["life"] as LifeSimulation).audit().filter(func(x): return not str(x).contains("Energiebilanz"))
	_check("W1 Prüfung ohne Befund, Wärmebilanz geschlossen (%.4f J)" % _thermal_ok(e["life"]), au.is_empty() and _thermal_ok(e["life"]) < 1.0, str(au).left(300))


func _w02_carriers() -> void:
	var e := _start(1)
	var a: Creature = e["a"]
	var w: WritingSystem = e["w"]
	var life: LifeSimulation = e["life"]
	var p: Vector3 = e["p"]
	_graver(e, a)
	var st := {"type": "zahl", "what": "stoff:wood", "n": 2}
	var wood := _board(e, Vector3(0.0, 0, 0.4))
	var stone := _board(e, Vector3(0.0, 0, 0.7), Vector3(0.36, 0.04, 0.24), "limestone")
	var r1 := _act(e, a, "write_record", wood.id, {"statement": st})
	var r2 := _act(e, a, "write_record", stone.id, {"statement": st}, 2000.0)
	_check("W2 Dasselbe in Holz (%.0f s) und Kalkstein (%.0f s): der härtere Träger braucht länger" % [r1["s"], r2["s"]], r1["ok"] and r2["ok"] and float(r2["s"]) > float(r1["s"]) * 1.3, str(r2["message"]))
	var clay := _clay(life, 1.0, p + Vector3(0.2, 0, 0.3), 0.22)
	clay.shape = "block"
	clay.dims_m = Vector3(0.18, 0.03, 0.12)
	var r3 := _act(e, a, "write_record", clay.id, {"statement": st})
	var dry := _clay(life, 1.0, p + Vector3(0.35, 0, 0.3), 0.05)
	dry.shape = "block"
	dry.dims_m = Vector3(0.18, 0.03, 0.12)
	var r4 := _act(e, a, "write_record", dry.id, {"statement": st})
	_check("W2 In formbaren Ton geht es schnell (%.0f s), in trockenen gar nicht („%s“)" % [r3["s"], r4["message"]], r3["ok"] and float(r3["s"]) < float(r1["s"]) and not r4["ok"])
	# Tinte
	var sheet := _piece(life, "paper", "mat", Vector3(0.2, 0.15, 0.0002), p + Vector3(0.0, 0, 0.2), "Blatt")
	sheet.lithic = {"kind": "paper", "wet": 0.0, "gsm": 100.0, "quality": 0.7, "press": 1.0}
	var pen := _piece(life, "wood", "rod", Vector3(0.18, 0.008, 0.008), p, "Schreibrohr")
	_hold(e, a, pen.id)
	var r5 := _act(e, a, "write_record", sheet.id, {"statement": st})
	var ink := _piece(life, "ink", "lump", Vector3(0.02, 0.02, 0.02), p + Vector3(0.1, 0, 0.2), "Tinte")
	ink.lithic = {"kind": "ink", "color": "schwarz", "adhesion": 0.9}
	var i0 := ink.mass_kg
	var s0 := sheet.mass_kg
	var r6 := _act(e, a, "write_record", sheet.id, {"statement": st})
	_check("W2 Papier braucht Tinte („%s“); %d Zeichen verbrauchen %.2f mg, die Masse geht aufs Blatt" % [r5["message"], 3, (i0 - ink.mass_kg) * 1.0e6],
		not r5["ok"] and r6["ok"] and ink.mass_kg < i0 and absf((i0 - ink.mass_kg) - (sheet.mass_kg - s0)) < 1e-12, str(r6["message"]))
	var hide := _piece(life, "hide", "mat", Vector3(0.3, 0.3, 0.003), p + Vector3(0.3, 0, 0.2), "Haut")
	hide.lithic = {"part": "hide"}
	_check("W2 Haufen, Schnur, rohe Haut und loses Wachs sind keine Schreibträger", not w.surface(hide.id)["ok"] and not w.surface(ink.id)["ok"]
		and not w.surface(_piece(life, "beeswax", "lump", Vector3(0.05, 0.05, 0.05), p, "Wachs").id)["ok"], str(w.surface(hide.id)["message"]))


# ── W3 ────────────────────────────────────────────

func _w03_unknown() -> void:
	var e := _start(3)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var c: Creature = e["c"]
	var w: WritingSystem = e["w"]
	_knows_proc(e, a)
	var bd := _board(e)
	_written(e, a, bd, {"type": "verfahren", "key": KEY, "result": "gut"})
	var r := _act(e, b, "read_record", bd.id)
	var rec: Dictionary = b.tech["records"][0] if not (b.tech.get("records", []) as Array).is_empty() else {}
	_check("W3 Ein unbekanntes Zeichensystem wird nicht verstanden: B sieht %d Zeichen, versteht %d, lernt kein Verfahren (%s)" % [int(rec.get("total", 0)), int(rec.get("known", 0)), w.record_status(b, rec) if not rec.is_empty() else "-"],
		r["ok"] and int(rec.get("total", 0)) == 5 and int(rec.get("known", -1)) == 0 and (rec["statement"] as Dictionary).is_empty() and not ProceduralKnowledge.knows(b, KEY), str(r["message"]))
	# Zugang: Entfernung, fremde Hand
	c.position = bd.position + Vector3(4.0, 0, 0)
	var far := _act(e, c, "read_record", bd.id)
	_hold(e, a, bd.id)
	bd.position = a.position
	var held := _act(e, b, "read_record", bd.id)
	_hold(e, a, 0)
	_check("W3 Lesen braucht Zugang: zu weit weg („%s“), in fremder Hand („%s“)" % [far["message"], held["message"]], not far["ok"] and not held["ok"])
	# Dunkelheit
	var keep := w.cfg["read"]["min_light"] as float
	w.cfg["read"]["min_light"] = 2.0
	b.position = bd.position + Vector3(0.4, 0, 0)
	var dark := _act(e, b, "read_record", bd.id)
	w.cfg["read"]["min_light"] = keep
	_check("W3 Lesen braucht Licht („%s“)" % dark["message"], not dark["ok"])
	# Nähe: B kennt die Zeichen, steht 40 s neben der Tafel und weiß nichts
	for sid in w.symbols.systems[1]["signs"]:
		LiteracySystem.learn(e["ctx"], c, 1, int(sid), 1.0, "Test", a.id)
	c.position = bd.position + Vector3(-0.4, 0, 0)
	_run(e["life"], 40.0)
	_check("W3 Kein Wissen durch Nähe: C kennt alle Zeichen und steht 40 s neben der Tafel – ohne zu lesen weiß es nichts vom Verfahren",
		not ProceduralKnowledge.knows(c, KEY) and (c.tech.get("records", []) as Array).is_empty())


# ── W4: der geforderte Ablauf ─────────────────────

func _w04_scenario() -> void:
	var e := _start(2)
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var w: WritingSystem = e["w"]
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var p: Vector3 = e["p"]
	_knows_proc(e, a)
	var bd := _board(e)
	_graver(e, a)
	var wr := _act(e, a, "write_record", bd.id, {"statement": {"type": "verfahren", "key": KEY, "result": "gut"}})
	var d := w.docs.doc_on(bd.id)
	_act(e, b, "read_record", bd.id)
	var before := ProceduralKnowledge.level(b, KEY)
	var lessons := 0
	while lessons < 8 and LiteracySystem.share(ctx, b, int(d["sys"])) < 1.0:
		var signs: Array = LiteracySystem.known_signs(ctx, a, int(d["sys"])).filter(func(s): return not LiteracySystem.knows(ctx, b, int(d["sys"]), int(s)))
		var t := _act(e, a, "teach_symbols", b.id, {"sys": int(d["sys"]), "signs": signs.slice(0, 5)})
		if not t["ok"]:
			break
		lessons += 1
	var share := LiteracySystem.share(ctx, b, int(d["sys"]))
	a.health.starvation = 1.0
	_run(life, 2.0)
	var rd := _act(e, b, "read_record", bd.id)
	var lv := ProceduralKnowledge.level(b, KEY)
	_check("W4 A schreibt (%s), B versteht erst nichts („%s“), lernt in %d Stunden %.0f %% der Zeichen; A ist tot (%s); B liest und kennt das Verfahren vom Lesen: Stand „%s“ – nicht „erfolgreich“" % ["ja" if wr["ok"] else "nein", before, lessons, share * 100.0, str(not a.alive), lv],
		wr["ok"] and before == "" and share >= 1.0 and not a.alive and rd["ok"] and lv == "gehört", str(rd["message"]))
	var ent: Dictionary = b.tech["procedures"].get(KEY, {})
	_check("W4 Herkunft „%s“, Quelle ist der tote Autor #%d; Sicherheit nur %.2f" % [ProceduralKnowledge.ORIGIN_LABEL.get(str(ent.get("origin", "")), "?"), a.id, float(ent.get("confidence", 1.0))],
		str(ent.get("origin", "")) == "aufzeichnung" and a.id in ent["heard"]["origins"] and float(ent["confidence"]) < 0.3)
	# Üben ist die vorhandene Option des Entscheiders (TeachingSystem): ohne Fasern in der Nähe gibt es keinen Plan, mit echten Stoffen schon
	_hold(e, b, 0)
	var stick := _piece(life, "wood", "rod", Vector3(0.4, 0.03, 0.03), p + Vector3(0.5, 0, 0.2), "Stiel")
	var head := _piece(life, "stone", "lump", Vector3(0.07, 0.07, 0.07), p + Vector3(0.6, 0, 0.2), "Kopf")
	b.position = p + Vector3(0.5, 0, 0.5)
	for id in [stick.id, head.id]:
		ProceduralKnowledge.see_object(ctx, b, id, 0.5)
	var plan0 := TeachingSystem._practice_plan(b, KEY, ctx)
	var fib := _piece(life, "plant_fiber", "bundle", Vector3(0.3, 0.03, 0.03), p + Vector3(0.55, 0, 0.3), "Fasern")
	ProceduralKnowledge.see_object(ctx, b, fib.id, 0.5)
	var plan := TeachingSystem._practice_plan(b, KEY, ctx)
	var st := ctx.experiments.start(b, plan, ctx) if not plan.is_empty() else {"ok": false, "message": "kein Plan"}
	var n := 0
	while ctx.experiments.active(b) != null and n < 12000:
		if not ctx.executor.running.has(b.id):
			ctx.experiments.advance(b, ctx)
		life.step(DT)
		_feed(b)
		n += 1
	_check("W4 B versucht es: ohne Fasern kein Plan, mit echten Stoffen führt es den Versuch aus; erst jetzt steht der Stand auf „%s“ (Aufzeichnung: %s)" % [ProceduralKnowledge.level(b, KEY), w.record_status(b, b.tech["records"][-1])],
		plan0.is_empty() and st.get("ok", false) and ProceduralKnowledge.level(b, KEY) in ["versucht", "erfolgreich"], str(st.get("message", "")))


# ── W5 ────────────────────────────────────────────

func _w05_false() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var w: WritingSystem = e["w"]
	var ctx: LifeContext = e["ctx"]
	var kg0 := 0.0
	for fid in ctx.foods:
		kg0 += (ctx.foods[fid] as FoodSource).amount_kg
	var n0 := ctx.foods.size()
	var bd := _board(e)
	_written(e, a, bd, {"type": "ort", "what": "nahrung:berry", "pos": [6.0, 6.0]}, {"fid": 0})
	for sid in w.symbols.systems[1]["signs"]:
		LiteracySystem.learn(ctx, b, 1, int(sid), 1.0, "Test", a.id)
	var r := _act(e, b, "read_record", bd.id)
	var hs: Array = b.ai.get("hearsay", [])
	var kg1 := 0.0
	for fid in ctx.foods:
		kg1 += (ctx.foods[fid] as FoodSource).amount_kg
	_check("W5 Eine falsche Ortsangabe ändert die Welt nicht (%d Quellen, %.2f kg vorher und nachher); beim Leser steht sie als ungeprüftes Hörensagen, nicht im Nahrungsgedächtnis" % [ctx.foods.size(), kg1],
		r["ok"] and ctx.foods.size() == n0 and absf(kg1 - kg0) < 0.05 * maxf(1.0, kg0) and hs.size() == 1 and str(hs[0]["status"]) == "ungeprüft" and str(hs[0]["source_kind"]) == "aufzeichnung" and not b.food_memory.has(0), str(hs).left(300))
	# falsches Verfahren: zwei eigene Fehlschläge widersprechen der Aufzeichnung
	var b2 := _board(e, Vector3(0.3, 0, 0.7))
	_written(e, a, b2, {"type": "verfahren", "key": "schlagen:wood:Stiel+Kopf>stone", "result": "gut"})
	for sid in w.symbols.systems[1]["signs"]:
		LiteracySystem.learn(ctx, b, 1, int(sid), 1.0, "Test", a.id)
	b.position = b2.position + Vector3(0.4, 0, 0)
	_act(e, b, "read_record", b2.id)
	var rec: Dictionary = b.tech["records"][-1]
	var s0 := w.record_status(b, rec)
	for i in 2:
		ProceduralKnowledge.record_own(ctx, b, "schlagen:wood:Stiel+Kopf>stone", false, ["wood"], 0, "bricht")
	_check("W5 Bewertet wird nach eigenen Ergebnissen: vorher „%s“, nach zwei eigenen Fehlschlägen „%s“" % [s0, w.record_status(b, rec)], s0 == "ungeprüft" and w.record_status(b, rec).begins_with("widersprochen"))


# ── W6, W7 ────────────────────────────────────────

func _w06_copies() -> void:
	var e := _start(3)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var c: Creature = e["c"]
	var w: WritingSystem = e["w"]
	var ctx: LifeContext = e["ctx"]
	_knows_proc(e, a)
	var b1 := _board(e)
	_written(e, a, b1, {"type": "verfahren", "key": KEY, "result": "gut"})
	for cr in [b, c]:
		for sid in w.symbols.systems[1]["signs"]:
			LiteracySystem.learn(ctx, cr, 1, int(sid), 1.0, "Test", a.id)
	b.position = b1.position + Vector3(0.2, 0, 0.3)
	_graver(e, b)
	var none := _act(e, b, "copy_record", b1.id, {"to": 0})
	w.cfg["copy"]["p_known"] = 0.0
	var prev := b1
	var last: Dictionary = {}
	var pieces0 := ctx.material_pieces.size()
	var ok := true
	for i in 3:
		var nb := _board(e, Vector3(0.1 + 0.05 * float(i), 0, 0.5))
		var r := _act(e, b, "copy_record", prev.id, {"to": nb.id})
		ok = ok and r["ok"]
		last = w.docs.doc_on(nb.id)
		prev = nb
	w.cfg["copy"]["p_known"] = 0.004
	_check("W6 Abschreiben braucht einen eigenen Träger („%s“); drei Abschriften nacheinander kosten drei Tafeln und Späne, sonst entsteht nichts" % none["message"], not none["ok"] and ok and ctx.material_pieces.size() <= pieces0 + 3 + 3)
	var ch := w.docs.source_chain(last) if not last.is_empty() else []
	_check("W6 Die dritte Abschrift führt über %d Stufen zur Ursprungsaufzeichnung #%d von A (#%d)" % [ch.size(), int(last["origin"]["doc"]), int(last["origin"]["author"])],
		ch.size() == 4 and int(ch[-1]["doc"]) == int(last["origin"]["doc"]) and int(last["origin"]["author"]) == a.id)
	c.position = b1.position + Vector3(0.25, 0, 0.2)
	for d in w.docs.open_docs():
		_act(e, c, "read_record", int(d["carriers"][0]["piece"]))
	var h: Dictionary = c.tech["procedures"].get(KEY, {"heard": {"count": 0, "origins": []}, "confidence": 0.0})
	var notes_n := (c.tech["records"] as Array).filter(func(r): return str(r["note"]).contains("kein unabhängiger Beleg")).size()
	_check("W6 C liest das Original und drei Abschriften: %d-mal gelesen, aber EINE Quelle; %d Vermerke „gleicher Ursprung“; Sicherheit %.2f" % [int(h["heard"]["count"]), notes_n, float(h["confidence"])],
		int(h["heard"]["count"]) == 4 and (h["heard"]["origins"] as Array).size() == 1 and notes_n >= 3)


func _w07_errors() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var w: WritingSystem = e["w"]
	var ctx: LifeContext = e["ctx"]
	_knows_proc(e, a)
	var bd := _board(e, Vector3(0, 0, 0.4), Vector3(0.5, 0.02, 0.4))
	_written(e, a, bd, {"type": "zahl", "what": "stoff:wood", "n": 6})
	var s: Dictionary = w.docs.doc_on(bd.id)["sections"][0]
	var kinds := {}
	var changed := 0
	var silent := 0
	var total := 0
	for i in 400:
		var t := CopyingSystem.transcribe(ctx, b, 1, s)
		total += (s["tokens"] as Array).size()
		for er in t["errors"]:
			kinds[str(er["kind"])] = int(kinds.get(str(er["kind"]), 0)) + 1
		if t["tokens"] != s["tokens"]:
			changed += 1
			if (t["errors"] as Array).is_empty():
				silent += 1
	var n_err := 0
	for k in kinds:
		n_err += int(kinds[k])
	var rate := float(n_err) / float(total)
	_check("W7 Wer die Schrift nicht kennt, irrt beim Nachmalen in %.1f %% der Zeichen (Vorgabe 3 %%); nur benannte Arten (%s), jede Änderung steht im Protokoll" % [rate * 100.0, str(kinds)],
		rate > 0.015 and rate < 0.05 and silent == 0 and changed > 0 and kinds.keys().all(func(k): return k in ["ausgelassen", "verwechselt", "menge"]))
	# Eine veränderte Menge ergibt eine andere Aussage – und die Abschrift sagt nicht, dass sie falsch ist
	var m: Array = []
	for t in s["tokens"]:
		m.append(w.symbols.meaning(1, int(t)))
	var st7 := DocumentContent.decode("zahl", "", m + ["zahl:1"])
	var st_gap := DocumentContent.decode("verfahren", ":>", ["tun:schlagen", "", "teil:copper", "gut"])
	_check("W7 Ein Strich zu viel macht aus 6 eine %d; fehlt ein Zeichen, gibt es keine Aussage (nichts wird ergänzt)" % int(st7.get("n", 0)), int(st7["n"]) == 7 and st_gap.is_empty())


# ── W8, W9 ────────────────────────────────────────

func _w08_damage() -> void:
	var e := _start(1)
	var a: Creature = e["a"]
	var w: WritingSystem = e["w"]
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var bd := _board(e, Vector3(0, 0, 0.4), Vector3(0.5, 0.02, 0.3))
	_written(e, a, bd, {"type": "zahl", "what": "stoff:wood", "n": 5})
	_written(e, a, bd, {"type": "zahl", "what": "stoff:stone", "n": 5})
	var d := w.docs.doc_on(bd.id)
	var s0: Dictionary = d["sections"][0]
	var s1: Dictionary = d["sections"][1]
	# Schaden an einer Stelle: nur die Zeichen dort leiden
	w.docs._hurt(d, 0, 1.0, 0.0, float(int(s0["at"]) + 2) / float(int(d["carriers"][0]["cap"])))
	var lost0 := range((s0["tokens"] as Array).size()).filter(func(i): return not DocumentSystem.token_legible(ctx, s0, i)).size()
	_check("W8 Beschädigung trifft die betroffene Stelle: %d Zeichen des ersten Abschnitts unleserlich, der zweite bleibt ganz lesbar" % lost0,
		lost0 == 2 and range((s1["tokens"] as Array).size()).all(func(i): return DocumentSystem.token_legible(ctx, s1, i)))
	var u := w.understand(a, d, s0)
	_check("W8 Selbst der Autor kann das Fehlende nicht lesen; es wird nicht ergänzt (%d von %d Zeichen, keine Aussage)" % [int(u["known"]), int(u["total"])], int(u["known"]) == int(u["total"]) - 2 and (u["statement"] as Dictionary).is_empty())
	# Abschaben löscht (kleine Tafel: die ganze Fläche muss tiefer als die Rillen weg)
	var sb := _board(e, Vector3(0.2, 0, 0.5), Vector3(0.13, 0.03, 0.09))
	_written(e, a, sb, {"type": "zahl", "what": "stoff:wood", "n": 3})
	var sd := w.docs.doc_on(sb.id)
	var scraper := _piece(life, "flint", "flake", Vector3(0.06, 0.012, 0.04), a.position, "Kratzer")
	scraper.lithic = {"kind": "flake", "edges": [{"name": "links", "len_m": 0.05, "angle_deg": 68.0, "retouch": 4, "faces": []}], "tip_deg": 0.0}
	var kg0 := sb.mass_kg
	var secs := 0
	while secs < 6000 and w.docs.legibility(sd) > 0.0:
		var wk := AbrasionSystem.work(ctx, "scrape", scraper, sb, 5.0, 60.0, {}, a.id)
		w.docs.damage_step(5.0)
		secs += 5
		if not wk["ok"]:
			notes.append("Schaben: " + str(wk.get("message", "")))
			break
	_check("W8 Wer die Fläche tiefer abschabt als die Rillen, löscht die Schrift (%.0f g in %d s; Lesbarkeit %.0f %%)" % [(kg0 - sb.mass_kg) * 1000.0, secs, w.docs.legibility(sd) * 100.0], w.docs.legibility(sd) <= 0.0 and secs > 60)
	# Wachstafel: verläuft in der Wärme, lässt sich glätten und wieder beschreiben
	var wb := _board(e, Vector3(0.3, 0, 0.4), Vector3(0.24, 0.015, 0.16))
	var wx := _piece(life, "beeswax", "lump", Vector3(0.07, 0.07, 0.07), wb.position, "Wachs")
	_set_energy(life, wx, wx.mass_kg * wx.material().enthalpy_from_temperature(325.0, 0.0))
	var ct := WaxCraft.coat_tablet(ctx, a, wb.id, wx.id)
	_set_energy(life, wx, wx.mass_kg * wx.material().enthalpy_from_temperature(293.15, 0.0))
	var pen := _piece(life, "wood", "rod", Vector3(0.15, 0.008, 0.008), a.position, "Griffel")
	_hold(e, a, pen.id)
	a.position = wb.position + Vector3(0.3, 0, 0)
	var r1 := _act(e, a, "write_record", int(ct.get("id", 0)), {"statement": {"type": "zahl", "what": "stoff:wood", "n": 3}})
	var wd := w.docs.doc_on(int(ct.get("id", 0)))
	var free0 := w.docs.free_places(wd, 0) if not wd.is_empty() else -1
	var sm := _act(e, a, "mark_surface", int(ct.get("id", 0)), {"smooth": true})
	var free1 := w.docs.free_places(wd, 0) if not wd.is_empty() else -1
	var r2 := _act(e, a, "write_record", int(ct.get("id", 0)), {"statement": {"type": "zahl", "what": "stoff:wood", "n": 4}})
	_set_energy(life, wx, wx.mass_kg * wx.material().enthalpy_from_temperature(341.0, 0.0))
	w.docs.damage_step(5.0)
	_check("W8 Wachstafel: beschrieben, geglättet (freie Plätze %d → %d), neu beschrieben; geschmolzenes Wachs verliert die Schrift (%.0f %%)" % [free0, free1, w.docs.legibility(wd) * 100.0 if not wd.is_empty() else -1.0],
		ct["ok"] and r1["ok"] and sm["ok"] and free1 > free0 and r2["ok"] and w.docs.legibility(wd) <= 0.0, "%s / %s / %s" % [str(ct.get("message", "")), r1["message"], sm["message"]])


func _w09_split() -> void:
	var e := _start(1)
	var a: Creature = e["a"]
	var w: WritingSystem = e["w"]
	var ctx: LifeContext = e["ctx"]
	_knows_proc(e, a)
	var bd := _board(e, Vector3(0, 0, 0.4), Vector3(0.3, 0.02, 0.06))
	_written(e, a, bd, {"type": "verfahren", "key": KEY, "result": "gut"})
	var d := w.docs.doc_on(bd.id)
	var before: Array = (d["sections"][0]["tokens"] as Array).duplicate()
	var cap := int(d["carriers"][0]["cap"])
	var sp := AbrasionSystem.split_piece(ctx, bd, 3.0 / float(cap))
	var after: Array = []
	for s in d["sections"]:
		after.append_array(s["tokens"])
	var full := (d["sections"] as Array).filter(func(s): return (s["tokens"] as Array).size() == before.size()).size()
	_check("W9 Tafel durchgeschnitten: %d Zeichen vorher, %d nachher auf %d Bruchstücken – keins doppelt, kein Teil trägt alles; der Inhalt eines Teils ergibt keine Aussage" % [before.size(), after.size(), (d["sections"] as Array).size()],
		sp["ok"] and after == before and (d["sections"] as Array).size() == 2 and full == 0 and (w.understand(a, d, d["sections"][0])["statement"] as Dictionary).is_empty() and w.docs.audit().is_empty(), str(w.docs.audit()))
	# Zerbrechen einer gebrannten Tafel
	var t := _board(e, Vector3(0.3, 0, 0.5), Vector3(0.24, 0.02, 0.14), "earthenware")
	_written(e, a, t, {"type": "zahl", "what": "stoff:wood", "n": 6})
	var d2 := w.docs.doc_on(t.id)
	var n2: int = (d2["sections"][0]["tokens"] as Array).size()
	var fr := MaterialProcessSystem.fracture_piece(ctx, t)
	var n3 := 0
	for s in d2["sections"]:
		n3 += (s["tokens"] as Array).size()
	_check("W9 Zerbrochene Tontafel (%d Stücke): %d Zeichen, zusammen weiterhin %d; jedes liegt auf genau einem Bruchstück" % [(fr["fragment_ids"] as Array).size(), n2, n3], n3 == n2 and w.docs.audit().is_empty(), str(w.docs.audit()))
	# ein Bruchstück geht verloren: sein Inhalt ist weg und kommt nicht wieder
	var gone := int(d["carriers"][1]["piece"])
	ConstructionSystem.remove_piece(ctx, gone)
	w.docs.damage_step(5.0)
	var left := 0
	for s in d["sections"]:
		left += (s["tokens"] as Array).size()
	_check("W9 Verlorenes Bruchstück: noch %d von %d Zeichen, der Rest ist auch in den Daten fort" % [left, before.size()], left == 3 and int(d["carriers"][1]["piece"]) == 0)


# ── W10 ───────────────────────────────────────────

func _w10_book() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var w: WritingSystem = e["w"]
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var pages: Array = []
	var mass := 0.0
	for i in 3:
		var bd := _board(e, Vector3(0.1 * float(i), 0, 0.3), Vector3(0.2, 0.01, 0.14))
		_written(e, a, bd, {"type": "zahl", "what": "stoff:wood", "n": i + 2})
		pages.append(bd.id)
	var cord := _piece(life, "plant_fiber", "cord", Vector3(0.6, 0.004, 0.004), e["p"], "Schnur")
	cord.lithic = {"kind": "cord", "length_m": 0.6, "break_n": 80.0}
	var no_hole := _act(e, a, "bind_book", int(pages[0]), {"pages": pages, "cord": cord.id})
	for pid in pages:
		(ctx.material_pieces[pid] as MaterialPiece).lithic["holes"] = 1
		mass += (ctx.material_pieces[pid] as MaterialPiece).mass_kg
	mass += cord.mass_kg
	var r := _act(e, a, "bind_book", int(pages[0]), {"pages": pages, "cord": cord.id})
	var d := w.docs.doc_on(int(pages[0]))
	var aid := ConstructionSystem.top_id(ctx, int(pages[0]))
	var order: Array = (d.get("sections", []) as Array).map(func(s): return int(s["statement"]["n"]))
	_check("W10 Buch aus drei Tafeln: ohne Loch geht es nicht („%s“); gebunden wiegt es so viel wie seine Teile (%.3f kg), Seiten in Reihenfolge %s, eine Aufzeichnung statt drei" % [no_hole["message"], ConstructionSystem.mass_of(ctx, aid), str(order)],
		not no_hole["ok"] and r["ok"] and absf(ConstructionSystem.mass_of(ctx, aid) - mass) < 1e-9 and order == [2, 3, 4] and w.docs.open_docs().size() == 1 and w.docs.audit().is_empty() and str(d["kind"]) == "tafelbuch", str(r["message"]) + str(w.docs.audit()))
	for sid in w.symbols.systems[1]["signs"]:
		LiteracySystem.learn(ctx, b, 1, int(sid), 1.0, "Test", a.id)
	b.position = (ctx.position_of(aid) as Vector3) + Vector3(0.3, 0, 0)
	var rd := _act(e, b, "read_record", aid)
	var n1 := (b.tech["records"] as Array).size()
	# Buch gelöst, die mittlere Seite wird fortgetragen
	ConstructionSystem.dissolve(ctx, aid, "Testaufbau: Schnur gelöst", false)
	(ctx.material_pieces[int(pages[1])] as MaterialPiece).position = Vector3(2.0, 0, 2.0)
	b.tech["records"] = []
	var rd2 := _act(e, b, "read_record", int(pages[0]))
	var got: Array = (b.tech["records"] as Array).map(func(x): return int(x["statement"].get("n", 0)))
	_check("W10 Gelesen werden alle drei Seiten (%d); fehlt die mittlere, sind nur %s zu lesen" % [n1, str(got)], rd["ok"] and n1 == 3 and rd2["ok"] and got == [2, 4], str(rd2["message"]))


# ── W11 ───────────────────────────────────────────

func _w11_teaching() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var w: WritingSystem = e["w"]
	var ctx: LifeContext = e["ctx"]
	_knows_proc(e, a)
	var bd := _board(e)
	_written(e, a, bd, {"type": "verfahren", "key": KEY, "result": "gut"})
	var r0 := _act(e, b, "teach_symbols", a.id, {"sys": 1, "signs": [1, 2]})
	var r1 := _act(e, a, "teach_symbols", b.id, {"sys": 1, "signs": [1, 2, 3]})
	var ls: Dictionary = (a.tech["sign_lessons"] as Dictionary).get(str(b.id), {})
	_check("W11 Wer die Zeichen nicht kennt, kann sie nicht lehren („%s“); eine Stunde kostet %.0f s und bringt B auf %.0f %% bei Zeichen 1 – nicht sofort alles" % [r0["message"], r1["s"], LiteracySystem.conf(ctx, b, 1, 1) * 100.0],
		not r0["ok"] and r1["ok"] and float(r1["s"]) >= 15.0 and LiteracySystem.conf(ctx, b, 1, 1) > 0.2 and LiteracySystem.conf(ctx, b, 1, 1) < 0.9)
	_check("W11 Der Lehrer weiß vom Lernerfolg nur, was er abfragt: %d gefragt, %d richtig" % [int(ls.get("asked", 0)), int(ls.get("right", 0))], int(ls.get("asked", 0)) == 3)
	var c0 := LiteracySystem.conf(ctx, b, 1, 5)
	a.position = bd.position + Vector3(0.3, 0, 0)
	b.position = bd.position + Vector3(-0.5, 0, 0)
	var r2 := _act(e, a, "demonstrate_from_record", b.id, {"record": bd.id})
	_check("W11 Gemeinsam lesen: B hört das Verfahren (Stand „%s“), sieht dabei die Zeichen (%.2f → %.2f) und bekommt eine Vorführung angeboten (%d)" % [ProceduralKnowledge.level(b, KEY), c0, LiteracySystem.conf(ctx, b, 1, 5), (b.tech["offers"] as Array).size()],
		r2["ok"] and ProceduralKnowledge.level(b, KEY) == "gehört" and LiteracySystem.conf(ctx, b, 1, 5) > c0 and (b.tech["offers"] as Array).size() == 1, str(r2["message"]))
	w.cfg["literacy"]["half_life_days"] = 0.0001
	_run(e["life"], 5.0)
	_check("W11 Ungeübtes verblasst (hier mit sehr kurzer Halbwertszeit geprüft)", LiteracySystem.known_signs(ctx, b, 1).is_empty())
	w.cfg["literacy"]["half_life_days"] = 90.0


# ── W12 ───────────────────────────────────────────

func _w12_collection() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var w: WritingSystem = e["w"]
	var ctx: LifeContext = e["ctx"]
	var p: Vector3 = e["p"]
	var sp := StorageSystem.create(ctx, p + Vector3(0.6, 0, 0.6), Vector2(1.0, 1.0), "Archiv", "test", a.id)
	var ids: Array = []
	for i in 3:
		var bd := _board(e, Vector3(0.1 * float(i), 0, 0.3), Vector3(0.2, 0.01, 0.14))
		_written(e, a, bd, {"type": "zahl", "what": "stoff:wood", "n": i + 2})
		ids.append(bd.id)
	a.position = sp.position + Vector3(0.6, 0, 0)
	_hold(e, a, 0)
	var r0 := _act(e, a, "organize_collection", sp.id)
	for pid in ids:
		StorageSystem.put_in(ctx, sp, ctx.material_pieces[pid], StorageSystem.free_slot(ctx, sp), a.id)
	var r1 := _act(e, a, "organize_collection", sp.id)
	var c := w.collections.at_storage(sp.id)
	_check("W12 Sammlung entsteht aus wirklichen Aufzeichnungen an einem Lagerplatz: leer nicht („%s“), mit drei Tafeln ja; A kennt die Ordnung, B nicht" % r0["message"],
		not r0["ok"] and r1["ok"] and not c.is_empty() and w.collections.docs_at(sp.id).size() == 3 and (a.tech["collections"] as Dictionary).size() == 1 and not b.tech.has("collections"), str(r1["message"]))
	var cat := w.collections.catalog_statement(a, c)
	StorageSystem.take_out(ctx, ctx.material_pieces[int(ids[0])], b.id)
	(ctx.material_pieces[int(ids[0])] as MaterialPiece).position = Vector3(2, 0, 2)
	_check("W12 Das Verzeichnis nennt %d Aufzeichnungen, am Ort liegen nur noch %d – es ist veraltet und bleibt es" % [(cat["docs"] as Array).size(), w.collections.docs_at(sp.id).size()], (cat["docs"] as Array).size() == 3 and w.collections.docs_at(sp.id).size() == 2)
	c["access"] = "gruppe"
	c["group"] = 77
	_check("W12 Zugangsregel: Mitglied darf, Fremder nicht – aber nichts hindert ihn körperlich", w.collections.may_use(a, c) and not w.collections.may_use(b, c) and w.surface(int(ids[1]))["ok"])
	ctx.storages.erase(sp.id)
	w.collections.prune()
	_check("W12 Ohne Lagerplatz endet die Sammlung", w.collections.items.is_empty())


# ── W13 ───────────────────────────────────────────

func _w13_lost_script() -> void:
	var e := _start(3)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var w: WritingSystem = e["w"]
	var ctx: LifeContext = e["ctx"]
	_knows_proc(e, a)
	var b1 := _board(e)
	var b2 := _board(e, Vector3(0.3, 0, 0.4))
	_written(e, a, b1, {"type": "verfahren", "key": KEY, "result": "gut"})
	_written(e, a, b2, {"type": "verfahren", "key": KEY, "result": "gut"})
	a.health.starvation = 1.0
	_run(e["life"], 2.0)
	_check("W13 Mit dem letzten Kundigen geht die Schrift verloren (%s)" % str(w.lost_scripts()), w.lost_scripts() == [1] and not a.alive)
	# B kennt das Verfahren aus eigener Erfahrung und alle Zeichen bis auf eins
	_knows_proc(e, b)
	var s: Dictionary = w.docs.doc_on(b1.id)["sections"][0]
	var hidden := int(s["tokens"][3])
	for t in s["tokens"]:
		if int(t) != hidden:
			LiteracySystem.learn(ctx, b, 1, int(t), 1.0, "Test", 0)
	var d1 := LiteracySystem.decipher(ctx, b, 1, s)
	var c1 := LiteracySystem.conf(ctx, b, 1, hidden)
	var d2 := LiteracySystem.decipher(ctx, b, 1, w.docs.doc_on(b2.id)["sections"][0])
	var c2 := LiteracySystem.conf(ctx, b, 1, hidden)
	_check("W13 Entschlüsseln in Schritten: ein Beleg gibt eine Vermutung (%s, %.0f %%, noch nicht verstanden), der zweite reicht (%.0f %%)" % [str(d1["message"]), c1 * 100.0, c2 * 100.0],
		d1["ok"] and d2["ok"] and c1 < 0.5 and c2 >= 0.5)
	var cc: Creature = e["c"]
	var d3 := LiteracySystem.decipher(ctx, cc, 1, s)
	_check("W13 Ohne bekannte Zeichen gibt es keinen Ansatz („%s“); das Sprachmodell wird dafür nie gefragt" % d3["message"], not d3["ok"])
	# Vergleich: derselbe Inhalt in einer zweiten Schrift
	var x2 := w.symbols.create(cc.id, 0.0)
	var toks: Array = []
	for t in s["tokens"]:
		var m := w.symbols.meaning(1, int(t))
		var f := w.symbols.find(x2, m)
		toks.append(int(f[0]) if not f.is_empty() else w.symbols.coin(x2, m, cc, 0.0, w.cfg["signs"]))
	var s2 := {"type": "verfahren", "fmt": s["fmt"], "tokens": toks, "legible": toks.map(func(_x): return 1.0)}
	var cm := LiteracySystem.compare(ctx, b, 1, s, x2, s2)
	_check("W13 Vergleich zweier Aufzeichnungen desselben Inhalts ordnet %d fremde Zeichen zu, unsicher (%.0f %%)" % [int(cm["signs"]), LiteracySystem.conf(ctx, b, x2, int(toks[0])) * 100.0], cm["ok"] and int(cm["signs"]) >= 5 and LiteracySystem.conf(ctx, b, x2, int(toks[0])) < 0.5)
	# gleiche Form, andere Bedeutung
	w.symbols.systems[x2]["signs"][int(toks[1])]["form"] = int(w.symbols.sign_of(1, int(s["tokens"][0]))["form"])
	_check("W13 Dieselbe Form bedeutet in zwei Schriften Verschiedenes („%s“ / „%s“); eine globale Bedeutung gibt es nicht" % [w.symbols.meaning(1, int(s["tokens"][0])), w.symbols.meaning(x2, int(toks[1]))],
		w.symbols.meaning(1, int(s["tokens"][0])) != w.symbols.meaning(x2, int(toks[1])))


# ── W14 bis W17 ───────────────────────────────────

func _w14_numbers() -> void:
	var ok := true
	for n in [0, 1, 4, 5, 7, 13, 27, 68, 144]:
		for b in [[1], [1, 5], [1, 5, 10], [1, 10, 100]]:
			ok = ok and SymbolSystem.number_value(SymbolSystem.number_meanings(n, b)) == n
	_check("W14 Zahlen gehen in jeder Schreibweise hin und zurück; 27 braucht %d Striche, mit Zeichen für 5 und 10 nur %d" % [SymbolSystem.number_meanings(27, [1]).size(), SymbolSystem.number_meanings(27, [1, 5, 10]).size()],
		ok and SymbolSystem.number_meanings(27, [1]).size() == 27 and SymbolSystem.number_meanings(27, [1, 5, 10]).size() == 5)
	var e := _start(1)
	var a: Creature = e["a"]
	var w: WritingSystem = e["w"]
	var bd := _board(e, Vector3(0, 0, 0.4), Vector3(0.5, 0.02, 0.4))
	_written(e, a, bd, {"type": "zahl", "what": "stoff:wood", "n": 4})
	var b1 := LiteracySystem.bundles(e["ctx"], a, 1)
	var d := _written(e, a, bd, {"type": "zahl", "what": "stoff:stone", "n": 23})
	var b2 := LiteracySystem.bundles(e["ctx"], a, 1)
	_check("W14 Erst die größere Menge bringt ein Bündelzeichen hervor: bei 4 kannte A %s, bei 23 %s (%d Zeichen statt 24)" % [str(b1), str(b2), (d["sections"][1]["tokens"] as Array).size()],
		b1 == [1] and b2.size() == 2 and (d["sections"][1]["tokens"] as Array).size() < 12 and int(w.understand(a, d, d["sections"][1])["statement"]["n"]) == 23)


func _w15_ruler() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var p: Vector3 = e["p"]
	_graver(e, a)
	var rod := _piece(life, "wood", "rod", Vector3(1.0, 0.02, 0.02), p + Vector3(0.2, 0, 0.3), "Stab")
	var r := _act(e, a, "make_ruler", rod.id)
	var u := float(rod.lithic.get("ruler", {}).get("unit_m", 0.0))
	var rod2 := _piece(life, "wood", "rod", Vector3(1.0, 0.02, 0.02), p + Vector3(0.5, 0, 0.3), "Stab 2")
	b.position = rod2.position + Vector3(0.2, 0, 0)
	_graver(e, b)
	_act(e, b, "make_ruler", rod2.id, {"template": rod.id})
	var u2 := float(rod2.lithic.get("ruler", {}).get("unit_m", 0.0))
	_check("W15 Messstab: Einheit %.3f m vom Unterarm des Erbauers (#%d); die übernommene Einheit weicht um %.2f %% ab" % [u, a.id, absf(u2 / maxf(u, 1e-6) - 1.0) * 100.0],
		r["ok"] and absf(u - a.body_height_m() * 0.25) < 1e-6 and absf(u2 / u - 1.0) < 0.03 and int(rod2.lithic["ruler"]["by"]) == a.id, str(r["message"]))
	_hold(e, a, rod.id)
	var worst := 0.0
	for l in [0.31, 0.52, 0.77, 1.43]:
		var o := _piece(life, "wood", "rod", Vector3(l, 0.03, 0.03), p + Vector3(0.1, 0, 0.5), "Ding")
		var m := _act(e, a, "measure_length", o.id)
		if m["ok"]:
			worst = maxf(worst, absf(float(a.tech["measured"][str(o.id)]["halves"]) * 0.5 * u - l))
		else:
			worst = 9.0
	_check("W15 Messen auf halbe Einheiten: größter Fehler %.3f m (höchstens eine Vierteleinheit, %.3f m)" % [worst, u * 0.25], worst <= u * 0.25 + 1e-9)


func _w16_balance() -> void:
	var e := _start(1)
	var a: Creature = e["a"]
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var w: WritingSystem = e["w"]
	var p: Vector3 = e["p"]
	var beam := _piece(life, "wood", "rod", Vector3(0.6, 0.02, 0.02), p + Vector3(0.2, 0, 0.3), "Balken")
	var cord := _piece(life, "plant_fiber", "cord", Vector3(1.0, 0.004, 0.004), p + Vector3(0.2, 0, 0.35), "Schnur")
	cord.lithic = {"kind": "cord", "length_m": 1.0, "break_n": 100.0}
	var pans: Array = []
	for i in 2:
		var pn := _piece(life, "plant_fiber", "mat", Vector3(0.15, 0.15, 0.004), p + Vector3(0.3, 0, 0.3 + 0.05 * float(i)), "Schale")
		pn.lithic = {"kind": "mat"}
		pans.append(pn.id)
	var r := _act(e, a, "build_balance", beam.id, {"cord": cord.id, "pans": pans})
	var bal := ConstructionSystem.top_id(ctx, beam.id)
	var cn := w.measures.balance_of(bal)
	cn["arm_l_m"] = 0.3
	cn["arm_r_m"] = 0.3
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var wrong := 0
	var even := 0
	var res := 0.0
	for i in 200:
		var l := rng.randf_range(0.05, 1.5)
		var rr := l * rng.randf_range(0.9, 1.1)
		var o := w.measures.weigh(a, bal, l, rr)
		res = float(o["friction_nm"]) / 9.81 / 0.3
		if int(o["side"]) == 0:
			even += 1
			if absf(l - rr) > res * 1.0001:
				wrong += 1
		elif (int(o["side"]) == -1) != (l > rr):
			wrong += 1
	_check("W16 Balkenwaage (%s): 200 zufällige Paare, %d falsch, %d unter der Reibung (Auflösung zuletzt %.1f g)" % ["gebaut" if r["ok"] else r["message"], wrong, even, res * 1000.0], r["ok"] and wrong == 0 and even < 60)
	# falsche Waage: ungleiche Arme
	cn["arm_l_m"] = 0.32
	cn["arm_r_m"] = 0.28
	var s1 := _piece(life, "stone", "lump", Vector3(0.08, 0.08, 0.08), p + Vector3(0.4, 0, 0.3), "Stein 1")
	var s2 := _piece(life, "stone", "lump", Vector3(0.081, 0.081, 0.081), p + Vector3(0.45, 0, 0.3), "Stein 2")
	a.position = (ctx.position_of(bal) as Vector3) + Vector3(0.3, 0, 0)
	s1.position = a.position
	s2.position = a.position
	var f := _act(e, a, "weigh_items", bal, {"a": s1.id, "b": s2.id})
	_check("W16 Eine Waage mit ungleichen Armen verrät sich beim Vertauschen („%s“)" % f["message"], f["ok"] and not bool(a.tech["weighed"]["%d:%d" % [s1.id, s2.id]]["fair"]))
	cn["arm_l_m"] = 0.3
	cn["arm_r_m"] = 0.3
	var g := _act(e, a, "weigh_items", bal, {"a": s1.id, "b": s2.id})
	var unit := _piece(life, "stone", "lump", Vector3(0.03, 0.03, 0.03), a.position, "Gewicht")
	var c := w.measures.count_weights(a, bal, s1.id, unit.id)
	_check("W16 Die gerechte Waage nennt den schwereren Stein (#%d); er wiegt %d Gewichtssteine auf (wirklich %.2f)" % [int(a.tech["weighed"]["%d:%d" % [s1.id, s2.id]]["heavier"]), int(c.get("n", 0)), s1.mass_kg / unit.mass_kg],
		g["ok"] and int(a.tech["weighed"]["%d:%d" % [s1.id, s2.id]]["heavier"]) == s2.id and c["ok"] and absf(float(int(c["n"])) - ceilf(s1.mass_kg / unit.mass_kg - 0.2)) <= 1.0)


func _w17_calendar() -> void:
	var life := _env()
	life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	var w: WritingSystem = ctx.writing
	var ids := _ids(life)
	var a: Creature = ctx.creatures[int(ids[0])]
	var b: Creature = ctx.creatures[int(ids[1])]
	var sky: SkyModel = ctx.day_night.sky
	for day in 40:
		var moon := sky.moon_illumination(sky.moon_phase(float(day) + 0.0))
		w.measures.notch_day(a, day, moon)
		if day % 5 != 3:                       # B vergisst jeden fünften Tag
			w.measures.notch_day(b, day, moon)
	var ca: Dictionary = (a.tech.get("calendar", {}) as Dictionary).get("mond:voll", {})
	var cb: Dictionary = (b.tech.get("calendar", {}) as Dictionary).get("mond:voll", {})
	_check("W17 A kerbt jeden Tag und sieht jeden Vollmond: „alle %d Tage“ = Himmelsmodell (%.0f Tage)" % [int(ca.get("days", 0)), sky.moon_period_days], int(ca.get("days", 0)) == int(roundf(sky.moon_period_days)) and str(ca["src"]) == "beobachtet")
	_check("W17 B vergisst Tage: sein Kalender sagt „alle %d Tage“ – falsch, und er bleibt falsch" % int(cb.get("days", 0)), int(cb.get("days", 0)) != 0 and int(cb.get("days", 0)) != int(roundf(sky.moon_period_days)))
	w.measures.learn_calendar(a, "mond:voll", 6, "gelesen", 99)
	_check("W17 Eine gelesene andere Angabe verdrängt die eigene Beobachtung nicht (Widerspruch vermerkt: Aufzeichnung #%d)" % int(a.tech["calendar"]["mond:voll"].get("contradicted_by", 0)), int(a.tech["calendar"]["mond:voll"]["days"]) == int(ca["days"]) and int(a.tech["calendar"]["mond:voll"]["contradicted_by"]) == 99)


# ── W18, W19 ──────────────────────────────────────

func _vessel(e: Dictionary, l: float, off: Vector3) -> MaterialPiece:
	var v := _fired(e["life"], e["a"], "gefaess", "wulst", 2.2, (e["p"] as Vector3) + off)
	_water(e["life"], v.id, l)
	return v


func _w18_paper() -> void:
	var e := _start(1)
	var a: Creature = e["a"]
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var w: WritingSystem = e["w"]
	var p: Vector3 = e["p"]
	var v := _vessel(e, 3.0, Vector3(0.3, 0, 0.3))
	var fib := _piece(life, "plant_fiber", "bundle", Vector3(0.3, 0.02, 0.02), p + Vector3(0.3, 0, 0.1), "Fasern")
	fib.lithic = {"kind": "fiber", "quality": 0.6, "from": "gras"}
	var dry0 := fib.mass_kg
	var net := _piece(life, "plant_fiber", "net", Vector3(0.3, 0.25, 0.004), p + Vector3(0.2, 0, 0.2), "Sieb")
	net.lithic = {"kind": "net"}
	var early := _act(e, a, "beat_pulp", fib.id)
	var r1 := _act(e, a, "soak_fibers", fib.id)
	var water0 := float(ctx.farm.water_in[v.id])
	_check("W18 Einweichen: trockene Fasern lassen sich nicht zerstampfen („%s“); sie nehmen %.0f g Wasser aus dem Gefäß auf" % [early["message"], (fib.mass_kg - dry0) * 1000.0],
		not early["ok"] and r1["ok"] and absf((fib.mass_kg - dry0) - 2.0 * dry0) < 1e-9 and absf(water0 - (3.0 - 2.0 * dry0)) < 1e-9, str(r1["message"]))
	fib.lithic["soak_t"] = ctx.now() - 6.1 * 25.0      # sechs Spielstunden später
	var stone := _piece(life, "stone", "lump", Vector3(0.08, 0.08, 0.08), p, "Stampfer")
	_hold(e, a, stone.id)
	var r2 := _act(e, a, "beat_pulp", fib.id, {}, 900.0)
	_hold(e, a, 0)
	var r3 := _act(e, a, "form_sheet", fib.id, {"mould": net.id, "gsm": 100.0})
	var sh: MaterialPiece = null
	for id in ctx.material_pieces:
		if (ctx.material_pieces[id] as MaterialPiece).material_id == "paper":
			sh = ctx.material_pieces[id]
	if sh == null:
		_check("W18 Blatt geschöpft", false, "%s / %s" % [r2["message"], r3["message"]])
		return
	var wet_no := w.surface(sh.id)
	var str_wet := w.paper.strength_n_m(sh)
	var heavy := _piece(life, "stone", "block", Vector3(0.15, 0.12, 0.12), p + Vector3(0.2, 0, 0.1), "Pressstein")
	sh.position = p + Vector3(0.2, 0, 0.15)
	var r4 := _act(e, a, "press_sheet", sh.id, {"stone": heavy.id})
	var t := 0.0
	while PaperSystem.wetness(ctx, sh) > 0.08 and t < 900.0:
		_run(life, 25.0)
		t += 25.0
	_check("W18 Stampfen (%.0f s), schöpfen, pressen, trocknen (%.0f s): ein Blatt von %.0f × %.0f cm mit %.0f g/m²; nass hält es %.0f, trocken %.0f N je Meter; nass nicht beschreibbar" % [r2["s"], t, sh.dims_m.x * 100.0, sh.dims_m.y * 100.0, float(sh.lithic["gsm"]), str_wet, w.paper.strength_n_m(sh)],
		r2["ok"] and r3["ok"] and r4["ok"] and not wet_no["ok"] and w.surface(sh.id)["ok"] and w.paper.strength_n_m(sh) > str_wet * 5.0 and absf(float(sh.lithic["gsm"]) - 100.0) < 1.0, "%s / %s / %s" % [r2["message"], r3["message"], r4["message"]])
	_check("W18 Wasserbilanz von Fasern und Blättern geschlossen (%.9f kg), Prüfung ohne Befund" % w.paper.balance_error_kg(), absf(w.paper.balance_error_kg()) < 1e-9 and w.audit().is_empty(), str(w.audit()))
	# Regen auf ein liegendes, beschriebenes Blatt
	var ink := _piece(life, "ink", "lump", Vector3(0.02, 0.02, 0.02), p + Vector3(0.2, 0, 0.2), "Tinte")
	ink.lithic = {"kind": "ink", "color": "schwarz", "adhesion": 0.35}
	_hold(e, a, _piece(life, "wood", "rod", Vector3(0.18, 0.008, 0.008), p, "Schreibrohr").id)
	var r5 := _act(e, a, "write_record", sh.id, {"statement": {"type": "zahl", "what": "stoff:wood", "n": 4}})
	var d := w.docs.doc_on(sh.id)
	w.paper._set_wet(sh, 2.0)
	var l0 := w.docs.legibility(d)
	for i in 5:
		w.docs.damage_step(25.0)
	var leg: Array = d["sections"][0]["legible"]
	var l1 := float(leg[0])
	for i in 24:
		w.paper._set_wet(sh, 3.0)              # liegt im Regen
		w.paper._acc = 25.0
		w.paper.tick(0.0)
		if str(sh.lithic.get("kind", "")) == "pulp":
			break
	w.docs.damage_step(5.0)
	_check("W18 Nässe: Tinte ohne Bindemittel verblasst (%.2f → %.2f), nach Stunden im Nassen zerfällt das Blatt zu Faserbrei, die Aufzeichnung ist verloren" % [l0, l1],
		r5["ok"] and l1 < 0.95 and str(sh.lithic.get("kind", "")) == "pulp" and float(d["lost_t"]) >= 0.0 and (d["sections"] as Array).is_empty(), str(r5["message"]))


func _w19_papyrus() -> void:
	var e := _start(1)
	var a: Creature = e["a"]
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var w: WritingSystem = e["w"]
	var p: Vector3 = e["p"]
	var reed := _piece(life, "plant_fiber", "bundle", Vector3(0.4, 0.012, 0.012), p + Vector3(0.2, 0, 0.2), "Schilf")
	reed.lithic = {"kind": "fiber", "quality": 0.5, "from": "schilf"}
	var kg := reed.mass_kg
	var grass := _piece(life, "plant_fiber", "bundle", Vector3(0.4, 0.012, 0.012), p + Vector3(0.3, 0, 0.2), "Gras")
	grass.lithic = {"kind": "fiber", "quality": 0.5, "from": "gras"}
	var no := _act(e, a, "make_papyrus", grass.id)
	var r := _act(e, a, "make_papyrus", reed.id)
	var pp: MaterialPiece = null
	var rest := 0.0
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if str(mp.lithic.get("kind", "")) == "papyrus":
			pp = mp
		elif mp.id == reed.id:
			rest = mp.mass_kg
	_check("W19 Papyrus nur aus Schilf („%s“); Masse bleibt (%.1f g)" % [no["message"], kg * 1000.0], not no["ok"] and r["ok"] and pp != null and absf(pp.mass_kg + rest - kg) < 1e-12 and str(w.surface(pp.id).get("method", "")) == "tinte", str(r["message"]))
	# Pergament
	var hide := _piece(life, "hide", "mat", Vector3(0.3, 0.3, 0.002), p + Vector3(0.2, 0, 0.3), "Haut")
	hide.lithic = {"part": "hide"}
	var rods: Array = []
	for i in 4:
		rods.append(_piece(life, "wood", "rod", Vector3(0.5, 0.02, 0.02), p + Vector3(0.3, 0, 0.3), "Rahmenstab"))
	var fr := WaxCraft._assembly(ctx, "Rahmen", p + Vector3(0.3, 0, 0.3))
	for rd in rods:
		ConstructionSystem._attach(ctx, fr, rd, "body", 0.0)
	for i in 3:
		fr.connections.append({"id": i + 1, "a": (rods[i] as MaterialPiece).id, "b": (rods[i + 1] as MaterialPiece).id, "method": "lashing", "binding_id": 0, "capacity_j": 1.0, "quality": 1.0, "fit": 1.0, "skill": 1.0, "fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": 0.0})
	ConstructionSystem.sync_positions(ctx)
	var raw := _act(e, a, "stretch_parchment", hide.id, {"frame": fr.id})
	hide.lithic["clean"] = true
	var ok := _act(e, a, "stretch_parchment", hide.id, {"frame": fr.id})
	var mid := w.surface(hide.id)
	hide.lithic["stretch_t"] = ctx.now() - 10.1 * 25.0
	_run(life, 11.0)
	_check("W19 Pergament: rohe Haut nicht („%s“), geschabte gespannt trocknen lassen, dann beschreibbar" % raw["message"], not raw["ok"] and ok["ok"] and not mid["ok"] and w.surface(hide.id)["ok"] and str(w.surface(hide.id)["mat"]) == "pergament", str(ok["message"]))
	# Stempel
	var seal := _board(e, Vector3(0.1, 0, 0.4), Vector3(0.09, 0.03, 0.07), "limestone")
	_written(e, a, seal, {"type": "notiz", "who": a.id, "what": "warnung"})
	_hold(e, a, seal.id)
	seal.position = a.position
	var clay := _clay(life, 1.0, p + Vector3(0.2, 0, 0.35), 0.22)
	clay.shape = "block"
	clay.dims_m = Vector3(0.12, 0.03, 0.1)
	var st := _act(e, a, "mark_surface", clay.id, {"stamp": true})
	var st2 := _act(e, a, "mark_surface", clay.id, {"stamp": true})
	var cd := w.docs.doc_on(clay.id)
	_check("W19 Stempel: zweimal in %.0f s abgedrückt, dieselben Zeichen, Urheber bleibt der des Stempels" % (float(st["s"]) + float(st2["s"])),
		st["ok"] and st2["ok"] and (cd["sections"] as Array).size() == 2 and cd["sections"][0]["tokens"] == w.docs.doc_on(seal.id)["sections"][0]["tokens"], str(st["message"]))


# ── W20 bis W24 ───────────────────────────────────

func _w20_save() -> void:
	var e := _start(2, "lichtung", false)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var w: WritingSystem = e["w"]
	_knows_proc(e, a)
	var b1 := _board(e)
	_written(e, a, b1, {"type": "verfahren", "key": KEY, "result": "gut"})
	LiteracySystem.teach(ctx, a, b, 1, [1, 2, 3])
	b.position = b1.position + Vector3(0.4, 0, 0)
	_act(e, b, "read_record", b1.id)
	w.measures.notch_day(a, 3, 0.95)
	var b2 := _board(e, Vector3(0.2, 0, 0.5))
	a.position = b2.position + Vector3(0.3, 0, 0)
	var rq := ctx.executor.request(a.id, "write_record", b2.id, null, {"statement": {"type": "zahl", "what": "stoff:wood", "n": 6}})
	_run(life, 25.0)
	var half: int = (w.docs.doc_on(b2.id)["sections"][0]["tokens"] as Array).size() if not w.docs.doc_on(b2.id).is_empty() else -1
	var j0 := w.to_dict()
	var t0 := ProceduralKnowledge.to_save(b.tech).duplicate(true)
	var path := "user://saves/_schrift.json"
	var sv := SaveManager.save(life, path)
	var life2 := _env()
	var ld := SaveManager.load_into(life2, path)
	if not sv.get("ok", false) or not ld.get("ok", false):
		_check("W20 Speichern und laden", false, str(sv.get("message", "")) + " / " + str(ld.get("message", "")))
		return
	var w2: WritingSystem = life2.ctx.writing
	var bt: Dictionary = (life2.ctx.creatures[b.id] as Creature).tech
	var dj := _diff(j0, w2.to_dict(), "")
	var dt := _diff(t0, ProceduralKnowledge.to_save(bt), "")
	var ints: bool = typeof(bt["records"][0]["doc"]) == TYPE_INT and typeof(bt["records"][0]["known"]) == TYPE_INT and typeof(w2.docs.docs[1]["sections"][0]["tokens"][0]) == TYPE_INT
	_check("W20 Mitten im Schreiben gespeichert (%d von 7 Zeichen, %s): Zeichensysteme, Aufzeichnungen, Kenntnisse und Gelesenes nach dem Laden gleich" % [half, "läuft" if (rq["result"] as ActionResult).ok else "nicht begonnen"], half > 0 and half < 7 and dj == "" and dt == "" and ints,
		"%s | %s | ganze Zahlen %s" % [dj, dt, str(ints)])
	var a2: Creature = life2.ctx.creatures[a.id]
	var n := 0
	while life2.ctx.executor.running.has(a2.id) and n < 12000:
		life2.step(DT)
		n += 1
	var s2: Dictionary = w2.docs.doc_on(b2.id)["sections"][0]
	_check("W20 Der angefangene Eintrag geht weiter und wird fertig (%d Zeichen, Menge %d); keine Fläche geschenkt (%d frei), Prüfung ohne Befund" % [(s2["tokens"] as Array).size(), int((s2["statement"] as Dictionary).get("n", 0)), w2.docs.free_places(w2.docs.doc_on(b2.id), 0)],
		(s2["tokens"] as Array).size() == 7 and int((s2["statement"] as Dictionary).get("n", 0)) == 6 and w2.docs.free_places(w2.docs.doc_on(b2.id), 0) == int(w2.docs.doc_on(b2.id)["carriers"][0]["cap"]) - 7 and w2.audit().is_empty(), str(w2.audit()))


## Erster Unterschied zweier Zustände („“ = gleich). Zahlen im JSON können beim Lesen um 1 ulp abweichen (HANDOVER 9) → 1e-12.
static func _diff(x, y, path: String) -> String:
	if x is Dictionary and y is Dictionary:
		for k in x:
			if not y.has(k):
				return "%s/%s fehlt" % [path, str(k)]
			var d := _diff(x[k], y[k], "%s/%s" % [path, str(k)])
			if d != "":
				return d
		return "" if x.size() == y.size() else "%s: zusätzliche Einträge" % path
	if x is Array and y is Array:
		if x.size() != y.size():
			return "%s: Länge %d / %d" % [path, x.size(), y.size()]
		for i in x.size():
			var d2 := _diff(x[i], y[i], "%s[%d]" % [path, i])
			if d2 != "":
				return d2
		return ""
	if typeof(x) in [TYPE_INT, TYPE_FLOAT] and typeof(y) in [TYPE_INT, TYPE_FLOAT]:
		return "" if absf(float(x) - float(y)) <= 1e-12 * maxf(1.0, absf(float(x))) else "%s: %s / %s" % [path, str(x), str(y)]
	return "" if x == y else "%s: %s / %s" % [path, str(x), str(y)]


func _w21_lichtung() -> void:
	var life := _env()
	life.new_game(12345)
	_run(life, 20.0)
	var m: WritingModule = life.modules.get_module("culture.writing")
	var opts := 0
	for cid in life.ctx.creatures:
		opts += WritingBehavior.options(life.ctx.creatures[cid], life.ctx, 1.0, false).size()
	var used_tech := false
	for cid in life.ctx.creatures:
		for k in ["signs", "records", "day_count", "calendar", "measured"]:
			used_tech = used_tech or (life.ctx.creatures[cid] as Creature).tech.has(k)
	_check("W21 „Lichtung“: nichts geschrieben, Abschnitt %s, keine Optionen (%d), kein neuer Eintrag im Geist" % [str(m.save_section()), opts], m.save_section() == {"writing_on": false} and opts == 0 and not used_tech)


func _w22_model() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var w: WritingSystem = e["w"]
	var ctx: LifeContext = e["ctx"]
	_knows_proc(e, a)
	var bd := _board(e)
	_written(e, a, bd, {"type": "verfahren", "key": KEY, "result": "gut"})
	_act(e, b, "read_record", bd.id)
	var c0 := JSON.stringify(ContextBuilder.tech_context(b, ctx))
	for sid in w.symbols.systems[1]["signs"]:
		LiteracySystem.learn(ctx, b, 1, int(sid), 1.0, "Test", a.id)
	_act(e, b, "read_record", bd.id)
	var c1 := JSON.stringify(ContextBuilder.tech_context(b, ctx))
	_check("W22 Das Sprachmodell bekommt eine unverstandene Aufzeichnung nicht zu sehen; verstanden steht sie als strukturierte Aussage mit Unsicherheit da", not c0.contains("gelesene_aufzeichnungen") and c1.contains("gelesene_aufzeichnungen") and c1.contains("sicherheit"))


func _w23_autonomous() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var life: LifeSimulation = e["life"]
	var ctx: LifeContext = e["ctx"]
	var w: WritingSystem = e["w"]
	_knows_proc(e, a)
	a.tech["stats"]["successes"] = 4
	var bd := _board(e, Vector3(0.6, 0, 0.6))
	var g := _graver(e, a)
	for cr in [a, b]:
		Perception.scan(cr, ctx)
		ProceduralKnowledge.see_object(ctx, cr, bd.id, 0.8)
		ProceduralKnowledge.see_object(ctx, cr, g.id, 0.2)
	var oa := WritingBehavior.options(a, ctx, 1.0, false).filter(func(o): return str(o["id"]) == "write_doc")
	var done := false
	var steps := 0
	while not oa.is_empty() and steps < 8 and not done:
		var x := WritingBehavior.execute(a, oa[0], ctx)
		var t0 := ctx.now()
		while ctx.executor.running.has(a.id) and ctx.now() - t0 < 300.0:
			life.step(DT)
			_feed(a)
		done = not w.docs.doc_on(bd.id).is_empty() and not (w.docs.doc_on(bd.id)["sections"][0] as Dictionary).has("open")
		steps += 1
		if not x["ok"]:
			break
	_check("W23 Von sich aus: ein erfahrenes Wesen mit Stichel und Tafel hält fest, was ihm gelungen ist (%d Schritte)" % steps, done and not oa.is_empty(), str(oa).left(200))
	for sid in (w.symbols.systems[1]["signs"] as Dictionary if w.symbols.systems.has(1) else {}):
		LiteracySystem.learn(ctx, b, 1, int(sid), 1.0, "Test", a.id)
	_hold(e, a, 0)
	ProceduralKnowledge.see_object(ctx, b, bd.id, 0.8)
	var ob := WritingBehavior.options(b, ctx, 1.0, false).filter(func(o): return str(o["id"]) == "read_doc")
	var n := 0
	while not ob.is_empty() and n < 4 and not ProceduralKnowledge.knows(b, KEY):
		WritingBehavior.execute(b, ob[0], ctx)
		var t1 := ctx.now()
		while ctx.executor.running.has(b.id) and ctx.now() - t1 < 120.0:
			life.step(DT)
			_feed(b)
		n += 1
	_check("W23 Ein anderes, schriftkundiges Wesen geht hin und liest es; danach will es dieselbe Tafel nicht noch einmal lesen", ProceduralKnowledge.level(b, KEY) == "gehört" and WritingBehavior.options(b, ctx, 1.0, false).filter(func(o): return str(o["id"]) == "read_doc").is_empty())


func _w24_chronicle() -> void:
	var e := _start(1)
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var life: LifeSimulation = e["life"]
	_graver(e, a)
	var rod := _piece(life, "wood", "rod", Vector3(0.8, 0.03, 0.03), (e["p"] as Vector3) + Vector3(0.2, 0, 0.3), "Kerbstab")
	var r := _act(e, a, "notch_day", rod.id)
	var again := _act(e, a, "notch_day", rod.id)
	var stone := _board(e, Vector3(0.1, 0, 0.4), Vector3(0.3, 0.05, 0.25), "limestone")
	_act(e, a, "write_record", stone.id, {"statement": {"type": "warnung", "what": "wasser", "pos": [4.0, 4.0]}}, 2000.0)
	var names: Array = []
	for en in ctx.chronicle.entries if ctx.chronicle != null else []:
		names.append(str(en["invention"]))
	_check("W24 Chronik nennt, was das Wesen selbst getan hat: %s; die Tageskerbe geht nur einmal je Tag („%s“)" % [", ".join(names), again["message"]],
		r["ok"] and not again["ok"] and "Frühe Zeichen" in names and "Kerbholz" in names and "Felsgravur" in names, str(r["message"]))


# ── W25, W26 ──────────────────────────────────────

## Ein Wesen eine Art von Vorhaben zu Ende führen lassen (Option wählen → ausführen → warten). Rückgabe {"steps", "reason", "ran"}.
func _drive(e: Dictionary, cr: Creature, id: String, until: Callable, max_steps: int = 14) -> Dictionary:
	var ctx: LifeContext = e["ctx"]
	var n := 0
	var why := ""
	var ran: Array = []
	while n < max_steps and not until.call():
		var o := WritingBehavior.options(cr, ctx, 1.0, false).filter(func(x): return str(x["id"]) == id)
		if o.is_empty():
			why = "keine Option %s" % id
			break
		var r := WritingBehavior.execute(cr, o[0], ctx)
		why = str(r["reason"])
		ran.append(str(r["state"]))
		if not r["ok"]:
			break
		var t0 := ctx.now()
		while ctx.executor.running.has(cr.id) and ctx.now() - t0 < 900.0:
			(e["life"] as LifeSimulation).step(DT)
			if e["feed"]:
				_feed(cr)
		n += 1
	return {"steps": n, "reason": why, "ran": ran}


func _w25_more_behavior() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var ctx: LifeContext = e["ctx"]
	var w: WritingSystem = e["w"]
	var p: Vector3 = e["p"]
	_knows_proc(e, a)
	var src := _board(e, Vector3(0.0, 0, 0.6))
	var d0 := _written(e, a, src, {"type": "verfahren", "key": KEY, "result": "gut"})
	_hold(e, a, 0)
	for sid in w.symbols.systems[1]["signs"]:
		LiteracySystem.learn(ctx, b, 1, int(sid), 1.0, "Test", a.id)
	b.tech["stats"]["successes"] = 4
	var gb := _graver(e, b)
	_hold(e, b, 0)
	gb.position = p + Vector3(1.0, 0, 0.8)
	var blank := _board(e, Vector3(1.9, 0, 0.7), Vector3(0.36, 0.02, 0.2))
	for pid in [src.id, blank.id, gb.id]:
		ProceduralKnowledge.see_object(ctx, b, pid, 0.8)
	b.position = p + Vector3(0.3, 0, 0.6)
	_act(e, b, "read_record", src.id)
	var early := WritingBehavior.options(b, ctx, 1.0, false).filter(func(o): return str(o["id"]) == "copy_doc")
	_knows_proc(e, b)             # B hat es inzwischen selbst geschafft: die Aufzeichnung hat sich bewährt
	var dr := _drive(e, b, "copy_doc", func(): return not w.docs.doc_on(blank.id).is_empty() and not (w.docs.doc_on(blank.id)["sections"][0] as Dictionary).has("open"))
	var dc := w.docs.doc_on(blank.id)
	_check("W25 Abschreiben von sich aus: erst wenn sich das Gelesene bewährt hat; das Wesen trägt den leeren Träger zur Vorlage, nimmt den Stichel und schreibt ab (%s); Ursprung bleibt Aufzeichnung #%d; danach kein zweites Mal" % [", ".join(dr["ran"]), int(d0["id"])],
		early.is_empty() and not dc.is_empty() and int(dc["origin"]["doc"]) == int(d0["id"]) and int(dc["author"]) == b.id and WritingBehavior.options(b, ctx, 1.0, false).filter(func(o): return str(o["id"]) == "copy_doc").is_empty(), str(dr) + str(early))
	# Aufbewahren
	var sp := StorageSystem.create(ctx, p + Vector3(-0.8, 0, 0.6), Vector2(1.0, 1.0), "Archiv", "test", b.id)
	_hold(e, b, 0)
	var ds := _drive(e, b, "store_doc", func(): return (ctx.material_pieces[blank.id] as MaterialPiece).storage_id == sp.id or (ctx.material_pieces[src.id] as MaterialPiece).storage_id == sp.id)
	_check("W25 Aufbewahren: eine bekannte Aufzeichnung wird aufgehoben, zum Lagerplatz getragen und dort abgelegt (%s)" % ", ".join(ds["ran"]), w.collections.docs_at(sp.id).size() == 1, str(ds))
	# Messstab
	var stick := _piece(e["life"], "wood", "rod", Vector3(0.9, 0.025, 0.025), p + Vector3(0.6, 0, 1.0), "Stab")
	ProceduralKnowledge.see_object(ctx, b, stick.id, 0.2)
	var dm := _drive(e, b, "make_ruler", func(): return stick.lithic.has("ruler"))
	var beam := _piece(e["life"], "wood", "rod", Vector3(1.3, 0.05, 0.05), p + Vector3(0.9, 0, 1.2), "Balken")
	ProceduralKnowledge.see_object(ctx, b, beam.id, 1.0)
	var de := _drive(e, b, "measure_piece", func(): return (b.tech.get("measured", {}) as Dictionary).size() > 0)
	var tp := w.topics(b).filter(func(t): return str(t["statement"]["type"]) == "mass")
	_check("W25 Messen: das Wesen kerbt sich einen Stab nach dem eigenen Körper (Einheit %.2f m) und misst damit ein Stück; das Maß wird ein Thema zum Aufschreiben" % float((stick.lithic.get("ruler", {}) as Dictionary).get("unit_m", 0.0)),
		stick.lithic.has("ruler") and int(stick.lithic["ruler"]["by"]) == b.id and (b.tech.get("measured", {}) as Dictionary).size() == 1 and tp.size() == 1, "%s / %s" % [str(dm), str(de)])
	# Bestandsliste und Warnung
	for i in 3:
		var st := _piece(e["life"], "stone", "lump", Vector3(0.08, 0.08, 0.08), p, "Stein")
		StorageSystem.put_in(ctx, sp, st, StorageSystem.free_slot(ctx, sp), b.id)
	var stock := w.topics(b).filter(func(t): return str(t["statement"]["type"]) == "zahl")
	b.tech["threats"] = {"9001": {"t": ctx.now(), "species": str((ctx.animals_sys.cfg.get("species", {}) as Dictionary).keys()[0]) if ctx.animals_sys != null and not (ctx.animals_sys.cfg.get("species", {}) as Dictionary).is_empty() else "wolf", "pos": [p.x + 20.0, p.z]}}
	var warn := w.topics(b).filter(func(t): return str(t["statement"]["type"]) == "warnung")
	_check("W25 Themen: „%s“ (gezählter Vorrat) und „%s“ (dort gebissen)" % [DocumentContent.text(stock[0]["statement"], ctx) if stock.size() > 0 else "–", DocumentContent.text(warn[0]["statement"], ctx) if warn.size() > 0 else "–"],
		stock.size() == 1 and int(stock[0]["statement"]["n"]) == 3 and warn.size() == 1)
	if warn.size() == 1:
		var sign := _board(e, Vector3(0.4, 0, -0.4))
		_written(e, b, sign, warn[0]["statement"], warn[0]["ref"])
		for sid in w.symbols.systems[1]["signs"]:
			LiteracySystem.learn(ctx, a, 1, int(sid), 1.0, "Test", b.id)
		a.position = sign.position + Vector3(0.3, 0, 0)
		var at := p + Vector3(20.0, 0, 0)
		var before := w.warned_at(a, at.x, at.z)
		var rd := _act(e, a, "read_record", sign.id)
		_check("W25 Gelesene Warnung: A meidet beim Erkunden diese Gegend (vorher nicht), eine andere nicht; in der Welt ändert sich nichts", rd["ok"] and not before and w.warned_at(a, at.x, at.z) and not w.warned_at(a, at.x - 40.0, at.z), str(rd["message"]))


func _w26_kept_and_view() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var ctx: LifeContext = e["ctx"]
	var w: WritingSystem = e["w"]
	var p: Vector3 = e["p"]
	var stick := _piece(e["life"], "wood", "rod", Vector3(0.6, 0.03, 0.03), p + Vector3(0.2, 0, 0.4), "Stab")
	_written(e, a, stick, {"type": "zahl", "what": "stoff:stone", "n": 5})
	_hold(e, a, 0)
	b.tech["seen_writing"] = {}
	for cr in [a, b]:
		ProceduralKnowledge.see_object(ctx, cr, stick.id, 0.4)
	var ua := MetalBehavior.near_pieces(a, ctx, 5.0).any(func(x): return x.id == stick.id)
	var ub := MetalBehavior.near_pieces(b, ctx, 5.0).any(func(x): return x.id == stick.id)
	_check("W26 Wer eine Aufzeichnung kennt, nimmt sie nicht als Rohstoff; wer nichts davon weiß, sieht einen Holzstab", WritingSystem.kept(ctx, a, stick.id) and not WritingSystem.kept(ctx, b, stick.id) and not ua and ub)
	# sichtbar: die Zeichen stehen als Textur auf dem Modell, ein Fleck Schaden macht sie blasser
	var bd := _board(e)
	_written(e, a, bd, {"type": "verfahren", "key": KEY, "result": "gut"})
	var d := w.docs.doc_on(bd.id)
	var sig0 := ObjectGenerator.signature(bd)
	var ink := Color(0, 0, 0)
	var i0 := SignTexture.image(ctx, d, 0, 1.8, ink)
	w.docs._hurt(d, 0, 0.7, 0.0, 1.0)
	var i1 := SignTexture.image(ctx, d, 0, 1.8, ink)
	var node := ObjectGenerator.build_piece(bd, ctx.sim.materials)
	SignTexture.attach(node, ctx, bd.id)
	var plain := ObjectGenerator.build_piece(_board(e, Vector3(1, 0, 1)), ctx.sim.materials)
	SignTexture.attach(plain, ctx, 0)
	_check("W26 Sichtbarer Zustand = Lesbarkeit: %.0f Farbpunkte vor, %.0f nach dem Schaden (Deckung); das Modell wird neu gebaut; ein leeres Brett trägt keine Zeichen" % [_ink_sum(i0), _ink_sum(i1)],
		_ink_sum(i0) > 50.0 and _ink_sum(i1) < 0.5 * _ink_sum(i0) and ObjectGenerator.signature(bd) != sig0 and node.has_node("Schrift") and not plain.has_node("Schrift"))
	node.free()
	plain.free()
	# Fenster: Spielerdiagnose nennt den Inhalt, die Sicht des Wesens nur Verstandenes
	var bd2 := _board(e, Vector3(0.5, 0, 0.8))
	_written(e, a, bd2, {"type": "verfahren", "key": KEY, "result": "gut"})
	var d2 := w.docs.doc_on(bd2.id)
	var pt := DocumentViewer.player_text(e["life"], d2)
	var ca := DocumentViewer.creature_text(e["life"], d2, a)
	var cb := DocumentViewer.creature_text(e["life"], d2, b)
	_check("W26 Fenster: Spielerdiagnose und Sicht des Autors nennen das Verfahren, die Sicht eines Schriftunkundigen nur Fragezeichen", "Umwickeln" in pt and "Umwickeln" in ca and "→" in ca and not "Umwickeln" in cb and "?" in cb and not "→" in cb, cb)
	_check("W26 Vergleich zweier Wesen: gemeinsame und eigene Zeichen, Erfahrungsstand", "nur #%d" % a.id in LearningInspector.compare_text(e["life"], a.id, b.id))
	# Namen: jeder Stoff der Datenbank hat einen kurzen deutschen Namen
	var missing: Array = []
	for m in ctx.sim.materials.ids():
		if not ProceduralKnowledge.MAT_NAME.has(str(m)):
			missing.append(m)
	_check("W26 Kurze Stoffnamen vollständig", missing.is_empty(), str(missing))


func _ink_sum(img: Image) -> float:
	var s := 0.0
	for y in img.get_height():
		for x in img.get_width():
			s += img.get_pixel(x, y).a
	return s


# ── W27 ───────────────────────────────────────────

func _w27_god_kit() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var ctx: LifeContext = e["ctx"]
	var w: WritingSystem = e["w"]
	var spot := Vector3.ZERO
	for i in ctx.nav.w * ctx.nav.d:
		var c := Vector2i(i % ctx.nav.w, i / ctx.nav.w)
		if ctx.nav.is_walkable(c) and WritingKit.check(ctx, ctx.nav.col_center(c))["ok"]:
			spot = ctx.nav.col_center(c)
			break
	a.position = spot + Vector3(0, 0, 0.3)
	(e["b"] as Creature).position = spot + Vector3(0.0, 0, -3.0)
	var n_ch: int = ctx.chronicle.entries.size()
	var r := ctx.interventions.execute({"kind": "gift_writing", "position": spot})
	var res: Dictionary = r.get("record", {}).get("result", {})
	var probs: Array = ConstructionSystem.audit(ctx) + w.audit() + (ctx.kilns.audit() if ctx.kilns != null else [])
	_check("W27 Schreibplatz hingestellt: %d Stücke, %.2f kg, Lagerplatz #%d; Bilanzen ohne Befund; keine Schrift, keine Erfindung dadurch" % [int(res.get("pieces", 0)), float(res.get("kg", 0.0)), int(res.get("storage", 0))],
		r["ok"] and int(res.get("pieces", 0)) >= 13 and ctx.storages.has(int(res.get("storage", 0))) and probs.is_empty() and w.symbols.systems.is_empty() and ctx.chronicle.entries.size() == n_ch, str(r.get("message", "")).left(200) + " " + "; ".join(probs).left(300))
	var second := ctx.interventions.execute({"kind": "gift_writing", "position": spot + Vector3(0.5, 0, 0)})
	_check("W27 Kein zweiter Schreibplatz an derselben Stelle („%s“)" % str(second["message"]).left(80), not second["ok"])
	if not r["ok"]:
		return
	_knows_proc(e, a)
	a.tech["stats"]["successes"] = 4
	Perception.scan(a, ctx)
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if ctx.distance_xz(mp.position, spot) < 2.5:
			ProceduralKnowledge.see_object(ctx, a, mp.id, 0.8)
	var dr := _drive(e, a, "write_doc", func(): return w.docs.open_docs().any(func(d): return not (d["sections"] as Array).is_empty() and not (d["sections"][0] as Dictionary).has("open")))
	_check("W27 Ein Wesen mit eigener Erfahrung schreibt an diesem Platz seine erste Aufzeichnung (%s)" % ", ".join(dr["ran"]), w.docs.open_docs().size() == 1 and w.symbols.systems.size() == 1, str(dr))


# ── W28 ───────────────────────────────────────────

func _w28_variants() -> void:
	var e := _start(2)
	var a: Creature = e["a"]
	var b: Creature = e["b"]
	var ctx: LifeContext = e["ctx"]
	var w: WritingSystem = e["w"]
	var ka := "abschlagen:stone>flint"
	var kb := "abschlagen:antler>flint"
	for i in 4:
		ProceduralKnowledge.record_own(ctx, a, ka, i != 1, ["stone"], 0, "Testaufbau")
	var few := ProcedureReview.compare(ctx, a, ka, kb)
	for i in 4:
		ProceduralKnowledge.record_own(ctx, a, kb, i == 0, ["antler"], 0, "Testaufbau")
	var r := ProcedureReview.compare(ctx, a, kb, ka)
	_check("W28 Fassungen vergleichen: ohne eigene Versuche kein Urteil; mit 3 von 4 gegen 1 von 4 geglückten ist Stein sicherer; verschiedene Vorgänge sind keine Fassungen",
		few.is_empty() and str(r.get("key", "")) == ka and str(r.get("by", "")) == "sicher" and ProcedureReview.variant_at(ka, KEY) == 0 and ProcedureReview.with_part(ka, 1, "antler") == kb, str(r))
	var tp := w.topics(a).filter(func(t): return str(t["statement"]["type"]) == "vergleich")
	if tp.is_empty():
		_check("W28 Der Vergleich wird ein Thema", false, str(w.topics(a)))
		return
	var bd := _board(e)
	var d := _written(e, a, bd, tp[0]["statement"])
	for sid in w.symbols.systems[1]["signs"]:
		LiteracySystem.learn(ctx, b, 1, int(sid), 1.0, "Test", a.id)
	b.position = bd.position + Vector3(0.3, 0, 0)
	var rd := _act(e, b, "read_record", bd.id)
	var rec: Dictionary = (b.tech["records"] as Array)[0] if not (b.tech["records"] as Array).is_empty() else {}
	var st0 := w.record_status(b, rec) if not rec.is_empty() else ""
	_check("W28 Aufgeschrieben und gelesen: „%s“ – der Leser hat davon gelesen (Stand „%s“), das Urteil ist ungeprüft" % [DocumentContent.text(rec.get("statement", {}), ctx), ProceduralKnowledge.level(b, ka)],
		rd["ok"] and (d["sections"][0]["statement"] as Dictionary) == (rec.get("statement", {}) as Dictionary) and ProceduralKnowledge.level(b, ka) == "gehört" and st0 == "ungeprüft", str(rd["message"]) + st0)
	for i in 3:
		ProceduralKnowledge.record_own(ctx, b, ka, false, ["stone"], 0, "Testaufbau")
		ProceduralKnowledge.record_own(ctx, b, kb, true, ["antler"], 0, "Testaufbau")
	_check("W28 Eigene Ergebnisse entscheiden: bei diesem Leser ist es umgekehrt, die Aussage gilt ihm als widersprochen; dreimal misslungen wird ein Hinweis zum Aufschreiben", w.record_status(b, rec).begins_with("widersprochen") and w.topics(b).any(func(t): return str(t["statement"].get("result", "")) == "schlecht" and str(t["statement"]["key"]) == ka), w.record_status(b, rec))
