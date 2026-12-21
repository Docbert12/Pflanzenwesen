class_name ExtractSystem
extends RefCounted
## Alpha 1.13 (D19 „Auszüge“): in einem gebrannten Tongefäß mit Wasser einweichen oder auskochen.
## Quelle: eine Portion (Pflanzenteil, Art = FoodItem.kind) oder ein Stück Asche; ihr löslicher Anteil (ceramics.json →
## extract.sources) geht nach 1 − e^(−k·t) in die Lösung (k einweichen < k kochen; kochen = Gefäß am Feuer). Der Rest bleibt als
## Trester im Gefäß. Verdampft das Wasser beim Kochen ganz, bleibt der Stoff als Rückstand; Pottasche wird ein Stück (Material potash).
## Verwendung: Farbstoff → Färben (Faser, Schnur, Textil, Haut), Gerbstoff → Lohgerben einer Haut, Wirkstoff → trinken (wirkt
## wie die entsprechende Menge Blätter) oder als Pfeilgift (Giftpflanze), Pottasche → Glas.
## Bilanz: hinein = gelöst + ungelöst + Trester + Rückstand + heraus (Portionen, Färben, Gerben, Pfeile, Pottasche).
## Nahrungsbilanz: eine eingelegte Portion ist „als Werkstoff verbraucht“, eine entnommene Portion kommt „aus einem Auszug“.

var ctx: LifeContext
var vessels: Dictionary = {}          # Gefäß-ID → {load: {Stoff: kg}, sol: {Stoff: kg}, dry: {Stoff: kg}, trester_kg, by, boiling}
var book := {"in_kg": 0.0, "out_kg": 0.0, "trester_out_kg": 0.0}


func setup(p_ctx: LifeContext) -> void:
	ctx = p_ctx


func ecfg() -> Dictionary:
	return ctx.db.config("ceramics").get("extract", {}) if ctx.db != null else {}


func active() -> bool:
	return not vessels.is_empty() or float(book["in_kg"]) > 0.0


## Löslicher Anteil einer Quelle: Portion (nach Art) oder Material.
func content_of(obj_id: int) -> Dictionary:
	var src: Dictionary = ecfg().get("sources", {})
	if ctx.items.has(obj_id):
		return src.get(str((ctx.items[obj_id] as FoodItem).kind), {})
	var mp: MaterialPiece = ctx.material_pieces.get(obj_id, null)
	if mp != null:
		return src.get(mp.material_id, {})
	return {}


func _vessel_ok(vid: int) -> bool:
	var v: MaterialPiece = ctx.material_pieces.get(vid, null)
	return v != null and ClaySystem.holds_water(v) and str(v.lithic.get("product", "")) == "gefaess"


## Eine Portion oder ein Stück ins Gefäß geben (es braucht Wasser: min_water_l_per_kg je kg).
func add(cr: Creature, vid: int, obj_id: int) -> Dictionary:
	if not _vessel_ok(vid):
		return {"ok": false, "message": "kein gebranntes Tongefäß"}
	var cont := content_of(obj_id)
	if cont.is_empty():
		return {"ok": false, "message": "daraus lässt sich nichts herauslösen"}
	var m := 0.0
	if ctx.items.has(obj_id):
		var it: FoodItem = ctx.items[obj_id]
		m = it.mass_kg
	else:
		m = (ctx.material_pieces[obj_id] as MaterialPiece).mass_kg
	var w := float(ctx.farm.water_in.get(vid, 0.0)) if ctx.farm != null else 0.0
	if w < m * float(ecfg().get("min_water_l_per_kg", 2.0)):
		return {"ok": false, "message": "zu wenig Wasser im Gefäß (%.1f l, nötig %.1f l)" % [w, m * float(ecfg().get("min_water_l_per_kg", 2.0))]}
	var e: Dictionary = vessels.get(vid, {"load": {}, "sol": {}, "dry": {}, "trester_kg": 0.0, "by": cr.id if cr != null else 0})
	var sol_kg := 0.0
	for k in cont:
		var kg := m * float(cont[k])
		e["load"][k] = float(e["load"].get(k, 0.0)) + kg
		sol_kg += kg
	e["trester_kg"] = float(e["trester_kg"]) + m - sol_kg
	if ctx.items.has(obj_id):
		var it2: FoodItem = ctx.items[obj_id]
		if cr != null and cr.carried_item_id == obj_id:
			cr.carried_item_id = 0
		it2.carrier_id = 0
		FoodStoreSystem.forget_item(ctx, obj_id)
		ctx.remove_item(obj_id, "in einen Auszug")
		ctx.ledger.used_kg += m
	else:
		var mp: MaterialPiece = ctx.material_pieces[obj_id]
		if cr != null and cr.held_object_id == obj_id:
			cr.held_object_id = 0
		ctx.sim.thermal.environment_energy_j += mp.thermal_energy_j
		ConstructionSystem.remove_piece(ctx, obj_id)
	book["in_kg"] = float(book["in_kg"]) + m
	vessels[vid] = e
	return {"ok": true, "message": "%.0f g in Gefäß #%d eingelegt (löslich %.1f g: %s)" % [m * 1000.0, vid, sol_kg * 1000.0, ", ".join(cont.keys())]}


