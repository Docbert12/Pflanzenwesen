class_name LearningInspector
extends RefCounted
## Alpha 1.16 (Prompt 11 §20, §24): Lernstand eines Wesens und Vergleich zweier Wesen. Text aus dem Zustand, keine Deutung:
## Zeichenkenntnis je System mit Herkunft, Gelesenes mit Verständnis und Prüfstand, praktische Erfahrung zum beschriebenen Verfahren.

static func text(life: LifeSimulation, cid: int) -> String:
	var ctx := life.ctx
	var cr: Creature = ctx.creatures.get(cid, null)
	if ctx.writing == null or cr == null:
		return "[i]Kein Wesen ausgewählt.[/i]"
	var w: WritingSystem = ctx.writing
	var L: Array = ["[b]Lernstand von Wesen #%d[/b] – [i]was es selbst weiß[/i]" % cid]
	var any := false
	for sys in SaveManager.sorted_keys(w.symbols.systems):
		var known := LiteracySystem.known_signs(ctx, cr, int(sys))
		var rec: Dictionary = (cr.tech.get("signs", {}) as Dictionary).get(str(int(sys)), {})
		if rec.is_empty():
			continue
		any = true
		var src := {}
		for sid in rec:
			src[str(rec[sid]["src"])] = int(src.get(str(rec[sid]["src"]), 0)) + 1
		var ps: Array = []
		for k in src:
			ps.append("%d %s" % [src[k], k])
		L.append("  Schrift #%d (%s): versteht %d von %d Zeichen · %s" % [int(sys), str(w.symbols.systems[sys]["name"]), known.size(), (w.symbols.systems[sys]["signs"] as Dictionary).size(), ", ".join(ps)])
	if not any:
		L.append("  kennt keine Schrift")
	var recs: Array = cr.tech.get("records", [])
	L.append("[b]Gelesen[/b] (%d)" % recs.size())
	for i in range(recs.size() - 1, maxi(-1, recs.size() - 9), -1):
		var r: Dictionary = recs[i]
		var st: Dictionary = r["statement"]
		L.append("  Aufzeichnung #%d: %s · %d von %d Zeichen · Autor %s · Sicherheit %.0f %% · %s%s" % [int(r["doc"]), DocumentContent.text(st, ctx) if not st.is_empty() else "[i]nicht verstanden[/i]",
			int(r["known"]), int(r["total"]), "#%d" % int(r["author"]) if int(r["author"]) != 0 else "unbekannt", float(r["certainty"]) * 100.0, w.record_status(cr, r), " · " + str(r["note"]) if str(r["note"]) != "" else ""])
		if not st.is_empty() and str(st["type"]) == "verfahren":
			L.append("      eigene Erfahrung: %s" % ProceduralKnowledge.LEVEL_LABEL.get(ProceduralKnowledge.level(cr, str(st["key"])), "unbekannt"))
	var cal: Dictionary = cr.tech.get("calendar", {})
	for k in cal:
		L.append("[b]Kalender[/b]: %s alle %d Tage (%s)" % [SymbolSystem.label(str(k), ctx), int(cal[k]["days"]), str(cal[k]["src"])])
	if cr.tech.has("day_count"):
		L.append("[b]Tageskerben[/b]: %d, Abstände zwischen Vollmonden %s" % [int(cr.tech["day_count"]["n"]), str(cr.tech["day_count"]["cycles"])])
	return "\n".join(L)


## Vergleich zweier Wesen: gemeinsame und unterschiedliche Zeichen, wer was gelesen hat, praktischer Stand je Verfahren.
static func compare_text(life: LifeSimulation, a_id: int, b_id: int) -> String:
	var ctx := life.ctx
	var a: Creature = ctx.creatures.get(a_id, null)
	var b: Creature = ctx.creatures.get(b_id, null)
	if ctx.writing == null or a == null or b == null or a == b:
		return ""
	var L: Array = ["[b]Vergleich #%d und #%d[/b]" % [a_id, b_id]]
	for sys in SaveManager.sorted_keys(ctx.writing.symbols.systems):
		var ka := LiteracySystem.known_signs(ctx, a, int(sys))
		var kb := LiteracySystem.known_signs(ctx, b, int(sys))
		if ka.is_empty() and kb.is_empty():
			continue
		var both := ka.filter(func(x): return x in kb).size()
		L.append("  Schrift #%d: beide %d · nur #%d %d · nur #%d %d" % [int(sys), both, a_id, ka.size() - both, b_id, kb.size() - both])
	var keys := {}
	for cr in [a, b]:
		for k in cr.tech["procedures"]:
			keys[k] = true
	var n := 0
	for k in SaveManager.sorted_keys(keys):
		var la := ProceduralKnowledge.level(a, str(k))
		var lb := ProceduralKnowledge.level(b, str(k))
		if la != lb and n < 10:
			L.append("  %s: #%d %s · #%d %s" % [ProceduralKnowledge.describe_key(str(k)), a_id, ProceduralKnowledge.LEVEL_LABEL.get(la, la), b_id, ProceduralKnowledge.LEVEL_LABEL.get(lb, lb)])
			n += 1
	return "\n".join(L)
