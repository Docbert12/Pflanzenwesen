class_name TerrainMaterials
extends RefCounted
## Boden-Kennwerte je Blocktyp (Alpha 1.4): Masse je Zelle, Auflockerung beim Abbau, Böschungswinkel, Bindigkeit,
## Festigkeit. Einzige Quelle sind die Materialdateien (`data/materials/*.json`, Abschnitt `ground` und die Dichte) –
## hier steht kein Zahlenwert. Blocktypen ohne Abschnitt `ground` (Holz, Pflanzenfaser, Kupfer) sind kein Boden.
## Modell und Grenzen: docs/terrain.md.

## Zahlenwerte des Abschnitts `ground`; `loose` ist ein Wahrheitswert daneben.
const GROUND_KEYS := ["porosity", "bulking_factor", "friction_angle_deg", "repose_angle_deg", "cohesion_kpa"]

var errors: Array = []
var _type_of: Dictionary = {}       # Material → Blocktyp, zu dem verbautes Schüttgut wird (Erde → „soil“, nicht Gras)
var _by_type: Dictionary = {}       # Blocktyp → {material_id, density, porosity, bulking, friction, repose (NAN = rutscht nicht), cohesion, loose}


## Prüft den Abschnitt `ground` eines Materials mit denselben Regeln wie die übrigen Materialwerte
## (Zahl oder ausdrücklich nicht anwendbar, Referenzwerte mit Quelle). Rückgabe: Fehlertexte.
static func check_ground(mat: MaterialDefinition) -> Array:
	var errs: Array = []
	var g = mat.raw.get("ground", null)
	if typeof(g) != TYPE_DICTIONARY:
		return ["%s: Abschnitt 'ground' fehlt." % mat.id]
	var source_ids: Array = []
	for s in mat.raw.get("sources", []):
		if typeof(s) == TYPE_DICTIONARY and typeof(s.get("id", null)) == TYPE_STRING:
			source_ids.append(s["id"])
	for key in GROUND_KEYS:
		if not g.has(key):
			errs.append("%s: ground.%s fehlt." % [mat.id, key])
			continue
		var r := MaterialRegistry._check_value_entry("ground." + key, g[key], source_ids)
		for e in r["errors"]:
			errs.append("%s: %s" % [mat.id, e])
	if typeof(g.get("loose", null)) != TYPE_BOOL:
		errs.append("%s: ground.loose muss true oder false sein." % mat.id)
	if errs.is_empty():
		var por = g["porosity"]["value"]
		if por == null or float(por) < 0.0 or float(por) >= 1.0:
			errs.append("%s: ground.porosity muss zwischen 0 und 1 liegen." % mat.id)
		var bulk = g["bulking_factor"]["value"]
		if bulk == null or float(bulk) < 0.0:
			errs.append("%s: ground.bulking_factor darf nicht negativ sein." % mat.id)
		var rep = g["repose_angle_deg"]["value"]
		if rep != null and (float(rep) <= 0.0 or float(rep) > 90.0):
			errs.append("%s: ground.repose_angle_deg muss zwischen 0 und 90 liegen." % mat.id)
		if bool(g["loose"]) and rep == null:
			errs.append("%s: loses Material braucht einen Böschungswinkel." % mat.id)
		var coh = g["cohesion_kpa"]["value"]
		if coh == null or float(coh) < 0.0:
			errs.append("%s: ground.cohesion_kpa darf nicht negativ sein." % mat.id)
	return errs


## Auflockerung eines Materials beim Abbau (0 ohne Abschnitt `ground`): Schüttvolumen = Volumen × (1 + Wert).
static func bulking_of(mat: MaterialDefinition) -> float:
	if mat == null:
		return 0.0
	var g = mat.raw.get("ground", null)
	if typeof(g) != TYPE_DICTIONARY or typeof(g.get("bulking_factor", null)) != TYPE_DICTIONARY or g["bulking_factor"].get("value", null) == null:
		return 0.0
	return float(g["bulking_factor"]["value"])


