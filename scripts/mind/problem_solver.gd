class_name ProblemSolver
extends RefCounted
## Alpha 1.8 (Roadmap Muss 6, Abschnitt 9.2): Problemlöse-Schleife – eine Quelle von Versuchsplänen für den
## ExperimentSystem (Prompt 6), kein zweiter Entscheider. Ablauf:
##   Bedarf (Anlass aus der Welt, cr.tech.needs) → Hindernis (welche Funktion fehlt) → Ideen (eigenes Wissen,
##   Beobachtung, Hörensagen, Analogie, Modellvorschlag, Neugier) → Versuch (nur vorhandene Handlungen) →
##   Ergebnis messen (Geometrie des Produkts, LithicForm) → Gedächtnis (Verfahren mit Erfolgsrate) → Weitergabe
##   (andere sehen das Ergebnis: on_observation).
## Bedarfe in 1.8 (technology.json → problems):
##   spitze    – Fischen gelingt selten (FishSystem: eigene Versuche/Fänge) → angespitzter Stock (stechen hilft beim Fang)
##   behaelter – viele einzelne Gänge zum Vorrat (FoodStoreSystem) → Korb flechten
##   stab      – Teilproblem (Alpha 1.10): für „spitze“ fehlt ein Holzstab → Ast abbrechen (GatherBehavior)
##   schneide  – Teilproblem, wenn für „spitze“ keine Schneide bekannt ist; oder eine scharfe Bruchkante gesehen
## Neue Versionen melden weitere Bedarfe und Pläne hier an, ohne die Schleife umzubauen.

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.tc("problems")


## Bedarf vermerken (Stärke 0..1, mit Grund). Stärkere Anlässe überschreiben schwächere.
static func note_need(cr: Creature, need: String, strength: float, why: String, ctx: LifeContext) -> void:
	var ns: Dictionary = cr.tech.get("needs", {})
	var cur: Dictionary = ns.get(need, {})
	var s := _current(cur, ctx)
	if strength >= s:
		ns[need] = {"s": clampf(strength, 0.0, 1.0), "t": snappedf(ctx.now(), 0.1), "why": why}
	cr.tech["needs"] = ns


## Bedarf mit Abklingen (half_life_s).
static func _current(n: Dictionary, ctx: LifeContext) -> float:
	if n.is_empty():
		return 0.0
	var hl := float(cfg(ctx).get("half_life_s", 3000.0))
	return float(n["s"]) * pow(0.5, maxf(0.0, ctx.now() - float(n["t"])) / hl)


static func need(cr: Creature, need_id: String, ctx: LifeContext) -> float:
	return _current(cr.tech.get("needs", {}).get(need_id, {}), ctx)


static func clear_need(cr: Creature, need_id: String) -> void:
	var ns: Dictionary = cr.tech.get("needs", {})
	ns.erase(need_id)
	cr.tech["needs"] = ns


## Idee für ein Verfahren: Quelle und Sicherheit aus dem, was das Wesen weiß (nie aus Simulationsdaten).
static func idea(cr: Creature, key: String, analogy_keys: Array, ctx: LifeContext) -> Dictionary:
	var c := cfg(ctx)
	var e: Dictionary = cr.tech["procedures"].get(key, {})
	if not e.is_empty():
		var lv := str(e.get("level", ""))
		var conf := float(e.get("confidence", 0.0))
		var src: String = {"erfolgreich": "eigenes Wissen", "versucht": "eigener Versuch", "zugesehen": "Beobachtung", "gehört": "Hörensagen"}.get(lv, "Wissen")
		return {"source": src, "confidence": maxf(conf, float(c.get("min_conf_" + lv, 0.2)))}
	for ak in analogy_keys:
		for pk in cr.tech["procedures"]:
			if str(pk).begins_with(str(ak)):
				return {"source": "Analogie (%s)" % ProceduralKnowledge.describe_key(str(pk)), "confidence": float(c.get("analogy_conf", 0.3))}
	if not hypothesis_for_key(cr, key, true).is_empty():
		return {"source": "Modellvorschlag (ungeprüft)", "confidence": float(c.get("model_conf", 0.35))}
	return {"source": "Neugier (Versuch und Irrtum)", "confidence": float(c.get("curiosity_conf", 0.15)) * (0.5 + cr.personality.v("neugier"))}


