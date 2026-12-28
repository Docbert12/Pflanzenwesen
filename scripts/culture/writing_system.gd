class_name WritingSystem
extends RefCounted
## Alpha 1.16 (Prompt 11): Schrift als wirkliche Arbeit. Zentrale ctx.writing mit Zeichensystemen (symbols), Aufzeichnungen
## (docs), Sammlungen (collections), Maßen (measures) und Papier (paper).
## Schreiben (§7, §11): erreichbarer Träger mit genug freier Fläche, passendes Werkzeug, Greifen, Zeit und ein Zustand, der Zeichen
##   annimmt. Jedes fertige Zeichen steht sofort auf dem Träger; ein abgebrochener Eintrag bleibt unvollständig.
##   ritzen/gravieren – Rille aus dem Abtragsgesetz (AbrasionSystem.engrave): Zeit folgt aus Härte, Schneide und Andruck
##   eindruecken      – formbarer Ton (Wassergehalt), Zeit je Zeichen; ein Stempel drückt seine Zeichen auf einmal ab
##   wachs            – Wachstafel (1.11), wieder glättbar
##   tinte            – Tinte wird verbraucht (Masse je Zeichen), Werkzeug: dünner Stab oder Faserpinsel
## Lesen (§11–12): in Reichweite, hell genug, lesbar, bekannte Zeichen, Zeit je Zeichen. Gelesenes ist eine Aussage mit Herkunft
##   (cr.tech["records"]); Verfahren stehen danach höchstens auf „gehört“. Kein Wissen durch Nähe zu einem Buch.

var ctx: LifeContext
var cfg: Dictionary = {}
var symbols := SymbolSystem.new()
var docs := DocumentSystem.new()
var collections := KnowledgeCollection.new()
var measures := MeasureSystem.new()
var paper := PaperSystem.new()
var _acc: float = 0.0


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg
	symbols = SymbolSystem.new()
	docs = DocumentSystem.new()
	collections = KnowledgeCollection.new()
	measures = MeasureSystem.new()
	paper = PaperSystem.new()
	docs.setup(ctx)
	collections.setup(ctx)
	measures.setup(ctx)
	paper.setup(ctx)
	_acc = 0.0


func active() -> bool:
	return not symbols.systems.is_empty() or not docs.docs.is_empty() or collections.active() or measures.active() or paper.active()


func tick(dt: float) -> void:
	paper.tick(dt)
	if docs.docs.is_empty():
		return
	_acc += dt
	var step := float(cfg.get("damage", {}).get("check_s", 5.0))
	if _acc >= step:
		docs.damage_step(_acc)
		_acc = 0.0


# ── Träger und Verfahren ──────────────────────────

## Wie lässt sich dieser Gegenstand beschreiben? {"ok", "method", "sign_m", "piece", "area_m2", "cap", "mat", "depth_m", "message"}.
func surface(object_id: int, with_ink: bool = false) -> Dictionary:
	var carriers: Dictionary = cfg.get("carriers", {})
	var mp: MaterialPiece = ctx.material_pieces.get(object_id, null)
	var mat := ""
	var area := 0.0
	if mp == null:
		var a: Assembly = ctx.assemblies.get(object_id, null)
		if a == null or not WaxCraft.is_tablet(ctx, object_id):
			return {"ok": false, "message": "darauf kann man nicht schreiben"}
		for cn in a.connections:
			if str(cn.get("method", "")) == "wachsschicht":
				mp = ctx.material_pieces.get(int(cn["b"]), null)
				area = float(cn.get("area_m2", 0.0))
		mat = "beeswax"
	elif mp.shape in ["heap", "cord", "net", "basket"]:
		return {"ok": false, "message": "keine glatte Fläche"}
	else:
		mat = mp.material_id
		if mat == "beeswax":
			return {"ok": false, "message": "loses Wachs ist kein Schreibträger"}
		if str(mp.lithic.get("kind", "")) == "papyrus":
			mat = "papyrus"
		elif mat == "hide":
			if str(mp.lithic.get("prepared", "")) != "pergament":
				return {"ok": false, "message": "eine rohe Haut nimmt keine Schrift an (erst schaben und gespannt trocknen)"}
			mat = "pergament"
		area = DocumentSystem.face_area_m2(mp)
	if mp == null or not carriers.has(mat):
		return {"ok": false, "message": "%s ist kein Schreibträger" % ProceduralKnowledge._mat(mat)}
	var c: Dictionary = carriers[mat]
	var method := str(c["method"])
	var sign_m := float(c["sign_m"])
	if mat == "clay":
		if float(mp.lithic.get("fired", 0.0)) > 0.0:
			method = "ritzen"
			sign_m = float(carriers["earthenware"]["sign_m"])
		elif ClaySystem.plasticity(ctx, float(mp.lithic.get("water", 0.0))) < float(cfg.get("clay_min_plasticity", 0.15)):
			return {"ok": false, "message": "der Ton ist nicht formbar (Wasser %.0f %%)" % (float(mp.lithic.get("water", 0.0)) * 100.0)}
	elif mat in ["paper", "papyrus"] and PaperSystem.wetness(ctx, mp) > 0.3:
		return {"ok": false, "message": "das Blatt ist noch nass"}
	if with_ink and method in ["ritzen", "gravieren"]:
		method = "tinte"
		sign_m = maxf(0.012, sign_m * 0.5)
	var cap := clampi(int(floorf(area * float(cfg.get("area_use_frac", 0.8)) / (sign_m * sign_m))), 0, int(cfg.get("max_capacity", 600)))
	if cap < int(cfg.get("min_capacity", 3)):
		return {"ok": false, "message": "die Fläche ist zu klein (%.0f cm²)" % (area * 1.0e4)}
	return {"ok": true, "method": method, "sign_m": sign_m, "piece": mp, "area_m2": area, "cap": cap, "mat": mat, "depth_m": float(c.get("depth_m", 5e-5))}


## Passendes Werkzeug für das Verfahren? Ton und Wachs: irgendein dünner Stab (oder ein Finger beim Ton).
func tool_ok(cr: Creature, method: String, target: MaterialPiece) -> Dictionary:
	var held: MaterialPiece = ConstructionSystem.grip_piece(ctx, cr.held_object_id) if ctx.assemblies.has(cr.held_object_id) else ctx.material_pieces.get(cr.held_object_id, null)
	match method:
		"eindruecken":
			return {"ok": true, "piece": held}
		"wachs", "tinte":
			if held != null and (held.shape == "rod" and minf(held.dims_m.y, held.dims_m.z) <= float(cfg.get("pen_max_d_m", 0.02)) \
					or method == "tinte" and held.shape == "bundle" and held.mass_kg < 0.1):
				return {"ok": true, "piece": held}
			return {"ok": false, "message": "kein Schreibstab in der Hand (dünner Stab%s)" % (" oder Faserpinsel" if method == "tinte" else "")}
	var tool := _engraver(cr)
	if tool == null or tool == target:
		return {"ok": false, "message": "kein hartes, spitzes oder scharfes Werkzeug in der Hand"}
	var f := AbrasionSystem.ratio_factor(AbrasionSystem.hardness(tool) / maxf(0.05, AbrasionSystem.hardness(target)), "scrape", AbrasionSystem.cfg(ctx))
	if f <= 0.0:
		return {"ok": false, "message": "das Werkzeug ist nicht härter als der Träger"}
	return {"ok": true, "piece": tool}


