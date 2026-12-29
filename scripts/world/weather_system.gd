class_name WeatherSystem
extends RefCounted
## Wetter einer Karte (Alpha 1.3, AP5; docs/climate.md Abschnitt 7): Wetterlagen wechseln zufällig, aber
## reproduzierbar – der Zufall kommt nur aus dem übergebenen Strom des Moduls (ctx.rng_streams), gezogen wird
## nur beim Wechsel der Wetterlage und je Blitz. Bewölkung, Regen und Wind nähern sich den Werten der
## Wetterlage stetig an. Ein Zustand je Karte (keine örtlichen Unterschiede).
## Einheiten: Regen in mm je Spielstunde (ein Spieltag = 24 Spielstunden), Wind in m/s,
## Windrichtung = Richtung, AUS der der Wind weht, als Azimut wie die Sonne (0° Süden, −90° Osten, +90° Westen).

const KINDS := ["klar", "heiter", "bewoelkt", "regen", "gewitter"]
const TITLES := {"klar": "klar", "heiter": "heiter", "bewoelkt": "bewölkt", "regen": "Regen", "gewitter": "Gewitter"}
const DEFAULTS := {
	"spell_min_s": 150.0, "spell_max_s": 600.0, "relax_s": 40.0,
	"kinds": {"klar": {"cloud": 0.05, "rain_mm_h": 0.0, "wind_m_s": 2.0}, "heiter": {"cloud": 0.3, "rain_mm_h": 0.0, "wind_m_s": 3.0},
		"bewoelkt": {"cloud": 0.8, "rain_mm_h": 0.0, "wind_m_s": 4.0}, "regen": {"cloud": 0.95, "rain_mm_h": 4.0, "wind_m_s": 6.0},
		"gewitter": {"cloud": 1.0, "rain_mm_h": 15.0, "wind_m_s": 11.0}},
	# Gewichte je Jahreszeit (Reihenfolge wie KINDS); bei mehr oder weniger als vier Jahreszeiten zyklisch.
	"season_weights": [[3.0, 4.0, 3.0, 3.0, 0.5], [4.0, 4.0, 2.0, 1.5, 1.5], [2.0, 3.0, 4.0, 4.0, 0.5], [2.0, 3.0, 4.0, 3.0, 0.0]],
	"storm_min_c": 12.0, "storm_spell_factor": 0.4, "flash_min_s": 8.0, "flash_max_s": 30.0,
	"snow_below_c": 0.5, "cloud_light_loss": 0.5, "rain_cooling_c": 1.5, "rain_cooling_full_mm_h": 5.0, "start_kind": "heiter"}

var p: Dictionary = DEFAULTS.duplicate(true)
# Zustand (Spielstand)
var kind: String = "heiter"
var until_t: float = -1.0          # Simulationszeit, zu der die Wetterlage wechselt (−1 = noch nicht begonnen)
var cloud: float = 0.3             # Bewölkung 0…1
var rain_mm_h: float = 0.0         # Niederschlag in mm je Spielstunde
var wind_m_s: float = 3.0
var wind_dir_deg: float = 90.0     # woher der Wind weht
var wind_target_deg: float = 90.0
var snowing: bool = false          # Niederschlag fällt als Schnee
var next_flash_t: float = -1.0
var flashes: int = 0
var spells: int = 0
var totals := {"rain_mm": 0.0, "snow_mm": 0.0}   # gefallene Niederschlagshöhe im Kartenmittel
# nicht im Spielstand: Ereignisse dieses Takts für das Modul
var events: Array = []


