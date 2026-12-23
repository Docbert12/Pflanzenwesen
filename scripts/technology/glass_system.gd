class_name GlassSystem
extends RefCounted
## Alpha 1.13 (D19 „Glas“): Glas aus Quarzsand, Pottasche und Kalk, geschmolzen in einer Brennstelle mit Luftzufuhr.
## Gemenge (Material glass_batch) trägt seine Zusammensetzung in lithic {kind: "glas_gemenge", sio2, k2co3, k2o, caco3, cao,
## caoh2, other, fused}. Beim Erhitzen (KilnSystem._step_bodies):
##   Ca(OH)₂ → CaO + H₂O (ab caoh2_k), CaCO₃ → CaO + CO₂ (ab caco3_k), K₂CO₃ → K₂O + CO₂ (ab k2co3_k) – Gas entweicht
##   (Buch der Brennstellen), die Reaktionswärme wird dem Stück entzogen und als gespeicherte Wärme gebucht (wie Kalk);
##   über der Liquidustemperatur (Flussmittel senkt, Kalk hebt) schmilzt es zu Glas (Material glass).
## Formen nur über der Arbeitstemperatur (work_k): Glasperle um einen Stab, Gefäß über einem Tonkern oder in eine Gussform
## (über pour_k). Glasur: Gemenge auf Keramik, beim Brennen über ihrer Liquidustemperatur glasiert (Wasser dringt nicht mehr ein).

const M_CACO3 := 0.10009
const M_CAO := 0.05608
const M_CAOH2 := 0.07409
const M_K2CO3 := 0.13821
const M_K2O := 0.09420
const STONES := ["limestone", "quicklime", "slaked_lime"]


static func gcfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("ceramics").get("glass", {}) if ctx.db != null else {}


static func _bk(ctx: LifeContext, k: String, v: float) -> void:
	if ctx.kilns != null:
		ctx.kilns.book[k] = float(ctx.kilns.book.get(k, 0.0)) + v


static func is_batch(mp: MaterialPiece) -> bool:
	return mp != null and mp.material_id == "glass_batch" and str(mp.lithic.get("kind", "")) == "glas_gemenge"


## Gemenge aus Stücken: Sand, Pottasche, Kalk (Kalkstein, Branntkalk, Löschkalk). Die Stücke sind verbraucht; das Gemenge
## hat ihre Masse und ihren Wärmeinhalt (gleiche Temperatur, Unterschied an die Umgebung).
static func make_batch(ctx: LifeContext, cr: Creature, ids: Array) -> Dictionary:
	var gc := gcfg(ctx)
	var comp := {"sio2": 0.0, "k2co3": 0.0, "k2o": 0.0, "caco3": 0.0, "cao": 0.0, "caoh2": 0.0, "other": 0.0}
	var total := 0.0
	var e_sum := 0.0
	var pos: Vector3 = cr.position
	var sand := 0.0
	for id in ids:
		var mp: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if mp == null or mp.assembly_id != 0:
			return {"ok": false, "message": "Stück #%d fehlt oder ist verbaut" % int(id)}
		match mp.material_id:
			"sand":
				comp["sio2"] = float(comp["sio2"]) + mp.mass_kg * float(gc.get("sand_sio2", 0.92))
				comp["other"] = float(comp["other"]) + mp.mass_kg * (1.0 - float(gc.get("sand_sio2", 0.92)))
				sand += mp.mass_kg
			"potash":
				comp["k2co3"] = float(comp["k2co3"]) + mp.mass_kg
			"limestone":
				comp["caco3"] = float(comp["caco3"]) + mp.mass_kg
			"quicklime":
				comp["cao"] = float(comp["cao"]) + mp.mass_kg
			"slaked_lime":
				comp["caoh2"] = float(comp["caoh2"]) + mp.mass_kg
			"glass_batch":
				for k in comp:
					comp[k] = float(comp[k]) + float(mp.lithic.get(k, 0.0))
				sand += float(mp.lithic.get("sio2", 0.0))
			_:
				return {"ok": false, "message": "%s gehört nicht ins Glasgemenge" % mp.material_id}
		total += mp.mass_kg
		e_sum += mp.thermal_energy_j
	if total <= 0.0 or sand < float(gc.get("min_sand_frac", 0.5)) * total:
		return {"ok": false, "message": "zu wenig Sand (mindestens %.0f %% der Masse)" % (float(gc.get("min_sand_frac", 0.5)) * 100.0)}
	var t_k := clampf((float(ctx.climate.air_c(pos)) if ctx.climate != null and ctx.climate.enabled else 18.0) + 273.15, 250.0, 1800.0)
	for id in ids:
		var m2: MaterialPiece = ctx.material_pieces.get(int(id), null)
		if m2 == null:
			continue
		if cr.held_object_id == m2.id:
			cr.held_object_id = 0
		if (m2.origin == "schuettgut" or m2.origin.begins_with("find:")) and ctx.earthworks != null:
			ctx.earthworks.totals["kg_worked"] = float(ctx.earthworks.totals.get("kg_worked", 0.0)) + m2.mass_kg   # verlässt die Erdbilanz
		ConstructionSystem.remove_piece(ctx, m2.id)
	var mat: MaterialDefinition = ctx.sim.materials.get_material("glass_batch")
	var v := total / mat.density
	var dd := pow(6.0 * v / PI, 1.0 / 3.0)
	var r := ConstructionSystem.new_piece(ctx, "glass_batch", "lump", Vector3(dd, dd, dd), t_k, pos, "gemenge:#%d" % cr.id, "Glasgemenge", false, 0.0, v)
	if not r.get("ok", false):
		return r
	var gp: MaterialPiece = r["piece"]
	gp.mass_kg = total
	gp.thermal_energy_j = total * mat.enthalpy_from_temperature(t_k, 0.0)
	ctx.sim.thermal.environment_energy_j += e_sum - gp.thermal_energy_j
	comp["kind"] = "glas_gemenge"
	comp["fused"] = 0.0
	gp.lithic = comp
	_bk(ctx, "glass_batch_kg", total)
	return {"ok": true, "id": gp.id, "message": "Glasgemenge #%d: %.2f kg (Flussmittel %.0f %%, Kalk %.0f %%, Schmelzen ab %.0f °C)" % [gp.id, total,
		flux_frac(gp.lithic) * 100.0, cao_frac(gp.lithic) * 100.0, liquidus_k(ctx, gp.lithic) - 273.15]}


