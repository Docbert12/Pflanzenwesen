class_name DayNightSystem
extends RefCounted
## Tag-Nacht-Zyklus auf Basis der Simulationszeit (nicht der Bildrate, nicht der Kamera).
## Tageszeit t ∈ [0,1): 0 = Mitternacht, 0,25 = Sonnenaufgang, 0,5 = Mittag, 0,75 = Sonnenuntergang.
## Licht = max(0, sin(2π(t − 0,25))) – nachts 0. Spielwert, kein astronomisches Modell.
##
## Alpha 1.3 (docs/plan_alpha_1_3.md E1, E2, E4): einzige Stelle für Tageszeit, Datum und Licht.
## Jede Welt hat ein Klimaprofil (data/config/climate.json): „gleichmaessig“ = Stand bis Alpha 1.2
## (jeder Tag gleich, Anzeige „Tag N“, Licht nach der Formel oben), „jahreslauf“ = Kalender mit
## Jahreszeiten und Sonnenstand aus Breite und Datum (SkyModel: Tageslänge, Lichtstärke, Sonnenrichtung).
## Das Profil kommt aus der Kartenvorlage (neues Spiel) oder aus dem Spielstand (Modul „time.sky“).

const LEGACY_PROFILE := "gleichmaessig"
## Gilt, wenn data/config/climate.json fehlt (Tests ohne Definitionen): nur das bisherige Verhalten.
const BUILTIN_PROFILES := {"gleichmaessig": {"title": "Gleichmäßig", "seasons": false}}

var day_length_s: float = 600.0
var start_time_of_day: float = 0.3
var calendar := GameCalendar.new()
var sky := SkyModel.new()
var stars := StarField.new()          # Sternenhimmel dieser Welt (nur Profile mit Jahreszeiten)
var world_seed: int = 0
var cloud_dim: float = 1.0            # Anteil des Sonnenlichts unter den Wolken (setzt das Modul world.climate je Takt; 1 = klar)
var climate: Dictionary = {}          # data/config/climate.json
var profile: String = LEGACY_PROFILE
var seasons: bool = false
var _day_cfg: Dictionary = {}


func setup(cfg: Dictionary) -> void:
	var d: Dictionary = cfg.get("day_night", {})
	day_length_s = float(d.get("day_length_s", 600.0))
	start_time_of_day = float(d.get("start_time_of_day", 0.3))
	_day_cfg = d
	calendar.setup(d, {})


## Alpha 1.3: Klimadefinitionen übernehmen und das Vorgabeprofil einstellen.
func setup_climate(p_climate: Dictionary) -> void:
	climate = p_climate
	apply_profile(default_profile(), {})


func profiles() -> Dictionary:
	var p: Dictionary = climate.get("profiles", {})
	return p if not p.is_empty() else BUILTIN_PROFILES


func default_profile() -> String:
	return str(climate.get("default_profile", LEGACY_PROFILE))


## Profilname einer Kartenvorlage ("" = Vorgabeprofil).
func resolve_profile(p_profile: String) -> String:
	return p_profile if p_profile != "" else default_profile()


## Prüft Profil und Überschreibungen (Kartenvorlage oder Spielstand). Leere Liste = in Ordnung.
func check_profile(p_profile: String, overrides: Dictionary) -> Array:
	var errs: Array = []
	var name := resolve_profile(p_profile)
	if not profiles().has(name):
		var known: Array = profiles().keys()
		known.sort()
		errs.append("Klimaprofil '%s' ist nicht definiert (data/config/climate.json kennt: %s)." % [name, ", ".join(known)])
	var cal = overrides.get("calendar", {})
	if typeof(cal) != TYPE_DICTIONARY:
		errs.append("Klimaprofil: calendar muss ein Objekt sein.")
	else:
		errs.append_array(GameCalendar.check(cal))
	var sk = overrides.get("sky", {})
	if typeof(sk) != TYPE_DICTIONARY:
		errs.append("Klimaprofil: sky muss ein Objekt sein.")
	else:
		errs.append_array(SkyModel.check(sk))
	return errs


