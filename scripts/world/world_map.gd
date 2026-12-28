class_name WorldMap
extends RefCounted
## Alpha 1.17 (docs/plan_alpha_1_17.md W1, W2): Weltkarte aus einem Startwert – Höhe, Meer, Klimazone je Feld, dazu die spielbaren Inseln.
## Alles folgt aus dem Startwert; gespeichert wird nur er. Kontinente sind Kulisse; gespielt wird auf Inseln. Jede Insel ist eine eigene
## Kartenvorlage (Kennung „welt<Startwert>_<Nr>“, MapTemplate.load_id erzeugt sie hier): abgeleitet von „insel“, mit eigenem Startwert,
## eigener Breite, eigenen Biomen und eigenem Wetter. Werte: data/config/world_map.json.

const CONFIG := "res://data/config/world_map.json"
const BASE_MAP := "insel"
static var _cache: Dictionary = {}          # Startwert → WorldMap
static var _cfg: Dictionary = {}

var world_seed: int = 0
var small: bool = false
var w: int = 96
var h: int = 48
var field_m: float = 250.0
var lat_max: float = 65.0
var height := PackedFloat32Array()          # −1…1, Meer < sea_level
var sea_level: float = 0.0
var islands: Array = []                     # {"nr", "id", "name", "x", "y" (Felder, Mitte), "lat", "zone", "seed", "size_m"}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
		_cfg = j if typeof(j) == TYPE_DICTIONARY else {}
	return _cfg


## small: Prüfwelt mit winzigen Inseln (64 m) – gleiche Weltkarte, nur für Tests (Kennung „weltk<Startwert>_<Nr>“).
static func of(p_seed: int, p_small: bool = false) -> WorldMap:
	var key := p_seed * 2 + (1 if p_small else 0)
	if not _cache.has(key):
		var m := WorldMap.new()
		m.small = p_small
		m.generate(p_seed)
		if _cache.size() > 6:
			_cache.clear()
		_cache[key] = m
	return _cache[key]


# ── Erzeugung ─────────────────────────────────────

func generate(p_seed: int) -> void:
	world_seed = p_seed
	var c := cfg()
	w = int(c["fields"][0])
	h = int(c["fields"][1])
	field_m = float(c["field_m"])
	lat_max = float(c["lat_max_deg"])
	var nc: Dictionary = c["noise"]
	var noise := FastNoiseLite.new()
	noise.seed = p_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = float(nc["freq"])
	noise.fractal_octaves = int(nc["octaves"])
	height.resize(w * h)
	var edge := float(nc["edge_fields"])
	for z in h:
		for x in w:
			var rim := minf(minf(float(x), float(w - 1 - x)), minf(float(z), float(h - 1 - z)))
			height[x + w * z] = noise.get_noise_2d(x, z) - clampf(1.0 - rim / edge, 0.0, 1.0) * 0.6
	# Meeresspiegel so, dass der gewünschte Anteil Land bleibt
	var sorted := height.duplicate()
	sorted.sort()
	sea_level = sorted[clampi(int(float(sorted.size()) * (1.0 - float(c["land_share"]))), 0, sorted.size() - 1)]
	_place_islands(c["islands"])


