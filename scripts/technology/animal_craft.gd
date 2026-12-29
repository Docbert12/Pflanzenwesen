class_name AnimalCraft
extends RefCounted
## Alpha 1.9 (Roadmap Muss 8, Plan T16): tierische Werkstoffe.
##   Knochen/Geweih spalten (Schlagstein): ein Stab wird der Länge nach in n Splitter geteilt (Masse bleibt) – aus einem
##     Splitter wird durch Schaben eine Spitze (Ahle) und durch Bohren ein Öhr (Nadel); ein Geweihstab mit Spitze ist eine Picke.
##   Haut schaben (Funktion „schaben“, AbrasionSystem): ist clean_frac der Hautmasse abgeschabt, ist die Haut sauber.
##   Sehne drehen: wie Pflanzenfasern (FiberSystem.twist_cord), mit der Zugfestigkeit der Sehne.
##   Nähen (Nadel in der Hand, Schnur, saubere Häute): die Häute und die Schnur werden ein Verbund „Körperhülle“
##     (Verbindungsmethode „naht“); Bedeckung = Hautfläche ÷ Körperoberfläche, Dämmung aus Dicke und Material.
##   Tragen: eine Körperhülle am Körper hebt die wirksame Temperatur für Stoffwechsel und Photosynthese um
##     ΔT = Dämmung × Wärmestrom × Bedeckung (Wärmestrom = Grundumsatz ÷ Körperoberfläche). Werte: animals.json → craft.

static func cfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("animals").get("craft", {}) if ctx.db != null else {}


static func split_lengthwise(ctx: LifeContext, rod: MaterialPiece, n: int, actor: int = 0) -> Dictionary:
	if rod == null or rod.shape != "rod" or not rod.material_id in ["bone", "antler", "wood"]:
		return {"ok": false, "message": "nur Stäbe aus Knochen, Geweih oder Holz lassen sich spalten"}
	n = clampi(n, 2, 8)
	var L := rod.dims_m.x
	var d := minf(rod.dims_m.y, rod.dims_m.z) / sqrt(float(n))
	var ids: Array = []
	var each := rod.mass_kg / float(n)
	var e_each := rod.thermal_energy_j / float(n)
	for k in n - 1:
		var sp := MaterialPiece.new()
		sp.bind_material(rod.material())
		sp.material_id = rod.material_id
		sp.shape = "rod"
		sp.mass_kg = each
		sp.thermal_energy_j = e_each
		sp.dims_m = Vector3(L, d, d)
		sp.size_m = L
		sp.position = rod.position + Vector3(0.03 * float(k + 1), 0, 0)
		sp.label = "Splitter"
		sp.origin = "gespalten:#%d" % rod.id
		sp.lithic = rod.lithic.duplicate(true)
		sp.lithic.erase("holes")
		sp.lithic.erase("tip_deg")
		sp.created_t = ctx.now()
		ids.append(ConstructionSystem.add_piece(ctx, sp))
	rod.mass_kg = each
	rod.thermal_energy_j = e_each
	rod.dims_m = Vector3(L, d, d)
	rod.label = "Splitter"
	rod.visual_version += 1
	ids.push_front(rod.id)
	ctx.publish({"type": "bone_split", "actor": actor, "target": rod.id, "position": rod.position, "consequences": {"pieces": ids.size(), "material": rod.material_id}, "visibility_m": 4.0})
	return {"ok": true, "ids": ids, "message": "%d Splitter je %.0f g, %.1f mm dick" % [n, each * 1000.0, d * 1000.0]}


