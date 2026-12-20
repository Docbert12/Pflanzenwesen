class_name KnappingSystem
extends RefCounted
## Alpha 1.8 (Roadmap Muss 1): gezieltes Abschlagen – SPIELMODELL, keine reale Bruchmechanik.
## Ein Schlag trifft eine Schlagfläche eines Kernsteins mit Schlagpunkt (Abstand von der Kante), Schlagwinkel
## (Kantenwinkel der gewählten Schlagfläche) und Schlagenergie. Nur Materialien mit muscheligem Bruch
## (mechanical.fracture_mode = "conchoidal", z. B. Feuerstein) geben gezielte Abschläge; körniges Gestein bricht
## wie bisher unregelmäßig (MaterialProcessSystem.work_piece).
##
## Ergebnis eines gelungenen Schlags: ein **Abschlag** (Form "flake") mit Masse, Länge, Breite, Dicke und Kanten
## (Länge, Kantenwinkel → Schärfe) und der **Kernstein** (leichter, eine Narbe mehr, neue Schlagkante).
## **Retusche**: kleine Abschläge an einer Kante – Masse geht in einen Haufen Absplisse, die Kante wird steiler
## (haltbarer, weniger scharf) und gleichmäßiger; beidseitige Retusche wird vermerkt.
## **Die Geometrie bestimmt die Funktion** (LithicForm), nie ein Name.
## Massen bleiben erhalten: Kern + Abschlag (+ Absplisse) = Masse vorher; die Wärmeenergie wird massenanteilig geteilt.
## Alle Zahlen stehen in data/config/technology.json → knapping (Spielwerte, Annahmen).

const KIND_CORE := "core"
const KIND_FLAKE := "flake"


static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.tc("knapping")


## Bruchart aus der Materialdatei (mechanical.fracture_mode): "conchoidal" (muschelig) oder "irregular" (Vorgabe).
static func fracture_mode(m: MaterialDefinition) -> String:
	if m == null:
		return "irregular"
	var fm = (m.raw.get("mechanical", {}) as Dictionary).get("fracture_mode", {})
	if fm is Dictionary:
		return str(fm.get("value", "irregular"))
	return str(fm) if fm != null else "irregular"


static func is_conchoidal(mp: MaterialPiece) -> bool:
	return mp != null and fracture_mode(mp.material()) == "conchoidal"


## Kernstein-Geometrie anlegen, falls das Stück noch keine hat (erste Untersuchung): Schlagkanten mit Winkeln aus
## dem Startwert des Stücks (eine Knolle hat Kanten mit 60–110°; nur unter 90° lösen sich Abschläge).
static func ensure_core(ctx: LifeContext, mp: MaterialPiece) -> Dictionary:
	if not mp.lithic.is_empty():
		return mp.lithic
	var c := cfg(ctx)
	var rng := RandomNumberGenerator.new()
	rng.seed = mp.id * 104729 + 17
	var edges: Array = []
	var ar: Array = c.get("core_edge_deg", [60.0, 110.0])
	for i in int(c.get("core_edges", 4)):
		edges.append({"angle_deg": snappedf(rng.randf_range(float(ar[0]), float(ar[1])), 0.1), "len_m": snappedf(mp.size_m * rng.randf_range(0.4, 0.9), 0.001), "flakes": 0})
	mp.lithic = {"kind": KIND_CORE, "edges": edges, "scars": 0}
	return mp.lithic


## Schlagenergie eines Schlags mit einem Schlagstein der Masse m [kg] bei Schwunggeschwindigkeit v [m/s]: ½·m·v².
static func strike_energy_j(hammer_kg: float, speed_m_s: float) -> float:
	return 0.5 * hammer_kg * speed_m_s * speed_m_s


