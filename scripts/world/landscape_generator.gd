class_name LandscapeGenerator
extends RefCounted
## Generator „landschaft_v1“ (Alpha 1.2, AP2): Landschaft mit Höhenzügen, Tälern, Seen, Bächen und Biomen.
## Pipeline je Spalte bzw. je Chunk: Höhe → Biom → Gewässer → Startvegetation; das Startgebiet wird vorher
## einmal aus denselben Spaltenwerten bestimmt (Plan) und danach in jeder Spalte gleich berücksichtigt.
##
## Determinismus (Abnahme A8): Jede Spalte hängt nur von (Startwert, Generatorversion, Parametern, Spalte)
## ab, jede Startvegetation nur von (Startwert, Generatorversion, Region, Chunk). Die Reihenfolge, in der die
## Chunks erzeugt werden, ändert nichts – weder an den Zellen noch an Wasser, Höhen, Biomen oder Pflanzen.
##
## Alle Längen der Parameter sind in Metern: Dieselbe Vorlage mit 0,25-m-Zellen ergibt dieselbe Landschaft
## (gröber/feiner aufgelöst) – Grundlage für den Blockgrößenvergleich (AP11).
## Biome kommen aus den importierten Excel-Definitionen (data/generated/excel/biomes.json, Blatt
## „10_Biome_Gelände“); die Excel selbst wird nie verändert. Annahmen dazu: docs/plan_alpha_1_2.md E6.

const ID := "landschaft_v1"
const VERSION := 2
## Vorhandene Versionen dieses Generators. 1 = bis Alpha 1.3 (ohne Geologie). 2 = Alpha 1.4: derselbe
## Geländeverlauf, zusätzlich der Untergrund nach dem Geologieprofil der Vorlage (GeologyModel). Eine Region
## aus Version 1 wird weiter mit Version 1 erzeugt (RegionStore) – nie unbemerkt mit neuer Geologie.
const VERSIONS := [1, 2]
const REGION := "main"
const BIOMES_PATH := "res://data/generated/excel/biomes.json"

## Grundwerte; jede Kartenvorlage kann sie in generator_params.landscape überschreiben.
const DEFAULTS := {
	"base_m": 8.0,                 # mittlere Geländehöhe über dem Kartenboden
	"water_level_m": 6.0,          # Wasserspiegel der Seen
	"relief_m": 5.0, "relief_freq": 0.014,       # weite Wellen (Wellenlänge ≈ 70 m)
	"ridge_m": 7.0, "ridge_freq": 0.022, "ridge_mask_freq": 0.008,   # Höhenzüge, nur in Teilen der Karte
	"detail_m": 0.8, "detail_freq": 0.09,
	"valley_freq": 0.011, "valley_width": 0.16, "valley_depth_m": 3.0,   # Täler entlang der Bachlinien
	"stream_width": 0.022, "stream_depth_m": 0.75, "stream_min_bank_m": 0.5,
	"stream_bank_factor": 4.0,     # AP12: Uferböschung bis stream_width × Faktor (keine Einbahn-Fallen, E21)
	"moisture_freq": 0.018, "moisture_contrast": 1.0, "shore_moisture_m": 2.5,
	"excel_height_unit_m": 0.3,    # Excel-Höhenangaben (Einheit offen) × diese Länge = Meter über dem Wasserspiegel
	"share_bias": 0.06,
	"plants_per_m2": 0.02,
	"vegetation": {"Wald": 1.3, "Pilzwald": 1.2, "Wiese": 1.0, "Seeufer": 0.6, "Berg": 0.3},
	"plant_mix": {
		"Wiese": {"grass": 0.55, "bush": 0.3, "fern": 0.1, "mushroom": 0.05},
		"Wald": {"bush": 0.4, "fern": 0.35, "grass": 0.1, "mushroom": 0.15},
		"Pilzwald": {"mushroom": 0.6, "fern": 0.25, "bush": 0.15},
		"Seeufer": {"grass": 0.6, "fern": 0.3, "bush": 0.1},
		"Berg": {"grass": 0.5, "bush": 0.3, "fern": 0.2}},
	"surface": {"Erde_Gras": "grass", "Gras": "grass", "Stein": "stone", "Schlamm": "soil", "Pilz_Boden": "soil"},
	"soil_depth_cells": {"Berg": 1},
	"start_flat_blend_m": 3.5, "start_min_above_water_m": 1.0, "start_search_step_m": 2.0, "start_margin_m": 10.0,
	"start_stream_free_m": 4.0,
}