## Haut schaben: Abtrag über das AbrasionSystem (Funktion „schaben“ des Werkzeugs); sauber ab clean_frac.
static func scrape_hide(ctx: LifeContext, tool: MaterialPiece, hide: MaterialPiece, seconds: float, actor: int = 0) -> Dictionary:
	if hide == null or str(hide.lithic.get("part", "")) != "hide":
		return {"ok": false, "message": "keine Haut"}
	var r := AbrasionSystem.work(ctx, "scrape", tool, hide, seconds, float(ctx.tc("abrasion").get("force_n", 20.0)), {}, actor)
	if not r.get("ok", false):
		return r
	var w: Dictionary = hide.lithic
	var start := float(w.get("start_kg", hide.mass_kg + float(w.get("scraped_kg", 0.0))))
	w["start_kg"] = start
	if float(w.get("scraped_kg", 0.0)) >= float(cfg(ctx).get("clean_frac", 0.05)) * start and not bool(w.get("clean", false)):
		w["clean"] = true
		w["raw"] = false
		hide.label = "Haut (geschabt)"
		r["clean"] = true
		r["message"] = "Haut ist sauber (%.0f g abgeschabt)" % (float(w["scraped_kg"]) * 1000.0)
	hide.lithic = w
	return r


## Sehne zur Schnur drehen (Zugfestigkeit der Sehne statt der Pflanzenfaser).
static func twist_sinew(ctx: LifeContext, bundle: MaterialPiece, diameter_m: float, twist: float, actor: int = 0) -> Dictionary:
	if bundle == null or bundle.material_id != "sinew":
		return {"ok": false, "message": "keine Sehne"}
	var c := ctx.tc("fiber")
	var d := clampf(diameter_m, float(c.get("cord_d_min_m", 0.002)), float(c.get("cord_d_max_m", 0.015)))
	var m := bundle.material()
	var area_solid := PI * 0.25 * d * d * float(c.get("packing", 0.5))
	var L := bundle.mass_kg / m.density / area_solid
	var te: Array = c.get("twist_eff", [0.4, 0.8])
	var tw := lerpf(float(te[0]), float(te[1]), clampf(twist, 0.0, 1.0))
	var sigma := float(m.raw.get("working", {}).get("tensile_strength_pa", {}).get("value", 1.0e8))
	var f := sigma * area_solid * tw
	bundle.shape = "cord"
	bundle.dims_m = Vector3(L, d, d)
	bundle.size_m = L
	bundle.label = "Sehnenschnur"
	bundle.lithic = {"kind": "cord", "quality": 1.0, "twist": snappedf(tw, 0.001), "break_n": snappedf(f, 0.01), "length_m": snappedf(L, 0.0001), "diameter_m": d, "from": "sinew"}
	bundle.add_history(ctx.now(), "Sehne zur Schnur gedreht: %.2f m, %.1f mm, hält %.0f N" % [L, d * 1000.0, f])
	bundle.visual_version += 1
	ctx.publish({"type": "cord_twisted", "actor": actor, "target": bundle.id, "position": bundle.position, "consequences": {"piece": bundle.id, "break_n": f, "length_m": L, "material": "sinew"}, "visibility_m": 4.0})
	return {"ok": true, "piece_id": bundle.id, "break_n": f, "length_m": L, "message": "Sehnenschnur %.2f m, %.1f mm – hält %.0f N" % [L, d * 1000.0, f]}


## Körperoberfläche eines Wesens [m²] (Näherung aus den Hüllquadern der Teile ohne Blätter, Annahme).
static func body_area_m2(cr: Creature) -> float:
	var s := 0.0
	for pid in cr.plan.present_ids():
		var p: Dictionary = cr.plan.parts[pid]
		if str(p.get("type", "")) == "leaf":
			continue
		var sz: Array = p["size"]
		s += 2.0 * (float(sz[0]) * float(sz[1]) + float(sz[1]) * float(sz[2]) + float(sz[0]) * float(sz[2])) * 0.6
	return maxf(0.05, s)


