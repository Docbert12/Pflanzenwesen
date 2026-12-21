extends SceneTree
## Verlauf eines Gäransatzes (Beeren, Korn, Kohl mit Salz) und eines Bienenvolks über ein Spieljahr – CSV für das Bild
## (tools/bild_vorrat_d19.py). Feste Temperatur 20 °C (Testaufbau wie tests/test_provisions.gd). Aufruf:
## godot --headless --path . -s res://tools/gaer_verlauf.gd -- <ziel.csv> <bienen.csv>

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_f := args[0] if args.size() > 0 else "user://gaer.csv"
	var out_b := args[1] if args.size() > 1 else "user://bienen.csv"
	var db := DefinitionDB.new()
	db.load_all()
	var sim := Simulation.new()
	var world := VoxelWorld.new()
	var objs := Node3D.new()
	sim.initialize()
	sim.set_physics_process(false)
	world.set_physics_process(false)
	root.add_child(sim)
	root.add_child(world)
	root.add_child(objs)
	var life := LifeSimulation.new()
	life.setup(sim, db, world, objs, AIService.disabled())
	life.new_game(12345, "lichtung_jahreslauf")
	var ctx := life.ctx
	var fm: FarmModule = life.modules.get_module("ecology.farm")
	ctx.ferment.test_temp_c = 20.0
	fm.bees.test_temp_c = 20.0
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[ids[0]]
	var vessels := {}
	for spec in [["frucht", "N001", 1.0, 1.0, false], ["korn", "F001", 1.5, 6.0, false], ["blatt", "F002", 1.0, 1.0, true]]:
		var b := ConstructionSystem.new_piece(ctx, "plant_fiber", "basket", Vector3(0.3, 0.3, 0.2), 293.15, cr.position, "test_equipment", "Korb", true, 0.008)["piece"] as MaterialPiece
		b.lithic = {"kind": "basket", "quality": 0.6, "cavity_m3": 0.008, "sealed": true}
		ctx.farm.water_in[b.id] = float(spec[3])
		ctx.farm.book["water_taken_l"] = float(ctx.farm.book["water_taken_l"]) + float(spec[3])
		var props: Dictionary = ctx.animals_sys.food_props(str(spec[1]))
		var it := ctx.create_item({"food_id": str(spec[1]), "kind": "test", "energy_j_per_kg": float(props["energy_j_per_kg"]), "nutrients_g_per_kg": float(props["nutrients_g_per_kg"])}, float(spec[2]), cr.id, cr.position, 0)
		ctx.ledger.god_kg += float(spec[2])
		cr.carried_item_id = it.id
		var sp := 0
		if bool(spec[4]):
			var s := ConstructionSystem.new_piece(ctx, "salt", "lump", Vector3(0.03, 0.03, 0.03), 293.15, cr.position, "test_equipment", "Salz", true)["piece"] as MaterialPiece
			sp = s.id
		ctx.ferment.add_food(cr, b.id, it.id, sp, 0.0)
		vessels[str(spec[0])] = b.id
	var lines := ["tag;ansatz;zucker_g;staerke_g;ethanol_g;milchsaeure_g;essigsaeure_g;hefe_mg;mbak_mg;fremd_mg;produkt"]
	var day_s: float = ctx.day_night.day_length_s
	for d in 31:
		for k in vessels:
			var bt: Dictionary = ctx.ferment.batches[vessels[k]]
			var cc: Dictionary = bt["c"]
			lines.append("%d;%s;%.2f;%.2f;%.2f;%.2f;%.2f;%.3f;%.3f;%.3f;%s" % [d, k, float(cc["sugar"]) * 1000, float(cc["starch"]) * 1000, float(cc["ethanol"]) * 1000,
				float(cc["lactic"]) * 1000, float(cc["acetic"]) * 1000, float(cc["yeast"]) * 1e6, float(cc["lab"]) * 1e6, float(cc["spoil"]) * 1e6, str(ctx.ferment.product_of(bt)["name"])])
		if d == 12:
			ctx.ferment.set_open(vessels["frucht"], true)       # ab Tag 12 offen: Essig
		for i in int(day_s / 60.0):
			ctx.ferment.step(60.0)
	var f := FileAccess.open(out_f, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	# Bienenvolk: ein Spieljahr (32 Spieltage, je Jahreszeit 8) in halben Tagesschritten
	var c: Dictionary = fm.bees.colonies[1]
	var bl := ["tag;jahreszeit;bienen_kg;honig_kg;wachs_kg;nektar_kg;bilanz_kg"]
	var flows: Array = fm.bees.cfg.get("flow_by_season", [0.7, 1.0, 0.25, 0.0])
	for d in 33:
		var si := mini(d / 8, 3)
		bl.append("%d;%d;%.4f;%.4f;%.4f;%.4f;%.9f" % [d, si, float(c["bees"]), float(c["honey"]), float(c["wax"]), float(fm.bees.book["nectar_in_kg"]), fm.bees.balance_error_kg()])
		fm.bees.cfg["flow_without_seasons"] = float(flows[si])
		var seasons_old: bool = ctx.day_night.seasons
		ctx.day_night.seasons = false
		fm.bees._colony_step(c, 0.5)
		fm.bees._colony_step(c, 0.5)
		ctx.day_night.seasons = seasons_old
		if not fm.bees.colonies.has(1):
			break
	var fb := FileAccess.open(out_b, FileAccess.WRITE)
	fb.store_string("\n".join(bl) + "\n")
	fb.close()
	print("FERTIG %s %s Nahrungsbilanz %s" % [out_f, out_b, String.num_scientific(ctx.ledger.balance_error(ctx))])
	quit()
