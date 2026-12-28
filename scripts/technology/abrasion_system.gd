class_name AbrasionSystem
extends RefCounted
## Alpha 1.8 (Roadmap Muss 2): Materialabtrag als Handlungen – SPIELMODELL nach dem Verschleißgesetz von Archard:
##   abgetragenes Volumen V = c · F · s · Schärfe · f(Härteverhältnis) ÷ Härte des Werkstücks
## F = Andruck des Wesens [N], s = Reibweg [m] (Hubgeschwindigkeit × Zeit). f(r) = clamp((r − r0) ÷ (r1 − r0), 0, 1)
## mit r = Härte des Werkzeugs (bzw. Schleifmittels) ÷ Härte des Werkstücks: Schneiden, Schaben und Bohren brauchen
## ein härteres Werkzeug (r0 = 1), lose Schleifkörner tragen auch bei gleicher Härte langsam ab (r0 < 1).
## Das Werkzeug verschleißt mit dem Kehrwert (V_Werkzeug = V · tool_wear · Härte Werkstück ÷ Härte Werkzeug).
## Vorgänge:
##   cut    Schneiden: Schnitttiefe wächst (Schnittbreite kerf_m); erreicht sie die Dicke, wird das Stück an der Stelle geteilt.
##   scrape Schaben: Oberfläche abtragen (Rinde, Ausdünnen); am Ende eines Stabs entsteht eine Spitze (tip_deg sinkt).
##   drill  Bohren: Drehbewegung mit einer Spitze; Bohrtiefe wächst, bis das Loch durchgeht.
##   grind  Schleifen/Polieren: Reiben auf Sand oder Stein (mit Wasser schneller); Kanten nähern sich dem Schleifwinkel, Politur steigt.
## Abgetragene Masse geht in einen Haufen (Späne, Bohrmehl, Schleifstaub) – Masse bleibt erhalten.
## Werte: data/config/technology.json → abrasion.

const OPS := ["cut", "scrape", "drill", "grind"]
const DEBRIS := {"cut": "Späne", "scrape": "Späne", "drill": "Bohrmehl", "grind": "Schleifstaub"}


static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.tc("abrasion")


static func hardness(mp: MaterialPiece, as_abrasive: bool = false) -> float:
	var m := mp.material()
	if as_abrasive and m.working.has("abrasive_hardness"):
		var ah = m.working["abrasive_hardness"]
		return float(ah.get("value", 0.0)) if ah is Dictionary else float(ah)
	if m.w("hv_gain", 0.0) > 0.0:
		return mp.work_hardness()   # Alpha 1.15: kalt verfestigtes Metall
	var h = m.working.get("hardness", 0.0)
	return float(h.get("value", 0.0)) if h is Dictionary else float(h)


static func ratio_factor(ratio: float, op: String, c: Dictionary) -> float:
	var oc: Dictionary = c.get("ops", {}).get(op, {})
	var r0 := float(oc.get("r0", 1.0))
	var r1 := float(oc.get("r1", 1.5))
	return clampf((ratio - r0) / maxf(1e-6, r1 - r0), 0.0, 1.0)


## Wasser in reach_m (Spalten mit Wassertiefe > 0).
static func water_near(ctx: LifeContext, pos: Vector3, reach_m: float) -> bool:
	if ctx.nav == null or ctx.nav.world == null or ctx.nav.world.water == null:
		return false
	var col := ctx.nav.world_to_col(pos)
	var r := int(ceil(reach_m / maxf(0.01, ctx.nav.cell)))
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var c := col + Vector2i(dx, dz)
			if ctx.nav.in_bounds(c) and ctx.nav.world.water.depth_m(c.x + ctx.nav.w * c.y) > 0.0:
				return true
	return false


