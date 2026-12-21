class_name BeeSystem
extends RefCounted
## Alpha 1.11 (D19 „Wachs“): Wildbienen und Imkerei. Ein Volk lebt in einem Hohlraum (wild: Felsspalte oder Totholz, beim
## neuen Spiel fest aus dem Startwert der Welt an Strauchstandorten des Waldes; oder ein hingestellter Korb = Bienenkorb).
## Bestand je Volk: Bienen [kg], Honig [kg], Wachs (Waben) [kg]. Tageslauf (Bio-Zeit):
##   Nektar = Sammelrate × Bienen × Tracht(Jahreszeit) × Flug(Temperatur) – als Zufuhr gebucht (Blütenproduktion der
##   Pflanzen nicht einzeln modelliert, wie die Produktion der Gewässer bei den Fischen, Plan 1.5.1 F4);
##   Nektar (40 % Zucker) → Honig (82 % Zucker), das Wasser verdunstet (Buch);
##   Unterhalt: Bienen veratmen Honig (CO₂ + Wasser, Buch), im Winter aus dem Vorrat; ohne Honig sterben Bienen;
##   Brut: bei Tracht und Vorrat wachsen die Bienen (honey_per_kg_bees), sonst altern sie (Tote in die Streu, Buch);
##   Waben: Wachs aus Honig (honey_per_kg_wax), solange der Platz im Hohlraum reicht und Honig über dem Bedarf liegt;
##   Schwarm: im Frühling ab swarm_bees_kg zieht die Hälfte mit Honig im Magen aus und sucht einen freien Hohlraum im
##   Umkreis (auch einen Korb); findet er keinen, geht er verloren (Buch).
## Ernte (Handlung harvest_hive): Honig als Portion (Nahrungsbilanz „Honig“), Waben als Wachsstück; die Bienen stechen –
## Rauch eines Feuers in der Nähe beruhigt sie. Jede Masse ist gebucht: zu = Bestand + ab.

var ctx: LifeContext
var cfg: Dictionary = {}
var colonies: Dictionary = {}         # Volk-ID → {id, pos, cavity ("wild"/"korb"), cavity_id, cavity_l, bees, honey, wax, born_t, swarms, by}
var free_cavities: Array = []         # wilde Hohlräume ohne Volk: [{pos, l}]
var next_id: int = 1
var book := {"nectar_in_kg": 0.0, "evaporated_kg": 0.0, "respired_kg": 0.0, "dead_kg": 0.0, "lost_swarm_kg": 0.0,
	"harvested_honey_kg": 0.0, "harvested_wax_kg": 0.0, "initial_kg": 0.0, "swarms": 0, "harvests": 0, "stings": 0}
var _acc_h: float = 0.0
var test_temp_c: float = NAN          # nur Prüfungen (Testaufbau): feste Temperatur statt der Luft am Ort; nicht gespeichert


