class_name MapTemplate
extends RefCounted
## Kartenvorlage (Alpha 1.1): beschreibt eine spielbare Karte (Region) – Größe, Zellgröße, Startwert,
## Generator und dessen Parameter. Dateien: data/maps/<id>.json (docs/world_expansion.md).
## Die Vorlage „lichtung“ ist die Welt von v0.6.x, unverändert. Neue Vorlagen überschreiben einzelne
## Generatorwerte aus data/config/world.json (`generator_params`); nichts ist im Code fest verdrahtet.

const DIR := "res://data/maps"
const DEFAULT_ID := "lichtung"
const SUPPORTED_SCHEMA := 1
const GENERATORS := ["lichtung_v0", "landschaft_v1"]   # landschaft_v1 (Alpha 1.2): Höhe → Biome → Gewässer → Vegetation je Chunk
## Vorhandene Versionen je Generator. Eine Vorlage oder Region mit einer anderen Version wird abgewiesen,
## nie stillschweigend mit einem anderen Generator neu erzeugt (Weltarchitektur §15).
const GENERATOR_VERSIONS := {"lichtung_v0": [1], "landschaft_v1": [1, 2]}   # landschaft_v1 Version 2 (Alpha 1.4): mit Geologie

var id: String = ""
var name: String = ""
var description: String = ""
var listed: bool = true
var order: int = 100
var cell_size_m: float = 0.5
var size_m := Vector3.ZERO
var size_cells := Vector3i.ZERO
var default_seed: int = 12345
var generator: String = "lichtung_v0"
var generator_version: int = 1
var latitude_deg: float = 50.0
var sea: bool = false
var climate_profile: String = ""     # Alpha 1.3: Klimaprofil (data/config/climate.json); "" = Vorgabeprofil
var climate: Dictionary = {}         # Alpha 1.3: Angabe "climate" der Vorlage (Profil, Überschreibungen)
var geology_profile: String = "keins"   # Alpha 1.4: Geologieprofil (data/config/geology.json)
var geology: Dictionary = {}         # Alpha 1.4: Überschreibungen einzelner Werte des Profils
var terrain_work: bool = true        # Alpha 1.4 (E1): graben Wesen dieser Karte von sich aus? „Lichtung“: nein
var ecology_profile: String = "statisch"   # Alpha 1.5 (E1): „statisch“ (endliche Nahrung wie bis 1.4) oder „kreislauf“
var extra_depth_m: float = 0.0       # Alpha 1.4 (D15): zusätzliche Tiefe für Schwarzstein und Tiefstein (in size_m enthalten)
var base_size_m := Vector3.ZERO      # Größe laut Vorlagendatei, ohne die zusätzliche Tiefe
var raw: Dictionary = {}
var sha256: String = ""
var errors: Array = []


static func path_for(map_id: String) -> String:
	return "%s/%s.json" % [DIR, map_id]


## Alle gültigen Vorlagen, sortiert nach `order`, dann ID. include_hidden: auch nicht gelistete (Tests).
static func list_all(include_hidden: bool = false) -> Array:
	var out: Array = []
	var da := DirAccess.open(DIR)
	if da == null:
		return out
	var files := da.get_files()
	files.sort()
	for f in files:
		if not f.ends_with(".json"):
			continue
		var t := load_id(f.get_basename())
		if t.errors.is_empty() and (t.listed or include_hidden):
			out.append(t)
	out.sort_custom(func(a, b): return a.order < b.order if a.order != b.order else a.id < b.id)
	return out


static func load_id(map_id: String) -> MapTemplate:
	var t := MapTemplate.new()
	t.id = map_id
	# Alpha 1.17: Inseln der Weltkarte stehen in keiner Datei, sie folgen aus Startwert und Nummer in der Kennung
	var wr := WorldMap.template_raw(map_id)
	if not wr.is_empty():
		t.raw = wr
		t.sha256 = SaveSchema.sha256_text(JSON.stringify(wr, "", true, true))
		t._read()
		return t
	var p := path_for(map_id)
	if not FileAccess.file_exists(p):
		t.errors.append("Kartenvorlage '%s' nicht gefunden (%s)." % [map_id, p])
		return t
	var bytes := FileAccess.get_file_as_bytes(p)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	t.sha256 = h.finish().hex_encode()
	var j = JSON.parse_string(bytes.get_string_from_utf8())
	if typeof(j) != TYPE_DICTIONARY:
		t.errors.append("Kartenvorlage '%s': kein gültiges JSON-Objekt." % map_id)
		return t
	t.raw = j
	t._read()
	return t


