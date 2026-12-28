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

const MOON_PHASE_NAMES := ["Neumond", "zunehmende Sichel", "zunehmender Halbmond", "zunehmender Mond", "Vollmond", "abnehmender Mond", "abnehmender Halbmond", "abnehmende Sichel"]

var latitude_deg: float = 50.0
var axial_tilt_deg: float = 23.44
var full_light_elevation_deg: float = 40.0
var moon_period_days: float = 8.0      # Umlauf von Neumond zu Neumond in Spieltagen
var moon_light_max: float = 0.12       # Licht des Vollmonds im Zenit, relativ zum vollen Sonnenlicht (Wahrnehmung, Darstellung)
var star_background_count: int = 320   # Hintergrundsterne des Sternenhimmels (StarField)
var star_seed: int = 0                 # Alpha 1.17: gemeinsamer Sternenhimmel aller Inseln einer Welt (0 = Startwert der Karte, wie bisher)
var star_dusk_start_deg: float = 4.0   # Sterne erscheinen, wenn die Sonne tiefer als so viel Grad unter dem Horizont steht …
var star_dusk_end_deg: float = 12.0    # … und sind ab hier voll sichtbar


## Prüft Himmelswerte (Kartenvorlage, Spielstand). Leere Liste = in Ordnung.
static func check(d: Dictionary) -> Array:
	var errs: Array = []
	if d.has("latitude_deg") and absf(float(d["latitude_deg"])) > 90.0:
		errs.append("Himmel: latitude_deg außerhalb −90…90.")
	if d.has("axial_tilt_deg") and (float(d["axial_tilt_deg"]) < 0.0 or float(d["axial_tilt_deg"]) > 90.0):
		errs.append("Himmel: axial_tilt_deg außerhalb 0…90.")
	if d.has("full_light_elevation_deg") and (float(d["full_light_elevation_deg"]) <= 0.0 or float(d["full_light_elevation_deg"]) > 90.0):
		errs.append("Himmel: full_light_elevation_deg muss über 0 und höchstens 90 sein.")
	if d.has("moon_period_days") and float(d["moon_period_days"]) <= 0.0:
		errs.append("Himmel: moon_period_days muss positiv sein.")
	if d.has("moon_light_max") and (float(d["moon_light_max"]) < 0.0 or float(d["moon_light_max"]) > 1.0):
		errs.append("Himmel: moon_light_max außerhalb 0…1.")
	if d.has("star_background_count") and (int(d["star_background_count"]) < 0 or int(d["star_background_count"]) > 5000):
		errs.append("Himmel: star_background_count außerhalb 0…5000.")
	return errs


func setup(d: Dictionary) -> Array:
	var errs := check(d)
	if not errs.is_empty():
		return errs
	latitude_deg = float(d.get("latitude_deg", latitude_deg))
	axial_tilt_deg = float(d.get("axial_tilt_deg", 23.44))
	full_light_elevation_deg = float(d.get("full_light_elevation_deg", 40.0))
	moon_period_days = float(d.get("moon_period_days", 8.0))
	moon_light_max = float(d.get("moon_light_max", 0.12))
	star_background_count = int(d.get("star_background_count", 320))
	star_seed = int(d.get("star_seed", 0))
	return errs


func to_dict() -> Dictionary:
	var d := _values()
	if star_seed > 0:
		d["star_seed"] = star_seed          # nur bei Inseln einer Welt; alle anderen Spielstände bleiben unverändert
	return d


func _values() -> Dictionary:
	return {"latitude_deg": latitude_deg, "axial_tilt_deg": axial_tilt_deg, "full_light_elevation_deg": full_light_elevation_deg,
		"moon_period_days": moon_period_days, "moon_light_max": moon_light_max, "star_background_count": star_background_count}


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


# ── Himmelskugel: Mond und Sterne (AP3) ───────────
# Rektaszension ra und Deklination dec in Bogenmaß. Die Sonne steht bei ra = 2π · Jahresanteil; ein Gestirn
# mit ra hat den Stundenwinkel  H = 2π · (Tageszeit − 0,5) + 2π · Jahresanteil − ra.
# Ein Stern mit ra = Sonne + π steht um Mitternacht am höchsten und ein halbes Jahr später am Taghimmel.

