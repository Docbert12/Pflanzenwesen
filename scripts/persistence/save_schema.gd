class_name SaveSchema
extends RefCounted
## Aufbau und Prüfung eines Spielstands (Format siehe docs/save_format.md).
## Datei = Kopfzeile (JSON) + Zeilenumbruch + Nutzdaten (JSON, volle Gleitkommagenauigkeit).
## Die Kopfzeile enthält die SHA-256-Prüfsumme der Nutzdaten → abgeschnittene oder veränderte
## Dateien werden erkannt. Es werden nur Daten gespeichert, keine Node-Referenzen.

const MAGIC := "pflanzenwesen_save"
const FORMAT_VERSION := 6   # 6 = Alpha 1.1 (Kopf + Abschnitte je Modul mit eigener Version + Regionen mit Chunk-Deltas); 1 = v0.3.0 (Prompt 3), 2 = v0.4.0 (Prompt 4: Geist, Soziales, Eingriffe), 3 = v0.5.0 (Prompt 5: Pläne, Gespräche, Hörensagen), 5 = v0.6.1 (Prompt 6B: Lager, Baustellen, Arbeitsketten, Haltemodus)
                            # 4 = v0.6.0 (Prompt 6: Gegenstände mit Wärme, Verbünde, Testheizung, Versuche, Verfahrenswissen)

## Dateien, deren Inhalt die Spieldefinitionen bildet. Jede Änderung → Spielstand wird abgewiesen
## (strenge Strategie, siehe docs/save_format.md). implementation_status.json ist nur
## beschreibend und gehört nicht dazu; _manifest.json enthält Importzeitstempel.
const DEFINITION_DIRS := ["res://data/generated/excel", "res://data/materials", "res://data/maps"]
const DEFINITION_FILES := ["res://data/config/life.json", "res://data/config/mind.json", "res://data/config/world.json", "res://data/config/voxel_palette.json",
	"res://data/config/creature_defaults.json", "res://data/config/material_mapping.json", "res://data/settings/simulation.json",
	"res://data/config/technology.json", "res://data/config/climate.json", "res://data/config/ecology.json",
	"res://data/config/life_tree.json", "res://data/config/genetics.json", "res://data/config/chronicle.json",
	"res://data/config/animals.json", "res://data/config/husbandry.json", "res://data/config/agriculture.json", "res://data/config/settlement.json", "res://data/config/fire.json",
	"res://data/config/ceramics.json", "res://data/config/metallurgy.json"]   # climate.json seit Alpha 1.3, ecology.json seit 1.5, life_tree.json 1.6, genetics.json 1.7, chronicle.json 1.8, animals.json 1.9, fire.json 1.10, husbandry.json und agriculture.json 1.11, settlement.json 1.12, ceramics.json 1.13, metallurgy.json 1.15
const EXCLUDED := ["_manifest.json"]

const REQUIRED := {"format_version": TYPE_FLOAT, "game_version": TYPE_STRING, "definitions": TYPE_DICTIONARY, "simulation": TYPE_DICTIONARY,
	"world": TYPE_DICTIONARY, "world_objects": TYPE_DICTIONARY, "foods": TYPE_ARRAY, "items": TYPE_ARRAY, "creatures": TYPE_ARRAY,
	"actions": TYPE_DICTIONARY, "ledger": TYPE_DICTIONARY, "social": TYPE_DICTIONARY, "interventions": TYPE_DICTIONARY,
	"material_pieces": TYPE_ARRAY, "communication": TYPE_DICTIONARY, "assemblies": TYPE_ARRAY, "heaters": TYPE_ARRAY,
	"experiments": TYPE_DICTIONARY, "thermal": TYPE_DICTIONARY, "storages": TYPE_ARRAY, "structures": TYPE_ARRAY, "work": TYPE_DICTIONARY}


## Pflichtteile eines Format-6-Dokuments. Die Abschnitte der Module prüft das ModuleRegistry.
const REQUIRED_META := ["game_version", "definitions", "map_id", "seed"]
const REQUIRED_SECTIONS := ["core", "actors", "actions", "ecology.food", "technology", "settlement", "work", "social", "god", "communication"]
const REQUIRED_REGION := ["seed", "base_hash", "chunks", "water_b64", "size", "map_id"]

