class_name GeologyModel
extends RefCounted
## Geologie des Untergrunds (Alpha 1.4, docs/terrain.md Abschnitt 2): WAS in einer Spalte liegt, folgt allein
## aus Startwert der Welt, Spaltenkoordinate und den Spaltenwerten des Generators (Höhe, Wasser, Bach, Feuchte).
## Je Spalte ein „Geologiewort“ (Ganzzahl); aus Wort + Säulenprofil folgt jede Zelle – dieselbe Funktion für
## die Erzeugung im Hauptthread, die Erzeugung im Hintergrund und das Säulenprofil entladener Spalten.
## Wort 0 = Schichtaufbau wie bis Alpha 1.3 (Grundgestein, Stein, Erde, Oberfläche des Bioms).
## Funde (Feuerstein, Fossilien, Erz, Ocker, Zinnerz, Gold) sind Einschlüsse: reine Funktion aus Startwert,
## Zelle und Blocktyp – nichts wird je Zelle gespeichert (E3).

const CONFIG_PATH := "res://data/config/geology.json"
const NONE := "keins"

## Reihenfolge der Blocktypen im Typfeld `gids` (PackedInt32Array) – cell_type greift über diese Plätze zu.
const G_BEDROCK := 0
const G_STONE := 1
const G_SOIL := 2
const G_SAND := 3
const G_GRAVEL := 4
const G_CLAY := 5
const G_LIMESTONE := 6
const G_ORE := 7
const G_BLACK := 8
const G_DEEP := 9
const G_BLACK_TOP := 10     # kein Blocktyp: Oberkante des Schwarzsteins in Zellen (ohne Schwankung)
const G_DEEP_TOP := 11      # kein Blocktyp: Oberkante des Tiefsteins in Zellen (ohne Schwankung)
const GID_KEYS := ["bedrock", "stone", "soil", "sand", "gravel", "clay", "limestone", "ore_rock", "blackstone", "deepstone"]

## Aufbau des Geologieworts (Bits):
##   0–1  Gestein: 0 Stein, 1 Kalkstein
##   2–3  Deckschicht unter der Oberfläche: 0 Erde, 1 Sand, 2 Kies, 3 Ton
##   4–6  Oberflächenzelle: 0 wie das Biom, 1 Sand, 2 Kies, 3 Ton, 4 Kalkstein, 5 Erzgestein
##   7–10 zusätzliche Dicke der Deckschicht in Zellen (zur Bodentiefe des Bioms)
##  11–13 Tonlinse: Tiefe ihrer obersten Zelle unter der Oberflächenzelle
##  14–16 Tonlinse: Dicke in Zellen (0 = keine)
##  17–20 Erzband: Tiefe unter der Gesteinsoberkante
##  21–23 Erzband: Dicke in Zellen (0 = keins)
##  24    Bachbett (Seifenlagerstätte: Zinnerz und Gold in Sand und Kies)
##  25–26 Schwankung der Oberkante des Schwarzsteins (0–3 Zellen nach oben)
##  27–28 Schwankung der Oberkante des Tiefsteins (0–3 Zellen nach oben)
##  29    tiefe Schichten vorhanden (D15): über dem Grundgestein Tiefstein, darüber Schwarzstein
const ROCK_LIMESTONE := 1
const COVER_SAND := 1
const COVER_GRAVEL := 2
const COVER_CLAY := 3
const TOP_SAND := 1
const TOP_GRAVEL := 2
const TOP_CLAY := 3
const TOP_LIMESTONE := 4
const TOP_ORE := 5
const BIT_PLACER := 1 << 24
const BIT_DEEP := 1 << 29

static var _cfg_cache: Dictionary = {}


static func config() -> Dictionary:
	if _cfg_cache.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
		_cfg_cache = parsed if typeof(parsed) == TYPE_DICTIONARY else {"profiles": {NONE: {"enabled": false}}, "find_kinds": {}}
	return _cfg_cache


static func profile_ids() -> Array:
	var a: Array = (config().get("profiles", {}) as Dictionary).keys()
	a.sort()
	return a


static func find_kinds() -> Dictionary:
	var out := {}
	var fk: Dictionary = config().get("find_kinds", {})
	for k in fk:
		if typeof(fk[k]) == TYPE_DICTIONARY:
			out[k] = fk[k]
	return out


