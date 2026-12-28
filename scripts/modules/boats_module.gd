class_name BoatsModule
extends SimModule
## Alpha 1.17: Boote und Wasserwege als Modul „technology.boats“ (optionaler Speicherabschnitt). Tut nichts, solange kein Boot im Wasser liegt
## (Karte „Lichtung“: {"boats_on": false}).

var boats := BoatSystem.new()
var _pending: Dictionary = {}


func _init() -> void:
	id = "technology.boats"
	title = "Boote und Wasserwege"
	depends_on = ["technology", "life"]
	has_section = true
	section_optional = true
	load_order = 52
	after_load_order = 126


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.boats = boats
	boats.setup(ctx, {})


func on_world_built() -> void:
	boats.setup(ctx, life.db.config("boats"))


func tick(dt: float, _zone: int) -> void:
	if not boats.boats.is_empty():
		boats.tick(dt)


func save_section() -> Dictionary:
	if not boats.active():
		return {"boats_on": false}
	var d := boats.to_dict()
	d["boats_on"] = true
	return d


func load_section(d: Dictionary) -> Dictionary:
	boats.setup(ctx, life.db.config("boats"))
	_pending = d if bool(d.get("boats_on", false)) else {}
	return {"ok": true}


func after_load() -> Array:
	if not _pending.is_empty():
		boats.from_dict(_pending)
		_pending = {}
	return []


func metrics() -> Dictionary:
	return {"boote": boats.boats.size(), "gebaut": int(boats.stats["built"]) + int(boats.stats["hollowed"]), "gefahren_m": snappedf(float(boats.stats["distance_m"]), 0.1), "vollgelaufen": int(boats.stats["swamped"])}


func audit() -> Array:
	return boats.audit() if boats.active() else []


func dispose() -> void:
	if ctx != null and ctx.boats == boats:
		ctx.boats = null