## Ausgelieferte Definitionen je Alpha-Version (Format 6). Ein Spielstand mit einem dieser Fingerabdrücke
## darf geladen werden, auch wenn die aktuellen Definitionen neuer sind: die Abschnitte der Module werden
## dann je Modul angehoben (SimModule.migrate_section). Unbekannte Fingerabdrücke = veränderte
## Definitionen → Abweisung. Der Eintrag der aktuellen Version wird beim Abschluss der Version gesetzt.
const SHIPPED_DEFINITIONS := {
	"v0.6.1": "011a6f986667927a42a7b454e6d747ff04089272d0390f3b71f53380bd433c0c",   # über Migration 5→6
	"alpha-1.1": "78c0cbf4e6420ce4d4b3a1ee3459810c3d36aaec1e022ffa27ffeceeeec69063",
	# Alpha 1.2 ausgeliefert 04.12.2026 (Plan E10, Q6): endgültiger Fingerabdruck.
	"alpha-1.2": "0d52dc9ae14c16458f53fe17e72c7ed196a26a05b99b90b9115c179fb5ec61a0",
	# Alpha 1.3 ausgeliefert 19.12.2026 (Commit 6f5ac4a): endgültiger Fingerabdruck.
	"alpha-1.3": "4b746473db9916c06ab4847929dc6fa3bfe1d3282f73368d4cdf4721db5094d8",
	# Alpha 1.4 ausgeliefert 20.12.2026 (Commit 1e9dd7e): endgültiger Fingerabdruck.
	"alpha-1.4": "cf43221d9025aaecad4bc26f4da97802115e0b919ed1795c9cdc36f00ffb7c92",
	# Alpha 1.5 ausgeliefert 20.12.2026 (Commit 651918f): endgültiger Fingerabdruck.
	"alpha-1.5": "b37381da7242dd758932c3b1345d4c189c928a58f7c6a5970823aa72580e815f",
	# Alpha 1.5.1 ausgeliefert 23.12.2026: endgültiger Fingerabdruck.
	"alpha-1.5.1": "0496893faa55b4187b60623511cc07dbf28927e06f8b2f2f845687a78c8e4964",
	# Alpha 1.6 ausgeliefert 23.12.2026: endgültiger Fingerabdruck.
	"alpha-1.6": "6999af56c747f1e96e84e224f3b7836136a5554fb2fbc100f25e6de1ae296f23",
	# Alpha 1.7 ausgeliefert 23.12.2026: endgültiger Fingerabdruck.
	"alpha-1.7": "850a32ded8d3868868bb42b63d78c4f9b5625d1ea30b3601dc0807d32dd6c831",
	# Alpha 1.8 ausgeliefert 23.12.2026: endgültiger Fingerabdruck.
	"alpha-1.8": "5e72c5dc14d3e0a51add69c959394fa9bfe4e0a8c063d76e44edfd2cca54f470",
	# Alpha 1.9 ausgeliefert 29.12.2026: endgültiger Fingerabdruck.
	"alpha-1.9": "4b4edd212baac8c8583325c0f535b2569e8faad5a05aee5267fecfd1864ccd1a",
	# Alpha 1.10 (Arbeitsstand; wird bei der Lieferung endgültig gesetzt).
	"alpha-1.10": "bf14ff2ebe5f177de291ff1450c7ee75affecf02185a9e28dbf80394b092170b",
	# Alpha 1.11 (Arbeitsstand; wird bei der Lieferung endgültig gesetzt).
	"alpha-1.11": "a51f5ffd6531dc1b6039f13bc456e9d69398ed2b45fcdf10ef41c0194f4d89e5",
	# Alpha 1.12 (Arbeitsstand; wird bei der Lieferung endgültig gesetzt).
	"alpha-1.12": "0475f7f74b2403473028580b4cd5cd2ecebee865614c36f2496ff29c18317a5e",
	# Alpha 1.13 (Arbeitsstand; wird bei der Lieferung endgültig gesetzt).
	"alpha-1.13": "17631358aab07b988f338a7a1450384b13a5bae7416dcb309ae21b2c15507418",
	# Alpha 1.14 (Arbeitsstand; wird bei der Lieferung endgültig gesetzt).
	"alpha-1.14": "ad42cda94973073770de0a871016ac70af60f4be1f5aca7af94bff2ede277b0c",
	# Alpha 1.15 (Arbeitsstand; wird bei der Lieferung endgültig gesetzt).
	"alpha-1.15": "dda28de4c356f5ecf8c4f315d2c18de4a82a1f3f705d2b0a624ab13957d66018",
}


## Alpha-Version zu einem ausgelieferten Fingerabdruck ("" = unbekannt).
static func shipped_version_of(hash: String) -> String:
	for v in SHIPPED_DEFINITIONS:
		if str(SHIPPED_DEFINITIONS[v]) == hash:
			return str(v)
	return ""