## Richtung ZU einem Punkt der Himmelskugel (Deklination, Stundenwinkel) in Weltkoordinaten.
func sphere_vector(dec: float, hour_angle: float) -> Vector3:
	var phi := deg_to_rad(latitude_deg)
	return Vector3(cos(dec) * sin(hour_angle), sin(phi) * sin(dec) + cos(phi) * cos(dec) * cos(hour_angle), cos(dec) * cos(hour_angle) * sin(phi) - sin(dec) * cos(phi))


## Sinus der Höhe eines Punkts der Himmelskugel – in doppelter Genauigkeit (Vector3 rechnet einfach genau).
func sphere_sin_elevation(dec: float, hour_angle: float) -> float:
	var phi := deg_to_rad(latitude_deg)
	return sin(phi) * sin(dec) + cos(phi) * cos(dec) * cos(hour_angle)


func hour_angle_of(year_fraction: float, time_of_day: float, ra: float) -> float:
	return TAU * (time_of_day - 0.5) + TAU * year_fraction - ra


func star_elevation_deg(year_fraction: float, time_of_day: float, ra: float, dec: float) -> float:
	return rad_to_deg(asin(clampf(sphere_sin_elevation(dec, hour_angle_of(year_fraction, time_of_day, ra)), -1.0, 1.0)))


func star_vector(year_fraction: float, time_of_day: float, ra: float, dec: float) -> Vector3:
	return sphere_vector(dec, hour_angle_of(year_fraction, time_of_day, ra))


## Sichtbarkeit der Sterne 0…1 aus der Sonnenhöhe (Dämmerung): 0 = Tag, 1 = dunkle Nacht.
func night_factor(year_fraction: float, time_of_day: float) -> float:
	var below := -elevation_deg(year_fraction, time_of_day)
	return clampf((below - star_dusk_start_deg) / maxf(star_dusk_end_deg - star_dusk_start_deg, 1e-6), 0.0, 1.0)


## Mondphase 0…1 aus den Tagen seit dem Frühlingsanfang des Jahres 1: 0 = Neumond, 0,5 = Vollmond.
func moon_phase(days_since_epoch: float) -> float:
	return fposmod(days_since_epoch / moon_period_days, 1.0)


## Beleuchteter Anteil der Mondscheibe 0…1.
func moon_illumination(phase: float) -> float:
	return 0.5 * (1.0 - cos(TAU * phase))


## Index 0…7 in MOON_PHASE_NAMES (Achtel des Umlaufs, um den Namen zentriert).
func moon_phase_index(phase: float) -> int:
	return int(floor(phase * 8.0 + 0.5)) % 8


func moon_phase_name(phase: float) -> String:
	return MOON_PHASE_NAMES[moon_phase_index(phase)]


## Der Mond läuft der Sonne auf der Sonnenbahn um den Phasenwinkel voraus: ra = 2π · (Jahresanteil + Phase),
## Deklination wie die Sonne an dieser Stelle der Bahn. Vollmond steht der Sonne gegenüber.
func moon_vector(year_fraction: float, time_of_day: float, phase: float) -> Vector3:
	return sphere_vector(declination_rad(year_fraction + phase), TAU * (time_of_day - 0.5 - phase))


func moon_sin_elevation(year_fraction: float, time_of_day: float, phase: float) -> float:
	return sphere_sin_elevation(declination_rad(year_fraction + phase), TAU * (time_of_day - 0.5 - phase))


func moon_elevation_deg(year_fraction: float, time_of_day: float, phase: float) -> float:
	return rad_to_deg(asin(clampf(moon_sin_elevation(year_fraction, time_of_day, phase), -1.0, 1.0)))


## Mondlicht 0…moon_light_max: beleuchteter Anteil × Sinus der Mondhöhe.
func moon_light(year_fraction: float, time_of_day: float, phase: float) -> float:
	return moon_light_max * moon_illumination(phase) * maxf(0.0, moon_sin_elevation(year_fraction, time_of_day, phase))
