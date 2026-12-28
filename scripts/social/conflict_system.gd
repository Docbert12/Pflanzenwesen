class_name ConflictSystem
extends RefCounted
## Alpha 1.14 (Prompt 10 §12): Konflikte mit abgestuften Schritten – widersprechen, verhandeln, Abstand nehmen, Hilfe suchen,
## zurückfordern, vermitteln, drohen, angreifen, fliehen, aufgeben. Jeder Schritt ist eine eigene Entscheidung des handelnden
## Wesens (choose_step): Hunger, Verletzung, Kräfteverhältnis, Beziehung und Fluchtweg werden jedes Mal neu bewertet; nach
## max_steps endet ein Konflikt ohne Ergebnis (keine endlose Eskalation). Gewalt braucht wahrnehmbares Ziel, Reichweite,
## Körperfähigkeit (Greifen), eine ausgeführte Handlung, Energie und Zeit; der Schaden wird berechnet (Schlagmodell aus 1.8
## mit Werkzeug, sonst schwache Hand). Ein Text wie „Ich besiege alle“ hat keine Wirkung.

var ctx: LifeContext
var cfg: Dictionary = {}
var conflicts: Dictionary = {}        # Konflikt-ID → {id, a, b, cause, steps: [{t, by, step, result}], status, mediator}
var next_id: int = 1


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not conflicts.is_empty()


func cc() -> Dictionary:
	return cfg.get("conflict", {})


func open(a: Creature, b_id: int, cause: String, detail: Dictionary = {}) -> int:
	for k in conflicts:
		var c: Dictionary = conflicts[k]
		if str(c["status"]) == "offen" and ((int(c["a"]) == a.id and int(c["b"]) == b_id) or (int(c["a"]) == b_id and int(c["b"]) == a.id)):
			return int(k)
	var cid := next_id
	next_id += 1
	conflicts[cid] = {"id": cid, "a": a.id, "b": b_id, "cause": cause, "detail": detail.duplicate(true), "steps": [], "status": "offen", "mediator": 0, "t": snappedf(ctx.now(), 0.1)}
	ctx.publish({"type": "conflict_started", "actor": a.id, "target": b_id, "position": a.position, "consequences": {"conflict": cid, "cause": cause}, "visibility_m": 8.0})
	return cid


## Kräfteverhältnis aus Sicht von a: eigene Vitalität × Greifen × (Werkzeug) gegen die des anderen.
func power_ratio(a: Creature, b: Creature) -> float:
	var pa := a.health.vitality() * (0.5 + float(a.caps.get("grasp", 0.0))) * (1.5 if a.held_object_id != 0 else 1.0)
	var pb := b.health.vitality() * (0.5 + float(b.caps.get("grasp", 0.0))) * (1.5 if b.held_object_id != 0 else 1.0)
	return pa / maxf(0.05, pb)


## Nächster Schritt für das Wesen me im Konflikt – jedes Mal neu bewertet. Rückgabe Schrittname.
func choose_step(me: Creature, cid: int) -> String:
	var c: Dictionary = conflicts.get(cid, {})
	if c.is_empty() or str(c["status"]) != "offen":
		return ""
	var other_id := int(c["b"]) if int(c["a"]) == me.id else int(c["a"])
	var other: Creature = ctx.creatures.get(other_id, null)
	if other == null or not other.alive:
		return "aufgeben"
	var n := (c["steps"] as Array).size()
	if n >= int(cc().get("max_steps", 12)):
		return "aufgeben"
	var ratio := power_ratio(me, other)
	var hurt := 1.0 - me.health.vitality()
	var hunger := me.metabolism.hunger()
	var trust := me.relations.trust(other_id)
	var last := str((c["steps"] as Array).back()["step"]) if n > 0 else ""
	var last_by := int((c["steps"] as Array).back()["by"]) if n > 0 else 0
	# verletzt oder deutlich schwächer → fliehen oder aufgeben; Hunger lässt nicht lange streiten
	if hurt > 0.4 or (last == "angreifen" and last_by == other_id and ratio < 0.8):
		return "fliehen" if me.caps.get("locomotion", 0.0) > 0.2 else "aufgeben"
	if hunger > 0.75:
		return "abstand"
	if last == "verhandeln" and last_by == other_id and trust > 0.35:
		return "aufgeben" if str(c["cause"]) != "anspruch" or ratio < 1.0 else "verhandeln"
	if str(c["cause"]) == "überfall" and int(c["a"]) == me.id:      # Alpha 1.17: der Räuber droht, greift nur Schwächere an und zieht sonst ab
		if n == 0:
			return "drohen"
		return "angreifen" if ratio > 1.1 and me.personality.v("vorsicht") < 0.5 and n < 6 else "fliehen"
	if n == 0:
		return "widersprechen"
	if trust > 0.5 or me.personality.v("hilfsbereitschaft") > 0.6:
		return "verhandeln"
	if int(c.get("mediator", 0)) == 0 and me.personality.v("vorsicht") > 0.55:
		return "hilfe_suchen"
	if last == "drohen" and last_by == me.id and ratio > float(cfg.get("coercion", {}).get("power_ratio_fear", 1.2)) and me.personality.v("vorsicht") < 0.4:
		return "angreifen"
	if ratio > 1.2 and str(c["cause"]) in ["anspruch", "vorrat"]:
		return "zurueckfordern" if last != "zurueckfordern" else "drohen"
	return "abstand" if me.personality.v("vorsicht") > 0.5 else "verhandeln"


