class_name MechanicsModule
extends SimModule
## Alpha 1.18: Räder, Karren, Rampen, Hebewerke und Fahrstühle als Modul „technology.mechanics“ (optionaler Speicherabschnitt).
## Tut nichts, solange es keine Vorrichtung gibt (Karte „Lichtung“: {"mechanics_on": false}).

var mechanics := MechanicsSystem.new()
var _pending: Dictionary = {}


func _init() -> void:
	id = "technology.mechanics"
	title = "Mechanik (Räder, Karren, Heben)"
	depends_on = ["technology", "life"]
	has_section = true
	section_optional = true
	load_order = 54
	after_load_order = 127


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.mechanics = mechanics
	mechanics.setup(ctx, {})


func on_world_built() -> void:
	mechanics.setup(ctx, life.db.config("mechanics"))


func tick(dt: float, _zone: int) -> void:
	if mechanics.active():
		mechanics.tick(dt)


func save_section() -> Dictionary:
	if not mechanics.active():
		return {"mechanics_on": false}
	var d := mechanics.to_dict()
	d["mechanics_on"] = true
	return d


func load_section(d: Dictionary) -> Dictionary:
	mechanics.setup(ctx, life.db.config("mechanics"))
	_pending = d if bool(d.get("mechanics_on", false)) else {}
	return {"ok": true}


func after_load() -> Array:
	if not _pending.is_empty():
		mechanics.from_dict(_pending)
		_pending = {}
	return []


func metrics() -> Dictionary:
	return {"karren": mechanics.carts.size(), "rampen": mechanics.ramps.size(), "räder_gemacht": int(mechanics.stats["wheels"]), "karrenweg_m": snappedf(float(mechanics.stats["cart_m"]), 0.1), "gebrochen": int(mechanics.stats["broken"])}


func audit() -> Array:
	return mechanics.audit() if mechanics.active() else []


func dispose() -> void:
	if ctx != null and ctx.mechanics == mechanics:
		ctx.mechanics = null
