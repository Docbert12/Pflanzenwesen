class_name AnimalsModule
extends SimModule
## Alpha 1.9 (Plan 1.9 T2): Wildtiere als Modul „ecology.animals“ (optionaler Speicherabschnitt). Nur im Ökosystem-Profil
## „kreislauf“ und nur auf Karten mit Startbestand in data/config/animals.json → maps; sonst tut das Modul nichts und
## schreibt {"animals_on": false} (die Karte „Lichtung“ bleibt bitgleich). Ein Spielstand ohne diesen Abschnitt lädt ohne Tiere.
## Takt: nach den Pflanzen und Fischen (Fressen nimmt von dort), vor den Handlungen (die Handlungen der Tiere laufen im
## gemeinsamen ActionExecutor).

var sys := AnimalSystem.new()
var _cfg: Dictionary = {}
var _armed: bool = false


func _init() -> void:
	id = "ecology.animals"
	title = "Ökologie: Tiere"
	depends_on = ["ecology.plants", "ecology.fish"]
	has_section = true
	section_optional = true
	load_order = 14


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.animals_sys = sys
	sys.setup(ctx, {})


func on_world_built() -> void:
	_cfg = life.db.config("animals")
	sys.setup(ctx, _cfg)
	_armed = true


func on_new_game() -> void:
	if not _armed:
		return
	_armed = false
	if ctx.ecology == null or not ctx.ecology.enabled() or _cfg.is_empty() or life.map == null:
		return
	var pm = life.modules.get_module("ecology.plants")
	sys.spawn_start(str(life.map.id), func(x: float, z: float) -> String: return pm._biome_at(x, z))


func tick(dt: float, _zone: int) -> void:
	if sys.enabled:
		sys.tick(dt)


func save_section() -> Dictionary:
	if not sys.enabled:
		return {"animals_on": false}
	return sys.save_section()


func load_section(d: Dictionary) -> Dictionary:
	_armed = false
	sys.setup(ctx, life.db.config("animals"))
	if not bool(d.get("animals_on", false)):
		return {"ok": true}
	var r := sys.load_section(d)
	if not r.get("ok", false):
		return {"ok": false, "code": "invalid", "message": "Abschnitt ecology.animals: " + str(r.get("message", ""))}
	return {"ok": true}


func after_load() -> Array:
	_armed = false
	return []


func metrics() -> Dictionary:
	if not sys.enabled:
		return {"aktiv": false}
	return {"aktiv": true}.merged(sys.metrics())


func audit() -> Array:
	return sys.audit()


func dispose() -> void:
	if ctx != null and ctx.animals_sys == sys:
		ctx.animals_sys = null