## Alle Werte für eine Erzeugung (Rauschquellen, Biomtabelle, Startgebiet). Rein aus cfg und Startwert.
static func plan(cfg: Dictionary, palette: VoxelPalette, seed: int) -> Dictionary:
	var sz: Array = cfg["size_cells"]
	var size := Vector3i(int(sz[0]), int(sz[1]), int(sz[2]))
	var cell := float(cfg["cell_size_m"])
	var p := params(cfg)
	var pl := {"size": size, "cell": cell, "seed": seed, "p": p,
		"version": int(cfg.get("generator_version", VERSION)),
		"wl": int(round(float(p["water_level_m"]) / cell)),
		"n_relief": _noise(seed, 11, float(p["relief_freq"]), 3),
		"n_ridge": _noise(seed, 23, float(p["ridge_freq"]), 2),
		"n_mask": _noise(seed, 37, float(p["ridge_mask_freq"]), 1),
		"n_detail": _noise(seed, 41, float(p["detail_freq"]), 2),
		"n_valley": _noise(seed, 53, float(p["valley_freq"]), 1),
		"n_moist": _noise(seed, 67, float(p["moisture_freq"]), 2),
		"ids": _ids(palette)}
	pl["biomes"] = _biome_table(cfg, p)
	# Alpha 1.4: Geologie erst ab Generator-Version 2 und nur mit einem eingeschalteten Profil der Vorlage
	GeologyModel.plan_into(pl, cfg.get("geology", {}) if int(pl["version"]) >= 2 else {}, palette)
	pl["shore"] = _biome_index(pl["biomes"], "Seeufer")
	pl["start"] = {}
	pl["start"] = _find_start(pl, cfg)
	return pl


## Zelltypen der Palette; ohne Palette (nur Spaltenwerte, z. B. Kartenvorschau AP4) alle −1.
static func _ids(palette: VoxelPalette) -> Dictionary:
	var out := {}
	for k in ["bedrock", "stone", "soil", "grass", "root_bed"]:
		out[k] = palette.id_of(k) if palette != null else -1
	return out


static func params(cfg: Dictionary) -> Dictionary:
	var p: Dictionary = DEFAULTS.duplicate(true)
	var over: Dictionary = cfg.get("landscape", {})
	for k in over:
		p[k] = over[k].duplicate(true) if typeof(over[k]) in [TYPE_DICTIONARY, TYPE_ARRAY] else over[k]
	return p


