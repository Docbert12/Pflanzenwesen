class_name TimeModule
extends SimModule
## Zeit und Himmel: Tag/Nacht und – seit Alpha 1.3 – Kalender und Klimaprofil der Welt
## (DayNightSystem, GameCalendar; beides reine Funktionen der Simulationszeit).
## Speicherabschnitt (optional): Klimaprofil und Kalenderwerte dieser Welt. Das Datum selbst steht nicht
## im Abschnitt – es folgt aus der Simulationszeit (Abschnitt „core“).
## Ein Spielstand ohne diesen Abschnitt (bis Alpha 1.2) läuft mit dem Profil „gleichmaessig“ weiter:
## eine alte Welt bekommt nie unbemerkt ein neues Klima (docs/plan_alpha_1_3.md E1).

var light: float = 1.0     # Lichtstärke dieses Simulationsbilds (0…1)
var _section_loaded: bool = false

func _init() -> void:
	id = "time.sky"
	title = "Zeit und Himmel (Kalender, Tag/Nacht)"
	depends_on = ["core"]
	has_section = true
	section_optional = true


func tick(_dt: float, _zone: int) -> void:
	light = ctx.day_night.light(ctx.now())


## Neues Spiel oder Laden: Profil der Kartenvorlage. Beim Laden folgt danach der Abschnitt (falls vorhanden).
func on_world_built() -> void:
	_section_loaded = false
	var t: MapTemplate = life.map
	if life.world != null:
		ctx.day_night.world_seed = life.world.world_seed    # fester Sternenhimmel je Welt (AP3)
	if t != null:
		ctx.day_night.apply_profile(t.climate_profile, DayNightSystem.template_overrides(t.climate, t.latitude_deg))


func save_section() -> Dictionary:
	return ctx.day_night.to_section()


func load_section(d: Dictionary) -> Dictionary:
	var errs := ctx.day_night.from_section(d)
	if not errs.is_empty():
		return {"ok": false, "code": "invalid", "message": "Abschnitt time.sky: " + "; ".join(errs)}
	_section_loaded = true
	return {"ok": true}


func after_load() -> Array:
	if _section_loaded:
		return []
	ctx.day_night.apply_profile(DayNightSystem.LEGACY_PROFILE, {})
	return ["time.sky: Spielstand ohne Klimaprofil (bis Alpha 1.2) – die Welt läuft gleichmäßig weiter, ohne Jahreszeiten"]


func metrics() -> Dictionary:
	var t := ctx.now()
	return {"uhrzeit": ctx.day_night.clock_text(t), "phase": ctx.day_night.phase_name(t), "licht": light,
		"datum": ctx.day_night.date_text(t), "jahreszeit": ctx.day_night.season_name(t), "profil": ctx.day_night.profile,
		"tageslicht_h": ctx.day_night.day_length_h(t), "mond": ctx.day_night.moon_phase_name(t), "mondlicht": ctx.day_night.moon_light(t),
		"sterne_sichtbar": ctx.day_night.star_visibility(t), "sternbilder": ctx.day_night.stars.constellations.size()}
