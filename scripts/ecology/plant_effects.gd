class_name PlantEffects
extends RefCounted
## Wirkstoffe von Pflanzen (Alpha 1.5, AP8; docs/ecology.md Abschnitt 8a): Heilkraut heilt, Giftpflanze schadet,
## Pilz rot ist bei einem Teil der Pilze schwach giftig – über das vorhandene Gesundheitsmodell (Schaden je Körperteil).
## Die Wesen lernen es aus eigener Erfahrung (Überzeugung „food_harm:<Art>“ / „food_heal:<Art>“), durch Zusehen
## (Ereignis „plant_effect“, schwächer) und durch Weitergabe im Gespräch (Vermutung, noch schwächer, nach Vertrauen).
## Nur im Profil „kreislauf“ – im Profil „statisch“ (Lichtung) wirkt nichts, wie bis Alpha 1.4 (Plan E1).

const HARM := "food_harm"
const HEAL := "food_heal"


static func active(ctx: LifeContext) -> bool:
	return ctx.ecology != null and ctx.ecology.enabled()


static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("ecology") if ctx.db != null else {}


## Wirkung eines Bissens: Art und Nahrungsquelle (für die Giftigkeit je Pilz). Rückgabe {"harm", "heal"}.
static func effect_of(ctx: LifeContext, kind: String, source_id: int) -> Dictionary:
	var e: Dictionary = cfg(ctx).get("effects", {}).get(kind, {})
	if e.is_empty():
		return {}
	var out := {"heal_per_kg": float(e.get("heal_per_kg", 0.0)), "poison_per_kg": float(e.get("poison_per_kg", 0.0)), "part": str(e.get("part", "torso"))}
	var chance := float(e.get("poison_chance", 1.0))
	if chance < 1.0 and out["poison_per_kg"] > 0.0:
		# „Giftigkeit variabel“: fest je Pilz aus der Nahrungsquelle (Startwert des Standorts bzw. ID)
		var key := source_id
		if ctx.foods.has(source_id) and (ctx.foods[source_id] as FoodSource).plant_seed != 0:
			key = (ctx.foods[source_id] as FoodSource).plant_seed
		if float(posmod(key * 2654435761 + 977, 1000)) / 1000.0 >= chance:
			out["poison_per_kg"] = 0.0
	return out


## Wendet die Wirkung von `kg` gegessener Masse an (je Takt des Essens). Rückgabe {"harm", "heal"} (Schaden/Heilung).
static func apply(ctx: LifeContext, cr: Creature, kind: String, source_id: int, kg: float) -> Dictionary:
	var e := effect_of(ctx, kind, source_id)
	if e.is_empty() or kg <= 0.0:
		return {"harm": 0.0, "heal": 0.0}
	var harm := 0.0
	var heal := 0.0
	var now := ctx.now()
	if float(e["poison_per_kg"]) > 0.0:
		var pid := str(e["part"])
		if cr.plan.is_present(pid):
			var before := cr.health.damage_of(pid)
			cr.health.damage_part(cr.plan, pid, float(e["poison_per_kg"]) * kg, "Vergiftung (%s)" % _name(ctx, kind), now)
			harm = cr.health.damage_of(pid) - before
	if float(e["heal_per_kg"]) > 0.0:
		var hp := GodCommands.heal_plan(cr, float(e["heal_per_kg"]) * kg)
		for p in hp["parts"]:
			cr.health.part_damage[p["id"]] = float(p["to"])
			if float(p["to"]) <= 1e-9:
				cr.health.part_damage.erase(p["id"])
			cr.health.causes.append({"t": now, "part": p["id"], "amount": -(float(p["from"]) - float(p["to"])), "cause": "Heilung (%s)" % _name(ctx, kind)})
		while cr.health.causes.size() > 50:
			cr.health.causes.pop_front()
		heal = float(hp["total"])
		if heal > 0.0:
			cr.refresh_body(ctx)
	return {"harm": harm, "heal": heal}


