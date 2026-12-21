class_name FireModule
extends SimModule
## Alpha 1.10 (Plan 1.10): Feuer als Modul „technology.fire“ (optionaler Speicherabschnitt). Läuft auf jeder Karte, tut
## aber nichts, solange nichts brennt (Karte „Lichtung“ bleibt bitgleich: kein Blitz, kein Feuer, Abschnitt {"fire_on": false}).
## Takt nach der Technik (Wärmebilanz) – laufende Feuer stehen im Spielstand (Roadmap Abnahme).

var fire := FireSystem.new()
var _seen_acc: float = 0.0


func _init() -> void:
	id = "technology.fire"
	title = "Feuer"
	depends_on = ["technology", "ecology.plants"]
	has_section = true
	section_optional = true
	load_order = 45


func setup(p_life, p_ctx: LifeContext) -> void:
	super.setup(p_life, p_ctx)
	ctx.fire = fire
	fire.setup(ctx, {})


func on_world_built() -> void:
	fire.setup(ctx, life.db.config("fire"))


func tick(dt: float, _zone: int) -> void:
	fire.tick(dt)
	if fire.active():
		_seen_acc += dt
		if _seen_acc >= 2.0:
			_seen_acc = 0.0
			fire.note_seen()


func save_section() -> Dictionary:
	if not fire.active() and fire.book["ignitions"] == 0:
		return {"fire_on": false}
	return fire.to_dict()


func load_section(d: Dictionary) -> Dictionary:
	fire.setup(ctx, life.db.config("fire"))
	if not bool(d.get("fire_on", false)):
		return {"ok": true}
	_pending = d
	return {"ok": true}


var _pending: Dictionary = {}


## Brennende Stücke gibt es erst, wenn die Technik geladen ist.
func after_load() -> Array:
	if _pending.is_empty():
		return []
	var errs := fire.from_dict(_pending)
	_pending = {}
	return errs


func metrics() -> Dictionary:
	return {"brennend": fire.burning.size(), "zellen": fire.cells.size(), "verbrannt_kg": fire.book["burned_kg"], "energie_mj": float(fire.book["energy_j"]) / 1.0e6,
		"holzkohle_kg": fire.book["charcoal_kg"], "trockenheit": snappedf(fire.dryness(), 0.01)}


func audit() -> Array:
	return fire.audit()


func dispose() -> void:
	if ctx != null and ctx.fire == fire:
		ctx.fire = null