## Gehaltenes Stück oder Kopf des gehaltenen Werkzeugs mit Spitze oder Schneide.
func _engraver(cr: Creature) -> MaterialPiece:
	var ids: Array = [cr.held_object_id]
	var a: Assembly = ctx.assemblies.get(cr.held_object_id, null)
	if a != null:
		ids = a.part_ids.duplicate()
	var best: MaterialPiece = null
	var bs := 0.0
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp == null:
			continue
		var s := AbrasionSystem.engrave_sharpness(mp, ctx)
		if s > bs:
			bs = s
			best = mp
	return best


## Nächste Tinte in Reichweite (gehalten zählt nicht – in der Hand ist der Stift).
func ink_near(cr: Creature) -> MaterialPiece:
	var best: MaterialPiece = null
	var bd := float(cfg.get("ink", {}).get("reach_m", 1.3))
	for id in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[id]
		if mp.material_id == "ink" and mp.mass_kg > 1e-6 and mp.assembly_id == 0 and (mp.carrier_id == 0 or mp.carrier_id == cr.id):
			var d := ctx.distance_xz(cr.position, mp.position)
			if d <= bd:
				bd = d
				best = mp
	return best


func in_reach(cr: Creature, object_id: int, r: float) -> bool:
	if ConstructionSystem.carrier_of(ctx, object_id) == cr.id:
		return true
	var p = ctx.position_of(ConstructionSystem.top_id(ctx, object_id))
	return p != null and ctx.distance_xz(cr.position, p) <= r


func light_at(pos: Vector3) -> float:
	var l := ctx.day_night.light(ctx.now()) if ctx.day_night != null else 1.0
	if ctx.fire != null:
		l = maxf(l, float(ctx.fire.light_at(pos)))
	return l


# ── Schreiben ─────────────────────────────────────

