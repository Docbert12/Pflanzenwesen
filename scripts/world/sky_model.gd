class_name SkyModel
extends RefCounted
## Himmelsmodell (Alpha 1.3, docs/plan_alpha_1_3.md E3): Sonnenstand aus geografischer Breite, Datum
## (Jahresanteil des Kalenders) und Tageszeit. Reine Funktionen ohne Zustand.
##
## Modell (dokumentiert in docs/climate.md):
##   Deklination      δ = Achsneigung · sin(2π · Jahresanteil)         (0 = Frühlingsanfang)
##   Stundenwinkel    H = 2π · (Tageszeit − 0,5)                       (0 = Mittag)
##   Sonnenhöhe       sin h = sin φ · sin δ + cos φ · cos δ · cos H    (φ = Breite)
##   Licht            = sin h / sin(Sättigungshöhe), begrenzt auf 0…1
## Vereinfachungen: Kreisbahn (keine Zeitgleichung), keine Lichtbrechung, keine Dämmerung, Sonne als Punkt.
## Himmelsrichtungen der Welt: Süden = +Z, Norden = −Z, Osten = −X, Westen = +X (so ging die Sonne
## schon bis Alpha 1.2 auf und unter). Azimut ψ: 0° = Süden, −90° = Osten, +90° = Westen.

var latitude_deg: float = 50.0
var axial_tilt_deg: float = 23.44
var full_light_elevation_deg: float = 40.0


## Prüft Himmelswerte (Kartenvorlage, Spielstand). Leere Liste = in Ordnung.
static func check(d: Dictionary) -> Array:
	var errs: Array = []
	if d.has("latitude_deg") and absf(float(d["latitude_deg"])) > 90.0:
		errs.append("Himmel: latitude_deg außerhalb −90…90.")
	if d.has("axial_tilt_deg") and (float(d["axial_tilt_deg"]) < 0.0 or float(d["axial_tilt_deg"]) > 90.0):
		errs.append("Himmel: axial_tilt_deg außerhalb 0…90.")
	if d.has("full_light_elevation_deg") and (float(d["full_light_elevation_deg"]) <= 0.0 or float(d["full_light_elevation_deg"]) > 90.0):
		errs.append("Himmel: full_light_elevation_deg muss über 0 und höchstens 90 sein.")
	return errs


func setup(d: Dictionary) -> Array:
	var errs := check(d)
	if not errs.is_empty():
		return errs
	latitude_deg = float(d.get("latitude_deg", latitude_deg))
	axial_tilt_deg = float(d.get("axial_tilt_deg", 23.44))
	full_light_elevation_deg = float(d.get("full_light_elevation_deg", 40.0))
	return errs


func to_dict() -> Dictionary:
	return {"latitude_deg": latitude_deg, "axial_tilt_deg": axial_tilt_deg, "full_light_elevation_deg": full_light_elevation_deg}


func declination_rad(year_fraction: float) -> float:
	return deg_to_rad(axial_tilt_deg) * sin(TAU * year_fraction)


## Sinus der Sonnenhöhe (negativ = Sonne unter dem Horizont).
func sin_elevation(year_fraction: float, time_of_day: float) -> float:
	var phi := deg_to_rad(latitude_deg)
	var d := declination_rad(year_fraction)
	return sin(phi) * sin(d) + cos(phi) * cos(d) * cos(TAU * (time_of_day - 0.5))


func elevation_deg(year_fraction: float, time_of_day: float) -> float:
	return rad_to_deg(asin(clampf(sin_elevation(year_fraction, time_of_day), -1.0, 1.0)))


## Azimut in Grad: 0 = Süden, −90 = Osten, +90 = Westen, ±180 = Norden.
func azimuth_deg(year_fraction: float, time_of_day: float) -> float:
	var phi := deg_to_rad(latitude_deg)
	var d := declination_rad(year_fraction)
	var h := TAU * (time_of_day - 0.5)
	var south := cos(d) * cos(h) * sin(phi) - sin(d) * cos(phi)
	var west := cos(d) * sin(h)
	return rad_to_deg(atan2(west, south))


## Richtung ZUR Sonne als Einheitsvektor in Weltkoordinaten (Süden +Z, Westen +X, oben +Y).
func sun_vector(year_fraction: float, time_of_day: float) -> Vector3:
	var phi := deg_to_rad(latitude_deg)
	var d := declination_rad(year_fraction)
	var h := TAU * (time_of_day - 0.5)
	return Vector3(cos(d) * sin(h), sin(phi) * sin(d) + cos(phi) * cos(d) * cos(h), cos(d) * cos(h) * sin(phi) - sin(d) * cos(phi))


## Anteil des Tages mit der Sonne über dem Horizont (0 = Polarnacht, 1 = Polartag).
func day_fraction(year_fraction: float) -> float:
	var x := -tan(deg_to_rad(latitude_deg)) * tan(declination_rad(year_fraction))
	if x >= 1.0:
		return 0.0
	if x <= -1.0:
		return 1.0
	return acos(x) / PI


## Tageslicht in Stunden eines 24-Stunden-Tages (zur Anzeige und für Prüfungen).
func day_length_h(year_fraction: float) -> float:
	return day_fraction(year_fraction) * 24.0


## Tageszeit (0…1) des Sonnenaufgangs bzw. -untergangs; Polarnacht: beide 0,5; Polartag: 0 und 1.
func sunrise_tod(year_fraction: float) -> float:
	return 0.5 - day_fraction(year_fraction) * 0.5


func sunset_tod(year_fraction: float) -> float:
	return 0.5 + day_fraction(year_fraction) * 0.5


## Einstrahlung 0…1 auf eine waagerechte Fläche (1 = Sonne im Zenit).
func insolation(year_fraction: float, time_of_day: float) -> float:
	return maxf(0.0, sin_elevation(year_fraction, time_of_day))


## Licht 0…1 für Photosynthese und Darstellung: gesättigt ab der Sättigungshöhe.
func light(year_fraction: float, time_of_day: float) -> float:
	return clampf(sin_elevation(year_fraction, time_of_day) / sin(deg_to_rad(full_light_elevation_deg)), 0.0, 1.0)


## Lichtsumme eines Tages (Integral des Lichts über die Tageszeit, in Tagesanteilen); der Tag bis Alpha 1.2 hat 1/π.
func daily_light(year_fraction: float, steps: int = 1440) -> float:
	var sum := 0.0
	for i in steps:
		sum += light(year_fraction, (float(i) + 0.5) / float(steps))
	return sum / float(steps)