## Schärfe des Werkzeugs für den Vorgang (0..1) – aus der Geometrie (LithicForm), nicht aus einem Namen.
static func tool_sharpness(tool: MaterialPiece, op: String, ctx: LifeContext) -> Dictionary:
	if op == "grind":
		return {"ok": true, "s": 1.0, "why": "Schleifmittel"}
	var want: String = {"cut": "schneiden", "scrape": "schaben", "drill": "bohren"}[op]
	var best := 0.0
	var why := ""
	for f in LithicForm.functions(tool, ctx):
		if str(f["function"]) == want or (op == "scrape" and str(f["function"]) == "schneiden"):
			var s := 1.0
			if int(f["edge"]) >= 0 and str(f["function"]) == "schaben":
				# Alpha 1.9: ein Kratzer schabt mit einer steilen retuschierten Kante – Güte nach dem Winkel um 70° (nicht nach der Schärfe)
				s = clampf(1.0 - absf(float(tool.lithic["edges"][int(f["edge"])]["angle_deg"]) - 70.0) / 40.0, 0.1, 1.0)
			elif int(f["edge"]) >= 0:
				s = LithicForm.sharpness(float(tool.lithic["edges"][int(f["edge"])]["angle_deg"]))
				if op == "scrape" and str(f["function"]) == "schneiden":
					s *= float(cfg(ctx).get("scrape_with_cutting_edge", 0.5))   # dünne Schneide schabt schlechter und bricht aus
			else:
				s = 1.0 - float(tool.lithic.get("tip_deg", 90.0)) / 90.0
			if s > best:
				best = s
				why = str(f["why"])
	if best <= 0.0:
		return {"ok": false, "s": 0.0, "why": "das Werkzeug hat keine Geometrie für „%s“" % want}
	return {"ok": true, "s": best, "why": why}


