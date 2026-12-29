class_name AlloySystem
extends RefCounted
## Alpha 1.15 (Plan V3–V4): Legierungen. Ein Metallstück mit mehreren Metallen trägt seine Massenanteile in
## lithic["alloy"] = {"cu": 0.9, "sn": 0.1}; seine Eigenschaften (Dichte, Wärmekapazität, Schmelzbereich, Härte, Fließspannung,
## Kaltverformbarkeit, Farbe) werden aus den Anteilen berechnet: definition() baut je Zusammensetzung eine eigene, unveränderliche
## MaterialDefinition (zwischengespeichert, auf 0,1 % gerundet) auf Grundlage der Datei data/materials/<legierung>.json.
## Damit rechnen Wärme, Schmelzen, Schlagen und Graben mit denselben Wegen wie bei jedem anderen Stoff (eine Quelle der Wahrheit).
## Kurven und Quellen: data/config/metallurgy.json → alloys.

const CONFIG_PATH := "res://data/config/metallurgy.json"
const ELEMENTS := ["cu", "sn", "zn", "pb", "au", "ag", "fe", "c"]          # Alpha 1.19: Eisen und Kohlenstoff
const ALLOYS := ["bronze", "brass", "solder", "steel", "cast_iron"]

static var _cfg_cache: Dictionary = {}
static var _defs: Dictionary = {}


static func config() -> Dictionary:
	if _cfg_cache.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
		_cfg_cache = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _cfg_cache


static func section(k: String) -> Dictionary:
	var s = config().get(k, {})
	return s if typeof(s) == TYPE_DICTIONARY else {}


static func alloy_cfg(id: String) -> Dictionary:
	var a = section("alloys").get(id, {})
	return a if typeof(a) == TYPE_DICTIONARY else {}


## Metall (Element) zu einem Reinmetall-Material ("" = keines).
static func element_of(material_id: String) -> String:
	for e in ELEMENTS:
		if str((section("elements").get(e, {}) as Dictionary).get("material", "")) == material_id:
			return e
	return ""


static func is_metal(material_id: String) -> bool:
	return element_of(material_id) != "" or not alloy_cfg(material_id).is_empty()


## Massenanteile eines Metallstücks {Element: Anteil}; leer = kein Metall.
static func comp_of(mp: PhysicalObject) -> Dictionary:
	if mp == null:
		return {}
	if mp is MaterialPiece and (mp as MaterialPiece).lithic.has("alloy"):
		return ((mp as MaterialPiece).lithic["alloy"] as Dictionary).duplicate()
	var e := element_of(mp.material_id)
	if e != "":
		return {e: 1.0}
	var ac := alloy_cfg(mp.material_id)
	if not ac.is_empty():
		# Stück ohne eigene Angabe (z. B. vom Göttermenü): Zusammensetzung der Grunddatei
		var w: float = {"bronze": 0.1, "brass": 0.3, "solder": 0.6213, "steel": 0.006, "cast_iron": 0.043}.get(mp.material_id, 0.1)
		return {str(ac["base"]): 1.0 - w, str(ac["with"]): w}
	return {}


static func curve(c: Array, x: float) -> float:
	if c.is_empty():
		return 0.0
	if x <= float(c[0][0]):
		return float(c[0][1])
	for i in range(1, c.size()):
		if x <= float(c[i][0]):
			var x0 := float(c[i - 1][0])
			var x1 := float(c[i][0])
			return lerpf(float(c[i - 1][1]), float(c[i][1]), (x - x0) / maxf(1e-12, x1 - x0))
	return float(c[c.size() - 1][1])


static func _color(c: Array, x: float) -> Color:
	if c.is_empty():
		return Color.WHITE
	for i in range(1, c.size()):
		if x <= float(c[i][0]):
			var x0 := float(c[i - 1][0])
			var x1 := float(c[i][0])
			return Color.html(str(c[i - 1][1])).lerp(Color.html(str(c[i][1])), clampf((x - x0) / maxf(1e-12, x1 - x0), 0.0, 1.0))
	return Color.html(str(c[c.size() - 1][1]))


