class_name FiberSystem
extends RefCounted
## Alpha 1.8 (Roadmap Muss 3): Fasern, Schnur und Geflechte – SPIELMODELL.
## Fasern gewinnen: von einer lebenden Pflanze mit Fasern (Arten mit "fiber" in ecology.json, z. B. Grasbüschel,
##   Schilf, Wildgetreide-Halme, Weidenruten) wird ein Teil der Blätter bzw. des Holzes genommen – im Ökosystem als
##   Abfuhr gebucht (exported_dm, n_exported; dazu fiber_dm), beide Bilanzen bleiben geschlossen. Das Ergebnis ist ein
##   Faserbündel (plant_fiber) mit Faserqualität.
## Schnur drehen: aus einem Bündel wird eine Schnur (Form "cord") mit Länge, Durchmesser und Reißkraft
##   F = σ · A · Packung · Drall-Wirkungsgrad · Qualität (A aus Masse ÷ Dichte ÷ Länge). Überlast reißt die Schnur.
## Flechten: Korb (Form "basket", Hohlraum aus der Fasermenge), Matte ("mat", Fläche), Netz ("net", Maschenweite).
##   Der Korb ist ein Behälter für Schüttgut und Nahrung (TakeBulkAction füllt einen gehaltenen Korb).
## Werte: data/config/technology.json → fiber (Spielwerte, Annahmen).

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.tc("fiber")


## Faserangaben einer Art ({} = keine Fasern).
static func fiber_of(ctx: LifeContext, species_id: String) -> Dictionary:
	if ctx.ecology == null:
		return {}
	return ctx.ecology.species(species_id).get("fiber", {})


## Fasern von Pflanze pl nehmen (höchstens want_kg Trockenmasse). Rückgabe {"ok", "piece_id", "kg", "message"}.
## Nächste Pflanze im Umkreis r, die mindestens min_kg Fasern hergibt; skip: gerade nicht erreichbare (Creature.unreachable).
static func nearest_plant(ctx: LifeContext, pos: Vector3, r: float, min_kg: float, skip: Dictionary = {}) -> Plant:
	var best: Plant = null
	var bd := r
	for pid in ctx.ecology.plants:
		var pl: Plant = ctx.ecology.plants[pid]
		var d := ctx.distance_xz(pos, pl.position)
		if d >= bd or skip.has(pid):
			continue
		var fb := fiber_of(ctx, pl.species)
		if not fb.is_empty() and float(pl.get(str(fb.get("part", "leaf")))) * float(fb.get("max_frac", 0.5)) >= min_kg:
			bd = d
			best = pl
	return best


static func gather(ctx: LifeContext, pl: Plant, want_kg: float, pos: Vector3, actor: int = 0) -> Dictionary:
	if pl == null or ctx.ecology == null:
		return {"ok": false, "message": "keine Pflanze"}
	var fb := fiber_of(ctx, pl.species)
	if fb.is_empty():
		return {"ok": false, "message": "Pflanze %s hat keine brauchbaren Fasern" % pl.species}
	var part := str(fb.get("part", "leaf"))
	var have := float(pl.get(part))
	var kg := minf(want_kg, have * float(fb.get("max_frac", 0.5)))
	if kg < float(cfg(ctx).get("min_kg", 0.005)):
		return {"ok": false, "message": "zu wenig Fasern an der Pflanze (%.3f kg %s)" % [have, part]}
	var sp: Dictionary = ctx.ecology.species(pl.species)
	var nfrac := float(sp.get("n_frac", {}).get(part, 0.0))
	pl.set(part, have - kg)
	pl.n -= kg * nfrac
	ctx.ecology.book["exported_dm"] += kg
	ctx.ecology.book["n_exported"] += kg * nfrac
	ctx.ecology.book["fiber_dm"] = float(ctx.ecology.book.get("fiber_dm", 0.0)) + kg
	var m := ctx.sim.materials.get_material("plant_fiber")
	var mp := MaterialPiece.new()
	mp.bind_material(m)
	mp.material_id = "plant_fiber"
	mp.shape = "bundle"
	mp.mass_kg = kg
	var v := kg / m.density / float(cfg(ctx).get("bundle_packing", 0.4))
	var L := float(fb.get("length_m", 0.4))
	mp.dims_m = Vector3(L, sqrt(v / L), sqrt(v / L))
	mp.size_m = L
	mp.thermal_energy_j = kg * m.enthalpy_from_temperature(ctx.climate.base_air_c() + 273.15 if ctx.climate != null else 288.15, 0.0)
	mp.position = pos
	mp.label = "Fasern (%s)" % str(fb.get("label", pl.species))
	mp.origin = "faser:%s#%d" % [pl.species, pl.id]
	mp.lithic = {"kind": "fiber", "quality": float(fb.get("quality", 0.5)), "length_m": L, "from": pl.species}
	mp.created_t = ctx.now()
	var id := ConstructionSystem.add_piece(ctx, mp)
	ctx.publish({"type": "fiber_gathered", "actor": actor, "target": 0, "position": pos, "consequences": {"piece": id, "kg": kg, "species": pl.species}, "visibility_m": 4.0})
	return {"ok": true, "piece_id": id, "kg": kg, "message": "%.0f g Fasern von %s" % [kg * 1000.0, str(fb.get("label", pl.species))]}