static func _noise(seed: int, salt: int, freq: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed * 31 + salt
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	return n


## Biome der Vorlage mit Werten aus der Excel-Datenbasis. Ohne Angabe in der Vorlage: alle mit Anteil 1.
static func _biome_table(cfg: Dictionary, p: Dictionary) -> Array:
	var defs: Array = cfg.get("biome_defs", [])
	if defs.is_empty():
		defs = load_biome_defs()
	var shares: Dictionary = cfg.get("template_biomes", {})
	var surf: Dictionary = p["surface"]
	var soil_depth: Dictionary = p["soil_depth_cells"]
	var out: Array = []
	for d in defs:
		var name := str(d.get("name", ""))
		var share := float(shares.get(name, 0.0)) if not shares.is_empty() else 1.0
		out.append({"name": name, "excel_id": str(d.get("id", "")), "share": share,
			"humidity": float(d.get("humidity", 0.5)),
			"h_min": float(d.get("height_min_unspecified_unit", 0.0)), "h_max": float(d.get("height_max_unspecified_unit", 100.0)),
			"surface": str(surf.get(str(d.get("ground_material_name", "")), "grass")),
			"soil_depth": int(soil_depth.get(name, 3))})
	return out


static func load_biome_defs() -> Array:
	var j = JSON.parse_string(FileAccess.get_file_as_string(BIOMES_PATH))
	if typeof(j) != TYPE_DICTIONARY:
		return []
	return j.get("entries", [])


static func _biome_index(table: Array, name: String) -> int:
	for i in table.size():
		if table[i]["name"] == name:
			return i
	return -1


## Rohe Spaltenwerte (ohne Startgebiet): {"h_m", "bank_m", "stream", "moist"}.
static func _raw_column(pl: Dictionary, x: int, z: int) -> Dictionary:
	var p: Dictionary = pl["p"]
	var cell: float = pl["cell"]
	var xm := (float(x) + 0.5) * cell
	var zm := (float(z) + 0.5) * cell
	var n_relief: FastNoiseLite = pl["n_relief"]
	var n_ridge: FastNoiseLite = pl["n_ridge"]
	var n_mask: FastNoiseLite = pl["n_mask"]
	var n_detail: FastNoiseLite = pl["n_detail"]
	var n_valley: FastNoiseLite = pl["n_valley"]
	var n_moist: FastNoiseLite = pl["n_moist"]
	var h := float(p["base_m"]) + n_relief.get_noise_2d(xm, zm) * float(p["relief_m"])
	var ridge := 1.0 - absf(n_ridge.get_noise_2d(xm, zm))
	var mask := smoothstep(-0.1, 0.45, n_mask.get_noise_2d(xm, zm))
	h += ridge * ridge * mask * float(p["ridge_m"])
	h += n_detail.get_noise_2d(xm, zm) * float(p["detail_m"])
	var r := absf(n_valley.get_noise_2d(xm, zm))
	var vw := float(p["valley_width"])
	h -= float(p["valley_depth_m"]) * (1.0 - smoothstep(0.0, vw, r))
	var stream := r < float(p["stream_width"])
	var moist := clampf(0.5 + float(p["moisture_contrast"]) * n_moist.get_noise_2d(xm, zm), 0.0, 1.0)
	# Alpha 1.3 (AP9): Meer – nur wenn die Vorlage coast_width_m > 0 setzt. Zum Meeresrand hin fällt das Gelände
	# gleichmäßig bis coast_depth_m unter den Wasserspiegel (Meeresboden); landeinwärts bleibt die Landschaft unverändert.
	# coast_side "rundum" = Insel (Meer an allen Rändern); coast_wobble_m macht die Küstenlinie unregelmäßig.
	var cw := float(p.get("coast_width_m", 0.0))
	if cw > 0.0:
		var size: Vector3i = pl["size"]
		var dm := coast_distance_m(str(p.get("coast_side", "sued")), xm, zm, float(size.x) * cell, float(size.z) * cell)
		var wob := float(p.get("coast_wobble_m", 0.0))
		if wob > 0.0:
			dm += n_mask.get_noise_2d(xm * 1.7 + 913.0, zm * 1.7 - 377.0) * wob
		h = lerpf(float(p["water_level_m"]) - float(p.get("coast_depth_m", 3.0)), h, smoothstep(0.0, cw, maxf(dm, 0.0)))
	return {"h_m": h, "stream": stream, "moist": moist, "r": r}


## Abstand eines Orts vom Meeresrand der Karte [m]. Himmelsrichtungen der Welt: Süden = +Z, Norden = −Z,
## Osten = −X, Westen = +X (docs/climate.md Abschnitt 3). "rundum": Insel – Abstand vom Rand eines abgerundeten
## Vierecks (Superellipse, Exponent 3), in den Ecken 0.
static func coast_distance_m(side: String, xm: float, zm: float, size_x_m: float, size_z_m: float) -> float:
	match side:
		"nord":
			return zm
		"ost":
			return xm
		"west":
			return size_x_m - xm
		"rundum":
			var u := absf(xm - 0.5 * size_x_m) / (0.5 * size_x_m)
			var v := absf(zm - 0.5 * size_z_m) / (0.5 * size_z_m)
			var r := pow(u * u * u + v * v * v, 1.0 / 3.0)
			return (1.0 - r) * 0.5 * minf(size_x_m, size_z_m)
		_:
			return size_z_m - zm


## Endgültige Spalte: {"h" (Zellen, erste Luftzelle), "biome" (Index), "water" (Zellen Wassersäule),
## "stream" (bool), "root" (Wurzelbeet)}.
static func column(pl: Dictionary, x: int, z: int) -> Dictionary:
	var p: Dictionary = pl["p"]
	var size: Vector3i = pl["size"]
	var cell: float = pl["cell"]
	var raw := _raw_column(pl, x, z)
	var h_m: float = raw["h_m"]
	var stream: bool = raw["stream"]
	var root := false
	var near_start := false
	var st: Dictionary = pl["start"]
	if not st.is_empty():
		var d := Vector2(x, z).distance_to(Vector2(st["x"], st["z"])) * cell
		var r_m: float = st["radius_m"]
		var t := smoothstep(r_m, r_m + float(p["start_flat_blend_m"]), d)
		h_m = lerpf(float(st["h"]) * cell, h_m, t)
		if d < r_m + float(p["start_flat_blend_m"]) + float(p["start_stream_free_m"]):
			stream = false
			near_start = true
		root = d <= float(st["root_r_cells"]) * cell
	var h := clampi(int(round(h_m / cell)), 2, size.y - 3)
	var wl: int = pl["wl"]
	var water := 0
	var sw := float(p["stream_width"])
	var bank_r := sw * float(p.get("stream_bank_factor", 0.0))
	var rr: float = raw["r"]
	if h < wl:
		water = wl - h
		stream = false
	elif stream and (float(h - wl) * cell) >= float(p["stream_min_bank_m"]):
		var depth := maxi(1, int(round(float(p["stream_depth_m"]) / cell)))
		h = maxi(2, h - depth)
		water = maxi(1, depth - 1)
	else:
		stream = false
		# AP12 (E21): Böschung neben dem Bachbett – höchstens (Tiefe − 1) Zellen, nach außen sanft auslaufend,
		# damit kein Bachbett eine Falle ist (hinab 2 Zellen erlaubt, hinauf nur 1).
		if not near_start and rr >= sw and rr < bank_r and (float(h - wl) * cell) >= float(p["stream_min_bank_m"]):
			var depth_b := maxi(1, int(round(float(p["stream_depth_m"]) / cell)))
			var carve_m := float(depth_b - 1) * cell * (1.0 - smoothstep(sw, bank_r, rr))
			h = maxi(wl, clampi(int(round((h_m - carve_m) / cell)), 2, size.y - 3))
	var biome := _pick_biome(pl, h, raw["moist"], water > 0 and not stream)
	if not st.is_empty() and Vector2(x, z).distance_to(Vector2(st["x"], st["z"])) * cell <= float(st["radius_m"]) and int(st["biome"]) >= 0:
		biome = int(st["biome"])
	return {"h": h, "biome": biome, "water": water, "stream": stream, "root": root, "moist": raw["moist"]}


static func _pick_biome(pl: Dictionary, h: int, moist: float, underwater: bool) -> int:
	var table: Array = pl["biomes"]
	if underwater and int(pl["shore"]) >= 0:
		return int(pl["shore"])
	var p: Dictionary = pl["p"]
	var elev_m := float(h - int(pl["wl"])) * float(pl["cell"])
	var m := clampf(moist + 0.35 * (1.0 - clampf(elev_m / float(p["shore_moisture_m"]), 0.0, 1.0)), 0.0, 1.0)
	var e_u := elev_m / float(p["excel_height_unit_m"])
	var best := -1
	var best_s := INF
	for i in table.size():
		var b: Dictionary = table[i]
		if float(b["share"]) <= 0.0:
			continue
		var span := maxf(1.0, float(b["h_max"]) - float(b["h_min"]))
		var pen := 0.0
		if e_u < float(b["h_min"]):
			pen = (float(b["h_min"]) - e_u) / span
		elif e_u > float(b["h_max"]):
			pen = (e_u - float(b["h_max"])) / span
		var s := absf(m - float(b["humidity"])) + pen - float(p["share_bias"]) * log(float(b["share"]))
		if s < best_s:
			best_s = s
			best = i
	return best


## Startgebiet (Weltarchitektur §13): zusammenhängende, möglichst flache Fläche des gewünschten Bioms,
## bei near_water nahe einem See, nicht am Rand. Deterministisch (feste Suchreihenfolge, Gleichstand → erste).
static func _find_start(pl: Dictionary, cfg: Dictionary) -> Dictionary:
	var p: Dictionary = pl["p"]
	var size: Vector3i = pl["size"]
	var cell: float = pl["cell"]
	var sa: Dictionary = cfg.get("template_start_area", {})
	var radius_m := float(sa.get("radius_m", float(cfg.get("start_area", {}).get("radius_cells", 9)) * cell))
	var want := _biome_index(pl["biomes"], str(sa.get("biome", "Wiese")))
	var near_water := bool(sa.get("near_water", false))
	var root_r := int(cfg.get("root_bed_radius_cells", 4))
	var step := maxi(1, int(round(float(p["start_search_step_m"]) / cell)))
	var gw := int(ceil(float(size.x) / step))
	var gd := int(ceil(float(size.z) / step))
	var wl: int = pl["wl"]
	# grobes Raster: Höhe, Biom, Wasser
	var gh := PackedFloat32Array()
	var gb := PackedInt32Array()
	var dist := PackedInt32Array()
	gh.resize(gw * gd)
	gb.resize(gw * gd)
	dist.resize(gw * gd)
	dist.fill(1 << 28)
	var queue: Array = []
	for gz in gd:
		for gx in gw:
			var i := gx + gw * gz
			var col := column(pl, mini(gx * step, size.x - 1), mini(gz * step, size.z - 1))
			gh[i] = float(col["h"])
			gb[i] = int(col["biome"])
			if int(col["water"]) > 0 and not col["stream"]:
				dist[i] = 0
				queue.append(i)
	# Abstand zum nächsten See im groben Raster (Breitensuche, 8er-Nachbarn)
	var qi := 0
	while qi < queue.size():
		var i: int = queue[qi]
		qi += 1
		var gx := i % gw
		var gz := i / gw
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var nx: int = gx + dx
				var nz: int = gz + dz
				if nx < 0 or nz < 0 or nx >= gw or nz >= gd:
					continue
				var j := nx + gw * nz
				if dist[j] > dist[i] + 1:
					dist[j] = dist[i] + 1
					queue.append(j)
	var margin := int(ceil((float(p["start_margin_m"]) + radius_m) / (cell * step)))
	var ring := int(ceil(radius_m / (cell * step)))
	var center := Vector2(gw * 0.5, gd * 0.5)
	var best := Vector2i(-1, -1)
	var best_s := INF
	var min_h := wl + int(ceil(float(p["start_min_above_water_m"]) / cell))
	for pass_i in 2:
		for gz in range(margin, gd - margin):
			for gx in range(margin, gw - margin):
				var i := gx + gw * gz
				if gh[i] < float(min_h):
					continue
				if pass_i == 0 and want >= 0 and gb[i] != want:
					continue
				var lo := gh[i]
				var hi := gh[i]
				var ok := true
				for dz in range(-ring, ring + 1):
					for dx in range(-ring, ring + 1):
						if dx * dx + dz * dz > ring * ring:
							continue
						var j := (gx + dx) + gw * (gz + dz)
						if dist[j] == 0:
							ok = false
						lo = minf(lo, gh[j])
						hi = maxf(hi, gh[j])
				if not ok:
					continue
				var s := (hi - lo) * cell * 2.0 + Vector2(gx, gz).distance_to(center) / center.length() * 3.0
				if near_water:
					var dw := float(dist[i]) * step * cell
					s += maxf(0.0, dw - (radius_m + 6.0)) * 0.4
				if s < best_s:
					best_s = s
					best = Vector2i(gx, gz)
		if best.x >= 0:
			break
	var sx := size.x / 2
	var sz := size.z / 2
	if best.x >= 0:
		sx = mini(best.x * step, size.x - 1)
		sz = mini(best.y * step, size.z - 1)
	var h0 := maxi(int(gh[best.x + gw * best.y]) if best.x >= 0 else min_h, min_h)
	return {"x": sx, "z": sz, "h": h0, "radius_m": radius_m, "biome": want, "root_r_cells": root_r,
		"found": best.x >= 0, "near_water": near_water, "water_dist_m": (float(dist[best.x + gw * best.y]) * step * cell) if best.x >= 0 else -1.0}


## Zufallsstartwert eines Chunks: nur aus Startwert, Generatorversion, Region und Chunk (A8).
static func chunk_seed(seed: int, version: int, cx: int, cz: int) -> int:
	return ("%s|%d|%s|%d|%d|%d" % [ID, version, REGION, seed, cx, cz]).hash()


## Füllt die Spalten eines Chunks (Speicher-Chunk in x/z, alle Höhen) und liefert seine Startvegetation.
## cells = false (AP3a, Streaming): statt der Zellen nur das Säulenprofil der Spalten setzen (die Spalte
## bleibt entladen); Höhen, Biome, Wasser und Pflanzen sind dieselben.
static func generate_chunk(pl: Dictionary, data: VoxelData, cx: int, cz: int, out: Dictionary, cells: bool = true) -> Array:
	var size: Vector3i = pl["size"]
	var ids: Dictionary = pl["ids"]
	var cell: float = pl["cell"]
	var table: Array = pl["biomes"]
	var p: Dictionary = pl["p"]
	var x0 := cx * data.chunk_dims.x
	var z0 := cz * data.chunk_dims.z
	var x1 := mini(x0 + data.chunk_dims.x, size.x)
	var z1 := mini(z0 + data.chunk_dims.z, size.z)
	var heights: PackedInt32Array = out["heights"]
	var biomes: PackedByteArray = out["biomes"]
	var water: PackedFloat64Array = out["water"]
	var area := cell * cell
	var wl: int = pl["wl"]
	var st: Dictionary = pl["start"]
	var rng := RandomNumberGenerator.new()
	rng.seed = chunk_seed(int(pl["seed"]), int(pl["version"]), cx, cz)
	var veg: Dictionary = p["vegetation"]
	var mix: Dictionary = p["plant_mix"]
	var per_col := float(p["plants_per_m2"]) * area
	var spots: Array = []
	var geo_on: bool = not (pl["geo"] as Dictionary).is_empty()
	var gids: PackedInt32Array = pl["gids"]
	for z in range(z0, z1):
		for x in range(x0, x1):
			var col := column(pl, x, z)
			var h: int = col["h"]
			var bi: int = col["biome"]
			var b: Dictionary = table[bi] if bi >= 0 else {"name": "", "surface": "grass", "soil_depth": 3}
			var lay := column_layers(pl, col)
			var top := lay.y
			var soil_d := lay.z
			var k := x + size.x * z
			var gw := 0
			if geo_on:
				gw = GeologyModel.column_word(pl, x, z, col, top)
				data.geo[k] = gw
			if not cells:
				data.set_column_profile(x, z, h, top, soil_d)
			if gw != 0:
				if cells:
					var runs := GeologyModel.column_runs(gw, h, top, soil_d, gids)
					var y0 := 0
					for ri in range(0, runs.size(), 2):
						data.fill_column_run(x, z, y0, runs[ri], runs[ri + 1])
						y0 = runs[ri]
			else:
				for y in (h if cells else 0):
					var t: int = ids["soil"]
					if y == 0:
						t = ids["bedrock"]
					elif y < h - soil_d:
						t = ids["stone"]
					elif y == h - 1:
						t = top
					data.set_cell(x, y, z, t)
			heights[k] = h
			biomes[k] = bi if bi >= 0 else 255
			water[k] = float(col["water"]) * cell * area
			if col["stream"]:
				out["stream_cols"] = int(out.get("stream_cols", 0)) + 1
			# Startvegetation: jede Spalte zieht gleich viele Zufallszahlen (Reihenfolge bleibt fest)
			var roll := rng.randf()
			var kroll := rng.randf()
			var pseed := rng.randi()
			if int(col["water"]) > 0 or col["root"] or bi < 0:
				continue
			if not st.is_empty() and Vector2(x, z).distance_to(Vector2(st["x"], st["z"])) <= float(st["root_r_cells"]) + 2.0:
				continue
			if roll >= per_col * float(veg.get(str(b["name"]), 1.0)):
				continue
			var kind := _plant_kind(mix.get(str(b["name"]), {"grass": 1.0}), kroll, pseed)
			spots.append({"cell": Vector3i(x, h, z), "kind": kind, "seed": pseed, "biome": str(b["name"])})
	return spots


## Schichtaufbau einer Spalte: Vector3i(Höhe = erste Luftzelle, Oberflächentyp, Bodentiefe in Zellen).
## Einzige Stelle für Oberfläche und Bodentiefe – generate_chunk und column_cells benutzen sie beide.
static func column_layers(pl: Dictionary, col: Dictionary) -> Vector3i:
	var ids: Dictionary = pl["ids"]
	var table: Array = pl["biomes"]
	var bi: int = col["biome"]
	var b: Dictionary = table[bi] if bi >= 0 else {"name": "", "surface": "grass", "soil_depth": 3}
	var top := int(ids.get(str(b["surface"]), ids["grass"]))
	if int(col["water"]) > 0:
		top = ids["soil"]
	if col["root"]:
		top = ids["root_bed"]
	return Vector3i(int(col["h"]), top, int(b["soil_depth"]))


## AP3c: Zellen einer Chunk-Spalte **ohne** Zugriff auf VoxelData – läuft im WorkerThreadPool (mit einem
## eigenen Plan aus job_plan). cdims: Maße eines Speicher-Chunks, ncy: Speicher-Chunks übereinander.
## Rückgabe je cy (unten → oben): int = homogener Chunk (Typ) oder PackedByteArray (cdims.x·y·z Bytes in der
## Reihenfolge des Pools: x + cdx·y + cdx·cdy·z). Inhalt = generate_chunk mit cells = true (A8).
static func column_cells(pl: Dictionary, cdims: Vector3i, ncy: int, cx: int, cz: int) -> Array:
	var size: Vector3i = pl["size"]
	var ids: Dictionary = pl["ids"]
	var vol := cdims.x * cdims.y * cdims.z
	var cdxy := cdims.x * cdims.y
	var buf := PackedByteArray()
	buf.resize(vol * ncy)
	buf.fill(0)
	var bedrock: int = ids["bedrock"]
	var stone: int = ids["stone"]
	var soil: int = ids["soil"]
	var x0 := cx * cdims.x
	var z0 := cz * cdims.z
	var geo_on: bool = not (pl["geo"] as Dictionary).is_empty()
	var gids: PackedInt32Array = pl["gids"]
	for z in range(z0, mini(z0 + cdims.z, size.z)):
		for x in range(x0, mini(x0 + cdims.x, size.x)):
			var col := column(pl, x, z)
			var lay := column_layers(pl, col)
			var h := lay.x
			var base := (x - x0) + cdxy * (z - z0)
			var gw := GeologyModel.column_word(pl, x, z, col, lay.y) if geo_on else 0
			if gw != 0:
				var runs := GeologyModel.column_runs(gw, h, lay.y, lay.z, gids)
				var ya := 0
				for ri in range(0, runs.size(), 2):
					var rt := runs[ri + 1]
					for y in range(ya, runs[ri]):
						var cyr := y / cdims.y
						buf[cyr * vol + base + cdims.x * (y - cyr * cdims.y)] = rt
					ya = runs[ri]
				continue
			for y in h:
				var t := soil   # gleiche Reihenfolge der Fälle wie generate_chunk
				if y == 0:
					t = bedrock
				elif y < h - lay.z:
					t = stone
				elif y == h - 1:
					t = lay.y
				var cy := y / cdims.y
				buf[cy * vol + base + cdims.x * (y - cy * cdims.y)] = t
	var out: Array = []
	var same := PackedByteArray()
	same.resize(vol)
	for cy in ncy:
		var s := buf.slice(cy * vol, (cy + 1) * vol)
		var first: int = s[0]
		same.fill(first)
		if s == same:
			out.append(first)
		else:
			out.append(s)
	return out


## AP3c: unabhängige Kopie eines Plans für einen Hintergrundauftrag – eigene Rauschquellen (gleiche
## Einstellungen) und tiefe Kopien aller Tabellen, damit kein Objekt zwischen Threads geteilt wird.
## Im Hauptthread aufrufen.
static func job_plan(pl: Dictionary) -> Dictionary:
	var out := {}
	for k in pl:
		var v = pl[k]
		if v is FastNoiseLite:
			out[k] = _clone_noise(v)
		elif typeof(v) == TYPE_DICTIONARY or typeof(v) == TYPE_ARRAY:
			out[k] = v.duplicate(true)
		else:
			out[k] = v
	return out


static func _clone_noise(src: FastNoiseLite) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = src.seed
	n.noise_type = src.noise_type
	n.frequency = src.frequency
	n.offset = src.offset
	n.fractal_type = src.fractal_type
	n.fractal_octaves = src.fractal_octaves
	n.fractal_lacunarity = src.fractal_lacunarity
	n.fractal_gain = src.fractal_gain
	n.fractal_weighted_strength = src.fractal_weighted_strength
	n.fractal_ping_pong_strength = src.fractal_ping_pong_strength
	n.cellular_distance_function = src.cellular_distance_function
	n.cellular_return_type = src.cellular_return_type
	n.cellular_jitter = src.cellular_jitter
	n.domain_warp_enabled = src.domain_warp_enabled
	return n


static func _plant_kind(m: Dictionary, r: float, pseed: int) -> String:
	var keys := m.keys()
	keys.sort()
	var total := 0.0
	for k in keys:
		total += float(m[k])
	var acc := 0.0
	var pick := str(keys[keys.size() - 1])
	for k in keys:
		acc += float(m[k]) / maxf(total, 1e-9)
		if r < acc:
			pick = str(k)
			break
	if pick == "mushroom":
		return "mushroom_red" if (pseed & 1) == 0 else "mushroom_brown"
	return pick


## Ganze Karte. chunk_order: Liste von Vector2i (Chunk x/z) in beliebiger Reihenfolge; leer = zeilenweise.
## Rückgabe wie WorldGenerator.generate, zusätzlich "biomes" (Index je Spalte, 255 = keins), "biome_names",
## "start" und "generator"/"generator_version".
## streamed = true (AP3a): alle Spalten bleiben entladen und bekommen nur ihr Säulenprofil (zellgenau, siehe
## VoxelData); geladen wird danach mit load_column. Zusätzlich "plan" im Ergebnis.
static func generate(cfg: Dictionary, palette: VoxelPalette, seed: int, chunk_order: Array = [], streamed: bool = false) -> Dictionary:
	var pl := plan(cfg, palette, seed)
	var size: Vector3i = pl["size"]
	var data := VoxelData.new(size, pl["cell"])
	if not (pl["geo"] as Dictionary).is_empty():
		data.init_geology(pl["gids"])
	if streamed:
		var ids: Dictionary = pl["ids"]
		data.init_profile(Vector3i(ids["bedrock"], ids["stone"], ids["soil"]))
		data.unload_all_initial()
	var out := {"heights": PackedInt32Array(), "biomes": PackedByteArray(), "water": PackedFloat64Array()}
	out["heights"].resize(size.x * size.z)
	out["biomes"].resize(size.x * size.z)
	out["water"].resize(size.x * size.z)
	var ncx := data.chunk_count.x
	var ncz := data.chunk_count.z
	var order: Array = chunk_order
	if order.is_empty():
		for cz in ncz:
			for cx in ncx:
				order.append(Vector2i(cx, cz))
	var per_chunk := {}
	for c in order:
		var cc: Vector2i = c
		per_chunk[cc] = generate_chunk(pl, data, cc.x, cc.y, out, not streamed)
	# Pflanzenliste in fester Chunkreihenfolge, unabhängig von der Erzeugungsreihenfolge
	var spots: Array = []
	for cz in ncz:
		for cx in ncx:
			spots.append_array(per_chunk.get(Vector2i(cx, cz), []))
	var st: Dictionary = pl["start"]
	var tree_cell := Vector3i(int(st["x"]), int(out["heights"][int(st["x"]) + size.x * int(st["z"])]), int(st["z"]))
	data.compact()
	data.clear_modified()
	var names: Array = []
	for b in pl["biomes"]:
		names.append(b["name"])
	return {"data": data, "water": out["water"], "tree_cell": tree_cell, "plant_spots": spots, "seed": seed,
		"heights": out["heights"], "biomes": out["biomes"], "biome_names": names, "start": st,
		"generator": ID, "generator_version": int(pl["version"]), "chunks_generated": order.size(),
		"stream_cols": int(out.get("stream_cols", 0)), "plan": pl, "streamed": streamed}


## Lädt eine entladene Chunk-Spalte: Generatorausgabe + zurückgelegte Änderungen (AP3a). scratch: Felder wie
## bei generate_chunk (Größe aller Spalten); ihre Werte sind danach dieselben wie bei der Erzeugung.
## Rückgabe: wiederhergestellte geänderte Chunks, -1 = war schon geladen.
static func load_column(pl: Dictionary, data: VoxelData, cx: int, cz: int, scratch: Dictionary) -> int:
	if not data.begin_load_column(cx, cz):
		return -1
	generate_chunk(pl, data, cx, cz, scratch, true)
	return data.finish_load_column(cx, cz)


## Leere Zwischenfelder für load_column.
static func scratch_for(size: Vector3i) -> Dictionary:
	var out := {"heights": PackedInt32Array(), "biomes": PackedByteArray(), "water": PackedFloat64Array()}
	out["heights"].resize(size.x * size.z)
	out["biomes"].resize(size.x * size.z)
	out["water"].resize(size.x * size.z)
	return out


## Anteile der Biome an der Grundfläche (Spalten): {Name: Anteil}.
static func biome_shares(gen: Dictionary) -> Dictionary:
	var counts := {}
	var b: PackedByteArray = gen["biomes"]
	var names: Array = gen["biome_names"]
	for v in b:
		var n: String = names[v] if v < names.size() else "keins"
		counts[n] = int(counts.get(n, 0)) + 1
	var out := {}
	for n in counts:
		out[n] = float(counts[n]) / float(b.size())
	return out
