class_name DayNightSystem
extends RefCounted
## Tag-Nacht-Zyklus auf Basis der Simulationszeit (nicht der Bildrate, nicht der Kamera).
## Tageszeit t ∈ [0,1): 0 = Mitternacht, 0,25 = Sonnenaufgang, 0,5 = Mittag, 0,75 = Sonnenuntergang.
## Licht = max(0, sin(2π(t − 0,25))) – nachts 0. Spielwert, kein astronomisches Modell.
##
## Alpha 1.3 (docs/plan_alpha_1_3.md E1, E2, E4): einzige Stelle für Tageszeit, Datum und Licht.
## Jede Welt hat ein Klimaprofil (data/config/climate.json): „gleichmaessig“ = Stand bis Alpha 1.2
## (jeder Tag gleich, Anzeige „Tag N“), „jahreslauf“ = Kalender mit Jahreszeiten. Das Profil kommt aus
## der Kartenvorlage (neues Spiel) oder aus dem Spielstand (Modul „time.sky“).

const LEGACY_PROFILE := "gleichmaessig"
## Gilt, wenn data/config/climate.json fehlt (Tests ohne Definitionen): nur das bisherige Verhalten.
const BUILTIN_PROFILES := {"gleichmaessig": {"title": "Gleichmäßig", "seasons": false}}

var day_length_s: float = 600.0
var start_time_of_day: float = 0.3
var calendar := GameCalendar.new()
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
	return errs


## Zustand dieser Welt für den Spielstand (Abschnitt des Moduls „time.sky“).
func to_section() -> Dictionary:
	return {"climate_profile": profile, "calendar": calendar.to_dict()}


func from_section(d: Dictionary) -> Array:
	var cal = d.get("calendar", {})
	return apply_profile(str(d.get("climate_profile", LEGACY_PROFILE)), {"calendar": cal})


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


func light(sim_time: float) -> float:
	return maxf(0.0, sin(TAU * (time_of_day(sim_time) - 0.25)))


func phase_name(sim_time: float) -> String:
	var t := time_of_day(sim_time)
	if t < 0.22 or t >= 0.80:
		return "Nacht"
	if t < 0.32:
		return "Morgen"
	if t < 0.68:
		return "Tag"
	return "Abend"


func clock_text(sim_time: float) -> String:
	var minutes := int(time_of_day(sim_time) * 1440.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## Richtung des Sonnenlichts (für die Darstellung).
func sun_rotation_deg(sim_time: float) -> Vector3:
	var a := (time_of_day(sim_time) - 0.25) * 360.0
	return Vector3(-clampf(sin(deg_to_rad(a)) * 75.0, -10.0, 80.0) - 5.0, a - 90.0, 0.0)
