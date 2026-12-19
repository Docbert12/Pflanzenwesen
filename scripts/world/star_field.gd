class_name StarField
extends RefCounted
## Sternenhimmel einer Welt (Alpha 1.3, AP3): fest, aus dem Weltstartwert erzeugt – dieselbe Welt hat
## immer dieselben Sterne. Kein Speicherzustand (Startwert und Sternzahl stehen im Spielstand).
##
## Aufbau: 12 Sternbilder entlang der Sonnenbahn (je 30° eines; die Sonne wandert im Jahr durch alle),
## ein Sternbild am Himmelspol mit dem Polstern (steht immer im Norden, Höhe = Breite), dazu
## Hintergrundsterne. Die Namen sind Spielerwissen – die Wesen kennen keine Namen.
## Koordinaten: Rektaszension ra (0…2π, wie der Jahresanteil der Sonne) und Deklination dec.

const ZODIAC_NAMES := ["Der Keimling", "Das Blatt", "Die Ranke", "Die Knospe", "Die Blüte", "Die Frucht",
	"Die Saat", "Der Tropfen", "Die Quelle", "Der Pilz", "Die Wurzel", "Der Stein"]
const POLE_NAME := "Der Wipfel"
const POLE_STAR_NAME := "Wipfelstern"

var world_seed: int = 0
var stars: Array = []            # {"ra", "dec", "mag" 0…1 (1 = hellster), "c" Sternbild-Index oder −1}
var constellations: Array = []   # {"name", "ra", "dec", "stars": [Indizes], "lines": [[i, j], …], "zodiac": bool}
var pole_star: int = -1


func generate(p_world_seed: int, axial_tilt_deg: float, background_count: int) -> void:
	world_seed = p_world_seed
	stars.clear()
	constellations.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = p_world_seed * 7919 + 130301
	var tilt := deg_to_rad(axial_tilt_deg)
	# 12 Sternbilder der Sonnenbahn: Mitte bei λ = (k + ½) · 30°, Deklination wie die Sonne dort ± 4°
	for k in ZODIAC_NAMES.size():
		var lam := (float(k) + 0.5) * TAU / float(ZODIAC_NAMES.size())
		var c_dec := tilt * sin(lam) + deg_to_rad(rng.randf_range(-4.0, 4.0))
		_add_constellation(rng, ZODIAC_NAMES[k], lam, c_dec, rng.randi_range(4, 7), 8.0, true)
	# Sternbild am Himmelspol; sein erster Stern ist der Polstern (höchstens 1,5° vom Pol)
	var first := stars.size()
	_add_constellation(rng, POLE_NAME, rng.randf() * TAU, deg_to_rad(80.0), 6, 7.0, false)
	pole_star = first
	stars[first]["dec"] = deg_to_rad(90.0 - rng.randf_range(0.3, 1.5))
	stars[first]["mag"] = 1.0
	# Hintergrundsterne gleichmäßig auf der Kugel, überwiegend schwach
	for i in background_count:
		var ra := rng.randf() * TAU
		var dec := asin(rng.randf_range(-1.0, 1.0))
		var m := rng.randf()
		stars.append({"ra": ra, "dec": dec, "mag": 0.05 + 0.5 * m * m * m, "c": -1})


func _add_constellation(rng: RandomNumberGenerator, cname: String, c_ra: float, c_dec: float, count: int, radius_deg: float, zodiac: bool) -> void:
	var ci := constellations.size()
	var idx: Array = []
	for i in count:
		var ang := rng.randf() * TAU
		var r := deg_to_rad(radius_deg) * sqrt(rng.randf_range(0.08, 1.0))
		var dec := clampf(c_dec + r * sin(ang), deg_to_rad(-88.0), deg_to_rad(88.0))
		var ra := fposmod(c_ra + r * cos(ang) / maxf(cos(dec), 0.15), TAU)
		idx.append(stars.size())
		stars.append({"ra": ra, "dec": dec, "mag": rng.randf_range(0.6, 1.0), "c": ci})
	# Linien: Kette durch die Sterne in der Reihenfolge ihres Winkels um die Mitte, damit sich nichts kreuzt
	var order: Array = idx.duplicate()
	order.sort_custom(func(a, b): return _angle_around(stars[a], c_ra, c_dec) < _angle_around(stars[b], c_ra, c_dec))
	var lines: Array = []
	for i in order.size() - 1:
		lines.append([order[i], order[i + 1]])
	constellations.append({"name": cname, "ra": c_ra, "dec": c_dec, "stars": idx, "lines": lines, "zodiac": zodiac})


static func _angle_around(s: Dictionary, c_ra: float, c_dec: float) -> float:
	var dra := wrapf(float(s["ra"]) - c_ra, -PI, PI) * cos(c_dec)
	return atan2(float(s["dec"]) - c_dec, dra)


## Sternbilder, deren Mitte mindestens `min_elev_deg` über dem Horizont steht – nur bei Nacht
## (night_factor > 0), absteigend nach Höhe. Einträge {"name", "elevation_deg", "azimuth_deg", "index"}.
func visible_constellations(sky: SkyModel, year_fraction: float, time_of_day: float, min_elev_deg: float = 10.0) -> Array:
	var out: Array = []
	if constellations.is_empty() or sky.night_factor(year_fraction, time_of_day) <= 0.0:
		return out
	for i in constellations.size():
		var c: Dictionary = constellations[i]
		var v := sky.star_vector(year_fraction, time_of_day, float(c["ra"]), float(c["dec"]))
		var el := sky.star_elevation_deg(year_fraction, time_of_day, float(c["ra"]), float(c["dec"]))
		if el >= min_elev_deg:
			out.append({"name": c["name"], "elevation_deg": el, "azimuth_deg": rad_to_deg(atan2(v.x, v.z)), "index": i})
	out.sort_custom(func(a, b): return a["elevation_deg"] > b["elevation_deg"] if a["elevation_deg"] != b["elevation_deg"] else a["index"] < b["index"])
	return out


## Prüfsumme des Sternenhimmels (für Vergleiche: gleiche Welt → gleiche Sterne).
func fingerprint() -> String:
	var parts: PackedStringArray = []
	for s in stars:
		parts.append("%.9f,%.9f,%.6f,%d" % [s["ra"], s["dec"], s["mag"], s["c"]])
	for c in constellations:
		parts.append("%s:%s:%s" % [c["name"], str(c["stars"]), str(c["lines"])])
	return "\n".join(parts).sha256_text().substr(0, 16)
