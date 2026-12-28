class_name MeasureSystem
extends RefCounted
## Alpha 1.16 (Roadmap: Zählen, Messen, Kalender). Alles wirkt über wirkliche Gegenstände:
##   Kerbholz    – ein Stab mit einer Zählung (Aufzeichnung der Art „zahl“); eine Kerbe je gezähltem Ding oder Tag
##   Messstab    – Stab mit gleich weiten Kerben. Die Einheit ist der Unterarm des Erbauers; wer den Stab weitergibt, gibt die Einheit weiter
##   Balkenwaage – Verbund aus Balken, Aufhängung und zwei Schalen. Drehmoment links gegen rechts, Reibung am Aufhänger, Arme aus der
##                 Fertigung ungleich lang: Die Waage kann falsch gehen; das Vertauschen der Seiten zeigt es
##   Gewichte    – ein Stein als Einheit; gezählt wird, wie viele gleich schwere Steine das Ding aufwiegen
##   Kalender    – Tageskerben und selbst gesehene Vollmonde (1.3). Der Abstand stammt aus den eigenen Kerben: Wer Tage auslässt oder
##                 einen Vollmond hinter Wolken verpasst, hält etwas Falsches fest, und es bleibt falsch

var ctx: LifeContext
var stats := {"rulers": 0, "balances": 0, "measured": 0, "weighed": 0, "day_notches": 0, "moons": 0}


func setup(p_ctx: LifeContext) -> void:
	ctx = p_ctx


func active() -> bool:
	for k in stats:
		if int(stats[k]) != 0:
			return true
	return false


func mcfg() -> Dictionary:
	return ctx.writing.cfg.get("measure", {})


# ── Länge ─────────────────────────────────────────

static func body_height_m(cr: Creature) -> float:
	return maxf(0.3, cr.body_height_m())


## Messstab kerben: Stab (rod) mit gleich weiten Kerben. template = vorhandener Messstab, dessen Einheit übernommen wird (±0,5 %).
func make_ruler(cr: Creature, rod_id: int, template: int = 0) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(rod_id, null)
	if mp == null or mp.shape != "rod" or not mp.material_id in ["wood", "bone", "antler"]:
		return {"ok": false, "message": "kein Stab aus Holz oder Knochen"}
	if mp.lithic.has("ruler"):
		return {"ok": false, "message": "der Stab ist schon ein Messstab"}
	var tl: Dictionary = ctx.writing.tool_ok(cr, "ritzen", mp)
	if not tl["ok"]:
		return tl
	var unit := body_height_m(cr) * float(mcfg().get("unit_body_frac", 0.25))
	var by := cr.id
	if template != 0:
		var t: MaterialPiece = ctx.material_pieces.get(template, null)
		if t == null or not t.lithic.has("ruler"):
			return {"ok": false, "message": "die Vorlage ist kein Messstab"}
		unit = float(t.lithic["ruler"]["unit_m"]) * (1.0 + cr.rng.randfn(0.0, 0.005))
		by = int(t.lithic["ruler"]["by"])
	var n := int(floorf(mp.dims_m.x / unit))
	if n < 1:
		return {"ok": false, "message": "der Stab ist kürzer als die Einheit (%.2f m)" % unit}
	mp.lithic["ruler"] = {"unit_m": unit, "n": n, "by": by}
	mp.label = "Messstab"
	mp.visual_version += 1
	stats["rulers"] = int(stats["rulers"]) + 1
	ctx.publish({"type": "ruler_made", "actor": cr.id, "target": rod_id, "position": cr.position, "consequences": {"unit_m": snappedf(unit, 0.0001), "n": n, "copy": template != 0}, "visibility_m": 4.0})
	return {"ok": true, "unit_m": unit, "n": n, "message": "Messstab mit %d Einheiten zu %.2f m" % [n, unit]}


