class_name LimeSystem
extends RefCounted
## Alpha 1.13 (Prompt 12 §6, Roadmap Muss 8, Plan K11): Kalkbrennen als begrenzte Reaktion, Löschen, Kalkmörtel, Erhärten.
## Jedes Stück des Kalkkreislaufs trägt lithic {kind: "lime", ca_mol, stage, …}; die Calcium-Bilanz ist geschlossen:
##   Σ ca_mol aller Kalkstücke + entfernt = gebrannt (book.ca_mol_in, beim Beginn des Brennens eines Kalksteins gebucht).
## Massen: CaCO₃ (100,09 g/mol) → CaO (56,08) + CO₂ (44,01, in die Luft); CaO + H₂O (18,02) → Ca(OH)₂ (74,09);
## Erhärten: Ca(OH)₂ + CO₂ → CaCO₃ + H₂O (CO₂ aus der Luft gebunden, Wasser verdunstet). Wärme: Brennen entzieht dem Stück
## die Reaktionswärme (gespeichert, ThermalSystem.stored_energy_j), Löschen und Erhärten geben sie an die Umgebung ab.

const M_CACO3 := 0.10009
const M_CAO := 0.05608
const M_CAOH2 := 0.07409
const M_CO2 := 0.04401
const M_H2O := 0.01802


static func lcfg(ctx: LifeContext) -> Dictionary:
	return ctx.db.config("ceramics").get("lime", {}) if ctx.db != null else {}


static func _bk(ctx: LifeContext, k: String, v: float) -> void:
	if ctx.kilns != null:
		ctx.kilns.book[k] = float(ctx.kilns.book.get(k, 0.0)) + v


