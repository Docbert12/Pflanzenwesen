class_name KnowledgeCollectionViewer
extends RefCounted
## Alpha 1.16 (Prompt 11 §15, §20): Sammlungen als Text. Weltfakten (was wirklich am Ort liegt) und Kenntnis des ausgewählten Wesens getrennt.

static func text(life: LifeSimulation, cid: int) -> String:
	var ctx := life.ctx
	if ctx.writing == null:
		return ""
	var w: WritingSystem = ctx.writing
	var L: Array = ["[b]Wissenssammlungen[/b] – [i]Weltfakten[/i]"]
	if w.collections.items.is_empty():
		L.append("  keine (eine Sammlung entsteht, wenn ein Wesen mindestens zwei Aufzeichnungen an einem Lagerplatz ordnet)")
	for id in SaveManager.sorted_keys(w.collections.items):
		var c: Dictionary = w.collections.items[id]
		var ids := w.collections.docs_at(int(c["storage"]))
		var ps: Array = []
		for d in ids:
			var doc: Dictionary = w.docs.docs[d]
			ps.append("#%d (%s, %.0f %% lesbar)" % [d, DocumentContent.TYPE_LABEL.get(str((doc["sections"] as Array)[0]["type"]), "?") if not (doc["sections"] as Array).is_empty() else "leer", w.docs.legibility(doc) * 100.0])
		L.append("  Sammlung #%d am Lagerplatz #%d, geordnet %s von #%d; Zugang: %s; Mitwirkende %s" % [int(id), int(c["storage"]), str(c["order"]), int(c["founder"]), str(c["access"]), ", ".join((c["members"] as Array).map(func(x): return "#%d" % int(x)))])
		L.append("    am Ort: %s" % (", ".join(ps) if not ps.is_empty() else "nichts mehr"))
		var cr: Creature = ctx.creatures.get(cid, null)
		if cr != null:
			var k: Dictionary = (cr.tech.get("collections", {}) as Dictionary).get(str(int(id)), {})
			L.append("    #%d kennt: %s" % [cid, "%d Aufzeichnungen (Stand Tag %.1f)" % [(k["docs"] as Dictionary).size(), float(k["t"]) / 600.0] if not k.is_empty() else "die Ordnung nicht"])
	var lost := w.lost_scripts()
	if not lost.is_empty():
		L.append("[b]Verlorene Schriften[/b] (niemand Lebendes versteht ein Zeichen): %s" % ", ".join(lost.map(func(x): return "#%d" % int(x))))
	return "\n".join(L)
