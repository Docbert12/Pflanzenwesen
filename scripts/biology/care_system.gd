class_name CareSystem
extends RefCounted
## Alpha 1.14 (Fürsorge, D19 „einfache Eingriffe“): Wunden reinigen, abdecken, schonen; natürliche Wundheilung im
## Gesundheitsmodell (Health.heal_part); einfache Eingriffe mit Werkzeugfunktionen aus 1.8 und Risiko.
## Heilung: nach heal_delay_h Spielstunden heilt der Schaden eines Teils je Spieltag (Tageslänge life.json) um
## heal_per_day × Faktoren (gereinigt f_clean, abgedeckt f_cover, geschont f_rest, genäht f_sutured, hungrig f_hungry);
## ein Fremdkörper (Splitter) bremst auf splinter_block; Schäden über heal_max heilen nicht von selbst (außer nach
## Druckentlastung durch Trepanation am Kopf). Verlorene Teile wachsen nicht nach. Keine Wunderheilung, keine Krankheiten
## (Erreger, Diagnose und Impfen kommen mit 1.29). Hygiene wirkt real auf das Reinigen: Wasser in der Nähe von Abfall
## (verdorbene Portionen, tierische Reste) reinigt nicht.
## Nur registrierte Wunden heilen: Angriffe, Bisse und Eingriffe melden sie (note_wound); auf Karten mit Ökokreislauf
## werden vorhandene Teilschäden stündlich erfasst. Karte „Lichtung“: keine Wunden, keine Heilung (Gleichheitsnachweis).

var ctx: LifeContext
var cfg: Dictionary = {}
var wounds: Dictionary = {}       # Wesen-ID → {Teil: {t, d0, clean, covered, cover_piece, sutured, foreign, relieved, last_pos, rested, healed}}
var history: Array = []           # Vorgänge {t, by, patient, part, what, ok, note}
var _acc: float = 0.0
var _scan_acc: float = 0.0


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func cc() -> Dictionary:
	return cfg.get("care", {})


func active() -> bool:
	return not wounds.is_empty()


func _day_s() -> float:
	return float(ctx.cfg.get("day_night", {}).get("day_length_s", 600.0))


func _log(by: int, patient: int, part: String, what: String, ok: bool, note: String) -> void:
	history.append({"t": snappedf(ctx.now(), 0.1), "by": by, "patient": patient, "part": part, "what": what, "ok": ok, "note": note})
	if history.size() > 200:
		history.pop_front()


## Wunde erfassen (Angriff, Biss, Eingriff). foreign = Fremdkörper steckt im Teil.
func note_wound(cr: Creature, part: String, foreign: bool = false) -> void:
	if cr == null or not cr.alive or cr.health.damage_of(part) <= 0.0 or not cr.plan.is_present(part):
		return
	if not wounds.has(cr.id):
		wounds[cr.id] = {}
	var w: Dictionary = wounds[cr.id]
	if not w.has(part):
		w[part] = {"t": snappedf(ctx.now(), 0.1), "d0": snappedf(cr.health.damage_of(part), 0.0001), "clean": false, "covered": false, "cover_piece": 0,
			"sutured": false, "foreign": foreign, "relieved": false, "last_pos": [snappedf(cr.position.x, 0.01), snappedf(cr.position.z, 0.01)], "rested": false, "healed": 0.0}
	else:
		(w[part] as Dictionary)["t"] = snappedf(ctx.now(), 0.1)      # neue Verletzung: Heilung beginnt neu
		(w[part] as Dictionary)["clean"] = false
		if foreign:
			(w[part] as Dictionary)["foreign"] = true


func wound(cid: int, part: String) -> Dictionary:
	return (wounds.get(cid, {}) as Dictionary).get(part, {})


## Heilfaktor einer Wunde (für Anzeige und Takt).
func factor(cr: Creature, w: Dictionary) -> float:
	var f := 1.0
	if bool(w["clean"]):
		f *= float(cc().get("f_clean", 1.5))
	if bool(w["covered"]):
		f *= float(cc().get("f_cover", 1.3))
	if bool(w["rested"]):
		f *= float(cc().get("f_rest", 1.4))
	if bool(w["sutured"]):
		f *= float(cc().get("f_sutured", 1.8))
	if cr.metabolism.hunger() >= 0.7:
		f *= float(cc().get("f_hungry", 0.3))
	if bool(w["foreign"]):
		f *= float(cc().get("splinter_block", 0.1))
	return f