## Profil mit den Überschreibungen der Vorlage (je Abschnitt Schlüssel für Schlüssel). Unbekanntes Profil → {}.
static func resolve(profile_id: String, overrides: Dictionary = {}) -> Dictionary:
	var profs: Dictionary = config().get("profiles", {})
	if not profs.has(profile_id):
		return {}
	var p: Dictionary = (profs[profile_id] as Dictionary).duplicate(true)
	for k in overrides:
		if typeof(overrides[k]) == TYPE_DICTIONARY and typeof(p.get(k, null)) == TYPE_DICTIONARY:
			for kk in overrides[k]:
				p[k][kk] = overrides[k][kk]
		else:
			p[k] = overrides[k]
	p["id"] = profile_id
	return p


## Prüft Profilname und Überschreibungen einer Vorlage. Rückgabe: Fehlertexte.
static func check(profile_id: String, overrides) -> Array:
	var errs: Array = []
	var profs: Dictionary = config().get("profiles", {})
	if not profs.has(profile_id):
		return ["Geologieprofil '%s' ist unbekannt (vorhanden: %s)." % [profile_id, ", ".join(profile_ids())]]
	if typeof(overrides) != TYPE_DICTIONARY:
		return ["geology muss ein Objekt sein."]
	var base: Dictionary = profs[profile_id]
	for k in overrides:
		if not base.has(k):
			errs.append("geology.%s ist im Profil '%s' unbekannt." % [str(k), profile_id])
		elif typeof(overrides[k]) == TYPE_DICTIONARY:
			for kk in overrides[k]:
				if typeof(base[k]) != TYPE_DICTIONARY or not (base[k] as Dictionary).has(kk):
					errs.append("geology.%s.%s ist im Profil '%s' unbekannt." % [str(k), str(kk), profile_id])
				elif typeof(overrides[k][kk]) != typeof(base[k][kk]) and not (typeof(overrides[k][kk]) in [TYPE_INT, TYPE_FLOAT] and typeof(base[k][kk]) in [TYPE_INT, TYPE_FLOAT]):
					errs.append("geology.%s.%s hat den falschen Typ." % [str(k), str(kk)])
	var p := resolve(profile_id, overrides)
	if bool(p.get("enabled", false)):
		var kinds := find_kinds()
		var finds: Dictionary = p.get("finds", {})
		for host in finds:
			var total := 0.0
			for e in finds[host]:
				if typeof(e) != TYPE_DICTIONARY or not kinds.has(str(e.get("id", ""))):
					errs.append("geology.finds.%s: unbekannter Fund '%s'." % [str(host), str(e.get("id", "?")) if typeof(e) == TYPE_DICTIONARY else "?"])
					continue
				var pr := float(e.get("p", -1.0))
				if pr < 0.0 or pr > 1.0:
					errs.append("geology.finds.%s.%s: p muss zwischen 0 und 1 liegen." % [str(host), str(e["id"])])
				total += maxf(pr, 0.0)
			if total > 1.0 + 1e-9:
				errs.append("geology.finds.%s: Wahrscheinlichkeiten ergeben mehr als 1." % str(host))
	return errs