## Anteile im fertigen Glas (nach dem Zerfall der Carbonate): Flussmittel K₂O, Kalk CaO.
static func _oxides(c: Dictionary) -> Dictionary:
	var k2o := float(c.get("k2o", 0.0)) + float(c.get("k2co3", 0.0)) * M_K2O / M_K2CO3
	var cao := float(c.get("cao", 0.0)) + float(c.get("caco3", 0.0)) * M_CAO / M_CACO3 + float(c.get("caoh2", 0.0)) * M_CAO / M_CAOH2
	var tot := float(c.get("sio2", 0.0)) + float(c.get("other", 0.0)) + k2o + cao
	return {"k2o": k2o, "cao": cao, "tot": maxf(1e-12, tot)}


static func flux_frac(c: Dictionary) -> float:
	var o := _oxides(c)
	return float(o["k2o"]) / float(o["tot"])


static func cao_frac(c: Dictionary) -> float:
	var o := _oxides(c)
	return float(o["cao"]) / float(o["tot"])


static func liquidus_k(ctx: LifeContext, c: Dictionary) -> float:
	var gc := gcfg(ctx)
	var t := float(gc.get("liq_pure_c", 1710.0)) - float(gc.get("liq_per_flux", 3600.0)) * flux_frac(c) + float(gc.get("liq_per_cao", 400.0)) * cao_frac(c)
	return maxf(float(gc.get("liq_min_c", 950.0)), t) + 273.15