## Kalkstein im Feuer: Brennfortschritt nach der Temperatur; entzieht die Reaktionswärme dem Stück (nie unter calc_k).
static func calcine_step(ctx: LifeContext, mp: MaterialPiece, dt: float) -> void:
	var lc := lcfg(ctx)
	var t := mp.temperature_k()
	var tk := float(lc.get("calc_k", 1173.0))
	if t < tk:
		return
	if str(mp.lithic.get("kind", "")) != "lime":
		if (mp.origin == "schuettgut" or mp.origin.begins_with("find:")) and ctx.earthworks != null:
			ctx.earthworks.totals["kg_worked"] = float(ctx.earthworks.totals.get("kg_worked", 0.0)) + mp.mass_kg   # verlässt die Erdbilanz
		mp.origin = "kalk:%s" % mp.origin
		mp.lithic = {"kind": "lime", "stage": "kalkstein", "caco3_kg0": mp.mass_kg, "ca_mol": mp.mass_kg / M_CACO3, "calc": 0.0}
		_bk(ctx, "ca_mol_in", mp.mass_kg / M_CACO3)
		_bk(ctx, "limestone_kg", mp.mass_kg)
	var hours := dt / 3600.0 * (86400.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0
	var f0 := float(mp.lithic["calc"])
	var df := minf(1.0 - f0, float(lc.get("calc_per_h", 0.08)) * hours * (t - tk) / 100.0)
	var m0 := float(mp.lithic["caco3_kg0"])
	var dh := float(lc.get("dh_calc_j_kg", 1778400.0))
	# Reaktionswärme höchstens so viel, wie das Stück über calc_k an Wärme hat
	var e_floor := mp.mass_kg * mp.material().enthalpy_from_temperature(tk, 0.0)
	var avail := maxf(0.0, mp.thermal_energy_j - e_floor)
	if df * m0 * dh > avail:
		df = avail / (m0 * dh)
	if df <= 1e-9:
		return
	var q := df * m0 * dh
	mp.thermal_energy_j -= q
	_bk(ctx, "reaction_j", q)
	var co2 := df * m0 * (1.0 - M_CAO / M_CACO3)
	_bk(ctx, "co2_kg", co2)
	ClaySystem.set_mass(ctx, mp, mp.mass_kg - co2)
	mp.lithic["calc"] = snappedf(f0 + df, 1e-9) if f0 + df < 1.0 - 1e-9 else 1.0
	if float(mp.lithic["calc"]) >= 1.0:
		_convert(ctx, mp, "quicklime", "Branntkalk")
		mp.lithic["stage"] = "branntkalk"
		_bk(ctx, "cao_kg", mp.mass_kg)
		ctx.publish({"type": "lime_burnt", "actor": int(ctx.kilns.loaded_by.get(mp.id, 0)) if ctx.kilns != null else 0, "target": mp.id, "position": mp.position,
			"consequences": {"kg": snappedf(mp.mass_kg, 0.001), "co2_kg": snappedf(m0 - mp.mass_kg, 0.001)}, "visibility_m": 6.0})


## Material wechseln bei gleicher Temperatur; der Unterschied der Wärmeinhalte geht an die Umgebung (Näherung).
static func _convert(ctx: LifeContext, mp: MaterialPiece, mat_id: String, label: String, t_k: float = -1.0) -> void:
	var m := ctx.sim.materials.get_material(mat_id)
	if m == null:
		return
	var t := mp.temperature_k() if t_k < 0.0 else t_k
	var e_old := mp.thermal_energy_j
	mp.bind_material(m)
	mp.material_id = mat_id
	mp.thermal_energy_j = mp.mass_kg * m.enthalpy_from_temperature(minf(t, m.valid_max_k), 0.0)
	ctx.sim.thermal.environment_energy_j += e_old - mp.thermal_energy_j
	mp.label = label
	mp.rescale_to_mass()


## Branntkalk löschen: Wasser aus dem Gefäß (CaO + H₂O → Ca(OH)₂); die Löschwärme geht mit dem Dampf an die Umgebung.
static func slake(ctx: LifeContext, cr: Creature, lime_id: int, container_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(lime_id, null)
	if mp == null or mp.material_id != "quicklime":
		return {"ok": false, "message": "kein Branntkalk"}
	if mp.temperature_k() > 373.0:
		return {"ok": false, "code": "too_hot", "message": "der Kalk ist noch zu heiß"}
	if ctx.farm == null:
		return {"ok": false, "message": "kein Wasser"}
	var lc := lcfg(ctx)
	var need := mp.mass_kg * (M_H2O / M_CAO)
	var have := float(ctx.farm.water_in.get(container_id, 0.0))
	if have < need - 1e-9:
		return {"ok": false, "code": "no_water", "message": "zu wenig Wasser im Gefäß (%.2f l, nötig %.2f l)" % [have, need]}
	ctx.farm.water_in[container_id] = have - need
	if float(ctx.farm.water_in[container_id]) <= 1e-9:
		ctx.farm.water_in.erase(container_id)
	ctx.farm.book["water_used_l"] = float(ctx.farm.book.get("water_used_l", 0.0)) + need
	_bk(ctx, "slake_water_l", need)
	var cao := mp.mass_kg
	var rel := cao * float(lc.get("dh_slake_j_kg", 1159000.0))
	_bk(ctx, "reaction_j", -rel)
	ctx.sim.thermal.environment_energy_j += rel
	# Wasser kommt hinzu; das Stück behält seine Temperatur, der Unterschied der Wärmeinhalte geht über die Umgebung
	var t := mp.temperature_k()
	mp.mass_kg = cao + need
	_convert(ctx, mp, "slaked_lime", "Löschkalk", t)
	mp.lithic["stage"] = "loeschkalk"
	ctx.publish({"type": "lime_slaked", "actor": cr.id if cr != null else 0, "target": mp.id, "position": mp.position,
		"consequences": {"kg": snappedf(mp.mass_kg, 0.001), "water_l": snappedf(need, 0.001)}, "visibility_m": 5.0})
	return {"ok": true, "message": "%.2f kg Branntkalk mit %.2f l Wasser gelöscht – es zischt und dampft (%.0f K → Löschkalk)" % [cao, need, t]}


## Kalkmörtel mischen: Löschkalk + Sand (Schüttgut-Ladung) + Wasser aus dem Gefäß → ein Mörtelklumpen.
static func mix_mortar(ctx: LifeContext, cr: Creature, lime_id: int, sand_id: int, container_id: int) -> Dictionary:
	var lime: MaterialPiece = ctx.material_pieces.get(lime_id, null)
	var sand: MaterialPiece = ctx.material_pieces.get(sand_id, null)
	if lime == null or lime.material_id != "slaked_lime":
		return {"ok": false, "message": "kein Löschkalk"}
	if sand == null or sand.material_id != "sand" or sand.shape == "heap" or sand.assembly_id != 0 or sand.structure_id != 0:
		return {"ok": false, "message": "keine Ladung Sand"}
	var lc := lcfg(ctx)
	var sand_kg := minf(sand.mass_kg, lime.mass_kg * float(lc.get("sand_per_lime", 3.0)))
	if sand_kg < lime.mass_kg * 1.5:
		return {"ok": false, "code": "too_little_sand", "message": "zu wenig Sand (%.2f kg, nötig mindestens %.2f kg)" % [sand.mass_kg, lime.mass_kg * 1.5]}
	var total := lime.mass_kg + sand_kg
	var water := total * float(lc.get("water_per_mortar_kg", 0.15))
	var have := float(ctx.farm.water_in.get(container_id, 0.0)) if ctx.farm != null else 0.0
	if have < water - 1e-9:
		return {"ok": false, "code": "no_water", "message": "zu wenig Wasser im Gefäß (%.2f l, nötig %.2f l)" % [have, water]}
	ctx.farm.water_in[container_id] = have - water
	if float(ctx.farm.water_in[container_id]) <= 1e-9:
		ctx.farm.water_in.erase(container_id)
	ctx.farm.book["water_used_l"] = float(ctx.farm.book.get("water_used_l", 0.0)) + water
	# Sand verlässt die Erdbilanz (Ladung) als Werkstoff
	if ctx.earthworks != null and (sand.origin == "schuettgut" or sand.origin.begins_with("find:")):
		ctx.earthworks.totals["kg_worked"] = float(ctx.earthworks.totals.get("kg_worked", 0.0)) + sand_kg
	_bk(ctx, "sand_kg", sand_kg)
	_bk(ctx, "mortar_water_l", water)
	var e_add := 0.0
	if sand_kg >= sand.mass_kg - 1e-9:
		e_add = sand.thermal_energy_j
		ConstructionSystem.remove_piece(ctx, sand.id)
	else:
		e_add = sand.thermal_energy_j * sand_kg / sand.mass_kg
		sand.thermal_energy_j -= e_add
		sand.mass_kg -= sand_kg
		sand.rescale_to_mass()
	var t := lime.temperature_k()
	var ca := float(lime.lithic.get("ca_mol", lime.mass_kg / M_CAOH2))
	lime.thermal_energy_j += e_add
	lime.mass_kg = total + water
	_convert(ctx, lime, "lime_mortar", "Kalkmörtel (frisch)", t)
	lime.lithic = {"kind": "lime", "stage": "moertel", "ca_mol": ca, "sand_kg": sand_kg, "water_kg": water, "carb": 0.0}
	lime.shape = "lump"
	lime.rescale_to_mass()
	_bk(ctx, "mortar_kg", lime.mass_kg)
	ctx.publish({"type": "mortar_mixed", "actor": cr.id if cr != null else 0, "target": lime.id, "position": lime.position,
		"consequences": {"kg": snappedf(lime.mass_kg, 0.001), "sand_kg": snappedf(sand_kg, 0.001)}, "visibility_m": 5.0})
	return {"ok": true, "message": "%.2f kg Kalkmörtel gemischt (%.2f kg Sand, %.2f l Wasser, %.0f K)" % [lime.mass_kg, sand_kg, water, t]}


## Erhärten des Mörtels (je Minute): Ca(OH)₂ + CO₂ → CaCO₃ + H₂O; Masse + CO₂ − H₂O; das Anmachwasser verdunstet mit.
static func harden_step(ctx: LifeContext, dt: float) -> void:
	var lc := lcfg(ctx)
	var days := dt / maxf(1.0, ctx.day_night.day_length_s) if ctx.day_night != null else dt / 600.0
	for mid in SaveManager.sorted_keys(ctx.material_pieces):
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if mp.material_id != "lime_mortar" or str(mp.lithic.get("stage", "")) != "moertel":
			continue
		var f0 := float(mp.lithic.get("carb", 0.0))
		if f0 >= 1.0:
			continue
		var df := minf(1.0 - f0, float(lc.get("harden_per_day", 0.05)) * days)
		var mol := float(mp.lithic["ca_mol"]) * df
		var co2 := mol * M_CO2
		var h2o := mol * M_H2O
		var wet := float(mp.lithic.get("water_kg", 0.0)) * df / maxf(1e-9, 1.0 - f0)
		_bk(ctx, "co2_bound_kg", co2)
		_bk(ctx, "carb_water_kg", h2o + wet)
		mp.lithic["water_kg"] = maxf(0.0, float(mp.lithic.get("water_kg", 0.0)) - wet)
		var rel := mol * 113000.0
		_bk(ctx, "reaction_j", -rel)
		ctx.sim.thermal.environment_energy_j += rel
		ClaySystem.set_mass(ctx, mp, mp.mass_kg + co2 - h2o - wet)
		mp.lithic["carb"] = snappedf(f0 + df, 1e-9) if f0 + df < 1.0 - 1e-9 else 1.0
		mp.label = "Kalkmörtel (%s)" % ("erhärtet" if float(mp.lithic["carb"]) >= 1.0 else "bindet ab")


## Haltekraft einer Mörtelfuge [N]: Masse × mortar_hold_n_per_kg × (0,3 + 0,7 · Erhärtung).
static func hold_n(ctx: LifeContext, mp: MaterialPiece) -> float:
	if mp == null or mp.material_id != "lime_mortar":
		return 0.0
	return mp.mass_kg * float(lcfg(ctx).get("mortar_hold_n_per_kg", 600.0)) * (0.3 + 0.7 * float(mp.lithic.get("carb", 0.0)))


## Calcium-Bilanz [mol] und Massenübersicht.
static func balance(ctx: LifeContext) -> Dictionary:
	var inside := 0.0
	var n := 0
	for mid in ctx.material_pieces:
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if str(mp.lithic.get("kind", "")) == "lime":
			inside += float(mp.lithic.get("ca_mol", 0.0))
			n += 1
	var b: Dictionary = ctx.kilns.book if ctx.kilns != null else {}
	var src := float(b.get("ca_mol_in", 0.0))
	return {"pieces": n, "ca_mol": inside, "ca_mol_in": src, "error_mol": inside + float(b.get("ca_mol_removed", 0.0)) - src,
		"co2_kg": float(b.get("co2_kg", 0.0)), "co2_bound_kg": float(b.get("co2_bound_kg", 0.0))}


## Teil eines Kalkstücks (z. B. eine Portion Mörtel) abnehmen: Calcium, Sand und Wasser anteilig mit; null wenn zu klein.
static func split(ctx: LifeContext, mp: MaterialPiece, kg: float) -> MaterialPiece:
	if mp == null or str(mp.lithic.get("kind", "")) != "lime" or kg <= 0.0:
		return null
	if kg >= mp.mass_kg - 1e-9:
		return mp
	var tp := MaterialProcessSystem.take_portion(ctx, mp, kg, false)
	if not tp.get("ok", false):
		return null
	var p: MaterialPiece = tp["piece"]
	var share := p.mass_kg / (p.mass_kg + mp.mass_kg)
	p.lithic = mp.lithic.duplicate(true)
	for k in ["ca_mol", "sand_kg", "water_kg", "caco3_kg0"]:
		if mp.lithic.has(k):
			p.lithic[k] = float(mp.lithic[k]) * share
			mp.lithic[k] = float(mp.lithic[k]) * (1.0 - share)
	p.origin = mp.origin
	p.label = mp.label
	p.shape = mp.shape
	p.rescale_to_mass()
	mp.rescale_to_mass()
	return p