## Takt: Heilung je registrierter Wunde (alle check_s Sekunden), Erfassung auf Kreislaufkarten.
func tick(dt: float) -> void:
	_scan_acc += dt
	var scan_s := _day_s() / 24.0
	if _scan_acc >= scan_s:
		_scan_acc = 0.0
		if ctx.ecology != null and ctx.ecology.enabled():
			for k in SaveManager.sorted_keys(ctx.creatures):
				var cr: Creature = ctx.creatures[k]
				if not cr.alive:
					continue
				for pid in cr.health.part_damage:
					if float(cr.health.part_damage[pid]) > 0.0 and not wound(cr.id, str(pid)).has("t"):
						note_wound(cr, str(pid))
	if wounds.is_empty():
		return
	_acc += dt
	var step := float(cc().get("check_s", 60.0))
	if _acc < step:
		return
	var span := _acc
	_acc = 0.0
	var delay := float(cc().get("heal_delay_h", 6.0)) * _day_s() / 24.0
	for cid in SaveManager.sorted_keys(wounds):
		var cr: Creature = ctx.creatures.get(int(cid), null)
		if cr == null or not cr.alive:
			wounds.erase(cid)
			continue
		var ws: Dictionary = wounds[cid]
		for part in SaveManager.sorted_keys(ws):
			var w: Dictionary = ws[part]
			if not cr.plan.is_present(str(part)):
				ws.erase(part)            # verloren – wächst nicht nach
				continue
			var lp: Array = w["last_pos"]
			var moved := Vector2(cr.position.x - float(lp[0]), cr.position.z - float(lp[1])).length()
			w["rested"] = moved <= float(cc().get("rest_max_m", 2.0)) * span / 60.0
			w["last_pos"] = [snappedf(cr.position.x, 0.01), snappedf(cr.position.z, 0.01)]
			if ctx.now() - float(w["t"]) < delay:
				continue
			var d := cr.health.damage_of(str(part))
			if d <= 0.0:
				ws.erase(part)
				continue
			if d > float(cc().get("heal_max", 0.85)) and not bool(w["relieved"]):
				continue
			var amount := minf(d, float(cc().get("heal_per_day", 0.04)) * factor(cr, w) * span / _day_s())
			cr.health.heal_part(str(part), amount, "Wundheilung", ctx.now())
			w["healed"] = snappedf(float(w["healed"]) + amount, 0.000001)
			if cr.health.damage_of(str(part)) <= 0.0:
				ws.erase(part)
				_log(0, cr.id, str(part), "verheilt", true, "")
		if ws.is_empty():
			wounds.erase(cid)
		else:
			cr.refresh_body(ctx)


## Wunde reinigen: Wasser in Reichweite des Helfenden, nicht verschmutzt (kein Abfall in hygiene_min_dist_m).
func clean(by: Creature, patient: Creature, part: String) -> Dictionary:
	var w := wound(patient.id, part)
	if w.is_empty():
		return {"ok": false, "message": "keine erfasste Wunde an %s" % part}
	if ctx.distance_xz(by.position, patient.position) > 1.5:
		return {"ok": false, "message": "zu weit weg"}
	if float(by.caps.get("grasp", 0.0)) <= 0.0:
		return {"ok": false, "message": "keine Hand"}
	if not AbrasionSystem.water_near(ctx, by.position, 2.0):
		return {"ok": false, "message": "kein Wasser in Reichweite"}
	var dirt := waste_near(by.position, float(cc().get("hygiene_min_dist_m", 8.0)))
	_work(by, 30.0)
	if dirt != "":
		_log(by.id, patient.id, part, "reinigen", false, "Wasser verschmutzt (%s)" % dirt)
		return {"ok": false, "message": "Wasser verschmutzt (%s in der Nähe) – reinigt nicht" % dirt}
	w["clean"] = true
	_log(by.id, patient.id, part, "reinigen", true, "")
	_publish_care(by, patient, "reinigen", part)
	return {"ok": true, "message": "Wunde an %s gereinigt" % part}


## Abfall in der Nähe (verdorbene Portionen, tierische Reste)? Rückgabe Beschreibung oder "".
func waste_near(pos: Vector3, r: float) -> String:
	var kinds: Array = cc().get("waste_kinds", ["verdorben"])
	for k in ctx.items:
		var it: FoodItem = ctx.items[k]
		if it.carrier_id == 0 and (it.kind in kinds) and ctx.distance_xz(it.position, pos) <= r:
			return "verdorbene Portion #%d" % it.id
	var mats: Array = cc().get("waste_materials", ["animal_tissue"])
	for k in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[k]
		if mp.carrier_id == 0 and mp.material_id in mats and ctx.distance_xz(mp.position, pos) <= r:
			return "Reste #%d" % mp.id
	return ""