static func check(d: Dictionary) -> Array:
	var errs: Array = []
	for k in d:
		if str(k).begins_with("_"):
			continue
		if not DEFAULTS.has(k):
			errs.append("Wetter: unbekannter Wert '%s'." % str(k))
	if d.has("spell_min_s") and d.has("spell_max_s") and float(d["spell_max_s"]) < float(d["spell_min_s"]):
		errs.append("Wetter: spell_max_s kleiner als spell_min_s.")
	for k in ["spell_min_s", "relax_s", "flash_min_s"]:
		if d.has(k) and float(d[k]) <= 0.0:
			errs.append("Wetter: '%s' muss positiv sein." % k)
	if d.has("cloud_light_loss") and (float(d["cloud_light_loss"]) < 0.0 or float(d["cloud_light_loss"]) > 1.0):
		errs.append("Wetter: cloud_light_loss außerhalb 0…1.")
	if d.has("start_kind") and not str(d["start_kind"]) in KINDS:
		errs.append("Wetter: start_kind '%s' unbekannt." % str(d["start_kind"]))
	if d.has("kinds"):
		if typeof(d["kinds"]) != TYPE_DICTIONARY:
			errs.append("Wetter: kinds muss ein Objekt sein.")
		else:
			for k in KINDS:
				if not (d["kinds"] as Dictionary).has(k):
					errs.append("Wetter: Wetterlage '%s' fehlt in kinds." % k)
	if d.has("season_weights"):
		var sw = d["season_weights"]
		if typeof(sw) != TYPE_ARRAY or sw.is_empty():
			errs.append("Wetter: season_weights muss eine nicht leere Liste sein.")
		else:
			for row in sw:
				if typeof(row) != TYPE_ARRAY or row.size() != KINDS.size():
					errs.append("Wetter: jede Zeile von season_weights braucht %d Gewichte." % KINDS.size())
					break
	return errs


func setup(d: Dictionary) -> Array:
	var errs := check(d)
	if not errs.is_empty():
		return errs
	p = DEFAULTS.duplicate(true)
	for k in d:
		if not str(k).begins_with("_"):
			p[k] = d[k].duplicate(true) if typeof(d[k]) in [TYPE_DICTIONARY, TYPE_ARRAY] else d[k]
	return errs


## Ausgangszustand einer neuen Welt (ohne Zufall).
func reset() -> void:
	kind = str(p["start_kind"])
	until_t = -1.0
	var k: Dictionary = p["kinds"][kind]
	cloud = float(k["cloud"])
	rain_mm_h = float(k["rain_mm_h"])
	wind_m_s = float(k["wind_m_s"])
	wind_dir_deg = 90.0
	wind_target_deg = 90.0
	snowing = false
	next_flash_t = -1.0
	flashes = 0
	spells = 0
	totals = {"rain_mm": 0.0, "snow_mm": 0.0}
	events.clear()


func title() -> String:
	if snowing and rain_mm_h > 0.05:
		return "Schnee"
	return str(TITLES.get(kind, kind))


## Anteil des Sonnenlichts, der durch die Wolken kommt (1 = klarer Himmel).
func light_factor() -> float:
	return 1.0 - float(p["cloud_light_loss"]) * clampf(cloud, 0.0, 1.0)


## Abkühlung der Luft durch Regen [K].
func rain_cooling_c() -> float:
	return float(p["rain_cooling_c"]) * clampf(rain_mm_h / maxf(float(p["rain_cooling_full_mm_h"]), 1e-6), 0.0, 1.0)


## Ein Simulationsschritt. now = Zeit am Ende des Schritts, hour_s = Sekunden je Spielstunde,
## season = Index der Jahreszeit, air_c = Lufttemperatur (Grundwert), size_m = Kartengröße für Blitzorte.
func tick(rng: RandomNumberGenerator, now: float, dt: float, hour_s: float, season: int, air_c: float, size_m: Vector3) -> void:
	events.clear()
	if until_t < 0.0:
		# erste Wetterlage: Dauer ab dem Beginn dieses Schritts (unabhängig von der Schrittweite)
		until_t = (now - dt) + rng.randf_range(float(p["spell_min_s"]), float(p["spell_max_s"]))
		wind_target_deg = rng.randf_range(-180.0, 180.0)
	var guard := 0
	while now >= until_t and guard < 16:
		guard += 1
		_next_spell(rng, season, air_c)
	var tgt: Dictionary = p["kinds"][kind]
	var a := 1.0 - exp(-dt / float(p["relax_s"]))
	cloud = clampf(cloud + (float(tgt["cloud"]) - cloud) * a, 0.0, 1.0)
	rain_mm_h = maxf(0.0, rain_mm_h + (float(tgt["rain_mm_h"]) - rain_mm_h) * a)
	wind_m_s = maxf(0.0, wind_m_s + (float(tgt["wind_m_s"]) - wind_m_s) * a)
	wind_dir_deg = wrapf(wind_dir_deg + wrapf(wind_target_deg - wind_dir_deg, -180.0, 180.0) * a, -180.0, 180.0)
	snowing = air_c < float(p["snow_below_c"])
	var fallen := rain_mm_h * dt / hour_s
	totals["snow_mm" if snowing else "rain_mm"] += fallen
	if kind == "gewitter":
		if next_flash_t < 0.0:
			next_flash_t = now + rng.randf_range(float(p["flash_min_s"]), float(p["flash_max_s"]))
		while now >= next_flash_t:
			flashes += 1
			events.append({"type": "lightning", "t": next_flash_t, "pos": Vector3(rng.randf() * size_m.x, 0.0, rng.randf() * size_m.z)})
			next_flash_t += rng.randf_range(float(p["flash_min_s"]), float(p["flash_max_s"]))
	else:
		next_flash_t = -1.0


