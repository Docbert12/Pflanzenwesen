class_name GroupMembership
extends RefCounted
## Alpha 1.14 (Prompt 10 §4): Mitgliedschaft als Datensatz und die eigene Bewertung einer Einladung durch das Wesen.
## Mitgliedschaft ist nicht Aufenthalt, Abstammung, Ähnlichkeit oder Glaube – sie entsteht nur durch einen Vorgang
## (Gründung, Einladung + eigene Zusage) und endet nur durch einen Vorgang (Austritt, anerkannter Ausschluss).

static func record(cid: int, t: float, how: String, by: int) -> Dictionary:
	return {"id": cid, "since": snappedf(t, 0.01), "how": how, "by": by, "roles": [], "recognized": true}


## Bewertung einer Einladung durch das eingeladene Wesen selbst. Rückgabe {accept, score, parts}.
static func evaluate_invite(cr: Creature, inviter_id: int, group: Dictionary, cfg: Dictionary) -> Dictionary:
	var gc: Dictionary = cfg.get("groups", {})
	var trust := cr.relations.trust(inviter_id)
	# gemeinsame Praxis: das Wesen kennt die Praktiken der Gemeinschaft aus eigener Tätigkeit (tech-Schlüssel)
	var shared := 0.0
	var interests: Array = group.get("interests", [])
	for it in interests:
		if _practices(cr).has(str(it)):
			shared += 1.0
	var interest := shared / maxf(1.0, float(interests.size()))
	var social := cr.personality.v("geselligkeit")
	var size_pen := float(gc.get("size_penalty_per_member", 0.01)) * float((group.get("members", {}) as Dictionary).size())
	var parts := {"vertrauen": float(gc.get("w_trust", 0.45)) * trust, "gemeinsame_praxis": float(gc.get("w_interest", 0.25)) * interest,
		"geselligkeit": float(gc.get("w_social", 0.3)) * social, "größe": -size_pen}
	var score := 0.0
	for k in parts:
		score += float(parts[k])
	return {"accept": score >= float(gc.get("join_threshold", 0.5)), "score": snappedf(score, 0.001), "parts": parts}


## Praktiken eines Wesens aus eigener Tätigkeit (Verfahren, Anbauwissen, Gärwissen) – für „gemeinsame Interessen“.
static func _practices(cr: Creature) -> Dictionary:
	var out := {}
	for k in (cr.tech.get("procedures", {}) as Dictionary):
		out[str(k).get_slice(":", 0)] = true
	if not (cr.tech.get("agri", {}) as Dictionary).is_empty():
		out["anbau"] = true
	if not (cr.tech.get("ferment", {}) as Dictionary).is_empty():
		out["gaeren"] = true
	if bool(cr.tech.get("salt_known", false)):
		out["salz"] = true
	return out