## Abdecken mit einem gehaltenen Stück (Fell, Pflanzenfaser, Blattgewebe, Wachs).
func cover(by: Creature, patient: Creature, part: String) -> Dictionary:
	var w := wound(patient.id, part)
	if w.is_empty():
		return {"ok": false, "message": "keine erfasste Wunde"}
	if ctx.distance_xz(by.position, patient.position) > 1.5:
		return {"ok": false, "message": "zu weit weg"}
	var mp: MaterialPiece = ctx.material_pieces.get(by.held_object_id, null)
	if mp == null or not mp.material_id in cc().get("cover_materials", ["hide", "plant_fiber", "plant_tissue", "beeswax"]) or mp.mass_kg > float(cc().get("cover_max_kg", 0.3)):
		return {"ok": false, "message": "kein geeignetes Stück in der Hand (Fell, Faser, Blatt, Wachs)"}
	ToolUseSystem.release(ctx, by, "Wunde abgedeckt")
	mp.position = patient.position
	mp.lithic["verband_von"] = patient.id
	w["covered"] = true
	w["cover_piece"] = mp.id
	_work(by, 20.0)
	_log(by.id, patient.id, part, "abdecken", true, "mit #%d (%s)" % [mp.id, mp.material_id])
	_publish_care(by, patient, "abdecken", part)
	return {"ok": true, "message": "Wunde an %s abgedeckt" % part}


## Alpha 1.14 (Entscheidung D22 d): Fremdteil einbauen – ein passendes Stück (Material aus creature_defaults.json → inlays, mindestens so
## schwer wie das Teil) in der Hand oder in Reichweite, dazu ein Werkzeug (procedures → einbau). Das Stück wird verbraucht, ein Rest bleibt
## liegen (Masse bleibt gleich). Risiko und Wunde wie bei jedem Eingriff. Nur mit Zustimmung: der Patient muss dem Behandelnden trauen.
func build_in(by: Creature, patient: Creature, slot: String, piece_id: int) -> Dictionary:
	var pc: Dictionary = cc().get("procedures", {}).get("einbau", {})
	var mp: MaterialPiece = ctx.material_pieces.get(piece_id, null)
	if ctx.distance_xz(by.position, patient.position) > 1.5:
		return {"ok": false, "message": "zu weit weg"}
	if mp == null or mp.assembly_id != 0 or mp.structure_id != 0 or (mp.carrier_id != 0 and mp.carrier_id != by.id) or ctx.distance_xz(mp.position, by.position) > 1.5:
		return {"ok": false, "message": "kein freies Stück in Reichweite"}
	if not consents(patient, by):
		return {"ok": false, "message": "#%d lässt das nicht zu" % patient.id}
	if not _tool_near(by, str(pc.get("tool", "schneiden"))):
		return {"ok": false, "message": "Werkzeug mit Funktion „%s“ nötig" % str(pc.get("tool", "schneiden"))}
	var pv := BodyInlay.preview(ctx, patient, slot, mp.material_id)
	if not pv["ok"]:
		return pv
	if mp.mass_kg < float(pv["kg"]) - 1e-9:
		return {"ok": false, "message": "Stück zu klein (%.2f kg, nötig %.2f kg)" % [mp.mass_kg, float(pv["kg"])]}
	var r := BodyInlay.attach(ctx, patient, slot, mp.material_id)
	if not r["ok"]:
		return r
	var rest := mp.mass_kg - float(r["kg"])
	var mat := mp.material_id
	if by.held_object_id == mp.id:
		ToolUseSystem.release(ctx, by, "Teil eingebaut")
	ConstructionSystem.remove_piece(ctx, mp.id)
	if rest > 1e-6:
		var vol: float = rest / float(ctx.sim.materials.get_material(mat).density)
		ConstructionSystem.new_piece(ctx, mat, "block", Vector3.ONE * pow(vol, 1.0 / 3.0), ctx.sim.thermal.ambient_temperature_k, by.position + Vector3(0.2, 0, 0.2), "rest vom Einbau:%d" % patient.id, "", false, 0.0, vol)
	return _operated(by, patient, "einbau", str(patient.plan.parts[str(r["id"])]["parent"]), "%s eingebaut (%.2f kg)" % [mat, float(r["kg"])], pc)