## Nähen: Nadel (Funktion „nähen“) in der Hand, Schnur, saubere Häute in Reichweite → Verbund „Körperhülle“.
static func sew(ctx: LifeContext, cr: Creature, hide_ids: Array, cord_id: int) -> Dictionary:
	var c := cfg(ctx)
	var needle_ok := false
	if cr.held_object_id != 0:
		for p in ConstructionSystem.parts_of(ctx, cr.held_object_id):
			if LithicForm.can(p, "nähen", ctx):
				needle_ok = true
	if not needle_ok:
		return {"ok": false, "message": "keine Nadel in der Hand (Funktion „nähen“ fehlt)"}
	var cord: MaterialPiece = ctx.material_pieces.get(cord_id, null)
	if cord == null or str(cord.lithic.get("kind", "")) != "cord" or cord.assembly_id != 0:
		return {"ok": false, "message": "keine freie Schnur"}
	var hides: Array = []
	var area := 0.0
	var thick := 0.0
	for id in hide_ids:
		var h: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if h == null or h.assembly_id != 0 or str(h.lithic.get("part", "")) != "hide":
			return {"ok": false, "message": "Teil #%d ist keine freie Haut" % int(id)}
		if not bool(h.lithic.get("clean", false)):
			return {"ok": false, "message": "Haut #%d ist roh – erst schaben" % h.id}
		hides.append(h)
		area += h.dims_m.x * h.dims_m.z
		thick = maxf(thick, h.dims_m.y)
	if hides.is_empty():
		return {"ok": false, "message": "keine Haut"}
	var seam := sqrt(area) * 2.0 * float(hides.size())
	var need_m := seam * float(c.get("thread_per_seam_m", 1.5))
	if float(cord.lithic.get("length_m", 0.0)) < need_m:
		return {"ok": false, "message": "Schnur zu kurz (%.2f m, nötig %.2f m)" % [float(cord.lithic.get("length_m", 0.0)), need_m]}
	var a := Assembly.new()
	a.origin = "genäht:#%d" % cr.id
	a.created_by = cr.id
	a.created_t = ctx.now()
	a.position = (hides[0] as MaterialPiece).position
	if ctx.sim.add_entity(a, "assembly") < 0:
		return {"ok": false, "message": "Verbund konnte nicht registriert werden"}
	ctx.assemblies[a.id] = a
	for h in hides:
		ConstructionSystem._attach(ctx, a, h, "haut", 0.0)
		(h as MaterialPiece).carrier_id = 0
	ConstructionSystem._attach(ctx, a, cord, "naht", 0.0)
	cord.carrier_id = 0
	a.grip_part_id = (hides[0] as MaterialPiece).id
	for i in range(1, hides.size()):
		a.connections.append({"id": i, "a": (hides[0] as MaterialPiece).id, "b": (hides[i] as MaterialPiece).id, "method": "naht", "binding_id": cord.id,
			"hold_n": float(cord.lithic.get("break_n", 0.0)), "capacity_j": 0.0, "quality": 1.0, "fit": 1.0, "skill": 1.0, "fatigue": 0.0, "wear": 0.0, "strikes": 0, "created_t": ctx.now()})
	a.label = "Körperhülle"
	a.add_history(ctx.now(), "genäht: %d Häute, %.2f m², Naht %.2f m" % [hides.size(), area, seam])
	ConstructionSystem.sync_positions(ctx)
	var g := garment_info(ctx, a.id, cr)
	ctx.publish({"type": "garment_sewn", "actor": cr.id, "target": a.id, "position": a.position, "consequences": g.merged({"hides": hides.size()}), "visibility_m": 5.0})
	return {"ok": true, "id": a.id, "garment": g, "message": "Körperhülle #%d: deckt %.0f %%, Dämmung %.3f K·m²/W" % [a.id, float(g.get("coverage", 0.0)) * 100.0, float(g.get("insulation", 0.0))]}