## Ergänzt den Plan des Generators um die Geologie. geo = aufgelöstes Profil (resolve) oder {} / enabled false.
## Rauschquellen liegen als eigene Planwerte vor (job_plan kopiert sie für Hintergrundaufträge).
static func plan_into(pl: Dictionary, geo: Dictionary, palette: VoxelPalette) -> void:
	var gids := PackedInt32Array()
	for k in GID_KEYS:
		gids.append(palette.id_of(k) if palette != null else -1)
	gids.append(0)   # G_BLACK_TOP
	gids.append(0)   # G_DEEP_TOP
	pl["gids"] = gids
	pl["geo"] = {}
	if geo.is_empty() or not bool(geo.get("enabled", false)):
		return
	var cell: float = pl["cell"]
	var seed: int = pl["seed"]
	var lim: Dictionary = geo["limestone"]
	var sh: Dictionary = geo["shore"]
	var cl: Dictionary = geo["clay"]
	var ore: Dictionary = geo["ore"]
	pl["g_rock"] = _noise(seed, 211, float(lim["freq"]), 2)
	pl["g_clay"] = _noise(seed, 223, float(cl["freq"]), 2)
	pl["g_ore"] = _noise(seed, 227, float(ore["freq"]), 1)
	pl["g_ore_depth"] = _noise(seed, 229, float(ore["depth_freq"]), 1)
	# tiefe Schichten (D15): Tiefstein über dem Grundgestein, darüber Schwarzstein; Oberkanten schwanken leicht
	var dp: Dictionary = geo.get("deep", {})
	var deep_cells := int(round(float(dp.get("deepstone_m", 0.0)) / cell))
	var black_cells := int(round(float(dp.get("blackstone_m", 0.0)) / cell))
	var deep_on := deep_cells + black_cells > 0
	if deep_on:
		gids[G_DEEP_TOP] = 1 + deep_cells
		gids[G_BLACK_TOP] = 1 + deep_cells + black_cells
		pl["gids"] = gids
		pl["g_deep"] = _noise(seed, 233, float(dp.get("wobble_freq", 0.02)), 2)
	pl["geo"] = {"id": str(geo.get("id", "")),
		"lim_thr": float(lim["threshold"]),
		"beach_cells": int(round(float(sh["sand_above_m"]) / cell)), "sand_extra": clampi(int(sh["sand_extra_cells"]), 0, 15),
		"sand_noise_max": float(sh["sand_noise_max"]),
		"clay_thr_shore": float(cl["threshold_shore"]), "clay_thr_moist": float(cl["threshold_moist"]),
		"clay_above": int(round(float(cl["shore_above_m"]) / cell)), "clay_below": int(round(float(cl["shore_below_m"]) / cell)),
		"clay_moist": float(cl["moist_min"]), "clay_max_t": clampi(int(cl["max_thickness_cells"]), 1, 7),
		"ore_width": float(ore["vein_width"]), "ore_above": int(round(float(ore["min_above_water_m"]) / cell)),
		"ore_max_d": clampi(int(ore["max_depth_cells"]), 0, 15), "ore_max_t": clampi(int(ore["max_thickness_cells"]), 1, 7),
		"deep": deep_on, "deep_wobble": clampi(int(dp.get("wobble_cells", 0)), 0, 3),
		"finds": (geo.get("finds", {}) as Dictionary).duplicate(true)}