## Fremdteil ausbauen – das Teil liegt danach als Stück daneben (BodyInlay.detach).
func take_out(by: Creature, patient: Creature, slot: String) -> Dictionary:
	var pc: Dictionary = cc().get("procedures", {}).get("ausbau", {})
	if ctx.distance_xz(by.position, patient.position) > 1.5:
		return {"ok": false, "message": "zu weit weg"}
	if not consents(patient, by):
		return {"ok": false, "message": "#%d lässt das nicht zu" % patient.id}
	if not _tool_near(by, str(pc.get("tool", "schneiden"))):
		return {"ok": false, "message": "Werkzeug mit Funktion „%s“ nötig" % str(pc.get("tool", "schneiden"))}
	var pid := BodyInlay.part_at(ctx, patient, slot)
	var host := str(patient.plan.parts[pid]["parent"]) if pid != "" else ""
	var r := BodyInlay.detach(ctx, patient, slot)
	if not r["ok"]:
		return r
	return _operated(by, patient, "ausbau", host, "%s ausgebaut (%.2f kg)" % [str(r["material"]), float(r["kg"])], pc)


## Zustimmung: am eigenen Körper immer; sonst nur, wer dem Behandelnden traut.
func consents(patient: Creature, by: Creature) -> bool:
	return patient.id == by.id or patient.relations.trust(by.id) >= float(cc().get("consent_trust", 0.6))


## Wunde, Risiko, Erfahrung und Protokoll eines Ein- oder Ausbaus.
func _operated(by: Creature, patient: Creature, kind: String, part: String, note: String, pc: Dictionary) -> Dictionary:
	var done := int(by.tech.get("care_procedures", 0))
	var risk := float(pc.get("risk", 0.15)) * lerpf(1.0, float(cc().get("skill_risk_factor", 0.5)), clampf(float(done) / 10.0, 0.0, 1.0))
	var bad := ctx.rng_streams.stream("society.care").randf() < risk
	_work(by, float(pc.get("s", 90.0)))
	by.tech["care_procedures"] = done + 1
	var hurt := float(pc.get("wound", 0.05)) + (float(pc.get("risk_damage", 0.1)) if bad else 0.0)
	patient.health.damage_part(patient.plan, part, hurt, "Eingriff: %s" % str(pc.get("label", kind)), ctx.now())
	patient.refresh_body(ctx)
	note_wound(patient, part)
	if bad:
		note += "; Komplikation (+%.2f Schaden)" % float(pc.get("risk_damage", 0.1))
	if patient.health.is_dead():
		patient.die("Komplikation bei %s" % str(pc.get("label", kind)), ctx)
	_log(by.id, patient.id, part, kind, not bad, note)
	_publish_care(by, patient, kind, part)
	return {"ok": true, "complication": bad, "risk": risk, "message": "%s an #%d (%s): %s" % [str(pc.get("label", kind)), patient.id, part, note]}


## Werkzeugfunktion in der Hand oder an einem freien Stück in Reichweite.
func _tool_near(by: Creature, fn: String) -> bool:
	if AnimalEncounter._held_can(by, ctx, fn):
		return true
	for k in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[k]
		if mp.assembly_id == 0 and mp.structure_id == 0 and mp.carrier_id == 0 and ctx.distance_xz(mp.position, by.position) <= 1.5 and LithicForm.can(mp, fn, ctx):
			return true
	return false