## Ist der Verbund eine Körperhülle (Häute + Naht)? Eigenschaften aus den Teilen – kein gespeicherter Name.
## Rückgabe {} oder {coverage, insulation, area_m2}.
static func garment_info(ctx: LifeContext, assembly_id: int, cr: Creature) -> Dictionary:
	var a: Assembly = ctx.assemblies.get(assembly_id, null)
	if a == null:
		return {}
	var area := 0.0
	var thick := 0.0
	var seam := false
	for pid in a.part_ids:
		var p: MaterialPiece = ctx.material_pieces.get(int(pid), null)
		if p == null:
			continue
		if p.role == "geflecht" and str(p.lithic.get("kind", "")) == "mail":          # Alpha 1.19: Kettenhemd – schützt, wärmt kaum
			var ma := float(p.lithic.get("area_m2", 0.0))
			return {"coverage": snappedf(clampf(ma / body_area_m2(cr), 0.0, 1.0) if cr != null else 0.0, 0.001), "insulation": 0.005, "area_m2": ma, "shield": snappedf(WireCraft.shield_of(p), 0.001)}
		if p.role == "haut" and str(p.lithic.get("part", "")) == "hide":
			area += p.dims_m.x * p.dims_m.z
			thick = maxf(thick, p.dims_m.y)
		elif p.role == "naht":
			seam = true
	if area <= 0.0 or not seam:
		return {}
	var per_mm := float(ctx.sim.materials.get_material("hide").raw.get("working", {}).get("insulation_k_m2_w_per_mm", {}).get("value", 0.025))
	var ins := per_mm * thick * 1000.0
	var cov := clampf(area / body_area_m2(cr), 0.0, 1.0) if cr != null else 0.0
	return {"coverage": snappedf(cov, 0.001), "insulation": snappedf(ins, 0.0001), "area_m2": snappedf(area, 0.0001)}


## Wirksame Temperatur am Körper eines Wesens mit getragener Körperhülle (sonst die Luft).
static func body_temp_c(ctx: LifeContext, cr: Creature, air_c: float) -> float:
	var gid := int(cr.tech.get("worn", 0))
	if gid == 0:
		return air_c
	var a: Assembly = ctx.assemblies.get(gid, null)
	if a == null or a.carrier_id != cr.id:
		cr.tech.erase("worn")
		cr.refresh_body(ctx)
		return air_c
	var g := garment_info(ctx, gid, cr)
	if g.is_empty():
		return air_c
	var q: float = cr.metabolism.last_power.get("basal_w", float(ctx.c("metabolism").get("basal_w_per_kg", 1.0)) * cr.living_kg()) / body_area_m2(cr)
	return air_c + float(g["insulation"]) * q * float(g["coverage"]) * float(cfg(ctx).get("warmth_factor", 1.0))


## Farbe der getragenen Körperhülle aus ihrem Material ("" = keine).
static func worn_color(ctx: LifeContext, cr: Creature) -> String:
	var a: Assembly = ctx.assemblies.get(int(cr.tech.get("worn", 0)), null)
	if a == null or a.carrier_id != cr.id or not ctx.sim.materials.has_material("hide"):
		return ""
	for pid in a.part_ids:          # Alpha 1.19: Kettenhemd in der Farbe seines Metalls
		var p: MaterialPiece = ctx.material_pieces.get(int(pid), null)
		if p != null and p.role == "geflecht":
			return p.material().color.to_html(false)
	return ctx.sim.materials.get_material("hide").color.to_html(false)


## Anziehen: die Körperhülle wird vom Wesen getragen (Träger = Wesen, keine Hand belegt).
static func wear(ctx: LifeContext, cr: Creature, assembly_id: int) -> Dictionary:
	var g := garment_info(ctx, assembly_id, cr)
	if g.is_empty():
		return {"ok": false, "message": "keine Körperhülle (Häute mit Naht)"}
	var a: Assembly = ctx.assemblies[assembly_id]
	if a.carrier_id != 0 and a.carrier_id != cr.id:
		return {"ok": false, "message": "wird von #%d getragen" % a.carrier_id}
	ConstructionSystem.set_carrier(ctx, assembly_id, cr.id)
	cr.tech["worn"] = assembly_id
	cr.refresh_body(ctx)          # die Hülle ist am Körper zu sehen und fällt anderen auf (D22)
	ConstructionSystem.sync_positions(ctx)
	ctx.publish({"type": "garment_worn", "actor": cr.id, "target": assembly_id, "position": cr.position, "consequences": g, "visibility_m": 6.0})
	return {"ok": true, "message": "trägt Körperhülle #%d (deckt %.0f %%)" % [assembly_id, float(g["coverage"]) * 100.0]}