## Ein Arbeitsschritt von dt Sekunden. Rückgabe {"ok", "removed_kg", "done", "message", ...}.
## force_n: Andruck; params: {"pos": 0..1 (Schnittstelle), "end": bool (Schaben am Ende), "edge": int, "water": bool}.
static func work(ctx: LifeContext, op: String, tool: MaterialPiece, piece: MaterialPiece, dt: float, force_n: float, params: Dictionary = {}, actor: int = 0) -> Dictionary:
	if not op in OPS:
		return {"ok": false, "message": "unbekannter Vorgang „%s“" % op}
	if tool == null or piece == null or tool == piece:
		return {"ok": false, "message": "Werkzeug und Werkstück nötig"}
	var c := cfg(ctx)
	var ts := tool_sharpness(tool, op, ctx)
	if not ts["ok"]:
		return {"ok": false, "message": str(ts["why"])}
	var h_tool := hardness(tool, op == "grind")
	var h_work := maxf(0.05, hardness(piece))
	var ratio := h_tool / h_work
	var f := ratio_factor(ratio, op, c)
	if f <= 0.0:
		return {"ok": false, "message": "kein Abtrag: Werkzeug (Härte %.1f) nicht härter als das Werkstück (%.1f)" % [h_tool, h_work], "ratio": ratio}
	var oc: Dictionary = c.get("ops", {}).get(op, {})
	var water := bool(params.get("water", false)) and water_near(ctx, piece.position, float(c.get("water_reach_m", 2.0)))
	var s_m := float(oc.get("stroke_m_s", 0.3)) * dt
	var v := float(oc.get("c", 4.4e-9)) * force_n * s_m * float(ts["s"]) * f / h_work
	if water and op == "grind":
		v *= float(c.get("water_factor", 1.5))
	var kg := minf(v * piece.material().density, piece.mass_kg * 0.5)
	if kg <= 0.0:
		return {"ok": true, "removed_kg": 0.0, "done": false, "message": "kein Abtrag"}
	var res := {"ok": true, "removed_kg": kg, "done": false, "ratio": ratio, "water": water}
	var pig := ExpressionSystem.pigment_color(ctx, piece) if op == "grind" else ""
	var debris := _debris(ctx, piece, str(ctx.tc("expression").get("powder_label", "Farbpulver")) if pig != "" else str(DEBRIS[op]))
	if pig != "":
		debris.lithic = {"kind": "pigment", "color": pig}
	var de := piece.thermal_energy_j * kg / piece.mass_kg
	piece.mass_kg -= kg
	piece.thermal_energy_j -= de
	debris.mass_kg += kg
	debris.thermal_energy_j += de
	debris.rescale_to_mass()
	if debris.id == 0:
		debris.id = ConstructionSystem.add_piece(ctx, debris)
	# Werkzeugverschleiß (Kante wird stumpfer: Winkel steigt)
	if op != "grind" and not tool.lithic.is_empty():
		var tw := v * float(c.get("tool_wear", 0.05)) * h_work / maxf(0.05, h_tool)
		tool.wear = clampf(tool.wear + tw / maxf(1e-9, tool.shape_volume_m3()), 0.0, 1.0)
		var ei := int(params.get("tool_edge", -1))
		for e in tool.lithic.get("edges", []):
			if ei < 0 or e == tool.lithic["edges"][ei]:
				e["angle_deg"] = float(e["angle_deg"]) + tw * float(c.get("dull_deg_per_m3", 2.0e6))   # nicht runden: kleine Schritte summieren sich
	var w: Dictionary = piece.lithic if not piece.lithic.is_empty() else {"kind": "worked"}
	match op:
		"cut":
			var thick := minf(piece.dims_m.y, piece.dims_m.z) if piece.shape in ["rod", "block", "bundle"] else piece.size_m
			var kerf := float(c.get("kerf_m", 0.002))
			var area := kerf * maxf(1e-4, maxf(piece.dims_m.y, piece.dims_m.z))
			w["cut_depth_m"] = float(w.get("cut_depth_m", 0.0)) + v / area
			w["cut_pos"] = float(params.get("pos", 0.5))
			res["depth_m"] = w["cut_depth_m"]
			piece.lithic = w
			if float(w["cut_depth_m"]) >= thick:
				w.erase("cut_depth_m")
				var sp := split_piece(ctx, piece, clampf(float(params.get("pos", 0.5)), 0.05, 0.95))
				res["done"] = true
				res["split"] = sp
				res["message"] = "durchgeschnitten" if sp.get("ok", false) else "Schnitt durch, Teilen fehlgeschlagen: %s" % str(sp.get("message", ""))
				return _after(ctx, piece, res, op, actor)
			res["message"] = "Schnitttiefe %.1f von %.1f mm" % [float(w["cut_depth_m"]) * 1000.0, thick * 1000.0]
		"scrape":
			piece.lithic = w
			if bool(params.get("end", false)) and piece.shape == "rod":
				var tip := float(w.get("tip_deg", 180.0))
				w["tip_deg"] = maxf(float(oc.get("tip_min_deg", 25.0)), tip - kg / maxf(1e-9, piece.mass_kg) * float(oc.get("tip_deg_per_frac", 900.0)))
				res["tip_deg"] = w["tip_deg"]
				res["message"] = "Spitze %.0f°" % float(w["tip_deg"])
			else:
				w["scraped_kg"] = float(w.get("scraped_kg", 0.0)) + kg
				res["message"] = "abgeschabt %.1f g" % (float(w["scraped_kg"]) * 1000.0)
			piece.rescale_to_mass()
		"drill":
			var r := float(c.get("drill_radius_m", 0.0025))
			w["hole_depth_m"] = float(w.get("hole_depth_m", 0.0)) + v / (PI * r * r)
			var thick2 := minf(piece.dims_m.x, minf(piece.dims_m.y, piece.dims_m.z))
			res["depth_m"] = w["hole_depth_m"]
			if float(w["hole_depth_m"]) >= thick2:
				w["holes"] = int(w.get("holes", 0)) + 1
				w.erase("hole_depth_m")
				res["done"] = true
				res["message"] = "durchgebohrt (%d Loch/Löcher)" % int(w["holes"])
			else:
				res["message"] = "Bohrtiefe %.1f von %.1f mm" % [float(w["hole_depth_m"]) * 1000.0, thick2 * 1000.0]
			piece.lithic = w
		"grind":
			w["polish"] = clampf(float(w.get("polish", 0.0)) + kg / maxf(1e-9, piece.mass_kg) * float(oc.get("polish_per_frac", 20.0)), 0.0, 1.0)
			var target := float(oc.get("edge_target_deg", 40.0))
			var ei2 := int(params.get("edge", -1))
			var edges: Array = w.get("edges", [])
			if ei2 >= 0 and ei2 < edges.size():
				var e2: Dictionary = edges[ei2]
				var a := float(e2["angle_deg"])
				var step := kg / maxf(1e-9, piece.mass_kg) * float(oc.get("deg_per_frac", 300.0))
				e2["angle_deg"] = a + clampf(target - a, -step, step)
				e2["ground"] = true
				res["angle_deg"] = e2["angle_deg"]
			piece.lithic = w
			piece.rescale_to_mass()
			res["message"] = "geschliffen%s, Politur %.0f %%" % [" mit Wasser" if water else "", float(w["polish"]) * 100.0]
	return _after(ctx, piece, res, op, actor)