## Am Feuer (Kochgefäß wie FireSystem._cook): kochend, wenn ein Feuer nahe genug brennt und Wasser im Gefäß ist.
func boiling(vid: int) -> bool:
	var v: MaterialPiece = ctx.material_pieces.get(vid, null)
	if v == null or ctx.fire == null or not ctx.fire.active() or ctx.farm == null or float(ctx.farm.water_in.get(vid, 0.0)) <= 0.05:
		return false
	return float(ctx.fire.power_near(v.position, float(ctx.fire.cfg.get("cook_radius_m", 0.6)))["power_w"]) >= float(ctx.fire.cfg.get("cook_min_w", 200.0))


func step(dt: float) -> void:
	if vessels.is_empty():
		return
	var ec := ecfg()
	var h := dt / 3600.0 * (24.0 * 3600.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0
	for vid in SaveManager.sorted_keys(vessels):
		var e: Dictionary = vessels[vid]
		if not ctx.material_pieces.has(int(vid)):
			continue
		var w := float(ctx.farm.water_in.get(vid, 0.0)) if ctx.farm != null else 0.0
		if w <= 1e-9:
			# trocken: Gelöstes wird Rückstand
			for k in e["sol"].keys():
				e["dry"][k] = float(e["dry"].get(k, 0.0)) + float(e["sol"][k])
				e["sol"].erase(k)
			continue
		# Rückstand löst sich wieder, sobald Wasser da ist
		for k in e["dry"].keys():
			e["sol"][k] = float(e["sol"].get(k, 0.0)) + float(e["dry"][k])
			e["dry"].erase(k)
		var boil := boiling(int(vid))
		var first_boil := boil and not bool(e.get("boiled", false))
		e["boiled"] = bool(e.get("boiled", false)) or boil
		var kk := float(ec.get("k_boil_per_h" if boil else "k_soak_per_h", 0.03))
		for k in e["load"].keys():
			var l := float(e["load"][k])
			var d := l * (1.0 - exp(-kk * h))
			e["load"][k] = l - d
			e["sol"][k] = float(e["sol"].get(k, 0.0)) + d
		if first_boil:
			ctx.publish({"type": "extract_boiled", "actor": int(e.get("by", 0)), "target": int(vid), "position": (ctx.material_pieces[int(vid)] as MaterialPiece).position,
				"consequences": {"stoffe": e["load"].keys() + e["sol"].keys()}, "visibility_m": 4.0})


## Gelöster Anteil eines Stoffs (Summe über Gefäße oder in einem Gefäß).
func dissolved(vid: int, stoff: String) -> float:
	return float(vessels.get(vid, {}).get("sol", {}).get(stoff, 0.0))


func _take_sol(vid: int, stoff: String, kg: float) -> float:
	var e: Dictionary = vessels.get(vid, {})
	if e.is_empty():
		return 0.0
	var have := float(e["sol"].get(stoff, 0.0))
	var t := minf(have, kg)
	e["sol"][stoff] = have - t
	book["out_kg"] = float(book["out_kg"]) + t
	return t


## Auszug trinken: eine Portion F019 („Auszug“) aus dem Gefäß, mit dem Wirkstoff als Blattäquivalent (FoodItem.potency).
func take_drink(cr: Creature, vid: int) -> Dictionary:
	var e: Dictionary = vessels.get(vid, {})
	if e.is_empty() or cr.carried_item_id != 0:
		return {"ok": false, "message": "kein Auszug oder Hände voll"}
	var w := float(ctx.farm.water_in.get(vid, 0.0))
	var kg := minf(float(ecfg().get("take_kg", 0.2)), w)
	if kg <= 1e-6:
		return {"ok": false, "message": "kein Wasser im Gefäß"}
	var f := kg / w
	var wirk := ""
	var wkg := 0.0
	for k in e["sol"]:
		if str(k).begins_with("wirkstoff_") and float(e["sol"][k]) > wkg:
			wirk = str(k)
			wkg = float(e["sol"][k])
	var species := wirk.substr(10) if wirk != "" else ""
	var w_take := _take_sol(vid, wirk, wkg * f) if wirk != "" else 0.0
	ctx.farm.water_in[vid] = w - kg
	ctx.farm.book["water_used_l"] = float(ctx.farm.book.get("water_used_l", 0.0)) + kg
	var per_leaf := float(ecfg().get("sources", {}).get(species, {}).get(wirk, 1.0)) if species != "" else 1.0
	var it: FoodItem = ctx.create_item({"food_id": "F019", "kind": species if species != "" else "auszug", "energy_j_per_kg": 0.0, "nutrients_g_per_kg": 0.0}, kg + w_take, cr.id, cr.position, 0)
	it.potency = (w_take / per_leaf) / it.mass_kg if per_leaf > 0.0 else 0.0
	cr.carried_item_id = it.id
	ctx.ledger.from_extract_kg += it.mass_kg
	book["out_kg"] = float(book["out_kg"]) + kg
	book["water_drunk_kg"] = float(book.get("water_drunk_kg", 0.0)) + kg
	return {"ok": true, "item_id": it.id, "species": species, "message": "%.0f g Auszug genommen (%s, wirkt wie %.0f g Blätter)" % [it.mass_kg * 1000.0, species if species != "" else "ohne Wirkstoff", w_take / per_leaf * 1000.0]}


## Färben: ein Stück (Faser, Schnur, Textil, Haut) in die Farbe tauchen; braucht dye_per_kg × Masse gelösten Farbstoff.
func dye(cr: Creature, vid: int, piece_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(piece_id, null)
	if mp == null or not mp.material_id in ["plant_fiber", "hide", "sinew"]:
		return {"ok": false, "message": "nichts Färbbares (Faser, Schnur, Textil, Haut)"}
	var stoff := ""
	var best := 0.0
	for k in vessels.get(vid, {}).get("sol", {}):
		if str(k).begins_with("farbstoff_") and float(vessels[vid]["sol"][k]) > best:
			stoff = str(k)
			best = float(vessels[vid]["sol"][k])
	var need := mp.mass_kg * float(ecfg().get("dye_per_kg", 0.01))
	if stoff == "" or best < need:
		return {"ok": false, "message": "zu wenig Farbstoff gelöst (%.2f von %.2f g)" % [best * 1000.0, need * 1000.0]}
	var t := _take_sol(vid, stoff, need)
	mp.mass_kg += t
	mp.lithic["color"] = str(ecfg().get("colors", {}).get(stoff, stoff))
	mp.lithic["dye_kg"] = float(mp.lithic.get("dye_kg", 0.0)) + t
	book["dyed_kg"] = float(book.get("dyed_kg", 0.0)) + t
	ctx.publish({"type": "dyed", "actor": cr.id, "target": piece_id, "position": mp.position,
		"consequences": {"color": mp.lithic["color"], "material": mp.material_id, "kind": str(mp.lithic.get("kind", "")), "g": snappedf(t * 1000.0, 0.01)}, "visibility_m": 4.0})
	return {"ok": true, "message": "#%d %s gefärbt (%.2f g Farbstoff)" % [piece_id, mp.lithic["color"], t * 1000.0]}


## Lohgerben: eine saubere Haut in der Gerbbrühe; braucht tan_per_m2 × Fläche gelösten Gerbstoff.
func tan(cr: Creature, vid: int, hide_id: int) -> Dictionary:
	var mp: MaterialPiece = ctx.material_pieces.get(hide_id, null)
	if mp == null or str(mp.lithic.get("part", "")) != "hide":
		return {"ok": false, "message": "keine Haut"}
	if bool(mp.lithic.get("tanned", false)):
		return {"ok": false, "message": "schon gegerbt"}
	var area := mp.dims_m.x * mp.dims_m.y
	var need := area * float(ecfg().get("tan_per_m2", 0.05))
	if dissolved(vid, "gerbstoff") < need:
		return {"ok": false, "message": "zu wenig Gerbstoff gelöst (%.1f von %.1f g)" % [dissolved(vid, "gerbstoff") * 1000.0, need * 1000.0]}
	var t := _take_sol(vid, "gerbstoff", need)
	mp.mass_kg += t
	book["tan_kg"] = float(book.get("tan_kg", 0.0)) + t
	PreserveSystem._tanned(ctx, mp, "Lohe")
	mp.label = "Leder (lohgegerbt)"
	ctx.publish({"type": "hide_tanned_bark", "actor": cr.id, "target": hide_id, "position": mp.position, "consequences": {"g": snappedf(t * 1000.0, 0.01)}, "visibility_m": 4.0})
	return {"ok": true, "message": "Haut #%d in der Gerbbrühe lohgegerbt (%.1f g Gerbstoff)" % [hide_id, t * 1000.0]}


## Spitze eines Wurfgeräts: Kopf eines Verbunds (Pfeil, Speer) oder das Stück selbst.
static func _tip(ctx: LifeContext, id: int) -> MaterialPiece:
	var top := ConstructionSystem.top_id(ctx, id)
	if ctx.assemblies.has(top):
		var a: Assembly = ctx.assemblies[top]
		var hid := a.head_part_id if a.head_part_id != 0 else (int(a.part_ids[0]) if not a.part_ids.is_empty() else 0)
		return ctx.material_pieces.get(hid, null)
	return ctx.material_pieces.get(top, null)


## Pfeilgift: Wirkstoff der Giftpflanze auf eine Spitze (Pfeil oder Speer).
func coat_poison(cr: Creature, vid: int, tip_id: int) -> Dictionary:
	var tip := _tip(ctx, tip_id)
	if tip == null:
		return {"ok": false, "message": "keine Spitze"}
	var dose := float(ecfg().get("poison_dose_kg", 0.002))
	var stoff := "wirkstoff_P019"
	if dissolved(vid, stoff) < dose:
		return {"ok": false, "message": "zu wenig Gift gelöst (%.2f von %.2f g)" % [dissolved(vid, stoff) * 1000.0, dose * 1000.0]}
	var t := _take_sol(vid, stoff, dose)
	var per_leaf := float(ecfg().get("sources", {}).get("P019", {}).get(stoff, 0.02))
	tip.lithic["poison_leaf_kg"] = float(tip.lithic.get("poison_leaf_kg", 0.0)) + t / per_leaf
	book["poison_kg"] = float(book.get("poison_kg", 0.0)) + t
	return {"ok": true, "message": "Spitze #%d mit Gift bestrichen (wie %.0f g Blätter)" % [tip.id, t / per_leaf * 1000.0]}


## Treffer mit einer vergifteten Spitze: zusätzlicher Schaden am Tier (poison_per_kg der Art × Blattäquivalent), einmal.
static func poison_hit(ctx: LifeContext, an: Animal, top: int, cr: Creature) -> float:
	var tip := _tip(ctx, top)
	if tip == null:
		return 0.0
	var leaf := float(tip.lithic.get("poison_leaf_kg", 0.0))
	if leaf <= 0.0 or not an.alive:
		return 0.0
	var ppk := float(ctx.db.config("ecology").get("effects", {}).get("P019", {}).get("poison_per_kg", 2.5))
	var dmg := ppk * leaf
	an.health.damage_part(an.plan, "torso", dmg, "Pfeilgift von Pflanzenwesen #%d" % cr.id, ctx.now())
	an.refresh_body(ctx)
	tip.lithic.erase("poison_leaf_kg")
	ctx.publish({"type": "poison_hit", "actor": cr.id, "target": an.id, "position": an.position, "consequences": {"damage": snappedf(dmg, 0.001), "species": an.species_id}, "visibility_m": 8.0})
	if an.health.is_dead() and an.alive and ctx.animals_sys != null:
		ctx.animals_sys.on_death(an, "erlegt von Pflanzenwesen #%d (Pfeilgift)" % cr.id)
	return dmg


## Pottasche aus dem trockenen Rückstand als Stück (Material potash).
func scrape_potash(cr: Creature, vid: int) -> Dictionary:
	var e: Dictionary = vessels.get(vid, {})
	var kg := float(e.get("dry", {}).get("pottasche", 0.0))
	if kg < 0.002:
		return {"ok": false, "message": "keine trockene Pottasche im Gefäß"}
	var mat: MaterialDefinition = ctx.sim.materials.get_material("potash")
	var d := pow(6.0 * kg / mat.density / PI, 1.0 / 3.0)
	var t_k := (float(ctx.climate.air_c(cr.position)) if ctx.climate != null and ctx.climate.enabled else 18.0) + 273.15
	var r := ConstructionSystem.new_piece(ctx, "potash", "lump", Vector3(d, d, d), t_k, cr.position, "pottasche:#%d" % cr.id, "Pottasche")
	if not r.get("ok", false):
		return r
	var mp: MaterialPiece = r["piece"]
	ctx.sim.thermal.environment_energy_j -= mp.thermal_energy_j
	e["dry"].erase("pottasche")
	book["out_kg"] = float(book["out_kg"]) + mp.mass_kg
	book["round_kg"] = float(book.get("round_kg", 0.0)) + kg - mp.mass_kg       # Masse des Stücks = Dichte × Formvolumen
	ctx.publish({"type": "potash_made", "actor": cr.id, "target": mp.id, "position": cr.position, "consequences": {"kg": snappedf(mp.mass_kg, 0.0001)}, "visibility_m": 4.0})
	return {"ok": true, "id": mp.id, "message": "%.0f g Pottasche aus Gefäß #%d" % [mp.mass_kg * 1000.0, vid]}


## Trester (ausgelaugte Reste) ausleeren: Masse als abgeführt gebucht.
func empty_trester(vid: int) -> float:
	var e: Dictionary = vessels.get(vid, {})
	if e.is_empty():
		return 0.0
	var kg := float(e["trester_kg"])
	e["trester_kg"] = 0.0
	book["trester_out_kg"] = float(book["trester_out_kg"]) + kg
	return kg


## Bilanz: hinein = gelöst + ungelöst + Trester + Rückstand + heraus.
func balance_error_kg() -> float:
	var s := 0.0
	for vid in vessels:
		var e: Dictionary = vessels[vid]
		for part in ["load", "sol", "dry"]:
			for k in e[part]:
				s += float(e[part][k])
		s += float(e["trester_kg"])
	# out_kg: alles aus Lösung und Rückstand Entnommene (Färben, Gerben, Gift, Trinken samt Wasser, Pottasche); das Wasser beim
	# Trinken kam nicht aus den Quellen (water_drunk_kg auf der Zugangsseite)
	var out := float(book["out_kg"]) + float(book["trester_out_kg"]) + float(book.get("round_kg", 0.0))
	return float(book["in_kg"]) + float(book.get("water_drunk_kg", 0.0)) - s - out


func audit() -> Array:
	var p: Array = []
	if absf(balance_error_kg()) > 1e-6:
		p.append("Auszüge: Bilanz nicht geschlossen (%.6f kg)" % balance_error_kg())
	return p


func to_dict() -> Dictionary:
	var vs := {}
	for k in SaveManager.sorted_keys(vessels):
		vs[str(k)] = (vessels[k] as Dictionary).duplicate(true)
	return {"vessels": vs, "book": book.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	vessels.clear()
	for k in d.get("vessels", {}):
		var e: Dictionary = (d["vessels"][k] as Dictionary).duplicate(true)
		e["by"] = int(e.get("by", 0))
		vessels[int(k)] = e
	for k in d.get("book", {}):
		book[k] = d["book"][k]