## Hypothese (Modellvorschlag), deren Schritte zu dieser Verfahrensart passen (abschlagen → knap, anspitzen → abrade,
## flechten → fiber). only_open: nur ungeprüfte.
static func hypothesis_for_key(cr: Creature, key: String, only_open: bool) -> Dictionary:
	var op: String = {"abschlagen": "knap", "anspitzen": "abrade", "flechten": "fiber"}.get(ProceduralKnowledge.kind_of(key), "")
	for h in cr.tech.get("hypotheses", []):
		if only_open and str(h.get("status", "")) != "ungeprüft":
			continue
		if str(h.get("procedure_key", "")) == key:
			return h
		for st in h.get("steps", []):
			if op != "" and str(st.get("op", "")) == op:
				return h
	return {}


## Versuchspläne aus den Bedarfen (für ExperimentSystem.candidates): [{"plan", "novelty", "risk", "need"}].
static func candidates(cr: Creature, ctx: LifeContext) -> Array:
	var out: Array = []
	var c := cfg(ctx)
	var w := float(c.get("weight", 0.8))
	var objs: Dictionary = cr.tech["objects"]
	# Teilproblem: wer eine Spitze braucht und keine Schneide kennt, braucht zuerst eine Schneide
	var n_tip := need(cr, "spitze", ctx)
	if n_tip > 0.05 and _known(cr, ctx, func(e): return "schneiden" in e.get("funktionen", []) or "schaben" in e.get("funktionen", [])).is_empty():
		if need(cr, "schneide", ctx) < n_tip:
			note_need(cr, "schneide", n_tip, "für eine Spitze fehlt eine Schneide", ctx)
	# schneide: Schlagstein + Feuersteinknolle → Abschlag
	var n_cut := need(cr, "schneide", ctx)
	if n_cut > 0.05:
		var hammers := _known(cr, ctx, func(e): return str(e.get("aussehen", "")) in ["stone", "flint"] and str(e.get("form", "")) == "lump" and str(e.get("gewicht", "leicht")) in ["leicht", "mittel"])
		var cores := _known(cr, ctx, func(e): return str(e.get("aussehen", "")) == "flint" and str(e.get("form", "")) == "lump")
		for core in cores:
			for ham in hammers:
				if int(ham["id"]) == int(core["id"]):
					continue
				var key := "abschlagen:%s>flint" % str(ham.get("aussehen", "stone"))
				var idv := idea(cr, key, ["schlagen:stone", "schlagen:flint"], ctx)
				var edge := _edge_guess(cr, ctx, int(core["id"]))
				out.append({"plan": {"kind": "problem", "question": "Bekomme ich eine scharfe Kante, wenn ich mit #%d von #%d abschlage?" % [int(ham["id"]), int(core["id"])],
					"expected": "Abschlag mit scharfer Kante", "procedure_key": key, "need": "schneide", "idea_source": idv["source"],
					"steps": [{"op": "equip", "obj": int(ham["id"])}, {"op": "knap", "target": int(core["id"]), "params": {"edge": edge, "depth_m": float(c.get("depth_m", 0.005)), "strikes": int(c.get("strikes", 3))}}],
					"source": "Problemlösen: %s (%s)" % [str(cr.tech["needs"]["schneide"].get("why", "")), idv["source"]]},
					"novelty": 0.6, "risk": 0.15, "need": _need_u(w, n_cut, float(idv["confidence"]))})
				break
	# spitze: Schneide + Holzstab → anspitzen
	if n_tip > 0.05:
		var blades := _known(cr, ctx, func(e): return "schneiden" in e.get("funktionen", []) or "schaben" in e.get("funktionen", []))
		var rods := _known(cr, ctx, func(e): return str(e.get("aussehen", "")) == "wood" and str(e.get("form", "")) == "rod" and not "stechen" in e.get("funktionen", []))
		if rods.is_empty() and not blades.is_empty() and need(cr, "stab", ctx) < n_tip:
			note_need(cr, "stab", n_tip, "für eine Spitze fehlt ein Stab", ctx)      # Alpha 1.10 (B15): GatherBehavior bricht einen Ast
		for bl in blades:
			for rod in rods:
				var key2 := "anspitzen:%s>wood" % str(bl.get("aussehen", "flint"))
				var id2 := idea(cr, key2, ["abschlagen:", "schlagen:"], ctx)
				out.append({"plan": {"kind": "problem", "question": "Wird Stab #%d spitz, wenn ich mit #%d daran schabe?" % [int(rod["id"]), int(bl["id"])],
					"expected": "Stab mit Spitze", "procedure_key": key2, "need": "spitze", "idea_source": id2["source"],
					"steps": [{"op": "equip", "obj": int(bl["id"])}, {"op": "abrade", "target": int(rod["id"]), "params": {"op": "scrape", "end": true, "until": "stechen", "max_s": float(c.get("scrape_s", 300.0))}}],
					"source": "Problemlösen: %s (%s)" % [str(cr.tech["needs"]["spitze"].get("why", "")), id2["source"]]},
					"novelty": 0.5, "risk": 0.05, "need": _need_u(w, n_tip, float(id2["confidence"]))})
				break
			break
	# behaelter: Fasern von Pflanzen sammeln, Korb flechten
	var n_box := need(cr, "behaelter", ctx)
	if n_box > 0.05 and ctx.ecology != null:
		var plants := _fiber_plants(cr, ctx, float(c.get("fiber_radius_m", 12.0)), int(c.get("fiber_plants", 3)))
		if plants.size() >= 2:
			var key3 := "flechten:korb"
			var id3 := idea(cr, key3, ["verbinden:lashing"], ctx)
			var steps: Array = [{"op": "release"}]
			for pl in plants:
				steps.append({"op": "fiber", "pos": [pl.position.x, pl.position.y, pl.position.z], "params": {"op": "gather", "plant": pl.id, "kg": float(c.get("fiber_kg", 0.06))}})
			steps.append({"op": "fiber", "params": {"op": "weave", "kind": "basket", "auto": true}})
			out.append({"plan": {"kind": "problem", "question": "Kann ich aus Halmen einen Behälter flechten, um mehr auf einmal zu tragen?", "expected": "Korb",
				"procedure_key": key3, "need": "behaelter", "idea_source": id3["source"], "steps": steps,
				"source": "Problemlösen: %s (%s)" % [str(cr.tech["needs"]["behaelter"].get("why", "")), id3["source"]]},
				"novelty": 0.5, "risk": 0.05, "need": _need_u(w, n_box, float(id3["confidence"]))})
	return out