## Reißkraft [N] einer Schnur der Masse kg, Länge L, Faserqualität q, Drall-Wirkungsgrad tw.
static func break_force_n(ctx: LifeContext, kg: float, length_m: float, q: float, twist: float) -> float:
	var c := cfg(ctx)
	var m := ctx.sim.materials.get_material("plant_fiber")
	var area := kg / m.density / maxf(1e-6, length_m)
	return float(c.get("sigma_pa", 1.0e8)) * area * float(c.get("packing", 0.5)) * twist * q


## Schnur drehen: das ganze Bündel wird zur Schnur mit dem Durchmesser diameter_m (Länge folgt aus Masse und Packung).
## twist 0..1: Sorgfalt des Drehens (Drall-Wirkungsgrad zwischen twist_eff[0] und [1]). Rückgabe {"ok", "piece_id", ...}.
static func twist_cord(ctx: LifeContext, bundle: MaterialPiece, diameter_m: float, twist: float, actor: int = 0) -> Dictionary:
	if bundle == null or bundle.material_id != "plant_fiber":
		return {"ok": false, "message": "Schnur nur aus Pflanzenfasern"}
	var c := cfg(ctx)
	var q := float(bundle.lithic.get("quality", c.get("default_quality", 0.5)))
	var d := clampf(diameter_m, float(c.get("cord_d_min_m", 0.002)), float(c.get("cord_d_max_m", 0.015)))
	var m := bundle.material()
	var area_solid := PI * 0.25 * d * d * float(c.get("packing", 0.5))
	var L := bundle.mass_kg / m.density / area_solid
	var te: Array = c.get("twist_eff", [0.4, 0.8])
	var tw := lerpf(float(te[0]), float(te[1]), clampf(twist, 0.0, 1.0))
	var f := break_force_n(ctx, bundle.mass_kg, L, q, tw)
	bundle.shape = "cord"
	bundle.dims_m = Vector3(L, d, d)
	bundle.size_m = L
	bundle.label = "Schnur"
	bundle.lithic = {"kind": "cord", "quality": q, "twist": snappedf(tw, 0.001), "break_n": snappedf(f, 0.01), "length_m": snappedf(L, 0.0001), "diameter_m": d}
	bundle.add_history(ctx.now(), "zur Schnur gedreht: %.2f m, %.1f mm, hält %.0f N" % [L, d * 1000.0, f])
	bundle.visual_version += 1
	ctx.publish({"type": "cord_twisted", "actor": actor, "target": bundle.id, "position": bundle.position, "consequences": {"piece": bundle.id, "break_n": f, "length_m": L}, "visibility_m": 4.0})
	return {"ok": true, "piece_id": bundle.id, "break_n": f, "length_m": L, "message": "Schnur %.2f m, %.1f mm – hält %.0f N" % [L, d * 1000.0, f]}


## Alpha 1.18: Länge einer Schnur oder eines Seils [m].
static func length_of(mp: MaterialPiece) -> float:
	return float(mp.lithic.get("length_m", mp.dims_m.x)) if mp != null else 0.0