func _read() -> void:
	if int(raw.get("schema_version", 0)) != SUPPORTED_SCHEMA:
		errors.append("Kartenvorlage '%s': schema_version muss %d sein." % [id, SUPPORTED_SCHEMA])
		return
	if str(raw.get("id", "")) != id:
		errors.append("Kartenvorlage '%s': Feld id ('%s') passt nicht zum Dateinamen." % [id, str(raw.get("id", ""))])
	name = str(raw.get("name", id))
	description = str(raw.get("description", ""))
	listed = bool(raw.get("listed", true))
	order = int(raw.get("order", 100))
	cell_size_m = float(raw.get("cell_size_m", 0.0))
	default_seed = int(raw.get("seed", 12345))
	generator = str(raw.get("generator", ""))
	generator_version = int(raw.get("generator_version", 0))
	latitude_deg = float(raw.get("latitude_deg", 50.0))
	sea = bool(raw.get("sea", false))
	var cl = raw.get("climate", {})
	if typeof(cl) != TYPE_DICTIONARY:
		errors.append("Kartenvorlage '%s': climate muss ein Objekt sein (z. B. {\"profile\": \"jahreslauf\"})." % id)
	else:
		climate = cl
		climate_profile = str(cl.get("profile", ""))
	if cell_size_m <= 0.0:
		errors.append("Kartenvorlage '%s': cell_size_m fehlt oder ist nicht positiv." % id)
		return
	var sm = raw.get("size_m", null)
	if typeof(sm) != TYPE_ARRAY or sm.size() != 3:
		errors.append("Kartenvorlage '%s': size_m muss drei Zahlen enthalten." % id)
		return
	size_m = Vector3(float(sm[0]), float(sm[1]), float(sm[2]))
	for a in 3:
		var n := size_m[a] / cell_size_m
		if n < 8.0 or absf(n - roundf(n)) > 1e-6:
			errors.append("Kartenvorlage '%s': size_m[%d] = %s m ist kein ganzzahliges Vielfaches der Zellgröße (mindestens 8 Zellen)." % [id, a, str(size_m[a])])
			return
		size_cells[a] = int(roundf(n))
	if not generator in GENERATORS:
		errors.append("Kartenvorlage '%s': unbekannter Generator '%s'." % [id, generator])
	if generator_version < 1:
		errors.append("Kartenvorlage '%s': generator_version fehlt." % id)
	elif generator in GENERATORS and not generator_version in GENERATOR_VERSIONS[generator]:
		errors.append("Kartenvorlage '%s': Generator '%s' hat keine Version %d (vorhanden: %s)." % [id, generator, generator_version, str(GENERATOR_VERSIONS[generator])])
	if absf(latitude_deg) > 90.0:
		errors.append("Kartenvorlage '%s': latitude_deg außerhalb −90…90." % id)
	# Alpha 1.4: Geologieprofil und Überschreibungen; Geologie gibt es nur im Generator landschaft_v1 ab Version 2
	geology_profile = str(raw.get("geology_profile", GeologyModel.NONE))
	var go = raw.get("geology", {})
	for e in GeologyModel.check(geology_profile, go):
		errors.append("Kartenvorlage '%s': %s" % [id, e])
	if typeof(go) == TYPE_DICTIONARY:
		geology = go
	if geology_profile != GeologyModel.NONE and (generator != "landschaft_v1" or generator_version < 2):
		errors.append("Kartenvorlage '%s': Geologieprofil '%s' braucht den Generator landschaft_v1 ab Version 2." % [id, geology_profile])
	terrain_work = bool(raw.get("terrain_work", true))
	ecology_profile = str(raw.get("ecology_profile", EcologySystem.STATIC))
	if not ecology_profile in EcologySystem.PROFILES:
		errors.append("Kartenvorlage '%s': unbekanntes Ökosystem-Profil '%s' (vorhanden: %s)." % [id, ecology_profile, ", ".join(EcologySystem.PROFILES)])
	base_size_m = size_m
	_apply_depth()
	if typeof(raw.get("generator_params", {})) != TYPE_DICTIONARY:
		errors.append("Kartenvorlage '%s': generator_params muss ein Objekt sein." % id)