## Prüfung eines Format-6-Dokuments (Aufbau und Pflichtteile). Leere Liste = in Ordnung.
static func validate_document(p) -> Array:
	var errs: Array = []
	if typeof(p) != TYPE_DICTIONARY:
		return ["Nutzdaten sind kein JSON-Objekt."]
	for k in ["meta", "modules", "regions"]:
		if typeof(p.get(k, null)) != TYPE_DICTIONARY:
			errs.append("Pflichtfeld '%s' fehlt." % k)
	if not errs.is_empty():
		return errs
	for k in REQUIRED_META:
		if not p["meta"].has(k):
			errs.append("meta.%s fehlt." % k)
	if typeof(p["meta"].get("definitions", null)) != TYPE_DICTIONARY:
		errs.append("meta.definitions fehlt.")
	for k in REQUIRED_SECTIONS:
		if typeof(p["modules"].get(k, null)) != TYPE_DICTIONARY:
			errs.append("Abschnitt '%s' fehlt." % k)
	var region = p["regions"].get(RegionStore.MAIN, null)
	if typeof(region) != TYPE_DICTIONARY:
		errs.append("Region '%s' fehlt." % RegionStore.MAIN)
	else:
		for k in REQUIRED_REGION:
			if not region.has(k):
				errs.append("Region: %s fehlt." % k)
	if not errs.is_empty():
		return errs
	if typeof(p["modules"]["actors"].get("creatures", null)) != TYPE_ARRAY:
		errs.append("Pflichtfeld 'creatures' fehlt.")
		return errs
	for c in p["modules"]["actors"]["creatures"]:
		if typeof(c) != TYPE_DICTIONARY or not c.has("id") or not c.has("plan") or not c.has("metabolism"):
			errs.append("Ungültiger Wesen-Eintrag.")
			break
		if typeof(c.get("mind", null)) != TYPE_DICTIONARY or not c["mind"].has("personality"):
			errs.append("Wesen #%s: Geistesdaten (Persönlichkeit, Erinnerungen …) fehlen." % str(c.get("id", "?")))
			break
		if typeof(c["mind"].get("ai", null)) != TYPE_DICTIONARY:
			errs.append("Wesen #%s: Plan-/Gesprächsdaten fehlen." % str(c.get("id", "?")))
			break
	for f in p["modules"]["ecology.food"].get("foods", []):
		if typeof(f) != TYPE_DICTIONARY or float(f.get("amount_kg", -1.0)) < 0.0:
			errs.append("Ungültiger Nahrungseintrag (Menge negativ oder fehlend).")
			break
	return errs


## Fingerabdruck aller Definitionsdateien: {"hash": Gesamt-SHA-256, "files": {Pfad: SHA-256}}
static func definitions_fingerprint() -> Dictionary:
	var paths: Array = DEFINITION_FILES.duplicate()
	for dir in DEFINITION_DIRS:
		var da := DirAccess.open(dir)
		if da == null:
			continue
		for f in da.get_files():
			if f.ends_with(".json") and not f in EXCLUDED:
				paths.append(dir + "/" + f)
	paths.sort()
	var files := {}
	var total := HashingContext.new()
	total.start(HashingContext.HASH_SHA256)
	for p in paths:
		var bytes := FileAccess.get_file_as_bytes(p)
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		h.update(bytes)
		var hex := h.finish().hex_encode()
		files[p] = hex
		total.update((p + ":" + hex + "\n").to_utf8_buffer())
	return {"hash": total.finish().hex_encode(), "files": files}


## Unterschiede zweier Fingerabdrücke als lesbare Liste.
static func definition_changes(saved: Dictionary, current: Dictionary) -> Array:
	var out: Array = []
	var a: Dictionary = saved.get("files", {})
	var b: Dictionary = current.get("files", {})
	for p in a:
		if not b.has(p):
			out.append("entfernt: " + p)
		elif a[p] != b[p]:
			out.append("geändert: " + p)
	for p in b:
		if not a.has(p):
			out.append("neu: " + p)
	return out


static func sha256_text(s: String) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(s.to_utf8_buffer())
	return h.finish().hex_encode()


## Grundprüfung flacher Nutzdaten bis Format 5 (Pflichtfelder und Typen); die Migration 5→6 prüft damit
## ihren Eingang. Leere Liste = in Ordnung.
static func validate(p) -> Array:
	var errs: Array = []
	if typeof(p) != TYPE_DICTIONARY:
		return ["Nutzdaten sind kein JSON-Objekt."]
	for k in REQUIRED:
		if not p.has(k):
			errs.append("Pflichtfeld '%s' fehlt." % k)
		elif typeof(p[k]) != REQUIRED[k] and not (REQUIRED[k] == TYPE_FLOAT and typeof(p[k]) == TYPE_INT):
			errs.append("Feld '%s' hat falschen Typ." % k)
	if not errs.is_empty():
		return errs
	for k in ["seed", "base_hash", "terrain_diff", "water_b64"]:
		if not p["world"].has(k):
			errs.append("world.%s fehlt." % k)
	for k in ["time_s", "tick_count", "registry_next_id", "sim_rng", "food_rng"]:
		if not p["simulation"].has(k):
			errs.append("simulation.%s fehlt." % k)
	for c in p["creatures"]:
		if typeof(c) != TYPE_DICTIONARY or not c.has("id") or not c.has("plan") or not c.has("metabolism"):
			errs.append("Ungültiger Wesen-Eintrag.")
			break
		if typeof(c.get("mind", null)) != TYPE_DICTIONARY or not c["mind"].has("personality"):
			errs.append("Wesen #%s: Geistesdaten (Persönlichkeit, Erinnerungen …) fehlen." % str(c.get("id", "?")))
			break
		if typeof(c["mind"].get("ai", null)) != TYPE_DICTIONARY:
			errs.append("Wesen #%s: Plan-/Gesprächsdaten fehlen." % str(c.get("id", "?")))
			break
	for f in p["foods"]:
		if typeof(f) != TYPE_DICTIONARY or float(f.get("amount_kg", -1.0)) < 0.0:
			errs.append("Ungültiger Nahrungseintrag (Menge negativ oder fehlend).")
			break
	return errs