func _place_islands(ic: Dictionary) -> void:
	islands.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, "inseln"])
	var cand: Array = []
	var cf := int(ic["coast_fields"])
	for z in range(3, h - 3):
		for x in range(3, w - 3):
			var ok := true
			for dz in range(-cf, cf + 1):
				for dx in range(-cf, cf + 1):
					if not is_sea(x + dx, z + dz):
						ok = false
						break
				if not ok:
					break
			if ok:
				cand.append(Vector2i(x, z))
	# Fisher-Yates mit eigenem Zufall
	for i in range(cand.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var t = cand[i]
		cand[i] = cand[k]
		cand[k] = t
	var band := {}
	var used := {}
	var lim := int(ic["count"])
	var near := float(ic["near_fields"])
	# erste Insel in der kühl-gemäßigten Zone der Nordhalbkugel (wie die Karte „Insel“), dann nach außen: möglichst eine Nachbarin in Reichweite
	for stage in 3:
		for p in cand:
			if islands.size() >= lim:
				break
			var lat := latitude(float(p.y))
			if islands.is_empty() and (lat < 44.0 or lat > 56.0):
				continue
			var b := int(floorf((lat + 90.0) / 15.0))
			if stage < 2 and int(band.get(b, 0)) >= int(ic["per_band"]):
				continue
			var dmin := INF
			for e in islands:
				dmin = minf(dmin, Vector2(float(e["x"]) - p.x, float(e["y"]) - p.y).length())
			if dmin < float(ic["min_dist_fields"]) or (stage == 0 and not islands.is_empty() and dmin > near):
				continue
			band[b] = int(band.get(b, 0)) + 1
			var nr := islands.size() + 1
			var sizes: Array = ic["sizes_m"]
			islands.append({"nr": nr, "id": template_id(world_seed, nr, small), "name": _name(rng, used), "x": p.x, "y": p.y, "lat": snappedf(lat, 0.1),
				"zone": zone_at_lat(lat)["id"], "seed": absi(hash([world_seed, nr, "insel"])) % 1000000 + 1, "size_m": 64 if small else int(sizes[rng.randi_range(0, sizes.size() - 1)])})
		if islands.size() >= lim:
			break


func _name(rng: RandomNumberGenerator, used: Dictionary) -> String:
	var n: Dictionary = cfg()["names"]
	for _i in 60:
		var s := str(n["a"][rng.randi_range(0, (n["a"] as Array).size() - 1)])
		if rng.randf() < 0.6:
			s += str(n["b"][rng.randi_range(0, (n["b"] as Array).size() - 1)])
		s += str(n["c"][rng.randi_range(0, (n["c"] as Array).size() - 1)])
		if not used.has(s):
			used[s] = true
			return s
	return "Insel %d" % (used.size() + 1)


# ── Abfragen ──────────────────────────────────────

## Breite in Grad: Norden oben (positiv), Süden unten.
func latitude(z: float) -> float:
	return lat_max * (1.0 - 2.0 * (z + 0.5) / float(h))


func is_sea(x: int, z: int) -> bool:
	return x < 0 or z < 0 or x >= w or z >= h or height[x + w * z] < sea_level


static func zone_at_lat(lat: float) -> Dictionary:
	for z in cfg()["zones"]:
		if absf(lat) <= float(z["lat_max"]):
			return z
	return cfg()["zones"][-1]


func island(nr: int) -> Dictionary:
	return islands[nr - 1] if nr >= 1 and nr <= islands.size() else {}


func island_by_id(id: String) -> Dictionary:
	for e in islands:
		if str(e["id"]) == id:
			return e
	return {}


## Entfernung zweier Inseln in Metern (Mitte zu Mitte, abzüglich der halben Inselgrößen).
func distance_m(a: int, b: int) -> float:
	var ia := island(a)
	var ib := island(b)
	if ia.is_empty() or ib.is_empty() or a == b:
		return 0.0
	var d := Vector2(float(ia["x"]) - float(ib["x"]), float(ia["y"]) - float(ib["y"])).length() * field_m
	return maxf(100.0, d - 0.5 * (float(ia["size_m"]) + float(ib["size_m"])))


## Richtung von Insel a nach Insel b als Einheitsvektor auf der Weltkarte (x = Osten, y = Süden).
func direction(a: int, b: int) -> Vector2:
	var ia := island(a)
	var ib := island(b)
	return Vector2(float(ib["x"]) - float(ia["x"]), float(ib["y"]) - float(ia["y"])).normalized()


## Kartenrichtung (x = Osten) in Weltachsen einer Insel: dort ist Osten = −X, Süden = +Z (SkyModel, seit Alpha 1.2).
static func to_world(d: Vector2) -> Vector2:
	return Vector2(-d.x, d.y)


## Nachbarinnen, nächste zuerst: [{"nr", "dist_m", "dir"}].
func neighbours(nr: int, max_m: float = INF) -> Array:
	var out: Array = []
	for e in islands:
		if int(e["nr"]) == nr:
			continue
		var d := distance_m(nr, int(e["nr"]))
		if d <= max_m:
			out.append({"nr": int(e["nr"]), "dist_m": d, "dir": direction(nr, int(e["nr"]))})
	out.sort_custom(func(a, b): return float(a["dist_m"]) < float(b["dist_m"]))
	return out


# ── Kartenvorlage je Insel ────────────────────────

static func template_id(p_seed: int, nr: int, p_small: bool = false) -> String:
	return "welt%s%d_%02d" % ["k" if p_small else "", p_seed, nr]


## Kennung zerlegen: {"seed", "nr", "small"} oder {}.
static func parse_id(id: String) -> Dictionary:
	if not id.begins_with("welt"):
		return {}
	var rest := id.substr(4)
	var k := rest.begins_with("k")
	var p := rest.trim_prefix("k").split("_")
	if p.size() != 2 or not p[0].is_valid_int() or not p[1].is_valid_int():
		return {}
	return {"seed": int(p[0]), "nr": int(p[1]), "small": k}


## Rohdaten der Kartenvorlage einer Insel (gleiches Format wie data/maps/*.json). {} = es gibt sie nicht.
static func template_raw(id: String) -> Dictionary:
	var k := parse_id(id)
	if k.is_empty():
		return {}
	var m := of(int(k["seed"]), bool(k["small"]))
	var e := m.island(int(k["nr"]))
	if e.is_empty():
		return {}
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json" % BASE_MAP))
	var z := zone_at_lat(float(e["lat"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(e["seed"])
	raw["id"] = id
	raw["name"] = str(e["name"])
	raw["description"] = "%s, %s, %.0f° %s. %d × %d m mit Meer." % [e["name"], z["name"], absf(float(e["lat"])), "Nord" if float(e["lat"]) >= 0.0 else "Süd", int(e["size_m"]), int(e["size_m"])]
	raw["listed"] = false
	raw["order"] = 500 + int(e["nr"])
	raw["size_m"] = [int(e["size_m"]), 48, int(e["size_m"])]
	raw["seed"] = int(e["seed"])
	raw["latitude_deg"] = float(e["lat"])
	var cl: Dictionary = (raw["climate"] as Dictionary).duplicate(true)
	cl["sky"] = {"star_seed": int(k["seed"])}          # ein Himmel für die ganze Welt
	if not (z["weather"] as Array).is_empty():
		cl["weather"] = {"season_weights": (z["weather"] as Array).duplicate(true)}
	raw["climate"] = cl
	raw["biomes"] = (z["biomes"] as Dictionary).duplicate()
	var ls: Dictionary = raw["generator_params"]["landscape"]
	ls["ridge_m"] = snappedf(rng.randf_range(3.5, 7.5), 0.1)
	ls["coast_wobble_m"] = snappedf(rng.randf_range(7.0, 13.0), 0.5)
	ls["coast_width_m"] = 40.0 if int(e["size_m"]) >= 192 else 34.0
	if bool(k["small"]):
		ls["coast_width_m"] = 13.0
		ls["coast_wobble_m"] = 2.0
		ls["ridge_m"] = 2.0
	raw["_note"] = "Aus der Weltkarte erzeugt (WorldMap, Startwert %d, Insel %d)." % [int(k["seed"]), int(e["nr"])]
	return raw


# ── Bild ──────────────────────────────────────────

func field_color(x: int, z: int) -> Color:
	var v := height[x + w * z]
	var lat := latitude(float(z))
	if v < sea_level:
		var t := clampf((sea_level - v) * 1.6, 0.0, 1.0)
		return Color("2f6fa8").lerp(Color("173a63"), t)
	var c := Color(str(zone_at_lat(lat)["color"]))
	var hi := clampf((v - sea_level) * 2.2, 0.0, 1.0)
	return c.lerp(Color("8a8378"), hi * 0.8).lerp(Color("eef2f4"), clampf(hi * 1.4 - 0.9 + absf(lat) / 160.0, 0.0, 1.0))


func image(scale: int = 8) -> Image:
	var im := Image.create(w * scale, h * scale, false, Image.FORMAT_RGB8)
	for z in h:
		for x in w:
			im.fill_rect(Rect2i(x * scale, z * scale, scale, scale), field_color(x, z))
	for e in islands:
		var c := Vector2i(int((float(e["x"]) + 0.5) * scale), int((float(e["y"]) + 0.5) * scale))
		var r := maxi(2, scale / 2)
		im.fill_rect(Rect2i(c - Vector2i(r + 1, r + 1), Vector2i(2 * r + 2, 2 * r + 2)), Color("f1e2b0"))
		im.fill_rect(Rect2i(c - Vector2i(r, r), Vector2i(2 * r, 2 * r)), Color(str(zone_at_lat(float(e["lat"]))["color"])))
	return im