## Alpha 1.18: mehrere Faserbündel zu einem legen (alle verbraucht, Masse und Wärme bleiben) – daraus wird ein langes oder dickes Seil.
static func merge(ctx: LifeContext, parts: Array, pos: Vector3) -> Dictionary:
	var kg := 0.0
	var e := 0.0
	var q := 0.0
	for p in parts:
		var mp := p as MaterialPiece
		if mp == null or mp.material_id != "plant_fiber" or mp.shape != "bundle" or mp.assembly_id != 0 or mp.structure_id != 0:
			return {"ok": false, "message": "nur lose Faserbündel lassen sich zusammenlegen"}
		kg += mp.mass_kg
		e += mp.thermal_energy_j
		q += float(mp.lithic.get("quality", cfg(ctx).get("default_quality", 0.5))) * mp.mass_kg
	if parts.size() < 2:
		return {"ok": false, "message": "zu wenige Bündel"}
	var first := parts[0] as MaterialPiece
	var L := first.dims_m.x
	for i in range(1, parts.size()):
		var old := parts[i] as MaterialPiece
		if old.carrier_id != 0:
			var cr := ctx.creature(old.carrier_id)
			if cr != null and cr.held_object_id == old.id:
				cr.held_object_id = 0
				cr.hold_mode = ""
		StorageSystem.forget_piece(ctx, old.id)
		ConstructionSystem.remove_piece(ctx, old.id)
	first.mass_kg = kg
	first.thermal_energy_j = e
	var side := sqrt(kg / first.material().density / float(cfg(ctx).get("bundle_packing", 0.4)) / maxf(0.05, L))
	first.dims_m = Vector3(L, side, side)
	first.size_m = maxf(L, side)
	first.position = pos
	first.lithic = {"kind": "fiber", "quality": snappedf(q / maxf(1e-9, kg), 0.001), "length_m": L, "from": "zusammengelegt"}
	first.visual_version += 1
	first.add_history(ctx.now(), "%d Faserbündel zusammengelegt (%.0f g)" % [parts.size(), kg * 1000.0])
	return {"ok": true, "piece_id": first.id, "kg": kg, "message": "%.0f g Fasern zusammengelegt" % (kg * 1000.0)}


## Last an eine Schnur hängen: über der Reißkraft reißt sie (zwei Stücke). Rückgabe {"ok", "broken", "message"}.
static func load_cord(ctx: LifeContext, cord: MaterialPiece, force_n: float) -> Dictionary:
	if cord == null or str(cord.lithic.get("kind", "")) != "cord":
		return {"ok": false, "message": "keine Schnur"}
	var fb := float(cord.lithic["break_n"]) * (1.0 - cord.wear)
	if force_n <= fb:
		return {"ok": true, "broken": false, "message": "hält (%.0f von %.0f N)" % [force_n, fb]}
	var sp := AbrasionSystem.split_piece(ctx, cord, 0.5)
	for id in sp.get("ids", []):
		var p: MaterialPiece = ctx.material_pieces[id]
		p.lithic = {"kind": "fiber", "quality": float(cord.lithic.get("quality", 0.5)) * 0.8, "length_m": p.dims_m.x, "from": "gerissene Schnur"}
		p.shape = "bundle"
		p.label = "Faserrest (gerissene Schnur)"
	ctx.publish({"type": "cord_broke", "actor": 0, "target": cord.id, "position": cord.position, "consequences": {"force_n": force_n, "break_n": fb}, "visibility_m": 4.0}, "warning")
	return {"ok": true, "broken": true, "ids": sp.get("ids", []), "message": "gerissen bei %.0f N (hält %.0f N)" % [force_n, fb]}


