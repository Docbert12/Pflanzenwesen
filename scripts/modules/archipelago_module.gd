class_name ArchipelagoModule
extends SimModule
## Alpha 1.17: Inselwelt als Modul „world.archipelago“ (optionaler Speicherabschnitt, nur in einer Welt aus mehreren Inseln belegt).

var arch := Archipelago.new()


func _init() -> void:
	id = "world.archipelago"
	title = "Inselwelt (Reisen über das Meer)"
	depends_on = ["technology.boats"]
	has_section = true
	section_optional = true
	load_order = 54
	after_load_order = 128


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.archipelago = arch
	arch.setup(ctx, {})


func on_world_built() -> void:
	arch.setup(ctx, life.db.config("voyages"))


func tick(dt: float, _zone: int) -> void:
	if arch.nr > 0:
		arch.tick(dt)


func save_section() -> Dictionary:
	if not arch.on():
		return {"world_on": false}
	var d := arch.to_dict()
	d["world_on"] = true
	return d


func load_section(d: Dictionary) -> Dictionary:
	arch.setup(ctx, life.db.config("voyages"))
	if bool(d.get("world_on", false)):
		arch.from_dict(d)
	return {"ok": true}


func metrics() -> Dictionary:
	return {"insel": arch.nr, "abgefahren": int(arch.stats["departed"]), "angekommen": int(arch.stats["arrived"]), "verschollen": int(arch.stats["lost"])}


func audit() -> Array:
	return arch.audit() if arch.on() else []


func dispose() -> void:
	if ctx != null and ctx.archipelago == arch:
		ctx.archipelago = null