## Stellt Profil und Kalender dieser Welt ein. Bei Fehlern bleibt der bisherige Zustand (Rückgabe: Fehler).
func apply_profile(p_profile: String, overrides: Dictionary) -> Array:
	var errs := check_profile(p_profile, overrides)
	if not errs.is_empty():
		return errs
	profile = resolve_profile(p_profile)
	seasons = bool(profiles()[profile].get("seasons", false))
	var cal: Dictionary = (climate.get("calendar", {}) as Dictionary).duplicate(true)
	var o: Dictionary = overrides.get("calendar", {})
	for k in o:
		cal[k] = o[k]
	calendar.setup(_day_cfg, cal)
	var sk: Dictionary = (climate.get("sky", {}) as Dictionary).duplicate(true)
	var so: Dictionary = overrides.get("sky", {})
	for k in so:
		sk[k] = so[k]
	if not sk.has("latitude_deg"):
		sk["latitude_deg"] = 50.0
	sky.setup(sk)
	calendar.south = seasons and sky.latitude_deg < 0.0
	cloud_dim = 1.0
	_rebuild_stars()
	return errs


## Startwert der Welt: daraus entsteht ihr fester Sternenhimmel.
func set_world_seed(p_seed: int) -> void:
	world_seed = p_seed
	_rebuild_stars()


func _rebuild_stars() -> void:
	if seasons:
		stars.generate(sky.star_seed if sky.star_seed > 0 else world_seed, sky.axial_tilt_deg, sky.star_background_count)
	else:
		stars.stars.clear()
		stars.constellations.clear()


## Zustand dieser Welt für den Spielstand (Abschnitt des Moduls „time.sky“).
func to_section() -> Dictionary:
	return {"climate_profile": profile, "calendar": calendar.to_dict(), "sky": sky.to_dict()}


func from_section(d: Dictionary) -> Array:
	return apply_profile(str(d.get("climate_profile", LEGACY_PROFILE)), {"calendar": d.get("calendar", {}), "sky": d.get("sky", {})})


## Überschreibungen aus einer Kartenvorlage: Angabe „climate“ der Vorlage plus ihre geografische Breite.
static func template_overrides(climate_raw: Dictionary, latitude_deg: float) -> Dictionary:
	var o := {"calendar": climate_raw.get("calendar", {}), "sky": climate_raw.get("sky", {})}
	if typeof(o["sky"]) == TYPE_DICTIONARY:
		var sk: Dictionary = (o["sky"] as Dictionary).duplicate(true)
		if not sk.has("latitude_deg"):
			sk["latitude_deg"] = latitude_deg
		o["sky"] = sk
	return o


func time_of_day(sim_time: float) -> float:
	return fposmod(start_time_of_day + sim_time / day_length_s, 1.0)


func day_number(sim_time: float) -> int:
	return int(floor(start_time_of_day + sim_time / day_length_s)) + 1


## Datum für den Spieler: ohne Jahreszeiten „Tag N“ (wie bis Alpha 1.2), sonst „Jahr J · Jahreszeit, Tag T“.
func date_text(sim_time: float) -> String:
	if not seasons:
		return "Tag %d" % day_number(sim_time)
	return calendar.date_text(sim_time)


func season_name(sim_time: float) -> String:
	return calendar.season_name(sim_time) if seasons else ""


## Licht 0…1 (Photosynthese, Darstellung). Ohne Jahreszeiten die Formel bis Alpha 1.2, sonst der Sonnenstand.
func light(sim_time: float) -> float:
	if not seasons:
		return maxf(0.0, sin(TAU * (time_of_day(sim_time) - 0.25)))
	return sky.light(calendar.year_fraction(sim_time), time_of_day(sim_time)) * cloud_dim


## Licht bei klarem Himmel (ohne Wolken) – für Vergleiche und Anzeigen.
func clear_sky_light(sim_time: float) -> float:
	if not seasons:
		return maxf(0.0, sin(TAU * (time_of_day(sim_time) - 0.25)))
	return sky.light(calendar.year_fraction(sim_time), time_of_day(sim_time))


## Tageslicht dieses Tages in Stunden eines 24-Stunden-Tages (ohne Jahreszeiten immer 12).
func day_length_h(sim_time: float) -> float:
	return sky.day_length_h(calendar.year_fraction(sim_time)) if seasons else 12.0