## Nutzenanteil „Bedarf“: Not macht erfinderisch – ein starker Bedarf treibt auch unsichere Ideen an,
## eine sichere Idee zählt mehr (Anteil base_share unabhängig von der Sicherheit).
static func _need_u(w: float, need_s: float, conf: float) -> float:
	return w * need_s * (0.4 + 0.6 * conf)


static func _known(cr: Creature, ctx: LifeContext, pred: Callable) -> Array:
	var out: Array = []
	for id in cr.tech["objects"]:
		var e: Dictionary = cr.tech["objects"][id]
		if not ctx.material_pieces.has(int(id)):
			continue
		var carrier := ConstructionSystem.carrier_of(ctx, int(id))
		if carrier != 0 and carrier != cr.id:
			continue
		if pred.call(e):
			out.append(e)
	out.sort_custom(func(a, b): return float(a.get("d", 99.0)) < float(b.get("d", 99.0)))
	return out


## Schlagkante: wer den Kern untersucht hat, wählt die flachste Kante unter 90°, sonst eine nach Startwert.
static func _edge_guess(cr: Creature, ctx: LifeContext, core_id: int) -> int:
	var mp: MaterialPiece = ctx.material_pieces.get(core_id, null)
	if mp == null:
		return 0
	KnappingSystem.ensure_core(ctx, mp)
	var edges: Array = mp.lithic.get("edges", [])
	var e: Dictionary = cr.tech["objects"].get(core_id, {})
	if e.has("untersucht_t"):
		var best := 0
		var ba := 999.0
		for i in edges.size():
			var a := float(edges[i]["angle_deg"])
			if a < 90.0 and a >= 45.0 and absf(a - 70.0) < ba:
				ba = absf(a - 70.0)
				best = i
		return best
	return (cr.id * 7 + int(cr.tech.get("experiment_id", 0))) % maxi(1, edges.size())


static func _fiber_plants(cr: Creature, ctx: LifeContext, radius: float, n: int) -> Array:
	var found: Array = []
	for id in ctx.ecology.plants:
		var pl: Plant = ctx.ecology.plants[id]
		if FiberSystem.fiber_of(ctx, pl.species).is_empty() or pl.leaf < float(cfg(ctx).get("fiber_min_leaf_kg", 0.02)):
			continue
		var d := ctx.distance_xz(cr.position, pl.position)
		if d <= radius:
			found.append([d, pl])
	found.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1].id < b[1].id))
	var out: Array = []
	for f in found.slice(0, n):
		out.append(f[1])
	return out


