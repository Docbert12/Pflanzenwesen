class_name FarmSystem
extends RefCounted
## Alpha 1.11 (Prompt 8 §13–14, Plan L1–L8): Landwirtschaft. Felder entstehen nur durch Handlungen:
##   Saat sammeln (Samenbank einer Bodenzelle → Saatgut-Stück; oder Körner als Saat), Boden vorbereiten (Konkurrenz → Streu,
##   gelockert; bessere Keimung für prepared_days), säen (verbraucht echte Saat → Samenbank der Zelle), bewässern (Wasser aus
##   einem Gewässer in einem dichten Gefäß → Bodenfeuchte; Bilanz des Wasserkreislaufs mit den Posten geschöpft/gegossen),
##   ernten (vorhandene Ernteteile), heimtragen (vorhandene Lager).
## Wissen bleibt beim Wesen (tech["agri"][Art] = Stufe 0..5: gesehen, essbar, Keimung beobachtet, gesät, gepflegt, geerntet).
## Kein globaler Freischalter: ein Wesen sät nur, wenn es die Keimung dieser Art selbst gesehen hat.

const LEVELS := ["gesehen", "essbar", "keimung", "gesaet", "gepflegt", "geerntet"]

var ctx: LifeContext
var cfg: Dictionary = {}
var fields: Dictionary = {}           # Bodenzelle des Ökosystems → {prepared_t, prepared_by, sown: {Art: kg}, sown_by: [IDs], sown_t, water_l}
var water_in: Dictionary = {}         # Gefäß-ID → Liter Wasser darin
var salt_in: Dictionary = {}          # Alpha 1.11 (D19): Gefäß-ID → gelöstes Salz [kg] (Meerwasser)
var salt_solid: Dictionary = {}       # Alpha 1.11 (D19): Gefäß-ID → auskristallisiertes Salz [kg]
var book := {"seed_collected_dm": 0.0, "seed_from_food_kg": 0.0, "sown_dm": 0.0, "prepared_cells": 0, "weeded_dm": 0.0,
	"water_taken_l": 0.0, "water_poured_l": 0.0, "harvests": 0}
var _scan_acc: float = 0.0
var _hist_seen: int = 0


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not fields.is_empty() or not water_in.is_empty() or float(book["seed_collected_dm"]) > 0.0 or float(book["water_taken_l"]) > 0.0 \
		or not salt_solid.is_empty()


func eco() -> EcologySystem:
	return ctx.ecology if ctx.ecology != null and ctx.ecology.enabled() else null


func c(section: String) -> Dictionary:
	return cfg.get(section, {})


# ── Wissen (§14) ─────────────────────────────────

static func level(cr: Creature, sid: String) -> int:
	return int((cr.tech.get("agri", {}) as Dictionary).get(sid, -1))


static func raise(ctx_: LifeContext, cr: Creature, sid: String, lv: int, why: String = "") -> bool:
	var ag: Dictionary = cr.tech.get("agri", {})
	if int(ag.get(sid, -1)) >= lv:
		return false
	ag[sid] = lv
	cr.tech["agri"] = ag
	if lv >= 2:
		ctx_.log_event("agri_knowledge", [cr.id], {"species": sid, "level": LEVELS[lv], "why": why})
	return true