## Vorhersage ohne Zustandsänderung (für Versuche und Problemlösen): was passiert bei diesem Schlag?
## Rückgabe {"result": "flake"|"nothing"|"crush"|"shatter"|"irregular", "flake_kg", "angle_deg", "why"}.
static func predict(ctx: LifeContext, core: MaterialPiece, edge_i: int, depth_m: float, energy_j: float) -> Dictionary:
	if not is_conchoidal(core):
		return {"result": "irregular", "flake_kg": 0.0, "why": "%s bricht nicht muschelig – kein gezielter Abschlag" % core.material().display_name}
	var lith := ensure_core(ctx, core)
	var edges: Array = lith.get("edges", [])
	if edge_i < 0 or edge_i >= edges.size():
		return {"result": "nothing", "flake_kg": 0.0, "why": "keine solche Schlagkante"}
	var c := cfg(ctx)
	var th := float(edges[edge_i]["angle_deg"])
	var amax := float(c.get("platform_max_deg", 90.0))
	var amin := float(c.get("platform_min_deg", 45.0))
	if th >= amax:
		return {"result": "nothing", "flake_kg": 0.0, "angle_deg": th, "why": "Kantenwinkel %.0f° – ab %.0f° löst sich kein Abschlag (Kante zuerst zurichten)" % [th, amax]}
	if th < amin:
		return {"result": "crush", "flake_kg": 0.0, "angle_deg": th, "why": "Kantenwinkel %.0f° – die Kante zerbröselt (unter %.0f°)" % [th, amin]}
	var eff := clampf((amax - th) / maxf(1.0, amax - float(c.get("platform_best_deg", 70.0))), 0.0, 1.0)
	var depth := clampf(depth_m, float(c.get("depth_min_m", 0.002)), float(c.get("depth_max_m", 0.03)))
	# nötige Energie wächst mit der Abschlagmasse; Abschlagmasse aus Energie und Tiefe, begrenzt durch den Kern
	var tough := float(core.material().toughness_j_kg) / 20.0        # bezogen auf Stein (20 J/kg)
	var j_per_kg := float(c.get("j_per_kg_flake", 400.0)) * tough
	var want := energy_j * eff / maxf(1e-9, j_per_kg) * (0.5 + depth / 0.01)
	var cap := core.mass_kg * float(c.get("max_flake_frac", 0.35))
	var e_min := float(c.get("energy_min_j", 0.4))
	if energy_j < e_min:
		return {"result": "nothing", "flake_kg": 0.0, "angle_deg": th, "why": "Schlag zu schwach (%.2f J, nötig ab %.2f J)" % [energy_j, e_min]}
	# zu viel Energie für die Kernmasse → der Kern zerspringt
	var shatter_j := float(c.get("shatter_j_per_kg", 120.0)) * core.mass_kg * tough
	if energy_j > shatter_j:
		return {"result": "shatter", "flake_kg": 0.0, "angle_deg": th, "why": "Schlag zu stark für den Kern (%.1f J > %.1f J) – er zerspringt" % [energy_j, shatter_j]}
	var kg := minf(want, cap)
	if kg < float(c.get("flake_min_kg", 0.002)):
		return {"result": "nothing", "flake_kg": kg, "angle_deg": th, "why": "nur Splitter (%.4f kg)" % kg}
	return {"result": "flake", "flake_kg": kg, "angle_deg": th, "depth_m": depth, "eff": eff, "why": "Abschlag %.3f kg (Kantenwinkel %.0f°, Tiefe %.1f mm)" % [kg, th, depth * 1000.0]}


