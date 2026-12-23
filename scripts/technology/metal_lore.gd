class_name MetalLore
extends RefCounted
## Alpha 1.15 (Plan V26): Verfahrenswissen der Metallverarbeitung. Entsteht nur aus tatsächlichen, wahrgenommenen Ereignissen: Wer es tut (bzw.
## den Tiegel in die Brennstelle gestellt hat und dabei ist, wenn das Metall fließt), hat es selbst getan; wer in Sichtweite ist, hat zugesehen.
## Aufruf aus Perception.broadcast mit den Beobachtern des Ereignisses. Kein Technologiebaum: kein Schlüssel schaltet eine Handlung frei, er
## macht eine Option nur wahrscheinlicher (MetalBehavior, WorkSystem).
##
## Schlüssel: waschen:erz · roesten:<Erz> · verhuetten:<Metall> · legieren:<Legierung> · gluehen:<Metall> · loeten:<Lot> · schaeften:<Metall> ·
## formguss:<Metall>

const LABELS := {"waschen": "Erz im Wasser waschen", "roesten": "Erz im Feuer rösten", "verhuetten": "aus Erz Metall gewinnen", "legieren": "Metalle zusammenschmelzen",
	"gluehen": "Metall weichglühen", "loeten": "Metallteile löten", "schaeften": "einen Metallkopf schäften", "formguss": "in eine zweiteilige Form gießen"}


static func key_of(ev: Dictionary) -> String:
	var cs: Dictionary = ev.get("consequences", {})
	match str(ev.get("type", "")):
		"ore_washed":
			return "waschen:erz"
		"ore_roasted":
			return "roesten:%s" % str(cs.get("ore", ""))
		"metal_smelted":
			return "verhuetten:%s" % str(cs.get("metal", ""))
		"alloy_made":
			return "legieren:%s" % str(cs.get("alloy", ""))
		"metal_annealed":
			return "gluehen:%s" % str(cs.get("material", ""))
		"parts_soldered":
			return "loeten:%s" % str(cs.get("lot", ""))
		"tool_hafted":
			return "schaeften:%s" % str(cs.get("material", ""))
		"metal_cast":
			return "formguss:%s" % str(cs.get("material", ""))
	return ""


static func on_event(ctx: LifeContext, ev: Dictionary, seen_by: Array) -> void:
	var key := key_of(ev)
	if key == "":
		return
	var actor := int(ev.get("actor", 0))
	for id in seen_by:
		var cr: Creature = ctx.creatures.get(int(id), null)
		if cr == null or not cr.alive or cr.tech.is_empty():
			continue
		if int(id) == actor:
			ProceduralKnowledge.record_own(ctx, cr, key, true, [key.split(":")[1]], 0, describe(key))
		else:
			ProceduralKnowledge.record_observed(ctx, cr, key, actor, true, false)


static func describe(key: String) -> String:
	var p := key.split(":")
	var m := p[1] if p.size() > 1 else ""
	var t := str(LABELS.get(p[0], p[0]))
	return t if m in ["", "erz"] else "%s (%s)" % [t, name_of(m)]


static func name_of(m: String) -> String:
	return str({"copper": "Kupfer", "tin": "Zinn", "lead": "Blei", "gold": "Gold", "silver": "Silber", "bronze": "Bronze", "brass": "Messing", "solder": "Weichlot",
		"malachite": "Malachit", "tin_ore": "Zinnstein", "galena": "Bleiglanz", "calamine": "Galmei"}.get(m, m))


## Weiß das Wesen, dass aus Erz Metall wird (gehört, gesehen oder selbst getan)?
static func knows_smelting(cr: Creature) -> bool:
	return WorkSystem.knows_procedure(cr, "verhuetten:", "gehört")