static func _noise(seed: int, salt: int, freq: float, octaves: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = int((seed * 1103515245 + salt * 12345) & 0x7fffffff)
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	return n


## Ganzzahl-Streuwert 0 … 2³²−1 aus Startwert, Zelle und Kennzahl. Eigene Rechnung mit 32-Bit-Masken,
## damit das Ergebnis nicht von der Godot-Version abhängt.
static func mix(seed: int, x: int, y: int, z: int, salt: int) -> int:
	var h := ((seed & 0xFFFFFFFF) * 73856093) ^ ((x & 0xFFFFF) * 19349663) ^ ((y & 0xFFFFF) * 83492791) ^ ((z & 0xFFFFF) * 39916801) ^ ((salt & 0xFFFF) * 2654435761)
	h &= 0xFFFFFFFF
	h ^= h >> 16
	h = (h * 0x7feb352d) & 0xFFFFFFFF
	h ^= h >> 15
	h = (h * 0x846ca68b) & 0xFFFFFFFF
	h ^= h >> 16
	return h


static func mix01(seed: int, x: int, y: int, z: int, salt: int) -> float:
	return float(mix(seed, x, y, z, salt)) / 4294967296.0


## Geologiewort einer Spalte. col: Rückgabe von LandscapeGenerator.column (h, water, stream, root, moist),
## top: Oberflächentyp des Bioms. Ohne Geologie 0.
static func column_word(pl: Dictionary, x: int, z: int, col: Dictionary, top: int) -> int:
	var g: Dictionary = pl["geo"]
	if g.is_empty():
		return 0
	var gids: PackedInt32Array = pl["gids"]
	var seed: int = pl["seed"]
	var h: int = col["h"]
	var above: int = h - int(pl["wl"])
	var water: int = col["water"]
	var stream: bool = col["stream"]
	var word := 0
	var limestone := (pl["g_rock"] as FastNoiseLite).get_noise_2d(x, z) > float(g["lim_thr"])
	if limestone:
		word |= ROCK_LIMESTONE
	if g["deep"]:
		word |= BIT_DEEP
		var wob := int(g["deep_wobble"])
		if wob > 0:
			var nd := (pl["g_deep"] as FastNoiseLite).get_noise_2d(x, z) * 0.5 + 0.5
			var nd2 := (pl["g_deep"] as FastNoiseLite).get_noise_2d(x + 517, z - 311) * 0.5 + 0.5
			word |= (clampi(int(nd * float(wob + 1)), 0, wob) << 25) | (clampi(int(nd2 * float(wob + 1)), 0, wob) << 27)
	var top_is_rock := top == gids[G_STONE]
	if col["root"]:
		return word   # Wurzelbeet des Lebensbaums: Oberfläche und Erde bleiben, nur das Gestein folgt dem Gebiet
	# Sand an Ufern und am Gewässergrund – nur wo das Tonrauschen unter der Schwelle liegt (sandige und
	# schlammige Ufer wechseln sich ab; am Meer liegt die Schwelle über jedem Rauschwert); Kies im Bachbett
	var nc := (pl["g_clay"] as FastNoiseLite).get_noise_2d(x, z)
	if stream:
		word |= (COVER_GRAVEL << 2) | (TOP_SAND << 4) | BIT_PLACER
	elif (water > 0 or above <= int(g["beach_cells"])) and nc < float(g["sand_noise_max"]):
		var extra := mini(int(g["sand_extra"]), 15)
		if extra > 0:
			extra = 1 + mix(seed, x, 0, z, 301) % extra
		word |= (COVER_SAND << 2) | (TOP_SAND << 4) | (extra << 7)
		top_is_rock = false
	# Tonlinsen: an Ufern und in feuchten Senken, direkt unter der Oberflächenzelle; nicht unter blankem Fels
	var near_shore := above <= int(g["clay_above"]) and above >= -int(g["clay_below"])
	if not stream and not top_is_rock and ((near_shore and nc > float(g["clay_thr_shore"])) or (float(col.get("moist", 0.0)) >= float(g["clay_moist"]) and nc > float(g["clay_thr_moist"]))):
		var lt := 1 + mix(seed, x, 0, z, 307) % int(g["clay_max_t"])
		word |= (1 << 11) | (lt << 14)
	# Erzadern: nur in Stein (nicht in Kalk), in höher gelegenem Gelände
	if not limestone and above >= int(g["ore_above"]):
		var no := absf((pl["g_ore"] as FastNoiseLite).get_noise_2d(x, z))
		var w := float(g["ore_width"])
		if no < w:
			var od := clampi(int(((pl["g_ore_depth"] as FastNoiseLite).get_noise_2d(x, z) * 0.5 + 0.5) * float(int(g["ore_max_d"]) + 1)), 0, int(g["ore_max_d"]))
			var ot := clampi(1 + int((1.0 - no / w) * float(g["ore_max_t"])), 1, int(g["ore_max_t"]))
			word |= (od << 17) | (ot << 21)
			if top_is_rock and od == 0:
				word |= TOP_ORE << 4
				top_is_rock = false
	if limestone and top_is_rock:
		word |= TOP_LIMESTONE << 4
	return word


## Blocktyp der Zelle y einer Spalte mit Höhe h (erste Luftzelle), Oberflächentyp top und Bodentiefe soil_d.
## Einzige Stelle für den Schichtaufbau mit Geologie; Wort 0 ergibt den Aufbau bis Alpha 1.3.
static func cell_type(word: int, y: int, h: int, top: int, soil_d: int, gids: PackedInt32Array) -> int:
	if y >= h:
		return 0
	if y == 0:
		return gids[G_BEDROCK]
	if word == 0:
		if y < h - soil_d:
			return gids[G_STONE]
		if y == h - 1:
			return top
		return gids[G_SOIL]
	if y == h - 1:
		var tc := (word >> 4) & 7
		return top if tc == 0 else gids[G_SOIL + tc]
	var lt := (word >> 14) & 7
	if lt > 0:
		var ltop := h - 1 - ((word >> 11) & 7)
		if y <= ltop and y > ltop - lt:
			return gids[G_CLAY]
	var cover_d := soil_d + ((word >> 7) & 15)
	if y >= h - cover_d:
		var cc := (word >> 2) & 3
		return gids[G_SOIL + cc]
	if (word & BIT_DEEP) != 0:
		if y < gids[G_DEEP_TOP] + ((word >> 27) & 3):
			return gids[G_DEEP]
		if y < gids[G_BLACK_TOP] + ((word >> 25) & 3):
			return gids[G_BLACK]
	var ot := (word >> 21) & 7
	if ot > 0:
		var otop := h - cover_d - 1 - ((word >> 17) & 15)
		if y <= otop and y > otop - ot:
			return gids[G_ORE]
	return gids[G_LIMESTONE] if (word & 3) == ROCK_LIMESTONE else gids[G_STONE]


## Schichten einer Spalte als Abschnitte von unten nach oben: [Ende0, Typ0, Ende1, Typ1, …] – die Zellen
## Anfang ≤ y < Ende tragen den Typ (Anfang = Ende des Abschnitts davor, zuerst 0); der letzte Abschnitt
## endet bei h. Der Typ jedes Abschnitts kommt aus cell_type (eine Quelle); hier stehen nur die Stellen, an
## denen der Typ wechseln KANN. Für die Erzeugung: wenige Aufrufe je Spalte statt einer je Zelle.
static func column_runs(word: int, h: int, top: int, soil_d: int, gids: PackedInt32Array) -> PackedInt32Array:
	var cover_d := soil_d + ((word >> 7) & 15)
	var ltop := h - 1 - ((word >> 11) & 7)
	var otop := h - cover_d - 1 - ((word >> 17) & 15)
	var cuts := [1, h - 1, h - cover_d, ltop + 1, ltop + 1 - ((word >> 14) & 7), otop + 1, otop + 1 - ((word >> 21) & 7),
		gids[G_DEEP_TOP] + ((word >> 27) & 3), gids[G_BLACK_TOP] + ((word >> 25) & 3), h]
	cuts.sort()
	var out := PackedInt32Array()
	var a := 0
	var last := -1
	for c in cuts:
		var b: int = mini(c, h)
		if b <= a:
			continue
		var t := cell_type(word, a, h, top, soil_d, gids)
		if t == last:
			out[out.size() - 2] = b
		else:
			out.append(b)
			out.append(t)
			last = t
		a = b
	return out


static func is_placer(word: int) -> bool:
	return (word & BIT_PLACER) != 0


## Fund in einer Zelle ("" = keiner). finds: Abschnitt `finds` des Profils; type_key: Schlüssel des Blocktyps
## (limestone, ore_rock, clay, sand, gravel …); placer: die Spalte ist ein Bachbett. Reine Funktion –
## dieselbe Zelle liefert immer denselben Fund. Ob eine Zelle schon abgebaut wurde, weiß der Aufrufer.
static func find_at(finds: Dictionary, seed: int, x: int, y: int, z: int, type_key: String, placer: bool) -> String:
	var host := type_key
	if placer and (type_key == "sand" or type_key == "gravel"):
		host = "placer"
	var list = finds.get(host, null)
	if typeof(list) != TYPE_ARRAY:
		return ""
	var u := mix01(seed, x, y, z, 401)
	var acc := 0.0
	for e in list:
		acc += float(e["p"])
		if u < acc:
			return str(e["id"])
	return ""


## Masse eines Fundes [kg] innerhalb der Spanne seiner Art – reine Funktion der Zelle.
static func find_mass_kg(kind: String, seed: int, x: int, y: int, z: int) -> float:
	var k: Dictionary = find_kinds().get(kind, {})
	var r: Array = k.get("mass_kg", [0.1, 0.1])
	return lerpf(float(r[0]), float(r[1]), mix01(seed, x, y, z, 409))


## Klartext eines Geologieworts (Anzeige, Tests).
static func describe(word: int) -> Dictionary:
	return {"rock": "limestone" if (word & 3) == ROCK_LIMESTONE else "stone",
		"cover": ["soil", "sand", "gravel", "clay"][(word >> 2) & 3],
		"top": ["", "sand", "gravel", "clay", "limestone", "ore_rock", "", ""][(word >> 4) & 7],
		"extra": (word >> 7) & 15, "lens_d": (word >> 11) & 7, "lens_t": (word >> 14) & 7,
		"ore_d": (word >> 17) & 15, "ore_t": (word >> 21) & 7, "placer": is_placer(word),
		"deep": (word & BIT_DEEP) != 0, "black_up": (word >> 25) & 3, "deep_up": (word >> 27) & 3}