## Weltkonfiguration für VoxelWorld/WorldGenerator: Grundwerte aus data/config/world.json, überschrieben
## durch die Vorlage. Prüft, dass Startgebiet und See in der Karte liegen.
func world_cfg(base: Dictionary) -> Dictionary:
	var cfg := base.duplicate(true)
	var gp: Dictionary = raw.get("generator_params", {})
	for k in gp:
		cfg[k] = gp[k].duplicate(true) if typeof(gp[k]) in [TYPE_DICTIONARY, TYPE_ARRAY] else gp[k]
	cfg["cell_size_m"] = cell_size_m
	cfg["size_cells"] = [size_cells.x, size_cells.y, size_cells.z]
	cfg["map_id"] = id
	cfg["generator"] = generator
	cfg["generator_version"] = generator_version
	if generator != "lichtung_v0":   # lichtung_v0 bleibt bitgleich und liest diese Felder nicht
		cfg["template_biomes"] = raw.get("biomes", {}).duplicate(true)
		cfg["template_start_area"] = raw.get("start_area", {}).duplicate(true)
		# Alpha 1.4: Geologie nur ab Generator-Version 2 – eine Region aus Version 1 bleibt ohne (RegionStore)
		cfg["geology"] = GeologyModel.resolve(geology_profile, geology) if generator_version >= 2 else {}
		if extra_depth_m > 0.0:   # D15: die zusätzliche Tiefe liegt unten – Grundhöhe und Wasserspiegel steigen mit
			var ls: Dictionary = (cfg.get("landscape", {}) as Dictionary).duplicate(true)
			for hk in ["base_m", "water_level_m"]:
				ls[hk] = float(ls.get(hk, LandscapeGenerator.DEFAULTS[hk])) + extra_depth_m
			cfg["landscape"] = ls
	return cfg


func check_cfg(cfg: Dictionary) -> Array:
	var errs: Array = []
	if generator == "landschaft_v1":
		return _check_landscape(cfg)
	for key in ["start_area", "lake"]:
		var c: Array = cfg.get(key, {}).get("center", [])
		if c.size() != 2 or float(c[0]) < 1 or float(c[1]) < 1 or float(c[0]) >= size_cells.x - 1 or float(c[1]) >= size_cells.z - 1:
			errs.append("Kartenvorlage '%s': %s.center liegt nicht in der Karte (%d × %d Spalten)." % [id, key, size_cells.x, size_cells.z])
	for key in ["base_height_cells", "water_level_cells"]:
		if int(cfg.get(key, 0)) >= size_cells.y - 3:
			errs.append("Kartenvorlage '%s': %s passt nicht in die Kartenhöhe (%d Zellen)." % [id, key, size_cells.y])
	return errs


func _check_landscape(cfg: Dictionary) -> Array:
	var errs: Array = []
	var p := LandscapeGenerator.params(cfg)
	var cell := cell_size_m
	if float(p["water_level_m"]) / cell >= size_cells.y - 3 or float(p["base_m"]) / cell >= size_cells.y - 3:
		errs.append("Kartenvorlage '%s': Wasserspiegel oder Grundhöhe passt nicht in die Kartenhöhe (%.1f m)." % [id, size_m.y])
	var known := {}
	for d in LandscapeGenerator.load_biome_defs():
		known[str(d.get("name", ""))] = true
	var shares: Dictionary = raw.get("biomes", {})
	for b in shares:
		if not known.has(str(b)):
			errs.append("Kartenvorlage '%s': Biom '%s' ist nicht in der Datenbasis (Blatt 10_Biome_Gelände)." % [id, str(b)])
		elif float(shares[b]) < 0.0:
			errs.append("Kartenvorlage '%s': Anteil von Biom '%s' ist negativ." % [id, str(b)])
	var sa: Dictionary = raw.get("start_area", {})
	if float(sa.get("radius_m", 1.0)) <= 0.0 or float(sa.get("radius_m", 1.0)) * 2.0 >= minf(size_m.x, size_m.z):
		errs.append("Kartenvorlage '%s': start_area.radius_m passt nicht in die Karte." % id)
	return errs