## Länge eines Gegenstands mit dem Stab abgreifen: ganze Einheiten durch Anlegen, der Rest auf halbe Einheiten geschätzt.
func measure_length(cr: Creature, ruler_id: int, object_id: int) -> Dictionary:
	var r: MaterialPiece = ctx.material_pieces.get(ruler_id, null)
	if r == null or not r.lithic.has("ruler"):
		return {"ok": false, "message": "kein Messstab"}
	var o: MaterialPiece = ctx.material_pieces.get(object_id, null)
	if o == null:
		return {"ok": false, "message": "nichts zum Messen"}
	var l := maxf(o.dims_m.x, maxf(o.dims_m.y, o.dims_m.z))
	var u := float(r.lithic["ruler"]["unit_m"])
	var halves := int(roundf(l / u * 2.0))
	var md: Dictionary = cr.tech.get("measured", {})
	md[str(object_id)] = {"halves": halves, "unit_by": int(r.lithic["ruler"]["by"]), "t": ctx.now()}
	while md.size() > 24:
		md.erase(md.keys()[0])
	cr.tech["measured"] = md
	stats["measured"] = int(stats["measured"]) + 1
	ctx.publish({"type": "length_measured", "actor": cr.id, "target": object_id, "position": cr.position, "consequences": {"halves": halves}, "visibility_m": 4.0})
	return {"ok": true, "halves": halves, "units": float(halves) * 0.5, "true_m": l, "message": "%.1f Stablängen" % (float(halves) * 0.5)}


# ── Masse ─────────────────────────────────────────

