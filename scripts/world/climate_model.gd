class_name ClimateModel
extends RefCounted
## Temperaturmodell (Alpha 1.3, AP4; docs/climate.md Abschnitt 6): Lufttemperatur aus Jahresgang, Tagesgang,
## Breite, Höhe und Gewässernähe, dazu Wasser- und Bodentemperatur. Geschlossene Formeln ohne Zustand –
## dieselbe Zeit und derselbe Ort ergeben immer dieselbe Temperatur (auch nach dem Laden, auch fern der Kamera).
## Spielwerte, kein Wettermodell: alle Zahlen stehen in data/config/climate.json → temperature.
##
##   Jahresmittel      = mean_equator_c − mean_gradient_c_per_deg · |Breite|
##   Jahresgang        = Jahresamplitude · sin(2π · (Jahresanteil − year_lag)) · Vorzeichen der Breite
##   Jahresamplitude   = year_amplitude_c_at_50 · sin|Breite| / sin 50° · Achsneigung / 23,44°
##   Tagesgang         = day_amplitude_c · (day_min_factor + (1 − day_min_factor) · Mittagslicht) · (1 − cloud_damping · Bewölkung)
##                       · cos(2π · (Tageszeit − 0,5 − day_lag))
##   Höhe              − lapse_c_per_m · Höhe über dem Wasserspiegel
##   Gewässernähe      zieht die Luft um water_damping · Nähe (0…1) zur Wassertemperatur

const DEFAULTS := {"mean_equator_c": 28.0, "mean_gradient_c_per_deg": 0.36, "year_amplitude_c_at_50": 10.0, "year_lag": 0.06,
	"day_amplitude_c": 5.0, "day_lag": 0.125, "day_min_factor": 0.4, "cloud_damping": 0.6, "lapse_c_per_m": 0.03,
	"water_radius_m": 8.0, "water_damping": 0.4, "water_year_factor": 0.5, "water_year_lag": 0.08,
	"ground_year_factor": 0.8, "ground_year_lag": 0.03, "ground_day_factor": 0.3, "ground_day_lag": 0.1, "legacy_c": 20.0}

var p: Dictionary = DEFAULTS.duplicate()


static func check(d: Dictionary) -> Array:
	var errs: Array = []
	for k in d:
		if str(k).begins_with("_"):
			continue
		if not DEFAULTS.has(k):
			errs.append("Temperatur: unbekannter Wert '%s'." % str(k))
		elif typeof(d[k]) != TYPE_FLOAT and typeof(d[k]) != TYPE_INT:
			errs.append("Temperatur: '%s' muss eine Zahl sein." % str(k))
	for k in ["year_amplitude_c_at_50", "day_amplitude_c", "lapse_c_per_m", "water_radius_m"]:
		if d.has(k) and (typeof(d[k]) == TYPE_FLOAT or typeof(d[k]) == TYPE_INT) and float(d[k]) < 0.0:
			errs.append("Temperatur: '%s' darf nicht negativ sein." % k)
	for k in ["day_min_factor", "cloud_damping", "water_damping", "water_year_factor", "ground_year_factor", "ground_day_factor"]:
		if d.has(k) and (typeof(d[k]) == TYPE_FLOAT or typeof(d[k]) == TYPE_INT) and (float(d[k]) < 0.0 or float(d[k]) > 1.0):
			errs.append("Temperatur: '%s' außerhalb 0…1." % k)
	return errs


func setup(d: Dictionary) -> Array:
	var errs := check(d)
	if not errs.is_empty():
		return errs
	p = DEFAULTS.duplicate()
	for k in d:
		if not str(k).begins_with("_"):
			p[k] = float(d[k])
	return errs


func to_dict() -> Dictionary:
	return p.duplicate()


func mean_c(sky: SkyModel) -> float:
	return float(p["mean_equator_c"]) - float(p["mean_gradient_c_per_deg"]) * absf(sky.latitude_deg)


func year_amplitude_c(sky: SkyModel) -> float:
	return float(p["year_amplitude_c_at_50"]) * sin(deg_to_rad(absf(sky.latitude_deg))) / sin(deg_to_rad(50.0)) * sky.axial_tilt_deg / 23.44


static func _hemisphere(sky: SkyModel) -> float:
	return -1.0 if sky.latitude_deg < 0.0 else 1.0


## Tagesmittel der Luft (ohne Tagesgang) auf Höhe des Wasserspiegels.
func day_mean_c(sky: SkyModel, yf: float) -> float:
	return mean_c(sky) + year_amplitude_c(sky) * _hemisphere(sky) * sin(TAU * (yf - float(p["year_lag"])))


## Halbe Tagesschwankung dieses Tages (kleiner an lichtarmen Tagen und unter Wolken).
func day_swing_c(sky: SkyModel, yf: float, cloud: float = 0.0) -> float:
	var f := float(p["day_min_factor"]) + (1.0 - float(p["day_min_factor"])) * sky.light(yf, 0.5)
	return float(p["day_amplitude_c"]) * f * (1.0 - float(p["cloud_damping"]) * clampf(cloud, 0.0, 1.0))


## Lufttemperatur auf Höhe des Wasserspiegels, fern von Gewässern.
func air_base_c(sky: SkyModel, yf: float, tod: float, cloud: float = 0.0) -> float:
	return day_mean_c(sky, yf) + day_swing_c(sky, yf, cloud) * cos(TAU * (tod - 0.5 - float(p["day_lag"])))


## Wassertemperatur der Gewässer: halber Jahresgang, verspätet, ohne Tagesgang.
func water_c(sky: SkyModel, yf: float) -> float:
	return mean_c(sky) + year_amplitude_c(sky) * float(p["water_year_factor"]) * _hemisphere(sky) * sin(TAU * (yf - float(p["year_lag"]) - float(p["water_year_lag"])))


## Bodentemperatur an der Oberfläche: gedämpft und verspätet gegenüber der Luft.
func ground_base_c(sky: SkyModel, yf: float, tod: float, cloud: float = 0.0) -> float:
	return mean_c(sky) + year_amplitude_c(sky) * float(p["ground_year_factor"]) * _hemisphere(sky) * sin(TAU * (yf - float(p["year_lag"]) - float(p["ground_year_lag"]))) \
		+ day_swing_c(sky, yf, cloud) * float(p["ground_day_factor"]) * cos(TAU * (tod - 0.5 - float(p["day_lag"]) - float(p["ground_day_lag"])))


## Örtliche Korrektur: Höhe über dem Wasserspiegel [m] und Gewässernähe (0…1).
func local_c(base_c: float, water_temp_c: float, height_m: float, water_near: float) -> float:
	var t := base_c - float(p["lapse_c_per_m"]) * height_m
	return t + float(p["water_damping"]) * clampf(water_near, 0.0, 1.0) * (water_temp_c - t)
