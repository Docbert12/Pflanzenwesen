class_name MetallurgyModule
extends SimModule
## Alpha 1.15: Erze, Verhüttung, Legierungen, Metallwerkzeuge als Modul „technology.metallurgy“ (optionaler Speicherabschnitt).
## Läuft auf jeder Karte, tut aber nichts, solange es weder Erz noch gemischte oder kalt verformte heiße Metalle gibt
## (Karte „Lichtung“: {"metallurgy_on": false}). Takt nach den Brennstellen (Temperaturen dieses Schritts).

var smelt := SmeltSystem.new()
var _pending: Dictionary = {}


func _init() -> void:
	id = "technology.metallurgy"
	title = "Erz, Verhüttung und Metall"
	depends_on = ["technology", "technology.fire", "technology.ceramics"]
	has_section = true
	section_optional = true
	load_order = 49


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.metallurgy = smelt
	smelt.setup(ctx)


func on_world_built() -> void:
	smelt = SmeltSystem.new()
	ctx.metallurgy = smelt
	smelt.setup(ctx)


func tick(dt: float, _zone: int) -> void:
	smelt.tick(dt)


func save_section() -> Dictionary:
	if not smelt.active():
		return {"metallurgy_on": false}
	return smelt.to_dict()


func load_section(d: Dictionary) -> Dictionary:
	smelt = SmeltSystem.new()
	ctx.metallurgy = smelt
	smelt.setup(ctx)
	if not bool(d.get("metallurgy_on", true)) and not d.has("book"):
		return {"ok": true}
	_pending = d
	return {"ok": true}


func after_load() -> Array:
	if not _pending.is_empty():
		smelt.from_dict(_pending)
		_pending = {}
	# Funde aus Spielständen vor 1.15 (Erze als Erzgestein, Gold ohne eigenes Material) auf die eigenen Stoffe anheben
	for mid in SaveManager.sorted_keys(ctx.material_pieces):
		OreSystem.upgrade_find(ctx, ctx.material_pieces[mid])
	return []


func metrics() -> Dictionary:
	return {"verhuettet": int(smelt.book["smelts"]), "metall_kg": snappedf(float(smelt.book["metal_kg"]), 0.0001), "legierungen": int(smelt.book["alloys"]),
		"guesse": int(smelt.book["casts"]), "schlacke_kg": snappedf(float(smelt.book["slag_kg"]), 0.001)}


func audit() -> Array:
	return smelt.audit()


func dispose() -> void:
	if ctx != null and ctx.metallurgy == smelt:
		ctx.metallurgy = null