## Ein Schritt im Feuer (aus KilnSystem._step_bodies und für Stücke an einer Flamme): Zerfall, Schmelzen.
static func melt_step(ctx: LifeContext, mp: MaterialPiece, dt: float) -> void:
	var gc := gcfg(ctx)
	var c: Dictionary = mp.lithic
	var t := mp.temperature_k()
	var hours := dt / 3600.0 * (86400.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0
	# Carbonate und Hydroxid zerfallen (endotherm; nie unter die Zerfallstemperatur abkühlen)
	for spec in [["caoh2", "caoh2_k", "caoh2_per_h", "dh_caoh2_j_kg", M_CAO / M_CAOH2, "cao", "h2o"], ["caco3", "caco3_k", "caco3_per_h", "dh_caco3_j_kg", M_CAO / M_CACO3, "cao", "co2"],
			["k2co3", "k2co3_k", "k2co3_per_h", "dh_k2co3_j_kg", M_K2O / M_K2CO3, "k2o", "co2"]]:
		var key: String = spec[0]
		var have := float(c.get(key, 0.0))
		var tk := float(gc.get(spec[1], 1073.0))
		if have <= 1e-12 or t < tk:
			continue
		var dm := minf(have, have * float(gc.get(spec[2], 0.15)) * hours * (t - tk) / 100.0 + 1e-6)
		var dh := float(gc.get(spec[3], 1.5e6))
		var floor_e := mp.mass_kg * mp.material().enthalpy_from_temperature(tk, 0.0)
		var avail := maxf(0.0, mp.thermal_energy_j - floor_e)
		if dm * dh > avail:
			dm = avail / dh
		if dm <= 1e-12:
			continue
		var q := dm * dh
		mp.thermal_energy_j -= q
		_bk(ctx, "reaction_j", q)
		var keep: float = dm * float(spec[4])
		var gas := dm - keep
		c[key] = have - dm
		c[spec[5]] = float(c.get(spec[5], 0.0)) + keep
		_bk(ctx, "glass_%s_kg" % str(spec[6]), gas)
		ClaySystem.set_mass(ctx, mp, mp.mass_kg - gas)
		t = mp.temperature_k()
	# Schmelzen: alle Carbonate zerfallen und über der Liquidustemperatur
	var tl := liquidus_k(ctx, c)
	if float(c.get("caco3", 0.0)) + float(c.get("k2co3", 0.0)) + float(c.get("caoh2", 0.0)) > 1e-6 * mp.mass_kg or t < tl:
		return
	var f0 := float(c.get("fused", 0.0))
	c["fused"] = minf(1.0, f0 + float(gc.get("fuse_per_h", 0.1)) * hours * maxf(0.2, (t - tl) / 50.0))
	if float(c["fused"]) >= 1.0:
		_to_glass(ctx, mp, tl)


static func _to_glass(ctx: LifeContext, mp: MaterialPiece, tl: float) -> void:
	var c: Dictionary = mp.lithic
	var ff := flux_frac(c)
	var cf := cao_frac(c)
	var t := mp.temperature_k()
	LimeSystem._convert(ctx, mp, "glass", "Glas", t)
	mp.lithic = {"kind": "glas", "k2o": snappedf(ff, 1e-6), "cao": snappedf(cf, 1e-6), "liquidus_k": snappedf(tl, 0.1),
		"durable": cf >= float(gcfg(ctx).get("durable_cao", 0.05))}
	_bk(ctx, "glass_kg", mp.mass_kg)
	var by := int(ctx.kilns.loaded_by.get(mp.id, 0)) if ctx.kilns != null else 0
	ctx.publish({"type": "glass_melted", "actor": by, "target": mp.id, "position": mp.position,
		"consequences": {"kg": snappedf(mp.mass_kg, 0.001), "flux": snappedf(ff, 0.001), "cao": snappedf(cf, 0.001), "durable": bool(mp.lithic["durable"]), "t_c": snappedf(t - 273.15, 0.1)}, "visibility_m": 6.0})


static func is_glass(mp: MaterialPiece) -> bool:
	return mp != null and mp.material_id == "glass"


## Formen aus heißem Glas (über work_k): "perle" (um einen Stab in der Hand), "kern" (über einen Tonkern), "form" (in eine
## gebrannte Gussform gießen, über pour_k). Neues Stück mit anteiliger Wärme; der Rest bleibt.
static func shape(ctx: LifeContext, cr: Creature, glass_id: int, product: String, helper_id: int = 0) -> Dictionary:
	var gc := gcfg(ctx)
	var g: MaterialPiece = ctx.material_pieces.get(glass_id, null)
	if not is_glass(g):
		return {"ok": false, "message": "kein Glas"}
	var t := g.temperature_k()
	var need_k := float(gc.get("pour_k", 1373.0)) if product == "form" else float(gc.get("work_k", 1273.0))
	if t < need_k:
		return {"ok": false, "message": "das Glas ist zu kalt (%.0f °C, nötig %.0f °C)" % [t - 273.15, need_k - 273.15]}
	var kg := float(gc.get("bead_kg", 0.005)) if product == "perle" else float(gc.get("vessel_kg", 0.15))
	var helper: MaterialPiece = ctx.material_pieces.get(helper_id, null)
	match product:
		"perle":
			var held: MaterialPiece = ctx.material_pieces.get(cr.held_object_id, null)
			if held == null or held.shape != "rod":
				return {"ok": false, "message": "kein Stab in der Hand (Glasperle wird um einen Stab gewickelt)"}
		"kern":
			if helper == null or not ClaySystem.is_body(helper) or float(helper.lithic.get("fired", 0.0)) > 0.0:
				return {"ok": false, "message": "kein Kern aus ungebranntem Ton"}
		"form":
			if helper == null or helper.shape != "mold" or helper.material_id != "earthenware":
				return {"ok": false, "message": "keine gebrannte Gussform"}
		"blasen":
			# Alpha 1.15 (D19): Glasblasen – eine Blase am Metallrohr, dünne Wand, viel Hohlraum
			if not MetalCraft.is_pipe(ctx.material_pieces.get(cr.held_object_id, null)):
				return {"ok": false, "message": "kein Metallrohr in der Hand (Glasbläserpfeife)"}
			kg = float(gc.get("blow_kg", 0.06))
		_:
			return {"ok": false, "message": "unbekannte Form"}
	if g.mass_kg < kg + 1e-6:
		kg = g.mass_kg
	var e_part := g.thermal_energy_j * kg / g.mass_kg
	var mat: MaterialDefinition = g.material()
	var dims := Vector3(0.012, 0.012, 0.012)
	var shp := "lump"
	var cav := 0.0
	var label := "Glasperle"
	if product != "perle":
		dims = Vector3(0.08, 0.08, 0.1)
		shp = "cup"
		var wall := kg / mat.density
		cav = maxf(1e-5, dims.x * dims.y * dims.z - wall)
		label = "Glasgefäß (über Tonkern geformt)" if product == "kern" else "Glasgefäß (aus der Form)"
	if product == "blasen":
		dims = Vector3(0.09, 0.12, 0.09)
		cav = maxf(1e-5, dims.x * dims.y * dims.z * 0.52 - kg / mat.density)   # Blase statt Kasten
		label = "Glasgefäß (geblasen)"
	var r := ConstructionSystem.new_piece(ctx, "glass", shp, dims, 293.15, (helper.position if helper != null else cr.position), "glas:%s:#%d" % [product, cr.id], label, false, cav, kg / mat.density)
	if not r.get("ok", false):
		return r
	var np: MaterialPiece = r["piece"]
	np.mass_kg = kg
	np.thermal_energy_j = e_part
	if kg >= g.mass_kg - 1e-9:
		ConstructionSystem.remove_piece(ctx, g.id)
	else:
		g.thermal_energy_j -= e_part
		g.mass_kg -= kg
		g.rescale_to_mass()
	np.lithic = {"kind": "glas", "product": product, "k2o": float(g.lithic.get("k2o", 0.0)), "cao": float(g.lithic.get("cao", 0.0)), "durable": bool(g.lithic.get("durable", false))}
	if product == "perle":
		np.lithic["hole"] = true
	if product == "kern" and helper != null:
		# der Tonkern wird nach dem Erkalten ausgekratzt: hier gleich als Rest liegen gelassen (Masse bleibt Ton)
		np.lithic["core_id"] = helper.id
	ctx.publish({"type": "glass_shaped", "actor": cr.id, "target": np.id, "position": np.position,
		"consequences": {"product": product, "kg": snappedf(kg, 0.0001), "t_c": snappedf(t - 273.15, 0.1)}, "visibility_m": 4.0})
	return {"ok": true, "id": np.id, "message": "%s #%d (%.0f g) aus heißem Glas (%.0f °C)" % [label, np.id, kg * 1000.0, t - 273.15]}


## Glasur: Gemenge (Stück in der Hand) dünn auf Keramik (Tongefäß, Ziegel) – beim nächsten Brennen über der Liquidustemperatur
## der Glasur verschmilzt sie (glaze_step). Die Masse des Gemenges geht auf das Stück über.
static func apply_glaze(ctx: LifeContext, cr: Creature, body_id: int, batch_id: int) -> Dictionary:
	var gc := gcfg(ctx)
	var body: MaterialPiece = ctx.material_pieces.get(body_id, null)
	var bt: MaterialPiece = ctx.material_pieces.get(batch_id, null)
	if body == null or not (ClaySystem.is_body(body) or body.material_id == "earthenware"):
		return {"ok": false, "message": "keine Keramik"}
	if not is_batch(bt):
		return {"ok": false, "message": "kein Glasgemenge"}
	var area := body.surface_area_m2() * 0.5
	var need := area * float(gc.get("glaze_mm", 0.5)) * 0.001 * 2500.0
	var kg := minf(need, bt.mass_kg)
	if kg < need * 0.5:
		return {"ok": false, "message": "zu wenig Gemenge für die Fläche (%.0f von %.0f g)" % [bt.mass_kg * 1000.0, need * 1000.0]}
	var f := kg / bt.mass_kg
	var glz := {}
	for k in ["sio2", "k2co3", "k2o", "caco3", "cao", "caoh2", "other"]:
		glz[k] = float(bt.lithic.get(k, 0.0)) * f
		bt.lithic[k] = float(bt.lithic.get(k, 0.0)) - float(glz[k])
	var e := bt.thermal_energy_j * f
	if f >= 1.0 - 1e-9:
		if cr.held_object_id == batch_id:
			cr.held_object_id = 0
		ConstructionSystem.remove_piece(ctx, batch_id)
	else:
		bt.thermal_energy_j -= e
		bt.mass_kg -= kg
		bt.rescale_to_mass()
	body.thermal_energy_j += e
	body.mass_kg += kg
	body.lithic["glaze"] = glz
	body.lithic["glaze_kg"] = kg
	if ClaySystem.is_body(body):
		_bk(ctx, "glaze_in_kg", kg)          # Tonbilanz: die Glasur kommt zur Masse des Tonkörpers
	body.lithic["glazed"] = 0.0
	return {"ok": true, "message": "%.0f g Glasur auf #%d (%.0f cm²; verschmilzt ab %.0f °C)" % [kg * 1000.0, body_id, area * 10000.0, liquidus_k(ctx, glz) - 273.15]}


## Glasur im Feuer: Zerfall der Carbonate der Glasur (Gas, Masse des Stücks sinkt), dann Verschmelzen über ihrer Liquidustemperatur.
static func glaze_step(ctx: LifeContext, mp: MaterialPiece, dt: float) -> void:
	var gc := gcfg(ctx)
	var glz: Dictionary = mp.lithic.get("glaze", {})
	if glz.is_empty() or float(mp.lithic.get("glazed", 0.0)) >= 1.0:
		return
	var t := mp.temperature_k()
	var hours := dt / 3600.0 * (86400.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0
	for spec in [["caoh2", 853.0, M_CAO / M_CAOH2, "cao"], ["caco3", 1073.0, M_CAO / M_CACO3, "cao"], ["k2co3", 1164.0, M_K2O / M_K2CO3, "k2o"]]:
		var have := float(glz.get(spec[0], 0.0))
		if have <= 1e-12 or t < float(spec[1]):
			continue
		var keep: float = have * float(spec[2])
		glz[spec[0]] = 0.0
		glz[spec[3]] = float(glz.get(spec[3], 0.0)) + keep
		_bk(ctx, "glaze_gas_kg" if ClaySystem.is_body(mp) else ("glass_co2_kg" if spec[0] != "caoh2" else "glass_h2o_kg"), have - keep)
		ClaySystem.set_mass(ctx, mp, mp.mass_kg - (have - keep))
	var tl := liquidus_k(ctx, glz)
	if t < tl:
		return
	mp.lithic["glazed"] = minf(1.0, float(mp.lithic.get("glazed", 0.0)) + float(gc.get("glaze_fuse_per_h", 0.2)) * hours * maxf(0.2, (t - tl) / 50.0))
	if float(mp.lithic["glazed"]) >= 1.0:
		mp.lithic["porosity"] = 0.0
		mp.label = mp.label + " (glasiert)" if not mp.label.ends_with("(glasiert)") else mp.label
		var by := int(ctx.kilns.loaded_by.get(mp.id, 0)) if ctx.kilns != null else 0
		ctx.publish({"type": "glaze_fired", "actor": by, "target": mp.id, "position": mp.position,
			"consequences": {"product": str(mp.lithic.get("product", "")), "kg": snappedf(float(mp.lithic.get("glaze_kg", 0.0)), 0.0001), "t_c": snappedf(t - 273.15, 0.1)}, "visibility_m": 4.0})