## Teilt ein Weltstück an der Stelle frac der Länge (x) in zwei Stücke derselben Form; Masse und Wärmeenergie exakt.
## Rückgabe {"ok", "ids"}.
static func split_piece(ctx: LifeContext, piece: MaterialPiece, frac: float) -> Dictionary:
	if piece.mass_kg * minf(frac, 1.0 - frac) < MaterialProcessSystem.MIN_PART_KG:
		return {"ok": false, "message": "Teilstück zu klein"}
	if piece.assembly_id != 0 and ctx.assemblies.has(piece.assembly_id):
		ConstructionSystem.dissolve(ctx, piece.assembly_id, "Bauteil #%d durchgeschnitten" % piece.id, true)
	var ids: Array = []
	var shares := [frac, 1.0 - frac]
	var carrier := piece.carrier_id
	for i in 2:
		var p := MaterialPiece.new()
		p.bind_material(piece.material())
		p.material_id = piece.material_id
		p.shape = piece.shape
		p.mass_kg = piece.mass_kg * shares[i]
		p.thermal_energy_j = piece.thermal_energy_j * shares[i]
		p.dims_m = Vector3(piece.dims_m.x * shares[i], piece.dims_m.y, piece.dims_m.z)
		p.size_m = maxf(p.dims_m.x, maxf(p.dims_m.y, p.dims_m.z))
		p.position = piece.position + Vector3((float(i) - 0.5) * piece.dims_m.x * 0.6, 0.0, 0.0)
		p.label = "%s (Teil %s)" % [piece.label if piece.label != "" else piece.shape_label(), "A" if i == 0 else "B"]
		p.origin = "schnitt:#%d" % piece.id
		p.parent_ids = [piece.id]
		p.test_equipment = piece.test_equipment
		p.add_history(ctx.now(), "abgeschnitten von #%d (%.3f kg)" % [piece.id, p.mass_kg])
		ids.append(ConstructionSystem.add_piece(ctx, p))
	if carrier != 0:
		var cr := ctx.creature(carrier)
		if cr != null and cr.held_object_id == piece.id:
			cr.held_object_id = 0
			cr.hold_mode = ""
			cr.hold_side = ""
	if ctx.writing != null:
		ctx.writing.docs.on_split(piece.id, ids, shares)          # Alpha 1.16: Schrift bleibt auf dem Teil, auf dem sie steht
	StorageSystem.forget_piece(ctx, piece.id)
	StructureSystem.forget_piece(ctx, piece.id)
	ConstructionSystem.remove_piece(ctx, piece.id)
	return {"ok": true, "ids": ids}


static func _after(ctx: LifeContext, piece: MaterialPiece, res: Dictionary, op: String, actor: int) -> Dictionary:
	piece.visual_version += 1
	if res.get("done", false):
		ctx.publish({"type": "material_worked", "actor": actor, "target": piece.id, "position": piece.position,
			"consequences": {"op": op, "piece": piece.id, "result": str(res.get("message", ""))}, "visibility_m": 4.0})
	return res