## Schlag ausführen. Rückgabe {"ok", "result", "flake_id", "chips_id", "message", ...}.
static func strike(ctx: LifeContext, core: MaterialPiece, edge_i: int, depth_m: float, energy_j: float, actor: int = 0) -> Dictionary:
	var p := predict(ctx, core, edge_i, depth_m, energy_j)
	match str(p["result"]):
		"irregular":
			return {"ok": true, "result": "irregular", "message": str(p["why"])}
		"nothing", "crush":
			if str(p["result"]) == "crush":
				var e: Dictionary = core.lithic["edges"][edge_i]
				e["angle_deg"] = snappedf(float(e["angle_deg"]) + float(cfg(ctx).get("crush_steepen_deg", 6.0)), 0.1)
			return {"ok": true, "result": str(p["result"]), "message": str(p["why"])}
		"shatter":
			var r := MaterialProcessSystem.fracture_piece(ctx, core)
			r["result"] = "shatter"
			r["message"] = str(p["why"]) + " " + str(r.get("message", ""))
			return r
	var c := cfg(ctx)
	var rng := ctx.rng_streams.stream("knapping")
	var kg := float(p["flake_kg"])
	var m := core.material()
	var depth := float(p["depth_m"])
	# Abschlag-Geometrie: Dicke aus der Schlagtiefe, Fläche aus Masse, Seitenverhältnis gestreut
	var t := clampf(depth * float(c.get("thickness_per_depth", 0.8)) + 0.002, 0.002, 0.03)
	var area := kg / (m.density * t * 0.5)
	var aspect := rng.randf_range(float(c.get("aspect_min", 1.1)), float(c.get("aspect_max", 1.9)))
	var L := sqrt(area * aspect)
	var W := area / L
	var flake := MaterialPiece.new()
	flake.bind_material(m)
	flake.material_id = core.material_id
	flake.shape = "flake"
	flake.dims_m = Vector3(L, t, W)
	flake.size_m = maxf(L, W)
	flake.mass_kg = kg
	flake.thermal_energy_j = core.thermal_energy_j * kg / core.mass_kg
	flake.position = core.position + Vector3(0.08, 0.0, 0.05)
	flake.origin = "abschlag:#%d" % core.id
	flake.parent_ids = [core.id]
	flake.label = "Abschlag"
	var pointed := aspect >= float(c.get("point_aspect", 1.6)) and rng.randf() < 0.6
	flake.lithic = {"kind": KIND_FLAKE, "edges": _flake_edges(L, W, t, c), "tip_deg": snappedf(rad_to_deg(2.0 * atan(0.5 * W / L)), 0.1) if pointed else 0.0,
		"faces": {"A": 0, "B": 0}, "from_core": core.id}
	flake.created_t = ctx.now()
	flake.add_history(ctx.now(), "abgeschlagen von #%d (%.3f kg, Kante %.0f°, %.2f J)" % [core.id, kg, float(p["angle_deg"]), energy_j])
	var fid := ConstructionSystem.add_piece(ctx, flake)
	# Kern: Masse, Energie, Narbe, Schlagkante steiler, neue Kante am Negativ
	core.thermal_energy_j -= flake.thermal_energy_j
	core.mass_kg -= kg
	core.rescale_to_mass()
	var lith: Dictionary = core.lithic
	lith["scars"] = int(lith.get("scars", 0)) + 1
	var e2: Dictionary = lith["edges"][edge_i]
	e2["angle_deg"] = snappedf(float(e2["angle_deg"]) + float(c.get("steepen_per_flake_deg", 3.0)), 0.1)
	e2["flakes"] = int(e2.get("flakes", 0)) + 1
	if (lith["edges"] as Array).size() < int(c.get("core_edges_max", 8)):
		var nr: Array = c.get("scar_edge_deg", [65.0, 85.0])
		(lith["edges"] as Array).append({"angle_deg": snappedf(rng.randf_range(float(nr[0]), float(nr[1])), 0.1), "len_m": snappedf(W, 0.001), "flakes": 0})
	core.add_history(ctx.now(), "Abschlag #%d gelöst (Kern jetzt %.3f kg, %d Narben)" % [fid, core.mass_kg, int(lith["scars"])])
	core.visual_version += 1
	ctx.publish({"type": "flake_struck", "actor": actor, "target": core.id, "position": core.position,
		"consequences": {"core": core.id, "flake": fid, "kg": kg, "angle_deg": float(p["angle_deg"])},
		"visibility_m": float(ctx.tc("teaching").get("demo_visibility_m", 6.0))})
	return {"ok": true, "result": "flake", "flake_id": fid, "flake_kg": kg, "message": "Abschlag #%d: %.3f kg, %s" % [fid, kg, LithicForm.summary(flake)]}


static func _flake_edges(L: float, W: float, t: float, c: Dictionary) -> Array:
	# Seitenkanten laufen zum Rand dünn aus: Kantenwinkel ≈ atan(Dicke / (Anteil der Breite))
	var lat := snappedf(rad_to_deg(atan(t / (float(c.get("edge_taper_frac", 0.3)) * W))), 0.1)
	var dist := snappedf(rad_to_deg(atan(t / (float(c.get("edge_taper_frac", 0.3)) * L))), 0.1)
	return [{"name": "links", "len_m": snappedf(L, 0.0001), "angle_deg": lat, "retouch": 0, "faces": []},
		{"name": "rechts", "len_m": snappedf(L, 0.0001), "angle_deg": lat, "retouch": 0, "faces": []},
		{"name": "Ende", "len_m": snappedf(0.8 * W, 0.0001), "angle_deg": dist, "retouch": 0, "faces": []}]