## Waage bauen: Balken (gerader Stab), Schnur als Aufhängung, zwei Schalen (Matte, Korb, Gefäß). Der Aufhängepunkt liegt nie genau
## in der Mitte: Fehler der Arme ±arm_error_sd, kleiner, wenn der Balken vorher mit einem Messstab gemessen wurde.
func build_balance(cr: Creature, beam_id: int, cord_id: int, pan_ids: Array) -> Dictionary:
	var beam: MaterialPiece = ctx.material_pieces.get(beam_id, null)
	var cord: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	if beam == null or beam.shape != "rod" or beam.dims_m.x < float(mcfg().get("beam_min_len_m", 0.3)) or beam.assembly_id != 0:
		return {"ok": false, "message": "kein freier Balken von mindestens %.1f m" % float(mcfg().get("beam_min_len_m", 0.3))}
	if cord == null or cord.shape != "cord" or cord.assembly_id != 0:
		return {"ok": false, "message": "keine freie Schnur"}
	var pans: Array = []
	for pid in pan_ids:
		var pn: MaterialPiece = ctx.material_pieces.get(int(pid), null)
		if pn == null or pn.assembly_id != 0 or not pn.shape in ["mat", "basket", "cup", "net"]:
			return {"ok": false, "message": "#%d ist keine freie Schale" % int(pid)}
		pans.append(pn)
	if pans.size() != 2 or pans[0] == pans[1]:
		return {"ok": false, "message": "zwei Schalen nötig"}
	var sd := float(mcfg().get("arm_error_sd", 0.01))
	if (cr.tech.get("measured", {}) as Dictionary).has(str(beam_id)):
		sd *= 0.3
	var err := cr.rng.randfn(0.0, sd)
	if cr.held_object_id in [beam_id, cord_id, int(pan_ids[0]), int(pan_ids[1])]:
		cr.held_object_id = 0
	for id in [beam_id, cord_id, int(pan_ids[0]), int(pan_ids[1])]:
		ConstructionSystem.set_carrier(ctx, int(id), 0)
	var a := WaxCraft._assembly(ctx, "Balkenwaage", cr.position)
	ConstructionSystem._attach(ctx, a, beam, "handle", 0.0)
	ConstructionSystem._attach(ctx, a, cord, "binding", 0.0)
	ConstructionSystem._attach(ctx, a, pans[0], "schale", 0.0)
	ConstructionSystem._attach(ctx, a, pans[1], "schale", 0.0)
	a.grip_part_id = beam.id
	var half := beam.dims_m.x * 0.5
	a.connections.append({"id": 1, "a": beam.id, "b": (pans[0] as MaterialPiece).id, "method": "waage", "binding_id": cord.id, "capacity_j": 0.0, "quality": 1.0, "fit": 1.0, "skill": 1.0,
		"fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now(), "arm_l_m": half * (1.0 + err), "arm_r_m": half * (1.0 - err), "pan_r": (pans[1] as MaterialPiece).id})
	ConstructionSystem.sync_positions(ctx)
	stats["balances"] = int(stats["balances"]) + 1
	ctx.publish({"type": "balance_built", "actor": cr.id, "target": a.id, "position": cr.position, "consequences": {"beam_m": snappedf(beam.dims_m.x, 0.01)}, "visibility_m": 5.0})
	return {"ok": true, "id": a.id, "arm_error": err, "message": "Balkenwaage #%d (Balken %.2f m)" % [a.id, beam.dims_m.x]}


func balance_of(id: int) -> Dictionary:
	var a: Assembly = ctx.assemblies.get(id, null)
	if a != null:
		for cn in a.connections:
			if str(cn.get("method", "")) == "waage":
				return cn
	return {}


## Wiegen: linke gegen rechte Schale. Rückgabe side −1 (links schwerer), 0 (im Gleichgewicht, unter der Reibung), 1 (rechts schwerer).
func weigh(cr: Creature, balance_id: int, left_kg: float, right_kg: float) -> Dictionary:
	var b := balance_of(balance_id)
	if b.is_empty():
		return {"ok": false, "message": "keine Waage"}
	var pl: MaterialPiece = ctx.material_pieces.get(int(b["b"]), null)
	var pr: MaterialPiece = ctx.material_pieces.get(int(b["pan_r"]), null)
	var beam: MaterialPiece = ctx.material_pieces.get(int(b["a"]), null)
	if pl == null or pr == null or beam == null:
		return {"ok": false, "message": "die Waage ist beschädigt"}
	# Schalen sind beim Bau ausgeglichen worden (leere Waage steht im Gleichgewicht): nur die Lasten zählen
	var g := 9.81
	var torque := g * (left_kg * float(b["arm_l_m"]) - right_kg * float(b["arm_r_m"]))
	var fr := float(mcfg().get("pivot_mu", 0.15)) * float(mcfg().get("pivot_r_m", 0.004)) * g * (left_kg + right_kg + pl.mass_kg + pr.mass_kg + beam.mass_kg)
	stats["weighed"] = int(stats["weighed"]) + 1
	var side := 0
	if absf(torque) > fr:
		side = -1 if torque > 0.0 else 1
	return {"ok": true, "side": side, "torque_nm": torque, "friction_nm": fr, "message": {-1: "links schwerer", 0: "im Gleichgewicht", 1: "rechts schwerer"}[side]}


## Zwei Stücke vergleichen, einmal vertauscht: Widersprechen sich die Ergebnisse, geht die Waage falsch – das merkt das Wesen.
func compare(cr: Creature, balance_id: int, a_id: int, b_id: int) -> Dictionary:
	var ma: MaterialPiece = ctx.material_pieces.get(a_id, null)
	var mb: MaterialPiece = ctx.material_pieces.get(b_id, null)
	if ma == null or mb == null or ma == mb:
		return {"ok": false, "message": "zwei Stücke nötig"}
	var r1 := weigh(cr, balance_id, ma.mass_kg, mb.mass_kg)
	if not r1["ok"]:
		return r1
	var r2 := weigh(cr, balance_id, mb.mass_kg, ma.mass_kg)
	var heavier := 0
	var fair := int(r1["side"]) == -int(r2["side"])
	if fair:
		heavier = a_id if int(r1["side"]) == -1 else (b_id if int(r1["side"]) == 1 else 0)
	var kw: Dictionary = cr.tech.get("weighed", {})
	kw["%d:%d" % [a_id, b_id]] = {"heavier": heavier, "fair": fair, "t": ctx.now()}
	while kw.size() > 24:
		kw.erase(kw.keys()[0])
	cr.tech["weighed"] = kw
	ctx.publish({"type": "weighed", "actor": cr.id, "target": balance_id, "position": cr.position, "consequences": {"a": a_id, "b": b_id, "heavier": heavier, "fair": fair}, "visibility_m": 4.0})
	return {"ok": true, "heavier": heavier, "fair": fair, "message": ("#%d ist schwerer" % heavier if heavier != 0 else "gleich schwer") if fair else "die Waage geht falsch (vertauscht zeigt sie etwas anderes)"}


## Wie viele Einheitssteine wiegen das Ding auf? Zählt, bis die Seite der Steine sinkt.
func count_weights(cr: Creature, balance_id: int, object_id: int, unit_id: int, max_n: int = 60) -> Dictionary:
	var o: MaterialPiece = ctx.material_pieces.get(object_id, null)
	var u: MaterialPiece = ctx.material_pieces.get(unit_id, null)
	if o == null or u == null or o == u:
		return {"ok": false, "message": "Ding und Gewichtsstein nötig"}
	for n in range(1, max_n + 1):
		var r := weigh(cr, balance_id, o.mass_kg, float(n) * u.mass_kg)
		if not r["ok"]:
			return r
		if int(r["side"]) != -1:
			ctx.publish({"type": "weighed", "actor": cr.id, "target": balance_id, "position": cr.position, "consequences": {"a": object_id, "n": n, "exact": int(r["side"]) == 0, "fair": true}, "visibility_m": 4.0})
			return {"ok": true, "n": n, "exact": int(r["side"]) == 0, "message": "%d Gewichtssteine%s" % [n, "" if int(r["side"]) == 0 else " (etwas weniger)"]}
	return {"ok": false, "message": "zu schwer zum Aufwiegen"}


# ── Tage und Mond ─────────────────────────────────

## Eine Kerbe für diesen Tag in das Tageskerbholz (Aufzeichnung der Art zahl, what = tag). Nur einmal je Tag; wer einen Tag auslässt,
## hat ihn nicht gezählt. Dazu die eigene Mondbeobachtung dieser Nacht (moon 0..1, −1 = nicht gesehen).
func notch_day(cr: Creature, day: int, moon: float) -> Dictionary:
	var dc: Dictionary = cr.tech.get("day_count", {"last_day": -1, "since_moon": -1, "cycles": [], "n": 0})
	if int(dc["last_day"]) == day:
		return {"ok": false, "message": "für diesen Tag steht schon eine Kerbe da"}
	dc["last_day"] = day
	dc["n"] = int(dc["n"]) + 1
	stats["day_notches"] = int(stats["day_notches"]) + 1
	if int(dc["since_moon"]) >= 0:
		dc["since_moon"] = int(dc["since_moon"]) + 1
	var msg := "Kerbe %d" % int(dc["n"])
	if moon >= float(ctx.writing.cfg.get("calendar", {}).get("full_moon_min", 0.9)) and (int(dc["since_moon"]) < 0 or int(dc["since_moon"]) >= 3):
		if int(dc["since_moon"]) >= 3:
			(dc["cycles"] as Array).append(int(dc["since_moon"]))
			while (dc["cycles"] as Array).size() > 12:
				(dc["cycles"] as Array).pop_front()
		dc["since_moon"] = 0
		stats["moons"] = int(stats["moons"]) + 1
		msg += ", Vollmond gemerkt"
	cr.tech["day_count"] = dc
	var cy: Array = dc["cycles"]
	if cy.size() >= int(ctx.writing.cfg.get("calendar", {}).get("min_cycles", 2)):
		var sum := 0
		for v in cy:
			sum += int(v)
		var days := int(roundf(float(sum) / float(cy.size())))
		var cal: Dictionary = cr.tech.get("calendar", {})
		var old: Dictionary = cal.get("mond:voll", {})
		if old.is_empty() or str(old.get("src", "")) != "beobachtet" or int(old["days"]) != days:
			learn_calendar(cr, "mond:voll", days, "beobachtet", 0)
			ctx.publish({"type": "calendar_found", "actor": cr.id, "target": 0, "position": cr.position, "consequences": {"pattern": "mond:voll", "days": days}, "visibility_m": 3.0})
			msg += " – Vollmond alle %d Tage" % days
	return {"ok": true, "message": msg}


func learn_calendar(cr: Creature, pattern: String, days: int, src: String, doc: int) -> void:
	var cal: Dictionary = cr.tech.get("calendar", {})
	var old: Dictionary = cal.get(pattern, {})
	if src != "beobachtet" and str(old.get("src", "")) == "beobachtet":
		if int(old["days"]) != days:
			old["contradicted_by"] = doc             # eigene Beobachtung geht vor; der Widerspruch bleibt vermerkt
			cal[pattern] = old
			cr.tech["calendar"] = cal
		return
	cal[pattern] = {"days": days, "src": src, "doc": doc, "t": ctx.now()}
	cr.tech["calendar"] = cal


func audit() -> Array:
	return []


func to_dict() -> Dictionary:
	return {"stats": stats.duplicate()}


func from_dict(d: Dictionary) -> void:
	for k in d.get("stats", {}):
		stats[k] = int(d["stats"][k])