## Bewertung eines ausgeführten Schritts (ExperimentSystem._evaluate): am Produkt messen, besser als vorher?
## Rückgabe {"ok", "text", "key", "materials"} oder {}.
static func evaluate_step(cr: Creature, r: ExperimentRecord, e: Dictionary, d: Dictionary, ctx: LifeContext) -> Dictionary:
	var op := str(e["op"])
	var done_ok := str(e["status"]) == ActionDefinition.STATUS_SUCCEEDED
	match op:
		"knap", "retouch":
			var best := ""
			for fid in d.get("flakes", []):
				var fl: MaterialPiece = ctx.material_pieces.get(int(fid), null)
				if fl != null and LithicForm.can(fl, "schneiden", ctx):
					best = LithicForm.summary(fl, ctx)
			var key := "abschlagen:%s>%s" % [str(d.get("hammer_material", "stone")), str(d.get("target_material", "flint"))]
			if best != "":
				if r.need_id == "schneide":
					clear_need(cr, "schneide")
				return {"ok": true, "text": "Abschlag mit scharfer Kante: %s" % best, "key": key, "materials": [str(d.get("target_material", ""))]}
			var res: Array = d.get("results", [])
			return {"ok": false, "text": "keine scharfe Kante (%s)" % ", ".join(res) if not res.is_empty() else "kein Ergebnis", "key": key if done_ok or not res.is_empty() else "", "materials": []}
		"abrade":
			var pid := int(d.get("piece", 0))
			var p: MaterialPiece = ctx.material_pieces.get(pid, null)
			if str(d.get("op", "")) == "scrape":
				var key2 := "anspitzen:%s>%s" % [str(d.get("tool_material", "")), str(d.get("work_material", ""))]
				if p != null and LithicForm.can(p, "stechen", ctx):
					if r.need_id == "spitze":
						clear_need(cr, "spitze")
					return {"ok": true, "text": "Stab ist spitz (%.0f°)" % float(p.lithic.get("tip_deg", 0.0)), "key": key2, "materials": [str(d.get("work_material", ""))]}
				return {"ok": false, "text": "noch nicht spitz (%.0f°)" % float(d.get("tip_deg", 180.0)) if float(d.get("tip_deg", 0.0)) > 0.0 else "kein Abtrag", "key": key2, "materials": []}
			return {"ok": done_ok, "text": "Abtrag %.1f g" % (float(d.get("removed_kg", 0.0)) * 1000.0), "key": "", "materials": []}
		"fiber":
			if str(d.get("op", "")) == "weave":
				var b: MaterialPiece = ctx.material_pieces.get(int(d.get("piece", 0)), null)
				if b != null and LithicForm.can(b, "behälter", ctx):
					if r.need_id == "behaelter":
						clear_need(cr, "behaelter")
					return {"ok": true, "text": "Korb geflochten (%.1f l)" % (b.cavity_m3 * 1000.0), "key": "flechten:korb", "materials": ["plant_fiber"]}
				return {"ok": false, "text": "kein Korb entstanden", "key": "flechten:korb", "materials": []}
			return {}
	return {}


## Andere sehen Ergebnisse (Weitergabe durch Beobachtung): höchstens „zugesehen“.
static func on_observation(cr: Creature, o: Observation, ctx: LifeContext) -> void:
	if o.actor_id == cr.id or o.actor_id == 0:
		return
	var key := ""
	var ok := true
	match o.event_type:
		"object_fractured":
			# natürliches Vorbild: scharfe Bruchkanten an zerbrochenem Kieselgestein gesehen
			if str(o.consequences.get("material", "")) == "flint":
				note_need(cr, "schneide", float(cfg(ctx).get("fracture_seen_need", 0.3)), "scharfe Bruchkante gesehen", ctx)
			return
		"flake_struck":
			var flake: MaterialPiece = ctx.material_pieces.get(int(o.consequences.get("flake", 0)), null)
			var core: MaterialPiece = ctx.material_pieces.get(int(o.consequences.get("core", 0)), null)
			var hammer_mat := "stone"
			var actor: Creature = ctx.creatures.get(o.actor_id, null)
			if actor != null and ctx.material_pieces.has(actor.held_object_id):
				hammer_mat = (ctx.material_pieces[actor.held_object_id] as MaterialPiece).material_id
			key = "abschlagen:%s>%s" % [hammer_mat, core.material_id if core != null else "flint"]
			ok = flake != null and LithicForm.can(flake, "schneiden", ctx)
		"woven":
			if str(o.consequences.get("kind", "")) == "basket":
				key = "flechten:korb"
		"material_worked":
			if str(o.consequences.get("op", "")) == "scrape":
				var p: MaterialPiece = ctx.material_pieces.get(int(o.consequences.get("piece", 0)), null)
				if p != null and LithicForm.can(p, "stechen", ctx):
					key = "anspitzen:flint>wood"
		_:
			return
	if key != "" and o.quality >= float(cfg(ctx).get("observe_quality_min", 0.3)):
		ProceduralKnowledge.record_observed(ctx, cr, key, o.actor_id, ok, false)