## Wahrnehmung (alle 30 s je Wesen in der Nähe): Pflanze gesehen, essbarer Teil gefunden (Nahrungsquelle im Gedächtnis),
## Keimling einer Art gesehen, deren essbaren Teil das Wesen kennt → „Keimung beobachtet“; eigener Keimling auf dem eigenen
## Feld → „gesät“ bestätigt. Ernte auf dem eigenen Feld → „geerntet“ (aus dem Verlauf der Handlungen).
func scan(dt: float) -> void:
	var e := eco()
	if e == null:
		return
	_scan_acc += dt
	if _scan_acc < 30.0:
		return
	_scan_acc = 0.0
	for cid in SaveManager.sorted_keys(ctx.creatures):
		var cr: Creature = ctx.creatures[cid]
		if not cr.alive:
			continue
		for fid in cr.food_memory:
			if ctx.foods.has(fid):
				var f: FoodSource = ctx.foods[fid]
				var sp := _species_of_food(f)
				if sp != "":
					raise(ctx, cr, sp, 1, "essbarer Teil gefunden")
		for pid in e.plants_near(cr.position, 6.0):
			var pl: Plant = e.plants[pid]
			if not pl.alive():
				continue
			if level(cr, pl.species) < 0:
				raise(ctx, cr, pl.species, 0, "gesehen")
			if pl.stage == "keimling" and level(cr, pl.species) >= 1:
				if raise(ctx, cr, pl.species, 2, "Keimling gesehen"):
					ctx.publish({"type": "germination_seen", "actor": cr.id, "target": 0, "position": pl.position,
						"consequences": {"species": pl.species, "plant": pl.id}, "visibility_m": 0.0})
				var fd: Dictionary = fields.get(pl.cell, {})
				if not fd.is_empty() and cr.id in fd.get("sown_by", []):
					raise(ctx, cr, pl.species, 3, "eigene Saat gekeimt")
					if float(fd.get("water_l", 0.0)) > 0.0 or float(fd.get("prepared_t", -1.0)) >= 0.0:
						raise(ctx, cr, pl.species, 4, "eigenes Feld gepflegt")
	# Ernten auf dem eigenen Feld
	var hist: Array = ctx.executor.history
	for i in range(maxi(0, hist.size() - 200), hist.size()):
		var h: Dictionary = hist[i]
		if str(h.get("status", "")) != "succeeded" or not str(h.get("type", "")) in ["pick_up", "eat", "harvest_part"]:
			continue
		var t := float(h.get("end_t", h.get("t", 0.0)))
		if t <= float(_hist_seen):
			continue
		var cr2: Creature = ctx.creatures.get(int(h.get("actor", 0)), null)
		var src := int(h.get("target", 0))
		if cr2 == null or not ctx.foods.has(src):
			continue
		var f2: FoodSource = ctx.foods[src]
		var fd2: Dictionary = fields.get(e.cell_of(f2.position), {})
		if not fd2.is_empty() and cr2.id in fd2.get("sown_by", []):
			var sp2 := _species_of_food(f2)
			if sp2 != "" and raise(ctx, cr2, sp2, 5, "auf dem eigenen Feld geerntet"):
				book["harvests"] = int(book["harvests"]) + 1
				ctx.publish({"type": "own_harvest", "actor": cr2.id, "target": src, "position": f2.position,
					"consequences": {"species": sp2, "cell": e.cell_of(f2.position)}, "visibility_m": 8.0})
	_hist_seen = int(ctx.now())


func _species_of_food(f: FoodSource) -> String:
	var e := eco()
	if e == null:
		return ""
	for pid in e.plants_near(f.position, 0.6):
		var pl: Plant = e.plants[pid]
		if pl.food_id == f.id:
			return pl.species
	return ""


# ── Saat ─────────────────────────────────────────

## Körner (Portion) als Saat: welche Art? (agriculture.json → seed.food_seed)
func seed_species_of_food(food_id: String) -> String:
	return str(c("seed").get("food_seed", {}).get(food_id, ""))


## Saat aus der Samenbank der Zelle unter dem Wesen sammeln (höchstens collect_max_kg) → Stück „Saatgut“.
func collect_seed(cr: Creature, sid: String) -> Dictionary:
	var e := eco()
	if e == null:
		return {"ok": false, "message": "kein Ökosystem"}
	var cell := e.cell_of(cr.position)
	var bank: Dictionary = e.seeds.get(cell, {})
	var have := float(bank.get(sid, 0.0))
	var kg := minf(have, float(c("seed").get("collect_max_kg", 0.05)))
	if kg < float(c("sow").get("min_kg", 0.002)):
		return {"ok": false, "message": "hier liegen keine Samen von %s (%.1f g)" % [str(e.species(sid).get("name", sid)), have * 1000.0]}
	var sp := e.species(sid)
	var n := kg * float(sp.get("n_frac", {}).get("fruit", 0.0))
	bank[sid] = have - kg
	if float(bank[sid]) <= 1e-15:
		bank.erase(sid)
	if bank.is_empty():
		e.seeds.erase(cell)
	e.book["exported_dm"] += kg
	e.book["n_exported"] += n
	book["seed_collected_dm"] = float(book["seed_collected_dm"]) + kg
	var r := ConstructionSystem.new_piece(ctx, "plant_tissue", "bundle", Vector3(0.05, 0.03, 0.03), 293.15, cr.position, "gesammelt:#%d" % cr.id, "Saatgut %s" % str(sp.get("name", sid)), false, 0.0, kg / 400.0)
	if not r.get("ok", false):
		return r
	var mp: MaterialPiece = r["piece"]
	mp.thermal_energy_j *= kg / maxf(1e-9, mp.mass_kg)   # gleiche Temperatur (vorher blieb die Wärme der größeren Masse – heiß)
	mp.mass_kg = kg
	mp.lithic = {"kind": "seed", "species": sid, "dm_kg": kg, "n_kg": n}
	return {"ok": true, "id": mp.id, "message": "%.1f g Samen von %s gesammelt" % [kg * 1000.0, str(sp.get("name", sid))]}


static func is_seed(ctx_: LifeContext, id: int) -> bool:
	var mp: MaterialPiece = ctx_.material_pieces.get(id, null)
	return mp != null and str(mp.lithic.get("kind", "")) == "seed"


# ── Feld ─────────────────────────────────────────