## Alpha 1.2 (AP11, M5): dieselbe Vorlage mit anderer Blockgröße (und auf Wunsch anderer Grundfläche) – nur im
## Speicher, für Messungen (Messszene, tools/measure_block_size.gd). Gleiche physische Größe, gleicher Startwert,
## gleiche Generatorwerte in Metern. Nur für landschaft_v1: lichtung_v0 rechnet in Zellen und bleibt unverändert.
## Die Variante ist nicht gelistet und als experimentell benannt; ein Spielstand davon ist nicht vorgesehen.
func with_cell_size(cell_m: float, side_m: float = -1.0) -> MapTemplate:
	var t := MapTemplate.new()
	if generator != LandscapeGenerator.ID:
		t.id = id
		t.errors.append("Kartenvorlage '%s': andere Blockgröße nur für den Generator %s (diese Karte: %s)." % [id, LandscapeGenerator.ID, generator])
		return t
	var r: Dictionary = raw.duplicate(true)
	var same := absf(cell_m - cell_size_m) < 1e-9 and side_m <= 0.0
	r["id"] = id if same else "%s__%s_m" % [id, str(cell_m).replace(".", "_")]
	r["listed"] = false if not same else listed
	r["cell_size_m"] = cell_m
	if side_m > 0.0:
		r["size_m"] = [side_m, base_size_m.y, side_m]   # Höhe der Vorlagendatei; die zusätzliche Tiefe (D15) kommt beim Lesen dazu
	if not same:
		r["name"] = "%s – Blockgröße %s m (Messung, experimentell)" % [name, MapPreview._num(cell_m, 2)]
	t.id = str(r["id"])
	t.raw = r
	t.sha256 = sha256
	t._read()
	return t


## Alpha 1.4: stellt die Vorlage auf eine ältere, noch vorhandene Version ihres Generators um (Laden einer
## Region aus dieser Version). Version 1 von landschaft_v1 kennt keine Geologie.
func use_generator_version(v: int) -> void:
	if not v in GENERATOR_VERSIONS.get(generator, []):
		errors.append("Kartenvorlage '%s': Generator '%s' hat keine Version %d." % [id, generator, v])
		return
	generator_version = v
	if generator == "landschaft_v1" and v < 2:
		geology_profile = GeologyModel.NONE
		geology = {}
	_apply_depth()


## Alpha 1.4 (D15): Karten mit tiefen Schichten sind um `deep.extra_depth_m` des Geologieprofils tiefer. Die
## Tiefe kommt UNTEN dazu: Kartenhöhe, Grundhöhe und Wasserspiegel steigen um denselben Betrag (world_cfg),
## die Oberfläche bleibt dieselbe. Ohne Geologie (Generator-Version 1, Profil „keins“) bleibt die Größe der Datei.
func _apply_depth() -> void:
	extra_depth_m = 0.0
	if base_size_m == Vector3.ZERO or cell_size_m <= 0.0:
		return
	size_m = base_size_m
	if generator == "landschaft_v1" and generator_version >= 2 and geology_profile != GeologyModel.NONE:
		var dp = GeologyModel.resolve(geology_profile, geology).get("deep", {})
		var extra := float(dp.get("extra_depth_m", 0.0)) if typeof(dp) == TYPE_DICTIONARY else 0.0
		var n := extra / cell_size_m
		if extra < 0.0 or absf(n - roundf(n)) > 1e-6:
			errors.append("Kartenvorlage '%s': geology.deep.extra_depth_m = %s m ist kein Vielfaches der Zellgröße." % [id, str(extra)])
		elif typeof(dp) == TYPE_DICTIONARY and float(dp.get("deepstone_m", 0.0)) + float(dp.get("blackstone_m", 0.0)) > extra + 1e-6:
			errors.append("Kartenvorlage '%s': Tiefstein und Schwarzstein (%.1f m) passen nicht in die zusätzliche Tiefe (%.1f m)." % [id, float(dp.get("deepstone_m", 0.0)) + float(dp.get("blackstone_m", 0.0)), extra])
		else:
			extra_depth_m = extra
			size_m.y = base_size_m.y + extra
	for a in 3:
		size_cells[a] = int(roundf(size_m[a] / cell_size_m))


func summary() -> String:
	return "%s – %.0f × %.0f m Fläche, %.0f m hoch, Zellen %.2f m" % [name, size_m.x, size_m.z, size_m.y, cell_size_m]
