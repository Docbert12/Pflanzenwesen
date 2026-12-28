class_name WritingModule
extends SimModule
## Alpha 1.16 (Prompt 11, D19 „Papier“): Zeichen, Schrift, Bücher, Sammlungen, Maße, Kalender und Papier als Modul „culture.writing“
## (optionaler Speicherabschnitt). Läuft auf jeder Karte, tut aber nichts, solange niemand schreibt, misst oder Papier macht
## (Karte „Lichtung“: {"writing_on": false}). Zeichenkenntnis und Gelesenes liegen im Geist jedes Wesens (cr.tech).

var writing := WritingSystem.new()
var _pending: Dictionary = {}


func _init() -> void:
	id = "culture.writing"
	title = "Zeichen, Schrift und Bücher"
	depends_on = ["technology", "settlement", "life"]
	has_section = true
	section_optional = true
	load_order = 50
	after_load_order = 125


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.writing = writing
	writing.setup(ctx, {})


func on_world_built() -> void:
	writing.setup(ctx, life.db.config("writing"))
	ctx.sky_sense = life.modules.get_module("mind.sky")


func tick(dt: float, _zone: int) -> void:
	writing.tick(dt)
	if writing.collections.active():
		writing.collections.prune()


func save_section() -> Dictionary:
	if not writing.active():
		return {"writing_on": false}
	return writing.to_dict()


func load_section(d: Dictionary) -> Dictionary:
	writing.setup(ctx, life.db.config("writing"))
	ctx.sky_sense = life.modules.get_module("mind.sky")
	_pending = d if bool(d.get("writing_on", false)) else {}
	return {"ok": true}


## Aufzeichnungen brauchen ihre Stücke, Blätter ihre Feuchte – erst wenn alles andere geladen ist.
func after_load() -> Array:
	if _pending.is_empty():
		return []
	var errs := writing.from_dict(_pending)
	_pending = {}
	return errs


func metrics() -> Dictionary:
	return writing.metrics()


func audit() -> Array:
	return writing.audit() if writing.active() else []


func dispose() -> void:
	if ctx != null and ctx.writing == writing:
		ctx.writing = null
		ctx.sky_sense = null


## Ganze Zahlen im Geist nach dem Laden (JSON kennt nur Kommazahlen): Zeichenkenntnis, Gelesenes, Zählungen.
static func normalize_mind(t: Dictionary) -> void:
	for sys in t.get("signs", {}):
		for sid in t["signs"][sys]:
			var e: Dictionary = t["signs"][sys][sid]
			e["from"] = int(e.get("from", 0))
	for r in t.get("records", []):
		for f in ["doc", "section", "author", "known", "total"]:
			r[f] = int(r.get(f, 0))
		for o in ["origin", "src"]:
			for f in ["doc", "author"]:
				if (r.get(o, {}) as Dictionary).has(f):
					r[o][f] = int(r[o][f])
		DocumentSystem.normalize_statement(r["statement"])
	for k in t.get("measured", {}):
		for f in ["halves", "unit_by"]:
			t["measured"][k][f] = int(t["measured"][k][f])
	for k in t.get("warnings", {}):
		t["warnings"][k]["doc"] = int(t["warnings"][k].get("doc", 0))
	if t.has("own_ruler"):
		t["own_ruler"] = int(t["own_ruler"])
	for k in t.get("weighed", {}):
		t["weighed"][k]["heavier"] = int(t["weighed"][k]["heavier"])
	if t.has("day_count"):
		var d: Dictionary = t["day_count"]
		for f in ["last_day", "since_moon", "n"]:
			d[f] = int(d[f])
		d["cycles"] = (d["cycles"] as Array).map(func(v): return int(v))
	for k in t.get("calendar", {}):
		for f in ["days", "doc", "contradicted_by"]:
			if (t["calendar"][k] as Dictionary).has(f):
				t["calendar"][k][f] = int(t["calendar"][k][f])
	for k in t.get("sign_lessons", {}):
		for f in ["asked", "right"]:
			t["sign_lessons"][k][f] = int(t["sign_lessons"][k][f])
	for k in t.get("signs_shown", {}):
		for s in t["signs_shown"][k]:
			t["signs_shown"][k][s] = int(t["signs_shown"][k][s])
	for k in t.get("seen_writing", {}):
		t["seen_writing"][k] = int(t["seen_writing"][k])
	for k in t.get("writing_budget", {}):
		t["writing_budget"][k] = int(t["writing_budget"][k])