func setup(p_ctx: LifeContext, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func active() -> bool:
	return not colonies.is_empty() or float(book["initial_kg"]) > 0.0


## Beim neuen Spiel (Profil „kreislauf“): wilde Völker und freie Hohlräume an Strauchstandorten des Waldes
## (sonst an beliebigen Sträuchern), fest aus dem Startwert der Welt; eigener Zufallsstrom.
func populate(world_seed: int, spots: Array, land_m2: float) -> int:
	colonies.clear()
	free_cavities.clear()
	if cfg.is_empty() or spots.is_empty():
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + int(cfg.get("seed_offset", 7700))
	var cand: Array = []
	for s in spots:
		if str(s.get("kind", "")) == "bush" and str(s.get("biome", "")) in ["Wald", "Pilzwald"]:
			cand.append(s)
	if cand.is_empty():
		for s in spots:
			if str(s.get("kind", "")) == "bush":
				cand.append(s)
	if cand.is_empty():
		return 0
	var n_col := clampi(int(round(land_m2 / 10000.0 * float(cfg.get("colonies_per_ha", 1.0)))), 1, int(cfg.get("max_colonies", 4)))
	var n_cav := clampi(int(round(land_m2 / 10000.0 * float(cfg.get("cavities_per_ha", 1.0)))), 1, int(cfg.get("max_cavities", 4)))
	var order: Array = range(cand.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = order[i]
		order[i] = order[j]
		order[j] = t
	var k := 0
	for i in mini(n_col, order.size()):
		var sp: Dictionary = cand[order[k]]
		k += 1
		_new_colony(_spot_pos(sp), "wild", 0, float(cfg.get("wild_cavity_l", 40.0)), float(cfg.get("start_bees_kg", 1.0)),
			float(cfg.get("start_honey_kg", 5.0)), float(cfg.get("start_wax_kg", 1.0)), 0, true)
	for i in mini(n_cav, order.size() - k):
		var sp2: Dictionary = cand[order[k]]
		k += 1
		free_cavities.append({"pos": _spot_pos(sp2), "l": float(cfg.get("wild_cavity_l", 40.0))})
	return colonies.size()


func _spot_pos(sp: Dictionary) -> Vector3:
	if sp.has("position"):
		return sp["position"]
	var cell: Vector3i = sp.get("cell", Vector3i.ZERO)
	var cs := ctx.terrain.cell_size() if ctx.terrain != null else 1.0
	return Vector3((float(cell.x) + 0.5) * cs, float(cell.y) * cs, (float(cell.z) + 0.5) * cs)


func _new_colony(pos: Vector3, cavity: String, cavity_id: int, cavity_l: float, bees: float, honey: float, wax: float, by: int, initial: bool) -> Dictionary:
	var c := {"id": next_id, "pos": pos, "cavity": cavity, "cavity_id": cavity_id, "cavity_l": cavity_l, "bees": bees, "honey": honey,
		"wax": wax, "born_t": ctx.now(), "swarms": 0, "by": by}
	colonies[next_id] = c
	next_id += 1
	if initial:
		book["initial_kg"] = float(book["initial_kg"]) + bees + honey + wax
	return c


func _air_c(pos: Vector3) -> float:
	if not is_nan(test_temp_c):
		return test_temp_c
	return float(ctx.climate.air_c(pos)) if ctx.climate != null and ctx.climate.enabled else 18.0


## Tracht je Jahreszeit (0..1): Frühling, Sommer, Herbst, Winter.
func flow() -> float:
	if ctx.day_night == null or not ctx.day_night.seasons:
		return float(cfg.get("flow_without_seasons", 0.6))
	var si := ctx.day_night.calendar.season_index(ctx.now())
	var f: Array = cfg.get("flow_by_season", [0.7, 1.0, 0.25, 0.0])
	return float(f[clampi(si, 0, f.size() - 1)])


func season_index() -> int:
	return ctx.day_night.calendar.season_index(ctx.now()) if ctx.day_night != null and ctx.day_night.seasons else 1


## Zeitschritt dt Spielsekunden; gerechnet je step_h Bio-Stunden.
func step(dt: float) -> void:
	if colonies.is_empty():
		return
	var h := dt / 3600.0 * (24.0 * 3600.0 / maxf(1.0, ctx.day_night.day_length_s)) if ctx.day_night != null else dt / 3600.0
	_acc_h += h
	var sh := float(cfg.get("step_h", 6.0))
	while _acc_h >= sh:
		_acc_h -= sh
		for cid in SaveManager.sorted_keys(colonies):
			if colonies.has(cid):
				_colony_step(colonies[cid], sh / 24.0)


func _colony_step(c: Dictionary, days: float) -> void:
	var bees := float(c["bees"])
	var t_c := _air_c(c["pos"])
	var fl := flow() * (1.0 if t_c >= float(cfg.get("fly_min_c", 12.0)) else 0.0)
	# Sammeln: Nektar → Honig (Wasser verdunstet)
	var room_honey := float(c["wax"]) * float(cfg.get("honey_per_kg_wax_comb", 20.0)) - float(c["honey"])
	var nectar := maxf(0.0, float(cfg.get("nectar_kg_per_kg_bees_day", 0.5)) * bees * fl * days)
	var ns := float(cfg.get("nectar_sugar", 0.4))
	var hs := float(cfg.get("honey_sugar", 0.82))
	var honey_new := nectar * ns / hs
	if honey_new > maxf(0.0, room_honey) + nectar * 0.0:
		# kein Platz in den Waben: nur so viel Nektar, wie Platz ist (der Rest wird nicht gesammelt)
		honey_new = maxf(0.0, room_honey)
		nectar = honey_new * hs / ns
	if nectar > 0.0:
		book["nectar_in_kg"] = float(book["nectar_in_kg"]) + nectar
		book["evaporated_kg"] = float(book["evaporated_kg"]) + nectar - honey_new
		c["honey"] = float(c["honey"]) + honey_new
	# Unterhalt: Bienen veratmen Honig (im Winter genauso, aus dem Vorrat)
	var need := float(cfg.get("upkeep_honey_kg_per_kg_bees_day", 0.03)) * bees * days
	var eat := minf(need, float(c["honey"]))
	c["honey"] = float(c["honey"]) - eat
	book["respired_kg"] = float(book["respired_kg"]) + eat
	var starve := 1.0 - (eat / need if need > 0.0 else 1.0)
	# Brut oder Altern
	var d_bees := 0.0
	var reserve := float(cfg.get("reserve_honey_kg_per_kg_bees", 2.0)) * bees
	if fl > 0.3 and float(c["honey"]) > reserve:
		var grow := float(cfg.get("brood_rate_day", 0.03)) * bees * days * fl
		var cost := grow * float(cfg.get("honey_per_kg_bees", 4.0))
		var can := minf(cost, float(c["honey"]) - reserve)
		grow = can / float(cfg.get("honey_per_kg_bees", 4.0))
		c["honey"] = float(c["honey"]) - can
		# Aufbau: Masse wird Biene, der Rest veratmet
		book["respired_kg"] = float(book["respired_kg"]) + can - grow
		d_bees += grow
	var die := bees * (1.0 - exp(-(float(cfg.get("age_death_day", 0.015)) + starve * float(cfg.get("starve_death_day", 0.3))) * days))
	d_bees -= die
	book["dead_kg"] = float(book["dead_kg"]) + die
	c["bees"] = maxf(0.0, bees + d_bees)
	# Waben bauen: Wachs aus Honig, wenn der Platz im Hohlraum reicht und Honig über dem Bedarf liegt
	var wax_cap := float(c["cavity_l"]) * float(cfg.get("wax_kg_per_l_cavity", 0.03))
	if fl > 0.3 and float(c["wax"]) < wax_cap and float(c["honey"]) > reserve * 1.5:
		var dw := minf(minf(float(cfg.get("wax_rate_kg_per_kg_bees_day", 0.01)) * float(c["bees"]) * days, wax_cap - float(c["wax"])),
			(float(c["honey"]) - reserve) / float(cfg.get("honey_per_kg_wax", 8.0)))
		if dw > 0.0:
			var hcost := dw * float(cfg.get("honey_per_kg_wax", 8.0))
			c["honey"] = float(c["honey"]) - hcost
			c["wax"] = float(c["wax"]) + dw
			book["respired_kg"] = float(book["respired_kg"]) + hcost - dw
	# Volk tot
	if float(c["bees"]) < float(cfg.get("min_bees_kg", 0.05)):
		_colony_dies(c, "ausgestorben" if starve <= 0.0 else "verhungert")
		return
	# Schwarm im Frühling
	if season_index() == 0 and float(c["bees"]) >= float(cfg.get("swarm_bees_kg", 2.5)) and float(c["wax"]) >= wax_cap * 0.8:
		_swarm(c)


func _colony_dies(c: Dictionary, why: String) -> void:
	# Bienen in die Streu (tot), Honig und Waben bleiben im Hohlraum als freier Platz – Masse als verloren gebucht
	book["dead_kg"] = float(book["dead_kg"]) + float(c["bees"])
	book["lost_swarm_kg"] = float(book["lost_swarm_kg"]) + float(c["honey"]) + float(c["wax"])
	ctx.publish({"type": "bee_colony_died", "actor": 0, "target": 0, "position": c["pos"], "consequences": {"colony": int(c["id"]), "why": why}, "visibility_m": 4.0})
	if str(c["cavity"]) == "wild":
		free_cavities.append({"pos": c["pos"], "l": float(c["cavity_l"])})
	colonies.erase(int(c["id"]))


func _swarm(c: Dictionary) -> void:
	var half := float(c["bees"]) * 0.5
	var take := minf(float(c["honey"]) * 0.3, half * float(cfg.get("swarm_honey_per_kg_bees", 1.0)))
	c["bees"] = float(c["bees"]) - half
	c["honey"] = float(c["honey"]) - take
	c["swarms"] = int(c["swarms"]) + 1
	book["swarms"] = int(book["swarms"]) + 1
	var target := _free_cavity_near(c["pos"], float(cfg.get("swarm_radius_m", 40.0)))
	if target.is_empty():
		book["lost_swarm_kg"] = float(book["lost_swarm_kg"]) + half + take
		ctx.publish({"type": "bee_swarm", "actor": 0, "target": 0, "position": c["pos"], "consequences": {"colony": int(c["id"]), "found": false, "kg": snappedf(half, 0.001)}, "visibility_m": 10.0})
		return
	var nc := _new_colony(target["pos"], str(target["kind"]), int(target.get("id", 0)), float(target["l"]), half, take, 0.0, int(target.get("by", 0)), false)
	if str(target["kind"]) == "wild":
		free_cavities.remove_at(int(target["index"]))
	ctx.publish({"type": "bee_swarm", "actor": int(target.get("by", 0)), "target": int(target.get("id", 0)), "position": target["pos"],
		"consequences": {"colony": int(c["id"]), "new_colony": int(nc["id"]), "found": true, "cavity": str(target["kind"]), "kg": snappedf(half, 0.001)}, "visibility_m": 10.0})


## Freier Hohlraum: ein wilder Hohlraum oder ein hingestellter Korb (nicht abgedichtet, am Boden, nicht getragen) im Umkreis.
func _free_cavity_near(pos: Vector3, r: float) -> Dictionary:
	var best := {}
	var bd := INF
	for i in free_cavities.size():
		var fc: Dictionary = free_cavities[i]
		var d := pos.distance_to(fc["pos"])
		if d <= r and d < bd:
			bd = d
			best = {"pos": fc["pos"], "l": float(fc["l"]), "kind": "wild", "index": i}
	var used := {}
	for cid in colonies:
		used[int(colonies[cid]["cavity_id"])] = true
	for mid in SaveManager.sorted_keys(ctx.material_pieces):
		var mp: MaterialPiece = ctx.material_pieces[mid]
		if str(mp.lithic.get("kind", "")) != "basket" or bool(mp.lithic.get("sealed", false)) or mp.carrier_id != 0 or mp.assembly_id != 0 or used.has(mp.id):
			continue
		var l := float(mp.lithic.get("cavity_m3", mp.cavity_m3)) * 1000.0
		if l < float(cfg.get("min_basket_l", 5.0)):
			continue
		var d2 := pos.distance_to(mp.position)
		# ein angebotener Korb ist den Bienen lieber als ein wilder Hohlraum gleicher Entfernung (trocken, frei)
		if d2 <= r and d2 * 0.8 < bd:
			bd = d2 * 0.8
			best = {"pos": mp.position, "l": l, "kind": "korb", "id": mp.id, "by": int(mp.lithic.get("placed_by", 0))}
	return best


## Volk in Reichweite (nächstes) oder {}.
func colony_near(pos: Vector3, r: float) -> Dictionary:
	var best := {}
	var bd := INF
	for cid in colonies:
		var c: Dictionary = colonies[cid]
		var d := ctx.distance_xz(pos, c["pos"])
		if d <= r and d < bd:
			bd = d
			best = c
	return best


## Ernte: Honig (Portion F016) und Waben (Wachsstück); Bienen stechen, Rauch beruhigt. Ein Teil bleibt dem Volk.
func harvest(cr: Creature, colony_id: int) -> Dictionary:
	var c: Dictionary = colonies.get(colony_id, {})
	if c.is_empty():
		return {"ok": false, "message": "kein Bienenvolk"}
	var keep := float(cfg.get("harvest_keep_frac", 0.3))
	var honey := maxf(0.0, float(c["honey"]) * (1.0 - keep))
	honey = minf(honey, float(cfg.get("harvest_max_kg", 2.0)))
	var wax := minf(float(c["wax"]) * float(cfg.get("harvest_wax_frac", 0.25)), honey / float(cfg.get("honey_per_kg_wax_comb", 20.0)) * 2.0)
	if honey < 0.01:
		return {"ok": false, "message": "kaum Honig im Volk"}
	# Stiche: Abwehr je kg Bienen, Rauch in der Nähe dämpft
	var smoke := 0.0
	if ctx.fire != null:
		var pn: Dictionary = ctx.fire.power_near(c["pos"], float(cfg.get("smoke_radius_m", 2.5)))
		if float(pn["power_w"]) >= float(cfg.get("smoke_min_w", 150.0)):
			smoke = float(cfg.get("smoke_calm", 0.9))
	var dmg := float(cfg.get("sting_damage_per_kg_bees", 0.12)) * float(c["bees"]) * (1.0 - smoke)
	if dmg > 0.0 and cr.health != null:
		cr.health.damage_part(cr.plan, cr.plan.root_id(), dmg, "Bienenstiche", ctx.now())
		book["stings"] = int(book["stings"]) + 1
	c["honey"] = float(c["honey"]) - honey
	c["wax"] = float(c["wax"]) - wax
	book["harvested_honey_kg"] = float(book["harvested_honey_kg"]) + honey
	book["harvested_wax_kg"] = float(book["harvested_wax_kg"]) + wax
	book["harvests"] = int(book["harvests"]) + 1
	var fd: Dictionary = ctx.ecology_cfg("foods").get("F016", {})
	var w := float(fd.get("water_content", 0.18))
	var props := {"food_id": "F016", "kind": "honig", "energy_j_per_kg": float(fd.get("nutrition", 27.0)) * 3000.0, "nutrients_g_per_kg": 1000.0 * (1.0 - w) * 0.02}
	if cr.carried_item_id != 0:
		return {"ok": false, "message": "die Hände sind voll"}
	var it: FoodItem = ctx.create_item(props, honey, cr.id, cr.position, 0)
	cr.carried_item_id = it.id
	ctx.ledger.honey_kg += honey
	var wax_id := 0
	if wax >= 0.005:
		var mat: MaterialDefinition = ctx.sim.materials.get_material("beeswax")
		var t_k := _air_c(cr.position) + 273.15
		var d := pow(6.0 * wax / mat.density / PI, 1.0 / 3.0)
		var r := ConstructionSystem.new_piece(ctx, "beeswax", "lump", Vector3(d, d, d), t_k, c["pos"], "wabe", "Wachs (Waben)")
		if r.get("ok", false):
			var mp: MaterialPiece = r["piece"]
			ctx.sim.thermal.environment_energy_j -= mp.thermal_energy_j
			mp.lithic["kind"] = "wachs"
			wax_id = mp.id
			# Rundung der Masse (Dichte × Volumen) ins Buch
			book["harvested_wax_kg"] = float(book["harvested_wax_kg"]) - wax + mp.mass_kg
			c["wax"] = float(c["wax"]) + wax - mp.mass_kg
	ctx.publish({"type": "hive_harvested", "actor": cr.id, "target": int(c["id"]), "position": c["pos"],
		"consequences": {"honey_kg": snappedf(honey, 0.001), "wax_kg": snappedf(wax, 0.001), "smoke": smoke > 0.0, "damage": snappedf(dmg, 0.001), "cavity": str(c["cavity"])}, "visibility_m": 8.0})
	return {"ok": true, "item_id": it.id, "wax_id": wax_id, "damage": dmg, "smoke": smoke > 0.0,
		"message": "%.2f kg Honig%s geerntet%s" % [honey, (" und %.0f g Wachs" % (wax * 1000.0)) if wax_id != 0 else "", " (im Rauch)" if smoke > 0.0 else " – Stiche"]}


## Massenbilanz aller Völker: Anfang + Nektar = Bestand + verdunstet + veratmet + tot + verloren + geerntet.
func balance_error_kg() -> float:
	var stock := 0.0
	for cid in colonies:
		var c: Dictionary = colonies[cid]
		stock += float(c["bees"]) + float(c["honey"]) + float(c["wax"])
	return float(book["initial_kg"]) + float(book["nectar_in_kg"]) - stock - float(book["evaporated_kg"]) - float(book["respired_kg"]) \
		- float(book["dead_kg"]) - float(book["lost_swarm_kg"]) - float(book["harvested_honey_kg"]) - float(book["harvested_wax_kg"])


func audit() -> Array:
	var p: Array = []
	if absf(balance_error_kg()) > 1e-6:
		p.append("Bienen: Massenbilanz nicht geschlossen (%.6f kg)" % balance_error_kg())
	for cid in colonies:
		var c: Dictionary = colonies[cid]
		for k in ["bees", "honey", "wax"]:
			if float(c[k]) < -1e-9:
				p.append("Bienenvolk %d: %s negativ" % [int(cid), k])
	return p


func to_dict() -> Dictionary:
	var cs := {}
	for k in SaveManager.sorted_keys(colonies):
		var c: Dictionary = (colonies[k] as Dictionary).duplicate(true)
		var p: Vector3 = c["pos"]
		c["pos"] = [p.x, p.y, p.z]
		cs[str(k)] = c
	var fc: Array = []
	for f in free_cavities:
		var p2: Vector3 = f["pos"]
		fc.append({"pos": [p2.x, p2.y, p2.z], "l": float(f["l"])})
	return {"colonies": cs, "free": fc, "next_id": next_id, "acc_h": _acc_h, "book": book.duplicate(true)}


func from_dict(d: Dictionary) -> Array:
	colonies.clear()
	free_cavities.clear()
	for k in d.get("colonies", {}):
		var c: Dictionary = (d["colonies"][k] as Dictionary).duplicate(true)
		var p: Array = c["pos"]
		c["pos"] = Vector3(p[0], p[1], p[2])
		for ik in ["id", "cavity_id", "swarms", "by"]:
			c[ik] = int(c.get(ik, 0))
		colonies[int(k)] = c
	for f in d.get("free", []):
		var p2: Array = f["pos"]
		free_cavities.append({"pos": Vector3(p2[0], p2[1], p2[2]), "l": float(f["l"])})
	next_id = int(d.get("next_id", 1))
	_acc_h = float(d.get("acc_h", 0.0))
	for k in d.get("book", {}):
		book[k] = d["book"][k]
	for ik in ["swarms", "harvests", "stings"]:
		book[ik] = int(book[ik])
	return []
