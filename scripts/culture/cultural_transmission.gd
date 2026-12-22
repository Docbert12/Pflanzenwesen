class_name CulturalTransmission
extends RefCounted
## Alpha 1.14 (Prompt 10 §5): Verbreitung von Regeln, Deutungen und Ritualen nur über Beobachtung, Gespräch, gemeinsame
## Tätigkeit und Vorführung. Herkunft und Unsicherheit bleiben erhalten: eine weitergesagte Regel trägt die Kette der Erzähler;
## Wiederholung desselben Gerüchts zählt nicht als neue unabhängige Quelle (gleicher Ursprung, ClaimEvaluator.origin_key).
## Das Spielerwissen (Gemeinschaftsfenster) zeigt Gesamtzahlen getrennt vom Wissen einzelner Wesen.

## Regel weitersagen (Gesprächsvorgang zwischen zwei Wesen in Hörweite): der Zuhörer kennt sie danach als „gehört“ mit Sicherheit
## hear_certainty × Vertrauen; kennt er sie schon, wird nichts doppelt gezählt.
static func tell_norm(ctx: LifeContext, speaker: Creature, listener: Creature, nid: int) -> Dictionary:
	var soc = ctx.society
	if soc == null or not soc.norms.knows(speaker.id, nid):
		return {"ok": false, "message": "Sprecher kennt die Regel nicht"}
	if ctx.distance_xz(speaker.position, listener.position) > float(ctx.m("communication").get("talk_range_m", 4.0)) + 1.0:
		return {"ok": false, "message": "nicht in Hörweite"}
	var cert := float(soc.cfg.get("norms", {}).get("hear_certainty", 0.6)) * listener.relations.trust(speaker.id)
	var known: Dictionary = soc.norms.norms[nid]["known_by"].get(speaker.id, {})
	var chain: Array = (known.get("chain", []) as Array).duplicate()
	chain.append(speaker.id)
	var learned: bool = soc.norms.learn(listener.id, nid, "gehört", cert)
	if learned:
		soc.norms.norms[nid]["known_by"][listener.id]["chain"] = chain
		soc.norms.take_stance(listener, nid)
	ctx.publish({"type": "norm_told", "actor": speaker.id, "target": listener.id, "position": speaker.position, "consequences": {"norm": nid, "new": learned}, "visibility_m": 4.0, "audible": true})
	return {"ok": true, "new": learned, "certainty": cert}


## Deutung weitersagen: der Zuhörer übernimmt sie oder bezweifelt sie (eigene sicherere Deutung).
static func tell_interpretation(ctx: LifeContext, speaker: Creature, listener: Creature, iid: int) -> Dictionary:
	var soc = ctx.society
	if soc == null or not soc.religion.personal.get(speaker.id, {}).has(iid):
		return {"ok": false, "message": "Sprecher vertritt diese Deutung nicht"}
	var ok: bool = soc.religion.adopt(listener, iid, speaker.id)
	ctx.publish({"type": "interpretation_told", "actor": speaker.id, "target": listener.id, "position": speaker.position, "consequences": {"interpretation": iid, "adopted": ok}, "visibility_m": 4.0, "audible": true})
	return {"ok": true, "adopted": ok}


## Zahl unabhängiger Quellen einer Regel bei einem Wesen: Wiederholung über dieselbe Kette zählt einmal.
static func independent_sources(ctx: LifeContext, nid: int) -> int:
	var soc = ctx.society
	var origins := {}
	for cid in soc.norms.norms.get(nid, {}).get("known_by", {}):
		var k: Dictionary = soc.norms.norms[nid]["known_by"][cid]
		var ch: Array = k.get("chain", [])
		origins[str(ch[0]) if not ch.is_empty() else str(cid)] = true
	return origins.size()
