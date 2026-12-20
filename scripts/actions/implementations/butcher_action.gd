class_name ButcherAction
extends ActionImpl
## Alpha 1.9 (Roadmap Muss 7/8, Plan T13/T15): ein Wesen zerlegt einen Kadaver mit einer Schneide in der Hand
## (Funktion „schneiden“ aus der Geometrie, 1.8). Dauer: creatures.butcher_s × Kadavermasse/10 kg ÷ Schärfe.
## Ergebnis: Fleisch, Fett, Innereien als Portionen (Nahrungsbilanz „aus Kadavern“), Knochen, Haut, Sehne, Horn als
## Werkstoff-Stücke mit Masse aus dem Kadaver; der Rest bleibt und zerfällt. Kadaverbilanz: „zerlegt“.

func _cut_quality(cr: Creature, ctx: LifeContext) -> float:
	var q := 0.0
	if cr.held_object_id == 0:
		return 0.0
	for p in ConstructionSystem.parts_of(ctx, cr.held_object_id):
		for f in LithicForm.functions(p, ctx):
			if str(f["function"]) == "schneiden":
				q = maxf(q, float(f["quality"]))
	return q


func estimate_s(a: GameAction, ctx: LifeContext) -> float:
	var cc: Carcass = ctx.animals_sys.carcasses.get(a.target_id, null) if ctx.animals_sys != null else null
	var cr := ctx.creature(a.actor_id)
	var q := maxf(0.05, _cut_quality(cr, ctx))
	return float(ctx.animals_sys.cfg.get("creatures", {}).get("butcher_s", 40.0)) * maxf(0.2, (cc.remaining_kg() if cc != null else 10.0) / 10.0) / clampf(q, 0.3, 2.0)


func validate_start(a: GameAction, ctx: LifeContext) -> ActionResult:
	var cr := ctx.creature(a.actor_id)
	if ctx.animals_sys == null or not ctx.animals_sys.carcasses.has(a.target_id):
		return ActionResult.fail("target_lost", "Kein Kadaver #%d." % a.target_id)
	var cc: Carcass = ctx.animals_sys.carcasses[a.target_id]
	if cc.butchered:
		return ActionResult.fail("done_already", "Schon zerlegt.")
	if ctx.distance_xz(cr.position, cc.position) > 1.3:
		return ActionResult.fail("out_of_reach", "Kadaver zu weit weg.")
	if _cut_quality(cr, ctx) <= 0.0:
		return ActionResult.fail("no_edge", "Keine Schneide in der Hand (Funktion „schneiden“ fehlt).")
	return ActionResult.success()


func step(a: GameAction, ctx: LifeContext, _dt: float) -> ActionResult:
	var d := estimate_s(a, ctx)
	a.progress = clampf(a.elapsed_s / maxf(0.1, d), 0.0, 1.0)
	if a.elapsed_s < d:
		return ActionResult.success()
	var cr := ctx.creature(a.actor_id)
	var sys: AnimalSystem = ctx.animals_sys
	var cc: Carcass = sys.carcasses.get(a.target_id, null)
	if cc == null:
		return ActionResult.fail("target_lost", "Kadaver weg.")
	var r := butcher(ctx, sys, cc, cr.id)
	a.consumed = r
	return ActionResult.success("Kadaver #%d zerlegt: %d Portionen (%.2f kg), %d Werkstoff-Stücke (%.2f kg)" % [cc.id, (r["items"] as Array).size(), float(r["food_kg"]), (r["pieces"] as Array).size(), float(r["material_kg"])], {"done": true})


static func butcher(ctx: LifeContext, sys: AnimalSystem, cc: Carcass, actor_id: int) -> Dictionary:
	var c: Dictionary = sys.cfg.get("creatures", {})
	var foods: Dictionary = sys.cfg.get("carcass", {}).get("foods", {})
	var mats: Dictionary = sys.cfg.get("carcass", {}).get("materials", {})
	var portion := float(c.get("portion_kg", 0.3))
	var items: Array = []
	var pieces: Array = []
	var food_kg := 0.0
	var mat_kg := 0.0
	var k := 0
	for part in ["meat", "fat", "innards"]:
		var have := float(cc.parts.get(part, 0.0))
		while have > 1e-6:
			var kg := minf(portion, have)
			var fp := sys.food_props(str(foods.get(part, "F005")))
			var it := ctx.create_item({"food_id": str(foods.get(part, "F005")), "kind": "fleisch", "energy_j_per_kg": float(fp["energy_j_per_kg"]),
				"nutrients_g_per_kg": float(fp["nutrients_g_per_kg"])}, kg, 0, cc.position + Vector3(0.15 * cos(k * 1.3), 0, 0.15 * sin(k * 1.3)), cc.id)
			ctx.ledger.from_carcass_kg += kg
			items.append(it.id)
			have -= kg
			food_kg += kg
			k += 1
		cc.parts[part] = 0.0
	var temp: float = (ctx.climate.base_air_c() + 273.15) if ctx.climate != null else 288.15
	for part in ["bone", "hide", "sinew", "horn"]:
		var kg2 := float(cc.parts.get(part, 0.0))
		if kg2 <= 1e-4 or not mats.has(part):
			continue
		var mid := str(mats[part])
		var m := ctx.sim.materials.get_material(mid)
		var vol := kg2 / m.density
		var shape := "lump"
		var dims := Vector3.ONE * pow(vol, 1.0 / 3.0)
		match part:
			"hide":
				shape = "mat"
				var th := 0.004
				var side := sqrt(vol / th)
				dims = Vector3(side, th, side)
			"sinew":
				shape = "bundle"
				var L := 0.4
				dims = Vector3(L, sqrt(vol / L), sqrt(vol / L))
			"bone", "horn":
				shape = "rod"
				var L2 := clampf(pow(vol, 1.0 / 3.0) * 4.0, 0.08, 0.6)
				var dd := sqrt(vol / L2 / (PI / 4.0))
				dims = Vector3(L2, dd, dd)
		var r := ConstructionSystem.new_piece(ctx, mid, shape, dims, temp, cc.position + Vector3(0.2, 0, -0.2), "kadaver:%s#%d" % [cc.species, cc.id],
			{"bone": "Knochen", "hide": "Haut", "sinew": "Sehnen", "horn": "Horn"}[part], false, 0.0, vol)
		if r.get("ok", false):
			var mp: MaterialPiece = r["piece"]
			mp.lithic = {"kind": "tierisch", "part": part, "from": cc.species, "stage": cc.stage, "raw": true}
			pieces.append(mp.id)
			mat_kg += kg2
			cc.parts[part] = 0.0
	cc.butchered = true
	sys.book["carcass_butchered_kg"] += food_kg + mat_kg
	ctx.publish({"type": "carcass_butchered", "actor": actor_id, "target": cc.id, "position": cc.position,
		"consequences": {"food_kg": snappedf(food_kg, 0.001), "material_kg": snappedf(mat_kg, 0.001), "species": cc.species}, "visibility_m": 8.0})
	return {"items": items, "pieces": pieces, "food_kg": food_kg, "material_kg": mat_kg}


func power_w(_a: GameAction, _ctx: LifeContext) -> float:
	return 4.0