## Retusche: kleine Abschläge an Kante edge_i von Fläche face ("A"/"B"). Masse geht in einen Haufen Absplisse
## (gleiches Material, in der Nähe; neuer Haufen nur, wenn keiner da ist). Rückgabe {"ok", "message", "chips_id"}.
static func retouch(ctx: LifeContext, piece: MaterialPiece, edge_i: int, face: String, energy_j: float, actor: int = 0) -> Dictionary:
	if not is_conchoidal(piece) or piece.lithic.is_empty():
		return {"ok": false, "message": "Retusche nur an muschelig brechenden Abschlägen oder Kernen."}
	var edges: Array = piece.lithic.get("edges", [])
	if edge_i < 0 or edge_i >= edges.size():
		return {"ok": false, "message": "keine solche Kante"}
	var c := cfg(ctx)
	var e: Dictionary = edges[edge_i]
	var e_min := float(c.get("retouch_min_j", 0.05))
	var e_max := float(c.get("retouch_max_j", 2.0))
	if energy_j < e_min:
		return {"ok": true, "result": "nothing", "message": "Druck zu gering für eine Retusche (%.2f J)." % energy_j}
	if energy_j > e_max and piece.mass_kg < float(c.get("retouch_break_below_kg", 0.05)):
		var r := MaterialProcessSystem.fracture_piece(ctx, piece)
		r["result"] = "broken"
		r["message"] = "Retusche zu heftig – das Stück bricht. " + str(r.get("message", ""))
		return r
	var dm := clampf(energy_j * float(c.get("retouch_kg_per_j", 0.002)), float(c.get("retouch_min_kg", 0.0003)), piece.mass_kg * float(c.get("retouch_max_frac", 0.04)))
	var chips := _chip_pile(ctx, piece)
	var de := piece.thermal_energy_j * dm / piece.mass_kg
	piece.mass_kg -= dm
	piece.thermal_energy_j -= de
	chips.mass_kg += dm
	chips.thermal_energy_j += de
	chips.rescale_to_mass()
	if chips.id == 0:
		chips.id = ConstructionSystem.add_piece(ctx, chips)
	e["angle_deg"] = snappedf(minf(float(c.get("retouch_max_deg", 85.0)), float(e["angle_deg"]) + float(c.get("retouch_steepen_deg", 6.0))), 0.1)
	e["len_m"] = snappedf(maxf(0.0, float(e["len_m"]) * (1.0 - float(c.get("retouch_len_loss", 0.03)))), 0.0001)
	e["retouch"] = int(e.get("retouch", 0)) + 1
	if not face in e["faces"]:
		(e["faces"] as Array).append(face)
	var faces: Dictionary = piece.lithic.get("faces", {"A": 0, "B": 0})
	faces[face] = int(faces.get(face, 0)) + 1
	piece.lithic["faces"] = faces
	piece.rescale_to_mass()
	piece.add_history(ctx.now(), "retuschiert: Kante %s von Fläche %s (−%.4f kg, jetzt %.0f°)" % [str(e["name"]) if e.has("name") else str(edge_i), face, dm, float(e["angle_deg"])])
	ctx.publish({"type": "edge_retouched", "actor": actor, "target": piece.id, "position": piece.position,
		"consequences": {"piece": piece.id, "edge": edge_i, "face": face, "angle_deg": float(e["angle_deg"])}, "visibility_m": 4.0})
	return {"ok": true, "result": "retouched", "chips_id": chips.id, "removed_kg": dm, "message": "Kante retuschiert: jetzt %.0f°, %.1f cm lang" % [float(e["angle_deg"]), float(e["len_m"]) * 100.0]}


## Haufen Absplisse desselben Materials in 0,6 m (oder ein neuer, noch nicht registrierter mit id 0).
static func _chip_pile(ctx: LifeContext, near: MaterialPiece) -> MaterialPiece:
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.label == "Absplisse" and p.material_id == near.material_id and p.is_free() and ctx.distance_xz(p.position, near.position) <= 0.6:
			return p
	var ch := MaterialPiece.new()
	ch.bind_material(near.material())
	ch.material_id = near.material_id
	ch.shape = "lump"
	ch.label = "Absplisse"
	ch.origin = "retusche:#%d" % near.id
	ch.parent_ids = [near.id]
	ch.position = near.position + Vector3(0.05, 0.0, -0.05)
	ch.mass_kg = 0.0
	ch.dims_m = Vector3(0.01, 0.01, 0.01)
	ch.size_m = 0.01
	ch.created_t = ctx.now()
	return ch