## Einfache Eingriffe: splitter | naht | zahn | trepanation. Werkzeugfunktion in der Hand (1.8), Risiko mit Zusatzschaden;
## Erfahrung (Anzahl eigener Eingriffe) senkt das Risiko bis skill_risk_factor.
func procedure(by: Creature, patient: Creature, kind: String, part: String) -> Dictionary:
	var pc: Dictionary = cc().get("procedures", {}).get(kind, {})
	if pc.is_empty():
		return {"ok": false, "message": "unbekannter Eingriff"}
	if ctx.distance_xz(by.position, patient.position) > 1.5 or by.id == patient.id and kind == "trepanation":
		return {"ok": false, "message": "Eingriff so nicht möglich"}
	if not patient.plan.is_present(part):
		return {"ok": false, "message": "Teil fehlt"}
	if (kind in ["zahn", "trepanation"]) and part != "head":
		return {"ok": false, "message": "%s nur am Kopf" % str(pc.get("label", kind))}
	if not AnimalEncounter._held_can(by, ctx, str(pc["tool"])):
		return {"ok": false, "message": "Werkzeug mit Funktion „%s“ nötig" % str(pc["tool"])}
	var w := wound(patient.id, part)
	var d := patient.health.damage_of(part)
	if d < float(pc.get("min_damage", 0.0)):
		return {"ok": false, "message": "Schaden zu gering für %s" % str(pc.get("label", kind))}
	match kind:
		"splitter", "zahn":
			if w.is_empty() or not bool(w["foreign"]):
				return {"ok": false, "message": "kein Fremdkörper"}
		"naht":
			if w.is_empty():
				return {"ok": false, "message": "keine erfasste Wunde"}
			if _cord_near(by) == null:
				return {"ok": false, "message": "Faden (Schnur/Garn) nötig"}
	var done := int(by.tech.get("care_procedures", 0))
	var risk := float(pc.get("risk", 0.1)) * lerpf(1.0, float(cc().get("skill_risk_factor", 0.5)), clampf(float(done) / 10.0, 0.0, 1.0))
	var roll := ctx.rng_streams.stream("society.care").randf()
	_work(by, float(pc.get("s", 60.0)))
	by.tech["care_procedures"] = done + 1
	var note := ""
	match kind:
		"splitter", "zahn":
			w["foreign"] = false
			note = "Fremdkörper entfernt"
		"naht":
			w["sutured"] = true
			var cord := _cord_near(by)
			cord.wear = minf(1.0, cord.wear + float(cc().get("suture_wear", 0.2)))
			note = "genäht mit #%d" % cord.id
		"trepanation":
			if w.is_empty():
				note_wound(patient, part)
				w = wound(patient.id, part)
			w["relieved"] = true
			note = "Druckentlastung"
	var complication := roll < risk
	if complication:
		patient.health.damage_part(patient.plan, part, float(pc.get("risk_damage", 0.05)), "Komplikation: %s" % str(pc.get("label", kind)), ctx.now())
		patient.refresh_body(ctx)
		note_wound(patient, part)
		note += "; Komplikation (+%.2f Schaden)" % float(pc.get("risk_damage", 0.05))
		if patient.health.is_dead():
			patient.die("Komplikation bei %s" % str(pc.get("label", kind)), ctx)
	_log(by.id, patient.id, part, kind, not complication, note)
	_publish_care(by, patient, kind, part)
	return {"ok": true, "complication": complication, "risk": risk, "message": "%s an #%d (%s): %s" % [str(pc.get("label", kind)), patient.id, part, note]}


func _cord_near(by: Creature) -> MaterialPiece:
	for k in SaveManager.sorted_keys(ctx.material_pieces):
		var mp: MaterialPiece = ctx.material_pieces[k]
		if str(mp.lithic.get("kind", "")) in ["cord", "yarn"] and mp.assembly_id == 0 and mp.structure_id == 0 and mp.wear < 0.9 \
				and (mp.carrier_id == by.id or ctx.distance_xz(mp.position, by.position) <= 1.5):
			return mp
	return null


func _work(cr: Creature, s: float) -> void:
	var w := float(cc().get("work_w", 20.0)) * s
	cr.metabolism.energy_j = maxf(0.0, cr.metabolism.energy_j - w)
	cr.metabolism.totals["work_energy_j"] = float(cr.metabolism.totals.get("work_energy_j", 0.0)) + w


func _publish_care(by: Creature, patient: Creature, what: String, part: String) -> void:
	ctx.publish({"type": "creature_cared", "actor": by.id, "target": patient.id, "position": patient.position,
		"consequences": {"what": what, "part": part}, "visibility_m": 6.0})
	patient.relations.trust_update(by.id, true, 0.5, ctx.mind_cfg)
	if ctx.society != null:
		ctx.society.reputation.experience(patient, by.id, 1.0)


func audit() -> Array:
	var out: Array = []
	for cid in wounds:
		if not ctx.creatures.has(int(cid)):
			out.append("Wunden für unbekanntes Wesen #%d" % int(cid))
	return out


func to_dict() -> Dictionary:
	var ws := {}
	for k in SaveManager.sorted_keys(wounds):
		ws[str(k)] = (wounds[k] as Dictionary).duplicate(true)
	return {"wounds": ws, "log": history.duplicate(true), "acc": snappedf(_acc, 0.001), "scan_acc": snappedf(_scan_acc, 0.001)}


func from_dict(d: Dictionary) -> Array:
	wounds.clear()
	for k in d.get("wounds", {}):
		wounds[int(k)] = (d["wounds"][k] as Dictionary).duplicate(true)
	history = (d.get("log", []) as Array).duplicate(true)
	_acc = float(d.get("acc", 0.0))
	_scan_acc = float(d.get("scan_acc", 0.0))
	var errs: Array = []
	for k in wounds.keys():
		if not ctx.creatures.has(int(k)):
			errs.append("Wunden von #%d: Wesen fehlt – verworfen" % int(k))
			wounds.erase(k)
	return errs