## Welche Legierung ergibt diese Zusammensetzung? {"id", "x"} – id = Material-ID (Reinmetall, wenn alles andere unter 0,5 %),
## "" = keine unterstützte Mischung (z. B. Kupfer mit Blei: mischt sich nicht; Kupfer mit Gold: nicht modelliert).
static func classify(comp: Dictionary) -> Dictionary:
	var top := ""
	var sum := 0.0
	for e in comp:
		sum += float(comp[e])
	if sum <= 0.0:
		return {"id": "", "x": 0.0}
	for e in comp:
		if top == "" or float(comp[e]) > float(comp[top]):
			top = str(e)
	var al := section("alloys")
	# Alpha 1.19: Kohlenstoff wirkt schon in Promille – Eisen ab 0,1 % ist Stahl, ab 2,14 % Gusseisen
	if top == "fe" and float(comp.get("c", 0.0)) > 0.0:
		var cx := float(comp["c"]) / maxf(1e-12, float(comp["fe"]) + float(comp["c"]))
		for fid in ["steel", "cast_iron"]:
			var fc: Dictionary = al.get(fid, {})
			if cx >= float(fc.get("min", 1.0)) and cx < float(fc.get("max", 0.0)) and (float(comp["fe"]) + float(comp["c"])) / sum >= 0.9:
				return {"id": fid, "x": cx}
	if float(comp[top]) / sum >= 0.995:
		return {"id": str((section("elements").get(top, {}) as Dictionary).get("material", "")), "x": 0.0}
	for id in ["bronze", "brass", "solder"]:
		var ac: Dictionary = al.get(id, {})
		var b := float(comp.get(str(ac.get("base", "")), 0.0)) / sum
		var w := float(comp.get(str(ac.get("with", "")), 0.0)) / sum
		# die beiden Metalle machen mindestens 90 % aus; der Rest gilt als Begleitmetall
		if b + w >= 0.9 and w >= float(ac.get("min", 0.01)) and w <= float(ac.get("max", 0.3)):
			return {"id": id, "x": w / (b + w)}
	return {"id": "", "x": 0.0}


## Definition für eine Zusammensetzung (Grunddatei aus dem Register, Werte aus den Kurven).
static func definition(materials: MaterialRegistry, id: String, comp: Dictionary) -> MaterialDefinition:
	var base := materials.get_material(id)
	var ac := alloy_cfg(id)
	if base == null or ac.is_empty() or comp.is_empty():
		return base
	var st := float(ac.get("step", 0.001))
	var key := id
	for e in ELEMENTS:
		if float(comp.get(e, 0.0)) > 0.0:
			key += ("|%s%.3f" if st >= 0.001 else "|%s%.4f") % [e, float(comp[e])]
	if _defs.has(key):
		return _defs[key]
	var bw := float(comp.get(str(ac["base"]), 0.0)) + float(comp.get(str(ac["with"]), 0.0))
	var x := snappedf(float(comp.get(str(ac["with"]), 0.0)) / maxf(1e-9, bw), st)
	var d := MaterialDefinition.new()
	for p in ["id", "description", "model_material", "phase_model", "valid_min_k", "valid_max_k", "emissivity", "fracture_behavior", "toughness_j_kg", "max_fragments",
			"combustible", "decomposition_onset_k", "combustion_simulated", "raw"]:
		d.set(p, base.get(p))
	d.display_name = "%s (%s)" % [str(ac.get("name", base.display_name)), comp_text(comp)]
	var iv := 0.0
	var cp := 0.0
	var lat := 0.0
	var sum := 0.0
	for e in comp:
		var ec: Dictionary = section("elements").get(e, {})
		var f := float(comp[e])
		sum += f
		iv += f / float(ec.get("density", 8000.0))
		cp += f * float(ec.get("cp", 385.0))
		lat += f * float(ec.get("latent", 100000.0))
	d.density = sum / maxf(1e-12, iv)
	d.cp_solid = cp / sum
	d.cp_liquid = cp / sum
	d.latent_heat_fusion = lat / sum
	d.conductivity = base.conductivity
	var tl := curve(ac["liquidus"], x)
	var ts := minf(curve(ac["solidus"], x), tl)
	d.melting_point = ts
	d.melting_range_k = maxf(0.0, tl - ts)
	var hv := curve(ac["hv"], x)
	d.working = base.working.duplicate(true)
	d.working["hardness"] = hv_to_h(hv)
	d.working["hv"] = hv
	d.working["hv_gain"] = curve(ac["hv_gain"], x)
	d.working["flow_stress_mpa"] = 70.0 * hv / 50.0
	d.working["max_cold_strain"] = curve(ac["cold"], x)
	if x >= float(ac.get("brittle_from", 1.0)):
		d.working["plastic"] = 0.0
		d.fracture_behavior = "brittle"
		d.toughness_j_kg = 60.0
		d.max_fragments = 3
	d.color = _color(ac["color"], x)
	d.liquid_color = base.liquid_color
	_defs[key] = d
	return d


## Vickershärte → relative Härte des Spiels (H = h_ref · (HV/hv_ref)^(1/3)).
static func hv_to_h(hv: float) -> float:
	var wc := section("work_hardening")
	return float(wc.get("h_ref", 3.0)) * pow(maxf(0.1, hv) / float(wc.get("hv_ref", 50.0)), 1.0 / 3.0)


static func comp_text(comp: Dictionary) -> String:
	var parts: Array = []
	var ks: Array = comp.keys()
	ks.sort_custom(func(a, b): return float(comp[a]) > float(comp[b]))
	for e in ks:
		if float(comp[e]) >= 0.0005:
			parts.append(("%s %.1f %%" if str(e) != "c" else "%s %.2f %%") % [str((section("elements").get(e, {}) as Dictionary).get("name", e)), float(comp[e]) * 100.0])
	return ", ".join(parts)