# ── Mond und Sterne (nur Profile mit Jahreszeiten; sonst gibt es keinen Mond und keine Sterne) ──

## Mondphase 0…1 (0 = Neumond, 0,5 = Vollmond); −1 ohne Jahreszeiten.
func moon_phase(sim_time: float) -> float:
	return sky.moon_phase(calendar.days_since_epoch(sim_time)) if seasons else -1.0


func moon_phase_name(sim_time: float) -> String:
	return sky.moon_phase_name(moon_phase(sim_time)) if seasons else ""


func moon_illumination(sim_time: float) -> float:
	return sky.moon_illumination(moon_phase(sim_time)) if seasons else 0.0


func moon_elevation_deg(sim_time: float) -> float:
	return sky.moon_elevation_deg(calendar.year_fraction(sim_time), time_of_day(sim_time), moon_phase(sim_time)) if seasons else -90.0


## Mondlicht 0…moon_light_max (für Wahrnehmung und Darstellung; die Photosynthese nutzt nur light()).
func moon_light(sim_time: float) -> float:
	return sky.moon_light(calendar.year_fraction(sim_time), time_of_day(sim_time), moon_phase(sim_time)) if seasons else 0.0


## Helligkeit der Umgebung 0…1: Sonnenlicht, nachts Mondlicht.
func ambient_light(sim_time: float) -> float:
	return maxf(light(sim_time), moon_light(sim_time))


## Sichtbarkeit der Sterne 0…1 (0 = Tag).
func star_visibility(sim_time: float) -> float:
	return sky.night_factor(calendar.year_fraction(sim_time), time_of_day(sim_time)) if seasons else 0.0


## Sichtbare Sternbilder (Mitte mindestens 10° hoch), höchstes zuerst; leer am Tag.
func visible_constellations(sim_time: float) -> Array:
	if not seasons:
		return []
	return stars.visible_constellations(sky, calendar.year_fraction(sim_time), time_of_day(sim_time))


## Himmel in Worten für den Spieler, z. B. „Vollmond · am Himmel: Die Ranke“ ("" ohne Jahreszeiten).
func sky_text(sim_time: float) -> String:
	if not seasons:
		return ""
	var s := moon_phase_name(sim_time)
	var vis := visible_constellations(sim_time)
	if not vis.is_empty():
		s += " · am Himmel: %s" % str(vis[0]["name"])
	return s


## Tagesabschnitt. Mit Jahreszeiten richten sich die Grenzen nach Sonnenauf- und -untergang; zur
## Tagundnachtgleiche (Aufgang 06:00, Untergang 18:00) sind es genau die Grenzen bis Alpha 1.2.
func phase_name(sim_time: float) -> String:
	var t := time_of_day(sim_time)
	var rise := 0.25
	var sset := 0.75
	if seasons:
		var yf := calendar.year_fraction(sim_time)
		var df := sky.day_fraction(yf)
		if df <= 0.0:
			return "Nacht"
		if df >= 1.0:
			return "Tag"
		rise = sky.sunrise_tod(yf)
		sset = sky.sunset_tod(yf)
	if t < rise - 0.03 or t >= sset + 0.05:
		return "Nacht"
	if t < rise + 0.07:
		return "Morgen"
	if t < sset - 0.07:
		return "Tag"
	return "Abend"


func clock_text(sim_time: float) -> String:
	var minutes := int(time_of_day(sim_time) * 1440.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## Richtung des Sonnenlichts (für die Darstellung). Mit Jahreszeiten: echte Sonnenhöhe und Himmelsrichtung
## (flache Wintersonne, lange Schatten); unter 4° Höhe bleibt die Lichtrichtung knapp über dem Horizont.
func sun_rotation_deg(sim_time: float) -> Vector3:
	if seasons:
		var yf := calendar.year_fraction(sim_time)
		var tod := time_of_day(sim_time)
		return Vector3(-clampf(sky.elevation_deg(yf, tod), 4.0, 89.0), sky.azimuth_deg(yf, tod), 0.0)
	var a := (time_of_day(sim_time) - 0.25) * 360.0
	return Vector3(-clampf(sin(deg_to_rad(a)) * 75.0, -10.0, 80.0) - 5.0, a - 90.0, 0.0)
