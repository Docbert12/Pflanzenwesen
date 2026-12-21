extends SceneTree
## Verlauf für das Bild zum Nachtrag D19 (Alpha 1.13): Glasgemenge beim Aufheizen (Masse, Gas, Zustand) und Auszug aus Asche
## (eingeweicht gegen ausgekocht). Direkte Schritte wie tests/test_glass.gd (Temperatur gesetzt, Wärme aus der Umgebung).
## Aufruf: godot --headless --path . -s res://tools/glas_verlauf.gd -- <heizen.csv> <auszug.csv>

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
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
	life.new_game(12345, "lichtung")
	var ctx := life.ctx
	var ids := ctx.creatures.keys()
	ids.sort()
	var cr: Creature = ctx.creatures[ids[0]]
	var pieces: Array = []
	for spec in [["sand", 0.7], ["potash", 0.25], ["limestone", 0.15]]:
		var m: MaterialDefinition = ctx.sim.materials.get_material(str(spec[0]))
		var d := pow(6.0 * float(spec[1]) / m.density / PI, 1.0 / 3.0)
		var mp := ConstructionSystem.new_piece(ctx, str(spec[0]), "lump", Vector3(d, d, d), 293.15, cr.position, "test_equipment", str(spec[0]), true)["piece"] as MaterialPiece
		mp.thermal_energy_j = float(spec[1]) * m.enthalpy_from_temperature(293.15, 0.0)
		mp.mass_kg = float(spec[1])
		pieces.append(mp.id)
	var r := GlassSystem.make_batch(ctx, cr, pieces)
	var g: MaterialPiece = ctx.material_pieces[int(r["id"])]
	var lines := ["t_c;masse_kg;co2_g;anteil_geschmolzen;zustand;liquidus_c"]
	var liq := GlassSystem.liquidus_k(ctx, g.lithic) - 273.15
	var t := 600.0
	while t <= 1450.0:
		for i in 36:                          # je Stufe 6 Bio-Stunden halten
			if g.material_id == "glass":
				break
			g.thermal_energy_j = g.mass_kg * g.material().enthalpy_from_temperature(minf(t, g.material().valid_max_k), 0.0)
			GlassSystem.melt_step(ctx, g, 1.0 / 144.0 * 3600.0 / 6.0)
		var co2 := float(ctx.kilns.book.get("glass_co2_kg", 0.0)) * 1000.0
		lines.append("%.0f;%.4f;%.2f;%.3f;%s;%.0f" % [t - 273.15, g.mass_kg, co2, 1.0 if g.material_id == "glass" else float(g.lithic.get("fused", 0.0)), g.material_id, liq])
		t += 25.0
	var f := FileAccess.open(args[0] if args.size() > 0 else "user://heizen.csv", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	# Auszug: gelöster Anteil der Pottasche über die Zeit, eingeweicht und gekocht (k aus ceramics.json → extract)
	var ec: Dictionary = db.config("ceramics")["extract"]
	var al := ["stunde;eingeweicht;gekocht"]
	for h in 49:
		al.append("%d;%.4f;%.4f" % [h, 1.0 - exp(-float(ec["k_soak_per_h"]) * h), 1.0 - exp(-float(ec["k_boil_per_h"]) * h)])
	var fa := FileAccess.open(args[1] if args.size() > 1 else "user://auszug.csv", FileAccess.WRITE)
	fa.store_string("\n".join(al) + "\n")
	fa.close()
	print("FERTIG Liquidus %.0f °C" % liq)
	quit()