## Haufen desselben Materials mit dieser Bezeichnung in 0,6 m – oder ein neuer (id 0, noch nicht registriert).
static func _debris(ctx: LifeContext, near: MaterialPiece, label: String) -> MaterialPiece:
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.label == label and p.material_id == near.material_id and p.is_free() and ctx.distance_xz(p.position, near.position) <= 0.6:
			return p
	var ch := MaterialPiece.new()
	ch.bind_material(near.material())
	ch.material_id = near.material_id
	ch.shape = "lump"
	ch.label = label
	ch.origin = "abtrag:#%d" % near.id
	ch.parent_ids = [near.id]
	ch.position = near.position + Vector3(0.05, 0.0, -0.05)
	ch.mass_kg = 0.0
	ch.dims_m = Vector3(0.01, 0.01, 0.01)
	ch.size_m = 0.01
	ch.created_t = ctx.now()
	return ch


## Alpha 1.16: Güte einer Schneide oder Spitze zum Ritzen von Zeichen (0 = ungeeignet). Bohrspitze, Schneide oder Schabkante.
static func engrave_sharpness(tool: MaterialPiece, ctx: LifeContext) -> float:
	var best := 0.0
	for op in ["drill", "cut", "scrape"]:
		var ts := tool_sharpness(tool, op, ctx)
		if ts["ok"]:
			best = maxf(best, float(ts["s"]))
	return best


## Alpha 1.16: Rillen ritzen oder gravieren – dasselbe Abtragsgesetz wie beim Schaben (V = c · F · s · Schärfe · f(r) ÷ Härte), aber ohne
## Änderung von Form und Maßen (die Rillen sind Teil der Schrift). Rückgabe {"ok", "v_m3"}.
static func engrave(ctx: LifeContext, tool: MaterialPiece, piece: MaterialPiece, dt: float, force_n: float, _actor: int = 0, sharp: float = -1.0, chips: float = 1.0) -> Dictionary:
	var s := sharp if sharp >= 0.0 else engrave_sharpness(tool, ctx)          # sharp: schon bestimmte Schärfe (1.17: hackende Kante); chips: Späne statt Staub – so viel mehr Holz je Abnutzung
	if s <= 0.0:
		return {"ok": false, "message": "das Werkzeug hat keine Spitze oder Schneide mehr"}
	var c := cfg(ctx)
	var h_tool := hardness(tool)
	var h_work := maxf(0.05, hardness(piece))
	var f := ratio_factor(h_tool / h_work, "scrape", c)
	if f <= 0.0:
		return {"ok": false, "message": "das Werkzeug ist nicht härter als der Träger"}
	var oc: Dictionary = c.get("ops", {}).get("scrape", {})
	var v := float(oc.get("c", 4.4e-9)) * force_n * float(oc.get("stroke_m_s", 0.3)) * dt * s * f / h_work
	var kg := minf(v * chips * piece.material().density, piece.mass_kg * 0.05)
	if kg <= 0.0:
		return {"ok": true, "v_m3": 0.0}
	var debris := _debris(ctx, piece, str(DEBRIS["scrape"]))
	var de := piece.thermal_energy_j * kg / piece.mass_kg
	piece.mass_kg -= kg
	piece.thermal_energy_j -= de
	debris.mass_kg += kg
	debris.thermal_energy_j += de
	debris.rescale_to_mass()
	if debris.id == 0:
		debris.id = ConstructionSystem.add_piece(ctx, debris)
	if not tool.lithic.is_empty():
		var tw := v * float(c.get("tool_wear", 0.05)) * h_work / maxf(0.05, h_tool)
		tool.wear = clampf(tool.wear + tw / maxf(1e-9, tool.shape_volume_m3()), 0.0, 1.0)
		for e in tool.lithic.get("edges", []):
			e["angle_deg"] = float(e["angle_deg"]) + tw * float(c.get("dull_deg_per_m3", 2.0e6))
	return {"ok": true, "v_m3": kg / piece.material().density}