## Boden der Zelle vorbereiten: Pflanzen anderer Arten (keep = die Art, die gesät werden soll) werden ausgerissen (Streu),
## der Boden gelockert. work_j = Fläche × work_j_per_m2 ÷ Werkzeugfaktor.
func prepare(cr: Creature, pos: Vector3, keep: String, tool_factor: float) -> Dictionary:
	var e := eco()
	if e == null:
		return {"ok": false, "message": "kein Ökosystem"}
	var cell := e.cell_of(pos)
	if e.land_of(cell) < 0.5:
		return {"ok": false, "message": "kein Land"}
	var weeded := 0.0
	var n_w := 0
	for pid in e.plants_near(pos, e.grid_m):
		var pl: Plant = e.plants[pid]
		if pl.cell != cell or not pl.alive() or pl.species == keep:
			continue
		if str(e.species(pl.species).get("form", "")) in ["baum"]:
			continue          # Bäume bleiben (dafür gibt es Beil und Feuer)
		weeded += pl.living_dm()
		e.kill(pl, "gejätet von #%d" % cr.id, ctx.foods, ctx.ledger)
		n_w += 1
	var fd: Dictionary = fields.get(cell, {"sown": {}, "sown_by": [], "water_l": 0.0})
	fd["prepared_t"] = snappedf(ctx.now(), 0.1)
	fd["prepared_by"] = cr.id
	fields[cell] = fd
	_apply_boost(cell)
	book["prepared_cells"] = int(book["prepared_cells"]) + 1
	book["weeded_dm"] = float(book["weeded_dm"]) + weeded
	ctx.publish({"type": "soil_prepared", "actor": cr.id, "target": 0, "position": pos,
		"consequences": {"cell": cell, "weeded": n_w, "weeded_dm": snappedf(weeded, 0.0001)}, "visibility_m": 10.0})
	return {"ok": true, "cell": cell, "message": "Boden vorbereitet (Zelle %d, %d Pflanzen gejätet, %.0f g)" % [cell, n_w, weeded * 1000.0]}


func work_j(pos: Vector3, tool_factor: float) -> float:
	var e := eco()
	var area := e.grid_m * e.grid_m if e != null else 4.0
	return area * float(c("soil").get("work_j_per_m2", 3000.0)) / maxf(0.1, tool_factor)


func prepared(cell: int) -> bool:
	var fd: Dictionary = fields.get(cell, {})
	if fd.is_empty() or float(fd.get("prepared_t", -1.0)) < 0.0:
		return false
	var day := ctx.day_night.day_length_s if ctx.day_night != null else 900.0
	return ctx.now() - float(fd["prepared_t"]) <= float(c("soil").get("prepared_days", 16.0)) * day


func _apply_boost(cell: int) -> void:
	var e := eco()
	if e == null:
		return
	if prepared(cell):
		e.germ_boost[cell] = float(c("soil").get("germ_factor", 3.0))
	else:
		e.germ_boost.erase(cell)


## Täglich: abgelaufene Felder verlieren den Vorteil (die Saat bleibt in der Samenbank).
func refresh_boosts() -> void:
	for cell in fields.keys():
		_apply_boost(int(cell))


## Säen: ein Saatgut-Stück oder eine Portion Körner (verbraucht) in die Samenbank der Zelle.
func sow(cr: Creature, obj_id: int, pos: Vector3) -> Dictionary:
	var e := eco()
	if e == null:
		return {"ok": false, "message": "kein Ökosystem"}
	var cell := e.cell_of(pos)
	if e.land_of(cell) < 0.5:
		return {"ok": false, "message": "kein Land"}
	var sid := ""
	var dm := 0.0
	var n := 0.0
	if is_seed(ctx, obj_id):
		var mp: MaterialPiece = ctx.material_pieces[obj_id]
		sid = str(mp.lithic["species"])
		dm = float(mp.lithic.get("dm_kg", mp.mass_kg))
		n = float(mp.lithic.get("n_kg", 0.0))
		if cr.held_object_id == obj_id:
			cr.held_object_id = 0
			cr.hold_mode = ""
		ConstructionSystem.remove_piece(ctx, obj_id)
	elif ctx.items.has(obj_id):
		var it: FoodItem = ctx.items[obj_id]
		sid = seed_species_of_food(it.food_id)
		if sid == "":
			return {"ok": false, "message": "%s keimt nicht (keine Saat)" % it.food_id}
		var w := float(ctx.ecology_cfg("foods").get(it.food_id, {}).get("water_content", 0.14))
		dm = it.mass_kg * (1.0 - w)
		n = dm * float(e.species(sid).get("n_frac", {}).get("fruit", 0.0))
		ctx.ledger.sown_kg += it.mass_kg
		book["seed_from_food_kg"] = float(book["seed_from_food_kg"]) + it.mass_kg
		if cr.carried_item_id == obj_id:
			cr.carried_item_id = 0
		if cr.held_object_id == obj_id:
			cr.held_object_id = 0
		it.carrier_id = 0
		FoodStoreSystem.forget_item(ctx, obj_id)
		ctx.remove_item(obj_id, "gesät von #%d" % cr.id)
	else:
		return {"ok": false, "message": "keine Saat"}
	e._bank_add(cell, sid, dm)
	e.book["added_dm"] += dm
	e.book["n_added"] += n
	e._occ_dirty = true
	var fd: Dictionary = fields.get(cell, {"sown": {}, "sown_by": [], "water_l": 0.0, "prepared_t": -1.0})
	var sw: Dictionary = fd.get("sown", {})
	sw[sid] = snappedf(float(sw.get(sid, 0.0)) + dm, 1e-9)
	fd["sown"] = sw
	if not cr.id in fd.get("sown_by", []):
		(fd["sown_by"] as Array).append(cr.id)
	fd["sown_t"] = snappedf(ctx.now(), 0.1)
	fields[cell] = fd
	_apply_boost(cell)
	book["sown_dm"] = float(book["sown_dm"]) + dm
	ctx.publish({"type": "seed_sown", "actor": cr.id, "target": 0, "position": pos,
		"consequences": {"cell": cell, "species": sid, "dm_kg": snappedf(dm, 1e-6), "prepared": prepared(cell)}, "visibility_m": 10.0})
	return {"ok": true, "cell": cell, "species": sid, "message": "%.1f g %s gesät (Zelle %d%s)" % [dm * 1000.0, str(e.species(sid).get("name", sid)), cell, ", vorbereitet" if prepared(cell) else ""]}