## Nach einer Mahlzeit: eigene Erfahrung in die Überzeugungen, sichtbares Ereignis für Zuschauer.
## eff = aufsummierte Wirkung der Mahlzeit; injured = war das Wesen vor dem Essen verletzt?
static func learn_own(ctx: LifeContext, cr: Creature, kind: String, eff: Dictionary, injured: bool) -> void:
	if kind == "":
		return
	var now := ctx.now()
	var mcfg := ctx.mind_cfg
	var hk := "%s:%s" % [HARM, kind]
	cr.beliefs.get_or_create(hk, HARM, kind, "self", now, mcfg)
	cr.beliefs.update(hk, float(eff.get("harm", 0.0)) > 1e-9, 1.0, now, mcfg, {"kind": kind, "harm": snappedf(float(eff.get("harm", 0.0)), 0.001)})
	if injured:
		var lk := "%s:%s" % [HEAL, kind]
		cr.beliefs.get_or_create(lk, HEAL, kind, "self", now, mcfg)
		cr.beliefs.update(lk, float(eff.get("heal", 0.0)) > 1e-9, 1.0, now, mcfg, {"kind": kind, "heal": snappedf(float(eff.get("heal", 0.0)), 0.001)})
	if float(eff.get("harm", 0.0)) > 1e-9 or float(eff.get("heal", 0.0)) > 1e-9:
		ctx.publish({"type": "plant_effect", "actor": cr.id, "position": cr.position,
			"consequences": {"kind": kind, "harm": snappedf(float(eff.get("harm", 0.0)), 0.001), "heal": snappedf(float(eff.get("heal", 0.0)), 0.001)}})


## Zuschauer: ein anderes Wesen krümmt sich nach dem Essen bzw. wird sichtbar gesund (schwächere Erfahrung).
static func learn_seen(cr: Creature, obs: Observation, ctx: LifeContext) -> void:
	if obs.actor_id == cr.id or obs.actor_id == 0:
		return
	var kind := str(obs.consequences.get("kind", ""))
	if kind == "":
		return
	var w := float(cfg(ctx).get("learning", {}).get("seen_weight", 0.5)) * obs.quality
	var now := ctx.now()
	if float(obs.consequences.get("harm", 0.0)) > 0.0:
		var hk := "%s:%s" % [HARM, kind]
		cr.beliefs.get_or_create(hk, HARM, kind, "seen", now, ctx.mind_cfg)
		cr.beliefs.update(hk, true, w, now, ctx.mind_cfg, {"seen": obs.actor_id})
	if float(obs.consequences.get("heal", 0.0)) > 0.0:
		var lk := "%s:%s" % [HEAL, kind]
		cr.beliefs.get_or_create(lk, HEAL, kind, "seen", now, ctx.mind_cfg)
		cr.beliefs.update(lk, true, w, now, ctx.mind_cfg, {"seen": obs.actor_id})


## Zuhörer: Vermutung über eine Pflanze gehört (Gewicht nach Vertrauen in den Sprecher).
static func learn_heard(l: Creature, st: Dictionary, speaker: int, ctx: LifeContext) -> void:
	var key := str(st.get("key", ""))
	var kind := str(st.get("subject", ""))
	var bk := key.get_slice(":", 0)
	if not bk in [HARM, HEAL] or kind == "":
		return
	var w := float(cfg(ctx).get("learning", {}).get("heard_weight", 0.35)) * clampf(l.relations.trust(speaker), 0.0, 1.0) * clampf(float(st.get("p", 0.0)), 0.0, 1.0)
	if w <= 0.0:
		return
	var now := ctx.now()
	l.beliefs.get_or_create(key, bk, kind, "heard", now, ctx.mind_cfg)
	l.beliefs.update(key, true, w, now, ctx.mind_cfg, {"heard": speaker})


## Meidet das Wesen diese Art (Überzeugung „schadet“ sicher genug)?
static func avoids(cr: Creature, ctx: LifeContext, kind: String) -> bool:
	var k := "%s:%s" % [HARM, kind]
	if not cr.beliefs.has_belief(k):
		return false
	var lc: Dictionary = cfg(ctx).get("learning", {})
	return cr.beliefs.p(k) >= float(lc.get("avoid_p", 0.6)) and cr.beliefs.evidence_n(k, ctx.mind_cfg) >= float(lc.get("avoid_evidence", 0.9))


## Sucht das verletzte Wesen diese Art bevorzugt (Überzeugung „heilt“)?
static func seeks(cr: Creature, ctx: LifeContext, kind: String) -> bool:
	var k := "%s:%s" % [HEAL, kind]
	if not cr.beliefs.has_belief(k) or cr.health.part_damage.is_empty():
		return false
	return cr.beliefs.p(k) >= float(cfg(ctx).get("learning", {}).get("heal_p", 0.6))


static func statement(h: Dictionary, ctx: LifeContext = null) -> String:
	var kind := str(h.get("subject", ""))
	var nm := kind
	if ctx != null:
		nm = _name(ctx, kind)
	return ("%s macht krank" if str(h.get("kind", "")) == HARM else "%s heilt Verletzungen") % nm


static func _name(ctx: LifeContext, kind: String) -> String:
	if ctx == null or ctx.db == null:
		return kind
	return str(ctx.db.get_def("plants", kind).get("name", kind)).replace("_", " ")
