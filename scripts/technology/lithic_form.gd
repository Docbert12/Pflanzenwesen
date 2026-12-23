class_name LithicForm
extends RefCounted
## Alpha 1.8 (Roadmap Muss 1): **die Geometrie bestimmt die Funktion** – aus Kanten (Länge, Winkel, Retusche),
## Spitze, Masse und beidseitiger Bearbeitung eines Steinstücks werden Funktionen abgeleitet. Ein Name („Faustkeil“)
## entscheidet nichts; die Erfindungs-Chronik erkennt Leitlinien-Erfindungen erst an diesen Funktionen und Maßen.
## Schwellen: data/config/technology.json → knapping.functions (Spielwerte).

## Schärfe einer Kante 0..1 aus dem Kantenwinkel (10° = 1, 70° = 0).
static func sharpness(angle_deg: float) -> float:
	return clampf(1.0 - (angle_deg - 10.0) / 60.0, 0.0, 1.0)


static func _fc(ctx: LifeContext) -> Dictionary:
	return ctx.tc("knapping").get("functions", {}) if ctx != null else {}


## Funktionen eines Stücks: [{"function", "quality", "edge", "why"}], beste zuerst.
static func functions(mp: MaterialPiece, ctx: LifeContext = null) -> Array:
	var out: Array = []
	if mp == null or mp.lithic.is_empty():
		return out
	var fc := _fc(ctx)
	# Alpha 1.8 AP3: Schnur und Geflechte – Funktion aus Reißkraft, Hohlraum und Fläche
	match str(mp.lithic.get("kind", "")):
		"cord":
			out.append({"function": "binden", "quality": snappedf(float(mp.lithic.get("break_n", 0.0)) / 100.0, 0.001), "edge": -1, "why": "Schnur %.2f m, hält %.0f N" % [float(mp.lithic.get("length_m", 0.0)), float(mp.lithic.get("break_n", 0.0))]})
			return out
		"basket":
			out.append({"function": "behälter", "quality": snappedf(mp.cavity_m3 * 1000.0, 0.001), "edge": -1, "why": "Hohlraum %.1f l, trägt %.0f N" % [mp.cavity_m3 * 1000.0, float(mp.lithic.get("carry_n", 0.0))]})
			return out
		"mat":
			out.append({"function": "abdecken", "quality": snappedf(float(mp.lithic.get("area_m2", 0.0)), 0.001), "edge": -1, "why": "Matte %.2f m²" % float(mp.lithic.get("area_m2", 0.0))})
			return out
		"net":
			out.append({"function": "fangen", "quality": snappedf(float(mp.lithic.get("area_m2", 0.0)), 0.001), "edge": -1, "why": "Netz %.2f m², Maschen %.0f mm" % [float(mp.lithic.get("area_m2", 0.0)), float(mp.lithic.get("mesh_m", 0.0)) * 1000.0]})
			return out
		"fiber":
			return out
		"garment":
			out.append({"function": "kleiden", "quality": snappedf(float(mp.lithic.get("coverage", 0.0)), 0.001), "edge": -1, "why": "Körperhülle, deckt %.0f %% des Körpers, Dämmung %.3f K·m²/W" % [float(mp.lithic.get("coverage", 0.0)) * 100.0, float(mp.lithic.get("insulation", 0.0))]})
			return out
	var edges: Array = mp.lithic.get("edges", [])
	var cut_len := float(fc.get("cut_min_len_m", 0.03))
	var cut_deg := float(fc.get("cut_max_deg", 45.0))
	var scr_len := float(fc.get("scrape_min_len_m", 0.02))
	var scr_deg: Array = fc.get("scrape_deg", [50.0, 85.0])
	var chop_len := float(fc.get("chop_min_len_m", 0.08))
	var chop_deg: Array = fc.get("chop_deg", [35.0, 75.0])
	var chop_kg: Array = fc.get("chop_kg", [0.15, 2.0])
	if str(mp.lithic.get("kind", "")) == "metallkopf":
		chop_len = float(fc.get("chop_min_len_metal_m", 0.04))   # Alpha 1.15: eine Metallschneide bricht nicht aus, sie darf kürzer sein
	for i in edges.size():
		var e: Dictionary = edges[i]
		var L := float(e["len_m"])
		var a := float(e["angle_deg"])
		if L >= cut_len and a <= cut_deg:
			out.append({"function": "schneiden", "quality": snappedf(L * sharpness(a) * 10.0, 0.001), "edge": i, "why": "Kante %.1f cm, %.0f° (scharf)" % [L * 100.0, a]})
		if L >= scr_len and a >= float(scr_deg[0]) and a <= float(scr_deg[1]) and int(e.get("retouch", 0)) >= int(fc.get("scrape_min_retouch", 2)):
			out.append({"function": "schaben", "quality": snappedf(L * 10.0 * (1.0 - absf(a - 70.0) / 40.0), 0.001), "edge": i, "why": "retuschierte steile Kante %.1f cm, %.0f°" % [L * 100.0, a]})
		if L >= chop_len and a >= float(chop_deg[0]) and a <= float(chop_deg[1]) and mp.mass_kg >= float(chop_kg[0]) and mp.mass_kg <= float(chop_kg[1]):
			out.append({"function": "hacken", "quality": snappedf(L * 5.0 * mp.mass_kg, 0.001), "edge": i, "why": "lange kräftige Kante %.1f cm, %.0f°, %.2f kg" % [L * 100.0, a, mp.mass_kg]})
	var tip := float(mp.lithic.get("tip_deg", 0.0))
	if tip > 0.0 and tip <= float(fc.get("point_max_deg", 60.0)) and mp.size_m >= float(fc.get("point_min_len_m", 0.03)):
		out.append({"function": "stechen", "quality": snappedf((1.0 - tip / 90.0) * mp.size_m * 10.0, 0.001), "edge": -1, "why": "Spitze %.0f°" % tip})
		out.append({"function": "bohren", "quality": snappedf((1.0 - tip / 90.0) * 0.5, 0.001), "edge": -1, "why": "Spitze %.0f° zum Drehen" % tip})
		# Alpha 1.9 (Plan T16): dünne Spitze mit Öhr = Nadel (nähen); kräftige Spitze aus Geweih/Knochen = Picke (picken)
		var dmin := minf(mp.dims_m.y, mp.dims_m.z) if mp.shape == "rod" else mp.size_m
		if int(mp.lithic.get("holes", 0)) >= 1 and dmin <= float(fc.get("needle_max_d_m", 0.006)) and tip <= float(fc.get("needle_max_tip_deg", 35.0)):
			out.append({"function": "nähen", "quality": snappedf((1.0 - tip / 90.0) * (0.006 / maxf(0.001, dmin)), 0.001), "edge": -1, "why": "Nadel: Spitze %.0f°, %.1f mm dünn, mit Öhr" % [tip, dmin * 1000.0]})
		if (mp.material_id in ["antler", "bone"] or AlloySystem.is_metal(mp.material_id)) and mp.mass_kg >= float(fc.get("pick_min_kg", 0.1)) and mp.size_m >= float(fc.get("pick_min_len_m", 0.15)):
			out.append({"function": "picken", "quality": snappedf((1.0 - tip / 90.0) * mp.mass_kg * 2.0, 0.001), "edge": -1, "why": "Picke: Spitze %.0f° an %.2f kg %s" % [tip, mp.mass_kg, mp.material().display_name if AlloySystem.is_metal(mp.material_id) else "Geweih" if mp.material_id == "antler" else "Knochen"]})
	# Alpha 1.9: geschabte Haut und genähte Körperhülle
	if str(mp.lithic.get("part", "")) == "hide" and bool(mp.lithic.get("clean", false)):
		out.append({"function": "haut", "quality": snappedf(mp.mass_kg, 0.001), "edge": -1, "why": "geschabte Haut %.2f m²" % (mp.dims_m.x * mp.dims_m.z)})
	out.sort_custom(func(x, y): return float(x["quality"]) > float(y["quality"]))
	return out