# ── Wasser ───────────────────────────────────────

## Fassungsvermögen eines Gefäßes [l] (0 = nicht dicht): genähter Hautbeutel (Verbund mit Naht) oder abgedichteter Korb.
func capacity_l(id: int) -> float:
	var wc := c("water")
	if ctx.assemblies.has(id):
		var a: Assembly = ctx.assemblies[id]
		var sewn := false
		for cn in a.connections:
			if str(cn.get("method", "")) == "naht":
				sewn = true
		if not sewn:
			return 0.0
		var area := 0.0
		for pid in a.part_ids:
			var p: MaterialPiece = ctx.material_pieces.get(pid, null)
			if p != null and str(p.lithic.get("part", "")) == "hide":
				area += p.dims_m.x * p.dims_m.y
		return minf(float(wc.get("max_l", 8.0)), area * float(wc.get("bag_l_per_m2", 6.0)))
	var mp: MaterialPiece = ctx.material_pieces.get(id, null)
	if mp != null and str(mp.lithic.get("kind", "")) == "basket" and bool(mp.lithic.get("sealed", false)):
		return minf(float(wc.get("max_l", 8.0)), float(mp.lithic.get("cavity_m3", mp.cavity_m3)) * 1000.0)
	# Alpha 1.13: gebranntes Tongefäß (nicht gerissen) – hält Wasser; ungebrannter Ton weicht auf (ClaySystem.soak)
	if mp != null and ClaySystem.holds_water(mp) and str(mp.lithic.get("product", "")) == "gefaess":
		return minf(float(wc.get("max_l", 8.0)), mp.cavity_m3 * 1000.0)
	# Alpha 1.11 (D19): abgedichtete Matte = flache Pfanne (Salzpfanne), fasst pan_depth_m Wasser über ihrer Fläche
	if mp != null and str(mp.lithic.get("kind", "")) == "mat" and bool(mp.lithic.get("sealed", false)):
		return mp.dims_m.x * mp.dims_m.y * float(c("salt").get("pan_depth_m", 0.01)) * 1000.0
	return 0.0


## Alpha 1.11 (D19): offene Wasserfläche eines Gefäßes [m²] (Verdunstung): Pfanne = Mattenfläche, Korb = Grundfläche
## des Hohlraums, Beutel bag_open_m2.
func open_area_m2(id: int) -> float:
	var mp: MaterialPiece = ctx.material_pieces.get(id, null)
	if mp != null and str(mp.lithic.get("kind", "")) == "mat":
		return mp.dims_m.x * mp.dims_m.y
	if mp != null and str(mp.lithic.get("kind", "")) == "basket":
		return pow(maxf(1e-9, float(mp.lithic.get("cavity_m3", mp.cavity_m3))), 2.0 / 3.0)
	return float(c("salt").get("bag_open_m2", 0.04))