## Schreibauftrag vorbereiten: Zeichen für die Aussage im System des Schreibers suchen oder prägen, Platz prüfen.
## opts: sys (0 = eigenes), object (Träger), ink (bool), kind, label, src {doc, author, t}, ref, continue (Abschnitt fortsetzen).
func prepare(cr: Creature, object_id: int, statement: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var sf := surface(object_id, bool(opts.get("ink", false)))
	if not sf["ok"]:
		return sf
	var tl := tool_ok(cr, str(sf["method"]), sf["piece"])
	if not tl["ok"]:
		return tl
	if str(sf["method"]) == "tinte" and ink_near(cr) == null:
		return {"ok": false, "message": "keine Tinte in Reichweite"}
	var doc := docs.doc_on(object_id)
	var sys := int(opts.get("sys", 0))
	if sys == 0:
		sys = int(doc["sys"]) if not doc.is_empty() and LiteracySystem.known_signs(ctx, cr, int(doc["sys"])).size() > 0 else LiteracySystem.main_system(ctx, cr)
	if not doc.is_empty() and sys != 0 and int(doc["sys"]) != sys:
		return {"ok": false, "message": "auf dem Träger steht schon eine andere Schrift"}
	if not doc.is_empty() and sys == 0:
		return {"ok": false, "message": "die Schrift auf dem Träger ist unbekannt"}
	# Wie viele Zeichen braucht die Aussage? (Prägen geschieht erst beim Beginn)
	var bl := LiteracySystem.bundles(ctx, cr, sys) if sys != 0 else [1]
	var sc: Dictionary = cfg.get("signs", {})
	var n := int(statement.get("n", statement.get("days", 0)))
	var coin_bundle := 0
	if SymbolSystem.number_meanings(n, bl).size() > int(sc.get("bundle_at", 7)):
		for v in sc.get("bundles", [5, 10, 50, 100]):
			if not int(v) in bl and int(v) <= n:
				coin_bundle = int(v)         # so viele Striche will niemand ziehen: ein Bündelzeichen entsteht
				break
	if coin_bundle != 0:
		bl.append(coin_bundle)
	var enc := DocumentContent.encode(statement, bl)
	var m: Array = enc["meanings"]
	if m.is_empty():
		return {"ok": false, "message": "nichts zu schreiben"}
	var cap_free := int(sf["cap"])
	if not doc.is_empty():
		var k := _carrier_index(doc, (sf["piece"] as MaterialPiece).id)
		cap_free = docs.free_places(doc, k)
	if m.size() > cap_free:
		return {"ok": false, "message": "zu wenig freie Fläche (%d Zeichen, Platz für %d)" % [m.size(), cap_free]}
	return {"ok": true, "sys": sys, "meanings": m, "fmt": str(enc["fmt"]), "surface": sf, "tool": tl.get("piece", null), "doc": int(doc.get("id", 0))}


func _carrier_index(doc: Dictionary, piece_id: int) -> int:
	for k in (doc["carriers"] as Array).size():
		if int(doc["carriers"][k]["piece"]) == piece_id:
			return k
	return 0


## Beginn: Zeichensystem und fehlende Zeichen prägen, leeren Abschnitt anlegen. Rückgabe job (steht im Handlungszustand).
func begin(cr: Creature, object_id: int, statement: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var p := prepare(cr, object_id, statement, opts)
	if not p["ok"]:
		return p
	var sf: Dictionary = p["surface"]
	var mp: MaterialPiece = sf["piece"]
	var sys := int(p["sys"])
	if sys == 0:
		sys = _found_script(cr, object_id)
	var toks: Array = []
	for m in p["meanings"]:
		toks.append(_sign(cr, sys, str(m)))
	if 0 in toks:
		return {"ok": false, "message": "keine freie Zeichenform mehr"}
	var doc := docs.doc_on(object_id)
	if doc.is_empty():
		doc = docs.create(sys, cr.id, mp, int(sf["cap"]), str(sf["method"]), str(opts.get("kind", "blatt" if PaperSystem.is_sheet(mp) else "tafel")), str(opts.get("label", "")))
		doc["carriers"][0]["mat"] = str(sf["mat"])
	var k := _carrier_index(doc, mp.id)
	var s := docs.add_section(doc, k, str(statement["type"]), str(p["fmt"]), [], {}, cr.id, opts.get("src", {"doc": int(doc["id"]), "author": cr.id, "t": ctx.now()}), 1.0, opts.get("ref", {}), [])
	s["open"] = true
	return {"ok": true, "doc": int(doc["id"]), "section": (doc["sections"] as Array).size() - 1, "tokens": toks, "done": 0, "statement": statement.duplicate(true),
		"method": str(sf["method"]), "object": object_id, "piece": mp.id, "sign_m": float(sf["sign_m"]), "depth_m": float(sf["depth_m"]), "vol": 0.0, "time": 0.0, "mat": str(sf["mat"]), "adh": 1.0}


## Ein Wesen, das keine Schrift kennt, beginnt mit eigenen Zeichen.
func _found_script(cr: Creature, object_id: int) -> int:
	var sys := symbols.create(cr.id, ctx.now())
	ctx.publish({"type": "script_founded", "actor": cr.id, "target": object_id, "position": cr.position, "consequences": {"sys": sys}, "visibility_m": 5.0})
	return sys


## Zeichen des Wesens für diese Bedeutung – bekannt oder neu geprägt.
func _sign(cr: Creature, sys: int, meaning: String) -> int:
	var sid := LiteracySystem.sign_for(ctx, cr, sys, meaning)
	if sid == 0:
		sid = symbols.coin(sys, meaning, cr, ctx.now(), cfg.get("signs", {}))
		if sid != 0:
			LiteracySystem.learn(ctx, cr, sys, sid, 1.0, "selbst", cr.id)
			if meaning.begins_with("zahl:") and meaning != "zahl:1":
				ctx.publish({"type": "number_sign_coined", "actor": cr.id, "target": 0, "position": cr.position, "consequences": {"sys": sys, "value": int(meaning.substr(5))}, "visibility_m": 3.0})
	return sid


## dt Sekunden schreiben. Rückgabe {"ok", "done" (fertig), "message"}.
func write_step(cr: Creature, job: Dictionary, dt: float) -> Dictionary:
	var doc: Dictionary = docs.docs.get(int(job["doc"]), {})
	var mp: MaterialPiece = ctx.material_pieces.get(int(job["piece"]), null)
	if doc.is_empty() or mp == null:
		return {"ok": false, "message": "der Träger ist weg"}
	if not in_reach(cr, int(job["object"]), float(cfg.get("read", {}).get("reach_m", 1.3))):
		return {"ok": false, "message": "der Träger ist außer Reichweite"}
	if light_at(cr.position) < float(cfg.get("read", {}).get("min_light", 0.12)):
		return {"ok": false, "message": "zu dunkel zum Schreiben"}
	var s: Dictionary = doc["sections"][int(job["section"])]
	var toks: Array = job["tokens"]
	var finished := 0
	var need_v := 0.0
	match str(job["method"]):
		"ritzen", "gravieren":
			var tl := tool_ok(cr, str(job["method"]), mp)
			if not tl["ok"]:
				return tl
			var e := AbrasionSystem.engrave(ctx, tl["piece"], mp, dt, float(cfg.get("engrave_force_n", 40.0)) * clampf(float(cr.caps.get("grasp", 1.0)), 0.2, 1.2), cr.id)
			if not e["ok"]:
				return e
			job["vol"] = float(job["vol"]) + float(e["v_m3"])
			need_v = float(cfg.get("strokes_per_sign", 3.0)) * float(job["sign_m"]) * float(cfg.get("groove_width_m", 0.0015)) * float(job["depth_m"]) * 0.5
			while float(job["vol"]) >= need_v and int(job["done"]) + finished < toks.size():
				job["vol"] = float(job["vol"]) - need_v
				finished += 1
			# die Rillen gehören zur Schrift, nicht zu späterem Abschaben der Fläche
			var kc := _carrier_index(doc, mp.id)
			doc["carriers"][kc]["snap"] = docs._snap(mp)
		_:
			job["time"] = float(job["time"]) + dt
			var each := float(cfg.get("carriers", {}).get(str(job["mat"]), {}).get("s_per_sign", 2.0))
			while float(job["time"]) >= each and int(job["done"]) + finished < toks.size():
				if str(job["method"]) == "tinte":
					var ink := ink_near(cr)
					if ink == null:
						return {"ok": false, "message": "die Tinte ist aufgebraucht"}
					var ic: Dictionary = cfg.get("ink", {})
					var kg := float(ic.get("kg_per_m2", 0.02)) * float(ic.get("coverage", 0.25)) * float(job["sign_m"]) * float(job["sign_m"])
					s["adh"] = float(ink.lithic.get("adhesion", 0.35))
					_move_ink(ink, mp, minf(kg, ink.mass_kg))
				job["time"] = float(job["time"]) - each
				finished += 1
	for _i in finished:
		var sid := int(toks[int(job["done"])])
		(s["tokens"] as Array).append(sid)
		(s["legible"] as Array).append(1.0)
		job["done"] = int(job["done"]) + 1
		(symbols.systems[int(doc["sys"])]["signs"][sid] as Dictionary)["uses"] = int(symbols.systems[int(doc["sys"])]["signs"][sid]["uses"]) + 1
		LiteracySystem.use(ctx, cr, int(doc["sys"]), sid)
	if finished > 0:
		docs.touch(mp)
	if int(job["done"]) < toks.size():
		return {"ok": true, "done": false, "progress": float(job["done"]) / float(toks.size()), "message": "%d von %d Zeichen" % [int(job["done"]), toks.size()]}
	s["statement"] = (job["statement"] as Dictionary).duplicate(true)
	s.erase("open")
	docs.stats["written"] = int(docs.stats["written"]) + 1
	cr.tech["practice"] = HeavyWork._inc(cr.tech.get("practice", {}), "schreiben")
	ctx.publish({"type": "record_written", "actor": cr.id, "target": int(job["object"]), "position": cr.position,
		"consequences": {"doc": int(doc["id"]), "type": str(s["type"]), "signs": toks.size(), "method": str(job["method"]), "mat": str(job["mat"]), "sys": int(doc["sys"])}, "visibility_m": 5.0})
	return {"ok": true, "done": true, "progress": 1.0, "message": "%s auf %s geschrieben (%d Zeichen)" % [DocumentContent.TYPE_LABEL.get(str(s["type"]), str(s["type"])), ProceduralKnowledge._mat(str(job["mat"])), toks.size()]}


func _move_ink(ink: MaterialPiece, to: MaterialPiece, kg: float) -> void:
	if kg <= 0.0:
		return
	var e := ink.thermal_energy_j * kg / ink.mass_kg
	ink.mass_kg -= kg
	ink.thermal_energy_j -= e
	to.mass_kg += kg
	to.thermal_energy_j += e
	to.lithic["ink_kg"] = float(to.lithic.get("ink_kg", 0.0)) + kg
	if ink.mass_kg <= 1e-7:
		ConstructionSystem.remove_piece(ctx, ink.id)


## Stempel (gehaltenes kleines Stück mit Zeichen) in weichen Ton drücken: alle lesbaren Zeichen auf einmal, spiegelverkehrt
## geschnitten, also richtig herum. Kein Schreiben – der Inhalt ist der des Stempels.
func stamp(cr: Creature, object_id: int) -> Dictionary:
	var src := docs.doc_on(cr.held_object_id)
	if src.is_empty() or (src["sections"] as Array).is_empty():
		return {"ok": false, "message": "kein Stempel in der Hand (Stück mit Zeichen)"}
	var sf := surface(object_id)
	if not sf["ok"] or str(sf["method"]) != "eindruecken":
		return {"ok": false, "message": "ein Stempel braucht weichen Ton"}
	var s0: Dictionary = src["sections"][0]
	var toks: Array = []
	for i in (s0["tokens"] as Array).size():
		toks.append(int(s0["tokens"][i]) if DocumentSystem.token_legible(ctx, s0, i) else 0)
	var mp: MaterialPiece = sf["piece"]
	var doc := docs.doc_on(object_id)
	if not doc.is_empty() and int(doc["sys"]) != int(src["sys"]):
		return {"ok": false, "message": "auf dem Träger steht schon eine andere Schrift"}
	if doc.is_empty():
		doc = docs.create(int(src["sys"]), cr.id, mp, int(sf["cap"]), "eindruecken", "siegel", "Abdruck")
		doc["carriers"][0]["mat"] = str(sf["mat"])
	var k := _carrier_index(doc, mp.id)
	if docs.free_places(doc, k) < toks.size():
		return {"ok": false, "message": "zu wenig freie Fläche"}
	docs.add_section(doc, k, str(s0["type"]), str(s0["fmt"]), toks, s0["statement"], int(s0["author"]), s0["src"], 1.0, s0["ref"])
	ctx.publish({"type": "seal_pressed", "actor": cr.id, "target": object_id, "position": cr.position, "consequences": {"doc": int(doc["id"]), "from": int(src["id"])}, "visibility_m": 4.0})
	return {"ok": true, "message": "Stempel abgedrückt (%d Zeichen)" % toks.size(), "doc": int(doc["id"])}


## Wachs glätten oder weichen Ton neu glattstreichen: Die Schrift ist weg, die Fläche wieder frei.
func smooth(cr: Creature, object_id: int) -> Dictionary:
	var doc := docs.doc_on(object_id)
	if doc.is_empty():
		return {"ok": false, "message": "da steht nichts"}
	var sf := surface(object_id)
	if not sf["ok"] or not str(sf["method"]) in ["wachs", "eindruecken"]:
		return {"ok": false, "message": "diese Fläche lässt sich nicht glätten"}
	var n := docs.erase_carrier(doc, _carrier_index(doc, (sf["piece"] as MaterialPiece).id))
	return {"ok": true, "message": "geglättet (%d Zeichen gelöscht)" % n, "signs": n}


## Tinte anrühren: Farbpulver (Stück mit lithic.kind pigment) und Wasser aus einem Gefäß oder Gewässer in Reichweite; ein getragenes
## Stück Nahrung mit klebrigem Saft (Beeren, Honig, Fett) dient als Bindemittel und wird anteilig verbraucht.
func mix_ink(cr: Creature, pigment_id: int) -> Dictionary:
	var ic: Dictionary = cfg.get("ink", {})
	var pw: MaterialPiece = ctx.material_pieces.get(pigment_id, null)
	if pw == null or str(pw.lithic.get("kind", "")) != "pigment" or pw.mass_kg < float(ic.get("min_pigment_kg", 0.002)):
		return {"ok": false, "message": "zu wenig Farbpulver"}
	var vessel := 0
	if ctx.farm != null:
		for v in SaveManager.sorted_keys(ctx.farm.water_in):
			if float(ctx.farm.water_in[v]) >= pw.mass_kg * float(ic.get("water_frac", 1.0)) and in_reach(cr, int(v), 1.3):
				vessel = int(v)
				break
	if vessel == 0 and not AbrasionSystem.water_near(ctx, cr.position, 1.5):
		return {"ok": false, "message": "kein Wasser in Reichweite"}
	var kg := pw.mass_kg
	var adh := float(ic.get("adhesion_plain", 0.35))
	var bind_kg := 0.0
	var it: FoodItem = ctx.items.get(cr.carried_item_id, null)
	if it != null and it.food_id in ic.get("binders", ["N001", "F016", "F006"]):
		bind_kg = minf(it.mass_kg, kg * float(ic.get("binder_frac", 0.3)))
		if bind_kg > 0.0:
			it.mass_kg -= bind_kg
			ctx.ledger.used_kg += bind_kg             # Nahrungsbilanz: als Werkstoff verbraucht
			adh = float(ic.get("adhesion_bound", 0.9))
			if it.mass_kg <= 1e-6:
				ctx.ledger.used_kg += it.mass_kg
				it.mass_kg = 0.0
				it.carrier_id = 0
				cr.carried_item_id = 0
				ctx.remove_item(it.id, "zu Tinte verarbeitet")
	var color := str(pw.lithic.get("color", "schwarz"))
	var side := pow((kg + bind_kg) / 1200.0, 1.0 / 3.0)
	var r := ConstructionSystem.new_piece(ctx, "ink", "lump", Vector3(side, side, side) * 1.24, pw.temperature_k(), pw.position, "gefertigt:#%d" % cr.id, "Tinte")
	if not r.get("ok", false):
		return r
	var ink: MaterialPiece = r["piece"]
	ink.mass_kg = kg + bind_kg
	ink.rescale_to_mass()
	ink.thermal_energy_j = ink.mass_kg * ink.material().specific_heat_solid * pw.temperature_k()
	ink.lithic = {"kind": "ink", "color": color, "adhesion": adh, "pigment_kg": kg, "binder_kg": bind_kg}
	ConstructionSystem.remove_piece(ctx, pw.id)
	if vessel != 0:
		ctx.farm.water_in[vessel] = float(ctx.farm.water_in[vessel]) - kg * float(ic.get("water_frac", 1.0))
	ctx.publish({"type": "ink_made", "actor": cr.id, "target": ink.id, "position": ink.position, "consequences": {"kg": snappedf(ink.mass_kg, 1e-5), "color": color, "bound": bind_kg > 0.0}, "visibility_m": 4.0})
	return {"ok": true, "id": ink.id, "message": "%.1f g Tinte (%s%s)" % [ink.mass_kg * 1000.0, color, ", mit Bindemittel" if bind_kg > 0.0 else ", ohne Bindemittel – haftet schlecht"]}


# ── Lesen ─────────────────────────────────────────

## Darf und kann das Wesen hier lesen? (§11)
func can_read(cr: Creature, object_id: int) -> Dictionary:
	var rc: Dictionary = cfg.get("read", {})
	var doc := docs.doc_on(object_id)
	if doc.is_empty() or float(doc["lost_t"]) >= 0.0:
		return {"ok": false, "message": "da steht nichts"}
	if not in_reach(cr, object_id, float(rc.get("reach_m", 1.3))):
		return {"ok": false, "message": "zu weit weg zum Lesen"}
	var by := ConstructionSystem.carrier_of(ctx, object_id)
	if by != 0 and by != cr.id:
		return {"ok": false, "message": "Wesen #%d hält die Aufzeichnung" % by}
	if light_at(cr.position) < float(rc.get("min_light", 0.12)):
		return {"ok": false, "message": "zu dunkel zum Lesen"}
	return {"ok": true, "doc": int(doc["id"])}


## Liegt der Träger dieses Abschnitts hier (in der Hand oder in Reichweite)? Lose Seiten eines Buchs können woanders sein.
func section_here(cr: Creature, doc: Dictionary, s: Dictionary) -> bool:
	var pid := int(doc["carriers"][int(s["carrier"])]["piece"])
	return pid != 0 and not (s["tokens"] as Array).is_empty() and in_reach(cr, pid, float(cfg.get("read", {}).get("reach_m", 1.3)))


## Verstandene Bedeutungen eines Abschnitts („“ = unbekannt oder unleserlich) und daraus – nur wenn nichts Nötiges fehlt – die Aussage.
func understand(cr: Creature, doc: Dictionary, s: Dictionary) -> Dictionary:
	var m: Array = []
	var known := 0
	for i in (s["tokens"] as Array).size():
		var sid := int(s["tokens"][i])
		if DocumentSystem.token_legible(ctx, s, i) and LiteracySystem.knows(ctx, cr, int(doc["sys"]), sid):
			m.append(symbols.meaning(int(doc["sys"]), sid))
			known += 1
		else:
			m.append("")
	var st := {}
	if not s.has("open") and not s.has("broken"):
		st = DocumentContent.decode(str(s["type"]), str(s["fmt"]), m, s.get("ref", {}))
	return {"meanings": m, "known": known, "total": m.size(), "statement": st}


func read_s(cr: Creature, doc: Dictionary, s: Dictionary) -> float:
	var rc: Dictionary = cfg.get("read", {})
	var u := understand(cr, doc, s)
	return maxf(float(rc.get("min_s", 3.0)), float(u["known"]) * float(rc.get("s_known", 0.6)) + float(int(u["total"]) - int(u["known"])) * float(rc.get("s_unknown", 1.4)))


## Autor bekannt? Nur wer das Schreiben gesehen hat oder ein verstandenes Namenszeichen findet, kennt ihn.
func known_author(cr: Creature, doc: Dictionary) -> int:
	if int(doc["author"]) == cr.id:
		return cr.id
	var seen: Dictionary = cr.tech.get("seen_writing", {})
	return int(seen.get(str(int(doc["id"])), 0))


## Ein gelesener Abschnitt wird zur dokumentierten Aussage des Lesers (§12) – mit Herkunft, Unsicherheit und dem, was er davon
## verstanden hat. Dieselbe Ursprungsaufzeichnung zählt bei Abschriften nicht als neue unabhängige Quelle.
func take_in(cr: Creature, doc: Dictionary, si: int) -> Dictionary:
	var s: Dictionary = doc["sections"][si]
	var u := understand(cr, doc, s)
	var st: Dictionary = u["statement"]
	for i in (s["tokens"] as Array).size():
		if str(u["meanings"][i]) != "":
			LiteracySystem.use(ctx, cr, int(doc["sys"]), int(s["tokens"][i]))
	var author := known_author(cr, doc)
	var trust := cr.relations.trust(author) if author != 0 and author != cr.id else (0.9 if author == cr.id else 0.5)
	var cert := snappedf(float(cfg.get("read", {}).get("certainty", 0.55)) * trust * 2.0 * docs.legibility(doc) * float(u["known"]) / float(maxi(1, int(u["total"]))), 0.001)
	var rec := {"doc": int(doc["id"]), "section": si, "t": ctx.now(), "type": str(s["type"]), "author": author, "known": int(u["known"]), "total": int(u["total"]),
		"statement": st.duplicate(true), "certainty": minf(cert, 0.95), "origin": (doc["origin"] as Dictionary).duplicate(), "src": (s["src"] as Dictionary).duplicate(), "note": ""}
	var list: Array = cr.tech.get("records", [])
	for i in range(list.size() - 1, -1, -1):
		var o: Dictionary = list[i]
		if int(o["doc"]) == int(doc["id"]) and int(o["section"]) == si:
			list.remove_at(i)
		elif not st.is_empty() and int(o["origin"]["doc"]) == int(doc["origin"]["doc"]) and int(o["doc"]) != int(doc["id"]) and JSON.stringify(o["statement"]) == JSON.stringify(st):
			rec["note"] = "gleicher Ursprung wie Aufzeichnung #%d – kein unabhängiger Beleg" % int(o["doc"])
	list.append(rec)
	while list.size() > int(cfg.get("read", {}).get("records_max", 40)):
		list.pop_front()
	cr.tech["records"] = list
	docs.stats["read"] = int(docs.stats["read"]) + 1
	if not st.is_empty():
		_apply(cr, doc, s, st, rec)
	ctx.publish({"type": "record_read", "actor": cr.id, "target": int(doc["carriers"][int(s["carrier"])]["piece"]), "position": cr.position,
		"consequences": {"doc": int(doc["id"]), "type": str(s["type"]), "known": int(u["known"]), "total": int(u["total"]), "understood": not st.is_empty()}, "visibility_m": 4.0})
	return {"ok": true, "record": rec, "understood": not st.is_empty()}


## Wirkung einer verstandenen Aussage auf den Geist des Lesers. Die Welt ändert sich dadurch nie.
func _apply(cr: Creature, doc: Dictionary, s: Dictionary, st: Dictionary, rec: Dictionary) -> void:
	var origin_author := int(s["src"].get("author", doc["origin"]["author"]))
	match str(st["type"]):
		"verfahren":
			if origin_author != cr.id and str(st["result"]) == "gut":
				ProceduralKnowledge.record_read(ctx, cr, str(st["key"]), int(doc["id"]), origin_author)
		"vergleich":
			# die bessere Fassung wird als „davon gelesen“ gemerkt – wert, sie selbst zu versuchen; geprüft wird sie nur durch eigene Ergebnisse
			if origin_author != cr.id:
				ProceduralKnowledge.record_read(ctx, cr, str(st["key"]), int(doc["id"]), origin_author)
		"ort":
			if str(st["what"]).begins_with("nahrung:") and origin_author != cr.id:
				var y := ctx.nav.ground_y(ctx.nav.world_to_col(Vector3(float(st["pos"][0]), 0, float(st["pos"][1])))) if ctx.nav != null else 0.0
				var u := {"id": 0, "speaker": 0, "listener": cr.id, "intent": "point_food", "certainty": float(rec["certainty"]), "text": DocumentContent.text(st, ctx),
					"statement": {"type": "food_source", "id": int(s.get("ref", {}).get("fid", 0)), "pos": [float(st["pos"][0]), y, float(st["pos"][1])], "kind": str(st["what"]).substr(8), "kg": 0.0},
					"source": {"kind": "aufzeichnung", "creature": origin_author, "t": float(s["src"].get("t", s["t"])), "chain": []}}
				ClaimEvaluator.hear(cr, u, ctx)
		"warnung":
			warn(cr, str(st["what"]), st["pos"], "gelesen", int(doc["id"]))
		"kalender":
			measures.learn_calendar(cr, str(st["pattern"]), int(st["days"]), "gelesen", int(doc["id"]))
		"regel":
			if ctx.society != null and int(st.get("nid", 0)) != 0:
				ctx.society.norms.learn(cr.id, int(st["nid"]), "gelesen", float(rec["certainty"]))
		"deutung":
			if ctx.society != null and int(st.get("iid", 0)) != 0:
				ctx.society.religion.adopt(cr, int(st["iid"]), int(rec["author"]))
		"katalog":
			var kc: Dictionary = cr.tech.get("catalogs", {})
			kc[str(int(doc["id"]))] = {"t": ctx.now(), "docs": (st["docs"] as Array).duplicate()}
			cr.tech["catalogs"] = kc


## Wie steht die gelesene Aussage zu dem, was das Wesen seither selbst erlebt hat? (§12, §17; abgeleitet, nichts gespeichert)
func record_status(cr: Creature, rec: Dictionary) -> String:
	var st: Dictionary = rec.get("statement", {})
	if st.is_empty():
		return "nicht verstanden" if int(rec["known"]) == 0 else "teilweise verstanden"
	if str(st["type"]) == "verfahren":
		var e: Dictionary = cr.tech["procedures"].get(str(st["key"]), {})
		if e.is_empty():
			return "ungeprüft"
		var own: Dictionary = e["own"]
		if int(own["successes"]) > 0:
			return "bestätigt (selbst gelungen)" if str(st["result"]) == "gut" else "widersprochen (selbst gelungen)"
		if int(own["attempts"]) >= 2:
			return "widersprochen (%d eigene Fehlschläge)" % int(own["attempts"]) if str(st["result"]) == "gut" else "bestätigt (misslingt auch selbst)"
	elif str(st["type"]) == "vergleich":
		var other := ProcedureReview.with_part(str(st["key"]), int(st["at"]), str(st["other"]))
		var c := ProcedureReview.compare(ctx, cr, str(st["key"]), other)
		if not c.is_empty():
			return "bestätigt (eigene Ergebnisse)" if str(c["key"]) == str(st["key"]) else "widersprochen (eigene Ergebnisse)"
	return "ungeprüft"


# ── Bücher (§9) ───────────────────────────────────

## Mehrere beschriebene oder leere Träger mit einer Schnur zu einem Buch verbinden (Verbund „Buch“, Verbindung „heftung“).
## Tafeln brauchen ein Loch (1.8 gebohrt oder vor dem Brennen gestochen), Blätter werden mit Werkzeug oder Dorn durchstochen.
## Die Seiten behalten ihre Zeichen; die einzelnen Aufzeichnungen gehen in der des Buchs auf (keine Verdopplung).
func bind_book(cr: Creature, page_ids: Array, cord_id: int) -> Dictionary:
	var bc: Dictionary = cfg.get("book", {})
	if page_ids.size() < int(bc.get("min_pages", 2)) or page_ids.size() > int(bc.get("max_pages", 24)):
		return {"ok": false, "message": "ein Buch braucht %d bis %d Seiten" % [int(bc.get("min_pages", 2)), int(bc.get("max_pages", 24))]}
	var cord: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	if cord == null or cord.shape != "cord" or cord.assembly_id != 0 or not in_reach(cr, cord_id, 1.5):
		return {"ok": false, "message": "keine freie Schnur in Reichweite"}
	if cord.dims_m.x < float(bc.get("cord_m_per_page", 0.06)) * float(page_ids.size()):
		return {"ok": false, "message": "die Schnur ist zu kurz"}
	var pages: Array = []
	var sys := 0
	var sources: Array = []
	var sheets := 0
	for pid in page_ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(pid), null)
		if mp == null or mp.assembly_id != 0 or not in_reach(cr, int(pid), 1.5) or mp in pages:
			return {"ok": false, "message": "Seite #%d ist nicht frei in Reichweite" % int(pid)}
		var d := docs.doc_on(int(pid))
		if d.is_empty() and not surface(int(pid), false)["ok"]:
			return {"ok": false, "message": "#%d ist kein Schreibträger" % int(pid)}
		if not d.is_empty():
			if sys != 0 and int(d["sys"]) != sys:
				return {"ok": false, "message": "die Seiten tragen verschiedene Schriften"}
			sys = int(d["sys"])
			if not d in sources:
				sources.append(d)
		if PaperSystem.is_sheet(mp) or str(mp.lithic.get("prepared", "")) == "pergament":
			sheets += 1
		elif int(mp.lithic.get("holes", 0)) < 1:
			return {"ok": false, "message": "Tafel #%d hat kein Loch für die Schnur" % int(pid)}
		pages.append(mp)
	if sources.is_empty():
		return {"ok": false, "message": "auf keiner Seite steht etwas"}
	var label := "Kodex" if sheets == pages.size() else "Tafelbuch"
	for mp in pages:
		if cr.held_object_id == (mp as MaterialPiece).id:
			cr.held_object_id = 0
		ConstructionSystem.set_carrier(ctx, (mp as MaterialPiece).id, 0)
		StorageSystem.forget_piece(ctx, (mp as MaterialPiece).id)
	if cr.held_object_id == cord_id:
		cr.held_object_id = 0
	ConstructionSystem.set_carrier(ctx, cord_id, 0)
	var a := WaxCraft._assembly(ctx, label, cr.position)
	for i in pages.size():
		ConstructionSystem._attach(ctx, a, pages[i], "seite", 0.0)
	ConstructionSystem._attach(ctx, a, cord, "binding", 0.0)
	a.grip_part_id = (pages[0] as MaterialPiece).id
	a.connections.append({"id": 1, "a": (pages[0] as MaterialPiece).id, "b": (pages[1] as MaterialPiece).id, "method": "heftung", "binding_id": cord.id, "capacity_j": 0.0, "quality": 1.0,
		"fit": 1.0, "skill": 1.0, "fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now(), "pages": pages.map(func(x): return (x as MaterialPiece).id)})
	ConstructionSystem.sync_positions(ctx)
	# Aufzeichnung des Buchs: Träger in Seitenreihenfolge, Abschnitte ziehen mit ihren Trägern um
	var nd := {"id": docs.next_id, "sys": sys, "author": cr.id if sources.size() > 1 else int(sources[0]["author"]), "t": ctx.now(), "kind": "kodex" if label == "Kodex" else "tafelbuch",
		"label": label, "carriers": [], "sections": [], "origin": {}, "chain": [], "version_of": 0, "lost_t": -1.0, "merged_into": 0}
	docs.next_id += 1
	docs.docs[int(nd["id"])] = nd
	for mp in pages:
		var p: MaterialPiece = mp
		var d: Dictionary = docs.docs[docs.by_piece[p.id]] if docs.by_piece.has(p.id) else {}
		if d.is_empty():
			var sf := surface(p.id)
			docs.add_carrier(nd, p, int(sf["cap"]), str(sf["method"]))
			nd["carriers"][-1]["mat"] = str(sf["mat"])
			continue
		var ok := _carrier_index(d, p.id)
		var nk: int = (nd["carriers"] as Array).size()
		(nd["carriers"] as Array).append((d["carriers"][ok] as Dictionary).duplicate(true))
		for s in d["sections"]:
			if int(s["carrier"]) == ok:
				var t: Dictionary = (s as Dictionary).duplicate(true)
				t["carrier"] = nk
				(nd["sections"] as Array).append(t)
		docs.by_piece[p.id] = int(nd["id"])
		p.lithic["doc"] = int(nd["id"])
	nd["origin"] = (sources[0]["origin"] as Dictionary).duplicate() if sources.size() == 1 else {"doc": int(nd["id"]), "author": cr.id, "t": ctx.now()}
	if sources.size() == 1:
		nd["chain"] = (sources[0]["chain"] as Array).duplicate(true)
	for d in sources:
		var left := false
		for k in (d["carriers"] as Array).size():
			var pc := int(d["carriers"][k]["piece"])
			if pc != 0 and int(docs.by_piece.get(pc, 0)) == int(d["id"]):
				left = true                  # eine Seite der alten Aufzeichnung blieb draußen
			elif pc != 0:
				d["carriers"][k]["piece"] = 0
				d["carriers"][k]["gone"] = "im Buch #%d" % int(nd["id"])
				for i in range((d["sections"] as Array).size() - 1, -1, -1):
					if int(d["sections"][i]["carrier"]) == k:
						(d["sections"] as Array).remove_at(i)
		if not left:
			d["merged_into"] = int(nd["id"])
	ctx.publish({"type": "book_bound", "actor": cr.id, "target": a.id, "position": cr.position,
		"consequences": {"doc": int(nd["id"]), "pages": pages.size(), "label": label, "mass_kg": snappedf(ConstructionSystem.mass_of(ctx, a.id), 0.001)}, "visibility_m": 5.0})
	return {"ok": true, "id": a.id, "doc": int(nd["id"]), "message": "%s aus %d Seiten gebunden" % [label, pages.size()]}


# ── Kerbholz für Tage ─────────────────────────────

## Eine Tageskerbe in den Stab ritzen: ein Strich mehr in der Zählung „tag“. Der Stab ist die Zählung – ohne Platz geht es nicht weiter.
func notch_day_on(cr: Creature, stick_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(stick_id, null)
	if mp == null or mp.shape != "rod":
		return {"ok": false, "message": "kein Kerbholz (Stab)"}
	var sf := surface(stick_id)
	if not sf["ok"]:
		return sf
	var day := ctx.day_night.day_number(ctx.now()) if ctx.day_night != null else 0
	var moon := -1.0
	if ctx.sky_sense != null:
		moon = float((ctx.sky_sense.sense.get(cr.id, {}) as Dictionary).get("nacht_mond", -1.0))
	var doc := docs.doc_on(stick_id)
	var sys := LiteracySystem.main_system(ctx, cr)
	if doc.is_empty():
		if sys == 0:
			sys = _found_script(cr, stick_id)
		doc = docs.create(sys, cr.id, mp, int(sf["cap"]), str(sf["method"]), "kerbholz", "Kerbholz")
		doc["carriers"][0]["mat"] = str(sf["mat"])
		var ts := _sign(cr, sys, "tag")
		docs.add_section(doc, 0, "zahl", "", [ts], {"type": "zahl", "what": "tag", "n": 0}, cr.id, {"doc": int(doc["id"]), "author": cr.id, "t": ctx.now()}, 1.0)
	var s: Dictionary = {}
	for x in doc["sections"]:
		if str(x["type"]) == "zahl" and str((x["statement"] as Dictionary).get("what", "")) == "tag":
			s = x
	if s.is_empty():
		return {"ok": false, "message": "auf dem Stab steht etwas anderes"}
	if docs.free_places(doc, 0) < 1:
		return {"ok": false, "message": "der Stab ist voll"}
	var r := measures.notch_day(cr, day, moon)
	if not r["ok"]:
		return r
	var one := _sign(cr, int(doc["sys"]), "zahl:1")
	(s["tokens"] as Array).append(one)
	(s["legible"] as Array).append(1.0)
	s["statement"]["n"] = int(s["statement"]["n"]) + 1
	doc["carriers"][0]["snap"] = docs._snap(mp)
	docs.touch(mp)
	ctx.publish({"type": "tally_notched", "actor": cr.id, "target": stick_id, "position": cr.position, "consequences": {"what": "tag", "n": int(s["statement"]["n"])}, "visibility_m": 3.0})
	return r


# ── Was ein Wesen festhalten könnte ───────────────

## Aussagen aus dem EIGENEN Wissen, geordnet nach Wert für die Zukunft: [{statement, ref, w, why}].
func topics(cr: Creature) -> Array:
	var out: Array = []
	for key in SaveManager.sorted_keys(cr.tech["procedures"]):
		var e: Dictionary = cr.tech["procedures"][key]
		if str(e["level"]) != "erfolgreich" or _recorded(cr, "verfahren", str(key)):
			continue
		var own: Dictionary = e["own"]
		out.append({"statement": {"type": "verfahren", "key": str(key), "result": "gut"}, "ref": {}, "w": 1.0 + 0.1 * minf(10.0, float(own["successes"])), "why": "selbst gelungen"})
	for key2 in SaveManager.sorted_keys(cr.tech["procedures"]):      # §17: auf einen Fehlschlag hinweisen
		var ow: Dictionary = cr.tech["procedures"][key2]["own"]
		if int(ow["attempts"]) >= int(ProcedureReview.rcfg(ctx).get("min_attempts", 3)) and int(ow["successes"]) == 0 and not _recorded(cr, "verfahren", "%s|schlecht" % str(key2)):
			out.append({"statement": {"type": "verfahren", "key": str(key2), "result": "schlecht"}, "ref": {}, "w": 0.8, "why": "mehrmals selbst misslungen"})
			break
	for rv in ProcedureReview.all(ctx, cr):                          # §17: eine bessere Fassung festhalten
		var other := str(ProcedureReview.parts(str(rv["over"]))[int(rv["at"])])
		if not _recorded(cr, "vergleich", "%s<%s" % [str(rv["key"]), other]):
			out.append({"statement": {"type": "vergleich", "key": str(rv["key"]), "at": int(rv["at"]), "other": other, "by": str(rv["by"])}, "ref": {}, "w": 1.5, "why": "eigene Versuche verglichen"})
			break
	var best := {}
	var bn := 0.0
	for fid in cr.food_memory:
		var fm: Dictionary = cr.food_memory[fid]
		var pos = fm.get("pos", null)
		if pos == null or _recorded(cr, "ort", str(fid)):
			continue
		var kg := float(fm.get("available_kg", 0.0))
		if kg > bn and str(fm.get("kind", "")) != "item":
			bn = kg
			best = {"fid": int(str(fid)), "pos": pos, "food": str(fm.get("kind", ""))}
	if not best.is_empty() and str(best["food"]) != "":
		var p = best["pos"]
		var xz: Array = [p.x, p.z] if p is Vector3 else [float(p[0]), float(p[2])]
		out.append({"statement": {"type": "ort", "what": "nahrung:%s" % str(best["food"]), "pos": xz}, "ref": {"fid": int(best["fid"])}, "w": 0.6, "why": "ergiebiger Ort"})
	for pat in SaveManager.sorted_keys(cr.tech.get("calendar", {})):
		var ce: Dictionary = cr.tech["calendar"][pat]
		if str(ce.get("src", "")) == "beobachtet" and not _recorded(cr, "kalender", str(pat)):
			out.append({"statement": {"type": "kalender", "pattern": str(pat), "days": int(ce["days"])}, "ref": {}, "w": 1.4, "why": "eigene Himmelsbeobachtung"})
	if ctx.society != null:
		for nid in SaveManager.sorted_keys(ctx.society.norms.norms):
			var n: Dictionary = ctx.society.norms.norms[nid]
			if (n["known_by"] as Dictionary).has(cr.id) and not _recorded(cr, "regel", str(nid)):
				out.append({"statement": {"type": "regel", "rule": str(n.get("type", "")), "nid": int(nid)}, "ref": {"nid": int(nid)}, "w": 0.7, "why": "Regel der Gemeinschaft"})
				break
		var pi: Dictionary = ctx.society.religion.personal.get(cr.id, {})
		for iid in SaveManager.sorted_keys(pi):
			if float(pi[iid]) >= 0.5 and not _recorded(cr, "deutung", str(iid)):
				var cl: Dictionary = ctx.society.religion.interpretations[iid]["claim"]
				out.append({"statement": {"type": "deutung", "event": str(cl["event"]), "cause": str(cl["cause"]), "iid": int(iid)}, "ref": {"iid": int(iid)}, "w": 0.6, "why": "eigene Deutung"})
				break
	for aid in SaveManager.sorted_keys(cr.tech.get("threats", {})):
		var th: Dictionary = cr.tech["threats"][aid]
		if th.has("pos") and not _recorded(cr, "warnung", str(aid)) and ctx.now() - float(th["t"]) < 5.0 * 600.0:
			out.append({"statement": {"type": "warnung", "what": "tier:%s" % str(th["species"]), "pos": [float(th["pos"][0]), float(th["pos"][1])]}, "ref": {"an": int(str(aid))}, "w": 1.3, "why": "dort gebissen worden"})
	var stock := _stock_topic(cr)
	if not stock.is_empty():
		out.append(stock)
	for oid in SaveManager.sorted_keys(cr.tech.get("measured", {})):
		var mo: MaterialPiece = ctx.material_pieces.get(int(str(oid)), null)
		if mo != null and int(cr.tech["measured"][oid]["halves"]) >= 2 and not _recorded(cr, "mass", str(oid)):
			out.append({"statement": {"type": "mass", "what": "stoff:%s" % mo.material_id, "n": int(cr.tech["measured"][oid]["halves"]) / 2, "unit": "stab"}, "ref": {"obj": int(str(oid))}, "w": 0.5, "why": "selbst gemessen"})
			break
	out.sort_custom(func(a, b): return float(a["w"]) > float(b["w"]))
	return out


## Bestandsliste: gleiche Stücke an einem bekannten Lagerplatz in der Nähe zählen (die älteste Verwendung von Zahlzeichen im Spiel).
func _stock_topic(cr: Creature) -> Dictionary:
	for sid in SaveManager.sorted_keys(ctx.storages):
		var sp: StoragePlace = ctx.storages[sid]
		if ctx.distance_xz(cr.position, sp.position) > float(cfg.get("decision", {}).get("radius_m", 10.0)) or not (cr.tech["objects"].has(int(sid)) or sp.created_by == cr.id):
			continue
		var n := {}
		for e in sp.contents:
			var mp: MaterialPiece = ctx.material_pieces.get(int(e), null)
			if mp != null and not docs.by_piece.has(mp.id):
				n[mp.material_id] = int(n.get(mp.material_id, 0)) + 1
		for mat in SaveManager.sorted_keys(n):
			if int(n[mat]) >= int(cfg.get("decision", {}).get("stock_min", 3)) and not _recorded(cr, "zahl", "%d:%s" % [int(sid), mat]):
				return {"statement": {"type": "zahl", "what": "stoff:%s" % mat, "n": int(n[mat])}, "ref": {"storage": int(sid)}, "w": 0.7, "why": "Vorrat gezählt"}
	return {}


## Eine Aufzeichnung, die das Wesen als solche kennt (selbst geschrieben, gelesen oder beim Schreiben gesehen), nimmt es nicht als Rohstoff.
## Wer nichts davon weiß, sieht nur ein Stück Holz – so gehen Aufzeichnungen auch verloren.
static func kept(p_ctx: LifeContext, cr: Creature, piece_id: int) -> bool:
	if p_ctx.writing == null or cr == null or not p_ctx.writing.docs.by_piece.has(piece_id):
		return false
	var did := int(p_ctx.writing.docs.by_piece[piece_id])
	if int(p_ctx.writing.docs.docs[did]["author"]) == cr.id or (cr.tech.get("seen_writing", {}) as Dictionary).has(str(did)):
		return true
	for r in cr.tech.get("records", []):
		if int(r["doc"]) == did:
			return true
	return false


## Gelesene Warnung und eigener Biss: Orte, die das Wesen beim Erkunden meidet.
func warn(cr: Creature, what: String, pos: Array, src: String, doc: int) -> void:
	var wd: Dictionary = cr.tech.get("warnings", {})
	wd["%d,%d" % [int(roundf(float(pos[0]))), int(roundf(float(pos[1])))]] = {"what": what, "t": snappedf(ctx.now(), 0.1), "src": src, "doc": doc}
	while wd.size() > int(cfg.get("decision", {}).get("warnings_max", 12)):
		wd.erase(wd.keys()[0])
	cr.tech["warnings"] = wd


func warned_at(cr: Creature, x: float, z: float) -> bool:
	var wd: Dictionary = cr.tech.get("warnings", {})
	if wd.is_empty():
		return false
	var dc: Dictionary = cfg.get("decision", {})
	var r := float(dc.get("warn_radius_m", 12.0))
	for k in wd:
		var xz := str(k).split(",")
		if ctx.now() - float(wd[k]["t"]) < float(dc.get("warn_days", 10.0)) * 600.0 and Vector2(float(xz[0]) - x, float(xz[1]) - z).length() <= r:
			return true
	return false


func note_recorded(cr: Creature, st: Dictionary, ref: Dictionary) -> void:
	var w: Dictionary = cr.tech.get("written", {})
	w["%s:%s" % [str(st["type"]), _topic_id(st, ref)]] = ctx.now()
	cr.tech["written"] = w


func _topic_id(st: Dictionary, ref: Dictionary) -> String:
	match str(st["type"]):
		"verfahren":
			return str(st["key"]) + ("|schlecht" if str(st.get("result", "gut")) != "gut" else "")
		"vergleich":
			return "%s<%s" % [str(st["key"]), str(st["other"])]
		"ort":
			return str(int(ref.get("fid", 0)))
		"kalender":
			return str(st["pattern"])
		"regel":
			return str(int(st.get("nid", 0)))
		"deutung":
			return str(int(st.get("iid", 0)))
		"warnung":
			return str(int(ref.get("an", 0)))
		"zahl":
			return "%d:%s" % [int(ref.get("storage", 0)), str(st["what"]).trim_prefix("stoff:")]
		"mass":
			return str(int(ref.get("obj", 0)))
	return ""


func _recorded(cr: Creature, type: String, id: String) -> bool:
	return (cr.tech.get("written", {}) as Dictionary).has("%s:%s" % [type, id])


## Wer das Schreiben gesehen hat, kennt später den Autor (Perception.broadcast → WritingModule).
func on_event(ev: Dictionary, seen_by: Array) -> void:
	if str(ev.get("type", "")) != "record_written":
		return
	var cs: Dictionary = ev.get("consequences", {})
	for cid in seen_by:
		var cr := ctx.creature(int(cid))
		if cr == null or int(ev["actor"]) == cr.id:
			continue
		var sw: Dictionary = cr.tech.get("seen_writing", {})
		sw[str(int(cs["doc"]))] = int(ev["actor"])
		while sw.size() > 40:
			sw.erase(sw.keys()[0])
		cr.tech["seen_writing"] = sw


# ── Speichern, Prüfung, Kennzahlen ────────────────

func to_dict() -> Dictionary:
	return {"writing_on": true, "symbols": symbols.to_dict(), "documents": docs.to_dict(), "collections": collections.to_dict(),
		"measures": measures.to_dict(), "paper": paper.to_dict(), "acc": _acc}


func from_dict(d: Dictionary) -> Array:
	symbols.from_dict(d.get("symbols", {}))
	var errs := docs.from_dict(d.get("documents", {}))
	collections.from_dict(d.get("collections", {}))
	measures.from_dict(d.get("measures", {}))
	paper.from_dict(d.get("paper", {}))
	_acc = float(d.get("acc", 0.0))
	return errs


## Zeichensysteme, von denen kein lebendes Wesen mehr ein Zeichen versteht (§16: verlorene Schrift).
func lost_scripts() -> Array:
	var out: Array = []
	for sys in SaveManager.sorted_keys(symbols.systems):
		var alive := false
		for cid in ctx.creatures:
			var cr: Creature = ctx.creatures[cid]
			if cr.alive and not LiteracySystem.known_signs(ctx, cr, int(sys)).is_empty():
				alive = true
				break
		if not alive:
			out.append(int(sys))
	return out


func metrics() -> Dictionary:
	var literate := 0
	for cid in ctx.creatures:
		var cr: Creature = ctx.creatures[cid]
		if cr.alive and LiteracySystem.main_system(ctx, cr) != 0:
			literate += 1
	return {"zeichensysteme": symbols.systems.size(), "aufzeichnungen": docs.open_docs().size(), "geschrieben": int(docs.stats["written"]), "abschriften": int(docs.stats["copied"]),
		"gelesen": int(docs.stats["read"]), "verloren": int(docs.stats["lost"]), "schriftkundig": literate, "sammlungen": collections.items.size()}


func audit() -> Array:
	return docs.audit() + collections.audit() + measures.audit() + paper.audit()