## Bindet die berechnete Definition an ein Stück mit lithic.alloy (nach dem Laden, Teilen, Mischen).
static func bind(mp: MaterialPiece, materials: MaterialRegistry) -> void:
	if mp != null and mp.lithic.has("alloy") and materials != null and not alloy_cfg(mp.material_id).is_empty():
		mp.bind_material(definition(materials, mp.material_id, mp.lithic["alloy"]))


## Bindet eine neue Zusammensetzung: Material-ID nach classify, Anteile in lithic.alloy, berechnete Definition. Masse und
## Wärmeenergie bleiben unverändert (die Temperatur folgt aus der Energie). Rückgabe: Material-ID, "" = nicht unterstützt.
static func rebind(ctx: LifeContext, mp: MaterialPiece, comp: Dictionary) -> String:
	var id := str(classify(comp)["id"])
	if id == "":
		return ""
	var n := _norm(comp)
	mp.material_id = id
	var el := element_of(id)
	if el != "":
		mp.bind_material(ctx.sim.materials.get_material(id))
		if n.size() <= 1:   # nur ein Metall; auch Spuren bleiben gebucht (sonst ginge Zink beim langsamen Aufnehmen verloren)
			mp.lithic.erase("alloy")
		else:
			mp.lithic["alloy"] = n   # fast rein (unter 0,5 % Beimengung): Eigenschaften des Reinmetalls, Anteile bleiben gebucht
	else:
		mp.lithic["alloy"] = n
		bind(mp, ctx.sim.materials)
	mp.visual_version += 1
	return id


static func _norm(comp: Dictionary) -> Dictionary:
	var s := 0.0
	for e in comp:
		s += float(comp[e])
	var out := {}
	for e in ELEMENTS:
		if float(comp.get(e, 0.0)) / maxf(1e-12, s) > 1e-7:
			out[e] = snappedf(float(comp[e]) / s, 1e-9)
	return out


## Massen der Metalle in einem Stück {Element: kg}.
static func masses(mp: MaterialPiece) -> Dictionary:
	var out := {}
	var c := comp_of(mp)
	for e in c:
		out[e] = float(c[e]) * mp.mass_kg
	return out


## Zwei flüssige Metalle im selben Behälter mischen (b geht in a auf). Rückgabe {"ok", "id", "message"}.
## Nicht mischbar (Kupfer/Blei) oder nicht modelliert → bleiben getrennt (das schwerere setzt sich unten ab).
static func mix(ctx: LifeContext, a: MaterialPiece, b: MaterialPiece) -> Dictionary:
	if a == null or b == null or a == b:
		return {"ok": false, "message": "zwei Schmelzen nötig"}
	if a.liquid_fraction() < 1.0 - 1e-9 or b.liquid_fraction() < 1.0 - 1e-9:
		return {"ok": false, "message": "nur vollständig flüssige Metalle mischen sich"}
	var ma := masses(a)
	var mb := masses(b)
	if ma.is_empty() or mb.is_empty():
		return {"ok": false, "message": "kein Metall"}
	var comp := ma.duplicate()
	for e in mb:
		comp[e] = float(comp.get(e, 0.0)) + float(mb[e])
	var cl := classify(comp)
	if str(cl["id"]) == "":
		return {"ok": false, "message": "%s und %s mischen sich nicht" % [a.material().display_name, b.material().display_name]}
	var m := a.mass_kg + b.mass_kg
	# adiabatisch: Wärmeenergien addieren sich; die Temperatur folgt aus der Definition der Mischung (Mischungswärme vernachlässigt)
	a.mass_kg = m
	a.thermal_energy_j += b.thermal_energy_j
	if not (b.id in a.parent_ids):
		a.parent_ids.append(b.id)
	StorageSystem.forget_piece(ctx, b.id)
	StructureSystem.forget_piece(ctx, b.id)
	ConstructionSystem.remove_piece(ctx, b.id)
	var id := rebind(ctx, a, comp)
	a.label = a.material().display_name
	a.rescale_to_mass()
	a.add_history(ctx.now(), "Schmelzen gemischt: %s" % comp_text(comp_of(a)))
	return {"ok": true, "id": id, "message": "%s (%s)" % [a.material().display_name, comp_text(comp_of(a))]}


## Gussfehler (Lunker, Gasblasen) 0..1 aus der Zusammensetzung: reines Kupfer gießt sich schlecht, Bronze gut.
static func cast_defect(mp: MaterialPiece) -> float:
	var c := comp_of(mp)
	var cl := classify(c)
	var ac := alloy_cfg(str(cl["id"]))
	if ac.is_empty():
		return 0.3 if str(cl["id"]) == "copper" else 0.08
	return curve(ac.get("cast_defect", []), float(cl["x"]))