## Korb abdichten: mit einer Portion Fett (F006, verbraucht ≥ 50 g) oder einem Stück Lehm/Ton (≥ 300 g).
func seal_basket(cr: Creature, basket_id: int, sealant_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(basket_id, null)
	if mp == null or not str(mp.lithic.get("kind", "")) in ["basket", "mat"]:
		return {"ok": false, "message": "kein Korb und keine Matte"}
	if ctx.items.has(sealant_id) and (ctx.items[sealant_id] as FoodItem).food_id == "F006" and (ctx.items[sealant_id] as FoodItem).mass_kg >= 0.05:
		var it: FoodItem = ctx.items[sealant_id]
		if cr.carried_item_id == sealant_id:
			cr.carried_item_id = 0
		it.carrier_id = 0
		FoodStoreSystem.forget_item(ctx, sealant_id)
		ctx.remove_item(sealant_id, "zum Abdichten verbraucht")
		ctx.ledger.used_kg += it.mass_kg                 # Nahrungsbilanz: als Werkstoff verbraucht
		var e_add := mp.thermal_energy_j * it.mass_kg / maxf(1e-9, mp.mass_kg)   # bei gleicher Temperatur (Wärme aus der Umgebung)
		ctx.sim.thermal.environment_energy_j -= e_add
		mp.thermal_energy_j += e_add
		mp.mass_kg += it.mass_kg
	elif ctx.material_pieces.has(sealant_id) and (ctx.material_pieces[sealant_id] as MaterialPiece).material_id == "clay" and (ctx.material_pieces[sealant_id] as MaterialPiece).mass_kg >= 0.3:
		var cl: MaterialPiece = ctx.material_pieces[sealant_id]
		mp.thermal_energy_j += cl.thermal_energy_j
		mp.mass_kg += cl.mass_kg
		ConstructionSystem.remove_piece(ctx, sealant_id)
	else:
		return {"ok": false, "message": "keine Abdichtung (Fett ≥ 50 g oder Lehm ≥ 300 g)"}
	mp.lithic["sealed"] = true
	var pan := str(mp.lithic.get("kind", "")) == "mat"
	mp.label = "Pfanne (abgedichtete Matte)" if pan else "Korb (abgedichtet)"
	return {"ok": true, "message": "%s #%d abgedichtet (fasst %.1f l)" % ["Matte" if pan else "Korb", basket_id, capacity_l(basket_id)]}


## Spalte mit Wasser in Reichweite (Index der Wasserspalte) oder −1.
func water_col_near(pos: Vector3, r: float = 1.5) -> int:
	var wa: WaterSystem = ctx.world.water if ctx.world != null else null
	if wa == null:
		return -1
	var best := -1
	var bd := 1e9
	var cs := ctx.terrain.cell_size()
	var c0 := ctx.nav.world_to_col(pos)
	var k := int(ceil(r / cs))
	for dz in range(-k, k + 1):
		for dx in range(-k, k + 1):
			var x := c0.x + dx
			var z := c0.y + dz
			if x < 0 or z < 0 or x >= wa.w or z >= wa.d:
				continue
			var i := x + wa.w * z
			if wa.amount[i] > 0.01:
				var d := Vector2(dx, dz).length() * cs
				if d <= r and d < bd:
					bd = d
					best = i
	return best


## Wasser schöpfen: aus der Gewässerspalte in das gehaltene dichte Gefäß (Wasserkreislauf: Abgang „geschöpft“).
func fill(cr: Creature, container_id: int) -> Dictionary:
	var cap := capacity_l(container_id)
	if cap <= 0.0:
		# Alpha 1.13: ein ungebranntes Tongefäß ins Wasser getaucht weicht auf und verliert seine Form
		var cl: MaterialPiece = ctx.material_pieces.get(container_id, null)
		if cl != null and ClaySystem.is_body(cl) and float(cl.lithic.get("fired", 0.0)) < 1.0 and cl.cavity_m3 > 0.0 and water_col_near(cr.position) >= 0:
			var sk := ClaySystem.soak(ctx, cl)
			ctx.publish({"type": "clay_softened", "actor": cr.id, "target": cl.id, "position": cl.position, "consequences": {"fired": false}, "visibility_m": 5.0})
			return {"ok": false, "code": "softened", "message": str(sk.get("message", ""))}
		return {"ok": false, "message": "kein dichtes Gefäß"}
	var hy = ctx.climate.hydro if ctx.climate != null and ctx.climate.enabled else null
	if hy == null:
		return {"ok": false, "message": "kein Wasserkreislauf auf dieser Karte"}
	var i := water_col_near(cr.position)
	if i < 0:
		return {"ok": false, "message": "kein Wasser in Reichweite"}
	var wa: WaterSystem = ctx.world.water
	var free_l := cap - float(water_in.get(container_id, 0.0))
	var take_m3 := minf(free_l * 0.001, wa.amount[i] * 0.5)
	if take_m3 <= 1e-6:
		return {"ok": false, "message": "Gefäß voll"}
	wa.amount[i] -= take_m3
	wa.activate(i)
	hy.totals["water_net_m3"] = float(hy.totals["water_net_m3"]) - take_m3
	hy.totals["taken_m3"] = float(hy.totals.get("taken_m3", 0.0)) + take_m3
	water_in[container_id] = float(water_in.get(container_id, 0.0)) + take_m3 * 1000.0
	book["water_taken_l"] = float(book["water_taken_l"]) + take_m3 * 1000.0
	# Alpha 1.11 (D19): Meerwasser bringt gelöstes Salz mit (aus dem offenen Meer, das die Gezeiten nachfüllen)
	var sea := is_sea_col(i)
	if sea:
		var skg := take_m3 * 1000.0 * float(c("salt").get("sea_kg_per_l", 0.0359))
		salt_in[container_id] = float(salt_in.get(container_id, 0.0)) + skg
		book["salt_from_sea_kg"] = float(book.get("salt_from_sea_kg", 0.0)) + skg
	return {"ok": true, "l": take_m3 * 1000.0, "sea": sea, "message": "%.1f l %s geschöpft (im Gefäß %.1f von %.1f l)" % [take_m3 * 1000.0, "Meerwasser" if sea else "Wasser", float(water_in[container_id]), cap]}


## Alpha 1.11 (D19): Spalte des Meeres (Gezeitengebiet der Insel)?
func is_sea_col(i: int) -> bool:
	var w = ctx.world
	return w != null and i >= 0 and i < w.sea_mask.size() and w.sea_mask[i] == 1


## Gießen: das Wasser des Gefäßes in die Bodenfeuchte der Stelle (Wasserkreislauf: Zugang „gegossen“).
func pour(cr: Creature, container_id: int, pos: Vector3) -> Dictionary:
	var l := float(water_in.get(container_id, 0.0))
	if l <= 1e-6:
		return {"ok": false, "message": "kein Wasser im Gefäß"}
	var hy = ctx.climate.hydro if ctx.climate != null and ctx.climate.enabled else null
	if hy == null:
		return {"ok": false, "message": "kein Wasserkreislauf"}
	var col := ctx.nav.world_to_col(pos)
	var gi: int = clampi(col.x / hy.per, 0, hy.gw - 1) + clampi(col.y / hy.per, 0, hy.gh - 1) * hy.gw
	if float(hy.land_m2[gi]) <= 0.0:
		return {"ok": false, "message": "kein Land zum Gießen"}
	# höchstens bis zur Speicherfähigkeit des Bodens; der Rest bleibt im Gefäß
	var free_m3 := maxf(0.0, (float(hy.p["soil_capacity_mm"]) - hy.soil_mm[gi]) * float(hy.land_m2[gi]) * 0.001)
	var m3 := minf(l * 0.001, free_m3)
	if m3 <= 1e-9:
		return {"ok": false, "message": "der Boden ist schon gesättigt"}
	l = m3 * 1000.0
	hy.soil_mm[gi] += m3 * 1000.0 / float(hy.land_m2[gi])
	hy.totals["poured_m3"] = float(hy.totals.get("poured_m3", 0.0)) + m3
	var l_before := float(water_in[container_id])
	water_in[container_id] = float(water_in[container_id]) - l
	if salt_in.has(container_id):
		# Alpha 1.11 (D19): gelöstes Salz geht anteilig mit in den Boden (Bodensalz nicht weiter modelliert)
		var sk := float(salt_in[container_id]) * l / maxf(1e-9, l_before)
		salt_in[container_id] = float(salt_in[container_id]) - sk
		book["salt_to_soil_kg"] = float(book.get("salt_to_soil_kg", 0.0)) + sk
		if float(water_in[container_id]) <= 1e-9:
			book["salt_to_soil_kg"] = float(book["salt_to_soil_kg"]) + float(salt_in[container_id])
			salt_in.erase(container_id)
	if float(water_in[container_id]) <= 1e-9:
		water_in.erase(container_id)
	book["water_poured_l"] = float(book["water_poured_l"]) + l
	var e := eco()
	if e != null:
		var cell := e.cell_of(pos)
		if fields.has(cell):
			(fields[cell] as Dictionary)["water_l"] = snappedf(float((fields[cell] as Dictionary).get("water_l", 0.0)) + l, 1e-6)
			if not ((fields[cell] as Dictionary).get("sown", {}) as Dictionary).is_empty():
				ctx.publish({"type": "field_watered", "actor": cr.id, "target": 0, "position": pos, "consequences": {"cell": cell, "l": snappedf(l, 0.001)}, "visibility_m": 8.0})
	return {"ok": true, "l": l, "message": "%.1f l gegossen (Bodenfeuchte dort %.0f %%)" % [l, 100.0 * hy.soil_fraction_at(col.x, col.y)]}


## Wasserbilanz der Gefäße: geschöpft = gegossen + in Gefäßen [l].
func water_error_l() -> float:
	var inside := 0.0
	for k in water_in:
		inside += float(water_in[k])
	return float(book["water_taken_l"]) - float(book["water_poured_l"]) - float(book.get("water_used_l", 0.0)) - inside - float(book.get("water_to_ferment_l", 0.0)) - float(book.get("water_evaporated_l", 0.0))   # Alpha 1.13: verarbeitet (Ton, Kalk, Kochen); 1.11 D19: Gären, Verdunsten


# ── Alpha 1.11 (D19): Salz aus Meerwasser ────────

## Verdunstung aus Gefäßen mit Salzwasser (am Boden, nicht getragen, ohne Regen): Leistung der Sonne (Licht × sun_w_m2 ×
## absorb) plus Grundverdunstung night_mm_day; Verdampfungswärme 2,45 MJ/kg aus der Sonne (außerhalb der Wärmebilanz der
## Welt; im Buch als latent_j). Übersteigt das Salz die Löslichkeit (0,36 kg je kg Wasser), kristallisiert der Rest aus.
## Süßwasser in Gefäßen verdunstet nicht (Vereinfachung, wie bis 1.11).
func salt_step(dt: float) -> int:
	if salt_in.is_empty():
		return 0
	var sc := c("salt")
	var h := dt / 3600.0 * (24.0 * 3600.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0
	var light := 0.0
	var rain := false
	if ctx.climate != null and ctx.climate.enabled and ctx.day_night != null:
		light = float(ctx.day_night.light(ctx.now()))
		rain = float(ctx.climate.weather.rain_mm_h) > 0.05 or bool(ctx.climate.weather.snowing)
	if rain:
		return 0
	var n := 0
	for vid in SaveManager.sorted_keys(salt_in):
		if ConstructionSystem.carrier_of(ctx, int(vid)) != 0:
			continue
		var l := float(water_in.get(vid, 0.0))
		if l <= 1e-9:
			continue
		var area := open_area_m2(int(vid))
		var q_w := area * light * float(sc.get("sun_w_m2", 600.0)) * float(sc.get("absorb", 0.7))
		var kg := q_w * h * 3600.0 / float(sc.get("latent_j_kg", 2450000.0)) + area * float(sc.get("night_mm_day", 0.5)) * h / 24.0
		kg = minf(kg, l)
		water_in[vid] = l - kg
		book["water_evaporated_l"] = float(book.get("water_evaporated_l", 0.0)) + kg
		book["latent_j"] = float(book.get("latent_j", 0.0)) + kg * float(sc.get("latent_j_kg", 2450000.0))
		var w_left := float(water_in[vid])
		var sol := float(sc.get("solubility_kg_per_kg", 0.36)) * w_left
		if float(salt_in[vid]) > sol:
			var cr_kg := float(salt_in[vid]) - sol
			salt_in[vid] = sol
			var first := float(salt_solid.get(vid, 0.0)) <= 0.0
			salt_solid[vid] = float(salt_solid.get(vid, 0.0)) + cr_kg
			if first:
				ctx.publish({"type": "salt_crystals", "actor": 0, "target": int(vid), "position": ctx.position_of(int(vid)) if ctx.position_of(int(vid)) != null else Vector3.ZERO,
					"consequences": {"kg": snappedf(cr_kg, 0.0001)}, "visibility_m": 3.0})
		if w_left <= 1e-9:
			water_in.erase(vid)
			salt_solid[vid] = float(salt_solid.get(vid, 0.0)) + float(salt_in[vid])
			salt_in.erase(vid)
		n += 1
	return n


## Alpha 1.13 (D19): Salzwasser kocht im Tongefäß am Feuer ein (FireSystem._cook nimmt das Wasser): über der Löslichkeit
## kristallisiert Salz aus – Salzsieden. Rückgabe: neu auskristallisiert [kg].
func concentrate(vid: int, actor: int = 0) -> float:
	if not salt_in.has(vid):
		return 0.0
	var w_left := float(water_in.get(vid, 0.0))
	var sol := float(c("salt").get("solubility_kg_per_kg", 0.36)) * w_left
	var cr_kg := 0.0
	if w_left <= 1e-9:
		cr_kg = float(salt_in[vid])
		salt_in.erase(vid)
		water_in.erase(vid)
	elif float(salt_in[vid]) > sol:
		cr_kg = float(salt_in[vid]) - sol
		salt_in[vid] = sol
	if cr_kg <= 0.0:
		return 0.0
	var first := float(salt_solid.get(vid, 0.0)) <= 0.0
	salt_solid[vid] = float(salt_solid.get(vid, 0.0)) + cr_kg
	if first:
		var p = ctx.position_of(vid)
		ctx.publish({"type": "salt_boiled", "actor": actor, "target": vid, "position": p if p != null else Vector3.ZERO,
			"consequences": {"kg": snappedf(cr_kg, 0.0001)}, "visibility_m": 4.0})
	return cr_kg


## Salz aus dem Gefäß kratzen: ein Salzstück (Klumpen) beim Wesen; nur auskristallisiertes Salz.
func scrape_salt(cr: Creature, vessel_id: int) -> Dictionary:
	var kg := float(salt_solid.get(vessel_id, 0.0))
	if kg < float(c("salt").get("min_scrape_kg", 0.005)):
		return {"ok": false, "message": "kein Salz zum Abkratzen"}
	var t_k := (float(ctx.climate.air_c(cr.position)) if ctx.climate != null and ctx.climate.enabled else 18.0) + 273.15
	var mat: MaterialDefinition = ctx.sim.materials.get_material("salt")
	if mat == null:
		return {"ok": false, "message": "Material salt fehlt"}
	var v := kg / mat.density
	var d := pow(6.0 * v / PI, 1.0 / 3.0)
	var r := ConstructionSystem.new_piece(ctx, "salt", "lump", Vector3(d, d, d), t_k, cr.position, "salz_abgekratzt", "Salz")
	if not r.get("ok", false):
		return r
	var mp: MaterialPiece = r["piece"]
	# Wärme des Salzes kommt aus der Umgebung (gleiche Temperatur)
	ctx.sim.thermal.environment_energy_j -= mp.thermal_energy_j
	mp.lithic["kind"] = "salz"
	cr.tech["salt_known"] = true            # Wissen: Salz aus verdunstetem Meerwasser
	salt_solid.erase(vessel_id)
	book["salt_scraped_kg"] = float(book.get("salt_scraped_kg", 0.0)) + mp.mass_kg
	book["salt_round_kg"] = float(book.get("salt_round_kg", 0.0)) + (kg - mp.mass_kg)
	ctx.publish({"type": "salt_scraped", "actor": cr.id, "target": mp.id, "position": cr.position, "consequences": {"kg": snappedf(mp.mass_kg, 0.0001), "vessel": vessel_id}, "visibility_m": 4.0})
	return {"ok": true, "piece_id": mp.id, "message": "%.0f g Salz aus Gefäß #%d gekratzt" % [mp.mass_kg * 1000.0, vessel_id]}


## Salzbilanz: aus dem Meer = gelöst + kristallin + abgekratzt + in den Boden (+ Rundung beim Abkratzen).
func salt_error_kg() -> float:
	var inside := 0.0
	for k in salt_in:
		inside += float(salt_in[k])
	for k in salt_solid:
		inside += float(salt_solid[k])
	return float(book.get("salt_from_sea_kg", 0.0)) - inside - float(book.get("salt_scraped_kg", 0.0)) - float(book.get("salt_to_soil_kg", 0.0)) - float(book.get("salt_round_kg", 0.0)) \
		- float(book.get("salt_to_ferment_kg", 0.0))


# ── Spielstand ───────────────────────────────────

func to_dict() -> Dictionary:
	var f := {}
	for k in SaveManager.sorted_keys(fields):
		f[str(k)] = (fields[k] as Dictionary).duplicate(true)
	var w := {}
	for k in water_in:
		w[str(k)] = water_in[k]
	var d := {"farm_on": true, "fields": f, "water_in": w, "book": book.duplicate(), "hist_seen": _hist_seen}
	if not salt_in.is_empty() or not salt_solid.is_empty():
		var si := {}
		for k in SaveManager.sorted_keys(salt_in):
			si[str(k)] = salt_in[k]
		var ss := {}
		for k in SaveManager.sorted_keys(salt_solid):
			ss[str(k)] = salt_solid[k]
		d["salt_in"] = si
		d["salt_solid"] = ss
	return d


func from_dict(d: Dictionary) -> Array:
	fields.clear()
	water_in.clear()
	for k in d.get("fields", {}):
		var fd: Dictionary = (d["fields"][k] as Dictionary).duplicate(true)
		var sb: Array = []
		for v in fd.get("sown_by", []):
			sb.append(int(v))
		fd["sown_by"] = sb
		if fd.has("prepared_by"):
			fd["prepared_by"] = int(fd["prepared_by"])
		fields[int(k)] = fd
	for k in d.get("water_in", {}):
		water_in[int(k)] = float(d["water_in"][k])
	salt_in.clear()
	salt_solid.clear()
	for k in d.get("salt_in", {}):
		salt_in[int(k)] = float(d["salt_in"][k])
	for k in d.get("salt_solid", {}):
		salt_solid[int(k)] = float(d["salt_solid"][k])
	for k in d.get("book", {}):
		book[k] = d["book"][k]
	_hist_seen = int(d.get("hist_seen", 0))
	refresh_boosts()
	return []


func audit() -> Array:
	var p: Array = []
	if absf(water_error_l()) > 1e-6:
		p.append("Landwirtschaft: Wasser der Gefäße nicht geschlossen (%.6f l)" % water_error_l())
	if absf(salt_error_kg()) > 1e-6:
		p.append("Salz: Bilanz nicht geschlossen (%.6f kg)" % salt_error_kg())
	for k in water_in:
		if not ctx.assemblies.has(int(k)) and not ctx.material_pieces.has(int(k)):
			p.append("Landwirtschaft: Wasser in fehlendem Gefäß #%d" % int(k))
	return p