## Flechten aus mehreren Faser- oder Schnurstücken (alle verbraucht): kind "basket" (Korb), "mat" (Matte), "net" (Netz).
## Masse = Summe; Form und Maße aus der Masse (Korb: Hohlraum je kg, Matte: kg je m², Netz: Maschenweite).
static func weave(ctx: LifeContext, parts: Array, kind: String, pos: Vector3, actor: int = 0) -> Dictionary:
	var c := cfg(ctx)
	var wc: Dictionary = c.get("weave", {}).get(kind, {})
	if wc.is_empty():
		return {"ok": false, "message": "unbekanntes Geflecht „%s“" % kind}
	var kg := 0.0
	var e := 0.0
	var q := 0.0
	var ids: Array = []
	for p in parts:
		var mp: MaterialPiece = p
		if mp == null or mp.material_id != "plant_fiber":
			return {"ok": false, "message": "Flechten nur aus Fasern oder Schnur"}
		kg += mp.mass_kg
		e += mp.thermal_energy_j
		q += float(mp.lithic.get("quality", 0.5)) * mp.mass_kg
		ids.append(mp.id)
	if kg < float(wc.get("min_kg", 0.05)):
		return {"ok": false, "message": "zu wenig Material für ein Geflecht (%.0f g, nötig %.0f g)" % [kg * 1000.0, float(wc.get("min_kg", 0.05)) * 1000.0]}
	q /= maxf(1e-9, kg)
	var m := ctx.sim.materials.get_material("plant_fiber")
	var mp2 := MaterialPiece.new()
	mp2.bind_material(m)
	mp2.material_id = "plant_fiber"
	mp2.mass_kg = kg
	mp2.thermal_energy_j = e
	mp2.position = pos
	mp2.origin = "geflecht"
	mp2.parent_ids = ids.duplicate()
	match kind:
		"basket":
			var cav := kg * float(wc.get("cavity_m3_per_kg", 0.02))
			var side := pow(cav, 1.0 / 3.0) * 1.15
			mp2.shape = "basket"
			mp2.dims_m = Vector3(side, side * 0.8, side)
			mp2.cavity_m3 = cav
			mp2.label = "Korb"
			mp2.lithic = {"kind": "basket", "quality": snappedf(q, 0.001), "cavity_m3": cav, "carry_n": snappedf(float(wc.get("carry_n_per_kg", 600.0)) * kg * q, 0.1)}
		"mat":
			var area := kg / float(wc.get("kg_per_m2", 0.8))
			mp2.shape = "mat"
			mp2.dims_m = Vector3(sqrt(area * 1.5), float(wc.get("thickness_m", 0.008)), area / sqrt(area * 1.5))
			mp2.label = "Matte"
			mp2.lithic = {"kind": "mat", "quality": snappedf(q, 0.001), "area_m2": snappedf(area, 0.0001)}
		"net":
			var area2 := kg / float(wc.get("kg_per_m2", 0.15))
			mp2.shape = "net"
			mp2.dims_m = Vector3(sqrt(area2), 0.01, sqrt(area2))
			mp2.label = "Netz"
			mp2.lithic = {"kind": "net", "quality": snappedf(q, 0.001), "area_m2": snappedf(area2, 0.0001), "mesh_m": float(wc.get("mesh_m", 0.03))}
	mp2.size_m = maxf(mp2.dims_m.x, maxf(mp2.dims_m.y, mp2.dims_m.z))
	mp2.created_t = ctx.now()
	for id in ids:
		var old: MaterialPiece = ctx.material_pieces.get(id, null)
		if old != null and old.carrier_id != 0:
			var cr := ctx.creature(old.carrier_id)
			if cr != null and cr.held_object_id == id:
				cr.held_object_id = 0
				cr.hold_mode = ""
		StorageSystem.forget_piece(ctx, id)
		ConstructionSystem.remove_piece(ctx, id)
	var nid := ConstructionSystem.add_piece(ctx, mp2)
	mp2.add_history(ctx.now(), "geflochten aus %d Teilen (%.0f g)" % [ids.size(), kg * 1000.0])
	ctx.publish({"type": "woven", "actor": actor, "target": nid, "position": pos, "consequences": {"kind": kind, "piece": nid, "kg": kg}, "visibility_m": 5.0})
	return {"ok": true, "piece_id": nid, "kg": kg, "message": "%s geflochten (%.0f g)" % [mp2.label, kg * 1000.0]}


## Inhalt eines Korbs: Stücke mit container_id = Korb.
static func contents(ctx: LifeContext, basket: MaterialPiece) -> Array:
	var out: Array = []
	for id in ctx.material_pieces:
		var p: MaterialPiece = ctx.material_pieces[id]
		if p.container_id == basket.id:
			out.append(p)
	return out


static func free_volume_m3(ctx: LifeContext, basket: MaterialPiece) -> float:
	var used := 0.0
	for p in contents(ctx, basket):
		var mp: MaterialPiece = p
		used += mp.heap_volume_m3() if mp.material().raw.get("ground", {}).get("loose", false) else mp.shape_volume_m3()
	return maxf(0.0, basket.cavity_m3 - used)