## Einen Schritt ausführen (Wirkung: Beziehung, Ereignis; „angreifen“ nur über attack()).
func do_step(me: Creature, cid: int, step: String, extra: Dictionary = {}) -> Dictionary:
	var c: Dictionary = conflicts.get(cid, {})
	if c.is_empty() or str(c["status"]) != "offen":
		return {"ok": false, "message": "kein offener Konflikt"}
	if not step in cc().get("steps", []):
		return {"ok": false, "message": "unbekannter Schritt"}
	var other_id := int(c["b"]) if int(c["a"]) == me.id else int(c["a"])
	var other: Creature = ctx.creatures.get(other_id, null)
	var res := {"ok": true, "step": step}
	match step:
		"widersprechen", "zurueckfordern":
			if other != null:
				other.relations.trust_update(me.id, false, 0.1, ctx.mind_cfg)
		"verhandeln":
			if other != null:
				other.relations.trust_update(me.id, true, 0.1, ctx.mind_cfg)
		"vermitteln":
			c["mediator"] = int(extra.get("mediator", me.id))
		"hilfe_suchen":
			res["helper"] = int(extra.get("helper", 0))
		"drohen":
			ctx.publish({"type": "threat", "actor": me.id, "target": other_id, "position": me.position, "consequences": {"conflict": cid}, "visibility_m": float(cc().get("threat_visibility_m", 8.0)), "audible": true}, "warning")
			if other != null:
				other.relations.trust_update(me.id, false, 0.4, ctx.mind_cfg)
		"angreifen":
			var ar := attack(me, other_id)
			res.merge(ar, true)
			if not bool(ar.get("ok", false)):
				res["ok"] = false
		"fliehen", "abstand":
			pass
		"aufgeben":
			c["status"] = "beendet"
			c["end"] = {"by": me.id, "how": "aufgegeben", "t": snappedf(ctx.now(), 0.1)}
	if str(c["status"]) == "offen" and step == "verhandeln" and (c["steps"] as Array).size() > 0 and str((c["steps"] as Array).back()["step"]) == "verhandeln" and int((c["steps"] as Array).back()["by"]) == other_id:
		c["status"] = "beendet"
		c["end"] = {"by": me.id, "how": "vereinbart", "t": snappedf(ctx.now(), 0.1)}
	(c["steps"] as Array).append({"t": snappedf(ctx.now(), 0.1), "by": me.id, "step": step, "result": res.get("message", "")})
	ctx.publish({"type": "conflict_step", "actor": me.id, "target": other_id, "position": me.position, "consequences": {"conflict": cid, "step": step, "status": str(c["status"])}, "visibility_m": 6.0})
	return res


## Angriff mit realer Reichweite, Körperfähigkeit und Schadensberechnung. Werkzeug: Schwungenergie (ToolUseSystem.swing);
## ohne Werkzeug: attack_power_w × attack_s × 0,05 (schwacher Schlag mit der Hand).
func attack(me: Creature, target_id: int) -> Dictionary:
	var t: Creature = ctx.creatures.get(target_id, null)
	if t == null or not t.alive:
		return {"ok": false, "message": "kein lebendes Ziel"}
	if float(me.caps.get("grasp", 0.0)) <= 0.0:
		return {"ok": false, "message": "keine greifende Hand"}
	var d := ctx.distance_xz(me.position, t.position)
	if d > float(cc().get("attack_reach_m", 1.2)):
		return {"ok": false, "message": "zu weit weg (%.1f m)" % d}
	var e := 0.0
	if me.held_object_id != 0:
		var sw := ToolUseSystem.swing(ctx, me, me.held_object_id)
		if bool(sw.get("ok", false)):
			e = float(sw["energy_j"])
	if e <= 0.0:
		e = float(cc().get("attack_power_w", 120.0)) * float(cc().get("attack_s", 2.0)) * 0.05
	me.metabolism.energy_j = maxf(0.0, me.metabolism.energy_j - float(cc().get("attack_power_w", 120.0)) * float(cc().get("attack_s", 2.0)))
	me.metabolism.totals["work_energy_j"] = float(me.metabolism.totals.get("work_energy_j", 0.0)) + float(cc().get("attack_power_w", 120.0)) * float(cc().get("attack_s", 2.0))
	var dmg := e * float(cc().get("attack_damage_per_j", 0.004))
	var part := "torso" if t.plan.is_present("torso") else t.plan.root_id()
	var hit := t.health.damage_part(t.plan, part, dmg, "Angriff von #%d" % me.id, ctx.now(), true)      # mechanisch: Einlagen fangen ab (D22)
	BodyInlay.drop_broken(ctx, t, hit.get("broken", []))
	t.refresh_body(ctx)
	t.relations.trust_update(me.id, false, 1.0, ctx.mind_cfg)
	if ctx.society != null:
		ctx.society.care.note_wound(t, part)
	ctx.publish({"type": "creature_attacked", "actor": me.id, "target": t.id, "position": t.position, "consequences": {"damage": snappedf(dmg, 0.0001), "energy_j": snappedf(e, 0.01), "tool": me.held_object_id != 0}, "visibility_m": 10.0}, "warning")
	if t.health.is_dead():
		t.die("getötet von #%d" % me.id, ctx)
	return {"ok": true, "damage": dmg, "energy_j": e, "message": "Angriff auf #%d: Schaden %.3f" % [t.id, dmg]}


func to_dict() -> Dictionary:
	var cs := {}
	for k in SaveManager.sorted_keys(conflicts):
		cs[str(k)] = (conflicts[k] as Dictionary).duplicate(true)
	return {"conflicts": cs, "next": next_id}


func from_dict(d: Dictionary) -> Array:
	conflicts.clear()
	for k in d.get("conflicts", {}):
		var c: Dictionary = (d["conflicts"][k] as Dictionary).duplicate(true)
		c["id"] = int(c["id"])
		c["a"] = int(c["a"])
		c["b"] = int(c["b"])
		conflicts[int(k)] = c
	next_id = int(d.get("next", 1))
	return []
