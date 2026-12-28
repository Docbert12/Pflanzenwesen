class_name WorldStore
extends RefCounted
## Alpha 1.17 (Plan W3): Ablage einer Inselwelt. Eine Welt ist ein Ordner:
##   welt.json          Verzeichnis: Name, Startwert, Weltzeit, bespielte Insel, begonnene Inseln (schreibt nur das Spiel selbst)
##   insel_NN.json      Spielstand der Insel NN im Format 6 (schreibt, wer die Insel gerade rechnet)
##   post/reise_*.json  Boote auf See: geschrieben, nachdem die Abfahrtsinsel ohne sie gespeichert ist; gelöscht, nachdem die Ankunftsinsel
##                      mit ihnen gespeichert ist – so geht bei einem Abbruch nichts verloren und nichts entsteht doppelt
##   fern/              Auftrag und Stand der Fernrechnung (FarRunner)
## Jede Datei wird erst vollständig unter einem anderen Namen geschrieben und dann umbenannt.

const ROOT := "user://saves/welten"
const SCHEMA := 1
static var root: String = ROOT          # Tests arbeiten in einem eigenen Ordner


static func dir(slug: String) -> String:
	return root + "/" + slug


static func index_path(slug: String) -> String:
	return dir(slug) + "/welt.json"


static func island_path(slug: String, nr: int) -> String:
	return "%s/insel_%02d.json" % [dir(slug), nr]


static func post_dir(slug: String) -> String:
	return dir(slug) + "/post"


static func far_dir(slug: String) -> String:
	return dir(slug) + "/fern"


static func slugify(p_name: String) -> String:
	var out := ""
	for ch in p_name.strip_edges().to_lower().replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("ß", "ss"):
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	out = out.trim_prefix("_").trim_suffix("_")
	return out.left(40) if out != "" else "welt"


static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string(path))
	return j if typeof(j) == TYPE_DICTIONARY else {}


static func write_json(path: String, d: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var tmp := path + ".neu"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "", true, true))
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


# ── Welten ────────────────────────────────────────

## Neue Welt anlegen (noch ohne begonnene Insel). Gibt es den Ordner schon, bekommt der neue eine Nummer.
static func create(p_name: String, p_seed: int, small: bool = false) -> Dictionary:
	var base := slugify(p_name)
	var slug := base
	var k := 2
	while DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(dir(slug))):
		slug = "%s_%d" % [base, k]
		k += 1
	var d := {"schema": SCHEMA, "slug": slug, "name": p_name.strip_edges() if p_name.strip_edges() != "" else "Welt", "seed": p_seed, "small": small,
		"created": Time.get_datetime_string_from_system(), "played": 0, "time_s": 0.0, "islands": {}}
	if not write_json(index_path(slug), d):
		return {}
	return d


static func load_index(slug: String) -> Dictionary:
	var d := read_json(index_path(slug))
	if d.is_empty() or int(d.get("schema", 0)) != SCHEMA:
		return {}
	d["seed"] = int(d["seed"])
	d["played"] = int(d["played"])
	d["slug"] = slug
	return d


static func save_index(d: Dictionary) -> bool:
	return write_json(index_path(str(d["slug"])), d)


## Alle Welten, zuletzt gespielte zuerst: [{"slug", "name", "seed", "time_s", "islands", "played", "t_file"}].
static func list() -> Array:
	var out: Array = []
	var da := DirAccess.open(root)
	if da == null:
		return out
	for s in da.get_directories():
		var d := load_index(s)
		if d.is_empty():
			continue
		d["t_file"] = FileAccess.get_modified_time(index_path(s))
		out.append(d)
	out.sort_custom(func(a, b): return int(a["t_file"]) > int(b["t_file"]) or int(a["t_file"]) == int(b["t_file"]) and str(a["slug"]) < str(b["slug"]))
	return out


static func map_of(d: Dictionary) -> WorldMap:
	return WorldMap.of(int(d["seed"]), bool(d.get("small", false)))


static func has_island(slug: String, nr: int) -> bool:
	return FileAccess.file_exists(island_path(slug, nr))


# ── Boote auf See ─────────────────────────────────

static func voyage_path(slug: String, id: String) -> String:
	return "%s/reise_%s.json" % [post_dir(slug), id]


static func voyages(slug: String) -> Array:
	var out: Array = []
	var da := DirAccess.open(post_dir(slug))
	if da == null:
		return out
	var fs := da.get_files()
	fs.sort()
	for f in fs:
		if f.begins_with("reise_") and f.ends_with(".json"):
			var v := read_json(post_dir(slug) + "/" + f)
			if not v.is_empty():
				out.append(v)
	return out


static func put_voyage(slug: String, v: Dictionary) -> bool:
	return write_json(voyage_path(slug, str(v["id"])), v)


static func drop_voyage(slug: String, id: String) -> void:
	var p := ProjectSettings.globalize_path(voyage_path(slug, id))
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
