class_name CeramicsModule
extends SimModule
## Alpha 1.13 (Roadmap: Ton, Keramik und eigener Ofen): Brennstellen, Trocknen und Brennen von Ton, Kalkkreislauf als Modul
## „technology.ceramics“ (optionaler Speicherabschnitt). Läuft auf jeder Karte, tut aber nichts, solange es keinen
## Tonkörper, keinen gebrannten Kalk und keine Brennstelle gibt (Karte „Lichtung“: {"ceramics_on": false}).
## Takt nach dem Feuer (Leistung der Brennstellen) und vor der nächsten Wärmebilanz.

var kilns := KilnSystem.new()
var _pending: Dictionary = {}


func _init() -> void:
	id = "technology.ceramics"
	title = "Ton, Keramik und Öfen"
	depends_on = ["technology", "technology.fire"]
	has_section = true
	section_optional = true
	load_order = 48


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.kilns = kilns
	kilns.setup(ctx, {})


func on_world_built() -> void:
	kilns.setup(ctx, life.db.config("ceramics"))


func tick(dt: float, _zone: int) -> void:
	kilns.tick(dt)


func save_section() -> Dictionary:
	if not kilns.active():
		return {"ceramics_on": false}
	return kilns.to_dict()


func load_section(d: Dictionary) -> Dictionary:
	kilns.setup(ctx, life.db.config("ceramics"))
	if not bool(d.get("ceramics_on", true)) and not d.has("kilns"):
		return {"ok": true}
	_pending = d
	return {"ok": true}


func after_load() -> Array:
	if _pending.is_empty():
		return []
	var errs := kilns.from_dict(_pending)
	_pending = {}
	kilns.after_load()
	return errs


func metrics() -> Dictionary:
	var lb := LimeSystem.balance(ctx)
	return {"brennstellen": kilns.kilns.size(), "gebrannt": int(kilns.book["fired_pieces"]), "gerissen": int(kilns.book["cracked"]),
		"geplatzt": int(kilns.book["burst"]), "hoechste_k": snappedf(float(kilns.book["peak_k"]), 0.1), "kupfer_geschmolzen": int(kilns.book["melts"]),
		"kalk_mol": snappedf(float(lb["ca_mol"]), 0.001), "co2_kg": snappedf(float(kilns.book["co2_kg"]), 0.001)}


func audit() -> Array:
	return kilns.audit()


func dispose() -> void:
	if ctx != null and ctx.kilns == kilns:
		ctx.kilns = null