## Böschungswinkel eines Materials [°]; ohne Angabe (festes Gestein → Bruchstein) der Ersatzwert.
static func repose_of(mat: MaterialDefinition, fallback_deg: float) -> float:
	if mat == null:
		return fallback_deg
	var g = mat.raw.get("ground", null)
	if typeof(g) != TYPE_DICTIONARY or typeof(g.get("repose_angle_deg", null)) != TYPE_DICTIONARY or g["repose_angle_deg"].get("value", null) == null:
		return fallback_deg
	return float(g["repose_angle_deg"]["value"])


## Liest die Kennwerte aller festen Blocktypen, deren Material einen Abschnitt `ground` hat.
func setup(palette: VoxelPalette, materials: MaterialRegistry) -> bool:
	errors.clear()
	_by_type.clear()
	_type_of.clear()
	var ids: Array = palette.types.keys()
	ids.sort()
	for t in ids:
		var info: Dictionary = palette.types[t]
		var mid = info.get("material_id", null)
		if typeof(mid) != TYPE_STRING:
			continue
		var mat := materials.get_material(mid)
		if mat == null or typeof(mat.raw.get("ground", null)) != TYPE_DICTIONARY:
			continue
		var errs := check_ground(mat)
		if not errs.is_empty():
			errors.append_array(errs)
			continue
		var g: Dictionary = mat.raw["ground"]
		var rep = g["repose_angle_deg"]["value"]
		_by_type[int(t)] = {"material_id": mid, "density": mat.density, "porosity": float(g["porosity"]["value"]), "bulking": float(g["bulking_factor"]["value"]),
			"friction": float(g["friction_angle_deg"]["value"]), "repose": NAN if rep == null else float(rep), "cohesion": float(g["cohesion_kpa"]["value"]), "loose": bool(g["loose"])}
		# Blocktyp des Materials: der Typ, dessen Schlüssel dem Material gleicht; nur bearbeitbare Typen (kein Grundgestein)
		if bool(info.get("editable", false)) and (not _type_of.has(mid) or str(info.get("key", "")) == mid):
			_type_of[mid] = int(t)
	return errors.is_empty()


## Blocktyp, zu dem Schüttgut dieses Materials verbaut wird (0 = keiner: kein Boden oder Gestein).
func type_of_material(mid: String) -> int:
	return int(_type_of.get(mid, 0))


## Ist der Blocktyp Boden oder Gestein mit Kennwerten?
func has(t: int) -> bool:
	return _by_type.has(t)


func types() -> Array:
	var a: Array = _by_type.keys()
	a.sort()
	return a


func material_id(t: int) -> String:
	return str(_by_type[t]["material_id"]) if _by_type.has(t) else ""


## Masse einer Zelle des gewachsenen Materials [kg] = Zellvolumen × Dichte des Materials.
func cell_mass_kg(t: int, cell_m: float) -> float:
	return float(_by_type[t]["density"]) * cell_m * cell_m * cell_m if _by_type.has(t) else 0.0


## Volumen des Schüttguts aus einer abgebauten Zelle [m³]: beim Abbau lockert das Material auf.
func loose_volume_m3(t: int, cell_m: float) -> float:
	return cell_m * cell_m * cell_m * (1.0 + float(_by_type[t]["bulking"])) if _by_type.has(t) else 0.0


## Schüttdichte des aufgelockerten Materials [kg/m³] – dieselbe Masse im größeren Volumen.
func loose_density(t: int) -> float:
	return float(_by_type[t]["density"]) / (1.0 + float(_by_type[t]["bulking"])) if _by_type.has(t) else 0.0


## Loses Material (Sand, Kies) rutscht schon im gewachsenen Zustand.
func is_loose(t: int) -> bool:
	return _by_type.has(t) and bool(_by_type[t]["loose"])


## Böschungswinkel [°]; NAN = das Material rutscht nicht (festes Gestein).
func repose_deg(t: int) -> float:
	return float(_by_type[t]["repose"]) if _by_type.has(t) else NAN


func cohesion_kpa(t: int) -> float:
	return float(_by_type[t]["cohesion"]) if _by_type.has(t) else 0.0


func friction_deg(t: int) -> float:
	return float(_by_type[t]["friction"]) if _by_type.has(t) else 0.0


func porosity(t: int) -> float:
	return float(_by_type[t]["porosity"]) if _by_type.has(t) else 0.0