static func can(mp: MaterialPiece, function: String, ctx: LifeContext = null) -> bool:
	for f in functions(mp, ctx):
		if str(f["function"]) == function:
			return true
	return false


## Beidseitig retuschierte Kanten (Retusche von Fläche A und B an derselben Kante).
static func bifacial_edges(mp: MaterialPiece) -> int:
	var n := 0
	for e in mp.lithic.get("edges", []):
		var f: Array = e.get("faces", [])
		if "A" in f and "B" in f:
			n += 1
	return n


## Längste Kante [m] und ihr Winkel.
static func longest_edge(mp: MaterialPiece) -> Dictionary:
	var best := {"len_m": 0.0, "angle_deg": 90.0}
	for e in mp.lithic.get("edges", []):
		if float(e["len_m"]) > float(best["len_m"]):
			best = e
	return best


## Kurzbeschreibung (Inspektor, Meldungen) – nur Messwerte und abgeleitete Funktionen.
static func summary(mp: MaterialPiece, ctx: LifeContext = null) -> String:
	if mp == null or mp.lithic.is_empty():
		return "keine Steinbearbeitung"
	var kind0 := str(mp.lithic.get("kind", ""))
	if kind0 in ["cord", "basket", "mat", "net", "fiber", "worked"]:
		var parts: Array = []
		for f in functions(mp, ctx):
			parts.append("%s (%s)" % [str(f["function"]), str(f["why"])])
		return "%s %.3f kg%s" % [mp.label if mp.label != "" else mp.shape_label(), mp.mass_kg, (", " + "; ".join(parts)) if not parts.is_empty() else ", keine Werkzeugfunktion"]
	var fs: Array = []
	for f in functions(mp, ctx):
		if not str(f["function"]) in fs:
			fs.append(str(f["function"]))
	var le := longest_edge(mp)
	var kind := "Kernstein" if str(mp.lithic.get("kind", "")) == KnappingSystem.KIND_CORE else "Abschlag"
	if kind0 == "metallkopf":
		kind = mp.label   # Alpha 1.15: gegossener Metallkopf
	return "%s %.3f kg, längste Kante %.1f cm bei %.0f°, %s%s" % [kind, mp.mass_kg, float(le["len_m"]) * 100.0, float(le["angle_deg"]),
		("Funktionen: " + ", ".join(fs)) if not fs.is_empty() else "keine Werkzeugfunktion", (", beidseitig retuschiert (%d Kanten)" % bifacial_edges(mp)) if bifacial_edges(mp) > 0 else ""]