func _next_spell(rng: RandomNumberGenerator, season: int, air_c: float) -> void:
	var sw: Array = p["season_weights"]
	var w: Array = (sw[season % sw.size()] as Array).duplicate()
	if air_c < float(p["storm_min_c"]):
		w[KINDS.find("gewitter")] = 0.0      # Gewitter brauchen Wärme
	var total := 0.0
	for v in w:
		total += float(v)
	var r := rng.randf() * total
	var pick := 0
	for i in w.size():
		r -= float(w[i])
		if r < 0.0:
			pick = i
			break
	var prev := kind
	kind = KINDS[pick]
	var dur := rng.randf_range(float(p["spell_min_s"]), float(p["spell_max_s"]))
	if kind == "gewitter":
		dur *= float(p["storm_spell_factor"])
	until_t += dur
	wind_target_deg = rng.randf_range(-180.0, 180.0)
	spells += 1
	events.append({"type": "weather_changed", "t": until_t - dur, "from": prev, "to": kind})


func to_dict() -> Dictionary:
	return {"kind": kind, "until_t": until_t, "cloud": cloud, "rain_mm_h": rain_mm_h, "wind_m_s": wind_m_s, "wind_dir_deg": wind_dir_deg,
		"wind_target_deg": wind_target_deg, "snowing": snowing, "next_flash_t": next_flash_t, "flashes": flashes, "spells": spells,
		"totals": totals.duplicate(), "params": p.duplicate(true)}


func from_dict(d: Dictionary) -> Array:
	var errs: Array = []
	var pd = d.get("params", {})
	if typeof(pd) != TYPE_DICTIONARY:
		return ["Wetter: params muss ein Objekt sein."]
	errs = setup(pd)
	if not errs.is_empty():
		return errs
	if not str(d.get("kind", "")) in KINDS:
		return ["Wetter: unbekannte Wetterlage '%s'." % str(d.get("kind", ""))]
	kind = str(d["kind"])
	until_t = float(d.get("until_t", -1.0))
	cloud = clampf(float(d.get("cloud", 0.0)), 0.0, 1.0)
	rain_mm_h = maxf(0.0, float(d.get("rain_mm_h", 0.0)))
	wind_m_s = maxf(0.0, float(d.get("wind_m_s", 0.0)))
	wind_dir_deg = float(d.get("wind_dir_deg", 0.0))
	wind_target_deg = float(d.get("wind_target_deg", 0.0))
	snowing = bool(d.get("snowing", false))
	next_flash_t = float(d.get("next_flash_t", -1.0))
	flashes = int(d.get("flashes", 0))
	spells = int(d.get("spells", 0))
	var t: Dictionary = d.get("totals", {})
	totals = {"rain_mm": float(t.get("rain_mm", 0.0)), "snow_mm": float(t.get("snow_mm", 0.0))}
	return errs


## Alpha 1.17: wohin der Wind weht, in Weltachsen (x, z), Länge 1 – die EINE Umrechnung von wind_dir_deg für alle (Wolken, Samen, Feuer,
## Boote). wind_dir_deg = woher er weht, als Azimut dieses Spiels: 0° Süden (+Z), 90° Westen (+X), 180° Norden, 270° Osten.
func blows_to() -> Vector2:
	var a := deg_to_rad(wind_dir_deg)
	return -Vector2(sin(a), cos(a))


## Himmelsrichtung, aus der der Wind weht, in Worten (N, NO, O, …).
static func compass(dir_deg: float) -> String:
	var names := ["S", "SW", "W", "NW", "N", "NO", "O", "SO"]
	return names[int(floor(fposmod(dir_deg + 22.5, 360.0) / 45.0)) % 8]
